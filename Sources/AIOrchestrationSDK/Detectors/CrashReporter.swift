//
//  CrashReporter.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 25/01/26.
//

import Foundation

// Global pointer for async-safety
private var crashFilePointer: UnsafeMutablePointer<CChar>?

class CrashReporter {
    
    init() {
        setupSignalHandler()
    }
    
    private func setupSignalHandler() {
        let docsDir = FileManager.default.urls(for:.documentDirectory, in:.userDomainMask).first!
        let crashUrl = docsDir.appendingPathComponent("ai_pending_crash.json")
        
        // Convert path to C string for safe usage
        crashUrl.path.withCString { ptr in
            crashFilePointer = strdup(ptr)
        }
        
        signal(SIGABRT, unsafeSignalHandler)
        signal(SIGSEGV, unsafeSignalHandler)
        signal(SIGBUS, unsafeSignalHandler)
        signal(SIGILL, unsafeSignalHandler)
    }
    
    func checkAndUploadPendingCrash(apiKey: String?) {
        let docsDir = FileManager.default.urls(for:.documentDirectory, in:.userDomainMask).first!
        let crashUrl = docsDir.appendingPathComponent("ai_pending_crash.json")
        
        if FileManager.default.fileExists(atPath: crashUrl.path),
           let data = try? Data(contentsOf: crashUrl),
           let jsonString = String(data: data, encoding:.utf8),
           let apiKey = apiKey {
            
            print("💥 Pending crash detected. Analyzing...")
            
            let prompt = """
            Role: Senior iOS Systems Engineer.
            Task: Analyze this crash log.
            Input: \(jsonString)
            Output Requirement: Explain the crash in plain English and suggest a fix.
            """
            
            GeminiService.sendTextPrompt(apiKey: apiKey, prompt: prompt)
            
            // Cleanup
            try? FileManager.default.removeItem(at: crashUrl)
        }
    }
}

// C-Function for Signal Handling (Async-Safe)
func unsafeSignalHandler(signal: Int32) {
    if let path = crashFilePointer {
        let fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0o666)
        if fd >= 0 {
            // Minimal Write
            let message = "{\"signal\": \(signal), \"timestamp\": \(Date().timeIntervalSince1970)}"
            message.withCString { msgPtr in
                write(fd, msgPtr, strlen(msgPtr))
            }
            close(fd)
        }
    }
    exit(signal)
}
