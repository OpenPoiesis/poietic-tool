//
//  PersistentIDList.swift
//  poietic
//
//  Created by Stefan Urbanek on 27/12/2026.
//

extension Output {
    /// A homogeneous list of persistent IDs.
    ///
    /// The entity kind represented by the IDs is known from the request; the
    /// same content schema is reused for lists of composites, versions, and
    /// other persistent identities.
    struct PersistentIDList: OutputContent {
        var kind: Output.ContentKind { .persistentIDList }

        let ids: [PersistentID]
    }
}
