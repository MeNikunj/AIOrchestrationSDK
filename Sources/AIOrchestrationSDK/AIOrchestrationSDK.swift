import UIKit

public class AIOrchestrator {
    public static let shared = AIOrchestrator()
    private var apiKey: String?
    
    // Detectors
    private let rageTapDetector = RageTapDetector()
    private let freezeDetector = UIFreezeDetector()
    private let crashReporter = CrashReporter()
    private let navMonitor = NavigationMonitor()
    
    private init() {}
    
    public func configure(apiKey: String) {
        self.apiKey = apiKey
        print("🤖 AIOrchestrator Configured")
        
        // Start detectors
        rageTapDetector.start()
        freezeDetector.start()
        navMonitor.start()
        
        // Check for previous crash
        crashReporter.checkAndUploadPendingCrash(apiKey: apiKey)
    }
    
    public func analyzeIssue(type: String, context:, screenshot: UIImage?) {
        guard let apiKey = apiKey else { return }
        GeminiService.analyze(apiKey: apiKey, type: type, context: context, screenshot: screenshot)
    }
}
