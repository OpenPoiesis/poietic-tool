//
//  SetRootCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 20/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct SetRoot: ParsableCommand {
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

        @Flag(name: [.customLong("unset")],
              help: "Unset a root named")
        var unset: Bool = false

        @Argument(help: "Name of a root to be set or unset")
        var name: String

        @Argument(help: "Composite ID to be set")
        var compositeID: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design
            let message: String
            
            if unset {
                guard compositeID == nil else {
                    throw ToolError.IDRequired("Composite ID must not be provided with --unset")
                }
                guard let id = design.roots[name]?.compositeID else {
                    infoPrint("Root '\(name)' was not previously set. No changes made.")
                    return
                }
                design.unsetRoot(name: name)
                message = "Root '\(name)' unset from composite \(id)."
            }
            else { // set
                guard let compositeID else {
                    throw ToolError.IDRequired("Composite ID required")
                }
                let id = try session.compositeID(compositeID)
                guard design.roots[name]?.compositeID != id else {
                    infoPrint("Root '\(name)' is already \(id). No changes made.")
                    return
                }
                design.setRoot(name: name, composite: id)
                message = "Root '\(name)' set to composite \(id)."
            }
            
            try session.persist()
            infoPrint(message)
        }
    }
}
