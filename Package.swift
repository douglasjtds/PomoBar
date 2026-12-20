// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PomoBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "PomoBar",
            path: "Sources/PomoBar"
        ),
        .testTarget(
            name: "PomoBarTests",
            dependencies: ["PomoBar"],
            path: "Tests/PomoBarTests"
        )
    ]
)
