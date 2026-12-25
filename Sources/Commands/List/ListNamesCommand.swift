//
//  ListNamesCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser

extension PoieticTool {
    struct ListNames: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "names",
            abstract: "List names of objects in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }
        @OptionGroup var options: ListObjectOptions

        struct Payload: Encodable, OutputTextPresentable {
            let names: [String]

            var outputText: String {
                names.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try resolveListedObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            let names = objects
                .compactMap { $0.name }
                .sorted { $0.lexicographicallyPrecedes($1) }

            return Output.Result(kind: .objectNames, content: Payload(names: names))
        }
    }
}
