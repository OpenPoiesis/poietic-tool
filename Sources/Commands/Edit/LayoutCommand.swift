//
//  LayoutCommand.swift
//  
//
//  Created by Stefan Urbanek on 19/10/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore
import RealModule

enum LayoutType: String, CaseIterable, ExpressibleByArgument{
    case circle
    // case horizontal + option: distribute equally vs keep other coordinate
    // case vertical + option: distribute equally vs. keep other coordinate
    
//    case forceDirected
    
    var defaultValueDescription: String { "circle" }
    
    static var allValueStrings: [String] {
        LayoutType.allCases.map { "\($0)" }
    }
}


extension PoieticTool {
    struct Layout: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                abstract: "Lay out objects"
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @OptionGroup var options: EditOptions

        @Option
        var layout: LayoutType = .circle

        @Argument(help: "IDs of objects to be laid out. If not specified, then lay out all with position attribute or with DiagramBlock trait.")
        var references: [String] = []

        struct LayoutOutcome {
            let count: Int
            let edit: Output.CompositeEditResult
        }
        typealias Value = LayoutOutcome
        typealias MachineContent = Output.CompositeEditResult
        
        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            var objects: [ObjectDraft] = []
            if references.isEmpty {
                for object in draft.objects {
                    if object.attributes["position"] != nil
                        || object.type.hasTrait(DiagramDomain.Traits.DiagramBlock)
                    {
                        objects.append(draft.mutate(object.objectID))
                    }
                }
            }
            else {
                for ref in references {
                    guard let object = draft.object(stringReference: ref) else {
                        throw ToolError.unknownObject(ref)
                    }
                    objects.append(draft.mutate(object.objectID))
                }
            }
            
            guard objects.count > 0 else {
                let edit = Output.CompositeEditResult(draft: draft, newVersion: nil)
                return Outcome(value: LayoutOutcome(count: 0, edit: edit))
            }
            
            let center = Point(200.0, 200.0)
            let radius: Double = 200.0
            var angle: Double = 0.0
            
            let step: Double = (2 * Double.pi) / Double(objects.count)
            
            for obj in objects {
                let position = Point(center.x + radius * Double.cos(angle),
                                     center.y + radius * Double.sin(angle))
                obj.position = position
                angle += step
            }
            
            try session.save(appendHistory: options.appendHistory)

            let edit = Output.CompositeEditResult(draft: draft, newVersion: draft.id)
            return Outcome(value: LayoutOutcome(count: objects.count, edit: edit))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent {
            return outcome.value.edit
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            if outcome.value.count == 0 {
                return "No objects to lay out"
            }
            return "Laid out \(outcome.value.count) object\(outcome.value.count == 1 ? "" : "s")"
        }
    }
}
