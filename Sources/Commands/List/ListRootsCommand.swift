//
//  ListRootsCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser

extension PoieticTool {
    struct ListRoots: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "roots",
            abstract: "List named root composites"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }

        struct Payload: Encodable, OutputTextPresentable {
            struct Root: Encodable {
                let name: String
                let compositeID: String

                enum CodingKeys: String, CodingKey {
                    case name
                    case compositeID = "composite_id"
                }
            }

            let roots: [Root]

            var outputText: String {
                roots.map { "\($0.name): \($0.compositeID)" }
                    .joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let roots = session.design.roots
                .map { name, composite in
                    Payload.Root(name: name,
                                 compositeID: composite.compositeID.stringValue)
                }
                .sorted { $0.name.lexicographicallyPrecedes($1.name) }

            return Output.Result(kind: .selection, content: Payload(roots: roots))
        }
    }
}
