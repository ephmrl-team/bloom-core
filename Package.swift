// swift-tools-version: 6.2
import PackageDescription

let sharedSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .swiftLanguageMode(.v5),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("StrictConcurrency"),
]

let package = Package(
    name: "BloomCore",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "BloomCore", targets: ["BloomCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-collections.git", from: "1.6.0"),
        .package(url: "https://github.com/tesseract-one/Bip39.swift.git", from: "0.2.0"),
    ],
    targets: [
        .binaryTarget(
            name: "BloomRoot",
            url: "https://github.com/ephmrl-team/bloom-root/releases/download/v1.0.0-beta/BloomRoot.xcframework.zip",
            checksum: "9e0a82ad4020f75abca9ff147c85fab876eb57e7a3decd6f625d4503fddbf4e1"
        ),
        .target(
            name: "BloomCore",
            dependencies: [
                .product(name: "DequeModule", package: "swift-collections"),
                .product(name: "Bip39", package: "Bip39.swift"),
                "BloomRoot",
            ],
            path: "Sources/BloomCore",
            swiftSettings: sharedSettings
        ),
        .testTarget(
            name: "BloomCoreTests",
            dependencies: ["BloomCore"],
            path: "Tests/BloomCoreTests",
            swiftSettings: sharedSettings
        ),
    ]
)
