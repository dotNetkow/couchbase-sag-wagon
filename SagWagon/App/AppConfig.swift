import Foundation

/// Endpoint settings from the git-ignored `AppConfig.plist`
/// (copy `AppConfig.example.plist`). Passwords are never here: riders and
/// dispatchers type them in the app and they live in the Keychain.
struct AppConfig {
    var endpointURL: URL?
    var sagPhoneNumber: String
    var eventName: String

    static let shared: AppConfig = load()

    static func load(bundle: Bundle = .main) -> AppConfig {
        let url = bundle.url(forResource: "AppConfig", withExtension: "plist")
            ?? bundle.url(forResource: "AppConfig.example", withExtension: "plist")
        var dict: [String: Any] = [:]
        if let url, let data = try? Data(contentsOf: url),
           let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
            dict = plist
        }
        let endpoint = (dict["EndpointURL"] as? String).flatMap { s -> URL? in
            let trimmed = s.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, !trimmed.contains("YOUR-ENDPOINT") else { return nil }
            return URL(string: trimmed)
        }
        return AppConfig(endpointURL: endpoint,
                         sagPhoneNumber: dict["SagPhoneNumber"] as? String ?? "555-0100",
                         eventName: dict["EventName"] as? String ?? "Cheddar Crossing 100")
    }
}
