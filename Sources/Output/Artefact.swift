//
//  Artefact.swift
//  poietic
//
//  Created by Stefan Urbanek on 26/12/2026.
//

import Foundation

extension Output {
    /// A reference to an output artefact.
    ///
    struct Artefact: Encodable {
        /// Identifier of the artefact for referencing it from other places in
        /// the tool outcome.
        let identifier: String
        /// Format of the artefact, for example `csv` or `poietic`.
        let format: String
        /// A valid URL string pointing to the artefact.
        let url: String
    }
}

extension Output.Artefact {
    /// Create an artefact reference for a file.
    init(identifier: String, format: String, filePath: String) {
        self.init(identifier: identifier,
                  format: format,
                  url: URL(fileURLWithPath: filePath).absoluteString)
    }
}
