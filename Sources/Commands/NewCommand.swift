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


// TODO: Placeholder
extension Output {
    struct NewDesignResult: Encodable {
        let message: String
        let location: String
    }
}
extension Output.NewDesignResult: OutputTextPresentable {
    var outputText: String { "\(message): \(location)" }
}
extension PoieticTool {
    struct NewDesign: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "new",
            abstract: "Create an empty design."
        )
        
        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        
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

        typealias Payload = Output.NewDesignResult
        
        mutating func perform() throws -> Output.Result<Payload> {
            let design = Design(metamodel: StockFlowDomain.StockFlowMetamodel)
            let session = try DesignSession(location: globalOptions.designLocation, design: design)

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

            let location: String
            if session.url.scheme == nil || session.url.scheme == "file" {
                location = session.url.path
            }
            else {
                location = session.url.absoluteString
            }
            
            return Output.Result(
                kind:.editResult,
                content: Output.NewDesignResult(message: "Design created", location: location)
            )
        }
    }
}

