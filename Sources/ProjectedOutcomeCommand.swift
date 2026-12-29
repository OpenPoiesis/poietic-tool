//
//  ProjectedOutcomeCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 26/12/2026.
//
@preconcurrency import ArgumentParser
import PoieticCore
import Foundation

protocol OutputContent: Encodable {
    var kind: Output.ContentKind { get }
}

extension Output {
    /// An uninhabited content type for commands that produce no content.
    ///
    /// This is the default associated content type. It is never instantiated
    /// and therefore never encoded.
    enum NoContent: OutputContent {
        var kind: Output.ContentKind {
            fatalError("NoContent has no kind")
        }

        func encode(to encoder: Encoder) throws {
            fatalError("NoContent cannot be encoded")
        }
    }
}


protocol ProjectedOutcomeCommand: ParsableCommand {
    associatedtype Value
    associatedtype MachineContent: OutputContent = Output.NoContent

    var outputOptions: OutputOptions { get }

    mutating func perform(context: ExecutionContext) throws -> Outcome<Value>

    func machineContent(for outcome: Outcome<Value>,
                        in context: ExecutionContext) -> MachineContent?

    /// Changes to the design produced by the command.
    func changes(for outcome: Outcome<Value>,
                 in context: ExecutionContext) -> Output.Change?

    // DECISION: one required human projection returning a renderable report.
    // Custom/streaming output is a HumanReport recipe (CustomReport), not a
    // second protocol method.
    func humanReport(for outcome: Outcome<Value>,
                     in context: ExecutionContext) -> any HumanReport

    // TODO: This is a presentation hint for now; it can move when issue/error projection gets a proper human report type.
    /// Heading used when human presentation lists outcome issues.
    ///
    var humanIssueTitle: String { get }
}

extension ProjectedOutcomeCommand {
    var humanIssueTitle: String { "Design issues" }

    /// Commands without content use the uninhabited default content type.
    func machineContent(for outcome: Outcome<Value>,
                        in context: ExecutionContext) -> MachineContent? {
        nil
    }

    /// Most commands do not change the design.
    func changes(for outcome: Outcome<Value>,
                 in context: ExecutionContext) -> Output.Change? {
        nil
    }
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
            let contentValue = machineContent(for: outcome, in: context)
            let content = contentValue.map {
                Output.Content(kind: $0.kind, data: $0)
            }
            let response = Output.Result(
                status: outcome.status,
                content: content,
                changes: changes(for: outcome, in: context),
                artifacts: outcome.artifacts.isEmpty ? nil : outcome.artifacts,
                issues: outcome.issues
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            let data = try encoder.encode(response)
            print(String(decoding: data, as: UTF8.self))

        case .human:
            let report = humanReport(for: outcome, in: context)
            let output = HumanOutput(verbose: context.outputOptions.verbose)
            report.present(to: output)
            output.present(issues: outcome.issues, title: humanIssueTitle)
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
    
}

