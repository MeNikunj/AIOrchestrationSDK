// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AIOrchestrationSDK",
    platforms: [
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "AIOrchestrationSDK",
            targets: ["AIOrchestrationSDK"]),
    ],
    dependencies: [
        // Add dependencies here if needed
    ],
    targets: [
        .target(
            name: "AIOrchestrationSDK",
            dependencies: [],
            path: "Sources/AIOrchestrationSDK",
            linkerSettings: [
                .linkedFramework("UIKit"),
                .linkedFramework("Foundation")
            ]
        ),
        .testTarget(
            name: "AIOrchestrationSDK",
            dependencies: ["AIOrchestrationSDK"]),
    ]
)
