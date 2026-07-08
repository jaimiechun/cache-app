// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RainCheckKit",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "RainCheckKit", targets: ["RainCheckKit"]),
        .executable(name: "raincheck-parse", targets: ["ParserCLI"]),
    ],
    targets: [
        .target(name: "RainCheckKit"),
        // CLI harness: lets us exercise the parser without Xcode
        // (`swift run raincheck-parse --selftest` or pipe a message in).
        .executableTarget(name: "ParserCLI", dependencies: ["RainCheckKit"]),
        .testTarget(name: "RainCheckKitTests", dependencies: ["RainCheckKit"]),
    ]
)
