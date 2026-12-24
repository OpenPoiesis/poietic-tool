//
//  SetAttributeCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore

// TODO: Add import from CSV for multiple attributes and objects
// TODO: Add import from JSON for multiple attributes and objects

extension PoieticTool {
    struct SetAttributes: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "set",
                abstract: "Set value of one or more attributes of an object.",
                //  ^--------|---------|---------|---------|---------|---------|---------|---------$
                discussion: """
                    Sets attributes of an object specified by its name or ID. The attributes are
                    listed in form: attribute=value.
                    
                    Examples:
                    
                    poietic edit set fish formula=1000 color=azure
                    poietic edit set fish_birth_rate formula="coeficient * fish"
                    poietic edit set shark position="[100,150]"
                    """
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be modified")
        var reference: String

        @Argument(help: "Attributes to set in form: attribute=value")
        var assignments: [String]

        struct Payload: Encodable, OutputTextPresentable {
            let objectID: String
            let compositeVersionID: String
            let attributes: [String]

            var outputText: String {
                "Attributes set in object \(objectID): \(attributes.joined(separator: ", "))"
            }

            enum CodingKeys: String, CodingKey {
                case objectID = "object_id"
                case compositeVersionID = "composite_version_id"
                case attributes
            }
        }

        mutating func validate() throws {
            guard !assignments.isEmpty else {
                throw ValidationError("At least one 'attribute=value' assignment is required")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let mutableObject = draft.mutate(object.objectID)

            var names: [String] = []
            
            for item in assignments {
                guard let split = parseValueAssignment(item) else {
                    throw ToolError.invalidAttributeAssignment(item)
                }

                let (name, stringValue) = split

                names.append(name)
                try setAttributeFromString(object: mutableObject,
                                           attribute: name,
                                           string: stringValue)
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
