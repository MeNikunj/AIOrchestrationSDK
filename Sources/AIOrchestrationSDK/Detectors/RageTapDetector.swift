//
//  RageTapDetector.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 25/01/26.
//

import UIKit

class RageTapDetector {
    
    func start() {
        swizzleSendEvent()
    }
    
    private func swizzleSendEvent() {
        let windowClass = UIWindow.self
        let originalSelector = #selector(UIWindow.sendEvent(_:))
        let swizzledSelector = #selector(UIWindow.ai_sendEvent(_:))
        
        guard let originalMethod = class_getInstanceMethod(windowClass, originalSelector),
              let swizzledMethod = class_getInstanceMethod(windowClass, swizzledSelector) else { return }
        
        method_exchangeImplementations(originalMethod, swizzledMethod)
    }
}

// Global Touch History
private var touchHistory: =

extension UIWindow {
    @objc func ai_sendEvent(_ event: UIEvent) {
        if event.type ==.touches, let touches = event.allTouches {
            for touch in touches where touch.phase ==.began {
                detectRageTap(touch)
            }
        }
        // Call original implementation (swizzled)
        ai_sendEvent(event)
    }
    
    private func detectRageTap(_ touch: UITouch) {
        let now = Date().timeIntervalSince1970
        touchHistory.append(now)
        
        // Filter taps within last 1 second
        touchHistory = touchHistory.filter { now - $0 < 1.0 }
        
        if touchHistory.count >= 5 {
            print("🤬 Rage Tap Detected! Count: \(touchHistory.count)")
            touchHistory.removeAll() // Reset
            
            // Capture Snapshot
            let screenshot = self.takeScreenshot()
            
            // Analyze Hierarchy
            let elementInfo = identifyElement(at: touch.location(in: self))
            
            let context: = [
                "event": "rage_tap",
                "tap_count": 5,
                "target_element": elementInfo
            ]
            
            AIOrchestrator.shared.analyzeIssue(type: "rage_tap", context: context, screenshot: screenshot)
        }
    }
    
    private func identifyElement(at point: CGPoint) -> {
        // iOS 18 Fix: Check if root view is consuming touches aggressively
        guard let hitView = self.hitTest(point, with: nil) else { return ["class": "Unknown"] }
        
        return
    }
    
    func takeScreenshot() -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(frame.size, false, UIScreen.main.scale)
        drawHierarchy(in: self.bounds, afterScreenUpdates: false)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
    }
}
