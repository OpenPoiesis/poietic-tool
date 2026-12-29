//
//  Artifact.swift
//  poietic
//
//  Created by Stefan Urbanek on 26/12/2026.
//

import Foundation

extension Output {
    /// A reference to an output artifact.
    ///
    struct Artifact: Encodable {
        /// Identifier of the artifact for referencing it from other places in
        /// the tool outcome.
        let identifier: String
        /// Format of the artifact, for example `csv` or `poietic`.
        let format: String
        /// A valid URL string pointing to the artifact.
        let url: String
    }
}

extension Output.Artifact {
    /// Create an artifact reference for a file.
    init(identifier: String, format: String, filePath: String) {
        self.init(identifier: identifier,
                  format: format,
                  url: URL(fileURLWithPath: filePath).absoluteString)
    }
}
