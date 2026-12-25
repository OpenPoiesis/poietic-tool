//
//  StructuredOutputCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 22/12/2026.
//


@preconcurrency import ArgumentParser

enum OutputMode {
    case json
    case text
    // We might later distinguish: plain text, markdown or rich terminal text
}

protocol StructuredOutputCommand: ParsableCommand {
    associatedtype Payload: Encodable
    var outputOptions: OutputOptions { get }
    var outputMode: OutputMode { get }
    mutating func perform() throws -> Output.Result<Payload>
}

extension StructuredOutputCommand {
    mutating func run() throws {
        let presenter: OutputPresenter
        
        switch outputMode {
        case .json: presenter = JSONPresenter()
        case .text: presenter = TextPresenter(verbose: outputOptions.verbose)
        }

        let result: Output.Result<Payload>
        do {
            result = try perform()
        }
        catch let error as ToolError {
            let failure: Output.Result<Payload>

            switch error {
            case .structuralIntegrity:
                guard outputMode == .json else { throw error }
                failure = Output.Result<Payload>(
                    status: .error,
                    error: Output.Error(
                        code: "structural_integrity",
                        message: error.description,
                        hints: error.hint.map { [$0] } ?? []
                    )
                )

            case .metamodelIssues(let issues):
                failure = Output.Result<Payload>(
                    status: .error,
                    issues: issues,
                    error: .metamodelIssues
                )

            case .domainIssues(let issues):
                failure = Output.Result<Payload>(
                    status: .error,
                    issues: issues,
                    error: .domainIssues
                )

            default:
                guard outputMode == .json else { throw error }

                failure = Output.Result<Payload>(
                    status: .error,
                    error: Output.Error(
                        // TODO: stable error-code mapping.
                        code: "tool_error",
                        message: error.description,
                        hints: error.hint.map { [$0] } ?? []
                    )
                )
            }

            try presenter.present(failure)
            throw ExitCode.failure
        }
        
        try presenter.present(result)

        if result.status == .error {
            throw ExitCode.failure
        }
    }
}
