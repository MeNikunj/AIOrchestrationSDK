//
//  Main.swift
//  AIOrchestrationSDK
//
//  Created by Nikunj Mewada on 25/01/26.
//

import Foundation
import SwiftSyntax
import SwiftParser

// CLI Entry Point
guard CommandLine.arguments.count > 2 else {
    print("Usage: AIOrchestratorTool <source_path> <output_path>")
    exit(1)
}

let sourcePath = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]
let fileManager = FileManager.default

print("🔍 AIOrchestrator: Starting Scan at \(sourcePath)...")

// Data Structures
struct UIElement: Codable {
    let type: String // "UIButton", "NavigationLink", etc.
    let name: String // Variable name or Label text
    let file: String
    let line: Int
}

struct ProjectMetadata: Codable {
    var uiElements: [UIElement] =
    var viewModels: =
}

var metadata = ProjectMetadata()

// Recursive File Scan
if let enumerator = fileManager.enumerator(atPath: sourcePath) {
    for case let file as String in enumerator {
        if file.hasSuffix(".swift") {
            let fullPath = sourcePath + "/" + file
            if let fileContent = try? String(contentsOfFile: fullPath) {
                let sourceFile = Parser.parse(source: fileContent)
                let visitor = AIProjectVisitor(fileName: file)
                visitor.walk(sourceFile)
                
                metadata.uiElements.append(contentsOf: visitor.foundElements)
                metadata.viewModels.append(contentsOf: visitor.foundViewModels)
            }
        }
    }
}

// Generate Output
do {
    try fileManager.createDirectory(atPath: outputPath, withIntermediateDirectories: true)
    let jsonEncoder = JSONEncoder()
    jsonEncoder.outputFormatting =.prettyPrinted
    let data = try jsonEncoder.encode(metadata)
    let outputFile = outputPath + "/ui_metadata.json"
    fileManager.createFile(atPath: outputFile, contents: data)
    print("✅ AIOrchestrator: Analysis complete. Metadata saved to \(outputFile)")
} catch {
    print("❌ Error saving metadata: \(error)")
}

// Syntax Visitor
class AIProjectVisitor: SyntaxVisitor {
    var foundElements: [UIElement] =
    var foundViewModels: =
    let fileName: String
    
    init(fileName: String) {
        self.fileName = fileName
        super.init(viewMode:.sourceAccurate)
    }
    
    // Detect ViewModels (Classes conforming to ObservableObject or names ending in ViewModel)
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        let className = node.name.text
        if className.hasSuffix("ViewModel") {
            foundViewModels.append(className)
        }
        return.visitChildren
    }
    
    // Detect SwiftUI Buttons
    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if let calledExpression = node.calledExpression.as(DeclReferenceExprSyntax.self),
           calledExpression.baseName.text == "Button" {
            // Attempt to extract label text (simplified)
            let line = node.startLocation(converter: SourceLocationConverter(fileName: fileName, tree: node)).line
            foundElements.append(UIElement(type: "SwiftUI.Button", name: "Button_L\(line)", file: fileName, line: line))
        }
        return.visitChildren
    }
    
    // Detect UIKit UIButtons (Variable declarations)
    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        for binding in node.bindings {
            if let type = binding.typeAnnotation?.type.as(IdentifierTypeSyntax.self),
               type.name.text == "UIButton" {
                if let identifier = binding.pattern.as(IdentifierPatternSyntax.self) {
                    let line = node.startLocation(converter: SourceLocationConverter(fileName: fileName, tree: node)).line
                    foundElements.append(UIElement(type: "UIButton", name: identifier.identifier.text, file: fileName, line: line))
                }
            }
        }
        return.visitChildren
    }
}
