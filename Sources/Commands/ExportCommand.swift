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
            = CommandConfiguration(abstract: "Export current composite version or a collection of objects")

        @OptionGroup var globalOptions: Options

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID to export. Default: current main composite version.")
        var compositeReference: String?

        @Option(name: [.customLong("output"), .customShort("o")], help: "Output path. Default or '-' is standard output.")
        var outputPath: String = "-"

        @Argument(help: "List of references of objects to be exported. Default: all objects in a composite version.")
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
                for ref in references {
                    guard let object = composite.object(stringReference: ref) else {
                        throw ToolError.unknownObject(ref)
                    }
                    validIDs.append(object.objectID)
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

