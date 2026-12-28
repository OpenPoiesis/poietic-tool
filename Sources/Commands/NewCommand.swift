//
//  NewCommand.swift
//  
//
//  Created by Stefan Urbanek on 11/01/2022.
//

@preconcurrency import ArgumentParser
import PoieticFlows
import PoieticCore
import Foundation


extension PoieticTool {
    struct NewDesign: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "new",
            abstract: "Create an empty design."
        )
        
        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.customLong("import"), .customShort("i")],
                help: "Import from existing poietic designs. The current main composite version is used.")
        var importPaths: [String] = []
        
        @Flag(name: [.customLong("force")],
              help: "Force rewrite existing design file")
        var force: Bool = false
        
        @Flag(name: [.customLong("create-empty")], inversion: .prefixedNo,
              help: "Create an empty composite")
        var createEmpty: Bool = true
        @Flag(name: [.customLong("set-main")], inversion: .prefixedNo,
              help: "Set newly created composite as main")
        var setMain: Bool = true

        typealias Value = URL
        typealias MachineContent = Output.Artefact
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let design = Design(metamodel: StockFlowDomain.StockFlowMetamodel)
            let session = try DesignSession(location: globalOptions.designLocation, design: design)
            context.adopt(session: session)

            let manager = FileManager()
            let path = session.url.path()
            guard force || !manager.fileExists(atPath: path) else {
                throw ToolError.fileAlreadyExists(path)
            }

            let first: CompositeDraft?
            if !importPaths.isEmpty {
                let loader = DesignLoader(metamodel: design.metamodel, options: .useIDAsNameAttribute)
                let draft = try session.createDraft()

                for path in importPaths {
                    let rawDesign = try readRawDesign(fromPath: path)
                    infoPrint("Importing from: \(path)")
                    do {
                        try loader.load(rawDesign, into: draft)
                    }
                    catch {
                        throw ToolError.designLoaderError(error, URL(fileURLWithPath: path))
                    }
                }
                first = draft
            }
            else if createEmpty {
                first = try session.createDraft()
            }
            else {
                first = nil
            }
            
            if let first {
                try session.commit()
                
                if setMain {
                    design.setMain(composite: first.compositeID)
                }
            }
            try session.persist()

            return Outcome(value: session.url)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            return Output.Artefact(identifier: "design",
                                   format: "poietic",
                                   url: outcome.value.absoluteString)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let url = outcome.value
            let location: String
            if url.scheme == nil || url.scheme == "file" {
                location = url.path
            }
            else {
                location = url.absoluteString
            }
            return "Design created: \(location)"
        }
    }
}
