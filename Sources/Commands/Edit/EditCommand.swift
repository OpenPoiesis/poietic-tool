//
//  EditCommand.swift
//
//
//  Created by Stefan Urbanek on 29/06/2023.
//

@preconcurrency import ArgumentParser

struct EditOptions: ParsableArguments {
    @Option(name: [.customLong("composite")], help: "Composite or composite version ID to base edits on. If not provided, the current version of the main composite is assumed.")
    var deriveRef: String?
    @Flag(name: [.customLong("append-history")],
          inversion: .prefixedNo,
          help: "Flag whether the new version will be appended to the history")
    var appendHistory: Bool = true
}

// GENERAL RULE: Add only commands that require a transaction, are undoable or modify history.

extension PoieticTool {
    struct Edit: ParsableCommand {
        static let configuration
        = CommandConfiguration(
            abstract: "Edit an object or a selection of objects",
            subcommands: [
                SetAttributes.self,
                UnsetAttributes.self,
                Undo.self,
                Redo.self,
                Add.self,
                Connect.self,
                Remove.self,
                AutoParameters.self,
                Layout.self,
                Align.self,
                PruneHistory.self,
                CreateComposite.self,
                RemoveComposite.self,
            ]
        )
    }
}

