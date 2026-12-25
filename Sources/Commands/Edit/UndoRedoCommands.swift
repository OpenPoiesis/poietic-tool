//
//  UndoRedoCommands.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore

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

extension PoieticTool {
    struct HistoryPayload: Encodable, OutputTextPresentable {
        let action: String
        let historyHeadID: String?
        let mainCompositeVersionID: String?

        var outputText: String {
            let head = historyHeadID ?? "(none)"
            let version = mainCompositeVersionID ?? "(none)"
            return "Did \(action): history head \(head), main composite version \(version)"
        }

        enum CodingKeys: String, CodingKey {
            case action
            case historyHeadID = "history_head_id"
            case mainCompositeVersionID = "main_composite_version_id"
        }
    }

    struct Undo: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Undo the last change or return to a selected history point"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @Option(name: [.customLong("composite-version")],
                help: "Composite version ID to undo to. The nearest history point selecting the version is used.")
        var compositeVersionReference: String?

        @Option(name: [.customLong("history-point")],
                help: "History point ID to undo to.")
        var historyPointReference: String?

        mutating func perform() throws -> Output.Result<HistoryPayload> {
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

            try session.save()
            let resultContent = PoieticTool.HistoryPayload(
                action: "undo",
                historyHeadID: design.history.headID.map { "\($0)" },
                mainCompositeVersionID: design.currentVersionID.map { "\($0)" }
            )

            return Output.Result(kind: .history, content: resultContent)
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
    struct Redo: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Redo the last undone change or return to a selected history point"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @Option(name: [.customLong("composite-version")],
                help: "Composite version ID to redo to. The nearest history point selecting the version is used.")
        var compositeVersionReference: String?

        @Option(name: [.customLong("history-point")],
                help: "History point ID to redo to.")
        var historyPointReference: String?

        mutating func perform() throws -> Output.Result<HistoryPayload> {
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

            try session.save()

            let resultContent = PoieticTool.HistoryPayload(
                action: "redo",
                historyHeadID: design.history.headID.map { "\($0)" },
                mainCompositeVersionID: design.currentVersionID.map { "\($0)" }
            )

            return Output.Result(kind: .history, content: resultContent)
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


