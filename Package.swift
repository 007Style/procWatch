// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "procWatch",
    platforms: [.macOS(.v13)],
    targets: [
        .target(
            name: "procWatchCore",
            path: "Sources/procWatchCore"
        ),
        .executableTarget(
            name: "procWatch",
            dependencies: ["procWatchCore"],
            path: "Sources/procWatch"
        ),
        .testTarget(
            name: "procWatchTests",
            dependencies: ["procWatchCore"],
            path: "Tests/procWatchTests"
        )
    ]
)
