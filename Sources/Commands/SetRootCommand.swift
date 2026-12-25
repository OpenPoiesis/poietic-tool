//
//  SetRootCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 20/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct SetRoot: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "set-root",
                abstract: "Set or unset a named root composite",
                usage: """
Set a composite ID 10 as main:

    poietic set-root main 10

Unset a root:

    poietic set-root --unset bookmarks

"""
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @Flag(name: [.customLong("unset")],
              help: "Unset a root named")
        var unset: Bool = false

        @Argument(help: "Name of a root to be set or unset")
        var name: String

        @Argument(help: "Composite ID to be set")
        var compositeID: String?

        struct Payload: Encodable, OutputTextPresentable {
            let name: String
            let compositeID: String?
            let changed: Bool

            var outputText: String {
                if let compositeID {
                    if changed {
                        return "Root '\(name)' set to composite \(compositeID)."
                    }
                    return "Root '\(name)' is already \(compositeID). No changes made."
                }

                if changed {
                    return "Root '\(name)' unset."
                }
                return "Root '\(name)' was not previously set. No changes made."
            }

            enum CodingKeys: String, CodingKey {
                case name
                case compositeID = "composite_id"
                case changed
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design

            let rootName = name
            let result: Payload
            var changed = false

            if unset {
                guard compositeID == nil else {
                    throw ToolError.IDRequired("Composite ID must not be provided with --unset")
                }
                if design.roots[rootName]?.compositeID != nil {
                    design.unsetRoot(name: rootName)
                    changed = true
                }
                result = Payload(name: rootName, compositeID: nil, changed: changed)
            }
            else { // set
                guard let compositeID else {
                    throw ToolError.IDRequired("Composite ID required")
                }
                let id = try session.compositeID(compositeID)
                if design.roots[rootName]?.compositeID != id {
                    design.setRoot(name: rootName, composite: id)
                    changed = true
                }
                result = Payload(name: rootName,
                                 compositeID: id.stringValue,
                                 changed: changed)
            }

            if changed {
                try session.save()
            }

            return Output.Result(kind: .selection, content: result)
        }
    }
}
