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
            let change: Output.Change
        }
        typealias Value = AttributesOutcome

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

            let change = Output.Change(draft: draft, session: session, newVersion: draft.id)
            return Outcome(value: AttributesOutcome(objectID: object.objectID,
                                                    attributes: names,
                                                    change: change))
        }

        func changes(for outcome: Outcome<Value>,
                     in context: ExecutionContext) -> Output.Change? {
            return outcome.value.change
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            "Attributes removed from object \(outcome.value.objectID.stringValue): \(outcome.value.attributes.joined(separator: ", "))"
        }
    }
}
