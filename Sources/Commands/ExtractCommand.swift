//
//  ExtractCommand.swift
//  
//
//  Created by Stefan Urbanek on 14/08/2023.
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore
import PoieticFlows

extension PoieticTool {
    struct Extract: ParsableCommand {
        static let configuration
            = CommandConfiguration(abstract: "Extract a composite version or object selection as a design document")

        @OptionGroup var globalOptions: Options

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to extract from. Default: current main composite version.")
        var compositeReference: String?

        @Option(name: [.customLong("output"), .customShort("o")], help: "Output path. Default or '-' is standard output.")
        var outputPath: String = "-"

        @Argument(help: "Object IDs or names to extract. Default: all objects in the selected composite version.")
        var references: [String] = []

        mutating func run() throws {
            let session = try DesignSession(location: globalOptions.designLocation)
            let composite = try session.setVersion(compositeReference)

            let extractor = DesignExtractor()
            let rawObjects: [RawObject]
            if references.isEmpty {
                rawObjects = composite.objects.map {
                    extractor.extract($0)
                }
            }
            else {
                var validIDs: [ObjectID] = []
                var seen: Set<ObjectID> = []
                for ref in references {
                    guard let object = composite.object(stringReference: ref) else {
                        throw ToolError.unknownObject(ref)
                    }
                    if seen.insert(object.objectID).inserted {
                        validIDs.append(object.objectID)
                    }
                }
                rawObjects = extractor.extractPruning(objects: validIDs, composite: composite)
            }

            let stub = extractor.extractStub(session.design)
            let rawDesign = RawDesign(
                metamodelName: stub.metamodelName,
                metamodelVersion: stub.metamodelVersion,
                objects: rawObjects
            )
            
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

