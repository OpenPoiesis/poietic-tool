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
                abstract: "Undo the last change or return to a selected history point"
            )

        @OptionGroup var globalOptions: Options

        @Option(name: [.customLong("composite-version")],
                help: "Composite version ID to undo to. The nearest history point selecting the version is used.")
        var compositeVersionReference: String?

        @Option(name: [.customLong("history-point")],
                help: "History point ID to undo to.")
        var historyPointReference: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design

            if !design.canUndo {
                throw ToolError.noChangesToUndo
            }
            try validateTargetOptions()

            if let compositeVersionReference {
                guard let versionID = CompositeVersionID(compositeVersionReference),
                      design.compositeVersion(versionID) != nil
                else {
                    throw ToolError.unknownCompositeVersion(compositeVersionReference)
                }
                guard let point = design.history.firstUndoPoint(withVersion: versionID) else {
                    throw ToolError.invalidOption(
                        "--composite-version",
                        "Composite version \(compositeVersionReference) is not in the undo history")
                }
                design.undo(to: point.id)
            }
            else if let historyPointReference {
                let target = try directHistoryPoint(
                    for: historyPointReference,
                    in: design.history.undoPoints,
                    historyName: "undo")
                design.undo(to: target)
            }
            else {
                design.undo()
            }

            try session.legacySave()
            printHistoryResult("undo", design: design)
        }

        private func validateTargetOptions() throws (ToolError) {
            if compositeVersionReference != nil && historyPointReference != nil {
                throw ToolError.invalidOption(
                    "--history-point",
                    "Cannot be combined with --composite-version")
            }
        }
    }
}

extension PoieticTool {
    struct Redo: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Redo the last undone change or return to a selected history point"
            )

        @OptionGroup var globalOptions: Options

        @Option(name: [.customLong("composite-version")],
                help: "Composite version ID to redo to. The nearest history point selecting the version is used.")
        var compositeVersionReference: String?

        @Option(name: [.customLong("history-point")],
                help: "History point ID to redo to.")
        var historyPointReference: String?

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let design = session.design

            if !design.canRedo {
                throw ToolError.noChangesToRedo
            }
            try validateTargetOptions()

            if let compositeVersionReference {
                guard let versionID = CompositeVersionID(compositeVersionReference),
                      design.compositeVersion(versionID) != nil
                else {
                    throw ToolError.unknownCompositeVersion(compositeVersionReference)
                }
                guard let point = design.history.firstRedoPoint(withVersion: versionID) else {
                    throw ToolError.invalidOption(
                        "--composite-version",
                        "Composite version \(compositeVersionReference) is not in the redo history")
                }
                design.redo(to: point.id)
            }
            else if let historyPointReference {
                let target = try directHistoryPoint(
                    for: historyPointReference,
                    in: design.history.redoPoints,
                    historyName: "redo")
                design.redo(to: target)
            }
            else {
                design.redo()
            }

            try session.legacySave()
            printHistoryResult("redo", design: design)
        }

        private func validateTargetOptions() throws (ToolError) {
            if compositeVersionReference != nil && historyPointReference != nil {
                throw ToolError.invalidOption(
                    "--history-point",
                    "Cannot be combined with --composite-version")
            }
        }
    }
}


/// Validate a direct history point reference against the selected chain.
private func directHistoryPoint(
    for reference: String,
    in pointIDs: [HistoryPointID],
    historyName: String
) throws (ToolError) -> HistoryPointID {
    guard let pointID = HistoryPointID(reference) else {
        throw ToolError.invalidValue("history point", reference)
    }
    guard pointIDs.contains(pointID) else {
        throw ToolError.invalidOption(
            "--history-point",
            "History point \(reference) is not in the \(historyName) history")
    }
    return pointID
}

/// Print the history point and main composite version reached by undo/redo.
private func printHistoryResult(_ action: String, design: Design) {
    let head = design.history.headID.map { "\($0)" } ?? "(none)"
    let version = design.currentVersionID.map { "\($0)" } ?? "(none)"
    infoPrint("Did \(action): history head \(head), main composite version \(version)")
}
