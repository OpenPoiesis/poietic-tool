//
//  UnsetAttributeCommand.swift
//
//
//  Created by Stefan Urbanek on 24/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct UnsetAttributes: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "unset",
                abstract: "Remove values of multiple attributes"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be modified")
        var reference: String

        @Argument(help: "Attributes to be unset")
        var names: [String]

        struct Payload: Encodable, OutputTextPresentable {
            let objectID: String
            let compositeVersionID: String
            let attributes: [String]

            var outputText: String {
                "Attributes removed from object \(objectID): \(attributes.joined(separator: ", "))"
            }

            enum CodingKeys: String, CodingKey {
                case objectID = "object_id"
                case compositeVersionID = "composite_version_id"
                case attributes
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let mutableObject = draft.mutate(object.objectID)

            for name in names {
                mutableObject.removeAttribute(forKey: name)
            }

            switch try session.saveForOutput(appendHistory: options.appendHistory) {
            case .saved:
                return Output.Result(
                    kind: .editResult,
                    content: Payload(objectID: object.objectID.stringValue,
                                     compositeVersionID: draft.id.stringValue,
                                     attributes: names)
                )
            case .designIssues(let issues):
                return Output.Result(status: .error, issues: issues, error: .designIssues)
            }
        }
    }
}
