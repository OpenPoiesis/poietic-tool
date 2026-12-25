//
//  ConnectCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

// TODO: Allow setting attributes on creation

extension PoieticTool {
    struct Connect: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "connect",
                abstract: "Create a new connection (edge) between two nodes"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        @Argument(help: "Type of the connection to be created")
        var typeName: String

        @Argument(help: "Reference to the connection's origin node")
        var origin: String

        @Argument(help: "Reference to the connection's target node")
        var target: String

        @Argument(help: "Attributes to be set in form 'attribute=value'")
        var attributeAssignments: [String] = []

        struct Payload: Encodable, OutputTextPresentable {
            let edgeID: String
            let compositeVersionID: String

            var outputText: String {
                "Created edge \(edgeID) in composite version \(compositeVersionID)"
            }

            enum CodingKeys: String, CodingKey {
                case edgeID = "edge_id"
                case compositeVersionID = "composite_version_id"
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let trans = try session.createDraft(deriving: options.deriveRef)

            guard let type = StockFlowDomain.StockFlowMetamodel.objectType(name: typeName) else {
                throw ToolError.unknownObjectType(typeName)
            }
            
            guard type.topologyType == .edge else {
                throw ToolError.topologyTypeMismatch(TopologyType.edge.rawValue,
                                                       type.topologyType.rawValue)
            }
            
            guard let originObject = trans.object(stringReference: self.origin) else {
                throw ToolError.unknownObject( self.origin)
            }
            
            guard originObject.topology == .node else {
                throw ToolError.nodeExpected(self.origin)

            }
            
            guard let targetObject = trans.object(stringReference: self.target) else {
                throw ToolError.unknownObject(self.target)
            }

            guard targetObject.topology == .node else {
                throw ToolError.nodeExpected(target)

            }

            let edge = trans.create(type, topology: .edge(originObject.objectID, targetObject.objectID))
            
            for item in attributeAssignments {
                guard let split = parseValueAssignment(item) else {
                    throw ToolError.invalidAttributeAssignment(item)
                }
                let (name, stringValue) = split
                try setAttributeFromString(object: edge,
                                           attribute: name,
                                           string: stringValue)

            }
            
            try session.save(appendHistory: options.appendHistory)

            return Output.Result(
                kind: .editResult,
                content: Payload(edgeID: edge.objectID.stringValue,
                                 compositeVersionID: trans.id.stringValue)
            )
        }
    }

}


