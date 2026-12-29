//
//  Issue.swift
//  poietic
//
//  Created by Stefan Urbanek on 23/12/2026.
//

import PoieticCore

extension Output {
    struct Topology: Encodable {
        let type: String
        let origin: Output.PersistentID?
        let target: Output.PersistentID?
        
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
                self.origin = Output.PersistentID(origin)
                self.target = Output.PersistentID(target)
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
    enum IssueSeverity: String, Codable, Sendable {
        case error
        case warning
    }

    /// Reference to a design object as seen by a foreign consumer.
    ///
    /// IDs are strings in this draft. This is a deliberate cross-language
    /// choice: it avoids JavaScript's safe-integer limit for the current
    /// numeric IDs and leaves room for non-numeric identifiers later. The
    /// design file format still uses numeric IDs for now.
    struct ObjectReference: Encodable, Hashable, Sendable {
        var id: Output.PersistentID
        var type: String?
        var name: String?

        init(id: Output.PersistentID, type: String? = nil, name: String? = nil) {
            self.id = id
            self.type = type
            self.name = name
        }
        
        init(_ object: ObjectVersion) {
            self.init(id: Output.PersistentID(object.objectID),
                      type: object.type.name,
                      name: object.name)
        }

        init?(_ entity: RuntimeEntity) {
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
    /// message, optional object reference, hints and related object references.
    ///
    /// Core `source` and `details` are not part of this draft. `details` in
    /// particular is documented upstream as not yet formalised.
    struct Issue: Encodable, Hashable, Sendable {
        var identifier: String
        var severity: Output.IssueSeverity
        var message: String
        var object: Output.ObjectReference?
        var hints: [String]
        var relatedObjects: [Output.PersistentID]

        static func makeIssues(from world: World) -> [Output.Issue] {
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
        
        init(identifier: String,
                    severity: Output.IssueSeverity,
                    message: String,
                    object: Output.ObjectReference? = nil,
                    hints: [String] = [],
                    relatedObjects: [Output.PersistentID] = [])
        {
            self.identifier = identifier
            self.severity = severity
            self.message = message
            self.object = object
            self.hints = hints
            self.relatedObjects = relatedObjects
        }
        
        init(_ issue: PoieticCore.Issue, for object: ObjectVersion) {
            let severity: Output.IssueSeverity = switch issue.severity {
            case .error: .error
            case .warning:  .warning
            case .fatal: .error  // TODO: Remove Issue.Severity.fatal (flagged); map to error until then.
            }

            let reference = Output.ObjectReference(
                id: Output.PersistentID(object.objectID),
                type: object.type.name,
                name: object.name
            )

            self.init(
                identifier: issue.identifier,
                severity: severity,
                message: issue.message,
                object: reference,
                hints: issue.hints,
                relatedObjects: issue.relatedObjects.map { Output.PersistentID($0) }
            )
        }

        enum CodingKeys: String, CodingKey {
            case identifier
            case severity
            case message
            case object
            case hints
            case relatedObjects = "related_objects"
        }
    }
}
