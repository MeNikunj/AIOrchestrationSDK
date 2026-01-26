//
//  SwiftUIUXListener.swift
//  AIOrchestratorSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

#if canImport(UIKit)
import SwiftUI
import Combine

// MARK: - Automatic SwiftUI Gesture Interceptor
public class SwiftUIGestureInterceptor {
    public static let shared = SwiftUIGestureInterceptor()
    private var windowObserver: NSObjectProtocol?
    
    private init() {}
    
    public func startMonitoring() {
        // Monitor for new windows
        NotificationCenter.default.addObserver(
            forName: UIWindow.didBecomeKeyNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let window = notification.object as? UIWindow {
                self?.interceptWindow(window)
            }
        }
        
        // Intercept existing windows
        DispatchQueue.main.async {
            for scene in UIApplication.shared.connectedScenes {
                if let windowScene = scene as? UIWindowScene {
                    for window in windowScene.windows {
                        self.interceptWindow(window)
                    }
                }
            }
        }
        
        print("[SwiftUIInterceptor] ✅ Automatic SwiftUI monitoring started")
    }
    
    private func interceptWindow(_ window: UIWindow) {
        // Swizzle UIWindow to intercept all touches
        swizzleUIWindowIfNeeded()
    }
    
    private func swizzleUIWindowIfNeeded() {
        let originalSelector = #selector(UIWindow.sendEvent(_:))
        let swizzledSelector = #selector(UIWindow.ai_sendEvent(_:))
        
        guard let originalMethod = class_getInstanceMethod(UIWindow.self, originalSelector),
              let swizzledMethod = class_getInstanceMethod(UIWindow.self, swizzledSelector) else {
            return
        }
        
        let didAddMethod = class_addMethod(
            UIWindow.self,
            originalSelector,
            method_getImplementation(swizzledMethod),
            method_getTypeEncoding(swizzledMethod)
        )
        
        if didAddMethod {
            class_replaceMethod(
                UIWindow.self,
                swizzledSelector,
                method_getImplementation(originalMethod),
                method_getTypeEncoding(originalMethod)
            )
        } else {
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }
    }
}

// MARK: - UIWindow Extension for Touch Interception
extension UIWindow {
    private static var hasSwizzled = false
    
    @objc dynamic func ai_sendEvent(_ event: UIEvent) {
        // Call original implementation
        ai_sendEvent(event)
        
        // Process touches for SwiftUI
        if let touches = event.allTouches {
            for touch in touches {
                if touch.phase == .ended {
                    SwiftUITouchProcessor.shared.processTouchEnd(at: touch.location(in: self), in: self)
                }
            }
        }
    }
}

// MARK: - SwiftUI Touch Processor
public class SwiftUITouchProcessor {
    public static let shared = SwiftUITouchProcessor()
    
    private var tapCounts: [String: Int] = [:]
    private var tapTimers: [String: Timer] = [:]
    private var lastTapLocations: [String: CGPoint] = [:]
    private let rageTapThreshold = 5
    private let tapTimeWindow: TimeInterval = 2.0
    private let tapProximityThreshold: CGFloat = 50.0
    
    private init() {}
    
    func processTouchEnd(at location: CGPoint, in window: UIWindow) {
        let locationKey = generateLocationKey(location)
        
        // Check if this is near a previous tap location
        var matchedKey: String?
        for (key, lastLocation) in lastTapLocations {
            let distance = sqrt(pow(location.x - lastLocation.x, 2) + pow(location.y - lastLocation.y, 2))
            if distance < tapProximityThreshold {
                matchedKey = key
                break
            }
        }
        
        let trackingKey = matchedKey ?? locationKey
        lastTapLocations[trackingKey] = location
        
        // Increment tap count
        let currentCount = (tapCounts[trackingKey] ?? 0) + 1
        tapCounts[trackingKey] = currentCount
        
        // Cancel existing timer
        tapTimers[trackingKey]?.invalidate()
        
        // Set new timer to reset count
        tapTimers[trackingKey] = Timer.scheduledTimer(withTimeInterval: tapTimeWindow, repeats: false) { [weak self] _ in
            self?.tapCounts[trackingKey] = 0
            self?.lastTapLocations.removeValue(forKey: trackingKey)
        }
        
        // Check for rage tap
        if currentCount >= rageTapThreshold {
            handleRageTap(at: location, in: window, count: currentCount)
            tapCounts[trackingKey] = 0
        }
    }
    
    private func generateLocationKey(_ location: CGPoint) -> String {
        return "\(Int(location.x))_\(Int(location.y))"
    }
    
    private func handleRageTap(at location: CGPoint, in window: UIWindow, count: Int) {
        print("[SwiftUITracker] 🔴 RAGE TAP DETECTED (SwiftUI)")
        print("[SwiftUITracker] Location: \(location)")
        print("[SwiftUITracker] Tap Count: \(count)")
        
        // Try to identify the view at this location
        let hitView = window.hitTest(location, with: nil)
        let viewInfo = extractSwiftUIViewInfo(hitView)
        
        let eventData: [String: Any] = [
            "event": "rage_tap",
            "tap_count": count,
            "location": ["x": location.x, "y": location.y],
            "view_type": viewInfo["type"] ?? "Unknown",
            "view_description": viewInfo["description"] ?? "SwiftUI View",
            "platform": "SwiftUI",
            "view_hierarchy": buildViewHierarchy(from: hitView)
        ]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            
            print("[SwiftUITracker] 📊 Event Data:")
            print(jsonString)
            
            // Send to Gemini AI
            GeminiAIService.shared.analyzeUXIssue(eventData: jsonString) { result in
                switch result {
                case .success(let analysis):
                    DispatchQueue.main.async {
                        print("\n[SwiftUITracker] 🤖 AI Analysis:")
                        print(String(repeating: "=", count: 50))
                        print(analysis)
                        print(String(repeating: "=", count: 50))
                    }
                case .failure(let error):
                    print("[SwiftUITracker] ❌ AI Analysis failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func extractSwiftUIViewInfo(_ view: UIView?) -> [String: String] {
        guard let view = view else {
            return ["type": "Unknown", "description": "No view found"]
        }
        
        let className = String(describing: type(of: view))
        var info: [String: String] = [
            "type": className,
            "description": view.accessibilityLabel ?? className
        ]
        
        // Check if it's a SwiftUI hosting view
        if className.contains("Host") || className.contains("SwiftUI") {
            info["type"] = "SwiftUI View"
        }
        
        return info
    }
    
    private func buildViewHierarchy(from view: UIView?) -> String {
        guard let view = view else { return "No view" }
        
        var hierarchy = ""
        var currentView: UIView? = view
        var level = 0
        
        while let unwrappedView = currentView, level < 10 {
            let indent = String(repeating: "  ", count: level)
            let className = String(describing: type(of: unwrappedView))
            hierarchy += "\(indent)- \(className)\n"
            currentView = unwrappedView.superview
            level += 1
        }
        
        return hierarchy
    }
}

// MARK: - SwiftUI Navigation Tracker
public class SwiftUINavigationTracker {
    public static let shared = SwiftUINavigationTracker()
    
    private var lastNavigationTime: Date?
    private var rapidNavigationCount = 0
    private let rapidNavThreshold = 3
    private let rapidNavTimeWindow: TimeInterval = 1.5
    
    private init() {
        startMonitoring()
    }
    
    func startMonitoring() {
        // Monitor view controller presentations (works for both UIKit and SwiftUI)
        swizzleViewControllerMethods()
        print("[NavigationTracker] ✅ SwiftUI navigation tracking enabled")
    }
    
    private func swizzleViewControllerMethods() {
        // Swizzle viewDidAppear
        let originalAppear = #selector(UIViewController.viewDidAppear(_:))
        let swizzledAppear = #selector(UIViewController.ai_swiftui_viewDidAppear(_:))
        
        if let originalMethod = class_getInstanceMethod(UIViewController.self, originalAppear),
           let swizzledMethod = class_getInstanceMethod(UIViewController.self, swizzledAppear) {
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }
        
        // Swizzle viewDidDisappear
        let originalDisappear = #selector(UIViewController.viewDidDisappear(_:))
        let swizzledDisappear = #selector(UIViewController.ai_swiftui_viewDidDisappear(_:))
        
        if let originalMethod = class_getInstanceMethod(UIViewController.self, originalDisappear),
           let swizzledMethod = class_getInstanceMethod(UIViewController.self, swizzledDisappear) {
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }
    }
    
    func trackNavigation(from: String, to: String) {
        let now = Date()
        
        if let lastTime = lastNavigationTime,
           now.timeIntervalSince(lastTime) < rapidNavTimeWindow {
            rapidNavigationCount += 1
            
            if rapidNavigationCount >= rapidNavThreshold {
                handleRapidNavigation(from: from, to: to)
                rapidNavigationCount = 0
            }
        } else {
            rapidNavigationCount = 1
        }
        
        lastNavigationTime = now
    }
    
    private func handleRapidNavigation(from: String, to: String) {
        print("[NavigationTracker] ⚠️ RAPID NAVIGATION DETECTED (SwiftUI)")
        print("[NavigationTracker] From: \(from) → To: \(to)")
        
        let eventData: [String: Any] = [
            "event": "rapid_navigation",
            "from_screen": from,
            "to_screen": to,
            "navigation_count": rapidNavigationCount,
            "platform": "SwiftUI"
        ]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            
            GeminiAIService.shared.analyzeUXIssue(eventData: jsonString) { result in
                switch result {
                case .success(let analysis):
                    DispatchQueue.main.async {
                        print("\n[NavigationTracker] 🤖 Analysis:")
                        print(analysis)
                    }
                case .failure(let error):
                    print("[NavigationTracker] ❌ Analysis failed: \(error.localizedDescription)")
                }
            }
        }
    }
}

// MARK: - UIViewController Extension for SwiftUI Navigation
extension UIViewController {
    @objc dynamic func ai_swiftui_viewDidAppear(_ animated: Bool) {
        // Call original
        ai_swiftui_viewDidAppear(animated)
        
        // Track navigation
        let viewControllerName = String(describing: type(of: self))
        
        // Only track SwiftUI hosting controllers
        if viewControllerName.contains("Host") || viewControllerName.contains("SwiftUI") {
            SwiftUINavigationTracker.shared.trackNavigation(from: "previous", to: viewControllerName)
            
            // Capture screenshot if enabled
            ScreenshotAnalyzer.shared.captureOnNavigation(type: .push, viewController: self)
        }
    }
    
    @objc dynamic func ai_swiftui_viewDidDisappear(_ animated: Bool) {
        // Call original
        ai_swiftui_viewDidDisappear(animated)
        
        // Track navigation
        let viewControllerName = String(describing: type(of: self))
        
        if viewControllerName.contains("Host") || viewControllerName.contains("SwiftUI") {
            SwiftUINavigationTracker.shared.trackNavigation(from: viewControllerName, to: "next")
        }
    }
}

// MARK: - UI Freeze Detection for SwiftUI
public class SwiftUIFreezeDetector {
    public static let shared = SwiftUIFreezeDetector()
    private var displayLink: CADisplayLink?
    private var lastFrameTime: CFTimeInterval = 0
    private let freezeThreshold: CFTimeInterval = 0.5 // 500ms
    
    private init() {}
    
    public func startMonitoring() {
        displayLink = CADisplayLink(target: self, selector: #selector(checkFrameRate))
        displayLink?.add(to: .main, forMode: .common)
        print("[FreezeDetector] ✅ UI freeze monitoring started (SwiftUI)")
    }
    
    public func stopMonitoring() {
        displayLink?.invalidate()
        displayLink = nil
        print("[FreezeDetector] ⏸ UI freeze monitoring stopped")
    }
    
    @objc private func checkFrameRate(displayLink: CADisplayLink) {
        let currentTime = displayLink.timestamp
        
        if lastFrameTime > 0 {
            let frameDuration = currentTime - lastFrameTime
            
            if frameDuration > freezeThreshold {
                handleUIFreeze(duration: frameDuration)
            }
        }
        
        lastFrameTime = currentTime
    }
    
    private func handleUIFreeze(duration: CFTimeInterval) {
        print("[FreezeDetector] ❄️ UI FREEZE DETECTED (SwiftUI)")
        print("[FreezeDetector] Duration: \(String(format: "%.2f", duration))s")
        
        let eventData: [String: Any] = [
            "event": "ui_freeze",
            "freeze_duration": duration,
            "platform": "SwiftUI",
            "timestamp": Date().timeIntervalSince1970
        ]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            
            GeminiAIService.shared.analyzeUXIssue(eventData: jsonString) { result in
                switch result {
                case .success(let analysis):
                    DispatchQueue.main.async {
                        print("\n[FreezeDetector] 🤖 Analysis:")
                        print(analysis)
                    }
                case .failure(let error):
                    print("[FreezeDetector] ❌ Analysis failed: \(error.localizedDescription)")
                }
            }
        }
    }
}

#else
public class SwiftUIGestureInterceptor {
    public static let shared = SwiftUIGestureInterceptor()
    private init() {}

    public func trackNavigation(type: String, from: String, to: String) {
        // No-op on non-UIKit platforms
        print("[UXListener] ℹ️ Navigation tracking is not available on this platform")
        _ = (type, from, to)
    }

    public func startMonitoring() {
        // No-op on non-UIKit platforms
    }

    public func stopMonitoring() {
        // No-op on non-UIKit platforms
    }
}

public class SwiftUINavigationTracker {
    public static let shared = SwiftUINavigationTracker()
    private init() {}

    public func trackNavigation(type: String, from: String, to: String) {
        // No-op on non-UIKit platforms
        print("[UXListener] ℹ️ Navigation tracking is not available on this platform")
        _ = (type, from, to)
    }

    public func startMonitoring() {
        // No-op on non-UIKit platforms
    }

    public func stopMonitoring() {
        // No-op on non-UIKit platforms
    }
}

public class SwiftUIFreezeDetector {
    public static let shared = SwiftUIFreezeDetector()
    private init() {}

    public func trackNavigation(type: String, from: String, to: String) {
        // No-op on non-UIKit platforms
        print("[UXListener] ℹ️ Navigation tracking is not available on this platform")
        _ = (type, from, to)
    }

    public func startMonitoring() {
        // No-op on non-UIKit platforms
    }

    public func stopMonitoring() {
        // No-op on non-UIKit platforms
    }
}
#endif
