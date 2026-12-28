//
//  GnuPlotWriter.swift
//  poietic
//
//  Created by Stefan Urbanek on 07/11/2025.
//

import PoieticCore
import PoieticFlows
import Foundation

//func _writeToCSV(path: String, result: SimulationResult, plan: SimulationPlan) throws {
//    let writer: CSVWriter = try CSVWriter(path: path)
//    let header: [String] = plan.stateVariables.map { $0.name }
//
//    try writer.write(row: header)
//    
//    for state in result.states {
//        var row: [String] = []
//        for index in plan.stateVariables.indices {
//            let value: PoieticCore.Variant = state[index]
//            row.append(try value.stringValue())
//        }
//        try writer.write(row: row)
//        
//    }
//    try writer.close()
//}

/// Write a Gnuplot directory bundle.
///
/// The function will create a directory at `path` if it does not exist and then
/// creates the following files:
///
/// - `data.csv` – all the simulation states
/// - `chart_NAME.gnuplot` – one file for every chart where the NAME is the
///    chart object name.
///
class GNUPlotBundleWriter {
    // TODO: This whole writer is finicky, due for rewrite.
    let dataFileName: String

    init(dataFileName: String = "data.csv") {
        self.dataFileName = dataFileName
    }
    
    func write(result: SimulationResult, toPath path: String, nameFormat: VariableNameFormat, world: World) throws -> [String] {
        guard let plan: SimulationPlan = world.singleton() else {
            throw ToolError.internalError("No simulation plan")
        }
        let fm = FileManager()
        try fm.createDirectory(atPath: path, withIntermediateDirectories: true)
       
        let view = SimulationResultView(result: result)

        let csvPath = path + "/" + dataFileName
        try writeCSV(path: csvPath, view: view, nameFormat: nameFormat, world: world)
        var writtenFiles: [String] = [csvPath]

        for (entity, chart) in world.query(Chart.self) {
            let name = chart.label ?? "unnamed_\(entity.runtimeID)"

            let gnuplotCommand = chartCommand(entity: entity,
                                              chart: chart,
                                              name: name,
                                              result: result)
            let gnuplotCommandPath = path + "/" + "chart_\(name).gnuplot"

            guard let data = gnuplotCommand.data(using: .utf8) else {
                continue
            }
            try data.write(to: URL(filePath: gnuplotCommandPath))
            writtenFiles.append(gnuplotCommandPath)
        }
        // Keep the order of chart scripts stable for callers and result
        // artefacts. The data file stays first.
        return [writtenFiles[0]] + writtenFiles.dropFirst().sorted()
    }
    func chartCommand(entity: RuntimeEntity, chart: Chart, name: String, result: SimulationResult) -> String {
        
        let imageFile = "chart_\(name).png"
        let plots = plotCommands(entity: entity, chart: chart, result: result).joined(separator: ", ")

        let command =
        """
        set datafile separator ',';
        set key autotitle columnhead;
        set terminal png;
        set output '\(imageFile)';
        plot \(plots);
        """

        return command
    }
    func plotCommands(entity: RuntimeEntity, chart: Chart, result: SimulationResult) -> [String] {
        var commands: [String] = []
        let timeRef = result.plan.variable(forBuiltin: .time)!.reference
        let timeIndex = result.seriesIndex(timeRef)!
        
        for seriesEnt in entity.children {
            guard let _: ChartSeries = seriesEnt.component(),
                  let target = seriesEnt.firstOutgoing(RepresentationOf.self),
                  let targetObjectID = target.objectID,
                  let seriesRef = result.plan.variableReference(targetObjectID),
                  let seriesIndex = result.seriesIndex(seriesRef)
            else { continue }

            let label: String
            if let normalizedName: NormalizedName = target.component() {
                label = normalizedName.displayName
            }
            else {
                label = "unnamed"
            }
                
            let item = "'\(dataFileName)' using \(timeIndex + 1):\(seriesIndex + 1) with lines title '\(label)'"
            commands.append(item)
        }
        return commands

    }
}

