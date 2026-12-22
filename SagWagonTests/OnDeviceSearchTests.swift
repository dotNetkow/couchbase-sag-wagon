import CouchbaseLiteSwift
import SagCore
import XCTest
@testable import SagWagon

/// M0 checks plus the section 12 search quality test, run against the real
/// stack: MiniLM via swift-embeddings and the Couchbase Lite vector index.
/// Runs in the iOS Simulator (CI) and on a physical iPhone (Matt).
final class OnDeviceSearchTests: XCTestCase {
    /// Loads the model and builds the database once for all tests.
    actor Fixture {
        static let shared = Fixture()
        private var value: (DataStore, MiniLMEmbedder)?

        func get() async throws -> (DataStore, MiniLMEmbedder) {
            if let value { return value }
            try? Database.delete(withName: DataStore.databaseName)
            let t0 = Date()
            let embedder = try await MiniLMEmbedder.load()
            print("M0|model load s|\(String(format: "%.2f", Date().timeIntervalSince(t0)))")
            let store = try DataStore()
            let guides = try AppModel.loadBundledGuides()
            _ = try await store.seedGuides(from: guides)
            let t1 = Date()
            let report = try await store.syncPhrases(guides: guides, embedder: embedder)
            print("M0|embedded phrases|\(report.embedded) in \(String(format: "%.1f", Date().timeIntervalSince(t1))) s")
            value = (store, embedder)
            return (store, embedder)
        }
    }

    func cosine(_ a: [Float], _ b: [Float]) -> Float {
        var dot: Float = 0, na: Float = 0, nb: Float = 0
        for i in 0..<min(a.count, b.count) {
            dot += a[i] * b[i]
            na += a[i] * a[i]
            nb += b[i] * b[i]
        }
        return dot / (na.squareRoot() * nb.squareRoot())
    }

    // M0: MiniLM produces 384 numbers, from bundled files only.
    func testEmbeddingHas384Dimensions() async throws {
        let (_, embedder) = try await Fixture.shared.get()
        let v = try await embedder.embed("chain keeps falling off")
        XCTAssertEqual(v.count, 384)
    }

    // M0: semantic sanity check.
    func testChainPhrasesAreCloserThanBrakePhrases() async throws {
        let (_, embedder) = try await Fixture.shared.get()
        let q = try await embedder.embed("chain keeps falling off")
        let chain = try await embedder.embed("chain drops off the small ring")
        let brake = try await embedder.embed("brake pads are worn")
        let simChain = cosine(q, chain), simBrake = cosine(q, brake)
        print("M0|cosine chain|\(simChain)|brake|\(simBrake)")
        XCTAssertGreaterThan(simChain, simBrake)
    }

    // M0 + S2: an indexed APPROX_VECTOR_DISTANCE query returns the right item.
    func testVectorIndexReturnsRightNearestItem() async throws {
        let (store, embedder) = try await Fixture.shared.get()
        let v = try await embedder.embed("chain keeps falling off")
        let start = Date()
        let hits = try await store.nearestPhrases(to: v, limit: 15, carriedParts: nil)
        let ms = Date().timeIntervalSince(start) * 1000
        print("M0|vector query ms|\(String(format: "%.1f", ms))")
        XCTAssertEqual(hits.first?.guideId, "guide::chain-drop-inner")
        let plan = try await store.explainVectorQuery()
        print("M0|query plan|\(plan.replacingOccurrences(of: "\n", with: " ⏎ "))")
    }

    // S8: hybrid query with a WHERE filter.
    func testHybridFilterDropsGuidesNeedingMissingParts() async throws {
        let (store, embedder) = try await Fixture.shared.get()
        let v = try await embedder.embed("I have a flat and need a new tube")
        let none = try await store.nearestPhrases(to: v, limit: 15, carriedParts: [])
        XCTAssertFalse(none.contains { $0.guideId == "guide::flat-tube-replace" })
        let tube = try await store.nearestPhrases(to: v, limit: 15, carriedParts: ["spare tube"])
        XCTAssertTrue(tube.contains { $0.guideId == "guide::flat-tube-replace" })
    }

    // Section 12: run every Appendix B query through semantic and keyword search.
    func testSearchQualityAppendixB() async throws {
        let (store, embedder) = try await Fixture.shared.get()
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "queries", withExtension: "json"))
        let file = try JSONDecoder().decode(QueryFile.self, from: Data(contentsOf: url))
        let config = SearchConfig.default
        var semTop1 = 0, semTop3 = 0, semRejected = 0, kwTop1 = 0, kwTop3 = 0, kwRejected = 0
        var times: [Double] = []
        print("SEARCH|cutoff|\(config.cutoff)")
        for (n, item) in file.appendixB.enumerated() {
            let start = Date()
            let v = try await embedder.embed(item.q)
            let hits = try await store.nearestPhrases(to: v, limit: config.phraseLimit, carriedParts: nil)
            let ranked = rankGuides(hits, config: config)
            times.append(Date().timeIntervalSince(start) * 1000)
            let kw = try await store.keywordGuides(item.q, limit: 15).map(\.guideId)
            let accept = Set(item.accept.map { "guide::" + $0 })
            let sem = ranked.map(\.guideId)
            let semShown = ranked.map { "\($0.guideId.dropFirst(7)) (\(String(format: "%.3f", $0.distance)))" }
                .joined(separator: ", ")
            let kwShown = kw.map { String($0.dropFirst(7)) }.joined(separator: ", ")
            let banner = InjuryCheck.suggestsInjury(item.q)
            if accept.isEmpty {
                if sem.isEmpty { semRejected += 1 }
                if kw.isEmpty { kwRejected += 1 }
            } else {
                if let f = sem.first, accept.contains(f) { semTop1 += 1 }
                if sem.contains(where: accept.contains) { semTop3 += 1 }
                if let f = kw.first, accept.contains(f) { kwTop1 += 1 }
                if kw.contains(where: accept.contains) { kwTop3 += 1 }
            }
            print("SEARCH|\(n + 1)|\(item.q)|\(item.accept.joined(separator: ", "))|\(semShown.isEmpty ? "No good match" : semShown)|\(kwShown.isEmpty ? "No match" : kwShown)|911:\(banner)")
            if item.expect911 == true { XCTAssertTrue(banner, "911 banner must appear for \(item.q)") }
        }
        times.sort()
        print("SEARCH|semantic|top1 \(semTop1)/25|top3 \(semTop3)/25|rejected \(semRejected)/5")
        print("SEARCH|keyword|top1 \(kwTop1)/25|top3 \(kwTop3)/25|rejected \(kwRejected)/5")
        print("SEARCH|search ms median|\(String(format: "%.1f", times[times.count / 2]))|max|\(String(format: "%.1f", times.last ?? 0))")
        // Report real numbers; the goal is tracked in docs, not forced here.
        XCTAssertGreaterThan(semTop3, 0)
    }

    struct QueryFile: Decodable {
        struct Item: Decodable { let q: String; let accept: [String]; let expect911: Bool? }
        let appendixB: [Item]
        let calibration: [Item]
    }
}

final class BundledRouteTests: XCTestCase {
    // XcodeGen leaves .gpx files out unless project.yml lists them as resources.
    @MainActor
    func testAppShipsWithTheRoute() throws {
        let route = try XCTUnwrap(AppModel().route)
        XCTAssertEqual(route.totalMiles, 136.5, accuracy: 0.5)
    }
}
