// The Swift Programming Language
// https://docs.swift.org/swift-book

import UIKit

@MainActor
public class OrchestrationLayer {
    
    // MARK: - Singleton
    public static let shared = OrchestrationLayer()
    
    // MARK: - Properties
    private var geminiAPIKey: String?
    private weak var window: UIWindow?
    
    private init() {
        setupLifecycleObservers()
    }
    
    // MARK: - Configuration
    public func configure(apiKey: String) {
        self.geminiAPIKey = apiKey
    }
    
    public func setWindow(_ window: UIWindow?) {
        self.window = window
    }
    
    // MARK: - Lifecycle Observers
    private func setupLifecycleObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }
    
    @objc private func applicationDidBecomeActive() {
        print("OrchestrationLayer: App became active")
    }
    
    @objc private func applicationWillResignActive() {
        print("OrchestrationLayer: App will resign active")
    }
    
    @objc private func applicationDidEnterBackground() {
        print("OrchestrationLayer: App entered background")
    }
    
    // MARK: - System Resources Access
    public func getDeviceInfo() -> [String: Any] {
        return [
            "device": UIDevice.current.model,
            "systemVersion": UIDevice.current.systemVersion,
            "screenBounds": UIScreen.main.bounds.debugDescription,
            "orientation": UIDevice.current.orientation.rawValue
        ]
    }
    
    public func getCurrentWindow() -> UIWindow? {
        return window
    }
    
    // MARK: - Gemini API Integration
    public static func callGeminiAPI(
        prompt: String,
        completion: @escaping (Result<GeminiResponse, Error>) -> Void
    ) {
        guard let apiKey = shared.geminiAPIKey else {
            completion(.failure(GeminiError.missingAPIKey))
            return
        }
        
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent"
        guard let url = URL(string: "\(endpoint)?key=\(apiKey)") else {
            completion(.failure(GeminiError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            completion(.failure(error))
            return
        }
        
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(GeminiError.invalidResponse))
                return
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                completion(.failure(GeminiError.httpError(statusCode: httpResponse.statusCode)))
                return
            }
            
            guard let data = data else {
                completion(.failure(GeminiError.noData))
                return
            }
            
            do {
                let decoder = JSONDecoder()
                let geminiResponse = try decoder.decode(GeminiResponse.self, from: data)
                completion(.success(geminiResponse))
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

extension OrchestrationLayer {
    // MARK: - AI Analysis Functions
    public static func analyzeUserInteractionIssue(
        eventData: [String: Any],
        completion: @escaping (Result<InteractionAnalysis, Error>) -> Void
    ) {
        // Convert dictionary to JSON string
        guard let jsonData = try? JSONSerialization.data(withJSONObject: eventData, options: .prettyPrinted),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            completion(.failure(GeminiError.invalidEventData))
            return
        }
        
        let prompt = constructAnalysisPrompt(jsonString: jsonString)
        
        callGeminiAPI(prompt: prompt) { result in
            switch result {
            case .success(let response):
                if let analysisText = response.text {
                    let analysis = parseAnalysisResponse(analysisText)
                    completion(.success(analysis))
                } else {
                    completion(.failure(GeminiError.noData))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    private static func constructAnalysisPrompt(jsonString: String) -> String {
        return """
        You are an expert iOS/Swift developer and UX specialist. Analyze the following user interaction issue data and provide a structured analysis.
        
        Event Data:
        \(jsonString)
        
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
        
        Respond ONLY with valid JSON, no additional text or formatting.
        """
    }

    private static func parseAnalysisResponse(_ responseText: String) -> InteractionAnalysis {
        // Clean the response - remove markdown code blocks if present
        var cleanedText = responseText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove ```json and ``` if present
        if cleanedText.hasPrefix("```json") {
            cleanedText = cleanedText.replacingOccurrences(of: "```json", with: "")
        }
        if cleanedText.hasPrefix("```") {
            cleanedText = cleanedText.replacingOccurrences(of: "```", with: "")
        }
        if cleanedText.hasSuffix("```") {
            cleanedText = String(cleanedText.dropLast(3))
        }
        cleanedText = cleanedText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try to parse as JSON
        if let data = cleanedText.data(using: .utf8),
           let parsed = try? JSONDecoder().decode(InteractionAnalysis.self, from: data) {
            return parsed
        }
        
        // Fallback: return raw text in a structured format
        return InteractionAnalysis(
            issueType: "Unknown",
            severity: "medium",
            rootCause: responseText,
            technicalDetails: "Could not parse structured response",
            userImpact: "Analysis provided as raw text",
            recommendedFixes: ["Review the raw analysis text"],
            preventionTips: [],
            quickFix: nil
        )
    }

    // MARK: - Convenience method with pre-structured event data
    public static func analyzeRageTap(
        tapCount: Int,
        viewHierarchy: String,
        targetElement: TargetElement,
        additionalContext: [String: Any]? = nil,
        completion: @escaping (Result<InteractionAnalysis, Error>) -> Void
    ) {
        var eventData: [String: Any] = [
            "event": "rage_tap",
            "tap_count": tapCount,
            "view_hierarchy": viewHierarchy,
            "target_element": [
                "class": targetElement.className,
                "accessibility_label": targetElement.accessibilityLabel ?? "none",
                "state": targetElement.state,
                "frame": targetElement.frame ?? "unknown"
            ],
            "timestamp": ISO8601DateFormatter().string(from: Date()),
            "device_info": shared.getDeviceInfo()
        ]
        
        // Merge additional context if provided
        if let additional = additionalContext {
            eventData.merge(additional) { (_, new) in new }
        }
        
        analyzeUserInteractionIssue(eventData: eventData, completion: completion)
    }
}
// MARK: - Models
public struct GeminiResponse: Codable {
    public let candidates: [Candidate]?
    
    public struct Candidate: Codable {
        public let content: Content?
        
        public struct Content: Codable {
            public let parts: [Part]?
            
            public struct Part: Codable {
                public let text: String?
            }
        }
    }
    
    public var text: String? {
        return candidates?.first?.content?.parts?.first?.text
    }
}

// MARK: - Errors
public enum GeminiError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case noData
    case httpError(statusCode: Int)
    case invalidEventData

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Gemini API key not configured. Call OrchestrationLayer.shared.configure(apiKey:) first."
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .noData:
            return "No data received from server"
        case .httpError(let statusCode):
            return "HTTP error with status code: \(statusCode)"
        case .invalidEventData:
            return "Invalid event data format"
        }
    }
}

public struct InteractionAnalysis: Codable {
    public let issueType: String
    public let severity: String
    public let rootCause: String
    public let technicalDetails: String
    public let userImpact: String
    public let recommendedFixes: [String]
    public let preventionTips: [String]
    public let quickFix: String?
    
    public enum CodingKeys: String, CodingKey {
        case issueType = "issue_type"
        case severity
        case rootCause = "root_cause"
        case technicalDetails = "technical_details"
        case userImpact = "user_impact"
        case recommendedFixes = "recommended_fixes"
        case preventionTips = "prevention_tips"
        case quickFix = "quick_fix"
    }
}

public struct TargetElement {
    public let className: String
    public let accessibilityLabel: String?
    public let state: String
    public let frame: String?
    
    public init(className: String, accessibilityLabel: String?, state: String, frame: String? = nil) {
        self.className = className
        self.accessibilityLabel = accessibilityLabel
        self.state = state
        self.frame = frame
    }
}
