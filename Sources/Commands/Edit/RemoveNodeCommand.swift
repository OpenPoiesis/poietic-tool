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
    struct Remove: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove an object – a node or a connection"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be removed")
        var reference: String

        struct Payload: Encodable, OutputTextPresentable {
            let objectID: String
            let cascadedObjectIDs: [String]
            let compositeVersionID: String

            var outputText: String {
                var lines = ["Removed object \(objectID)"]
                if !cascadedObjectIDs.isEmpty {
                    lines.append("Removed cascading: \(cascadedObjectIDs.joined(separator: ", "))")
                }
                return lines.joined(separator: "\n")
            }

            enum CodingKeys: String, CodingKey {
                case objectID = "object_id"
                case cascadedObjectIDs = "cascaded_object_ids"
                case compositeVersionID = "composite_version_id"
            }
        }
        
        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let removed = draft.removeCascading(object.objectID)

            try session.save(appendHistory: options.appendHistory)

            let cascaded = removed
                .filter { $0 != object.objectID }
                .sorted { $0.rawValue < $1.rawValue }
                .map { $0.stringValue }

            return Output.Result(
                kind: .editResult,
                content: Payload(objectID: object.objectID.stringValue,
                                 cascadedObjectIDs: cascaded,
                                 compositeVersionID: draft.id.stringValue)
            )
        }
    }
}
