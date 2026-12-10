//
//  ExportCommand.swift
//  
//
//  Created by Stefan Urbanek on 14/08/2023.
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore
import PoieticFlows

extension PoieticTool {
    struct Export: ParsableCommand {
        static let configuration
            = CommandConfiguration(abstract: "Export current plane or a collection of objects")

        @OptionGroup var globalOptions: Options

        @Option(name: [.customLong("plane")], help: "Plane to be exported. Default: current plane.")
        var planeReference: String?

        @Option(name: [.customLong("output"), .customShort("o")], help: "Output path. Default or '-' is standard output.")
        var outputPath: String = "-"

        @Argument(help: "List of references of objects to be exported. Default: all objects in a plane.")
        var references: [String] = []

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let composite = try session.setVersion(planeReference)

            let extractor = DesignExtractor()
            let rawSnapshots: [RawSnapshot]
            if references.isEmpty {
                rawSnapshots = composite.objects.map {
                    extractor.extract($0)
                }
            }
            else {
                var validIDs: [ObjectID] = []
                for ref in references {
                    guard let object = composite.object(stringReference: ref) else {
                        throw ToolError.unknownObject(ref)
                    }
                    validIDs.append(object.objectID)
                }
                rawSnapshots = extractor.extractPruning(objects: validIDs, composite: composite)
            }

            let rawDesign = extractor.extractStub(session.design)
            rawDesign.snapshots = rawSnapshots
            
            let writer = JSONDesignWriter()
            if outputPath == "-" {
                let data: Data = writer.write(rawDesign)
                if let string = String(data: data, encoding: .utf8) {
                    print(string)
                }
            }
            else {
                let url = URL(filePath: outputPath)
                do {
                    try writer.write(rawDesign, toURL: url)
                }
                catch {
                    throw ToolError.unableToWrite(url, error)
                }
            }
        }
    }
}

