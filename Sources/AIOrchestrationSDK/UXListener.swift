//
//  UXListener.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//


#if canImport(UIKit)
import UIKit
import SwiftUI

public class UXListener {
    public static let shared = UXListener()
    
    private var tapCounts: [String: Int] = [:]
    private var tapTimers: [String: Timer] = [:]
    private let rageTapThreshold = 5
    private let tapTimeWindow: TimeInterval = 2.0
    
    private var lastNavigationTime: Date?
    private var rapidNavigationCount = 0
    private let rapidNavThreshold = 3
    private let rapidNavTimeWindow: TimeInterval = 1.5
    
    private var frozenUITimer: Timer?
    private var isMonitoringFreeze = false
    
    private init() {}
    
    // MARK: - Rage Tap Detection
    public func trackTap(on view: UIView) {
        let viewIdentifier = identifyView(view)
        
        // Increment tap count
        let currentCount = (tapCounts[viewIdentifier] ?? 0) + 1
        tapCounts[viewIdentifier] = currentCount
        
        // Cancel existing timer
        tapTimers[viewIdentifier]?.invalidate()
        
        // Set new timer to reset count
        tapTimers[viewIdentifier] = Timer.scheduledTimer(withTimeInterval: tapTimeWindow, repeats: false) { [weak self] _ in
            self?.tapCounts[viewIdentifier] = 0
        }
        
        // Check for rage tap
        if currentCount >= rageTapThreshold {
            handleRageTap(on: view, count: currentCount)
            tapCounts[viewIdentifier] = 0
        }
    }
    
    private func handleRageTap(on view: UIView, count: Int) {
        print("[UXListener] 🔴 RAGE TAP DETECTED!")
        print("[UXListener] Tap Count: \(count)")
        
        let viewHierarchy = buildViewHierarchy(view)
        let targetElement = extractViewInfo(view)
        
        let eventData: [String: Any] = [
            "event": "rage_tap",
            "tap_count": count,
            "view_hierarchy": viewHierarchy,
            "target_element": targetElement
        ]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            
            print("[UXListener] 📊 Event Data:")
            print(jsonString)
            
            // Send to Gemini AI
            GeminiAIService.shared.analyzeUXIssue(eventData: jsonString) { result in
                switch result {
                case .success(let analysis):
                    DispatchQueue.main.async {
                        print("\n[UXListener] 🤖 AI Analysis:")
                        print("=" * 50)
                        print(analysis)
                        print("=" * 50)
                    }
                case .failure(let error):
                    print("[UXListener] ❌ AI Analysis failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Rapid Navigation Detection
    public func trackNavigation(type: String, from: String, to: String) {
        let now = Date()
        
        if let lastTime = lastNavigationTime,
           now.timeIntervalSince(lastTime) < rapidNavTimeWindow {
            rapidNavigationCount += 1
            
            if rapidNavigationCount >= rapidNavThreshold {
                handleRapidNavigation(type: type, from: from, to: to)
                rapidNavigationCount = 0
            }
        } else {
            rapidNavigationCount = 1
        }
        
        lastNavigationTime = now
    }
    
    private func handleRapidNavigation(type: String, from: String, to: String) {
        print("[UXListener] ⚠️ RAPID BACK NAVIGATION DETECTED!")
        print("[UXListener] Navigation Type: \(type)")
        print("[UXListener] From: \(from) → To: \(to)")
        
        let eventData: [String: Any] = [
            "event": "rapid_navigation",
            "navigation_type": type,
            "from_screen": from,
            "to_screen": to,
            "navigation_count": rapidNavigationCount
        ]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            
            GeminiAIService.shared.analyzeUXIssue(eventData: jsonString) { result in
                switch result {
                case .success(let analysis):
                    DispatchQueue.main.async {
                        print("\n[UXListener] 🤖 Navigation Analysis:")
                        print(analysis)
                    }
                case .failure(let error):
                    print("[UXListener] ❌ Analysis failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - UI Freeze Detection
    public func startMonitoringUIFreeze() {
        guard !isMonitoringFreeze else { return }
        isMonitoringFreeze = true
        
        frozenUITimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkUIResponsiveness()
        }
    }
    
    public func stopMonitoringUIFreeze() {
        frozenUITimer?.invalidate()
        frozenUITimer = nil
        isMonitoringFreeze = false
    }
    
    private func checkUIResponsiveness() {
        let startTime = CFAbsoluteTimeGetCurrent()
        
        DispatchQueue.main.async {
            let endTime = CFAbsoluteTimeGetCurrent()
            let delay = endTime - startTime
            
            if delay > 0.5 { // 500ms freeze threshold
                self.handleUIFreeze(delay: delay)
            }
        }
    }
    
    private func handleUIFreeze(delay: TimeInterval) {
        print("[UXListener] ❄️ UI FREEZE DETECTED!")
        print("[UXListener] Freeze Duration: \(String(format: "%.2f", delay))s")
        
        let eventData: [String: Any] = [
            "event": "ui_freeze",
            "freeze_duration": delay,
            "timestamp": Date().timeIntervalSince1970
        ]
        
        if let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            
            GeminiAIService.shared.analyzeUXIssue(eventData: jsonString) { result in
                switch result {
                case .success(let analysis):
                    DispatchQueue.main.async {
                        print("\n[UXListener] 🤖 Freeze Analysis:")
                        print(analysis)
                    }
                case .failure(let error):
                    print("[UXListener] ❌ Analysis failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    private func identifyView(_ view: UIView) -> String {
        let className = String(describing: type(of: view))
        let address = String(format: "%p", unsafeBitCast(view, to: Int.self))
        return "\(className)_\(address)"
    }
    
    private func buildViewHierarchy(_ view: UIView) -> String {
        var hierarchy = ""
        var currentView: UIView? = view
        var level = 0
        
        while let unwrappedView = currentView {
            let indent = String(repeating: "  ", count: level)
            hierarchy += "\(indent)- \(String(describing: type(of: unwrappedView)))\n"
            currentView = unwrappedView.superview
            level += 1
        }
        
        return hierarchy
    }
    
    private func extractViewInfo(_ view: UIView) -> [String: Any] {
        var info: [String: Any] = [
            "class": String(describing: type(of: view)),
            "frame": NSCoder.string(for: view.frame)
        ]
        
        if let button = view as? UIButton {
            info["state"] = button.isEnabled ? "enabled" : "disabled"
            info["title"] = button.title(for: .normal) ?? ""
        }
        
        info["accessibility_label"] = view.accessibilityLabel ?? ""
        
        return info
    }
}

extension String {
    static func * (left: String, right: Int) -> String {
        return String(repeating: left, count: right)
    }
}
#else
// UX monitoring relies on UIKit types (UIView/UIEvent/etc). Provide a lightweight
// implementation for non-UIKit platforms so the package can be built for macOS CLIs.
public class UXListener {
    public static let shared = UXListener()
    private init() {}

    public func trackNavigation(type: String, from: String, to: String) {
        // No-op on non-UIKit platforms
        print("[UXListener] ℹ️ Navigation tracking is not available on this platform")
        _ = (type, from, to)
    }

    public func startMonitoringUIFreeze() {
        // No-op on non-UIKit platforms
    }

    public func stopMonitoringUIFreeze() {
        // No-op on non-UIKit platforms
    }
}
#endif
