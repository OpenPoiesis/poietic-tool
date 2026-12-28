//
//  WriteDotCommand.swift
//  
//
//  Created by Stefan Urbanek on 27/06/2023.
//

import Foundation
@preconcurrency import ArgumentParser

import PoieticFlows
import PoieticCore

let DefaultDOTStyle = DotStyle(
    nodes: [
        DotNodeStyle(predicate: .any,
                     attributes: [
                        "labelloc": "b",
                     ]),
        DotNodeStyle(predicate: .isType("FlowRate"),
                     attributes: [
                        "shape": "ellipse",
                        "style": "bold",

                     ]),
        DotNodeStyle(predicate: .isType("Stock"),
                     attributes: [
                        "style": "bold",
                        "shape": "box",
                     ]),
        DotNodeStyle(predicate: .isType("Auxiliary"),
                     attributes: [
                        "shape": "ellipse",
                        "style": "dotted",
                     ]),
    ],
    edges: [
        DotEdgeStyle(predicate: .isType("Flow"),
                     attributes: [
                        "color": "blue:white:blue",
                        "arrowhead": "empty",
                        "arrowsize": "2",
                     ]),
        DotEdgeStyle(predicate: .isType("Parameter"),
                     attributes: [
                        "arrowhead": "open",
                        "color": "red",
                     ]),
    ]
)


extension PoieticTool {
    struct WriteDOT: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(abstract: "Write a Graphviz DOT file.")

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.long, .customShort("n")],
                help: "Name of the graph in the output file")
        var name = "output"

        @Option(name: [.long, .customShort("o")],
                help: "Output path. Default or '-' is standard output.")
        var output: String?

        @Option(name: [.long, .customShort("l")],
                help: "Node attribute that will be used as node label")
        var labelAttribute = "id"
        
        @Option(name: [.long, .customShort("m")],
                help: "Label used if the node has no label attribute")
        var missingLabel = "(none)"
        
        @Option(name: [.customLong("composite")], help: "Composite or composite version ID")
        var compositeRef: String?
        
        typealias Value = Void

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            try validateOutputOptions(consumer: context.consumer)
            let outputPath = output ?? "-"

            let session = try DesignSession(location: globalOptions.designLocation)
            let composite = try session.version(compositeRef)

            let exporter = DotExporter(path: outputPath,
                                       name: name,
                                       labelAttribute: labelAttribute,
                                       missingLabel: missingLabel,
                                       style: DefaultDOTStyle)

            do {
                try exporter.export(composite)
            }
            catch {
                throw ToolError.unableToWrite(URL(fileURLWithPath: outputPath), error)
            }

            let artefacts: [Output.Artefact]
            if outputPath == "-" {
                artefacts = []
            }
            else {
                artefacts = [
                    Output.Artefact(identifier: "diagram",
                                    format: "dot",
                                    url: URL(fileURLWithPath: outputPath).absoluteString)
                ]
            }

            return Outcome(artefacts: artefacts)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            guard let output, output != "-" else {
                return CustomReport { _ in }
            }
            return "Wrote DOT to \(output)"
        }

        private func validateOutputOptions(consumer: OutputConsumer) throws {
            guard consumer == .machine else { return }

            guard let output else {
                throw ToolError.invalidOption(
                    "output",
                    "--json requires --output <file>"
                )
            }
            guard output != "-" else {
                throw ToolError.invalidOption(
                    "output",
                    "Option --output - is not allowed with --json; specify a file"
                )
            }
        }
    }
}
