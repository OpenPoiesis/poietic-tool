//
//  CompositeEditResult.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

import PoieticCore

extension Output {
    /// Net changes to one composite version.
    ///
    /// The object lists are a content difference between the original and the
    /// new version, not an operation log.
    struct CompositeEditResult: OutputContent {
        var kind: Output.ContentKind { .editResult }

        let composite: PersistentID
        let originalVersion: PersistentID?
        /// Composite version created by the edit.
        let version: PersistentID
        let addedObjects: [PersistentID]
        let changedObjects: [PersistentID]
        let removedObjects: [PersistentID]

        enum CodingKeys: String, CodingKey {
            case composite
            case originalVersion = "original_version"
            case version
            case addedObjects = "added_objects"
            case changedObjects = "changed_objects"
            case removedObjects = "removed_objects"
        }
    }
}

extension Output.CompositeEditResult {
    /// Build a composite edit result from a draft and the version it created.
    init(draft: CompositeDraft, version: CompositeVersionID) {
        let changes = draft.changes
        self.init(
            composite: Output.PersistentID(draft.compositeID),
            originalVersion: draft.original.map { Output.PersistentID($0.id) },
            version: Output.PersistentID(version),
            addedObjects: changes.added.map { Output.PersistentID($0) },
            changedObjects: changes.changed.map { Output.PersistentID($0) },
            removedObjects: changes.removed.map { Output.PersistentID($0) }
        )
    }
}
