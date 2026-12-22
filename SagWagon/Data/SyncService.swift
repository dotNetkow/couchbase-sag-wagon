import CouchbaseLiteSwift
import Foundation
import os

/// Continuous replication with Capella App Services (section 8).
/// - guides: pull only (push filter rejects everything), remote wins.
/// - requests and dispatches: push and pull.
/// - guide_phrases and local_meta are never added.
/// The app works the same when this is never started.
final class SyncService: @unchecked Sendable {
    enum State: Equatable {
        case notConfigured
        case signedOut
        case stopped
        case connecting
        case idle
        case busy
        case offline
        case error(String)

        var label: String {
            switch self {
            case .notConfigured: return "Sync not set up"
            case .signedOut: return "Not signed in"
            case .stopped: return "Sync off"
            case .connecting: return "Connecting"
            case .idle: return "Up to date"
            case .busy: return "Syncing"
            case .offline: return "No connection. Will retry."
            case .error(let message): return message
            }
        }
    }

    private let store: DataStore
    private var replicator: Replicator?
    private var tokens: [ListenerToken] = []
    private let log = Logger(subsystem: "SagWagon", category: "sync")

    var onStateChange: (@Sendable (State) -> Void)?
    /// Called after a request revision is confirmed pushed, or a doc pulled.
    var onDocumentsReplicated: (@Sendable () -> Void)?

    init(store: DataStore) { self.store = store }

    func start(endpoint: URL, username: String, password: String) {
        stop()
        let guideConfig = {
            var c = CollectionConfiguration(collection: store.guides)
            c.pushFilter = { _, _ in false }          // pull only
            c.conflictResolver = RemoteWins()          // section 6: remote wins
            return c
        }()
        let collections = [guideConfig,
                           CollectionConfiguration(collection: store.requests),
                           CollectionConfiguration(collection: store.dispatches)]
        var config = ReplicatorConfiguration(collections: collections, target: URLEndpoint(url: endpoint))
        config.replicatorType = .pushAndPull
        config.continuous = true
        config.authenticator = BasicAuthenticator(username: username, password: password)
        // R8 (P1): keep replicating while background location keeps the app
        // running. VERIFY on device; see docs/ai-dlc/decisions.md.
        config.allowReplicatingInBackground = true
        config.heartbeat = 60

        let replicator = Replicator(config: config)
        tokens.append(replicator.addChangeListener { [weak self] change in
            self?.handle(change.status)
        })
        tokens.append(replicator.addDocumentReplicationListener { [weak self] replication in
            self?.handle(replication)
        })
        self.replicator = replicator
        replicator.start()
        log.info("Replicator started")
    }

    func stop() {
        tokens.forEach { $0.remove() }
        tokens = []
        replicator?.stop()
        replicator = nil
        onStateChange?(.stopped)
    }

    var isRunning: Bool { replicator != nil }

    /// Section 5: "pushed" comes from the replicator, never from reachability.
    /// Returns nil when the replicator can't say (not configured).
    func isPending(requestId: String) -> Bool? {
        guard let replicator else { return nil }
        return try? replicator.isDocumentPending(requestId, collection: store.requests)
    }

    private func handle(_ status: Replicator.Status) {
        let state: State
        if let error = status.error as NSError? {
            log.error("Replicator error \(error.code, privacy: .public)")
            if error.code == 401 || error.domain == "CouchbaseLite" && error.code == 10401 {
                state = .error("Sign-in rejected. Check user name and password.")
            } else {
                state = status.activity == .offline ? .offline : .error("Sync error \(error.code). Will retry.")
            }
        } else {
            switch status.activity {
            case .stopped: state = .stopped
            case .offline: state = .offline
            case .connecting: state = .connecting
            case .idle: state = .idle
            case .busy: state = .busy
            @unknown default: state = .busy
            }
        }
        if case .idle = state {
            Task { try? await store.recordSyncIdle() }
        }
        onStateChange?(state)
    }

    private func handle(_ replication: DocumentReplication) {
        let pushedRequestIds = replication.isPush
            ? replication.documents.filter { $0.error == nil && $0.collection == "requests" }.map(\.id)
            : []
        Task {
            for id in pushedRequestIds {
                // Record the revision that is now on the server, but only if no
                // newer local edit is still waiting to go.
                if isPending(requestId: id) == false, let (_, rev) = try await store.request(id: id), let rev {
                    try await store.markPushed(requestId: id, revisionID: rev)
                }
            }
            onDocumentsReplicated?()
        }
    }
}

/// Guides: the App Services copy always wins.
private struct RemoteWins: ConflictResolverProtocol {
    func resolve(conflict: Conflict) -> Document? { conflict.remoteDocument }
}
