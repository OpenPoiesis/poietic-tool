//
//  HistoryState.swift
//  poietic
//
//  Created by Stefan Urbanek on 28/12/2026.
//

import PoieticCore

extension Output {
    struct HistoryState {
        let head: HistoryPointID?
        let undo: [HistoryPointID]
        let redo: [HistoryPointID]
        let mainCompositeVersionID: CompositeVersionID?
    }
}
