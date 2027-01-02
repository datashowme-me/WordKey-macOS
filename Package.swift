// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Fountype",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Fountype", targets: ["Fountype"])
    ],
    targets: [
        .executableTarget(
            name: "Fountype",
            path: "Sources/Fountype"
        )
    ]
)
