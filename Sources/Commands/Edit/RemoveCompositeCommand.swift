//
//  RemoveCompositeCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/03/2025.
//


@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct RemoveComposite: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove a composite with all of its versions"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Argument(help: "IDs of composites to be removed")
        var references: [String]

        struct RemoveCompositeOutcome {
            let count: Int
        }
        typealias Value = RemoveCompositeOutcome

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .editResult }

            let count: Int
        }
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)

            guard !references.isEmpty else {
                return Outcome(value: RemoveCompositeOutcome(count: 0))
            }

            var toRemove: Set<CompositeID> = Set()
            
            for ref in references {
                let compositeID = try session.compositeID(ref)
                toRemove.insert(compositeID)
            }

            for id in toRemove {
                session.design.removeComposite(id)
            }

            try session.save()

            return Outcome(value: RemoveCompositeOutcome(count: toRemove.count))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(count: outcome.value.count)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            if outcome.value.count == 0 {
                return "Nothing to be removed"
            }
            return "Removed \(outcome.value.count) composite\(outcome.value.count == 1 ? "" : "s")."
        }
    }
}
