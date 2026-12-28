// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "SafeToWipe",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Core"),
        .executableTarget(name: "SafeToWipe", dependencies: ["Core"], path: "Sources/App"),
        .executableTarget(name: "safetowipe-cli", dependencies: ["Core"], path: "Sources/CLI"),
    ]
)
