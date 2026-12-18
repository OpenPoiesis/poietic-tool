//
//  ValidateCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 09/03/2025.
//

@preconcurrency import ArgumentParser
import PoieticFlows

extension PoieticTool {
    struct Validate: ParsableCommand {
        static let configuration
            = CommandConfiguration(abstract: "Validate design or a single composite version")
        @OptionGroup var options: Options

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to validate. Default: current main composite version.")
        var compositeReference: String?

        mutating func run() throws {
            let session = try DesignSession(location: options.designLocation)
            try session.setVersion(compositeReference)
            let world = session.world
            
            try world.run(schedule: PlanSchedule.self)
            
            guard let _: SimulationPlan = world.singleton() else {
                printIssues(world)
                throw ToolError.designIssues(world.issues)
            }

            infoPrint("Composite version is valid.")
        }
    }
}

