//
//  PruneHistoryCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 27/03/2025.
//

@preconcurrency import ArgumentParser
import PoieticCore

// TODO: Allow "smart" pruning options, such as only non-simulation related changes (position/style); requires plane diffing

extension PoieticTool {
    struct PruneHistory: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "prune-history",
                abstract: "Remove all planes in the undo/redo history and keep just the current plane. Other non-history related planes remain untouched."
            )

        @OptionGroup var globalOptions: Options
        @Option(name: [.customLong("id")], help: "Prune history of given composite. If not provided, main will be considered.")
        var compositeRef: String?

        @Option(name: [.customLong("keep")], help: "Keep composite version with given ID. Must be within the pruned composite.")
        var keepRef: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design
            
            
            let compositeID: CompositeID
            if let compositeRef {
                compositeID = try session.compositeID(compositeRef)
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
            else if let id = design.currentVersionID {
                keepID = id
            }
            else {
                throw ToolError.IDRequired("composite version")
            }
           
            
            
            if !design.contains(compositeVersion: keepID, inComposite: compositeID) {
                throw ToolError.unknownID(keepID, .compositeVersion, "composite \(compositeID)")
            }
            
            let removed = design.prune(compositeID, keeping: keepID)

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
