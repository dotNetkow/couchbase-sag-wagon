import Foundation

/// One nearest-phrase hit from the vector index.
public struct PhraseHit: Equatable, Sendable {
    public var guideId: String
    public var distance: Double
    public var text: String

    public init(guideId: String, distance: Double, text: String = "") {
        self.guideId = guideId; self.distance = distance; self.text = text
    }
}

public struct RankedGuide: Equatable, Sendable {
    public var guideId: String
    /// Best (smallest) cosine distance among this guide's phrases.
    public var distance: Double
    /// The phrase that matched best, for the debug screen.
    public var matchedPhrase: String

    public init(guideId: String, distance: Double, matchedPhrase: String) {
        self.guideId = guideId; self.distance = distance; self.matchedPhrase = matchedPhrase
    }
}

public struct SearchConfig: Equatable, Sendable {
    /// Number of nearest phrases fetched from the index (section 7).
    public var phraseLimit: Int
    /// Number of guides shown (S1).
    public var maxGuides: Int
    /// Cosine distance above which a guide is not shown (S4). Chosen from the
    /// calibration queries in tools/search_eval; see docs/search-results.md.
    public var cutoff: Double

    public init(phraseLimit: Int = 15, maxGuides: Int = 3, cutoff: Double) {
        self.phraseLimit = phraseLimit; self.maxGuides = maxGuides; self.cutoff = cutoff
    }

    public static let `default` = SearchConfig(cutoff: SearchConfig.calibratedCutoff)

    /// Set from docs/search-results.md (calibration set, not Appendix B).
    public static let calibratedCutoff: Double = 0.55
}

/// Groups phrase hits by guide using each guide's best distance, drops
/// anything past the cutoff, and returns the best `maxGuides` (section 7, S4).
/// An empty result means "No good match".
public func rankGuides(_ hits: [PhraseHit], config: SearchConfig) -> [RankedGuide] {
    var best: [String: RankedGuide] = [:]
    for hit in hits {
        if let current = best[hit.guideId], current.distance <= hit.distance { continue }
        best[hit.guideId] = RankedGuide(guideId: hit.guideId, distance: hit.distance, matchedPhrase: hit.text)
    }
    return best.values
        .filter { $0.distance <= config.cutoff }
        .sorted { $0.distance == $1.distance ? $0.guideId < $1.guideId : $0.distance < $1.distance }
        .prefix(config.maxGuides)
        .map { $0 }
}

/// Words for the keyword baseline (S9): the rider's non-stop words, unique,
/// in order. The app runs one full-text MATCH per word and merges the hits
/// (Couchbase Lite's FTS rejects some OR queries; see docs/dx-notes.md).
public func keywordTerms(for text: String) -> [String] {
    let words = text.lowercased()
        .components(separatedBy: CharacterSet.alphanumerics.inverted)
        .filter { $0.count > 1 && !stopWords.contains($0) }
    var seen = Set<String>()
    return words.filter { seen.insert($0).inserted }
}

/// Merges per-word full-text hits: phrases matching more distinct words rank
/// first, then by the best FTS rank. Returns at most `maxGuides` guides.
public func mergeKeywordHits(_ perTerm: [[PhraseHit]], maxGuides: Int = 3) -> [RankedGuide] {
    var score: [String: (words: Int, rank: Double, phrase: String, guideId: String)] = [:]
    for hits in perTerm {
        var seenInTerm = Set<String>()
        for h in hits where seenInTerm.insert(h.text).inserted {
            var entry = score[h.text] ?? (0, .infinity, h.text, h.guideId)
            entry.words += 1
            entry.rank = min(entry.rank, h.distance)
            score[h.text] = entry
        }
    }
    let ordered = score.values.sorted {
        $0.words != $1.words ? $0.words > $1.words : ($0.rank != $1.rank ? $0.rank < $1.rank : $0.phrase < $1.phrase)
    }
    var out: [RankedGuide] = []
    var seen = Set<String>()
    for e in ordered where seen.insert(e.guideId).inserted {
        out.append(RankedGuide(guideId: e.guideId, distance: Double(e.words), matchedPhrase: e.phrase))
        if out.count == maxGuides { break }
    }
    return out
}

let stopWords: Set<String> = [
    "a", "an", "and", "are", "as", "at", "be", "but", "by", "for", "from", "has", "have", "i", "if",
    "in", "into", "is", "it", "its", "just", "me", "my", "now", "of", "on", "or", "so", "that", "the",
    "then", "there", "this", "to", "up", "was", "we", "what", "when", "where", "which", "who", "will",
    "with", "won", "you", "your", "keeps", "last", "like", "out", "off", "all", "can", "t", "s", "does",
    "do", "did", "not", "no", "got", "get", "after", "every", "time", "goes", "went", "am", "im",
]
