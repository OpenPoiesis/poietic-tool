//
//  Change.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

import PoieticCore

extension Output {
    /// Design changes produced by a command.
    struct Change: Encodable {
        /// Composite versions created by the command.
        let compositeVersions: [CompositeEditResult]

        /// Composites targeted by the command where no new version was
        /// created. This is not a list of all unchanged composites in the
        /// design; it contains only composites explicitly targeted by the
        /// command.
        let unchangedComposites: [PersistentID]

        /// New history head, if the command changed it.
        let historyHead: PersistentID?

        /// New current main composite version, if the command changed it.
        let mainVersion: PersistentID?

        enum CodingKeys: String, CodingKey {
            case compositeVersions = "composite_versions"
            case unchangedComposites = "unchanged_composites"
            case historyHead = "history_head"
            case mainVersion = "main_version"
        }
    }
}

extension Output.Change {
    /// Build a change report for a composite edit.
    ///
    /// - Parameters:
    ///   - draft: Draft after the edit.
    ///   - session: Design session containing the resulting design state.
    ///   - newVersion: Version created by the edit, or `nil` when no version
    ///     was created.
    init(draft: CompositeDraft,
         session: DesignSession,
         newVersion: CompositeVersionID?)
    {
        if let newVersion {
            self.init(
                compositeVersions: [
                    Output.CompositeEditResult(draft: draft, version: newVersion)
                ],
                unchangedComposites: [],
                historyHead: session.design.history.headID.map { Output.PersistentID($0) },
                mainVersion: session.design.currentVersionID.map { Output.PersistentID($0) }
            )
        }
        else {
            self.init(
                compositeVersions: [],
                unchangedComposites: [Output.PersistentID(draft.compositeID)],
                historyHead: nil,
                mainVersion: nil
            )
        }
    }
}
