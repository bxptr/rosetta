// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "rosetta",
    platforms: [.iOS(.v17)],
    products: [
        .library(
            name: "rosetta",
            targets: ["rosetta"]),
    ],
    dependencies: [
        .package(url: "https://github.com/google/GoogleDataTransport.git", from: "9.4.0"),
        .package(url: "https://github.com/google/gtm-session-fetcher.git", from: "3.3.0"),
        .package(url: "https://github.com/google/GoogleUtilities.git", from: "7.13.0"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "10.20.0"),
    ],
    targets: [
        .target(
            name: "rosetta",
            dependencies: [
                .product(name: "GoogleMLKitTextRecognition", package: "firebase-ios-sdk"),
                .product(name: "GoogleMLKitTextRecognitionCommon", package: "firebase-ios-sdk"),
            ],
            resources: [
                .process("Resources")
            ]
        ),
    ]
)
