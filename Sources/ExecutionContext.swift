//
//  ExecutionContext.swift
//  poietic
//
//  Created by Stefan Urbanek on 29/12/2026.
//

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
