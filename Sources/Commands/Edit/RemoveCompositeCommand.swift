//
//  RemoveCompositeCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/03/2025.
//


@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct RemoveComposite: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Remove a composite with all of its versions"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @Argument(help: "IDs of composites to be removed")
        var references: [String]

        struct Payload: Encodable, OutputTextPresentable {
            let count: Int

            var outputText: String {
                if count == 0 {
                    return "Nothing to be removed"
                }
                return "Removed \(count) composite\(count == 1 ? "" : "s")."
            }
        }
        
        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)

            guard !references.isEmpty else {
                return Output.Result(kind: .editResult, content: Payload(count: 0))
            }

            var toRemove: Set<CompositeID> = Set()
            
            for ref in references {
                let compositeID = try session.compositeID(ref)
                toRemove.insert(compositeID)
            }

            for id in toRemove {
                session.design.removeComposite(id)
            }

            try session.save()

            return Output.Result(kind: .editResult, content: Payload(count: toRemove.count))
        }
    }
}
