//
//  SetRootCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 20/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct SetRoot: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "set-root",
                abstract: "Set or unset a named root composite",
                usage: """
Set a composite ID 10 as main:

    poietic set-root main 10

Unset a root:

    poietic set-root --unset bookmarks

"""
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Flag(name: [.customLong("unset")],
              help: "Unset a root named")
        var unset: Bool = false

        @Argument(help: "Name of a root to be set or unset")
        var name: String

        @Argument(help: "Composite ID to be set")
        var compositeID: String?

        struct SetRootOutcome {
            let name: String
            let compositeID: CompositeID?
            let changed: Bool
        }
        typealias Value = SetRootOutcome

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .rootChange }

            let name: String
            let composite: Output.PersistentID?
            let changed: Bool

            enum CodingKeys: String, CodingKey {
                case name
                case composite
                case changed
            }
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let design = session.design

            let rootName = name
            let result: SetRootOutcome
            var changed = false

            if unset {
                guard compositeID == nil else {
                    throw ToolError.IDRequired("Composite ID must not be provided with --unset")
                }
                if design.roots[rootName]?.compositeID != nil {
                    design.unsetRoot(name: rootName)
                    changed = true
                }
                result = SetRootOutcome(name: rootName, compositeID: nil, changed: changed)
            }
            else { // set
                guard let compositeID else {
                    throw ToolError.IDRequired("Composite ID required")
                }
                let id = try session.compositeID(compositeID)
                if design.roots[rootName]?.compositeID != id {
                    design.setRoot(name: rootName, composite: id)
                    changed = true
                }
                result = SetRootOutcome(name: rootName,
                                        compositeID: id,
                                        changed: changed)
            }

            if changed {
                try session.save()
            }

            return Outcome(value: result)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(name: outcome.value.name,
                                  composite: outcome.value.compositeID.map { Output.PersistentID($0) },
                                  changed: outcome.value.changed)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let result = outcome.value
            if let compositeID = result.compositeID {
                if result.changed {
                    return "Root '\(result.name)' set to composite \(compositeID.stringValue)."
                }
                return "Root '\(result.name)' is already \(compositeID.stringValue). No changes made."
            }

            if result.changed {
                return "Root '\(result.name)' unset."
            }
            return "Root '\(result.name)' was not previously set. No changes made."
        }
    }
}
