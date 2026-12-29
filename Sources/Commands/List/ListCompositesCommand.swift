//
//  ListCompositesCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListComposites: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "composites",
            abstract: "List composite IDs"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        typealias Value = [CompositeID]
        typealias MachineContent = Output.PersistentIDList

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let ids = session.design.composites
                .map { $0.compositeID }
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
