//
//  FeaturesCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/08/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows


extension PoieticTool {
    struct Features: StructuredOutputCommand {
        static let configuration
        = CommandConfiguration(
            commandName: "features",
            abstract: "List built-in expression and simulation features"
        )

        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }

        struct Payload: Encodable, OutputTextPresentable {
            struct Operator: Encodable {
                let symbol: String
                let description: String
            }

            struct Function: Encodable {
                let name: String
                let arguments: String
                let returns: String
                let description: String
            }

            struct Variable: Encodable {
                let name: String
                let type: String
                let description: String?
            }

            let operators: [Operator]
            let functions: [Function]
            let variables: [Variable]

            var outputText: String {
                var lines: [String] = []

                lines.append("OPERATORS (highest precedence first)")
                for `operator` in operators {
                    lines.append("  \(`operator`.symbol)   \(`operator`.description)")
                }

                lines.append("")
                lines.append("BUILT-IN FUNCTIONS")
                let functionItems: [(String?, String?)] = functions.map {
                    ("\($0.name)(\($0.arguments))", $0.description)
                }
                for item in formatLabelledList(functionItems, separator: "  ") {
                    lines.append("  " + item)
                }

                lines.append("")
                lines.append("BUILT-IN VARIABLES")
                let variableItems: [(String?, String?)] = variables.map {
                    ($0.name, $0.description)
                }
                for item in formatLabelledList(variableItems, separator: "  ") {
                    lines.append("  " + item)
                }

                return lines.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let operators: [Payload.Operator] = [
                .init(symbol: "-", description: "(unary) negation"),
                .init(symbol: "^", description: "Power"),
                .init(symbol: "*", description: "Multiplication"),
                .init(symbol: "/", description: "Division"),
                .init(symbol: "%", description: "Modulo"),
                .init(symbol: "+", description: "Addition"),
                .init(symbol: "-", description: "Subtraction"),
                .init(symbol: "<", description: "Less than"),
                .init(symbol: "<=", description: "Less than or equal"),
                .init(symbol: ">", description: "Greater than"),
                .init(symbol: ">=", description: "Greater than or equal"),
                .init(symbol: "==", description: "Equal"),
                .init(symbol: "!=", description: "Not equal"),
            ]

            let functions: [Payload.Function] = BuiltinFunction.allCases
                .sorted { $0.name < $1.name }
                .map { function in
                    Payload.Function(
                        name: function.name,
                        arguments: function.signature.argumentString,
                        returns: function.signature.returnType.description,
                        description: function.abstract
                    )
                }

            let variables: [Payload.Variable] = BuiltinVariable.allCases.map { variable in
                Payload.Variable(
                    name: variable.info.name,
                    type: variable.valueType.description,
                    description: variable.info.abstract
                )
            }

            return Output.Result(kind: .features,
                                 content: Payload(operators: operators,
                                                  functions: functions,
                                                  variables: variables))
        }
    }
}
