//
//  HistoryState.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

extension Output {
    struct HistoryState {
        let head: PersistentID?
        let undo: [PersistentID]
        let redo: [PersistentID]
        let mainCompositeVersionID: PersistentID?
    }
}
