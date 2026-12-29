//
//  ListSupport.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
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

/// Return the objects of a composite version, optionally restricted to one type.
func filteredObjects(in composite: CompositeVersion,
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

/// Order entries for human-facing listings: localised, case-insensitive name,
/// then identifier as a tie-breaker.
func sortedByNameThenID<T>(_ items: [T],
                           name: (T) -> String?,
                           id: (T) -> String) -> [T]
{
    items.sorted { lhs, rhs in
        let leftName = (name(lhs) ?? "").localizedLowercase
        let rightName = (name(rhs) ?? "").localizedLowercase
        if leftName != rightName {
            return leftName.lexicographicallyPrecedes(rightName)
        }
        return id(lhs).localizedStandardCompare(id(rhs)) == .orderedAscending
    }
}

func listObjectLabel(_ reference: Output.ObjectReference) -> String {
    reference.name ?? "(unnamed)"
}
