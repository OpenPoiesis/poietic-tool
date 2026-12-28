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
    struct Add: ProjectedOutcomeCommand {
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

        @OptionGroup var options: EditOptions

        @Argument(help: "Type of the object to be created")
        var typeName: String

        @Argument(help: "Attributes to be set in form 'attribute=value'")
        var attributeAssignments: [String] = []

        struct CreatedObjectOutcome {
            let objectID: ObjectID
            let compositeVersionID: CompositeVersionID
            let edit: Output.CompositeEditResult
        }
        typealias Value = CreatedObjectOutcome
        typealias MachineContent = Output.CompositeEditResult

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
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

            try session.save(appendHistory: options.appendHistory)

            let edit = Output.CompositeEditResult(draft: trans, newVersion: trans.id)
            return Outcome(value: CreatedObjectOutcome(objectID: object.objectID,
                                                      compositeVersionID: trans.id,
                                                      edit: edit))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent {
            return outcome.value.edit
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            "Created object \(outcome.value.objectID.stringValue) in composite version \(outcome.value.compositeVersionID.stringValue)"
        }
    }
}
