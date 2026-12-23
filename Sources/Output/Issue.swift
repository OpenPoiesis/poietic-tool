//
//  Issue.swift
//  poietic
//
//  Draft foreign interface for design issues. Not integrated yet.
//  See dev/active/Tool-Foreign-Interface.md.
//

extension Output {
    /// Severity of a user-facing design issue.
    ///
    /// The foreign interface carries only errors and warnings. Core `fatal`
    /// issues are application defects rather than user-facing findings; their
    /// mapping to this interface is still to be decided.
    public enum IssueSeverity: String, Codable, Sendable {
        case error
        case warning
    }

    /// Reference to a design object as seen by a foreign consumer.
    ///
    /// IDs are strings in this draft. This is a deliberate cross-language
    /// choice: it avoids JavaScript's safe-integer limit for the current
    /// numeric IDs and leaves room for non-numeric identifiers later. The
    /// design file format still uses numeric IDs for now.
    public struct ObjectReference: Codable, Hashable, Sendable {
        public var id: String
        public var type: String?
        public var name: String?

        public init(id: String, type: String? = nil, name: String? = nil) {
            self.id = id
            self.type = type
            self.name = name
        }

        enum CodingKeys: String, CodingKey {
            case id
            case type
            case name
        }
    }

    /// A design issue reported to a foreign consumer.
    ///
    /// This is a deliberately small projection of the core `Issue` type, not a
    /// mirror of it. The stable fields are the issue identifier, severity,
    /// message, optional object reference, hints and related object IDs.
    ///
    /// Core `source` and `details` are not part of this draft. `details` in
    /// particular is documented upstream as not yet formalised.
    public struct Issue: Encodable, Hashable, Sendable {
        public var identifier: String
        public var severity: Output.IssueSeverity
        public var message: String
        public var object: Output.ObjectReference?
        public var hints: [String]
        public var relatedObjectIDs: [String]

        public init(identifier: String,
                    severity: Output.IssueSeverity,
                    message: String,
                    object: Output.ObjectReference? = nil,
                    hints: [String] = [],
                    relatedObjectIDs: [String] = [])
        {
            self.identifier = identifier
            self.severity = severity
            self.message = message
            self.object = object
            self.hints = hints
            self.relatedObjectIDs = relatedObjectIDs
        }

        enum CodingKeys: String, CodingKey {
            case identifier
            case severity
            case message
            case object
            case hints
            case relatedObjectIDs = "related_object_ids"
        }
    }
}
