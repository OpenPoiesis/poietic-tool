//
//  UndoRedoCommands.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct Undo: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Undo last change"
            )

        @OptionGroup var globalOptions: Options

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)

            if !session.design.canUndo {
                throw ToolError.noChangesToUndo
            }
            
            session.design.undo()

            try session.save()
            infoPrint("Did undo")
        }
    }

}

extension PoieticTool {
    struct Redo: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Redo undone change"
            )

        @OptionGroup var globalOptions: Options

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)

            if !session.design.canRedo {
                throw ToolError.noChangesToRedo
            }
            
            session.design.redo()

            try session.save()
            infoPrint("Did redo")
        }
    }
}
