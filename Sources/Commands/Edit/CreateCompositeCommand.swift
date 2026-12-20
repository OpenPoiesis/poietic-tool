//
//  CreateCompositeCommand.swift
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

        @Flag(name: [.customLong("set-main")], inversion: .prefixedNo,
              help: "Set newly created composite as main")
        var setMain: Bool = false

        @Option(name: [.customLong("id")], help: "Create a composite with given id")
        var requestedID: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design

            let transaction = session.createOrReuseTransaction()
            
            let draft: CompositeDraft
            if let requestedID {
                guard let compositeID = CompositeID(requestedID) else {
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

            try session.commit()
            if setMain {
                design.setMain(composite: draft.compositeID)
            }
            try session.persist()

            infoPrint("Created composite \(draft.compositeID), version \(draft.id)")
        }
    }
}
