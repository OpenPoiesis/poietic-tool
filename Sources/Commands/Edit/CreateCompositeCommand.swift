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
    struct CreateComposite: StructuredOutputCommand {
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
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @Flag(name: [.customLong("set-main")], inversion: .prefixedNo,
              help: "Set newly created composite as main")
        var setMain: Bool = false

        @Option(name: [.customLong("id")], help: "Create a composite with given id")
        var requestedID: String?

        struct Payload: Encodable, OutputTextPresentable {
            let compositeID: String
            let versionID: String

            var outputText: String {
                "Created composite \(compositeID), version \(versionID)"
            }

            enum CodingKeys: String, CodingKey {
                case compositeID = "composite_id"
                case versionID = "version_id"
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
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

            // The main root can only be set after the composite exists. Commit first, then set
            // the optional main root, then persist. This explicit split is intentionally not
            // folded into save().
            try session.commit()
            if setMain {
                design.setMain(composite: draft.compositeID)
            }
            try session.persist()

            return Output.Result(
                kind: .editResult,
                content: Payload(compositeID: draft.compositeID.stringValue,
                                 versionID: draft.id.stringValue)
            )
        }
    }
}
