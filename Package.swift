// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Thumb",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Thumb"),
        .testTarget(name: "ThumbTests", dependencies: ["Thumb"]),
    ]
)
