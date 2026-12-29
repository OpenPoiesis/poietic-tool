//
//  MetamodelContent.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

import PoieticCore

extension Output {
    /// A metamodel or one of its object types as command content.
    enum MetamodelContent: MachinePayload {
        case metamodel(Metamodel)
        case objectType(ObjectType)

        var kind: Output.ContentKind {
            switch self {
            case .metamodel:
                return .metamodel
            case .objectType:
                return .objectType
            }
        }

        func encode(to encoder: any Encoder) throws {
            switch self {
            case .metamodel(let metamodel):
                try metamodel.encode(to: encoder)
            case .objectType(let type):
                try type.encode(to: encoder)
            }
        }
    }
}
