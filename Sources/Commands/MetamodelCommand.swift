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
    struct MetamodelCommand: ProjectedOutcomeCommand {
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

        @Argument(help: "Object type to show")
        var objectType: String?

        typealias Value = Output.MetamodelContent
        typealias MachineContent = Output.MetamodelContent

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            // TODO: Once we support multiple metamodels, allow selection of a metamodel
            let metamodel = StockFlowDomain.StockFlowMetamodel

            if let typeName = objectType {
                guard let type = metamodel.objectType(name: typeName) else {
                    throw ToolError.unknownObjectType(typeName)
                }

                return Outcome(value: .objectType(type))
            }
            else {
                return Outcome(value: .metamodel(metamodel))
            }
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return outcome.value
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            switch outcome.value {
            case .metamodel(let metamodel):
                switch outputFormat {
                case .text: return text(metamodel)
                case .markdown: return metamodel.asMarkdown().format()
                case .html: return HTMLFormatter.format(metamodel.asMarkdown())
                }
            case .objectType(let type):
                switch outputFormat {
                case .text: return text(type)
                case .markdown: return type.asMarkdown().format()
                case .html: return HTMLFormatter.format(type.asMarkdown())
                }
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
}
