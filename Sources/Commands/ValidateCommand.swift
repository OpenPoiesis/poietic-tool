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
    struct Validate: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(abstract: "Validate design or a single composite version")
        @OptionGroup var options: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode { return outputOptions.jsonResponse ? .json : .text }

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to validate. Default: current main composite version.")
        var compositeReference: String?

        struct Payload: Encodable, OutputValidationPresentable {
            let valid: Bool
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: options.designLocation)
            try session.setVersion(compositeReference)
            let world = session.world

            try world.run(schedule: PlanSchedule.self)

            let plan: SimulationPlan? = world.singleton()
            let valid = plan != nil
            let issues = Output.Issue.makeIssues(from: world)

            return Output.Result(
                status: valid ? .ok : .error,
                content: Output.Content(kind: .validation, data: Payload(valid: valid)),
                issues: issues
            )
        }
    }
}
