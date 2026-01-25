//
//  UIFreezeDetector.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 25/01/26.
//

import Foundation

class UIFreezeDetector {
    private var isRunning = false
    private let threshold: TimeInterval = 3.0 // 3 seconds freeze
    
    func start() {
        guard!isRunning else { return }
        isRunning = true
        
        DispatchQueue.global(qos:.background).async { [weak self] in
            while self?.isRunning == true {
                let semaphore = DispatchSemaphore(value: 0)
                var isMainThreadActive = false
                
                DispatchQueue.main.async {
                    isMainThreadActive = true
                    semaphore.signal()
                }
                
                // Wait for main thread to respond
                let result = semaphore.wait(timeout:.now() + self!.threshold)
                
                if result ==.timedOut &&!isMainThreadActive {
                    print("❄️ UI Freeze Detected!")
                    // Note: Cannot take screenshot safely if main thread is strictly locked,
                    // but we can report the event.
                    let context: = ["event": "ui_freeze", "duration": self!.threshold]
                    AIOrchestrator.shared.analyzeIssue(type: "ui_freeze", context: context, screenshot: nil)
                    
                    // Sleep to prevent spamming
                    Thread.sleep(forTimeInterval: 5)
                }
                
                Thread.sleep(forTimeInterval: 1)
            }
        }
    }
}
