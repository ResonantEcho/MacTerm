// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacTerm",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MacTermCore"),
        .executableTarget(name: "MacTerm", dependencies: ["MacTermCore"]),
        .executableTarget(name: "mt-connect", dependencies: ["MacTermCore"]),
        .testTarget(name: "MacTermCoreTests", dependencies: ["MacTermCore"])
    ]
)
