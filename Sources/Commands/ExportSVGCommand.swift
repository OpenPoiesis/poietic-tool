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

        @Option(name: [.customLong("pictograms")], help: "File with pictogram collection")
        var pictogramCollectionPath: String?

        typealias Value = Void

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            try validateOutputOptions(consumer: context.consumer)
            let outputPath = output ?? "-"

            let session = try DesignSession(location: options.designLocation)
            try session.setVersion(compositeRef)
            let world = session.world
            
            let pictograms: PictogramCollection
            if let path = pictogramCollectionPath {
                infoPrint("Loading pictograms from \(path)")
                pictograms = try loadPictograms(path: path)
            }
            else {
                pictograms = PictogramCollection()
            }
        
            // TODO: Move somewhere more appropriate
            let scaledPictos = pictograms.pictograms.map { $0.scaled(pictogramScale) }
            pictograms.pictograms = scaledPictos
            
            infoPrint("Exporting to: \(outputPath == "-" ? "standard output" : outputPath)")
            infoPrint("Creating diagram...")

            // 1. Configure the notation
            //
            let notation = Notation(
                pictograms: pictograms.pictograms,
                defaultPictogramName: "Unknown",
                connectorGlyphs: DefaultStockFlowConnectorGlyphs,
                defaultConnectorGlyphName: "default"
            )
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

            let artefacts: [Output.Artefact]
            if outputPath == "-" {
                artefacts = []
            }
            else {
                artefacts = [
                    Output.Artefact(identifier: "diagram",
                                    format: "svg",
                                    url: URL(fileURLWithPath: outputPath).absoluteString)
                ]
            }

            return Outcome(artefacts: artefacts)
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

func loadPictograms(path: String) throws -> PictogramCollection {
    let url = URL(fileURLWithPath: path)
    let data = try Data(contentsOf: url)
    let decoder = JSONDecoder()
    let collection = try decoder.decode(PictogramCollection.self, from: data)
    return collection
}
