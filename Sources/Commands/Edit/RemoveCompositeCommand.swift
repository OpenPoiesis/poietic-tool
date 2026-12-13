//
//  RemovePlaneCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/03/2025.
//


@preconcurrency import ArgumentParser
import PoieticCore

// TODO: Add possibility of using multiple references

extension PoieticTool {
    struct RemoveComposite: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove a composite with all of its versions"
            )

        @OptionGroup var globalOptions: Options

        @Argument(help: "IDs of composites to be removed")
        var references: [String]
        
        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)

            guard !references.isEmpty else {
                infoPrint("Nothing to be removed")
                return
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
            infoPrint("Removed \(toRemove.count) composites.")
        }
    }
}
