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
    struct PruneHistory: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "prune-history",
                abstract: "Remove composite versions in the undo/redo history and keep the current version and versions outside the history. Other composites remain untouched."
            )

        @OptionGroup var globalOptions: Options
        @Option(name: [.customLong("composite")],
                help: "Composite or composite version ID whose history is pruned. If not provided, the main composite is used.")
        var compositeRef: String?

        @Option(name: [.customLong("keep")], help: "Keep composite version with given ID. Must be within the pruned composite.")
        var keepRef: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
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
            
            // Keep the selected version and every version that no history
            // point references (e.g. committed with --no-append-history).
            // Pruning only history-referenced versions preserves untracked
            // work; pruning 'keeping:' alone would destroy it.
            let allVersionIDs = design.compositeVersions(of: compositeID).map { $0.id }
            var historyVersionIDs: Set<CompositeVersionID> = []
            for point in design.history.points {
                if let versionID = point.state[compositeID] {
                    historyVersionIDs.insert(versionID)
                }
            }
            let keepIDs: Set<CompositeVersionID> = Set([keepID])
                .union(allVersionIDs.filter { !historyVersionIDs.contains($0) })
            let pruneIDs = Set(allVersionIDs).subtracting(keepIDs)

            design.prune(compositeID, versions: Array(pruneIDs))
            let removed = Array(pruneIDs)

            try session.save()
            
            if removed.count > 0 {
                infoPrint("Removed \(removed.count) versions.")
            }
            else {
                infoPrint("History is empty, nothing removed.")
            }
        }
    }

}
