//
//  CrashDetector.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

import Foundation

public class CrashDetector {
    public static let shared = CrashDetector()
    
    private let crashFileName = "PendingCrash.json"
    private var crashReported = false
    
    private init() {}
    
    // MARK: - Setup
    public func setup() {
        // Set up exception handler
        NSSetUncaughtExceptionHandler { exception in
            CrashDetector.shared.handleCrash(exception: exception)
        }
        
        // Set up signal handler
        signal(SIGABRT, signalHandler)
        signal(SIGILL, signalHandler)
        signal(SIGSEGV, signalHandler)
        signal(SIGFPE, signalHandler)
        signal(SIGBUS, signalHandler)
        signal(SIGPIPE, signalHandler)
        
        print("[CrashDetector] ✅ Crash detection initialized")
    }
    
    // MARK: - Check for Pending Crashes
    public func checkForPendingCrashes() {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        
        let crashFileURL = documentsPath.appendingPathComponent(crashFileName)
        
        if FileManager.default.fileExists(atPath: crashFileURL.path) {
            print("[CrashDetector] 🔍 Found pending crash report")
            
            do {
                let data = try Data(contentsOf: crashFileURL)
                if let crashData = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    analyzeCrash(crashData: crashData)
                }
                
                // Delete the crash file after reading
                try FileManager.default.removeItem(at: crashFileURL)
            } catch {
                print("[CrashDetector] ❌ Failed to read crash file: \(error)")
            }
        }
    }
    
    // MARK: - Handle Crash
    private func handleCrash(exception: NSException) {
        guard !crashReported else { return }
        crashReported = true
        
        print("[CrashDetector] 💥 CRASH DETECTED!")
        print("[CrashDetector] Exception: \(exception.name.rawValue)")
        print("[CrashDetector] Reason: \(exception.reason ?? "Unknown")")
        
        let crashData: [String: Any] = [
            "timestamp": Date().timeIntervalSince1970,
            "exception_name": exception.name.rawValue,
            "exception_reason": exception.reason ?? "Unknown",
            "call_stack": exception.callStackSymbols,
            "user_info": exception.userInfo ?? [:]
        ]
        
        saveCrashData(crashData)
    }
    
    private func saveCrashData(_ crashData: [String: Any]) {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        
        let crashFileURL = documentsPath.appendingPathComponent(crashFileName)
        
        do {
            let data = try JSONSerialization.data(withJSONObject: crashData, options: .prettyPrinted)
            try data.write(to: crashFileURL)
            print("[CrashDetector] ✅ Crash data saved for next launch")
        } catch {
            print("[CrashDetector] ❌ Failed to save crash data: \(error)")
        }
    }
    
    // MARK: - Analyze Crash
    private func analyzeCrash(crashData: [String: Any]) {
        print("[CrashDetector] 🔎 Analyzing crash with AI...")
        
        let crashReport = formatCrashReport(crashData)
        
        print("[CrashDetector] 📊 Crash Report:")
        print(crashReport)
        
        GeminiAIService.shared.analyzeCrash(crashData: crashReport) { result in
            switch result {
            case .success(let analysis):
                DispatchQueue.main.async {
                    print("\n[CrashDetector] 🤖 AI Crash Analysis:")
                    print("=" * 60)
                    print(analysis)
                    print("=" * 60)
                }
            case .failure(let error):
                print("[CrashDetector] ❌ AI analysis failed: \(error.localizedDescription)")
            }
        }
    }
    
    private func formatCrashReport(_ crashData: [String: Any]) -> String {
        var report = """
        CRASH REPORT
        ============
        
        """
        
        if let timestamp = crashData["timestamp"] as? TimeInterval {
            let date = Date(timeIntervalSince1970: timestamp)
            report += "Timestamp: \(date)\n"
        }
        
        if let exceptionName = crashData["exception_name"] as? String {
            report += "Exception: \(exceptionName)\n"
        }
        
        if let reason = crashData["exception_reason"] as? String {
            report += "Reason: \(reason)\n"
        }
        
        report += "\nCall Stack:\n"
        if let callStack = crashData["call_stack"] as? [String] {
            for (index, frame) in callStack.enumerated() {
                report += "\(index): \(frame)\n"
            }
        }
        
        if let userInfo = crashData["user_info"] as? [String: Any], !userInfo.isEmpty {
            report += "\nUser Info:\n"
            for (key, value) in userInfo {
                report += "\(key): \(value)\n"
            }
        }
        
        return report
    }
}

// MARK: - Signal Handler
private func signalHandler(signal: Int32) {
    var signalName = "Unknown"
    
    switch signal {
    case SIGABRT: signalName = "SIGABRT"
    case SIGILL: signalName = "SIGILL"
    case SIGSEGV: signalName = "SIGSEGV"
    case SIGFPE: signalName = "SIGFPE"
    case SIGBUS: signalName = "SIGBUS"
    case SIGPIPE: signalName = "SIGPIPE"
    default: break
    }
    
    print("[CrashDetector] 💥 Signal caught: \(signalName)")
    
    let crashData: [String: Any] = [
        "timestamp": Date().timeIntervalSince1970,
        "signal": signalName,
        "signal_code": signal
    ]
    
    if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
        let crashFileURL = documentsPath.appendingPathComponent("PendingCrash.json")
        
        if let data = try? JSONSerialization.data(withJSONObject: crashData, options: .prettyPrinted) {
            try? data.write(to: crashFileURL)
        }
    }
    
    exit(signal)
}
