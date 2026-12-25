//
//  ListPseudoEquationsCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore
import PoieticFlows

extension PoieticTool {
    // TODO: Candidate for moving to a future `plan` command family.
    struct ListPseudoEquations: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "pseudo-equations",
            abstract: "List stock pseudo-equations derived from the simulation plan"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }
        @OptionGroup var options: ListCompositeOptions

        struct Payload: Encodable, OutputTextPresentable {
            struct Equation: Encodable {
                let stock: Output.ObjectReference
                let inflows: [Output.ObjectReference]
                let outflows: [Output.ObjectReference]
            }

            let equations: [Equation]

            var outputText: String {
                equations.map { equation in
                    var rhs = equation.inflows
                        .map(listObjectLabel)
                        .joined(separator: " + ")

                    if !equation.outflows.isEmpty {
                        if !rhs.isEmpty {
                            rhs += " - "
                        }
                        rhs += equation.outflows
                            .map(listObjectLabel)
                            .joined(separator: " - ")
                    }

                    return "Δ \(listObjectLabel(equation.stock)) = \(rhs)"
                }.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            try session.setVersion(options.compositeRef)
            let world = session.world

            do {
                try world.run(schedule: PlanSchedule.self)
            }
            catch {
                throw ToolError.internalSystemError(error)
            }

            guard let _: SimulationPlan = world.singleton() else {
                throw ToolError.domainIssues(Output.Issue.makeIssues(from: world))
            }

            var equations: [Payload.Equation] = []
            for (entity, stock) in world.query(Stock.self) {
                guard let stockObject = entity.designObject else { continue }
                let inflows = stock.inflowRates
                    .compactMap { world.entity($0) }
                    .compactMap { Output.ObjectReference($0) }
                let outflows = stock.outflowRates
                    .compactMap { world.entity($0) }
                    .compactMap { Output.ObjectReference($0) }
                equations.append(Payload.Equation(
                    stock: Output.ObjectReference(stockObject),
                    inflows: inflows,
                    outflows: outflows
                ))
            }

            equations.sort { lhs, rhs in
                let leftName = (lhs.stock.name ?? "").localizedLowercase
                let rightName = (rhs.stock.name ?? "").localizedLowercase
                if leftName != rightName {
                    return leftName.lexicographicallyPrecedes(rightName)
                }
                return lhs.stock.id.localizedStandardCompare(rhs.stock.id) == .orderedAscending
            }

            return Output.Result(kind: .pseudoEquations,
                                 content: Payload(equations: equations))
        }
    }
}
