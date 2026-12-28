//
//  ListHistoryCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListHistory: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "history",
            abstract: "List undo and redo history point IDs"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        struct HistorySnapshot {
            let head: HistoryPointID?
            let undo: [HistoryPointID]
            let redo: [HistoryPointID]
        }
        typealias Value = HistorySnapshot

        struct MachineContent: OutputContent {
            var kind: Output.ContentKind { .history }

            let head: String?
            let undo: [String]
            let redo: [String]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let history = session.design.history

            return Outcome(value: HistorySnapshot(
                head: history.head?.id,
                undo: history.undoPoints,
                redo: history.redoPoints
            ))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(
                head: outcome.value.head.map { $0.stringValue },
                undo: outcome.value.undo.map { $0.stringValue },
                redo: outcome.value.redo.map { $0.stringValue }
            )
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let history = outcome.value
            return CustomReport { output in
                if let head = outcome.value.head {
                    output.printLine("HEAD \(head)")
                }
                output.printLine("UNDO")
                for point in history.undo {
                    output.printLine(point.stringValue)
                }
                output.printLine("REDO")
                for point in history.redo {
                    output.printLine(point.stringValue)
                }
            }
        }
    }
}
