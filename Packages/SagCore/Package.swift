// swift-tools-version: 6.0
// Pure product logic for SAG Wagon. No SwiftUI, no Couchbase types, so it
// can be unit tested on its own (`swift test` in this folder).
import PackageDescription

let package = Package(
    name: "SagCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [
        .library(name: "SagCore", targets: ["SagCore"])
    ],
    targets: [
        .target(name: "SagCore"),
        .testTarget(name: "SagCoreTests", dependencies: ["SagCore"])
    ],
    swiftLanguageModes: [.v5]
)
