//
//  TextPresenter.swift
//  poietic
//
//  Created by Stefan Urbanek on 24/12/2026.
//

import Foundation

@available(*, deprecated, message: "Not used in ProjectedOutcomeCommand")
protocol OutputTextPresentable {
    var outputText: String { get }
}

@available(*, deprecated, message: "Not used in ProjectedOutcomeCommand")
protocol OutputValidationPresentable {
    var valid: Bool { get }
}

@available(*, deprecated, message: "Not used in ProjectedOutcomeCommand")
struct TextPresenter: OutputPresenter {
    let verbose: Bool

    init(verbose: Bool = false) {
        self.verbose = verbose
    }

    func present<T: Encodable>(_ result: Output.Result<T>) throws {
        if let error = result.error {
            presentError(error)
            if !result.issues.isEmpty {
                errorPrint("")
            }
        }

        if let content = result.content,
           content.kind == .validation,
           let validation = content.data as? OutputValidationPresentable {
            presentValidation(valid: validation.valid, issues: result.issues)
            return
        }

        if let content = result.content {
            if let payload = content.data as? OutputTextPresentable {
                print(payload.outputText)
            }
            else {
                // TODO: decide how human presentation is provided for content kinds without text.
                print("TODO: text presentation for \(content.kind.rawValue)")
            }
        }

        if !result.issues.isEmpty {
            presentIssues(result.issues)
        }
    }

    private func presentValidation(valid: Bool, issues: [Output.Issue]) {
        if valid {
            errorPrint("Composite version is valid.")
        }
        else {
            errorPrint("Composite version is not valid.")
        }

        if !issues.isEmpty {
            errorPrint("")
            presentIssues(issues, title: "Validation issues")
        }
    }

    private func presentError(_ error: Output.Error) {
        if verbose {
            errorPrint("Error[\(error.code)]: \(error.message)")
            for hint in error.hints {
                errorPrint("    hint: \(hint)")
            }
        }
        else {
            errorPrint("Error: \(error.message)")
        }
    }

    private func presentIssues(_ issues: [Output.Issue], title: String = "Design issues") {
        errorPrint(TextIssueFormatter(verbose: verbose, title: title).render(issues))
    }
}

/// Human-readable rendering of the design issue list.
///
/// Issues are grouped by their design object. The object header uses the same
/// `[id] Type (name)` convention as the rest of the tool. Verbose mode adds the
/// issue identifier and hints, which are the parts most useful for looking up
/// or correcting a problem.
struct TextIssueFormatter {
    let verbose: Bool
    let title: String

    init(verbose: Bool, title: String = "Design issues") {
        self.verbose = verbose
        self.title = title
    }

    func render(_ issues: [Output.Issue]) -> String {
        guard !issues.isEmpty else { return "" }

        var lines: [String] = ["\(title):"]

        for group in makeGroups(issues) {
            lines.append("")
            lines.append(objectHeader(group.object))
            for issue in group.issues {
                if verbose {
                    lines.append("    \(issue.severity.rawValue)[\(issue.identifier)]: \(issue.message)")
                    for hint in issue.hints {
                        lines.append("        hint: \(hint)")
                    }
                }
                else {
                    lines.append("    \(issue.severity.rawValue): \(issue.message)")
                }
            }
        }

        return lines.joined(separator: "\n")
    }

    private struct IssueGroup {
        let object: Output.ObjectReference?
        var issues: [Output.Issue]
    }

    // TODO: Move to Output.Issue as a static method (adjust name)
    // TODO: Reconsider whether we should rather get issue list from the world directly
    private func makeGroups(_ issues: [Output.Issue]) -> [IssueGroup] {
        var groups: [IssueGroup] = []

        for issue in issues {
            let key = issue.object?.id ?? ""
            if let index = groups.firstIndex(where: { ($0.object?.id ?? "") == key }) {
                groups[index].issues.append(issue)
            }
            else {
                groups.append(IssueGroup(object: issue.object, issues: [issue]))
            }
        }

        return groups
    }

    private func objectHeader(_ object: Output.ObjectReference?) -> String {
        guard let object else { return "[design]" }

        var text = "[\(object.id)]"
        if let type = object.type, !type.isEmpty {
            text += " \(type)"
        }
        if let name = object.name, !name.isEmpty {
            text += " (\(name))"
        }
        return text
    }
}
