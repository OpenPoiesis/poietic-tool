//
//  InfoCommand.swift
//
//
//  Created by Stefan Urbanek on 30/06/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore


extension PoieticTool {
    struct Info: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(abstract: "Get information about the design")

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode { return outputOptions.jsonResponse ? .json : .text }

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID. Default: current main composite version.")
        var compositeReference: String?

        struct Payload: Encodable, OutputTextPresentable {
            let values: [String: DesignMetricValue]

            func encode(to encoder: any Encoder) throws {
                var container = encoder.singleValueContainer()
                try container.encode(values)
            }

            var outputText: String {
                let outline = DesignMetric.makeOutline(metrics: DesignMetrics, values: values)
                return outline.toText()
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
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

            let context = DesignMetricContext(design: session.design,
                                              world: session.world,
                                              composite: composite,
                                              location: session.locationString)
            var values: [String: DesignMetricValue] = [:]
            for metric in DesignMetrics {
                if let value = metric.compute(context) {
                    values[metric.key] = value
                }
            }

            return Output.Result(kind: .designInfo, content: Payload(values: values))
        }
    }
}

