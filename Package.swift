// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "itsyclaude",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "itsyclaude",
            path: "Sources/itsyclaude"
        )
    ]
)
