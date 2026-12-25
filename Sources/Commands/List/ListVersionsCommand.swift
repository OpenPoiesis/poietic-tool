//
//  ListVersionsCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListVersions: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "versions",
            abstract: "List composite version IDs"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }

        struct Payload: Encodable, OutputTextPresentable {
            let versions: [String]

            var outputText: String {
                versions.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let ids = session.design.compositeVersions
                .map { $0.id }
                .sorted { $0.rawValue < $1.rawValue }
                .map { $0.stringValue }

            return Output.Result(kind: .designInfo, content: Payload(versions: ids))
        }
    }
}
