//
//  InfoCommand.swift
//
//
//  Created by Stefan Urbanek on 30/06/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore


extension PoieticTool {
    struct Info: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(abstract: "Get information about the design")

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID. Default: current main composite version.")
        var compositeReference: String?

        typealias Value = [String: DesignMetricValue]

        struct MachineContent: MachinePayload {
            var kind: Output.ContentKind { .designInfo }

            let values: [String: DesignMetricValue]

            func encode(to encoder: any Encoder) throws {
                var container = encoder.singleValueContainer()
                try container.encode(values)
            }
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let composite: CompositeVersion?
            if session.design.isEmpty {
                composite = nil
            }
            else if let compositeReference {
                composite = try session.setVersion(compositeReference)
            }
            else if let main = session.design.currentVersion {
                composite = main
            }
            else {
                composite = nil
            }

            let metricContext = DesignMetricContext(design: session.design,
                                                    world: session.world,
                                                    composite: composite,
                                                    location: session.locationString)
            var values: [String: DesignMetricValue] = [:]
            for metric in DesignMetrics {
                if let value = metric.compute(metricContext) {
                    values[metric.key] = value
                }
            }

            return Outcome(value: values)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return MachineContent(values: outcome.value)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return DesignMetric.makeOutline(metrics: DesignMetrics,
                                            values: outcome.value)
        }
    }
}
