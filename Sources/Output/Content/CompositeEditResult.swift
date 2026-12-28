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

        let composite: String
        let originalVersion: String?
        /// Composite version created by the edit.
        ///
        /// If `nil` then no new version was created and the added, changed and removed object
        /// lists are empty.
        let newVersion: String?
        let addedObjects: [String]
        let changedObjects: [String]
        let removedObjects: [String]

        enum CodingKeys: String, CodingKey {
            case composite
            case originalVersion = "original_version"
            case newVersion = "new_version"
            case addedObjects = "added_objects"
            case changedObjects = "changed_objects"
            case removedObjects = "removed_objects"
        }
    }
}

extension Output.CompositeEditResult {
    /// Build a composite edit result from a draft.
    ///
    /// - Parameters:
    ///   - draft: Draft after applying the edit.
    ///   - newVersion: Version created by the edit, or `nil` when the command
    ///     did not commit a new version.
    init(draft: CompositeDraft, newVersion: CompositeVersionID?) {
        let changes = draft.changes
        if newVersion == nil {
            precondition(
                changes.added.isEmpty && changes.changed.isEmpty && changes.removed.isEmpty,
                "A composite edit result without a new version must have no object changes")
        }
        self.init(
            composite: draft.compositeID.stringValue,
            originalVersion: draft.original?.id.stringValue,
            newVersion: newVersion?.stringValue,
            addedObjects: changes.added.map { $0.stringValue },
            changedObjects: changes.changed.map { $0.stringValue },
            removedObjects: changes.removed.map { $0.stringValue }
        )
    }
}
