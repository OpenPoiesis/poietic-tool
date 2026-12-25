//
//  MetamodelCommand.swift
//  
//
//  Created by Stefan Urbanek on 30/06/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows
import Markdown

extension PoieticTool {
    struct MetamodelCommand: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "metamodel",
                abstract: "Show information about the metamodel and object types"
            )

        enum OutputFormat: String, CaseIterable, ExpressibleByArgument{
            case text = "text"
            case markdown = "markdown"
            case html = "html"
            var defaultValueDescription: String { "text" }
            
            static var allValueStrings: [String] {
                OutputFormat.allCases.map { "\($0)" }
            }
        }
        @Option(name: [.long, .customShort("f")], help: "Output format")
        var outputFormat: OutputFormat = .text

        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }

        @Argument(help: "Object type to show")
        var objectType: String?

        enum Payload: Encodable, OutputTextPresentable {
            case metamodel(Metamodel, OutputFormat)
            case objectType(ObjectType, OutputFormat)

            var outputText: String {
                switch self {
                case let .metamodel(metamodel, format):
                    switch format {
                    case .text: text(metamodel)
                    case .markdown: metamodel.asMarkdown().format()
                    case .html: HTMLFormatter.format(metamodel.asMarkdown())
                    }
                case let .objectType(type, format):
                    switch format {
                    case .text: text(type)
                    case .markdown: type.asMarkdown().format()
                    case .html: HTMLFormatter.format(type.asMarkdown())
                    }
                }
            }

            func encode(to encoder: any Encoder) throws {
                switch self {
                case .metamodel(let metamodel, _):
                    try metamodel.encode(to: encoder)
                case .objectType(let type, _):
                    try type.encode(to: encoder)
                }
            }

            private func text(_ metamodel: Metamodel) -> String {
                var lines = ["TYPES AND COMPONENTS", ""]

                for type in metamodel.types {
                    lines.append(text(type))
                    lines.append("")
                }

                lines.append("")
                lines.append("CONSTRAINTS")
                lines.append("")

                for constraint in metamodel.constraints {
                    lines.append("\(constraint.name): \(constraint.abstract ?? "(no description)")")
                }

                lines.append("")
                return lines.joined(separator: "\n")
            }

            private func text(_ type: ObjectType) -> String {
                var lines = ["\(type.name) (\(type.topologyType))"]

                if type.traits.isEmpty {
                    lines.append("    (no components)")
                }
                else {
                    for attribute in type.attributes {
                        var description = attribute.type.description
                        if attribute.optional {
                            description += ", optional"
                        }
                        if let value = attribute.defaultValue,
                           let defaultString = try? value.stringValue()
                        {
                            description += ", default=" + defaultString
                        }

                        lines.append("    \(attribute.name): \(description)")
                        if let abstract = attribute.abstract {
                            lines.append("        - " + abstract)
                        }
                    }
                }

                return lines.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            // TODO: Once we support multiple metamodels, allow selection of a metamodel
            let metamodel = StockFlowDomain.StockFlowMetamodel

            if let typeName = objectType {
                guard let type = metamodel.objectType(name: typeName) else {
                    throw ToolError.unknownObjectType(typeName)
                }

                return Output.Result(
                    kind: .objectType,
                    content: .objectType(type, outputFormat)
                )
            }
            else {
                return Output.Result(
                    kind: .metamodel,
                    content: .metamodel(metamodel, outputFormat)
                )
            }
        }
    }
}
