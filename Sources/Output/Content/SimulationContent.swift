//
//  SimulationContent.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

import PoieticCore
import PoieticFlows

extension Output {
    struct SimulationResult: Encodable {
        struct Column: Encodable {
            let name: String
            let data: PoieticFlows.SimulationResult.SeriesValues

            enum CodingKeys: String, CodingKey {
                case name
                case type
                case values
            }

            func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(name, forKey: .name)

                switch data {
                case .double(let values):
                    try container.encode("double", forKey: .type)
                    try container.encode(values, forKey: .values)
                case .variant(let values):
                    try container.encode("variant", forKey: .type)
                    try container.encode(values, forKey: .values)
                }
            }
        }

        let timeSettings: SimulationTimeSettings
        let columns: [Column]

        enum CodingKeys: String, CodingKey {
            case timeSettings = "time_settings"
            case columns
        }
    }

    static func makeSimulationResult(from result: PoieticFlows.SimulationResult,
                                     variables: [StateVariable],
                                     world: World,
                                     nameFormat: VariableNameFormat) -> Output.SimulationResult
    {
        let names = header(variables: variables,
                           format: nameFormat,
                           in: world)
        let indices = result.seriesIndices(variables.map { $0.reference })
        var columns: [Output.SimulationResult.Column] = []
        columns.reserveCapacity(names.count)

        for (name, index) in zip(names, indices) {
            let series = result.series[index]
            columns.append(Output.SimulationResult.Column(name: name, data: series.data))
        }

        return Output.SimulationResult(timeSettings: result.timeSettings,
                                       columns: columns)
    }
}

extension Output.SimulationResult: MachinePayload {
    var kind: Output.ContentKind { .simulation }
}
