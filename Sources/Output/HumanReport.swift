//
//  HumanReport.swift
//  poietic
//
//  Created by Stefan Urbanek on 27/12/2026.
//
import Foundation
import PoieticCore

/// Output target for a human report.
///
/// Reports are line-oriented for now. Structured output methods (sections,
/// tables) or format-aware targets can be added when a second report shape
/// needs them.
protocol HumanReportOutput {
    func printLine(_ line: String)
}

/// A human-oriented report.
///
/// A report is a renderable recipe, not a materialised string. Its
/// `present(to:)` may write incrementally from the outcome or source it
/// captures.
// DECISION: the report is the recipe; the runner supplies the output target.
// A report must not pre-format the whole output. TextOutline is the eager
// exception for short structured reports.
protocol HumanReport {
    func present(to output: any HumanReportOutput)
}

/// Report whose renderer is supplied as a closure.
///
/// Use when the report can write directly from the outcome instead of
/// building an intermediate structure. We will observe repeating closure
/// shapes and decide later whether a dedicated report type is warranted.
struct CustomReport: HumanReport {
    let write: (any HumanReportOutput) -> Void

    init(_ write: @escaping (any HumanReportOutput) -> Void) {
        self.write = write
    }

    func present(to output: any HumanReportOutput) {
        write(output)
    }
}

struct FormattedList<T>: HumanReport {
    typealias Item = T
    let format: (Item) -> String
    let collection: any Collection<Item>
    
    init(collection: any Collection<Item>, _ format: @escaping (Item) -> String) {
        self.format = format
        self.collection = collection
    }
    func present(to output: any HumanReportOutput) {
        for item in collection {
            output.printLine(format(item))
        }
    }
}

extension String: HumanReport {
    func present(to output: any HumanReportOutput) {
        output.printLine(self)
    }
}

extension FormattedList where T == PersistentID {
    init(ids collection: any Collection<Item>) {
        self.format = { $0.stringValue }
        self.collection = collection
    }
}

extension FormattedList where T == String {
    init(_ collection: any Collection<Item>) {
        self.format = { $0 }
        self.collection = collection
    }
}

struct TextOutline: Encodable {
    struct Section: Encodable {
        let title: String
        let items: [Item]
    }
    struct Item: Encodable {
        let title: String
        let value: String
    }
    let sections: [Section]

    /// Pad item titles within each section rather than across the whole
    /// outline. Useful when sections have very different title lengths.
    let perSectionWidth: Bool

    init(sections: [Section], perSectionWidth: Bool = false) {
        self.sections = sections
        self.perSectionWidth = perSectionWidth
    }

    // MARK: - Basic Text Formatting

    func maxItemTitleWidth() -> Int {
        var width = 0
        for section in sections {
            for item in section.items {
                width = max(width, item.title.count)
            }
        }
        return width
    }
}

// DECISION: TextOutline remains an eager tree for short structured reports.
// It renders itself line by line; longer reports should use CustomReport or
// a dedicated streaming report type.
extension TextOutline: HumanReport {
    func present(to output: any HumanReportOutput) {
        let globalWidth = maxItemTitleWidth()
        for section in sections {
            let width = perSectionWidth
                ? (section.items.map { $0.title.count }.max() ?? 0)
                : globalWidth
            output.printLine("")
            output.printLine(section.title)
            output.printLine("")
            for item in section.items {
                output.printLine(item.title.padded(toWidth: width) + ": " + item.value)
            }
        }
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
            let key = issue.object?.id
            if let index = groups.firstIndex(where: { $0.object?.id == key }) {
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

/// Human-side rendering for ProjectedOutcomeCommand.
///
/// Reports go to stdout; issues and errors go to stderr.
struct HumanOutput: HumanReportOutput {
    let verbose: Bool

    func printLine(_ line: String) {
        // Write directly so report lines stay ordered before issue output on
        // stderr when both streams are combined or piped.
        if let data = (line + "\n").data(using: .utf8) {
            FileHandle.standardOutput.write(data)
        }
    }

    func present(issues: [Output.Issue],
                 title: String = "Design issues") {
        guard !issues.isEmpty else { return }
        errorPrint(TextIssueFormatter(verbose: verbose, title: title).render(issues))
    }

    func present(error: Output.Error?, issues: [Output.Issue]) {
        if let error {
            presentError(error)
            if !issues.isEmpty {
                errorPrint("")
            }
        }
        present(issues: issues)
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
}
