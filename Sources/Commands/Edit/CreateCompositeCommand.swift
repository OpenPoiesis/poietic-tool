//
//  CreatePlaneCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/03/2025.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

// TODO: Add import

extension PoieticTool {
    struct CreateComposite: ParsableCommand {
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

        @Option(help: "Name of the new composite")
        var name: String?

        @Option(name: [.customLong("id")], help: "Create a composite with given id")
        var requestedID: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design
            let createdRef: String

            let transaction = design.beginTransaction()
            
            let draft: CompositeDraft
            if let requestedID {
                guard let compositeID = ObjectID(requestedID) else {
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
            try design.commit(transaction)

            try session.save()

            infoPrint("Created composite \(draft.compositeID), version \(draft.id)")
        }
    }
}
