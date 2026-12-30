//
//  PoieticTool.swift
//
//
//  Created by Stefan Urbanek on 27/06/2023.
//

@preconcurrency import ArgumentParser

// The Command
// ------------------------------------------------------------------------

@main
struct PoieticTool: ParsableCommand {
    
    // IMPORTANT: Keep this in sync with Core and with git tag
    static let Version: String = "0.13.0"
    
    static let configuration = CommandConfiguration(
        commandName: "poietic",
        abstract: "Poietic tool to edit and run poietic designs",
        version: Version,
        subcommands: [
            NewDesign.self,
            Info.self,
            List.self,
            Inspect.self,
            Validate.self,
            Edit.self,
            Import.self,
            Extract.self,
            Run.self,
            WriteDOT.self,
            MetamodelCommand.self,
            Features.self,
            ExportSVG.self,
            SetRoot.self,
        ]
    )
}

struct OutputOptions: ParsableArguments {
    @Flag(name: [.customLong("json")], help: "Produce structured JSON output")
    var jsonResponse: Bool = false
    @Flag(name: [.customLong("verbose")], help: "Show detailed text output")
    var verbose: Bool = false
    
    var consumer: OutputConsumer { self.jsonResponse ? .machine : .human }
}
struct Options: ParsableArguments {
    @Option(name: [.customLong("design"), .customShort("d")], help: "Path to a design file. If not provided, then \(DesignEnvironmentVariable) environment variable or 'design.poietic' is used")
    var designLocation: String?
}
