//
//  AIConfigurationManager.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

import Foundation

public class AIConfigurationManager {
    public static let shared = AIConfigurationManager()
    
    private var geminiAPIKey: String?
    private let userDefaultsKey = "com.aiorchestrator.gemini.apikey"
    
    private init() {
        loadAPIKey()
    }
    
    public func setGeminiAPIKey(_ key: String) {
        self.geminiAPIKey = key
        UserDefaults.standard.set(key, forKey: userDefaultsKey)
        print("[AIOrchestrator] ✅ Gemini API Key configured successfully")
    }
    
    public func getGeminiAPIKey() -> String? {
        return geminiAPIKey
    }
    
    private func loadAPIKey() {
        if let savedKey = UserDefaults.standard.string(forKey: userDefaultsKey) {
            self.geminiAPIKey = savedKey
        }
    }
    
    public func isConfigured() -> Bool {
        return geminiAPIKey != nil && !geminiAPIKey!.isEmpty
    }
}
