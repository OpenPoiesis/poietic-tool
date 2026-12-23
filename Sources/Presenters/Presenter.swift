//
//  Presenter.swift
//  poietic
//
//  Created by Stefan Urbanek on 22/12/2026.
//

import Foundation

protocol OutputTextPresentable {
    var outputText: String { get }
}

protocol OutputPresenter {
    func present<T: Encodable>(_ result: Output.Result<T>) throws
}

struct JSONPresenter: OutputPresenter {
    func present<T: Encodable>(_ result: Output.Result<T>) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(result)
        print(String(decoding: data, as: UTF8.self))
    }
}

struct TextPresenter: OutputPresenter {
    func present<T: Encodable>(_ result: Output.Result<T>) throws {
        guard let content = result.content else { return }
        if let payload = content.data as? OutputTextPresentable {
            print(payload.outputText)
            return
        }
        // TODO: decide how human presentation is provided for content kinds without text.
        print("TODO: text presentation for \(content.kind.rawValue)")
    }
}
