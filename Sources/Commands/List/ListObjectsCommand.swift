//
//  ListObjectsCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import PoieticCore

extension PoieticTool {
    struct ListObjects: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "objects",
            abstract: "List objects in a composite version",
            aliases: ["all"]
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }
        @OptionGroup var options: ListObjectOptions

        struct Payload: Encodable, OutputTextPresentable {
            struct Edge: Encodable {
                let object: Output.ObjectReference
                let origin: String
                let target: String
            }

            let unstructured: [Output.ObjectReference]
            let nodes: [Output.ObjectReference]
            let edges: [Edge]

            var outputText: String {
                var lines: [String] = []

                if !unstructured.isEmpty {
                    lines.append("UNSTRUCTURED OBJECTS")
                    for object in unstructured {
                        lines.append("  " + objectLine(object))
                    }
                }
                if !nodes.isEmpty {
                    lines.append("NODES")
                    for object in nodes {
                        lines.append("  " + objectLine(object))
                    }
                }
                if !edges.isEmpty {
                    lines.append("EDGES")
                    for edge in edges {
                        let name = edge.object.name ?? "(unnamed)"
                        let type = edge.object.type ?? "object"
                        lines.append("  \(edge.object.id) \(edge.origin)-->\(edge.target) \(type) \(name)")
                    }
                }

                return lines.joined(separator: "\n")
            }

            private func objectLine(_ object: Output.ObjectReference) -> String {
                let name = object.name ?? "(unnamed)"
                let type = object.type ?? "object"
                return "\(object.id) \(type) \(name)"
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try resolveListedObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            let sortedObjects = objects.sorted {
                $0.objectID.rawValue < $1.objectID.rawValue
            }

            var unstructured: [Output.ObjectReference] = []
            var nodes: [Output.ObjectReference] = []
            var edges: [Payload.Edge] = []

            for object in sortedObjects {
                let reference = Output.ObjectReference(object)
                switch object.topology {
                case .unstructured:
                    unstructured.append(reference)
                case .node:
                    nodes.append(reference)
                case .edge(let origin, let target):
                    edges.append(Payload.Edge(
                        object: reference,
                        origin: origin.stringValue,
                        target: target.stringValue
                    ))
                }
            }

            return Output.Result(
                kind: .objects,
                content: Payload(unstructured: unstructured, nodes: nodes, edges: edges)
            )
        }
    }
}
