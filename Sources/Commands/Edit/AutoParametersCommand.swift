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
    struct AutoParameters: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "auto-parameters",
                abstract: "Automatically connect parameter nodes: connect required, disconnect unused"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @OptionGroup var options: EditOptions

        struct AutoParametersOutcome {
            let added: Int
            let removed: Int
            let missingUnnamed: Int
            let edit: Output.CompositeEditResult
        }
        typealias Value = AutoParametersOutcome
        typealias MachineContent = Output.CompositeEditResult
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            try session.setVersion(options.deriveRef)
            let draft = try session.createDraft(deriving: options.deriveRef)
            let world = session.world
            
            try world.run(systems: ParameterResolutionSystems)

            guard let proposal: ParameterProposal = world.singleton() else {
                throw ToolError.internalError("No parameter proposal created")
            }

            // TODO: Add edge details and missing-connection warnings to the machine result
            for id in proposal.missingUnnamed {
                let object = draft[id]
                let name = object?.name ?? "(unnamed)"
                let typeName = object?.type.name ?? "object"
                errorPrint("Warning: \(typeName) '\(name)' is missing its required input parameter connection; connect it manually (name does not matter).")
            }

            
            for id in proposal.toRemove {
                if context.outputOptions.verbose,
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
                if context.outputOptions.verbose {
                    let originName = draft[edgeProposal.origin]?.name ?? "(unnamed)"
                    let targetName = draft[edgeProposal.target]?.name ?? "(unnamed)"
                    infoPrint("Connected parameter \(originName) (\(edgeProposal.origin)) to \(targetName) (\(edgeProposal.target)), edge: \(edge.objectID)")
                }
            }
            

            let versionID: CompositeVersionID?
            if proposal.isEmpty {
                versionID = nil
            }
            else {
                try session.save(appendHistory: options.appendHistory)
                versionID = draft.id
            }

            let edit = Output.CompositeEditResult(draft: draft, newVersion: versionID)
            return Outcome(value: AutoParametersOutcome(
                added: proposal.toAdd.count,
                removed: proposal.toRemove.count,
                missingUnnamed: proposal.missingUnnamed.count,
                edit: edit
            ))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent {
            return outcome.value.edit
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let value = outcome.value
            if value.added == 0 && value.removed == 0 {
                if value.missingUnnamed == 0 {
                    return "All parameter connections seem to be ok."
                }
                return "No parameter changes."
            }
            return "Added \(value.added) edges and removed \(value.removed) edges."
        }
    }

}
