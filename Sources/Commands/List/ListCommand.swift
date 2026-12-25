//
//  ListCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser

extension PoieticTool {
    struct List: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "List design entities and composite content",
            subcommands: [
                ListComposites.self,
                ListVersions.self,
                ListHistory.self,
                ListRoots.self,
                ListObjects.self,
                ListNames.self,
                ListFormulas.self,
                ListGraphicalFunctions.self,
                ListPseudoEquations.self,
            ]
        )
    }
}
