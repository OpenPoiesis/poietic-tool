//
//  Presenter.swift
//  poietic
//
//  Created by Stefan Urbanek on 22/12/2026.
//

import Foundation

@available(*, deprecated, message: "Not used in ProjectedOutcomeCommand")
protocol OutputPresenter {
    func present<T: Encodable>(_ result: Output.Result<T>) throws
}

@available(*, deprecated, message: "Not used in ProjectedOutcomeCommand")
struct JSONPresenter: OutputPresenter {
    func present<T: Encodable>(_ result: Output.Result<T>) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(result)
        print(String(decoding: data, as: UTF8.self))
    }
}

