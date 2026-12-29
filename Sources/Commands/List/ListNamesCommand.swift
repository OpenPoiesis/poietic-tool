//
//  ListNamesCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser

extension PoieticTool {
    struct ListNames: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "names",
            abstract: "List names of objects in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        @OptionGroup var options: ListObjectOptions

        typealias Value = [String]

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .objectNames }

            let names: [String]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try filteredObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            let names = objects
                .compactMap { $0.name }
                .sorted { $0.lexicographicallyPrecedes($1) }

            return Outcome(value: names)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(names: outcome.value)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return FormattedList(outcome.value)
        }
    }
}
