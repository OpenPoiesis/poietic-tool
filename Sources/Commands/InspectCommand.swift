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
    struct Inspect: ProjectedOutcomeCommand {
        typealias Value = ObjectVersion
        
        static let configuration
            = CommandConfiguration(commandName: "inspect", abstract: "Inspect an object")
        @OptionGroup var options: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to get object from. Default: current main composite version.")
        var compositeRef: String?
        
        @Argument(help: "ID or a name of an object to be described")
        var reference: String

        struct MachineContent: OutputContent {
            let kind: Output.ContentKind = .object

            let objectID: String
            let versionID: String
            let type: String
            let topology: Output.Topology
            let attributes: [Output.AttributeSnapshot]

            enum CodingKeys: String, CodingKey {
                case objectID = "object_id"
                case versionID = "version_id"
                case type
                case topology
                case attributes
            }

            func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(objectID, forKey: .objectID)
                try container.encode(versionID, forKey: .versionID)
                try container.encode(type, forKey: .type)
                try container.encode(topology, forKey: .topology)
                try container.encode(attributes, forKey: .attributes)
            }
        }
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: options.designLocation)
            let composite = try session.version(compositeRef)
            
            guard let object = composite.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }
            
            return Outcome(value: object, status: .ok, issues: [])
        }
        
        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) throws -> MachineContent
        {
            let attributes = attributeSnapshots(outcome.value).filter { $0.value != nil }
            return MachineContent(
                objectID: outcome.value.objectID.stringValue,
                versionID: outcome.value.versionID.stringValue,
                type: outcome.value.type.name,
                topology: Output.Topology(outcome.value.topology),
                attributes: attributes
            )
        }
        
        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) throws -> TextOutline
        {
            return makeObjectOutline(outcome.value, verbose: context.outputOptions.verbose)
        }
    }
}

/// Stored attribute values in a stable order: declared attributes in
/// metamodel order, then undeclared attributes by name.
func attributeSnapshots(_ object: ObjectVersion) -> [Output.AttributeSnapshot] {
    var attributes: [Output.AttributeSnapshot] = []
    var seen: Set<String> = Set()
    
    for attribute in object.type.attributes {
        let snapshot = Output.AttributeSnapshot(
            name: attribute.name,
            value: object[attribute.name],
        )
        attributes.append(snapshot)
        seen.insert(attribute.name)
    }
    
    let remaining = Set(object.attributes.keys).subtracting(seen).sorted()
    
    for key in remaining {
        let snapshot = Output.AttributeSnapshot(
            name: key,
            value: object[key],
        )
        attributes.append(snapshot)
    }

    return attributes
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
