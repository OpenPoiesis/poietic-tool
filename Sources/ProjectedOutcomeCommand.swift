//
//  ProjectedOutcomeCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 26/12/2026.
//
@preconcurrency import ArgumentParser
import PoieticCore
import Foundation

enum OutputConsumer {
    case human
    case machine
}

final class ExecutionContext {
    let consumer: OutputConsumer
    let outputOptions: OutputOptions
    private(set) var session: DesignSession?

    init(consumer: OutputConsumer, options: OutputOptions) {
        self.consumer = consumer
        self.outputOptions = options
    }
    
    /// Used by commands that read an existing design.
    func openDesign(at location: String?) throws -> DesignSession {
        let session = try DesignSession(location: location)
        self.session = session
        return session
    }

    /// Used by commands that bring their own session (new, future).
    func adopt(session: DesignSession) {
        self.session = session
    }
}

struct Outcome<Value> {
    var value: Value
    var status: Output.Status = .ok
    var issues: [Output.Issue] = []
}


// TODO: New
protocol OutputContent: Encodable {
    var kind: Output.ContentKind { get }
}


protocol ProjectedOutcomeCommand: ParsableCommand {
    associatedtype Value
    associatedtype MachineContent: OutputContent

    var outputOptions: OutputOptions { get }

    mutating func perform(context: ExecutionContext) throws -> Outcome<Value>

    func machineContent(for outcome: Outcome<Value>,
                        in context: ExecutionContext) -> MachineContent

    func humanReport(for outcome: Outcome<Value>,
                     in context: ExecutionContext) -> TextOutline
}

extension ProjectedOutcomeCommand {
    mutating func run() throws {
        // outputOptions.jsonResponse

        let outcome: Outcome<Value>
        let context = ExecutionContext(consumer: outputOptions.consumer, options: outputOptions)
        
        do {
            outcome = try perform(context: context)
        }
        catch let error as ToolError {
            try projectError(error, consumer: context.consumer)
            // The above never returns.
        }

        switch context.consumer {
        case .machine:
            let content = machineContent(for: outcome, in: context)
            let response = Output.Result(
                status: outcome.status,
                content: Output.Content(kind: content.kind, data: content),
                issues: outcome.issues
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            let data = try encoder.encode(response)
            print(String(decoding: data, as: UTF8.self))

        case .human:
            let report = humanReport(for: outcome, in: context)
            let presenter = HumanOutput(verbose: context.outputOptions.verbose)
            presenter.present(report: report, issues: outcome.issues)
        }
        
        if outcome.status == .error {
            throw ExitCode.failure
        }
    }
    
    func projectError(_ error: ToolError, consumer: OutputConsumer) throws -> Never {
        let failure: Output.Result<MachineContent>

        switch error {
        case .structuralIntegrity:
            guard outputOptions.jsonResponse else { throw error }
            failure = Output.Result<MachineContent>(
                status: .error,
                error: Output.Error(
                    code: "structural_integrity",
                    message: error.description,
                    hints: error.hint.map { [$0] } ?? []
                )
            )

        case .metamodelIssues(let issues):
            failure = Output.Result<MachineContent>(
                status: .error,
                issues: issues,
                error: .metamodelIssues
            )

        case .domainIssues(let issues):
            failure = Output.Result<MachineContent>(
                status: .error,
                issues: issues,
                error: .domainIssues
            )

        default:
            guard outputOptions.jsonResponse else { throw error }

            failure = Output.Result<MachineContent>(
                status: .error,
                error: Output.Error(
                    // TODO: stable error-code mapping.
                    code: "tool_error",
                    message: error.description,
                    hints: error.hint.map { [$0] } ?? []
                )
            )
        }
        
        switch consumer {
        case .machine:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            let data = try encoder.encode(failure)
            print(String(decoding: data, as: UTF8.self))
            
        case .human:
            let presenter = HumanOutput(verbose: outputOptions.verbose)
            presenter.present(error: failure.error, issues: failure.issues)
        }
        
        throw ExitCode.failure
    }
    
    func presentReport(_ report: TextOutline,  issues: [Output.Issue]) throws {
        // TODO: Present error and issues...
        print(report.toText())
        
    }

}

// TODO: Move to separate file once happy.
/// Human-side rendering for ProjectedOutcomeCommand.
///
/// Reports go to stdout; issues and errors go to stderr.
struct HumanOutput {
    let verbose: Bool

    func present(report: TextOutline, issues: [Output.Issue]) {
        print(report.toText())
        presentIssues(issues)
    }

    func present(error: Output.Error?, issues: [Output.Issue]) {
        if let error {
            presentError(error)
            if !issues.isEmpty {
                errorPrint("")
            }
        }
        presentIssues(issues)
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

    private func presentIssues(_ issues: [Output.Issue],
                               title: String = "Design issues") {
        guard !issues.isEmpty else { return }
        errorPrint(TextIssueFormatter(verbose: verbose, title: title).render(issues))
    }
}
