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
            url: "https://github.com/ephmrl-team/bloom-root/releases/download/v1.3.0-beta/BloomRoot.xcframework.zip",
            checksum: "c43ecdd3a8917fb65a33a9f368da485c8eec7c5a838527263adcacdbd347e97a"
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
