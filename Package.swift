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
            url: "https://github.com/ephmrl-team/bloom-root/releases/download/v1.2.0-beta/BloomRoot.xcframework.zip",
            checksum: "dda8f50237a08d47797841f5384ead57827049c1e375ed86744a69bbed023ea9"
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
