//
//  ListPseudoEquationsCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

extension PoieticTool {
    // TODO: Candidate for moving to a future `plan` command family.
    struct ListPseudoEquations: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "pseudo-equations",
            abstract: "List stock pseudo-equations derived from the simulation plan"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        @OptionGroup var options: ListCompositeOptions

        struct PseudoEquation {
            let stock: ObjectVersion
            let inflows: [ObjectVersion]
            let outflows: [ObjectVersion]
        }
        typealias Value = [PseudoEquation]

        struct MachineContent: MachinePayload {
            struct Equation: Encodable {
                let stock: Output.ObjectReference
                let inflows: [Output.ObjectReference]
                let outflows: [Output.ObjectReference]
            }

            var kind: Output.ContentKind { .pseudoEquations }

            let equations: [Equation]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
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

            var equations: [PseudoEquation] = []
            for (entity, stock) in world.query(Stock.self) {
                guard let stockObject = entity.designObject else { continue }
                let inflows = stock.inflowRates
                    .compactMap { world.entity($0)?.designObject }
                let outflows = stock.outflowRates
                    .compactMap { world.entity($0)?.designObject }
                equations.append(PseudoEquation(stock: stockObject,
                                                inflows: inflows,
                                                outflows: outflows))
            }

            equations = sortedByNameThenID(
                equations,
                name: { $0.stock.name },
                id: { $0.stock.objectID.stringValue }
            )

            return Outcome(value: equations)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            let equations = outcome.value.map { equation in
                MachineContent.Equation(
                    stock: Output.ObjectReference(equation.stock),
                    inflows: equation.inflows.map { Output.ObjectReference($0) },
                    outflows: equation.outflows.map { Output.ObjectReference($0) }
                )
            }
            return MachineContent(equations: equations)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return FormattedList(collection: outcome.value) { equation in
                var rhs = equation.inflows
                    .map { $0.name ?? "(unnamed)" }
                    .joined(separator: " + ")

                if !equation.outflows.isEmpty {
                    if !rhs.isEmpty {
                        rhs += " - "
                    }
                    rhs += equation.outflows
                        .map { $0.name ?? "(unnamed)" }
                        .joined(separator: " - ")
                }

                let stock = equation.stock.name ?? "(unnamed)"
                return "Δ \(stock) = \(rhs)"
            }
        }
    }
}
