// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "NotchBuddy",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "NotchBuddy", targets: ["NotchBuddy"])
    ],
    targets: [
        .executableTarget(
            name: "NotchBuddy",
            path: "Sources/NotchBuddy"
        )
    ]
)
