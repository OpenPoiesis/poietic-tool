//
//  ListGraphicalFunctionsCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore

extension PoieticTool {
    struct ListGraphicalFunctions: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "graphical-functions",
            abstract: "List graphical functions in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        @OptionGroup var options: ListObjectOptions

        struct GraphicalFunctionEntry {
            let object: ObjectVersion
            // nil when stored value is not a valid point array
            let points: [Point]?
        }
        typealias Value = [GraphicalFunctionEntry]

        struct MachineContent: MachinePayload {
            struct Point: Encodable {
                let x: Double
                let y: Double
            }

            struct Function: Encodable {
                let object: Output.ObjectReference
                let points: [Point]?
            }

            var kind: Output.ContentKind { .graphicalFunctions }

            let functions: [Function]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try filteredObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            var functions: [GraphicalFunctionEntry] = []
            for object in objects {
                guard let rawPoints = object["graphical_function_points"] else { continue }
                let points = try? rawPoints.pointArray()
                functions.append(GraphicalFunctionEntry(object: object, points: points))
            }

            functions = sortedByNameThenID(
                functions,
                name: { $0.object.name },
                id: { $0.object.objectID.stringValue }
            )

            return Outcome(value: functions)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            let functions = outcome.value.map { entry in
                MachineContent.Function(
                    object: Output.ObjectReference(entry.object),
                    points: entry.points?.map { MachineContent.Point(x: $0.x, y: $0.y) }
                )
            }
            return MachineContent(functions: functions)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            let functions = outcome.value

            return CustomReport { output in
                for entry in functions {
                    let name = entry.object.name ?? "(unnamed)"
                    output.printLine("\(name)")
                    if let points = entry.points {
                        for point in points {
                            output.printLine("    \(point.x) \(point.y)")
                        }
                    }
                    else {
                        output.printLine("    (invalid point array representation)")
                    }
                }
            }
        }
    }
}
