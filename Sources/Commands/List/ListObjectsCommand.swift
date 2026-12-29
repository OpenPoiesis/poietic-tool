//
//  ListObjectsCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListObjects: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "objects",
            abstract: "List objects in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        @OptionGroup var options: ListObjectOptions

        struct ListedObjects {
            let unstructured: [ObjectVersion]
            let nodes: [ObjectVersion]
            let edges: [ObjectVersion]
        }
        typealias Value = ListedObjects

        struct MachineContent: MachinePayload {
            struct Edge: Encodable {
                let object: Output.ObjectReference
                let origin: Output.PersistentID
                let target: Output.PersistentID
            }

            var kind: Output.ContentKind { .objectsByTopology }

            let unstructured: [Output.ObjectReference]
            let nodes: [Output.ObjectReference]
            let edges: [Edge]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try filteredObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            var unstructured: [ObjectVersion] = []
            var nodes: [ObjectVersion] = []
            var edges: [ObjectVersion] = []

            for object in objects.sorted(by: { $0.objectID.rawValue < $1.objectID.rawValue }) {
                switch object.topology {
                case .unstructured:
                    unstructured.append(object)
                case .node:
                    nodes.append(object)
                case .edge:
                    edges.append(object)
                }
            }

            return Outcome(value: ListedObjects(unstructured: unstructured,
                                                nodes: nodes,
                                                edges: edges))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            let value = outcome.value
            let unstructured = value.unstructured.map { Output.ObjectReference($0) }
            let nodes = value.nodes.map { Output.ObjectReference($0) }
            let edges: [MachineContent.Edge] = value.edges.compactMap { object in
                guard case .edge(let origin, let target) = object.topology else {
                    return nil
                }
                return MachineContent.Edge(
                    object: Output.ObjectReference(object),
                    origin: Output.PersistentID(origin),
                    target: Output.PersistentID(target)
                )
            }
            return MachineContent(unstructured: unstructured,
                                  nodes: nodes,
                                  edges: edges)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let value = outcome.value
            var sections: [TextOutline.Section] = []

            if !value.unstructured.isEmpty {
                sections.append(TextOutline.Section(
                    title: "UNSTRUCTURED OBJECTS",
                    items: value.unstructured.map(objectItem)
                ))
            }
            if !value.nodes.isEmpty {
                sections.append(TextOutline.Section(
                    title: "NODES",
                    items: value.nodes.map(objectItem)
                ))
            }
            if !value.edges.isEmpty {
                sections.append(TextOutline.Section(
                    title: "EDGES",
                    items: value.edges.map(edgeItem)
                ))
            }
            return TextOutline(sections: sections)
        }

        private func objectItem(_ object: ObjectVersion) -> TextOutline.Item {
            let name = object.name ?? "(unnamed)"
            return TextOutline.Item(title: object.objectID.stringValue,
                                    value: "\(object.type.name) \(name)")
        }

        private func edgeItem(_ object: ObjectVersion) -> TextOutline.Item {
            let name = object.name ?? "(unnamed)"
            let topology: String
            if case .edge(let origin, let target) = object.topology {
                topology = "\(origin)-->\(target)"
            }
            else {
                topology = "?"
            }
            return TextOutline.Item(title: object.objectID.stringValue,
                                    value: "\(topology) \(object.type.name) \(name)")
        }
    }
}
