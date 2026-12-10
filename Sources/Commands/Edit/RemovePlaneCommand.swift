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
    struct RemovePlane: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove a plane"
            )

        @OptionGroup var globalOptions: Options

        @Argument(help: "IDs or names of planes to be removed")
        var references: [String]
        
        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)

            guard !references.isEmpty else {
                infoPrint("Nothing to be removed")
                return
            }

            var toRemove: [CompositeVersionID] = []
            
            for ref in references {
                let composite = try session.version(ref)
                toRemove.append(composite.id)
            }

            for id in toRemove {
                session.design.removeCompositeVersion(id)
            }

            try session.save()
            infoPrint("Removed \(toRemove.count) planes.")
        }
    }
}
