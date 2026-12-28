//
//  Result.swift
//  poietic
//
//  Draft foreign interface for machine-readable command results.
//  Not integrated yet. See dev/active/Tool-Foreign-Interface.md.
//

extension Output {
    /// Version of the command-result JSON contract.
    ///
    /// This version is independent of the tool version and of the design file
    /// format version.
    public static let CurrentSchemaVersion: Int = 1

    /// Whether the command achieved its intended outcome.
    ///
    /// A complete result with `.ok` means the command succeeded and the domain
    /// outcome was successful. A `.error` result may be a command/tool failure
    /// or a domain failure such as an invalid validation; `error` versus
    /// `content` plus `issues` distinguishes those cases. The process exit code
    /// follows this value: zero for `.ok`, non-zero for `.error`.
    public enum Status: String, Encodable, Sendable {
        case ok
        case error
    }

    /// What kind of data a result content carries.
    ///
    /// Kinds describe the payload, not the command. A kind may be returned by
    /// more than one command. The vocabulary is kept small and grows only when
    /// a payload is actually needed.
    public enum ContentKind: String, Encodable, Sendable {
        case selection
        case object
        case objects
        case pseudoEquations = "pseudo_equations"
        case metamodel
        case objectType = "object_type"
        case features
        case design
        case validation
        case editResult = "edit_result"
        case simulation
        case diagram
        
        // TODO: Revisited, new or confirmed content kinds
        // Generic
        case persistentID = "persistent_id"
        case persistentIDList = "persistent_id_list"
        case artefact

        // Specific - Design
        case designInfo = "design_info"
        case roots
        case rootChange = "root_change"
        case history

        // Specific – Entities/Content
        case objectNames = "object_names"
        case objectsByTopology = "objects_by_topology"
        case formulas
        case graphicalFunctions = "graphical_functions"
        case parameterDiagnostics = "parameter_diagnostics"
    }

    /// A payload with its machine-readable kind.
    ///
    /// `Payload` is a tool-level foreign interface type. It is deliberately not
    /// a core type. The pairing of kind and payload makes the JSON
    /// self-describing.
    public struct Content<Payload: Encodable>: Encodable {
        public var kind: Output.ContentKind
        public var data: Payload

        public init(kind: Output.ContentKind, data: Payload) {
            self.kind = kind
            self.data = data
        }

        enum CodingKeys: String, CodingKey {
            case kind
            case data
        }
    }

    /// Top-level envelope of a command result.
    ///
    /// JSON shape, with absent optional members omitted:
    ///
    /// ```json
    /// {
    ///   "schema_version": 1,
    ///   "status": "ok",
    ///   "content": {
    ///     "kind": "edit_result",
    ///     "data": {}
    ///   },
    ///   "issues": []
    /// }
    /// ```
    ///
    /// A failed command instead carries `error`:
    ///
    /// ```json
    /// {
    ///   "schema_version": 1,
    ///   "status": "error",
    ///   "issues": [],
    ///   "error": {
    ///     "code": "unknown_object",
    ///     "message": "Unknown object 'nosuch'",
    ///     "hints": []
    ///   }
    /// }
    /// ```
    ///
    /// `content` and `error` are mutually exclusive. `issues` is always present
    /// and may be empty. A domain failure may have `status: "error"` together
    /// with `content` and `issues` but without `error`; for example, a
    /// validation command that finds design errors returns an invalid validation
    /// payload and issues, and exits non-zero.
    ///
    /// `content` is optional: a command whose outcome is fully described by
    /// design changes can omit it. `changes` is present when the command
    /// changed the design.
    public struct Result<Payload: Encodable>: Encodable {
        public var schemaVersion: Int
        public var status: Status
        public var content: Output.Content<Payload>?
        /// Design changes produced by the command.
        var changes: Output.Change?
        /// Files or other data products produced by the command.
        var artefacts: [Output.Artefact]?
        public var issues: [Output.Issue]
        public var error: Output.Error?

        public init(schemaVersion: Int = Output.CurrentSchemaVersion,
                    status: Status,
                    content: Output.Content<Payload>? = nil,
                    issues: [Output.Issue] = [],
                    error: Output.Error? = nil)
        {
            self.schemaVersion = schemaVersion
            self.status = status
            self.content = content
            self.changes = nil
            self.artefacts = nil
            self.issues = issues
            self.error = error
        }

        init(schemaVersion: Int = Output.CurrentSchemaVersion,
             status: Status,
             content: Output.Content<Payload>? = nil,
             changes: Output.Change?,
             artefacts: [Output.Artefact]? = nil,
             issues: [Output.Issue] = [],
             error: Output.Error? = nil)
        {
            self.schemaVersion = schemaVersion
            self.status = status
            self.content = content
            self.changes = changes
            self.artefacts = artefacts
            self.issues = issues
            self.error = error
        }

        public init(kind: Output.ContentKind, content payload: Payload) {
            self.init(
                status: .ok,
                content: Output.Content(kind: kind, data: payload),
                issues: [],
                error: nil
            )
        }
        enum CodingKeys: String, CodingKey {
            case schemaVersion = "schema_version"
            case status
            case content
            case changes
            case artefacts
            case issues
            case error
        }
    }
}
