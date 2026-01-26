//
//  ProjectScanner.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 26/01/26.
//

import Foundation

public class ProjectScanner {
    public static let shared = ProjectScanner()
    
    private init() {}
    
    public func scanProject(at path: String, projectName: String) {
        print("[ProjectScanner] 🔍 Starting project scan at: \(path)")
        print("[ProjectScanner] ⏳ Scanning for Swift files...")
        
        var buttons: [ButtonInfo] = []
        var components: [ViewComponentInfo] = []
        
        let fileManager = FileManager.default
        guard let enumerator = fileManager.enumerator(atPath: path) else {
            print("[ProjectScanner] ❌ Failed to enumerate directory")
            return
        }
        
        var fileCount = 0
        while let file = enumerator.nextObject() as? String {
            if file.hasSuffix(".swift") {
                fileCount += 1
                let fullPath = (path as NSString).appendingPathComponent(file)
                print("[ProjectScanner] 📄 Scanning: \(file)")
                
                if let content = try? String(contentsOfFile: fullPath, encoding: .utf8) {
                    buttons.append(contentsOf: scanForButtons(in: content, filePath: file))
                    components.append(contentsOf: scanForComponents(in: content, filePath: file))
                }
            }
        }
        
        print("[ProjectScanner] ✅ Scanned \(fileCount) Swift files")
        print("[ProjectScanner] 📊 Found \(buttons.count) buttons")
        print("[ProjectScanner] 📊 Found \(components.count) components")
        
        let scanResult = ProjectScanResult(
            buttons: buttons,
            components: components,
            scanDate: Date(),
            projectName: projectName
        )
        
        ButtonMapperStorage.shared.saveScanResult(scanResult)
        
        // Generate test cases
        print("[ProjectScanner] 🧪 Generating test cases...")
        TestCaseGenerator.shared.generateTestCases(for: components, projectPath: path)
    }
    
    private func scanForButtons(in content: String, filePath: String) -> [ButtonInfo] {
        var buttons: [ButtonInfo] = []
        let lines = content.components(separatedBy: .newlines)
        
        for (index, line) in lines.enumerated() {
            // UIButton detection
            if line.contains("UIButton") && (line.contains("let ") || line.contains("var ")) {
                let viewName = extractVariableName(from: line)
                buttons.append(ButtonInfo(
                    className: extractClassName(from: filePath),
                    viewName: viewName,
                    filePath: filePath,
                    lineNumber: index + 1,
                    buttonType: .uiButton
                ))
            }
            
            // SwiftUI Button detection
            if line.contains("Button(") || line.contains("Button {") {
                buttons.append(ButtonInfo(
                    className: extractClassName(from: filePath),
                    viewName: "SwiftUI Button",
                    filePath: filePath,
                    lineNumber: index + 1,
                    buttonType: .swiftUIButton
                ))
            }
            
            // Navigation button detection
            if line.contains("navigationButton") || line.contains("NavigationLink") {
                buttons.append(ButtonInfo(
                    className: extractClassName(from: filePath),
                    viewName: "Navigation Button",
                    filePath: filePath,
                    lineNumber: index + 1,
                    buttonType: .navigationButton
                ))
            }
        }
        
        return buttons
    }
    
    private func scanForComponents(in content: String, filePath: String) -> [ViewComponentInfo] {
        var components: [ViewComponentInfo] = []
        let lines = content.components(separatedBy: .newlines)
        
        for (index, line) in lines.enumerated() {
            // UIView detection
            if (line.contains("class ") && line.contains(": UIView")) ||
               (line.contains("class ") && line.contains(": UIViewController")) {
                components.append(ViewComponentInfo(
                    className: extractClassName(from: line),
                    filePath: filePath,
                    componentType: .uiView,
                    lineNumber: index + 1
                ))
            }
            
            // ViewModel detection
            if line.contains("class ") && (line.contains("ViewModel") || line.contains("VM")) {
                components.append(ViewComponentInfo(
                    className: extractClassName(from: line),
                    filePath: filePath,
                    componentType: .viewModel,
                    lineNumber: index + 1
                ))
            }
            
            // Mapper detection
            if line.contains("class ") && line.contains("Mapper") {
                components.append(ViewComponentInfo(
                    className: extractClassName(from: line),
                    filePath: filePath,
                    componentType: .mapper,
                    lineNumber: index + 1
                ))
            }
            
            // Business logic detection (functions with business logic keywords)
            if line.contains("func ") &&
               (line.contains("calculate") || line.contains("process") ||
                line.contains("validate") || line.contains("transform")) {
                components.append(ViewComponentInfo(
                    className: extractClassName(from: filePath),
                    filePath: filePath,
                    componentType: .businessLogic,
                    lineNumber: index + 1
                ))
            }
        }
        
        return components
    }
    
    private func extractVariableName(from line: String) -> String {
        let pattern = "(let|var)\\s+(\\w+)"
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let nsString = line as NSString
            let results = regex.matches(in: line, range: NSRange(location: 0, length: nsString.length))
            if let match = results.first, match.numberOfRanges > 2 {
                return nsString.substring(with: match.range(at: 2))
            }
        }
        return "unknownButton"
    }
    
    private func extractClassName(from path: String) -> String {
        let filename = (path as NSString).lastPathComponent
        return filename.replacingOccurrences(of: ".swift", with: "")
    }
}
