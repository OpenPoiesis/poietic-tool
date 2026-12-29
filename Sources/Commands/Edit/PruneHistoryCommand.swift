//
//  PruneHistoryCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 27/03/2025.
//

@preconcurrency import ArgumentParser
import PoieticCore

// TODO: Allow "smart" pruning options, such as only non-simulation related changes (position/style); requires composite version diffing

extension PoieticTool {
    struct PruneHistory: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "prune-history",
                abstract: "Remove all composite versions in the undo/redo history and keep just the current version. Other composites remain untouched."
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        @Option(name: [.customLong("composite")],
                help: "Composite or composite version ID whose history is pruned. If not provided, the main composite is used.")
        var compositeRef: String?

        @Option(name: [.customLong("keep")], help: "Keep composite version with given ID. Must be within the pruned composite.")
        var keepRef: String?

        struct PruneHistoryOutcome {
            let compositeID: CompositeID
            let keptVersionID: CompositeVersionID
            let removedVersionIDs: [CompositeVersionID]
        }
        typealias Value = PruneHistoryOutcome

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .history }

            let composite: Output.PersistentID
            let keptVersion: Output.PersistentID
            let removedVersions: [Output.PersistentID]

            enum CodingKeys: String, CodingKey {
                case composite
                case keptVersion = "kept"
                case removedVersions = "removed"
            }
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let design = session.design
            
            
            let compositeID: CompositeID
            if let compositeRef {
                if let id = CompositeID(compositeRef), design.contains(composite: id) {
                    compositeID = id
                }
                else if let versionID = CompositeVersionID(compositeRef),
                        let version = design.compositeVersion(versionID) {
                    compositeID = version.compositeID
                }
                else {
                    throw ToolError.unknownComposite(compositeRef)
                }
            }
            else if let id = design.mainCompositeID {
                compositeID = id
            }
            else {
                throw ToolError.IDRequired("composite")
            }
            
            let keepID: CompositeVersionID
            if let keepRef {
                let version = try session.version(keepRef)
                keepID = version.id
            }
            else if let version = design.currentCompositeVersion(of: compositeID) {
                keepID = version.id
            }
            else {
                throw ToolError.IDRequired("composite version")
            }
            
            
            
            if !design.contains(compositeVersion: keepID, inComposite: compositeID) {
                throw ToolError.unknownID(keepID, .compositeVersion, "composite \(compositeID)")
            }
            
            let removed = design.prune(compositeID, keeping: keepID)

            try session.save()

            return Outcome(value: PruneHistoryOutcome(
                compositeID: compositeID,
                keptVersionID: keepID,
                removedVersionIDs: removed
            ))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(
                composite: Output.PersistentID(outcome.value.compositeID),
                keptVersion: Output.PersistentID(outcome.value.keptVersionID),
                removedVersions: outcome.value.removedVersionIDs.map { Output.PersistentID($0) }
            )
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            if outcome.value.removedVersionIDs.isEmpty {
                return "History is empty, nothing removed."
            }
            return "Removed \(outcome.value.removedVersionIDs.count) versions."
        }
    }
}
