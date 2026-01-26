// This SDK is primarily iOS-focused, but some products (like the `AIScanner` CLI)
// may be built on macOS. Guard UIKit-dependent code so the package builds cross-platform.
#if canImport(UIKit)
import UIKit
import ObjectiveC.runtime
#endif

public class AIOrchestrator {
    public static let shared = AIOrchestrator()

    private var isInitialized = false

    private init() {}

    // MARK: - Initialize
    public func initialize(apiKey: String, enableScreenshotAnalysis: Bool = true) {
        guard !isInitialized else {
            print("[AIOrchestrator] ⚠️ Already initialized")
            return
        }

        print("[AIOrchestrator] 🚀 Initializing AI Orchestrator...")

        // Configure API Key
        AIConfigurationManager.shared.setGeminiAPIKey(apiKey)

        // Setup Crash Detection
        CrashDetector.shared.setup()

        // Check for pending crashes from previous session
        CrashDetector.shared.checkForPendingCrashes()

        // Start UX Monitoring
        UXListener.shared.startMonitoringUIFreeze()

        SwiftUIGestureInterceptor.shared.startMonitoring()
        SwiftUINavigationTracker.shared.startMonitoring()
        SwiftUIFreezeDetector.shared.startMonitoring()

        #if canImport(UIKit)
        // Setup Screenshot Analysis
        if enableScreenshotAnalysis {
            ScreenshotAnalyzer.shared.enable()
            setupNavigationInterception()
        } else {
            ScreenshotAnalyzer.shared.disable()
        }

        // Swizzle UIButton to track taps
        swizzleUIButtonTaps()
        #else
        if enableScreenshotAnalysis {
            print("[AIOrchestrator] ℹ️ Screenshot analysis is not available on this platform")
        }
        #endif

        isInitialized = true
        print("[AIOrchestrator] ✅ AI Orchestrator initialized successfully")
        print("[AIOrchestrator] Screenshot Analysis: \(enableScreenshotAnalysis ? "Enabled" : "Disabled")")
    }

    #if canImport(UIKit)
    // MARK: - Swizzle UIButton for Tap Detection
    private func swizzleUIButtonTaps() {
        let originalSelector = #selector(UIButton.sendAction(_:to:for:))
        let swizzledSelector = #selector(UIButton.ai_sendAction(_:to:for:))

        guard let originalMethod = class_getInstanceMethod(UIButton.self, originalSelector),
              let swizzledMethod = class_getInstanceMethod(UIButton.self, swizzledSelector) else {
            return
        }

        method_exchangeImplementations(originalMethod, swizzledMethod)
        print("[AIOrchestrator] ✅ UIButton tap tracking enabled")
    }

    // MARK: - Navigation Interception
    private func setupNavigationInterception() {
        // Swizzle UIViewController lifecycle methods
        swizzleViewControllerMethods()
    }

    private func swizzleViewControllerMethods() {
        // Swizzle viewDidAppear
        let originalViewDidAppear = #selector(UIViewController.viewDidAppear(_:))
        let swizzledViewDidAppear = #selector(UIViewController.ai_viewDidAppear(_:))

        if let originalMethod = class_getInstanceMethod(UIViewController.self, originalViewDidAppear),
           let swizzledMethod = class_getInstanceMethod(UIViewController.self, swizzledViewDidAppear) {
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }

        // Swizzle viewDidDisappear
        let originalViewDidDisappear = #selector(UIViewController.viewDidDisappear(_:))
        let swizzledViewDidDisappear = #selector(UIViewController.ai_viewDidDisappear(_:))

        if let originalMethod = class_getInstanceMethod(UIViewController.self, originalViewDidDisappear),
           let swizzledMethod = class_getInstanceMethod(UIViewController.self, swizzledViewDidDisappear) {
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }

        print("[AIOrchestrator] ✅ Navigation tracking enabled")
    }
    #endif
}

#if canImport(UIKit)
// MARK: - UIButton Extension
extension UIButton {
    @objc dynamic func ai_sendAction(_ action: Selector, to target: Any?, for event: UIEvent?) {
        // Track tap for rage detection
        UXListener.shared.trackTap(on: self)

        // Call original implementation
        ai_sendAction(action, to: target, for: event)
    }
}

// MARK: - UIViewController Extension
extension UIViewController {
    @objc dynamic func ai_viewDidAppear(_ animated: Bool) {
        // Call original implementation
        ai_viewDidAppear(animated)

        // Track navigation
        let viewControllerName = String(describing: type(of: self))
        UXListener.shared.trackNavigation(type: "appear", from: "previous", to: viewControllerName)

        // Capture screenshot
        ScreenshotAnalyzer.shared.captureOnNavigation(type: .push, viewController: self)
    }

    @objc dynamic func ai_viewDidDisappear(_ animated: Bool) {
        // Call original implementation
        ai_viewDidDisappear(animated)

        // Track navigation
        let viewControllerName = String(describing: type(of: self))
        UXListener.shared.trackNavigation(type: "disappear", from: viewControllerName, to: "next")

        // Capture screenshot on dismiss/pop
        ScreenshotAnalyzer.shared.captureOnNavigation(type: .pop, viewController: self)
    }
}
#endif
