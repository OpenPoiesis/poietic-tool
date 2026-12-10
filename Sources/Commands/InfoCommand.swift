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

        @Option(name: [.customLong("plane")], help: "Plane ID or name. Default is current.")
        var planeReference: String?

        mutating func run() throws {
            let session = try DesignSession(location: options.designLocation)
            let composite: CompositeVersion?
            if session.design.isEmpty {
                composite = nil
            }
            else {
                composite = try session.setVersion(planeReference)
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
            
            items += [
                (nil, nil),
                ("Total snapshots", "\(session.design.objectVersions.count)"),

                (nil, nil),
                ("Total planes", "\(session.design.versions.count)"),
                ("History planes", "\(session.design.versionHistory.count)"),
                ("Undoable planes", "\(session.design.undoList.count)"),
                ("Redoable planes", "\(session.design.redoList.count)"),
                ("Named planes", "\(session.design.namedComposites.count)"),
            ]
            
            if let composite {
                let unstructuredCount = composite.filter { $0.topology.type == .unstructured }.count
                items += [
                    (nil, nil),
                    ("Plane", "\(composite.id)"),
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
            else {
                items += [
                    (nil, nil),
                    ("Current plane", "no current plane"),
                ]
            }
            
            let formattedItems = formatLabelledList(items)
            
            for item in formattedItems {
                print(item)
            }
            
        }
    }
}
