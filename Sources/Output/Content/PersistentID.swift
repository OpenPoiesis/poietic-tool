//
//  PersistentID.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

extension Output {
    /// A single persistent ID.
    ///
    /// The entity kind represented by the ID is known from the request; the
    /// same content schema is reused for composite, version, and other
    /// persistent identities.
    struct PersistentID: OutputContent {
        var kind: Output.ContentKind { .persistentID }

        let id: String
    }
}
