//
//  CreateCompositeCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/03/2025.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

// TODO: Add import

extension PoieticTool {
    struct CreateComposite: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "create-composite",
                abstract: "Create a new composite",
                usage: """
Create a new composite:

    poietic edit create-composite

"""
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Flag(name: [.customLong("set-main")], inversion: .prefixedNo,
              help: "Set newly created composite as main")
        var setMain: Bool = false

        @Option(name: [.customLong("id")], help: "Create a composite with given id")
        var requestedID: String?

        struct CreatedCompositeOutcome {
            let compositeID: CompositeID
            let versionID: CompositeVersionID
        }
        typealias Value = CreatedCompositeOutcome

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .editResult }

            let composite: Output.PersistentID
            let version: Output.PersistentID

            enum CodingKeys: String, CodingKey {
                case composite
                case version
            }
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let design = session.design

            let transaction = session.createOrReuseTransaction()
            
            let draft: CompositeDraft
            if let requestedID {
                guard let compositeID = CompositeID(requestedID) else {
                    throw ToolError.invalidID(requestedID)
                }
                guard !design.contains(composite: compositeID) else {
                    throw ToolError.duplicateID(compositeID, .composite)
                }
                draft = transaction.createComposite(requiredCompositeID: compositeID)
            }
            else {
                draft = transaction.createComposite()
            }

            try session.commit()
            if setMain {
                design.setMain(composite: draft.compositeID)
            }
            try session.persist()

            return Outcome(value: CreatedCompositeOutcome(
                compositeID: draft.compositeID,
                versionID: draft.id
            ))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(
                composite: Output.PersistentID(outcome.value.compositeID),
                version: Output.PersistentID(outcome.value.versionID)
            )
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            "Created composite \(outcome.value.compositeID.stringValue), version \(outcome.value.versionID.stringValue)"
        }
    }
}
