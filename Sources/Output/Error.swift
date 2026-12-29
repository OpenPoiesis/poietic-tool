//
//  Error.swift
//  poietic
//
//  Created by Stefan Urbanek on 23/12/2026.
//

extension Output {
    /// A failure of the command itself, as opposed to a design issue.
    ///
    /// `code` is a stable, documented string chosen by the tool's mapping
    /// layer; it is not derived from a Swift error case name. `message` is
    /// user-facing and `hints` contains suggestions for recovery. Underlying
    /// Swift errors, their descriptions and internal details are deliberately
    /// not exposed.
    ///
    /// The exact code vocabulary is not final. Candidate broad codes include
    /// `unknown_object`, `unknown_composite`, `invalid_input`, `design_issues`,
    /// `io_error` and `internal_error`.
    struct Error: Encodable, Hashable, Sendable {
        var code: String
        var message: String
        var hints: [String]

        init(code: String, message: String, hints: [String] = []) {
            self.code = code
            self.message = message
            self.hints = hints
        }

        enum CodingKeys: String, CodingKey {
            case code
            case message
            case hints
        }
    }
}

extension Output.Error {
    /// A change was rejected because the design does not conform to the metamodel.
    static let metamodelIssues = Output.Error(
        code: "metamodel_issues",
        message: "Design does not conform to the metamodel",
        hints: ["Review the design issues and correct the design."]
    )

    /// A problem domain refused the design through its reported issues.
    static let domainIssues = Output.Error(
        code: "domain_issues",
        message: "Problem domain reported design issues",
        hints: ["Review the reported design issues."]
    )
}
