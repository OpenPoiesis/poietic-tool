//
//  AlignCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import RealModule

// TODO: We need bounding box
// TODO: For bounding box, we need "VisualLanguage" metadata or something like that, related to Metamodel

enum AlignmentMode: String, CaseIterable, ExpressibleByArgument {
    case alignLeft = "left"
    case alignCenterHorizontal = "center-horizontal" // center-horizontal
    case alignRight = "right"

    case alignTop = "top"
    case alignCenterVertical = "center-vertical" // center-vertical
    case alignBottom = "bottom"

    case offsetHorizontal = "offset-horizontal"
    case offsetVertical = "offset-vertical"
    
    case spreadHorizontal = "spread-horizontal"
    case spreadVertical = "spread-vertical"
    
    var defaultValueDescription: String { "left" }
    
    static var allValueStrings: [String] {
        AlignmentMode.allCases.map { "\($0.rawValue)" }
    }
}

extension PoieticTool {
    struct Align: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Align objects on canvas"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @OptionGroup var options: EditOptions

        @Argument(help: "Alignment mode")
        var mode: AlignmentMode

        @Option(help: "Spacing between objects")
        var spacing: Double = 10

        @Argument(help: "Objects to be aligned")
        var references: [String]

        struct AlignOutcome {
            let count: Int
            let edit: Output.CompositeEditResult
        }
        typealias Value = AlignOutcome
        typealias MachineContent = Output.CompositeEditResult
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            var objects: [ObjectDraft] = []
            
            for ref in references {
                guard let object = draft.object(stringReference: ref) else {
                    throw ToolError.unknownObject(ref)
                }
                objects.append(draft.mutate(object.objectID))
            }

            align(objects: objects, mode: mode, spacing: spacing)

            try session.save(appendHistory: options.appendHistory)

            let count = objects.filter { $0.position != nil }.count
            let edit = Output.CompositeEditResult(draft: draft, newVersion: draft.id)
            return Outcome(value: AlignOutcome(count: count, edit: edit))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent {
            return outcome.value.edit
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            if outcome.value.count == 0 {
                return "No objects to align"
            }
            return "Aligned \(outcome.value.count) object\(outcome.value.count == 1 ? "" : "s")"
        }
    }
}

func align(objects: [ObjectDraft], mode: AlignmentMode, spacing: Double) {
    let items: [(ObjectDraft, Point)] = objects.compactMap {
        if let position = $0.position {
            ($0, position)
        }
        else {
            nil
        }
    }
    guard let referenceTuple = items.first else {
        // Nothing to align
        return
    }
    let reference = referenceTuple.1
    
    // TODO: Implement top, bottom, left and right once we have bounding box
    switch mode {
    case .alignCenterHorizontal, .alignTop, .alignBottom:
        for (object, current) in items {
            object.position = Point(x:current.x, y:reference.y)
        }
    case .alignCenterVertical, .alignLeft, .alignRight:
        for (object, current) in items {
            object.position = Point(x:reference.x, y:current.y)
        }
    case .offsetHorizontal:
        // TODO: Spacing requires bounding box
        var x = reference.x
        
        for (object, current) in items {
            object.position = Point(x:x, y:current.y)
            x += spacing
        }
    case .offsetVertical:
        // TODO: Spacing requires bounding box
        var y = reference.y
        
        for (object, current) in items {
            object.position = Point(x: current.x, y: y)
            y += spacing
        }
    case .spreadHorizontal:
        let last = items.last!
        let spacing = last.1.x - reference.x
        var x = reference.x
        
        for (object, current) in items {
            object.position = Point(x:x, y:current.y)
            x += spacing
        }

    case .spreadVertical:
        let last = items.last!
        let spacing = last.1.y - reference.y
        var y = reference.y
        
        for (object, current) in items {
            object.position = Point(x:current.x, y:y)
            y += spacing
        }
    }
}
