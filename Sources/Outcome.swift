//
//  Outcome.swift
//  poietic
//
//  Created by Stefan Urbanek on 29/12/2026.
//

struct Outcome<Value> {
    var value: Value
    var status: Output.Status = .ok
    var issues: [Output.Issue] = []
    var artifacts: [Output.Artifact] = []
}

extension Outcome where Value == Void {
    /// Outcome for a command that has no in-memory value of its own.
    init(status: Output.Status = .ok,
         issues: [Output.Issue] = [],
         artifacts: [Output.Artifact] = []) {
        self.init(value: (), status: status, issues: issues, artifacts: artifacts)
    }
}
