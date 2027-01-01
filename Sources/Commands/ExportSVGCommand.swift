//
//  ExportSVGCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 01/08/2025.
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore
import PoieticFlows
import Diagramming

extension PoieticTool {
    struct ExportSVG: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Export design as a SVG diagram"
            )

        // TODO: Option for secondary label: formula, value
        // TODO: Option for simulation step (combine with `run` command)
        // TODO: Option for indicators (value, error)
        // TODO: Option for SVG style

        @OptionGroup var options: Options
        @OptionGroup var outputOptions: OutputOptions

        @Option(name: [.long, .customShort("o")],
                help: "Output path. Default or '-' is standard output.")
        var output: String?

        @Option(name: [.customLong("pictogram-scale")], help: "Scale of pictograms")
        var pictogramScale: Double = 0.5

        @Option(name: [.customLong("pictogram-line-width")], help: "Scale of pictograms")
        var pictogramLineWidth: Double = 1.0

        @Option(name: [.customLong("zoom")], help: "Zoom level in %")
        var zoom: Double = 100.0
        
        @Option(name: [.customLong("composite")], help: "Composite or composite version ID. Default: current main composite version.")
        var compositeRef: String?

        @Option(name: [.customLong("notation")], help: "Notation name or path to notation file")
        var notationReference: String?

        @Option(name: [.customLong("pictograms")], help: "File with pictogram collection [DEPRECATED]")
        var pictogramsReference: String?


        typealias Value = Void

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            try validateOutputOptions(consumer: context.consumer)
            let outputPath = output ?? "-"

            let session = try DesignSession(location: options.designLocation)
            try session.setVersion(compositeRef)
            let world = session.world
            
            let originalNotation = try loadNotation(notationReference ?? pictogramsReference)
            let notation = originalNotation.scaled(pictogramScale: pictogramScale)
            
            infoPrint("Exporting to: \(outputPath == "-" ? "standard output" : outputPath)")
            infoPrint("Creating diagram...")

            // 1. Configure the notation
            //
            world.setSingleton(notation)

            // 2. Update the world
            //
            try world.run(schedule: DiagramSchedule.self)
            
            // 3. Create Diagram
            //
            var svgStyle = SVGDiagramStyle.Default
            svgStyle.classes[.pictogram]?.strokeWidth = pictogramLineWidth
            
            let diagram = PresentationBuilder.createDiagramFromAll(world: world)

            // 4. Create presentation and update layout
            let builder = PresentationBuilder(world: world)
            
            let presentation = builder.createPresentation(diagram: diagram, camera: Camera(zoom: zoom / 100.0))
            presentation.setComponent(LayoutEnvironment(provider: svgStyle))
            try PresentationUpdateSystem.update(world)

            // Export
            let renderer = SVGDiagramRenderer(world: world)
            if outputPath == "-" {
                let image = renderer.render(presentation, style: svgStyle)
                print(SVGWriter.write(image))
            }
            else {
                do {
                    try renderer.render(presentation, style: svgStyle, to: outputPath)
                }
                catch {
                    throw ToolError.unableToWrite(URL(fileURLWithPath: outputPath), error)
                }
            }

            let artifacts: [Output.Artifact]
            if outputPath == "-" {
                artifacts = []
            }
            else {
                artifacts = [
                    Output.Artifact(identifier: "diagram",
                                    format: "svg",
                                    url: URL(fileURLWithPath: outputPath).absoluteString)
                ]
            }

            return Outcome(artifacts: artifacts)
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            guard let output, output != "-" else {
                return CustomReport { _ in }
            }
            return "Wrote SVG to \(output)"
        }

        private func validateOutputOptions(consumer: OutputConsumer) throws {
            guard consumer == .machine else { return }

            guard let output else {
                throw ToolError.invalidOption(
                    "output",
                    "--json requires --output <file>"
                )
            }
            guard output != "-" else {
                throw ToolError.invalidOption(
                    "output",
                    "Option --output - is not allowed with --json; specify a file"
                )
            }
        }
    }
}


/// Load notation from reference.
///
/// Reference can be:
///
/// - full path or URL to a notation file
/// - notation name within resources directory
///
func loadNotation(_ ref: String?) throws -> Notation {
    var url: URL?
    if let ref {
        let manager = FileManager()
        if manager.fileExists(atPath: ref) {
            url = URL(filePath: ref)
        }
        else if let dir = ResourceDirectory.find(),
                let found = dir.url(forResource: ref,
                                    extension: ResourceDirectory.NotationExtension,
                                    directory: ResourceDirectory.NotationsDirectory)
        {
            url = found
        }
        else {
            throw ToolError.resourceError(ResourceError(kind: .notFound,
                                                        path: ref,
                                                        root: nil))
        }
    }
    else if let dir = ResourceDirectory.find(),
            let found = dir.url(forResource: ResourceDirectory.DefaultNotationName,
                                extension: ResourceDirectory.NotationExtension,
                                directory: ResourceDirectory.NotationsDirectory)
    {
        url = found
    }
    else {
        url = nil
    }
    
    
    if let url {
        infoPrint("Loading notation from \(url.path())")
        let data: Data
        do {
            data = try Data(contentsOf: url)
        }
        catch {
            throw ToolError.resourceError(ResourceError(kind: .unreadable(details: error.localizedDescription),
                                                        path: url.path(),
                                                        root: nil))
        }
        let decoder = JSONDecoder()
        let collection = try decoder.decode(PictogramCollection.self, from: data)
        let notation = Notation(
            pictograms: collection.pictograms,
            defaultPictogramName: "Unknown",
            connectorGlyphs: DefaultStockFlowConnectorGlyphs,
            defaultConnectorGlyphName: "default"
        )
        return notation
    }
    else {
        infoPrint("Using built-in default notation (might not match desired output)")
        return Notation()
    }
}
