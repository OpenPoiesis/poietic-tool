//
//  InfoCommand.swift
//
//
//  Created by Stefan Urbanek on 30/06/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import PoieticFlows


// TODO: Reuse this in any key-value results, including `show` (prototyping here)
// NOTE: We do not want to have this nested (enum with nested section+item cases), reasonably flat
struct TextOutline: Encodable {
    struct Section: Encodable {
        let title: String
        let items: [Item]
    }
    struct Item: Encodable {
        let title: String // Should be title? or heading?
        let value: String
    }
    let sections: [Section]
    
    // Not sure if this belongs here, but let us put it here for now to reduce noise
    func maxItemNameWidth() -> Int {
        var width = 0
        for section in sections {
            for item in section.items {
                width = max(width, item.title.count)
            }
        }
        return width
    }
}


extension PoieticTool {
    struct Info: StructuredOutputCommand {
        static let configuration
            = CommandConfiguration(abstract: "Get information about the design")

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            return outputOptions.jsonResponse ? .json : .text
        }

        @Option(name: [.customLong("composite")], help: "Composite or composite version ID. Default: current main composite version.")
        var compositeReference: String?

        struct Payload: Encodable, OutputTextPresentable {
            let outline: TextOutline

            var outputText: String {
                var text: String = ""
                let width = outline.maxItemNameWidth()
                for section in outline.sections {
                    text += "\n" + section.title + "\n\n"
                    for item in section.items {
                        text += item.title.padded(toWidth: width) + ": " + item.value + "\n"
                    }
                }
                return text
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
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
            
            var designItems: [TextOutline.Item] = []

            designItems.append(.init(title: "Location", value: session.locationString))
            if let info = composite?.filter(type: BasicDomain.Types.DesignInfo).first {
                if let text = try info["title"]?.stringValue() {
                    designItems.append(.init(title: "Title", value: text))
                }
                if let text = try info["author"]?.stringValue() {
                    designItems.append(.init(title: "Author", value: text))
                }
                if let text = try info["license"]?.stringValue() {
                    designItems.append(.init(title: "License", value: text))
                }
            }
            let design = session.design
            let history = design.history
            let historyPointCount = history.undoPoints.count
                + (history.headID == nil ? 0 : 1)
                + history.redoPoints.count


            var sections: [TextOutline.Section] = []
            var overview: [TextOutline.Item] = []

            
            sections.append(.init(title: "Design", items: designItems))

            overview += [
                .init(title: "Object versions", value: "\(session.design.objectVersions.count)"),
                .init(title: "Composites", value: "\(session.design.composites.count)"),
                .init(title: "Main composite", value: design.mainCompositeID.map { "\($0)" } ?? "(not set)"),
                .init(title: "Composite versions", value: "\(session.design.compositeVersions.count)"),
                .init(title: "History points", value: "\(historyPointCount)"),
                .init(title: "Undoable points", value: "\(history.undoPoints.count)"),
                .init(title: "Redoable points", value: "\(history.redoPoints.count)"),
            ]

            if !design.roots.isEmpty {
                let roots = design.roots.map { (name: $0, id: $1.compositeID) }
                    .sorted { lhs, rhs in lhs.name < rhs.name
                        
                    }
                let text = roots.map { name, id in "\(name):\(id)" }.joined(separator: " ")
                overview.append(.init(title: "Roots", value: text))
            }

            sections.append(.init(title:"Overview", items: overview))

            if let composite {
                var compositeInfo: [TextOutline.Item] = []

                let unstructuredCount = composite.filter { $0.topology.type == .unstructured }.count
                compositeInfo += [
                    .init(title: "Composite", value: "\(composite.compositeID)"),
                    .init(title: "Version", value: "\(composite.id)"),
                    .init(title: "All objects", value: "\(composite.objects.count)"),
                    .init(title: "Nodes", value: "\(composite.nodeKeys)"),
                    .init(title: "Edges", value: "\(composite.edgeKeys)"),
                    .init(title: "Unstructured", value: "\(unstructuredCount)"),
                ]
                sections.append(.init(title:"Composite", items: compositeInfo))

                if let obj = composite.first(trait: StockFlowDomain.Traits.StockFlowSimulationSettings) {
                    var simInfo: [TextOutline.Item] = []

                    let params = SimulationTimeSettings(fromObject: obj)
                    simInfo += [
                        .init(title: "Start time", value: "\(params.startTime)"),
                        .init(title: "Final time", value: "\(params.finalTime)"),
                        .init(title: "Time step", value: "\(params.timeStep)"),
                    ]
                    sections.append(.init(title:"Simulation", items: simInfo))
                }
            }
            
            return Output.Result(
                kind: .designInfo,
                content: Payload(outline: TextOutline(sections: sections))
            )

        }
    }
}
