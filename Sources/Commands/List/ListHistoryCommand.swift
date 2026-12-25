//
//  ListHistoryCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser

extension PoieticTool {
    struct ListHistory: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "history",
            abstract: "List undo and redo history point IDs"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }

        struct Payload: Encodable, OutputTextPresentable {
            let undo: [String]
            let redo: [String]

            var outputText: String {
                var lines: [String] = ["UNDO"]
                lines.append(contentsOf: undo)
                lines.append("REDO")
                lines.append(contentsOf: redo)
                return lines.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let history = session.design.history

            return Output.Result(
                kind: .history,
                content: Payload(
                    undo: history.undoPoints.map { $0.stringValue },
                    redo: history.redoPoints.map { $0.stringValue }
                )
            )
        }
    }
}
