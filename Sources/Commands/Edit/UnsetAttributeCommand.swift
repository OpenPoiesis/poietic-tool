//
//  UnsetAttributeCommand.swift
//
//
//  Created by Stefan Urbanek on 24/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct UnsetAttributes: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "unset",
                abstract: "Remove values of multiple attributes"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be modified")
        var reference: String

        @Argument(help: "Attributes to be unset")
        var names: [String]

        struct AttributesOutcome {
            let objectID: ObjectID
            let attributes: [String]
            let edit: Output.CompositeEditResult
        }
        typealias Value = AttributesOutcome
        typealias MachineContent = Output.CompositeEditResult

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let mutableObject = draft.mutate(object.objectID)

            for name in names {
                mutableObject.removeAttribute(forKey: name)
            }

            try session.save(appendHistory: options.appendHistory)

            let edit = Output.CompositeEditResult(draft: draft, newVersion: draft.id)
            return Outcome(value: AttributesOutcome(objectID: object.objectID,
                                                    attributes: names,
                                                    edit: edit))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent {
            return outcome.value.edit
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            "Attributes removed from object \(outcome.value.objectID.stringValue): \(outcome.value.attributes.joined(separator: ", "))"
        }
    }
}
