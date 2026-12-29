//
//  ListRootsCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListRoots: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "roots",
            abstract: "List named root composites"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        // TODO: Unify RootEntry (ID) with MachineContent.Root (string)
        struct RootEntry {
            let name: String
            let compositeID: CompositeID
        }
        typealias Value = [RootEntry]

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .roots }

            struct Root: Encodable {
                let name: String
                let composite: Output.PersistentID

                enum CodingKeys: String, CodingKey {
                    case name
                    case composite
                }
            }

            let roots: [Root]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let roots = session.design.roots
                .map { name, composite in
                    RootEntry(name: name,
                              compositeID: composite.compositeID)
                }
                .sorted { $0.name.lexicographicallyPrecedes($1.name) }

            return Outcome(value: roots)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            let roots = outcome.value.map {
                MachineContent.Root(name: $0.name,
                                     composite: Output.PersistentID($0.compositeID))
            }
            return MachineContent(roots: roots)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            // Plain lines, not an outline: this report is easy to pipe and the
            // "Roots" heading would add nothing.
            return FormattedList(collection: outcome.value) {
                "\($0.name): \($0.compositeID.stringValue)"
            }
        }
    }
}
