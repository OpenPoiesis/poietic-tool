//
//  HumanReport.swift
//  poietic
//
//  Created by Stefan Urbanek on 27/12/2026.
//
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

// TODO: Is the name okay?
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
