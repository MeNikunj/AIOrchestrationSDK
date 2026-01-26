//
//  main.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

import Foundation
import AIOrchestratorSDK

// AIScanner - Scanner Target Entry Point

print("""
╔══════════════════════════════════════════════════════════════╗
║                  AI ORCHESTRATOR SCANNER                     ║
║                      Version 1.0.0                           ║
╚══════════════════════════════════════════════════════════════╝
""")

// Get command line arguments
let arguments = CommandLine.arguments

guard arguments.count >= 3 else {
    print("""
    
    Usage: AIScanner <project-path> <project-name>
    
    Example: AIScanner /Users/yourname/MyApp MyApp
    
    """)
    exit(1)
}

let projectPath = arguments[1]
let projectName = arguments[2]

print("\n[Scanner] 📂 Project Path: \(projectPath)")
print("[Scanner] 📦 Project Name: \(projectName)")
print("\n" + String(repeating: "=", count: 60))

// Verify path exists
let fileManager = FileManager.default
guard fileManager.fileExists(atPath: projectPath) else {
    print("\n[Scanner] ❌ Error: Project path does not exist!")
    print("[Scanner] Path: \(projectPath)")
    exit(1)
}

print("\n[Scanner] ✅ Project path verified")
print("[Scanner] 🚀 Starting scan...\n")

// Run the scanner
ProjectScanner.shared.scanProject(at: projectPath, projectName: projectName)

print("\n" + String(repeating: "=", count: 60))
print("\n[Scanner] ✅ Scan completed successfully!")
print("""

📋 Summary:
   • Button mapping stored in SDK
   • Test cases generated in 'AI Test Cases' folder
   • Ready for runtime orchestration

Next steps:
   1. Import AIOrchestratorSDK in your app
   2. Initialize with: AIOrchestrator.shared.initialize(apiKey: "YOUR_KEY")
   3. Run your app to start UX monitoring

""")

exit(0)
