//
//  ListGraphicalFunctionsCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore

extension PoieticTool {
    struct ListGraphicalFunctions: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "graphical-functions",
            abstract: "List graphical functions in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }
        @OptionGroup var options: ListObjectOptions

        struct Payload: Encodable, OutputTextPresentable {
            struct Point: Encodable {
                let x: Double
                let y: Double
            }

            struct Function: Encodable {
                let object: Output.ObjectReference
                let points: [Point]?
            }

            let functions: [Function]

            var outputText: String {
                var lines: [String] = []
                for function in functions {
                    let name = function.object.name ?? "(unnamed)"
                    lines.append("\(name):")
                    if let points = function.points {
                        for point in points {
                            lines.append("    \(point.x), \(point.y)")
                        }
                    }
                    else {
                        lines.append("    (invalid point array representation)")
                    }
                }
                return lines.joined(separator: "\n")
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

            var functions: [Payload.Function] = []
            for object in objects {
                guard let rawPoints = object["graphical_function_points"] else { continue }
                let points = try? rawPoints.pointArray()
                let listedPoints = points?.map { Payload.Point(x: $0.x, y: $0.y) }
                functions.append(Payload.Function(
                    object: Output.ObjectReference(object),
                    points: listedPoints
                ))
            }

            functions.sort { lhs, rhs in
                let leftName = (lhs.object.name ?? "").localizedLowercase
                let rightName = (rhs.object.name ?? "").localizedLowercase
                if leftName != rightName {
                    return leftName.lexicographicallyPrecedes(rightName)
                }
                return lhs.object.id.localizedStandardCompare(rhs.object.id) == .orderedAscending
            }

            return Output.Result(kind: .graphicalFunctions,
                                 content: Payload(functions: functions))
        }
    }
}
