//
//  ButtonMapperModel.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

import Foundation

public struct ButtonInfo: Codable {
    let className: String
    let viewName: String
    let filePath: String
    let lineNumber: Int
    let buttonType: ButtonType
    
    enum ButtonType: String, Codable {
        case uiButton = "UIButton"
        case swiftUIButton = "Button"
        case navigationButton = "NavigationButton"
    }
}

public struct ViewComponentInfo: Codable {
    let className: String
    let filePath: String
    let componentType: ComponentType
    let lineNumber: Int
    
    enum ComponentType: String, Codable {
        case uiView = "UIView"
        case viewModel = "ViewModel"
        case mapper = "Mapper"
        case businessLogic = "BusinessLogic"
    }
}

public struct ProjectScanResult: Codable {
    let buttons: [ButtonInfo]
    let components: [ViewComponentInfo]
    let scanDate: Date
    let projectName: String
}

public class ButtonMapperStorage {
    public static let shared = ButtonMapperStorage()
    private let fileName = "ProjectScanData.json"
    
    private init() {}
    
    public func saveScanResult(_ result: ProjectScanResult) {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            print("[ButtonMapper] ❌ Failed to access documents directory")
            return
        }
        
        let fileURL = documentsPath.appendingPathComponent(fileName)
        
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(result)
            try data.write(to: fileURL)
            print("[ButtonMapper] ✅ Scan data saved to: \(fileURL.path)")
        } catch {
            print("[ButtonMapper] ❌ Failed to save scan data: \(error)")
        }
    }
    
    public func loadScanResult() -> ProjectScanResult? {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        
        let fileURL = documentsPath.appendingPathComponent(fileName)
        
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let result = try decoder.decode(ProjectScanResult.self, from: data)
            return result
        } catch {
            print("[ButtonMapper] ⚠️ No scan data found or failed to load: \(error)")
            return nil
        }
    }
}
