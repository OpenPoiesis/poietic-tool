//
//  AddNodeCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows


// TODO: Add option to use foreign object JSON representation
// TODO: Add option to use JSON attributes
// TODO: Add option to specify object ID

extension PoieticTool {
    struct Add: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "add",
                abstract: "Create a new node or an unstructured object",
                usage: """
Create a new node:

poietic edit add Stock name=account formula=100
poietic edit add FlowRate name=expenses formula=50
"""
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        @Argument(help: "Type of the object to be created")
        var typeName: String

        @Argument(help: "Attributes to be set in form 'attribute=value'")
        var attributeAssignments: [String] = []

        struct Payload: Encodable, OutputTextPresentable {
            let objectID: String
            let compositeVersionID: String

            var outputText: String {
                "Created object \(objectID) in composite version \(compositeVersionID)"
            }

            enum CodingKeys: String, CodingKey {
                case objectID = "object_id"
                case compositeVersionID = "composite_version_id"
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let trans = try session.createDraft(deriving: options.deriveRef)

            guard let type = StockFlowDomain.StockFlowMetamodel.objectType(name: typeName) else {
                throw ToolError.unknownObjectType(typeName)
            }

            let object: ObjectDraft
            
            switch type.topologyType {
            case .unstructured:
                object = trans.create(type)
            case .node:
                object = trans.create(type, topology: .node)
            default:
                throw ToolError.topologyTypeMismatch("node or unstructured",
                                                       type.topologyType.rawValue)
            }
            
            for item in attributeAssignments {
                guard let split = parseValueAssignment(item) else {
                    throw ToolError.invalidAttributeAssignment(item)
                }
                let (name, stringValue) = split
                try setAttributeFromString(object: object,
                                           attribute: name,
                                           string: stringValue)

            }

            switch try session.saveForOutput(appendHistory: options.appendHistory) {
            case .saved:
                return Output.Result(
                    kind: .editResult,
                    content: Payload(objectID: object.objectID.stringValue,
                                     compositeVersionID: trans.id.stringValue)
                )
            case .designIssues(let issues):
                return Output.Result(status: .error, issues: issues, error: .designIssues)
            }
        }
    }
}
