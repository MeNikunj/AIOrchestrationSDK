//
//  ScreenshotAnalyzer.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

#if canImport(UIKit)
import UIKit

public class ScreenshotAnalyzer {
    public static let shared = ScreenshotAnalyzer()
    
    private var isEnabled = true
    private var capturedScreenshots: [UIImage] = []
    private let maxScreenshots = 10
    
    private init() {}
    
    // MARK: - Enable/Disable
    public func enable() {
        isEnabled = true
        print("[ScreenshotAnalyzer] ✅ Screenshot analysis enabled")
    }
    
    public func disable() {
        isEnabled = false
        print("[ScreenshotAnalyzer] ⏸ Screenshot analysis disabled")
    }
    
    // MARK: - Navigation Tracking
    public func captureOnNavigation(type: NavigationType, viewController: UIViewController) {
        guard isEnabled else { return }
        
        print("[ScreenshotAnalyzer] 📸 Capturing screenshot for \(type.rawValue) navigation")
        
        // Delay to ensure UI is fully rendered
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.captureAndAnalyze(viewController: viewController, navigationType: type)
        }
    }
    
    private func captureAndAnalyze(viewController: UIViewController, navigationType: NavigationType) {
        guard let window = UIApplication.shared.windows.first(where: { $0.isKeyWindow }),
              let screenshot = captureScreen(window) else {
            print("[ScreenshotAnalyzer] ❌ Failed to capture screenshot")
            return
        }
        
        // Store screenshot
        capturedScreenshots.append(screenshot)
        if capturedScreenshots.count > maxScreenshots {
            capturedScreenshots.removeFirst()
        }
        
        // Convert to base64
        guard let imageData = screenshot.jpegData(compressionQuality: 0.8) else {
            print("[ScreenshotAnalyzer] ❌ Failed to convert screenshot to data")
            return
        }
        
        let base64String = imageData.base64EncodedString()
        
        print("[ScreenshotAnalyzer] 📤 Sending screenshot to AI for analysis...")
        print("[ScreenshotAnalyzer] Navigation Type: \(navigationType.rawValue)")
        print("[ScreenshotAnalyzer] View Controller: \(String(describing: type(of: viewController)))")
        
        // Analyze with Gemini
        GeminiAIService.shared.analyzeUIScreenshot(imageBase64: base64String) { result in
            switch result {
            case .success(let analysis):
                DispatchQueue.main.async {
                    print("\n[ScreenshotAnalyzer] 🤖 UI Analysis for \(navigationType.rawValue):")
                    print("=" * 60)
                    print("Screen: \(String(describing: type(of: viewController)))")
                    print("Navigation: \(navigationType.rawValue)")
                    print("\n\(analysis)")
                    print("=" * 60)
                }
            case .failure(let error):
                print("[ScreenshotAnalyzer] ❌ AI analysis failed: \(error.localizedDescription)")
            }
        }
    }
    
    private func captureScreen(_ view: UIView) -> UIImage? {
        let renderer = UIGraphicsImageRenderer(bounds: view.bounds)
        return renderer.image { context in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
    }
    
    // MARK: - Navigation Types
    public enum NavigationType: String {
        case push = "Push"
        case pop = "Pop"
        case present = "Present"
        case dismiss = "Dismiss"
        case back = "Back"
    }
}

// MARK: - UIViewController Extension for Easy Integration
public extension UIViewController {
    func aiCaptureOnAppear() {
        ScreenshotAnalyzer.shared.captureOnNavigation(type: .push, viewController: self)
    }
    
    func aiCaptureOnDisappear() {
        ScreenshotAnalyzer.shared.captureOnNavigation(type: .pop, viewController: self)
    }
}
#else
// Screenshot analysis is only available on platforms that support UIKit.
public class ScreenshotAnalyzer {
    public static let shared = ScreenshotAnalyzer()
    private init() {}

    public func enable() {
        print("[ScreenshotAnalyzer] ℹ️ Screenshot analysis is not available on this platform")
    }

    public func disable() {}

    public enum NavigationType: String {
        case push = "Push"
        case pop = "Pop"
        case present = "Present"
        case dismiss = "Dismiss"
        case back = "Back"
    }
}
#endif