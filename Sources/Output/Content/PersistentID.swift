//
//  PersistentID.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

import PoieticCore

extension Output {
    /// A persistent identifier in the tool's foreign interface.
    ///
    /// The same type is used for all entity kinds: composites, composite
    /// versions, objects, object versions, history points, and so on. The
    /// field name identifies the kind of identity.
    struct PersistentID: OutputContent, Hashable, Sendable, CustomStringConvertible {
        var kind: Output.ContentKind { .persistentID }

        private let rawValue: String

        init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        init(_ id: PoieticCore.PersistentID) {
            self.rawValue = id.stringValue
        }

        var stringValue: String { rawValue }

        var description: String { rawValue }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(rawValue)
        }
    }
}
