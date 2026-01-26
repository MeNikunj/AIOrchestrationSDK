// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AIOrchestratorSDK",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "AIOrchestratorSDK",
            targets: ["AIOrchestratorSDK"]),
        .executable(
            name: "AIScanner",
            targets: ["AIScanner"])
    ],
    targets: [
        .target(
            name: "AIOrchestratorSDK",
            dependencies: [],
            path: "Sources/AIOrchestrationSDK"
        ),
        .executableTarget(
            name: "AIScanner",
            dependencies: ["AIOrchestratorSDK"],
            path: "Sources/AIScanner"
        )
    ]
)
