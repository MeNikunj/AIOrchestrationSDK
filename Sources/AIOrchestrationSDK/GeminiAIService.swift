//
//  GeminiAIService.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

import Foundation

public class GeminiAIService {
    public static let shared = GeminiAIService()
    
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent"
    
    private init() {}
    
    public func analyzeUXIssue(eventData: String, completion: @escaping (Result<String, Error>) -> Void) {
        let prompt = """
        You are an expert iOS/Swift developer and UX specialist. Analyze the following user interaction issue data and provide a structured analysis.
        
        Event Data:
        \(eventData)
        
        Please analyze this interaction issue and provide your response in the following exact JSON format (no markdown, no code blocks, just pure JSON):
        
        {
          "issue_type": "string - type of issue (e.g., rage_tap, frozen_ui, crash, etc.)",
          "severity": "string - critical/high/medium/low",
          "root_cause": "string - detailed explanation of what's causing this issue",
          "technical_details": "string - technical details about why this is happening",
          "user_impact": "string - how this affects the user experience",
          "recommended_fixes": [
            "string - specific fix with code reference or action"
          ],
          "prevention_tips": [
            "string - how to prevent similar issues"
          ],
          "quick_fix": "string - immediate temporary solution if available"
        }
        
        Focus on:
        1. Why the user might be repeatedly tapping (rage tap indicates frustration)
        2. The state of the target element (especially if disabled/unresponsive)
        3. Potential UI/UX improvements
        4. Code-level fixes if applicable
        5. Analytics/monitoring recommendations
        
        Respond with human readable text format showing technical_details, user_impact and quick_fix
        """
        
        sendRequest(prompt: prompt, completion: completion)
    }
    
    public func analyzeCrash(crashData: String, completion: @escaping (Result<String, Error>) -> Void) {
        let prompt = """
        You are a Senior iOS Systems Engineer. Analyze the following crash stack trace and console logs. Identify the root cause.
        
        \(crashData)
        
        Output Requirement: Explain the crash in plain English and suggest the Swift code fix.
        """
        
        sendRequest(prompt: prompt, completion: completion)
    }
    
    public func analyzeUIScreenshot(imageBase64: String, completion: @escaping (Result<String, Error>) -> Void) {
        let prompt = """
        Act as a Senior UI/UX Designer. Analyze the attached UI screenshot based on the latest Apple Human Interface Guidelines (HIG) and modern design standards.
        
        Please structure your response exactly as follows:
        1. **What is done right:** List the strong points.
        2. **What needs to be changed:** List the design flaws or outdated elements.
        3. **Why:** Explain the reasoning for the changes (referencing HIG principles like clarity, depth, deference, etc.).
        """
        
        sendRequestWithImage(prompt: prompt, imageBase64: imageBase64, completion: completion)
    }
    
    private func sendRequest(prompt: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let apiKey = AIConfigurationManager.shared.getGeminiAPIKey() else {
            completion(.failure(NSError(domain: "GeminiAI", code: 1, userInfo: [NSLocalizedDescriptionKey: "API Key not configured"])))
            return
        }
        
        let urlString = "\(baseURL)?key=\(apiKey)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GeminiAI", code: 2, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            completion(.failure(error))
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "GeminiAI", code: 3, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let candidates = json["candidates"] as? [[String: Any]],
                   let firstCandidate = candidates.first,
                   let content = firstCandidate["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let firstPart = parts.first,
                   let text = firstPart["text"] as? String {
                    completion(.success(text))
                } else {
                    completion(.failure(NSError(domain: "GeminiAI", code: 4, userInfo: [NSLocalizedDescriptionKey: "Failed to parse response"])))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    private func sendRequestWithImage(prompt: String, imageBase64: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let apiKey = AIConfigurationManager.shared.getGeminiAPIKey() else {
            completion(.failure(NSError(domain: "GeminiAI", code: 1, userInfo: [NSLocalizedDescriptionKey: "API Key not configured"])))
            return
        }
        
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/gemini-pro-vision:generateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GeminiAI", code: 2, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        [
                            "inline_data": [
                                "mime_type": "image/jpeg",
                                "data": imageBase64
                            ]
                        ]
                    ]
                ]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            completion(.failure(error))
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "GeminiAI", code: 3, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let candidates = json["candidates"] as? [[String: Any]],
                   let firstCandidate = candidates.first,
                   let content = firstCandidate["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let firstPart = parts.first,
                   let text = firstPart["text"] as? String {
                    completion(.success(text))
                } else {
                    completion(.failure(NSError(domain: "GeminiAI", code: 4, userInfo: [NSLocalizedDescriptionKey: "Failed to parse response"])))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}
