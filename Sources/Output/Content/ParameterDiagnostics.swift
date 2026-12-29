//
//  ParameterDiagnostics.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

extension Output {
    /// Diagnostics from automatic parameter connection resolution.
    struct ParameterDiagnostics: MachinePayload {
        var kind: Output.ContentKind { .parameterDiagnostics }

        /// Formula-less nodes that require a parameter input but have no
        /// incoming parameter edge.
        let missingUnnamed: [PersistentID]

        enum CodingKeys: String, CodingKey {
            case missingUnnamed = "missing_unnamed"
        }
    }
}
