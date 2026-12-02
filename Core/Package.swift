// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TextMateCore",
    platforms: [.macOS("15.0")],
    products: [.library(name: "TextMateCore", targets: ["TextMateCore"])],
    targets: [
        .target(name: "TextMateCore"),
        .testTarget(name: "TextMateCoreTests", dependencies: ["TextMateCore"]),
    ]
)
