import CouchbaseLiteSwift
import Foundation
import os
import SagCore

enum AppRole: String, CaseIterable, Identifiable {
    case rider, sag
    var id: String { rawValue }
    var label: String { self == .rider ? "Rider" : "SAG dispatch" }
}

struct SearchOutcome: Equatable {
    var query: String
    var results: [RankedGuide]
    var milliseconds: Double
    var noGoodMatch: Bool { results.isEmpty }
}

struct ReadinessCheck: Identifiable, Equatable {
    var id: String { title }
    var title: String
    var ok: Bool
    var detail: String
}

/// The app's state and actions. UI reads this; Couchbase work happens in
/// `DataStore` off the main thread.
@MainActor
final class AppModel: ObservableObject {
    // Setup
    @Published private(set) var isReady = false
    @Published private(set) var startupError: String?
    @Published private(set) var modelLoadSeconds: Double?
    @Published private(set) var readiness: [ReadinessCheck] = []

    // Identity and role
    @Published var role: AppRole { didSet { UserDefaults.standard.set(role.rawValue, forKey: "role"); Task { await reloadRequests() } } }
    @Published var username: String { didSet { UserDefaults.standard.set(username, forKey: "username") } }
    @Published var riderName: String { didSet { UserDefaults.standard.set(riderName, forKey: "riderName") } }
    @Published var bib: String { didSet { UserDefaults.standard.set(bib, forKey: "bib") } }

    // Guides and search
    @Published private(set) var guides: [String: Guide] = [:]
    @Published private(set) var lastSearch: SearchOutcome?
    @Published private(set) var keywordResults: [RankedGuide] = []
    @Published var carriedParts: Set<String> = []
    @Published var filterByCarriedParts = false

    // Requests
    @Published private(set) var myRequest: SagRequest?
    @Published private(set) var myStatus: RiderStatus?
    @Published private(set) var myDispatch: Dispatch?
    @Published private(set) var board: [DispatchRow] = []
    @Published private(set) var syncState: SyncService.State = .notConfigured
    @Published private(set) var lastSync: Date?
    @Published var userMessage: String?

    let config = AppConfig.shared
    let route: Route?
    let location: LocationService
    private var store: DataStore?
    private var embedder: Embedder?
    private var sync: SyncService?
    private var tokens: [ListenerToken] = []
    private let log = Logger(subsystem: "SagWagon", category: "app")
    var searchConfig = SearchConfig.default

    init() {
        let defaults = UserDefaults.standard
        role = AppRole(rawValue: defaults.string(forKey: "role") ?? "") ?? .rider
        username = defaults.string(forKey: "username") ?? "rider1"
        riderName = defaults.string(forKey: "riderName") ?? "Alex"
        bib = defaults.string(forKey: "bib") ?? "214"
        route = Bundle.main.url(forResource: "RAW_135_Paved_Sunday_2024", withExtension: "gpx")
            .flatMap { try? Data(contentsOf: $0) }.flatMap(GPXParser.parse)
        location = LocationService(route: route)
        location.onFixWhileTracking = { [weak self] fix in Task { await self?.updateLocation(fix) } }
    }

    var allParts: [String] {
        Array(Set(guides.values.flatMap(\.requiredParts))).sorted()
    }

    func positionText(for fix: GeoFix?) -> String? {
        guard let fix, let route else { return nil }
        return route.describe(RoutePoint(lat: fix.lat, lon: fix.lon)).text
    }

    /// D5: opens Apple Maps with a pin on the rider.
    func mapsURL(for request: SagRequest) -> URL? {
        guard let p = route?.riderPoint(for: request)
                ?? request.location.map({ RoutePoint(lat: $0.lat, lon: $0.lon) }) else { return nil }
        var label = "\(request.riderName) · Bib \(request.bib)"
        if let mile = request.mile { label += String(format: " · Mile %.1f", mile) }
        var parts = URLComponents(string: "https://maps.apple.com/")
        parts?.queryItems = [URLQueryItem(name: "ll", value: String(format: "%.6f,%.6f", p.lat, p.lon)),
                             URLQueryItem(name: "q", value: label)]
        return parts?.url
    }

    // MARK: Startup (A2: no login, no network needed)

    func bootstrap() async {
        guard store == nil else { return }
        do {
            let store = try DataStore()
            self.store = store
            let bundled = try Self.loadBundledGuides()
            let written = try await store.seedGuides(from: bundled)
            log.info("Seeded \(written) guides")
            try await reloadGuides()

            let started = Date()
            let embedder = try await Task.detached(priority: .userInitiated) { try await MiniLMEmbedder.load() }.value
            modelLoadSeconds = Date().timeIntervalSince(started)
            self.embedder = embedder
            let report = try await store.syncPhrases(guides: Array(guides.values), embedder: embedder)
            log.info("Phrases embedded \(report.embedded) of \(report.total)")

            tokens = store.observeRequestsAndDispatches { [weak self] in
                Task { @MainActor in await self?.reloadRequests() }
            }
            await reloadRequests()
            isReady = true
            location.refresh()
            startSyncIfConfigured()
            await runReadinessChecks()
        } catch {
            startupError = error.localizedDescription
            log.error("Startup failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    nonisolated static func loadBundledGuides() throws -> [Guide] {
        guard let url = Bundle.main.url(forResource: "guides", withExtension: "json") else { return [] }
        return try JSONDecoder.sag.decode([Guide].self, from: Data(contentsOf: url))
    }

    private func reloadGuides() async throws {
        guard let store else { return }
        guides = Dictionary(uniqueKeysWithValues: try await store.allGuides().map { ($0.id, $0) })
    }

    // MARK: Search (S1 to S4, S8, S9)

    func search(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let store, let embedder else { lastSearch = nil; return }
        let start = Date()
        do {
            let vector = try await embedder.embed(trimmed)
            let parts = filterByCarriedParts ? Array(carriedParts) : nil
            let hits = try await store.nearestPhrases(to: vector, limit: searchConfig.phraseLimit, carriedParts: parts)
            let ranked = rankGuides(hits, config: searchConfig)
            let ms = Date().timeIntervalSince(start) * 1000
            log.info("Search took \(ms, format: .fixed(precision: 1)) ms")
            lastSearch = SearchOutcome(query: trimmed, results: ranked, milliseconds: ms)
            keywordResults = try await store.keywordGuides(trimmed, limit: searchConfig.phraseLimit)
        } catch {
            lastSearch = SearchOutcome(query: trimmed, results: [], milliseconds: 0)
            userMessage = "Search failed. You can still request SAG."
            log.error("Search failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: Rider requests (R1 to R8)

    var hasOpenRequest: Bool {
        guard let myRequest else { return false }
        return isRequestOpen(intent: myRequest.intent, dispatch: myDispatch)
    }

    /// R1/R2: saves locally at once, online or offline. R7: one open request.
    func requestSag(note: String, guideId: String?) async {
        guard let store else { return }
        if hasOpenRequest { userMessage = "You already have an open request."; return }
        location.refresh()
        let fix = location.lastFix
        let now = Date()
        let request = SagRequest(
            id: "request::" + UUID().uuidString.lowercased(), riderId: username, riderName: riderName, bib: bib,
            intent: .needsHelp, note: note, guideId: guideId, location: fix,
            mile: positionMile(fix), createdAt: now, updatedAt: now)
        do {
            try await store.saveRequest(request)
            if fix == nil { userMessage = "Saved without a location. Still trying to get one." }
            await reloadRequests()
        } catch {
            userMessage = "Could not save the request. Try again."
            log.error("Save request failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func updateNote(_ note: String) async {
        guard var request = myRequest, let store else { return }
        request.note = note
        request.updatedAt = Date()
        try? await store.saveRequest(request)
    }

    /// R6: "I'm rolling again".
    func rollingAgain() async {
        guard var request = myRequest, let store else { return }
        request.intent = .rollingAgain
        request.updatedAt = Date()
        try? await store.saveRequest(request)
        location.stopTracking()
        await reloadRequests()
    }

    /// R9: removes a finished request's status message from this phone.
    func clearStatus() async {
        guard let request = myRequest, myStatus?.canClear == true, let store else { return }
        do {
            try await store.markCleared(requestId: request.id)
        } catch {
            userMessage = "Could not clear the message. Try again."
            log.error("Clear status failed: \(error.localizedDescription, privacy: .public)")
        }
        await reloadRequests()
    }

    /// R3/R8: newer location for an open request. A missing fix is filled in later.
    func updateLocation(_ fix: GeoFix) async {
        guard hasOpenRequest, var request = myRequest, let store else { return }
        if let old = request.location, old.capturedAt >= fix.capturedAt { return }
        request.location = fix
        request.mile = positionMile(fix)
        request.updatedAt = Date()
        try? await store.saveRequest(request)
    }

    private func positionMile(_ fix: GeoFix?) -> Double? {
        guard let fix, let route else { return nil }
        return route.describe(RoutePoint(lat: fix.lat, lon: fix.lon)).mile
    }

    // MARK: Dispatch (D1 to D4)

    func perform(_ action: DispatchAction, on row: DispatchRow, driverName: String? = nil, eta: Int? = nil) async {
        guard let store else { return }
        var dispatch = row.dispatch ?? Dispatch(id: row.request.dispatchId, requestId: row.request.id,
                                                riderId: row.request.riderId, state: .received,
                                                driverName: nil, etaMinutes: nil, updatedAt: Date())
        dispatch.state = action.resultingState
        if let driverName, !driverName.isEmpty { dispatch.driverName = driverName }
        if let eta { dispatch.etaMinutes = eta }
        dispatch.updatedAt = Date()
        do { try await store.saveDispatch(dispatch) } catch { userMessage = "Could not save. Try again." }
        await reloadRequests()
    }

    /// D4: one tap to acknowledge "Stand down driver".
    func acknowledgeStandDown(_ row: DispatchRow) async {
        await perform(.close, on: row)
    }

    // MARK: Reload

    func reloadRequests() async {
        guard let store else { return }
        do {
            switch role {
            case .rider:
                let mine = try await store.allRequests(riderId: username)
                // Prefer the open one; otherwise the most recent.
                var chosen: SagRequest? = mine.first
                var chosenDispatch: Dispatch? = nil
                for r in mine {
                    let d = try await store.dispatch(id: r.dispatchId)
                    if isRequestOpen(intent: r.intent, dispatch: d) { chosen = r; chosenDispatch = d; break }
                    if r.id == chosen?.id { chosenDispatch = d }
                }
                // R9: a cleared message stays gone; older requests don't resurface.
                if let c = chosen, !isRequestOpen(intent: c.intent, dispatch: chosenDispatch),
                   try await store.isCleared(requestId: c.id) {
                    chosen = nil
                    chosenDispatch = nil
                }
                myRequest = chosen
                myDispatch = chosenDispatch
                if let chosen {
                    myStatus = riderStatus(intent: chosen.intent, isPushed: try await isPushed(chosen),
                                           dispatch: chosenDispatch)
                    // Here rather than in requestSag, so tracking also resumes
                    // when the app restarts with a request still open.
                    if isRequestOpen(intent: chosen.intent, dispatch: chosenDispatch) {
                        location.startTracking()
                    } else {
                        location.stopTracking()
                    }
                } else {
                    location.stopTracking()
                    myStatus = nil
                }
            case .sag:
                board = dispatchBoard(requests: try await store.allRequests(), dispatches: try await store.allDispatches())
            }
            lastSync = try await store.lastSyncTime()
        } catch {
            log.error("Reload failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Section 5: from the replicator's pending-document check and the
    /// persisted pushed revision. Never from network reachability.
    private func isPushed(_ request: SagRequest) async throws -> Bool {
        guard let store, let (_, rev) = try await store.request(id: request.id), let rev else { return false }
        if try await store.pushedRevision(requestId: request.id) == rev { return true }
        if sync?.isPending(requestId: request.id) == false {
            try await store.markPushed(requestId: request.id, revisionID: rev)
            return true
        }
        return false
    }

    // MARK: Sync

    var hasCredentials: Bool { Keychain.password(for: username) != nil }

    func signIn(password: String) {
        Keychain.setPassword(password, for: username)
        startSyncIfConfigured()
    }

    func signOut() {
        Keychain.deletePassword(for: username)
        stopSync()
        syncState = config.endpointURL == nil ? .notConfigured : .signedOut
    }

    /// Dropping `sync` makes its late state callbacks no-ops.
    private func stopSync() {
        let old = sync
        sync = nil
        old?.stop()
    }

    func startSyncIfConfigured() {
        guard let store else { return }
        guard let endpoint = config.endpointURL else { syncState = .notConfigured; return }
        guard let password = Keychain.password(for: username) else {
            // The user name may have changed: don't keep syncing as the old user.
            stopSync()
            syncState = .signedOut
            return
        }
        let sync = self.sync ?? SyncService(store: store)
        sync.onStateChange = { [weak self, weak sync] state in
            Task { @MainActor in
                guard let self, let sync, self.sync === sync else { return }
                self.syncState = state
            }
        }
        sync.onDocumentsReplicated = { [weak self] in
            Task { @MainActor in
                try? await self?.reloadGuides()
                await self?.reloadRequests()
            }
        }
        self.sync = sync
        sync.start(endpoint: endpoint, username: username, password: password)
    }

    // MARK: A1: Ready for offline

    func runReadinessChecks() async {
        var checks: [ReadinessCheck] = []
        let guideCount = guides.count
        checks.append(ReadinessCheck(title: "Guides on this phone", ok: guideCount >= 40, detail: "\(guideCount) guides"))
        if let store, let embedder {
            let stats = (try? await store.phraseStats(modelId: embedder.modelId)) ?? (total: 0, embedded: 0)
            let expected = guides.values.reduce(0) { $0 + $1.phrases.count }
            checks.append(ReadinessCheck(title: "Every phrase embedded", ok: stats.embedded == expected && expected > 0,
                                         detail: "\(stats.embedded) of \(expected)"))
        } else {
            checks.append(ReadinessCheck(title: "Every phrase embedded", ok: false, detail: "Model not loaded"))
        }
        checks.append(ReadinessCheck(title: "Search model loaded", ok: embedder != nil,
                                     detail: modelLoadSeconds.map { String(format: "Loaded in %.1f s", $0) } ?? "Not loaded"))
        await search("chain keeps falling off")
        let top = lastSearch?.results.first?.guideId
        checks.append(ReadinessCheck(title: "Test search passes", ok: top == "guide::chain-drop-inner",
                                     detail: top.map { "Top result: \(guides[$0]?.title ?? $0)" } ?? "No result"))
        lastSearch = nil
        keywordResults = []
        checks.append(ReadinessCheck(title: "Route on this phone", ok: route != nil,
                                     detail: route.map { String(format: "%.1f miles", $0.totalMiles) } ?? "Route file missing"))
        checks.append(ReadinessCheck(title: "Location allowed", ok: location.isAllowed || location.isDemo,
                                     detail: location.isDemo ? "Demo location is on" : (location.isAllowed ? "Allowed" : "Not allowed yet")))
        let syncDetail = lastSync.map { "Last sync \($0.formatted(date: .omitted, time: .shortened))" } ?? syncState.label
        checks.append(ReadinessCheck(title: "Last sync", ok: lastSync != nil, detail: syncDetail))
        readiness = checks
    }

    // MARK: Reset demo (M4)

    func resetDemo() async {
        guard let store else { return }
        let start = Date()
        location.stopTracking()
        try? await store.resetDemo()
        lastSearch = nil
        keywordResults = []
        location.demoMile = 62.4
        await reloadRequests()
        userMessage = String(format: "Demo reset in %.1f s", Date().timeIntervalSince(start))
    }
}
