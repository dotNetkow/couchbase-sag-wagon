import Foundation

/// Turns text into a vector. Behind a protocol so the model can be swapped
/// (section 3). Implementations must work with no network.
protocol Embedder: Sendable {
    /// Stored on each phrase document. Changing it triggers re-embedding.
    var modelId: String { get }
    var dimensions: Int { get }
    func embed(_ texts: [String]) async throws -> [[Float]]
}

extension Embedder {
    func embed(_ text: String) async throws -> [Float] {
        guard let v = try await embed([text]).first else { throw EmbedderError.emptyResult }
        return v
    }
}

enum EmbedderError: LocalizedError {
    case modelMissing
    case emptyResult
    case wrongDimensions(Int)

    var errorDescription: String? {
        switch self {
        case .modelMissing:
            return "The search model is missing from this build. Run scripts/fetch-model.sh and rebuild."
        case .emptyResult: return "The search model returned nothing."
        case .wrongDimensions(let n): return "The search model returned \(n) numbers instead of 384."
        }
    }
}
