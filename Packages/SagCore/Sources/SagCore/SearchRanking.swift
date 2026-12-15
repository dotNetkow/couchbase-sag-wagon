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

/// Builds a full-text query for the keyword baseline (S9): the non-stop words
/// of the rider's text joined with OR, so any shared word counts. Returns nil
/// if nothing searchable is left.
public func keywordQuery(for text: String) -> String? {
    let words = text.lowercased()
        .components(separatedBy: CharacterSet.alphanumerics.inverted)
        .filter { $0.count > 1 && !stopWords.contains($0) }
    var seen = Set<String>()
    let unique = words.filter { seen.insert($0).inserted }
    guard !unique.isEmpty else { return nil }
    return unique.joined(separator: " OR ")
}

let stopWords: Set<String> = [
    "a", "an", "and", "are", "as", "at", "be", "but", "by", "for", "from", "has", "have", "i", "if",
    "in", "into", "is", "it", "its", "just", "me", "my", "now", "of", "on", "or", "so", "that", "the",
    "then", "there", "this", "to", "up", "was", "we", "what", "when", "where", "which", "who", "will",
    "with", "won", "you", "your", "keeps", "last", "like", "out", "off", "all", "can", "t", "s", "does",
    "do", "did", "not", "no", "got", "get", "after", "every", "time", "goes", "went", "am", "im",
]
