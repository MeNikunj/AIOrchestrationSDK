// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AIOrchestratorSDK",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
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
            dependencies: []),
        .executableTarget(
            name: "AIScanner",
            dependencies: ["AIOrchestratorSDK"])
    ]
)
