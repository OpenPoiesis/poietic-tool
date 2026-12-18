//
//  InfoCommand.swift
//
//
//  Created by Stefan Urbanek on 30/06/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows

extension PoieticTool {
    struct Info: ParsableCommand {
        static let configuration
            = CommandConfiguration(abstract: "Get information about the design")
        @OptionGroup var options: Options

        @Option(name: [.customLong("plane")], help: "Version ID. Default is current.")
        var compositeReference: String?

        mutating func run() throws {
            let session = try DesignSession(location: options.designLocation)
            let composite: CompositeVersion?
            if session.design.isEmpty {
                composite = nil
            }
            else {
                composite = try session.setVersion(compositeReference)
            }
            
            var items: [(String?, String?)] = []
            
            items.append(("Design", session.locationString))

            if let info = composite?.filter(type: BasicDomain.Types.DesignInfo).first {
                if let text = try info["title"]?.stringValue() {
                    items.append(("Title", text))
                }
                if let text = try info["author"]?.stringValue() {
                    items.append(("Author", text))
                }
                if let text = try info["license"]?.stringValue() {
                    items.append(("License", text))
                }
            }
            let design = session.design
            
            items += [
                (nil, nil),
                ("Total snapshots", "\(session.design.objectVersions.count)"),

                (nil, nil),
                ("Total composites", "\(session.design.composites.count)"),
                ("Total composite versions", "\(session.design.compositeVersions.count)"),
                ("History points", "\(design.history.points.count)"),
                ("Undoable points", "\(design.history.undoPoints.count)"),
                ("Redoable points", "\(design.history.redoPoints.count)"),
                ("Main composite", design.mainCompositeID.map { "\($0)" } ?? "(not set)"),
            ]
            
            if let composite {
                let unstructuredCount = composite.filter { $0.topology.type == .unstructured }.count
                items += [
                    (nil, nil),
                    ("Composite", "\(composite.compositeID)"),
                    ("Version", "\(composite.id)"),
                    ("All snapshots", "\(composite.objects.count)"),
                    ("Nodes", "\(composite.nodeKeys)"),
                    ("Edges", "\(composite.edgeKeys)"),
                    ("Unstructured", "\(unstructuredCount)"),
                ]

                if let obj = composite.first(trait: StockFlowDomain.Traits.StockFlowSimulationSettings) {
                    let params = SimulationTimeSettings(fromObject: obj)
                    items += [
                        (nil, nil),
                        ("Time Settings", nil),
                        ("Start time", "\(params.startTime)"),
                        ("Final time", "\(params.finalTime)"),
                        ("Time step", "\(params.timeStep)"),
                    ]
                }
            }
            
            let formattedItems = formatLabelledList(items)
            
            for item in formattedItems {
                print(item)
            }
            
        }
    }
}
