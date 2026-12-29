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
    struct HistoryOutcome {
        let action: String
        let historyHeadID: HistoryPointID?
        let mainCompositeVersionID: CompositeVersionID?
    }

    struct HistoryMachineContent: MachinePayload {
        var kind: Output.ContentKind { .history }

        let action: String
        let historyHead: Output.PersistentID?
        let mainVersion: Output.PersistentID?

        enum CodingKeys: String, CodingKey {
            case action
            case historyHead = "history_head"
            case mainVersion = "main_version"
        }
    }
}

private func historyReportText(_ outcome: PoieticTool.HistoryOutcome) -> String {
    let head = outcome.historyHeadID?.stringValue ?? "(none)"
    let version = outcome.mainCompositeVersionID?.stringValue ?? "(none)"
    return "Did \(outcome.action): history head \(head), main composite version \(version)"
}

extension PoieticTool {
    struct Undo: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Undo the last change or return to a selected history point"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("composite-version")],
                help: "Composite version ID to undo to. The nearest history point selecting the version is used.")
        var compositeVersionReference: String?

        @Option(name: [.customLong("history-point")],
                help: "History point ID to undo to.")
        var historyPointReference: String?

        typealias Value = PoieticTool.HistoryOutcome
        typealias MachineContent = PoieticTool.HistoryMachineContent

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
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
            return Outcome(value: HistoryOutcome(
                action: "undo",
                historyHeadID: design.history.headID,
                mainCompositeVersionID: design.currentVersionID
            ))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(
                action: outcome.value.action,
                historyHead: outcome.value.historyHeadID.map { Output.PersistentID($0) },
                mainVersion: outcome.value.mainCompositeVersionID.map { Output.PersistentID($0) }
            )
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return historyReportText(outcome.value)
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
    struct Redo: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Redo the last undone change or return to a selected history point"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("composite-version")],
                help: "Composite version ID to redo to. The nearest history point selecting the version is used.")
        var compositeVersionReference: String?

        @Option(name: [.customLong("history-point")],
                help: "History point ID to redo to.")
        var historyPointReference: String?

        typealias Value = PoieticTool.HistoryOutcome
        typealias MachineContent = PoieticTool.HistoryMachineContent

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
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

            return Outcome(value: HistoryOutcome(
                action: "redo",
                historyHeadID: design.history.headID,
                mainCompositeVersionID: design.currentVersionID
            ))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(
                action: outcome.value.action,
                historyHead: outcome.value.historyHeadID.map { Output.PersistentID($0) },
                mainVersion: outcome.value.mainCompositeVersionID.map { Output.PersistentID($0) }
            )
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return historyReportText(outcome.value)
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
