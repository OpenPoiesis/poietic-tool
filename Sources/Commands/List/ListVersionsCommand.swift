//
//  ListVersionsCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListVersions: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "versions",
            abstract: "List composite version IDs"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        typealias Value = [CompositeVersionID]
        typealias MachineContent = Output.PersistentIDList

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let ids = session.design.compositeVersions
                .map { $0.id }
                .sorted { $0.rawValue < $1.rawValue }

            return Outcome(value: ids)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return Output.PersistentIDList(ids: outcome.value.map { Output.PersistentID($0) })
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return FormattedList(ids: outcome.value)
        }
    }
}
