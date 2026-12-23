import CouchbaseLiteSwift
import Foundation
import os
import SagCore

/// Everything that touches Couchbase Lite. Runs on its own serial queue
/// (an actor), never on the main thread (section 15).
actor DataStore {
    static let databaseName = "sagwagon"
    static let scopeName = "sag"

    let database: Database
    let guides: Collection
    let phrases: Collection        // local only: never added to the replicator
    let requests: Collection
    let dispatches: Collection
    let localMeta: Collection      // local only: pushed revisions, settings

    static let vectorIndexName = "phrase_vectors"
    static let ftsIndexName = "phrase_fts"

    private let log = Logger(subsystem: "SagWagon", category: "data")

    init() throws {
        // Must be called before the database is opened (section 3).
        try Extension.enableVectorSearch()
        database = try Database(name: Self.databaseName)
        guides = try database.createCollection(name: "guides", scope: Self.scopeName)
        phrases = try database.createCollection(name: "guide_phrases", scope: Self.scopeName)
        requests = try database.createCollection(name: "requests", scope: Self.scopeName)
        dispatches = try database.createCollection(name: "dispatches", scope: Self.scopeName)
        localMeta = try database.createCollection(name: "local_meta", scope: Self.scopeName)
        try Self.createIndexes(phrases: phrases, requests: requests)
    }

    private static func createIndexes(phrases: Collection, requests: Collection) throws {
        // Section 7: 384 dimensions, cosine, no encoding, 4 centroids probed in full.
        var vector = VectorIndexConfiguration(expression: "embedding", dimensions: 384, centroids: 4)
        vector.metric = .cosine
        vector.encoding = .none
        vector.numProbes = 4
        try phrases.createIndex(withName: vectorIndexName, config: vector)
        try phrases.createIndex(withName: ftsIndexName, config: FullTextIndexConfiguration(["text"]))
        try phrases.createIndex(withName: "phrase_guide", config: ValueIndexConfiguration(["guideId"]))
        try requests.createIndex(withName: "request_rider", config: ValueIndexConfiguration(["riderId", "createdAt"]))
    }

    // MARK: Guides

    /// Loads bundled guides on first launch, and newer bundled versions later.
    /// Never overwrites a guide App Services sent with an equal or newer version.
    func seedGuides(from bundled: [Guide]) throws -> Int {
        var written = 0
        try database.inBatch {
            for guide in bundled {
                if let existing = try guides.document(id: guide.id),
                   existing.int(forKey: "contentVersion") >= guide.contentVersion { continue }
                try guides.save(document: MutableDocument(id: guide.id, json: try Self.json(guide)))
                written += 1
            }
        }
        return written
    }

    func allGuides() throws -> [Guide] {
        try ids(in: "guides", orderBy: "title").compactMap { try guide(id: $0) }
    }

    /// Document IDs in a collection. Documents are then read with
    /// `document(id:)` and decoded from `toJSON()`, which keeps the
    /// result shape independent of how `SELECT *` names its key.
    private func ids(in collection: String, orderBy: String? = nil, whereClause: String? = nil,
                     parameters: Parameters? = nil) throws -> [String] {
        var sql = "SELECT META().id AS id FROM sag.\(collection)"
        if let whereClause { sql += " WHERE \(whereClause)" }
        if let orderBy { sql += " ORDER BY \(orderBy)" }
        let query = try database.createQuery(sql)
        if let parameters { query.parameters = parameters }
        return try query.execute().allResults().compactMap { $0.string(forKey: "id") }
    }

    func guide(id: String) throws -> Guide? {
        guard let doc = try guides.document(id: id) else { return nil }
        return try Self.decode(Guide.self, json: doc.toJSON(), id: id)
    }

    // MARK: Phrases and embeddings

    struct PhraseSyncReport { var embedded = 0; var removed = 0; var total = 0 }

    /// Makes sure every guide phrase has a vector from the current model.
    /// Vectors are derived data: recomputed when the text, guide version or
    /// model changes (section 6).
    func syncPhrases(guides list: [Guide], embedder: Embedder) async throws -> PhraseSyncReport {
        var report = PhraseSyncReport()
        var wanted = Set<String>()
        var pending: [(id: String, guide: Guide, text: String)] = []
        for guide in list {
            for (i, text) in guide.phrases.enumerated() {
                let id = "phrase::\(guide.slug)::\(i)"
                wanted.insert(id)
                if let doc = try phrases.document(id: id),
                   doc.string(forKey: "text") == text,
                   doc.string(forKey: "modelId") == embedder.modelId,
                   doc.int(forKey: "contentVersion") == guide.contentVersion,
                   doc.array(forKey: "embedding")?.count == embedder.dimensions { continue }
                pending.append((id, guide, text))
            }
        }
        report.total = wanted.count
        if !pending.isEmpty {
            let vectors = try await embedder.embed(pending.map(\.text))
            try database.inBatch {
                for (item, vector) in zip(pending, vectors) {
                    let doc = MutableDocument(id: item.id)
                    doc.setString(item.guide.id, forKey: "guideId")
                    doc.setString(item.text, forKey: "text")
                    doc.setArray(MutableArrayObject(data: item.guide.requiredParts), forKey: "requiredParts")
                    doc.setArray(MutableArrayObject(data: vector.map { Double($0) }), forKey: "embedding")
                    doc.setString(embedder.modelId, forKey: "modelId")
                    doc.setInt(item.guide.contentVersion, forKey: "contentVersion")
                    try phrases.save(document: doc)
                }
            }
            report.embedded = pending.count
        }
        // Remove phrases that no longer exist in any guide.
        let ids = try database.createQuery("SELECT META().id AS id FROM sag.guide_phrases").execute()
            .allResults().compactMap { $0.string(forKey: "id") }
        for id in ids where !wanted.contains(id) {
            try phrases.purge(id: id)
            report.removed += 1
        }
        return report
    }

    func phraseStats(modelId: String) throws -> (total: Int, embedded: Int) {
        let total = try database.createQuery("SELECT COUNT(*) AS n FROM sag.guide_phrases").execute()
            .allResults().first?.int(forKey: "n") ?? 0
        let q = try database.createQuery(
            "SELECT COUNT(*) AS n FROM sag.guide_phrases WHERE modelId = $model AND ARRAY_LENGTH(embedding) = 384")
        let params = Parameters()
        params.setString(modelId, forName: "model")
        q.parameters = params
        let embedded = try q.execute().allResults().first?.int(forKey: "n") ?? 0
        return (total, embedded)
    }

    // MARK: Search

    /// S2: nearest phrases from the vector index, using APPROX_VECTOR_DISTANCE
    /// with the same metric as the index. Optional S8 hybrid filter: only
    /// guides whose required parts the rider is carrying.
    func nearestPhrases(to vector: [Float], limit: Int, carriedParts: [String]?) throws -> [PhraseHit] {
        let distance = "APPROX_VECTOR_DISTANCE(embedding, $vector, \"COSINE\", 4)"
        var sql = "SELECT guideId, text, \(distance) AS distance FROM sag.guide_phrases"
        if carriedParts != nil {
            // Hybrid: a WHERE filter plus vector distance. No OR with the
            // vector function (section 7).
            sql += " WHERE EVERY part IN requiredParts SATISFIES ARRAY_CONTAINS($parts, part) END"
        }
        sql += " ORDER BY distance LIMIT \(limit)"
        let query = try database.createQuery(sql)
        let params = Parameters()
        params.setValue(vector.map { NSNumber(value: $0) }, forName: "vector")
        if let carriedParts { params.setValue(carriedParts, forName: "parts") }
        query.parameters = params
        return try query.execute().allResults().compactMap { row in
            guard let guideId = row.string(forKey: "guideId") else { return nil }
            return PhraseHit(guideId: guideId, distance: row.double(forKey: "distance"),
                             text: row.string(forKey: "text") ?? "")
        }
    }

    /// The query plan for the vector query, to confirm the index is used.
    func explainVectorQuery(dimensions: Int = 384) throws -> String {
        let query = try database.createQuery(
            "SELECT guideId, APPROX_VECTOR_DISTANCE(embedding, $vector, \"COSINE\", 4) AS distance " +
            "FROM sag.guide_phrases ORDER BY distance LIMIT 15")
        let params = Parameters()
        params.setValue([NSNumber](repeating: 0.05, count: dimensions), forName: "vector")
        query.parameters = params
        return try query.explain()
    }

    /// S9 keyword baseline: full-text search over the same phrases, one
    /// MATCH per word, merged by `mergeKeywordHits`.
    func keywordGuides(_ text: String, limit: Int) throws -> [RankedGuide] {
        var perTerm: [[PhraseHit]] = []
        for term in keywordTerms(for: text) {
            let query = try database.createQuery(
                "SELECT guideId, text, RANK(\(Self.ftsIndexName)) AS rank FROM sag.guide_phrases " +
                "WHERE MATCH(\(Self.ftsIndexName), $match) ORDER BY RANK(\(Self.ftsIndexName)) LIMIT \(limit)")
            let params = Parameters()
            params.setString(term, forName: "match")
            query.parameters = params
            // A word the FTS tokenizer drops (a stop word) can make MATCH fail; skip it.
            guard let rows = try? query.execute().allResults() else { continue }
            perTerm.append(rows.compactMap { row in
                guard let guideId = row.string(forKey: "guideId") else { return nil }
                return PhraseHit(guideId: guideId, distance: row.double(forKey: "rank"), text: row.string(forKey: "text") ?? "")
            })
        }
        return mergeKeywordHits(perTerm)
    }

    // MARK: Requests (rider side)

    func saveRequest(_ request: SagRequest) throws {
        try requests.save(document: MutableDocument(id: request.id, json: try Self.json(request)))
    }

    func request(id: String) throws -> (SagRequest, revisionID: String?)? {
        guard let doc = try requests.document(id: id) else { return nil }
        return (try Self.decode(SagRequest.self, json: doc.toJSON(), id: id), doc.revisionID)
    }

    /// All requests, newest first. On a rider's phone App Services only sends
    /// that rider's own; locally we still filter by rider.
    func allRequests(riderId: String? = nil) throws -> [SagRequest] {
        var params: Parameters?
        if let riderId {
            params = Parameters()
            params?.setString(riderId, forName: "rider")
        }
        return try ids(in: "requests", orderBy: "createdAt DESC",
                       whereClause: riderId == nil ? nil : "riderId = $rider", parameters: params)
            .compactMap { try request(id: $0)?.0 }
    }

    // MARK: Dispatches (SAG side)

    func saveDispatch(_ dispatch: Dispatch) throws {
        try dispatches.save(document: MutableDocument(id: dispatch.id, json: try Self.json(dispatch)))
    }

    func allDispatches() throws -> [String: Dispatch] {
        var out: [String: Dispatch] = [:]
        for id in try ids(in: "dispatches") {
            if let d = try dispatch(id: id) { out[id] = d }
        }
        return out
    }

    func dispatch(id: String) throws -> Dispatch? {
        guard let doc = try dispatches.document(id: id) else { return nil }
        return try Self.decode(Dispatch.self, json: doc.toJSON(), id: id)
    }

    // MARK: Pushed state (section 5: from the replicator, persisted)

    /// Records that this exact revision reached App Services.
    func markPushed(requestId: String, revisionID: String) throws {
        let doc = MutableDocument(id: "pushed::" + requestId)
        doc.setString(revisionID, forKey: "revisionID")
        doc.setString(SagDate.format(Date()), forKey: "at")
        try localMeta.save(document: doc)
    }

    func pushedRevision(requestId: String) throws -> String? {
        try localMeta.document(id: "pushed::" + requestId)?.string(forKey: "revisionID")
    }

    // MARK: Cleared status messages (R9)

    /// Local only: a rider may not delete requests on the server, and the SAG
    /// team keeps the record.
    func markCleared(requestId: String) throws {
        let doc = MutableDocument(id: "cleared::" + requestId)
        doc.setString(SagDate.format(Date()), forKey: "at")
        try localMeta.save(document: doc)
    }

    func isCleared(requestId: String) throws -> Bool {
        try localMeta.document(id: "cleared::" + requestId) != nil
    }

    func lastSyncTime() throws -> Date? {
        try localMeta.document(id: "sync")?.string(forKey: "lastIdle").flatMap(SagDate.parse)
    }

    func recordSyncIdle() throws {
        let doc = MutableDocument(id: "sync")
        doc.setString(SagDate.format(Date()), forKey: "lastIdle")
        try localMeta.save(document: doc)
    }

    // MARK: Demo reset

    /// Deletes requests, dispatches and pushed markers on this device.
    /// Purge (not delete) so nothing is pushed: the server copy is removed by
    /// scripts/purge-event-data.sh.
    func resetDemo() throws {
        try database.inBatch {
            for (collection, name) in [(requests, "requests"), (dispatches, "dispatches"), (localMeta, "local_meta")] {
                let ids = try database.createQuery("SELECT META().id AS id FROM sag.\(name)").execute()
                    .allResults().compactMap { $0.string(forKey: "id") }
                for id in ids { try collection.purge(id: id) }
            }
        }
    }

    // MARK: Change notifications

    nonisolated func observeRequestsAndDispatches(_ onChange: @escaping @Sendable () -> Void) -> [ListenerToken] {
        [requests.addChangeListener { _ in onChange() }, dispatches.addChangeListener { _ in onChange() }]
    }

    // MARK: JSON helpers

    static func json<T: Encodable>(_ value: T) throws -> String {
        let data = try JSONEncoder.sag.encode(value)
        // `_id` is the document ID, not a property.
        var dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        dict.removeValue(forKey: "_id")
        return String(decoding: try JSONSerialization.data(withJSONObject: dict), as: UTF8.self)
    }

    static func decode<T: Decodable>(_ type: T.Type, json: String, id: String) throws -> T {
        var dict = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] ?? [:]
        dict["_id"] = id
        return try decode(type, from: dict)
    }

    static func decode<T: Decodable>(_ type: T.Type, from dict: [String: Any]) throws -> T {
        try JSONDecoder.sag.decode(type, from: JSONSerialization.data(withJSONObject: dict))
    }
}
