//
//  Issue.swift
//  poietic
//
//  Draft foreign interface for design issues. Not integrated yet.
//  See dev/active/Tool-Foreign-Interface.md.
//

import PoieticCore

extension Output {
    struct Topology: Encodable {
        let type: String
        let origin: String?
        let target: String?
        
        init(_ topology: PoieticCore.Topology) {
            switch topology {
            case .unstructured:
                self.type = "unstructured"
                self.origin = nil
                self.target = nil
            case .node:
                self.type = "node"
                self.origin = nil
                self.target = nil
            case .edge(let origin, let target):
                self.type = "edge"
                self.origin = origin.stringValue
                self.target = target.stringValue
            }
        }
        
        enum CodingKeys: String, CodingKey {
            case type
            case origin
            case target
        }
    }

    // TODO: Find a better name probably? AttributeInspection, AttributeContent, AnnotatedAttributeValue, AttributeSnapshot, ... but something that does not sound like a protocol such as "InspectedAttribute"
    struct AttributeSnapshot: Encodable {
        let name: String
        let value: Variant?
        
        enum CodingKeys: String, CodingKey {
            case name
            case value
        }
    }
}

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
        
        public init(_ object: ObjectVersion) {
            self.init(id: object.objectID.stringValue,
                      type: object.type.name,
                      name: object.name)
        }

        public init?(_ entity: RuntimeEntity) {
            guard let object = entity.designObject else { return nil }
            self.init(object)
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

        static public func makeIssues(from world: World) -> [Output.Issue] {
            guard let version = world.version else { return [] }

            var result: [Output.Issue] = []
            let objectIDs = world.issues.keys.sorted { $0.rawValue < $1.rawValue }

            for objectID in objectIDs {
                guard let coreIssues = world.issues[objectID] else { continue }

                guard let object = version[objectID] else {
                    // TODO: This is a programming error, something went wrong. Should we crash or report back?
                    fatalError("No object \(objectID) in composite version \(version.id)")
                }

                for issue in coreIssues {
                    result.append(Output.Issue(issue, for: object))
                }
            }

            return result
        }
        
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
        
        public init(_ issue: PoieticCore.Issue, for object: ObjectVersion) {
            let severity: Output.IssueSeverity = switch issue.severity {
            case .error: .error
            case .warning:  .warning
            case .fatal: .error  // TODO: Remove Issue.Severity.fatal (flagged); map to error until then.
            }

            let reference = Output.ObjectReference(
                id: object.objectID.stringValue,
                type: object.type.name,
                name: object.name
            )

            self.init(
                identifier: issue.identifier,
                severity: severity,
                message: issue.message,
                object: reference,
                hints: issue.hints,
                relatedObjectIDs: issue.relatedObjects.map { $0.stringValue }
            )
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
