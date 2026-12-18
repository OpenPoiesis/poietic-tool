//
//  ListCommand.swift
//
//
//  Created by Stefan Urbanek on 11/01/2022.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

extension PoieticTool {
    struct List: ParsableCommand {
        static let configuration
            = CommandConfiguration(abstract: "List design content")
        @OptionGroup var options: Options

        enum Scope {
            case design
            case composite
        }
        
        enum ListType: String, CaseIterable, ExpressibleByArgument{
            case all = "all"
            // Design
            case composites
            case versions
            case history
            
            // Current or given composite version
            case names = "names"
            case formulas = "formulas"
            case pseudoEquations = "pseudo-equations"
            case graphicalFunctions = "graphical-functions"
            var defaultValueDescription: String { "all" }
            
            static var allValueStrings: [String] {
                ListType.allCases.map { "\($0.rawValue)" }
            }
            
            var scope: Scope {
                switch self {
                case .all: .composite

                case .composites: .design
                case .versions: .design
                case .history: .design
                    
                case .formulas: .composite
                case .graphicalFunctions: .composite
                case .names: .composite
                case .pseudoEquations: .composite
                }
            }
        }
        
        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to list. Default: current main composite version.")
        var compositeRef: String?

        @Option(name: [.customLong("type")], help: "Filter list objects by type (when applicable)")
        var typeName: String?

        @Argument(help: "Kind of list or type of objects to show.")
        var listType: ListType = .all

        mutating func run() throws {
            let session = try DesignSession(location: options.designLocation)
            switch listType.scope {
            case .design:
                try listDesign(session.design)
            case .composite:
                let composite = try session.setVersion(compositeRef)
                try listComposite(composite, world: session.world)
            }
        }
        
        func listDesign(_ design: Design) throws {
            switch listType {
            case .composites:
                listCompositeIDs(design)
            case .versions:
                listVersionIDs(design)
            case .history:
                listHistory(design)
            default:
                return
            }
        }
        func listComposite(_ composite: CompositeVersion, world: World) throws {
            let type: ObjectType?
            
            if let typeName  {
                if let maybeType = world.design.metamodel.objectType(name: typeName) {
                    type = maybeType
                }
                else {
                    throw CleanExit.message("Unknown type name: \(typeName)")
                }
            }
            else {
                type = nil
            }
            
            let objects: [ObjectVersion]
            if let type {
                objects = composite.filter(type: type)
            }
            else {
                objects = composite.objects
            }

            switch listType {
            case .all:
                listAll(objects,in: composite)
            case .names:
                listNames(objects)
            case .formulas:
                listFormulas(objects)
            case .pseudoEquations:
                try listPseudoEquations(composite, world: world)
            case .graphicalFunctions:
                listGraphicalFunctions(composite)
            default:
                return
            }
        }
    }
}

func listAll(_ objects: [ObjectVersion], in composite: CompositeVersion) {
    let sorted = objects.sorted { left, right in
        left.versionID.rawValue < right.versionID.rawValue
    }
    let nodes = sorted.filter { $0.topology.type == .node }
    let edges = sorted.compactMap { DesignObjectEdge($0,in: composite) }
    let unstructured = sorted.filter { $0.topology.type == .unstructured }

    if unstructured.count > 0 {
        print("UNSTRUCTURED OBJECTS")
        for object in unstructured {
            let name: String = object.name ?? "(unnamed)"
            let line: String = [
                "\(object.objectID)",
                "\(object.type.name)",
                "\(name)",
            ].joined(separator: " ")
            print("  \(line)")
        }
    }
    if nodes.count > 0 {
        print("NODES")
        for object in nodes {
            let name: String = object.name ?? "(unnamed)"
            let line: String = [
                "\(object.objectID)",
                "\(object.type.name)",
                "\(name)",
            ].joined(separator: " ")
            print("  \(line)")
        }
    }
    if edges.count > 0 {
        print("EDGES")
        for edge in edges {
            let name: String = edge.object.name ?? "(unnamed)"
            let line: String = [
                "\(edge.object.objectID)",
                "\(edge.origin)-->\(edge.target)",
                "\(edge.object.type.name)",
                "\(name)",
            ].joined(separator: " ")
            print("  \(line)")
        }
    }
}

func listNames(_ objects: [ObjectVersion]) {
    let names: [String] = objects.compactMap { $0.name }
        .sorted { $0.lexicographicallyPrecedes($1)}
    
    for name in names {
        print(name)
    }
}

func listFormulas(_ objects: [ObjectVersion]) {
    var result: [String: String] = [:]
    
    for object in objects {
        guard let name = object.name else {
            continue
        }
        guard let formula = object["formula"] else {
            continue
        }

        result[name] = (try? formula.stringValue()) ?? "(invalid formula representation)"
    }
    
    let sorted = result.keys.sorted {
        $0.localizedLowercase.lexicographicallyPrecedes($1.localizedLowercase)
    }
    
    for name in sorted {
        print("\(name) = \(result[name]!)")
    }
}

func listPseudoEquations(_ composite: CompositeVersion, world: World) throws (ToolError) {
    // TODO: Add stocks
    do {
        try world.run(schedule: PlanSchedule.self)
    }
    catch {
        throw .internalSystemError(error)
    }

    for (entity, stock) in world.query(Stock.self) {
        let lhs = entity.displayName(default: "(unnamed)")
        var rhs = ""
        var hasInflows: Bool = false

        if !stock.inflowRates.isEmpty {
            let inflows = stock.inflowRates.compactMap { world.entity($0) }
                .map { $0.displayName(default: "(unnamed)") }
            rhs += inflows.joined(separator: " + ")
            hasInflows = true
        }

        if !stock.outflowRates.isEmpty {
            if hasInflows {
                rhs += " - "
            }
            let outflows = stock.outflowRates.compactMap { world.entity($0) }
                .map { $0.displayName(default: "(unnamed)") }
            rhs += outflows.joined(separator: " - ")
        }
        
        print("Δ \(lhs) = \(rhs)")
    }
}

func listGraphicalFunctions(_ composite: some CompositeContent) {
    var result: [String: [Point]?] = [:]
    
    for object in composite.objects {
        guard let name = object.name else {
            continue
        }
        guard let rawPoints = object["graphical_function_points"] else {
            continue
        }
        result[name] = try? rawPoints.pointArray()
    }
    
    let sorted = result.keys.sorted {
        $0.localizedLowercase.lexicographicallyPrecedes($1.localizedLowercase)
    }
    
    for name in sorted {
        print("\(name):")
        if let points = result[name]! {
            for point in points {
                print("    \(point.x), \(point.y)")
            }
        }
        else {
            print("    (invalid point array representation)")
        }
    }
}

func listCompositeIDs(_ design: Design) {
    for composite in design.composites {
        print("\(composite.compositeID)")
    }
}
func listVersionIDs(_ design: Design) {
    for version in design.compositeVersions {
        print("\(version.id)")
    }
}
func listHistory(_ design: Design) {
    print("UNDO")
    for id in design.history.undoPoints {
        print("\(id)")
    }
    print("REDO")
    for id in design.history.redoPoints {
        print("\(id)")
    }
}
