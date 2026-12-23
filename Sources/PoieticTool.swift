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
    static let Version: String = "0.10"
    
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
            Export.self,
            Run.self,
            WriteDOT.self,
            MetamodelCommand.self,
            BuiltinsCommand.self,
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
}
struct Options: ParsableArguments {
    @Option(name: [.customLong("design"), .customShort("d")], help: "Path to a design file. If not provided, then \(DesignEnvironmentVariable) environment variable or 'design.poietic' is used")
    var designLocation: String?
}
