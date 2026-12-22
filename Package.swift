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
            url: "https://github.com/ephmrl-team/bloom-root/releases/download/v1.2.2-beta/BloomRoot.xcframework.zip",
            checksum: "f474fcb63f30c39f914af5704b2f40df87a4646c4baa72583d43f7ef229fe55c"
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
