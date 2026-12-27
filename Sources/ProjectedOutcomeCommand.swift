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
                        in context: ExecutionContext) throws -> MachineContent

    func humanReport(for outcome: Outcome<Value>,
                     in context: ExecutionContext) throws -> TextOutline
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
            let content = try machineContent(for: outcome, in: context)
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
            let report = try humanReport(for: outcome, in: context)
            // TODO: Use some HumanPresenter.present(report)
            try self.presentReport(report, issues: outcome.issues)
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
            let formatter = TextIssueFormatter(verbose: outputOptions.verbose, title: "Issues")
            if !failure.issues.isEmpty {
                errorPrint(formatter.render(failure.issues))
            }
        }
        
        throw ExitCode.failure
    }
    
    func presentReport(_ report: TextOutline,  issues: [Output.Issue]) throws {
        // TODO: Present error and issues...
        print(report.toText())
        
    }

}
