//
//  DesignSession.swift
//  poietic
//
//  Created by Stefan Urbanek on 07/11/2025.
//

import PoieticCore
import PoieticFlows
import Foundation
import Diagramming

/// Systems to create a simulation plan.
enum PlanSchedule: ScheduleLabel {}
/// Systems to perform simulation and create presentation of results.
enum SimulateSchedule: ScheduleLabel {}
enum DiagramSchedule: ScheduleLabel {}

/// Main object managing a command-line session.
///
/// Usage:
///
/// - Session starts with ``init(url:design:)``.
/// - ``setVersion(_:)`` resolves and sets the world's composite version.
/// - A session without a transaction needs no explicit ending.
/// - The session owns **one** transaction created by ``createDraft(deriving:)`` or
///   ``createDraft(composite:)``.
/// - Session is concluded with ``save(appendHistory:)``, which commits the pending
///   transaction (if any) and persists the design. On a failed commit, print design
///   errors and throw.
///
/// ## Examples
///
/// Typical command that selects a composite version contains the following option:
///
/// ```
/// @Option(name: [.customLong("composite")],
///         help: "Composite or composite version ID. Default: current main composite version.")
/// var compositeReference: String?
/// ```
///
/// Read-only commands get the composite version and use it directly or use the
/// world with that version:
///
/// ```swift
/// let session = try DesignSession(location: options.designLocation)
/// let version = try session.setVersion(compositeReference)
///
/// // Use version ...
///
/// // Run systems, query entities and components, ...
/// session.world.run(systems: ...)
/// ```
///
/// Commands that edit composite versions:
///
/// ```swift
/// let session = try DesignSession(location: options.designLocation)
/// // Begin editing by creating a draft derived from the selected version.
/// let draft = try session.createDraft(deriving: compositeReference)
///
/// // Make changes ...
/// let object = draft.mutate(...)
/// object["name"] = "New Name"
///
/// // Commit the transaction and persist the design
/// session.save()
/// ```
///
class DesignSession {
    let url: URL
    let design: Design
    let world: World
    
    
    /// String representing the design location derived from the URL.
    ///
    /// For file URL: absolute path, for other URLs: absolute string of the URL.
    ///
    var locationString: String {
        if url.isFileURL {
            return url.path()
        }
        else {
            return url.absoluteString
        }
    }
    
    /// Current transaction
    ///
    /// - SeeAlso: ``save(replacing:appendHistory:)``, ``createTransaction(deriving:)``, ``createTransaction()``
    ///
    var transaction: Transaction? = nil
    
    /// Create a new session given the URL and optional design.
    ///
    /// If the design is provided, then it is used and the URL is assigned as a storage URL
    /// of the design.
    ///
    /// If the design is not provided, then it is attempted to load from the URL.
    ///
    /// - Warning: If both the design and URL are provided, the provided design will potentially
    ///            overwrite the design currently present at the URL.
    ///
    init(url: URL, design: Design? = nil) throws (ToolError) {
        self.url = url
        let useDesign: Design
        if let design {
            useDesign = design
        }
        else {
            let store = DesignStore(url: url)
            do {
                // TODO: remove the metamodel here
                useDesign = try store.load(metamodel: StockFlowDomain.StockFlowMetamodel)
            }
            catch {
                throw ToolError.storeError(error)
            }
        }
        self.design = useDesign
        if let composite = self.design.currentVersion {
            self.world = World(design: self.design, version: composite)
        }
        else {
            self.world = World(design: self.design)
        }
        self.world.addSchedule(Schedule(
            label: PlanSchedule.self,
            systems: PoieticFlows.SimulationPlanningSystems
        ))
        self.world.addSchedule(Schedule(
            label: SimulateSchedule.self,
            systems: PoieticFlows.SimulationRunningSystems
                     + [PoieticFlows.ChartResolutionSystem.self]
        ))
        
        self.world.addSchedule(Schedule(
            label: DiagramSchedule.self,
            systems:
                VisualMetadataSystem.self,
                TraitsToDiagramObjectsSystem.self,
        ))
    }
    
    convenience init(location: String?, design: Design? = nil) throws (ToolError) {
        try self.init(url: try designURL(location), design: design)
    }
    
    /// Get a composite version by reference or the head composite version.
    ///
    /// If reference is provided:
    ///
    /// Try to find composite version with reference as ID. If not found, then try to find
    /// a composite with given ID and see whether we have a current version marked through
    /// history. If not, then an error is thrown.
    ///
    ///
    /// If reference is not provided: try to use current version of the main composite.
    /// Use this method to get a composite version by user-provided reference.
    ///
    func version(_ reference: String? = nil) throws (ToolError) -> CompositeVersion {
        if let reference {
            if let id = CompositeVersionID(reference), let version = design.compositeVersion(id) {
                return version
            }
            if let id = CompositeID(reference),
               let version = design.currentCompositeVersion(of: id)
            {
                return version
            }
            else {
                throw .unknownComposite(reference)
            }
        }
        else if let version = design.currentVersion {
            return version
        }
        else {
            throw .compositeReferenceRequired
        }
    }
    func compositeID(_ reference: String) throws (ToolError) -> CompositeID {
        if let id = CompositeID(reference), design.contains(composite: id) {
            return id
        }
        else {
            throw .unknownComposite(reference)
        }
    }

    /// Set a design composite version by reference and populate the world.
    ///
    /// See ``version(_:)`` for more information about reference rules.
    ///
    @discardableResult
    func setVersion(_ reference: String? = nil) throws (ToolError) -> CompositeVersion {
        let version = try version(reference)
        self.world.setVersion(version)
        return version
    }
    
    /// Create a composite draft deriving the version selected by reference.
    ///
    /// The reference is resolved by ``version(_:)``: a composite version ID selects
    /// that version, while a composite ID selects its current version from the
    /// history. If the reference is `nil`, the current main composite version is
    /// used. This function requires an existing composite version.
    ///
    /// - Throws ``ToolError/unknownComposite(_:)`` when the reference cannot be
    ///   resolved, or ``ToolError/compositeReferenceRequired`` when there is no
    ///   current main composite version.
    ///
    /// - SeeAlso: ``createDraft(composite:)``, ``createOrReuseTransaction()``
    ///
    func createDraft(deriving reference: String?) throws (ToolError) -> CompositeDraft {
        let trans = self.createOrReuseTransaction()
        let original = try version(reference)
        let draft = trans.create(deriving: original.id)
        return draft
    }

    /// Create a composite draft for an existing composite or a new composite.
    ///
    /// A reference, when provided, is a composite ID. Without a reference, the
    /// main composite is used;
    ///
    /// The function does not require any composite to exist in the design.
    ///
    func createDraft(composite reference: String? = nil) throws (ToolError) -> CompositeDraft {
        let trans = self.createOrReuseTransaction()
        let draft: CompositeDraft
        if let reference {
            let id = try self.compositeID(reference)
            draft = trans.create(versionOf: id)
        }
        else if let id = design.mainCompositeID {
            draft = trans.create(versionOf: id)
        }
        else {
            draft = trans.createComposite()
        }
        
        return draft
    }

    func createOrReuseTransaction() -> Transaction {
        if let transaction {
            return transaction
        }
        let transaction = design.beginTransaction()
        self.transaction = transaction
        return transaction
    }

    /// Legacy save path that prints commit issues.
    ///
    /// TODO: Remove once all editing commands use ``save(appendHistory:)``.
    func legacySave(appendHistory: Bool = true) throws (ToolError) {
        try commit(appendHistory: appendHistory)
        try persist()
    }

    // TODO: Remove the legacy save/commit path after all commands are converted.
    /// Accept the pending transaction and save the design, reporting commit issues instead of
    /// printing them.
    ///
    /// Structural integrity failures are thrown as command errors. Metamodel findings are thrown
    /// as `.metamodelIssues`; the transaction is not persisted in that case.
    func save(appendHistory: Bool = true) throws (ToolError) {
        if let transaction {
            do {
                try design.commit(transaction, appendHistory: appendHistory)
            }
            catch {
                // TODO: Move the structural/metamodel split and detailed re-diagnosis to core
                // once CommitError separates those two levels.
                for validation in error.validation.values {
                    if case let .brokenStructuralIntegrity(subError) = validation {
                        throw ToolError.structuralIntegrity(subError)
                    }
                }
                throw ToolError.metamodelIssues(commitErrorToIssues(error))
            }
            self.transaction = nil
        }
        try persist()
    }
    
    /// Try to commit an open transaction.
    ///
    /// If a draft contains constraint violations, the violations are printed out in
    /// a more human-readable format.
    ///
    public func commit(appendHistory: Bool = true) throws (ToolError) {
        guard let transaction else { return }
        do {
            try design.commit(transaction, appendHistory: appendHistory)
        }
        catch {
            try handleTransactionError(error)
            throw ToolError.metamodelIssues(commitErrorToIssues(error))
        }
        self.transaction = nil
    }
    
    /// Save the design to the store.
    ///
    func persist() throws (ToolError) {
        let store = DesignStore(url: url)
        do {
            try store.save(design: design)
        }
        catch {
            throw ToolError.unableToSaveDesign(error)
        }
    }

    private func handleTransactionError(_ error: CommitError) throws (ToolError) {
        guard let transaction else { return }
        var violationCount: Int = 0
        var objectCount: Int = 0
        var edgeRuleCount: Int = 0
        
        for (id, validation) in error.validation {
            
            let draft = transaction.draft(id)
            
            switch validation {
            case let .brokenStructuralIntegrity(subError):
                throw ToolError.structuralIntegrity(subError)
                
            case .constraintViolation(_),
                    .edgeRuleViolation(_, _),
                    .objectTypeError(_, _):
                let checker = ConstraintChecker(design.metamodel)
                let result = checker.diagnose(draft)
                printValidationResult(result, in: draft)
                violationCount += result.violations.count
                objectCount += result.objectErrors.count
                edgeRuleCount += result.edgeRuleViolations.count
            }
        }
        
        errorPrint("Constraints violated : " + String(violationCount))
        errorPrint("Object errors        : " + String(objectCount))
        errorPrint("Edge rule violations : " + String(edgeRuleCount))
    }
    private func commitErrorToIssues(_ commitError: CommitError) -> [Output.Issue] {
        guard let transaction else { return [] }

        let checker = ConstraintChecker(design.metamodel)
        var issues: [Output.Issue] = []
        let versionIDs = commitError.validation.keys.sorted { $0.rawValue < $1.rawValue }

        for versionID in versionIDs {
            let draft = transaction.draft(versionID)
            let result = checker.diagnose(draft)

            let objectIDs = Set(result.objectErrors.keys)
                .union(result.edgeRuleViolations.keys)
                .sorted { $0.rawValue < $1.rawValue }

            for objectID in objectIDs {
                guard let object = draft.object(objectID) else { continue }
                let reference = Output.ObjectReference(
                    id: object.objectID.stringValue,
                    type: object.type.name,
                    name: object.name
                )

                for typeError in result.objectErrors[objectID] ?? [] {
                    issues.append(Output.Issue(
                        identifier: typeError.issueIdentifier,
                        severity: .error,
                        message: typeError.message,
                        object: reference,
                        hints: typeError.hints
                    ))
                }

                for edgeViolation in result.edgeRuleViolations[objectID] ?? [] {
                    issues.append(Output.Issue(
                        identifier: edgeViolation.issueIdentifier,
                        severity: .error,
                        message: edgeViolation.message,
                        object: reference,
                        hints: edgeViolation.hints
                    ))
                }
            }

            for issue in result.violationsAsIssues() {
                issues.append(Output.Issue(
                    identifier: issue.identifier,
                    severity: .error,
                    message: issue.message,
                    object: nil,
                    hints: issue.hints,
                    relatedObjectIDs: issue.relatedObjects.map { $0.stringValue }
                ))
            }
        }

        return issues
    }

}
