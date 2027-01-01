// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "WordKeyMac",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "WordKey", targets: ["WordKeyMac"])
    ],
    targets: [
        .executableTarget(
            name: "WordKeyMac",
            path: "Sources/WordKeyMac"
        )
    ]
)
