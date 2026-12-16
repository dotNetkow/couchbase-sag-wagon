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
        // Batches of 32 with an attention mask, so padding does not change
        // the mean-pooled vector. Much faster than one call per phrase.
        var start = 0
        while start < texts.count {
            let batch = Array(texts[start..<min(start + 32, texts.count)])
            let tensor = try bundle.batchEncode(batch, options: options)
            let scalars = await tensor.cast(to: Float.self).shapedArray(of: Float.self).scalars
            guard scalars.count == batch.count * dimensions else {
                throw EmbedderError.wrongDimensions(scalars.count / max(batch.count, 1))
            }
            for i in 0..<batch.count {
                out.append(Array(scalars[(i * dimensions)..<((i + 1) * dimensions)]))
            }
            start += batch.count
        }
        return out
    }
}
