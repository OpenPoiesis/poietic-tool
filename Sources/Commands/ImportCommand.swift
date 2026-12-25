//
//  ImportCommand.swift
//  
//
//  Created by Stefan Urbanek on 14/08/2023.
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore
import PoieticFlows

extension PoieticTool {
    struct Import: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(abstract: "Import a design or design fragment into a composite version")
        
        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        // TODO: Specify which composite version to import from a multi-composite file
        // TODO: Fail on multi-composite file without current version
        enum IdentityMode: String, CaseIterable, ExpressibleByArgument{
            case require = "require" // requireProvided
            case auto = "auto" // preserveOrCreate
            case new = "new" // createNew

            var defaultValueDescription: String { "auto" }
            
            static var allValueStrings: [String] {
                IdentityMode.allCases.map { $0.rawValue }
            }
        }
        @Option(name: [.customLong("identity")], help: "Object identity mode")
        var identityMode: IdentityMode = .auto
        
        @Argument(help: "Path to a design or an extracted design fragment")
        var fileName: String

        struct Payload: Encodable, OutputTextPresentable {
            let compositeVersionID: String

            var outputText: String {
                "Imported design into composite version \(compositeVersionID)"
            }

            enum CodingKeys: String, CodingKey {
                case compositeVersionID = "composite_version_id"
            }
        }
        
        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            let rawDesign = try readRawDesign(fromPath: fileName)
            let loader = DesignLoader(metamodel: StockFlowDomain.StockFlowMetamodel, options: .useIDAsNameAttribute)
            let strategy: DesignLoader.IdentityStrategy

            switch identityMode {
            case .require: strategy = .requireProvided
            case .auto: strategy = .preserveOrCreate
            case .new: strategy = .createNew
            }

            do {
                try loader.load(rawDesign, into: draft, identityStrategy: strategy)
            }
            catch {
                throw ToolError.designLoaderError(error, URL(fileURLWithPath: fileName))
            }

            try session.save(appendHistory: options.appendHistory)

            return Output.Result(
                kind: .editResult,
                content: Payload(compositeVersionID: draft.id.stringValue)
            )
        }
    }
}

