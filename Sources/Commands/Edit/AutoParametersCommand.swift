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
    struct AutoParameters: ParsableCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "auto-parameters",
                abstract: "Automatically connect parameter nodes: connect required, disconnect unused"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var options: EditOptions

        @Flag(name: [.customLong("verbose"), .customShort("v")],
                help: "Print created and removed edges")
        var verbose: Bool = false

        mutating func run() throws {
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
                if verbose,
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
                if verbose {
                    let originName = draft[edgeProposal.origin]?.name ?? "(unnamed)"
                    let targetName = draft[edgeProposal.target]?.name ?? "(unnamed)"
                    infoPrint("Connected parameter \(originName) (\(edgeProposal.origin)) to \(targetName) (\(edgeProposal.target)), edge: \(edge.objectID)")
                }
            }
            

            if proposal.isEmpty {
                if proposal.missingUnnamed.isEmpty {
                    infoPrint("All parameter connections seem to be ok.")
                }
            }
            else {
                try session.legacySave(appendHistory: options.appendHistory)
                infoPrint("Added \(proposal.toAdd.count) edges and removed \(proposal.toRemove.count) edges.")
            }
        }
    }

}
