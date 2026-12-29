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
    struct Features: ProjectedOutcomeCommand {
        static let configuration
        = CommandConfiguration(
            commandName: "features",
            abstract: "List built-in expression and simulation features"
        )

        @OptionGroup var outputOptions: OutputOptions

        // DECISION: the feature catalogue is static data; there is no separate
        // in-memory outcome value, so the value and machine content are the
        // same type. Revisit if an outcome needs richer context.
        struct FeatureCatalog: MachinePayload {
            var kind: Output.ContentKind { .features }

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
        }

        typealias Value = FeatureCatalog
        typealias MachineContent = FeatureCatalog

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let operators: [FeatureCatalog.Operator] = [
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

            let functions: [FeatureCatalog.Function] = BuiltinFunction.allCases
                .sorted { $0.name < $1.name }
                .map { function in
                    FeatureCatalog.Function(
                        name: function.name,
                        arguments: function.signature.argumentString,
                        returns: function.signature.returnType.description,
                        description: function.abstract
                    )
                }

            let variables: [FeatureCatalog.Variable] = BuiltinVariable.allCases.map { variable in
                FeatureCatalog.Variable(
                    name: variable.info.name,
                    type: variable.valueType.description,
                    description: variable.info.abstract
                )
            }

            return Outcome(value: FeatureCatalog(operators: operators,
                                                 functions: functions,
                                                 variables: variables))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return outcome.value
        }

        // DECISION: feature report uses TextOutline. The old bespoke layout
        // changes: dependencies descriptions are rendered as empty values when
        // absent, and TextOutline pads item titles across all sections.
        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let value = outcome.value

            let operatorItems = value.operators.map {
                TextOutline.Item(title: $0.symbol, value: $0.description)
            }
            let functionItems = value.functions.map {
                TextOutline.Item(title: "\($0.name)(\($0.arguments))",
                                 value: $0.description)
            }
            let variableItems = value.variables.map {
                TextOutline.Item(title: $0.name, value: $0.description ?? "")
            }

            // Per-section width keeps operator symbols from being padded to the
            // length of the longest function signature.
            return TextOutline(sections: [
                TextOutline.Section(title: "OPERATORS (highest precedence first)",
                                    items: operatorItems),
                TextOutline.Section(title: "BUILT-IN FUNCTIONS",
                                    items: functionItems),
                TextOutline.Section(title: "BUILT-IN VARIABLES",
                                    items: variableItems),
            ], perSectionWidth: true)
        }
    }
}
