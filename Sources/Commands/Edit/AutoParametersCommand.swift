//
//  AutoParametersCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

let ParameterResolutionSystems: [System.Type] = [
    NameNormalizationSystem.self,
    ComputationOrderSystem.self,
    NameValidationSystem.self,
    ExpressionParserSystem.self,
    ParameterResolutionSystem.self,
    ParameterConnectionProposalSystem.self,
]

extension PoieticTool {
    struct AutoParameters: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "auto-parameters",
                abstract: "Automatically connect parameter nodes: connect required, disconnect unused"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @OptionGroup var options: EditOptions

        struct Payload: Encodable, OutputTextPresentable {
            let added: Int
            let removed: Int
            let missingUnnamed: Int
            let compositeVersionID: String?

            var outputText: String {
                if added == 0 && removed == 0 {
                    if missingUnnamed == 0 {
                        return "All parameter connections seem to be ok."
                    }
                    return "No parameter changes."
                }
                return "Added \(added) edges and removed \(removed) edges."
            }

            enum CodingKeys: String, CodingKey {
                case added
                case removed
                case missingUnnamed = "missing_unnamed"
                case compositeVersionID = "composite_version_id"
            }
        }
        
        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            try session.setVersion(options.deriveRef)
            let draft = try session.createDraft(deriving: options.deriveRef)
            let world = session.world
            
            try world.run(systems: ParameterResolutionSystems)

            guard let proposal: ParameterProposal = world.singleton() else {
                throw ToolError.internalError("No parameter proposal created")
            }

            for id in proposal.missingUnnamed {
                let object = draft[id]
                let name = object?.name ?? "(unnamed)"
                let typeName = object?.type.name ?? "object"
                errorPrint("Warning: \(typeName) '\(name)' is missing its required input parameter connection; connect it manually (name does not matter).")
            }

            
            for id in proposal.toRemove {
                if outputOptions.verbose,
                   let object = draft[id],
                   case .edge(let origin, let target) = object.topology
                {
                    let originName = draft[origin]?.name ?? "(unnamed)"
                    let targetName = draft[target]?.name ?? "(unnamed)"
                    errorPrint("Disconnected parameter \(originName) (\(origin)) from \(targetName) (\(target)), edge: \(object.objectID)")
                }
                draft.removeCascading(id)
            }
            for edgeProposal in proposal.toAdd {
                let edge = draft.createEdge(StockFlowDomain.Types.Parameter,
                                            origin: edgeProposal.origin,
                                            target: edgeProposal.target)
                if outputOptions.verbose {
                    let originName = draft[edgeProposal.origin]?.name ?? "(unnamed)"
                    let targetName = draft[edgeProposal.target]?.name ?? "(unnamed)"
                    infoPrint("Connected parameter \(originName) (\(edgeProposal.origin)) to \(targetName) (\(edgeProposal.target)), edge: \(edge.objectID)")
                }
            }
            

            let versionID: String?
            if proposal.isEmpty {
                versionID = nil
            }
            else {
                try session.save(appendHistory: options.appendHistory)
                versionID = draft.id.stringValue
            }

            return Output.Result(
                kind: .editResult,
                content: Payload(added: proposal.toAdd.count,
                                 removed: proposal.toRemove.count,
                                 missingUnnamed: proposal.missingUnnamed.count,
                                 compositeVersionID: versionID)
            )
        }
    }

}
