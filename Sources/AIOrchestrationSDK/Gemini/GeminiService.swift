//
//  GeminiService.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 25/01/26.
//

import UIKit

class GeminiService {
    
    static func analyze(apiKey: String, type: String, context:, screenshot: UIImage?) {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Serialize Context
        guard let jsonData = try? JSONSerialization.data(withJSONObject: context, options:.prettyPrinted),
              let jsonString = String(data: jsonData, encoding:.utf8) else { return }
        
        var parts:] =
            }
            """]
        
        // Add Screenshot if available
        if let screenshot = screenshot, let imageData = screenshot.jpegData(compressionQuality: 0.5) {
            let base64Image = imageData.base64EncodedString()
            parts.append([
                "inline_data": [
                    "mime_type": "image/jpeg",
                    "data": base64Image
                ])
        }
        
        let payload: = ["contents": [["parts": parts]]]
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        
        // Perform Request
        URLSession.shared.dataTask(with: request) { data, _, error in
            if let data = data, let response = String(data: data, encoding:.utf8) {
                print("🤖 Gemini Analysis:\n\(response)")
            }
        }.resume()
    }
    
    static func sendTextPrompt(apiKey: String, prompt: String) {
        // Simplified text-only wrapper
        analyze(apiKey: apiKey, type: "text", context: ["prompt": prompt], screenshot: nil)
    }
}
