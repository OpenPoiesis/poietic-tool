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
/// - ``setPlane(reference:)`` resolves and sets the world's plane.
/// - A session without a transaction needs no explicit ending.
/// - The session owns **one** transaction created by ``createTransaction(deriving:)`` or ``createTransaction()``.
/// - Session is concluded with ``save(replacing:appendHistory:)``, which accept pending transaction
///   (if any) + persist the design. On failed accept, print design errors and throw.
///
/// ## Examples
///
/// Typical command that uses a plane contains the following option:
///
/// ```
/// @Option(name: [.customLong("plane")],
///         help: "Plane to get object from. Default is current plane")
/// var planeReference: String?
/// ```
///
/// Read-only commands get the plane and use the plane directly or world with the plane:
///
/// ```swift
/// let session = try DesignSession(location: options.designLocation)
/// let plane = try session.setPlane(planeReference)
///
/// // Use plane ...
///
/// // Run systems, query entities and components, ...
/// session.world.run(systems: ...)
/// ```
///
/// Commands that edit planes:
///
/// ```swift
/// let session = try DesignSession(location: options.designLocation)
/// // Begin editing session by creating a transaction
/// let trans = try session.createTransaction(planeReference)
///
/// // Make changes ...
/// let object = trans.mutate(...)
/// object["name"] = "New Name"
///
/// // Accept transaction and persist the design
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
    
    /// Get a plane by reference or default plane.
    ///
    /// If the plane reference is specified: function tries to find a plane with given ID or name.
    /// If no plane with given reference exists, then it throws ``ToolError/unknownPlane(_:)``.
    ///
    /// If no plane reference is specified: try to use current plane. If no current plane
    /// is found, then return the only plane in design. If multiple planes exist in the design,
    /// then the function throws ``ToolError/planeRequired``
    ///
    /// Use this method to get a plane by user-provided reference.
    ///
    func version(_ reference: String? = nil) throws (ToolError) -> CompositeVersion {
        if let reference {
            // TODO: Add support "current version of given composite ID"
            if let id = CompositeVersionID(reference), let version = design.version(id) {
                return version
            }
            else if let version = design.namedCompositeVersion(name: reference){
                return version
            }
            else {
                throw .unknownComposite(reference)
            }
        }
        else {
            if let version = design.currentVersion {
                return version
            }
            else if design.versions.count == 1, let version = design.versions.first {
                return version
            }
            else {
                throw .planeRequired
            }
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

    /// Set a design plane by reference and populate the world.
    ///
    /// See ``plane(_:)`` for more information about reference rules.
    ///
    @discardableResult
    func setVersion(_ reference: String? = nil) throws (ToolError) -> CompositeVersion {
        let version = try version(reference)
        self.world.setVersion(version)
        return version
    }
    
    /// Create a new transaction deriving a plane with given reference.
    ///
    /// If the reference is `nil` then current plane is tried, if there is no current plane
    /// then the only plane in design is used. If the design has multiple planes, the function
    /// throws.
    ///
    /// - Note: This function differs from the ``createTransaction()`` in the way that on
    ///   `nil` references it is checking for defaults. This function _requires_ an existing
    ///   plane.
    ///
    /// - Throws ``ToolError/unknownPlane(_:)`` when the plane is not found or
    ///   ``ToolError/planeRequired`` if there are no planes in the design or more than one plane
    ///   without current plane set.
    ///
    /// - SeeAlso: ``createTransaction()``
    ///
    func createDraft(deriving reference: String?) throws (ToolError) -> CompositeDraft {
        let trans = self.createOrReuseTransaction()
        let original = try version(reference)
        let draft = trans.create(deriving: original.id)
        return draft
    }

    /// Create transaction without deriving any existing plane.
    ///
    /// Function does not require any planes to exist in the design.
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

    private func createOrReuseTransaction() -> Transaction {
        if let transaction {
            return transaction
        }
        let transaction = design.beginTransaction()
        self.transaction = transaction
        return transaction
    }

    /// Accept pending transaction and save the design.
    func save(appendHistory: Bool = true) throws (ToolError) {
        if let transaction {
            try _commit(transaction, appendHistory: appendHistory)
            self.transaction = nil
        }
        
        let store = DesignStore(url: url)
        do {
            try store.save(design: design)
        }
        catch {
            throw ToolError.unableToSaveDesign(error)
        }
    }
    
    /// Try to accept a plane in the modeller design.
    ///
    /// Tries to accept the plane. If the plane contains constraint violations, then
    /// the violations are printed out in a more human-readable format.
    ///
    private func _commit(_ transaction: Transaction, appendHistory: Bool = true) throws (ToolError) {
        do {
            try design.commit(transaction, appendHistory: appendHistory)
        }
        catch {
            try handleTransactionError(error)
            throw ToolError.validationFailed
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
                throw ToolError.brokenStructuralIntegrity(subError)
                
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

}
