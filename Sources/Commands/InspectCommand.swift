//
//  InspectCommand.swift
//
//
//  Created by Stefan Urbanek on 29/06/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import Foundation


extension PoieticTool {
    struct Inspect: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(commandName: "inspect", abstract: "Inspect an object")
        @OptionGroup var options: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode { return outputOptions.jsonResponse ? .json : .text }

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to get object from. Default: current main composite version.")
        var compositeRef: String?
        
        @Flag(name: [.customLong("verbose")], help: "Show detailed information")
        var verbose: Bool = false

        @Argument(help: "ID or a name of an object to be described")
        var reference: String

        struct Payload: Encodable, OutputTextPresentable {
            let outline: TextOutline

            func encode(to encoder: any Encoder) throws {
                var container = encoder.singleValueContainer()
                try container.encode(outline)
            }

            var outputText: String {
                outline.toText()
            }
        }
        
        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: options.designLocation)
            let composite = try session.version(compositeRef)
            
            guard let object = composite.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }
            
            let outline = makeObjectOutline(object, verbose: verbose)
            return Output.Result(kind: .objects, content: Payload(outline: outline))
        }
    }
}

func makeObjectOutline(_ object: ObjectVersion, verbose: Bool) -> TextOutline {
    var objectItems: [TextOutline.Item] = [
        .init(title: "Type", value: "\(object.type.name)"),
        .init(title: "Object ID", value: "\(object.objectID)"),
        .init(title: "Version ID", value: "\(object.versionID)"),
        .init(title: "Topology", value: "\(object.topology.type)"),
    ]
    
    let traits = object.type.traits.map { $0.name }.joined(separator: ", ")
    objectItems.append(.init(title: "Traits", value: traits))
    
    if object.type.hasTrait(BasicDomain.Traits.Name),
       let name: String = object["name"]
    {
        let normalized = NormalizedName(name: name)
        objectItems.append(.init(title: "Normalized Name", value: normalized.key))
        objectItems.append(.init(title: "Display Name", value: normalized.displayName))
    }
    
    var sections: [TextOutline.Section] = [
        .init(title: "Object", items: objectItems),
    ]
    
    var attributeItems: [TextOutline.Item] = []
    var seenAttributes: [String] = []
    
    for trait in object.type.traits {
        if trait.attributes.isEmpty {
            continue
        }
        
        for attr in trait.attributes {
            let rawValue = object[attr.name]
            var displayValue: String
            if let rawValue {
                displayValue = String(describing: rawValue)
            }
            else {
                displayValue = "(no value)"
            }
            if let rawValue, verbose {
                displayValue += " (\(rawValue.valueType))"
            }
            
            attributeItems.append(.init(title: attr.name, value: displayValue))
            seenAttributes.append(attr.name)
        }
    }
    
    if !attributeItems.isEmpty {
        sections.append(.init(title: "Attributes", items: attributeItems))
    }
    
    var orphanedItems: [TextOutline.Item] = []
    
    for (name, value) in object.attributes {
        if seenAttributes.contains(name) {
            continue
        }
        
        var displayValue = String(describing: value)
        if verbose {
            displayValue += " (\(value.valueType))"
        }
        
        orphanedItems.append(.init(title: name, value: displayValue))
    }
    
    if !orphanedItems.isEmpty {
        sections.append(.init(title: "Extra Attributes", items: orphanedItems))
    }
    
    return TextOutline(sections: sections)
}
