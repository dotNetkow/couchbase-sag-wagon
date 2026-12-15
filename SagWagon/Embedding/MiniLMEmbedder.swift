import Embeddings
import Foundation

/// all-MiniLM-L6-v2 run on device with swift-embeddings (MLTensor), loaded
/// from the `MiniLM` folder bundled in the app. Nothing is downloaded at run
/// time: `Bert.loadModelBundle(from: URL)` reads local files only.
final class MiniLMEmbedder: Embedder, @unchecked Sendable {
    let modelId = "all-MiniLM-L6-v2"
    let dimensions = 384

    private let bundle: Bert.ModelBundle
    private let options = EncodeOptions(maxLength: 256, postProcess: .meanPool(normalize: true))

    private init(bundle: Bert.ModelBundle) { self.bundle = bundle }

    /// Folder with config.json, model.safetensors, tokenizer.json, vocab.txt...
    static var bundledModelURL: URL? { Bundle.main.url(forResource: "MiniLM", withExtension: nil) }

    static func load(from folder: URL? = bundledModelURL) async throws -> MiniLMEmbedder {
        guard let folder, FileManager.default.fileExists(atPath: folder.appendingPathComponent("model.safetensors").path)
        else { throw EmbedderError.modelMissing }
        let bundle = try await Bert.loadModelBundle(from: folder)
        return MiniLMEmbedder(bundle: bundle)
    }

    func embed(_ texts: [String]) async throws -> [[Float]] {
        var out: [[Float]] = []
        out.reserveCapacity(texts.count)
        // One at a time: phrases are short, and single encodes avoid padding
        // effects so the phone and the eval script produce the same vectors.
        for text in texts {
            let tensor = try bundle.encode(text, options: options)
            let scalars = await tensor.cast(to: Float.self).shapedArray(of: Float.self).scalars
            guard scalars.count == dimensions else { throw EmbedderError.wrongDimensions(scalars.count) }
            out.append(scalars)
        }
        return out
    }
}
