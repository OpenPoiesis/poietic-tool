//
//  ListSupport.swift
//  poietic
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore

struct ListCompositeOptions: ParsableArguments {
    @Option(name: [.customLong("composite")],
            help: "Composite or composite version ID to list. Default: current main composite version.")
    var compositeRef: String?
}

struct ListObjectOptions: ParsableArguments {
    @Option(name: [.customLong("composite")],
            help: "Composite or composite version ID to list. Default: current main composite version.")
    var compositeRef: String?

    @Option(name: [.customLong("type")],
            help: "Only include objects of this type.")
    var typeName: String?
}

func resolveListedObjects(in composite: CompositeVersion,
                          typeName: String?,
                          metamodel: Metamodel) throws -> [ObjectVersion]
{
    guard let typeName else {
        return composite.objects
    }
    guard let type = metamodel.objectType(name: typeName) else {
        throw ToolError.unknownObjectType(typeName)
    }
    return composite.filter(type: type)
}

func listObjectLabel(_ reference: Output.ObjectReference) -> String {
    reference.name ?? "(unnamed)"
}
