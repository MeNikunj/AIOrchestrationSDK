//
//  AIOrchestratorScanner.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 25/01/26.
//

import Foundation
import PackagePlugin

@main
struct AIOrchestratorScanner: CommandPlugin {
    func performCommand(context: PluginContext, arguments:) async throws {
        // Locate the executable tool
        let tool = try context.tool(named: "AIOrchestratorTool")
        
        // Define output directory (e.g., project root/AI Test Cases)
        let outputDir = context.package.directory.appending("AI Test Cases")
        
        // Run the tool
        let process = try Process.run(
            URL(fileURLWithPath: tool.path.string),
            arguments:
        )
        process.waitUntilExit()
    }
}
