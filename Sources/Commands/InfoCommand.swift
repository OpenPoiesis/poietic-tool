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

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID. Default: current main composite version.")
        var compositeReference: String?

        mutating func run() throws {
            let session = try DesignSession(location: options.designLocation)
            let composite: CompositeVersion?
            if session.design.isEmpty {
                composite = nil
            }
            else if let compositeReference {
                composite = try session.setVersion(compositeReference)
            }
            else if let main = session.design.currentVersion {
                composite = main
            }
            else {
                composite = nil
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
            let history = design.history
            let historyPointCount = history.undoPoints.count
                + (history.headID == nil ? 0 : 1)
                + history.redoPoints.count

            items += [
                (nil, nil),
                ("Object versions", "\(session.design.objectVersions.count)"),

                (nil, nil),
                ("Composites", "\(session.design.composites.count)"),
                ("Main composite", design.mainCompositeID.map { "\($0)" } ?? "(not set)"),
                ("Composite versions", "\(session.design.compositeVersions.count)"),
                ("History points", "\(historyPointCount)"),
                ("Undoable points", "\(history.undoPoints.count)"),
                ("Redoable points", "\(history.redoPoints.count)"),
            ]

            if !design.roots.isEmpty {
                let roots = design.roots.map { (name: $0, id: $1.compositeID) }
                    .sorted { lhs, rhs in lhs.name < rhs.name
                        
                    }
                let text = roots.map { name, id in "\(name):\(id)" }.joined(separator: " ")
                items.append(("Roots", text))
            }
            
            if let composite {
                let unstructuredCount = composite.filter { $0.topology.type == .unstructured }.count
                items += [
                    (nil, nil),
                    ("Composite", "\(composite.compositeID)"),
                    ("Version", "\(composite.id)"),
                    ("All objects", "\(composite.objects.count)"),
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
