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
    struct Remove: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove an object – a node or a connection"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be removed")
        var reference: String
        
        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let removed = draft.removeCascading(object.objectID)

            try session.legacySave(appendHistory: options.appendHistory)

            infoPrint("Removed object: \(object.objectID)")
            if !removed.isEmpty {
                let list = removed.map { $0.stringValue }.joined(separator: ", ")
                infoPrint("Removed cascading: \(list)")
            }
        }
    }
}
