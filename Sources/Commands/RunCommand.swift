//
//  RunCommand.swift
//  
//
//  Created by Stefan Urbanek on 17/07/2022.
//

@preconcurrency import ArgumentParser
import Foundation

import PoieticCore
import PoieticFlows

extension VariableNameFormat: ExpressibleByArgument {
    public init?(argument: String) {
        switch argument.lowercased() {
        case "normalized": self = .normalized
        case "display": self = .display
        default: return nil
        }
    }
    
    public var defaultValueDescription: String { "display" }

}

extension PoieticTool {
    struct Run: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(abstract: "Run the simulation and generate output")

        @OptionGroup var options: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("start-time")],
                help: "Initial time, overrides design-specified initial time")
        var startTime: Double?

        @Option(name: [.long],
                help: "Final simulation time, overrides design-specified final time")
        var finalTime: Double?

        @Option(name: [.long, .customShort("s")],
                help: "Maximum number of steps to run, before final-time is reached [DEPRECATED]")
        var steps: UInt?
        
        @Option(name: [.long, .customShort("t")],
                help: "Time step, overrides design-specified time step")
        var timeStep: Double?

        @Option(name: [.customLong("solver")],
                help: "Solver to use: euler, rk4 (default: euler)")
        var solverName: String = "euler"

        enum OutputFormat: String, CaseIterable, ExpressibleByArgument {
            case csv = "csv"
            case gnuplot = "gnuplot"
            case json = "json"

            var defaultValueDescription: String { "csv" }
            
            static var allValueStrings: [String] {
                OutputFormat.allCases.map { "\($0)" }
            }
        }
        @Option(name: [.long, .customShort("f")],
                help: "Output format (default: csv)")
        var outputFormat: OutputFormat?

        @Option(name: [.customLong("variable"), .customShort("V")],
                help: "Names of variables to observe in the output. If not specified: time plus all object variables")
        var outputNames: [String] = []
        
        @Flag(name: [.customLong("all-variables")],
              help: "Include internal and all built-in variables when no --variable is given")
        var includeAllVariables: Bool = false

        @Option(name: [.customLong("name-format")],
              help: "Format of output variable names")
        var nameFormat: VariableNameFormat = .display

        @Option(name: [.customLong("parameter"), .customShort("p")],
                       help: "Override a node value ('name=value') to a constant. For stocks and other accumulators: used only for initialisation.")
        var overrideValues: [String] = []

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to run. Default: current main composite version.")
        var compositeRef: String?

        @Flag(name: [.customLong("inline-result")],
              help: "Include the simulation result in the JSON response. Only valid with --json and without --output or --output-format.")
        var inlineResult: Bool = false

        @Option(name: [.customLong("output"), .customShort("o")],
                help: "Output path. Default or '-' is standard output. With --json, a file path is required unless --inline-result is used.")
        var outputPath: String?

        typealias Value = Output.SimulationResult?
        typealias MachineContent = Output.SimulationResult

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            try validateOutputOptions(consumer: context.consumer)

            let session = try DesignSession(location: options.designLocation)
            try session.setVersion(compositeRef)
            let world = session.world
            
            try world.run(schedule: PlanSchedule.self)
            
            guard let plan: SimulationPlan = world.singleton() else {
                throw ToolError.domainIssues(Output.Issue.makeIssues(from: world))
            }
            
            var timeSettings: SimulationTimeSettings = world.singleton() ?? SimulationTimeSettings()
            var simSettings: SimulationSettings = world.singleton() ?? SimulationSettings()
            
            if let startTime { timeSettings.startTime = startTime }
            if let timeStep {
                guard timeStep > 0 else {
                    throw ToolError.invalidOption("time-step", "Time delta must be greater than 0")
                }
                timeSettings.timeStep = timeStep
            }
            if let finalTime {
                guard finalTime >= timeSettings.startTime else {
                    throw ToolError.invalidOption("final-time", "End time must be greater or equal than start time")
                }

                timeSettings.finalTime = finalTime
            }
            else if let steps {
                errorPrint("WARNING: Settings steps is deprecated, use --final-time")
                timeSettings.finalTime = timeSettings.startTime + timeSettings.timeStep * Double(steps)
            }

            simSettings.solverType = solverName
            
            // Collect names of nodes to be observed
            // -------------------------------------------------------------
            var outputVariables: [StateVariable] = []
            if outputNames.isEmpty {
                if includeAllVariables { outputVariables = plan.stateVariables }
                else                   { outputVariables = plan.defaultVariables }
            }
            else {
                let variables = plan.variables(named: outputNames, includeTime: true)
                guard variables.unknown.isEmpty else {
                    throw ToolError.unknownVariables(variables.unknown)
                }
                outputVariables = variables.known
            }

            // Collect parameters to be overridden
            // -------------------------------------------------------------
            var scenarioParams: [ObjectID: Variant] = [:]
            for item in overrideValues {
                guard let split = parseValueAssignment(item) else {
                    throw ToolError.invalidAttributeAssignment(item)
                }
                let (variableKey, stringValue) = split
                guard let doubleValue = Double(stringValue) else {
                    throw ToolError.typeMismatch("parameter override '\(variableKey)'", stringValue, "double")
                }
                let normalisedKey = NormalizedName.normalize(variableKey)
                guard let object = plan.simulationObject(withKey: normalisedKey) else {
                    throw ToolError.unknownObject(variableKey)
                }
                scenarioParams[object.objectID] = Variant(doubleValue)
            }
            let scenario = ScenarioParameters(values: scenarioParams)
            
            // Create and initialise the solver
            // -------------------------------------------------------------
            world.setSingleton(simSettings)
            world.setSingleton(timeSettings)
            world.setSingleton(scenario)
            
            // Run the simulation
            // -------------------------------------------------------------
            do {
                try world.run(schedule: SimulateSchedule.self)
            }
            catch {
                throw ToolError.simulationFailed(error.message)
            }
            
            guard let result: SimulationResult = world.singleton() else {
                // This should not happen, if the simulation system does not throw, then we get result.
                // TODO: Once we have simulation errors set on objects, use them. We do not have them yet.
                throw ToolError.internalError("Unknown error (no result produced)")
            }
            
            let contentFormat = outputFormat ?? .csv
            let contentPath = outputPath ?? "-"

            if inlineResult {
                let content = Output.makeSimulationResult(
                    from: result,
                    variables: outputVariables,
                    world: world,
                    nameFormat: nameFormat
                )
                return Outcome(value: content)
            }

            var artefacts: [Output.Artefact] = []

            switch contentFormat {
            case .csv:
                let view = SimulationResultView(result: result,
                                                selection: outputVariables.map { $0.reference })
                do {
                    try writeCSV(path: contentPath,
                                 view: view,
                                 nameFormat: nameFormat,
                                 world: world)
                }
                catch {
                    throw ToolError.unableToWrite(URL(fileURLWithPath: contentPath), error)
                }
                if contentPath != "-" {
                    artefacts = [
                        Output.Artefact(identifier: "simulation",
                                        format: "csv",
                                        filePath: contentPath)
                    ]
                }
            case .gnuplot:
                let writer = GNUPlotBundleWriter()
                let coalescedPath = contentPath == "-" ? "." : contentPath
                do {
                    let files = try writer.write(result: result,
                                                 toPath: coalescedPath,
                                                 nameFormat: nameFormat,
                                                 world: world)
                    artefacts = files.map { path in
                        let url = URL(fileURLWithPath: path)
                        return Output.Artefact(
                            identifier: url.deletingPathExtension().lastPathComponent,
                            format: url.pathExtension,
                            url: url.absoluteString
                        )
                    }
                }
                catch let error as ToolError {
                    throw error
                }
                catch {
                    throw ToolError.unableToWrite(URL(fileURLWithPath: coalescedPath), error)
                }
            case .json:
                let content = Output.makeSimulationResult(
                    from: result,
                    variables: outputVariables,
                    world: world,
                    nameFormat: nameFormat
                )
                try writeSimulationContent(content, to: contentPath)
                if contentPath != "-" {
                    artefacts = [
                        Output.Artefact(identifier: "simulation",
                                        format: "json",
                                        filePath: contentPath)
                    ]
                }
            }

            return Outcome(value: nil, artefacts: artefacts)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return outcome.value
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            guard !outcome.artefacts.isEmpty else {
                return CustomReport { _ in }
            }
            return CustomReport { output in
                for artefact in outcome.artefacts {
                    let path = URL(string: artefact.url)?.path ?? artefact.url
                    output.printLine("Wrote \(artefact.format.uppercased()) to \(path)")
                }
            }
        }

        private func validateOutputOptions(consumer: OutputConsumer) throws {
            if inlineResult {
                guard consumer == .machine else {
                    throw ToolError.invalidOption(
                        "inline-result",
                        "--inline-result requires --json"
                    )
                }
                guard outputPath == nil else {
                    throw ToolError.invalidOption(
                        "inline-result",
                        "--inline-result cannot be combined with --output"
                    )
                }
                guard outputFormat == nil else {
                    throw ToolError.invalidOption(
                        "inline-result",
                        "--inline-result cannot be combined with --output-format"
                    )
                }
            }
            else if consumer == .machine {
                guard let outputPath else {
                    throw ToolError.invalidOption(
                        "output",
                        "--json requires --output <file> or --inline-result"
                    )
                }
                guard outputPath != "-" else {
                    throw ToolError.invalidOption(
                        "output",
                        "Option --output - is not allowed with --json; specify a file or use --inline-result"
                    )
                }
            }
        }


        private func writeSimulationContent(_ content: Output.SimulationResult,
                                            to path: String) throws
        {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

            let data: Data
            do {
                data = try encoder.encode(content)
            }
            catch {
                throw ToolError.internalError(
                    "Unable to encode simulation result: \(error)"
                )
            }

            if path == "-" {
                print(String(decoding: data, as: UTF8.self))
            }
            else {
                let url = URL(fileURLWithPath: path)
                do {
                    try data.write(to: url)
                }
                catch {
                    throw ToolError.unableToWrite(url, error)
                }
            }
        }
    }
}

