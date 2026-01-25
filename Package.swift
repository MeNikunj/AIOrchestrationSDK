// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AIOrchestratorSDK",
    platforms:,
    products:),
        // The plugin executable available to the host app
       .plugin(name: "AIOrchestratorScanner", targets:)
    ],
    dependencies:,
    targets:
        ),
        // 2. The Scanner Plugin (Glue between SPM and the Tool)
       .plugin(
            name: "AIOrchestratorScanner",
            capability:.command(
                intent:.custom(verb: "scan-ui", description: "Scans project for UI elements and generates AI metadata"),
                permissions:
            ),
            dependencies:
        ),
        // 3. The Executable Tool (Does the actual scanning)
       .executableTarget(
            name: "AIOrchestratorTool",
            dependencies:
        )
    ]
)
