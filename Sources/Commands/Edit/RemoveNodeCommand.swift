//
//  RemoveNodeCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore

// TODO: Add possibility of using multiple references

extension PoieticTool {
    struct Remove: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove an object – a node or a connection"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be removed")
        var reference: String

        struct RemovedObjectOutcome {
            let objectID: ObjectID
            let cascadedObjectIDs: [ObjectID]
            let change: Output.Change
        }
        typealias Value = RemovedObjectOutcome

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let removed = draft.removeCascading(object.objectID)

            try session.save(appendHistory: options.appendHistory)

            let cascaded = removed
                .filter { $0 != object.objectID }
                .sorted { $0.rawValue < $1.rawValue }

            let change = Output.Change(draft: draft, session: session, newVersion: draft.id)
            return Outcome(value: RemovedObjectOutcome(
                objectID: object.objectID,
                cascadedObjectIDs: cascaded,
                change: change
            ))
        }

        func changes(for outcome: Outcome<Value>,
                     in context: ExecutionContext) -> Output.Change? {
            return outcome.value.change
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let value = outcome.value
            return CustomReport { output in
                output.printLine("Removed object \(value.objectID.stringValue)")
                if !value.cascadedObjectIDs.isEmpty {
                    let ids = value.cascadedObjectIDs
                        .map { $0.stringValue }
                        .joined(separator: ", ")
                    output.printLine("Removed cascading: \(ids)")
                }
            }
        }
    }
}
