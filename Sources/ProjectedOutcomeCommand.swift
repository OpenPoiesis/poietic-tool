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
    var artefacts: [Output.Artefact] = []
}

extension Outcome where Value == Void {
    /// Outcome for a command that has no in-memory value of its own.
    init(status: Output.Status = .ok,
         issues: [Output.Issue] = [],
         artefacts: [Output.Artefact] = []) {
        self.init(value: (), status: status, issues: issues, artefacts: artefacts)
    }
}


// TODO: New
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
                artefacts: outcome.artefacts.isEmpty ? nil : outcome.artefacts,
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

// TODO: Move to separate file once happy.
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
