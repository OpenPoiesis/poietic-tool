//
//  ListCompositesCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListComposites: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "composites",
            abstract: "List composite IDs"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }

        struct Payload: Encodable, OutputTextPresentable {
            let composites: [String]

            var outputText: String {
                composites.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let ids = session.design.composites
                .map { $0.compositeID }
                .sorted { $0.rawValue < $1.rawValue }
                .map { $0.stringValue }

            return Output.Result(kind: .designInfo, content: Payload(composites: ids))
        }
    }
}
