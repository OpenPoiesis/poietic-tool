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
    struct Import: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(abstract: "Import a design or design fragment into a composite version")
        
        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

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

        typealias Value = Output.Change
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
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

            let change = Output.Change(draft: draft, session: session, newVersion: draft.id)
            return Outcome(value: change)
        }

        func changes(for outcome: Outcome<Value>,
                     in context: ExecutionContext) -> Output.Change? {
            return outcome.value
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let composite = outcome.value.compositeVersions.first
            let version = composite?.version.stringValue ?? "(none)"
            let added = composite?.addedObjects ?? []
            let count = added.count
            let summary = "Imported design into composite version \(version): \(count) object\(count == 1 ? "" : "s") added"

            guard context.outputOptions.verbose else {
                return summary
            }
            return CustomReport { output in
                output.printLine(summary)
                if !added.isEmpty {
                    output.printLine("Added: \(added.map { $0.stringValue }.joined(separator: ", "))")
                }
            }
        }
    }
}
