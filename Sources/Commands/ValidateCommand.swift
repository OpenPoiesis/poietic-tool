//
//  ValidateCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 09/03/2025.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

extension PoieticTool {
    struct Validate: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(abstract: "Validate design or a single composite version")
        @OptionGroup var options: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to validate. Default: current main composite version.")
        var compositeReference: String?

        typealias Value = Bool

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .validation }

            let valid: Bool
        }

        var humanIssueTitle: String { "Validation issues" }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: options.designLocation)
            try session.setVersion(compositeReference)
            let world = session.world

            try world.run(schedule: PlanSchedule.self)

            let plan: SimulationPlan? = world.singleton()
            let valid = plan != nil
            let issues = Output.Issue.makeIssues(from: world)

            return Outcome(value: valid,
                           status: valid ? .ok : .error,
                           issues: issues)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(valid: outcome.value)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let isValid = outcome.value
            return "Composite version is " + (isValid ? "valid." : "not valid.")
        }
    }
}
