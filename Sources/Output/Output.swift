//
//  Output.swift
//  poietic
//
//  Namespace for the tool's internal output model and its JSON representation.
//  See dev/active/Tool-Foreign-Interface.md.
//

/// Namespace for the tool's output model.
///
public enum Output {}

extension Output {
    /// A reference to a file containing command output content.
    struct FileReference: Encodable {
        let path: String
        let format: String
    }
}
