//
//  SetAttributeCommand.swift
//  
//
//  Created by Stefan Urbanek on 04/07/2023.
//

@preconcurrency import ArgumentParser
import PoieticCore

// TODO: Add import from CSV for multiple attributes and objects
// TODO: Add import from JSON for multiple attributes and objects

extension PoieticTool {
    struct SetAttributes: ProjectedOutcomeCommand {
        static let configuration
            = CommandConfiguration(
                commandName: "set",
                abstract: "Set value of one or more attributes of an object.",
                //  ^--------|---------|---------|---------|---------|---------|---------|---------$
                discussion: """
                    Sets attributes of an object specified by its name or ID. The attributes are
                    listed in form: attribute=value.
                    
                    Examples:
                    
                    poietic edit set fish formula=1000 color=azure
                    poietic edit set fish_birth_rate formula="coeficient * fish"
                    poietic edit set shark position="[100,150]"
                    """
            )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions

        @OptionGroup var options: EditOptions

        @Argument(help: "ID of an object to be modified")
        var reference: String

        @Argument(help: "Attributes to set in form: attribute=value")
        var assignments: [String]

        struct AttributesOutcome {
            let objectID: ObjectID
            let attributes: [String]
            let edit: Output.CompositeEditResult
        }
        typealias Value = AttributesOutcome
        typealias MachineContent = Output.CompositeEditResult

        mutating func validate() throws {
            guard !assignments.isEmpty else {
                throw ValidationError("At least one 'attribute=value' assignment is required")
            }
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let draft = try session.createDraft(deriving: options.deriveRef)

            guard let object = draft.object(stringReference: reference) else {
                throw ToolError.unknownObject(reference)
            }

            let mutableObject = draft.mutate(object.objectID)

            var names: [String] = []
            
            for item in assignments {
                guard let split = parseValueAssignment(item) else {
                    throw ToolError.invalidAttributeAssignment(item)
                }

                let (name, stringValue) = split

                names.append(name)
                try setAttributeFromString(object: mutableObject,
                                           attribute: name,
                                           string: stringValue)
            }

            try session.save(appendHistory: options.appendHistory)

            let edit = Output.CompositeEditResult(draft: draft, newVersion: draft.id)
            return Outcome(value: AttributesOutcome(objectID: object.objectID,
                                                    attributes: names,
                                                    edit: edit))
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent {
            return outcome.value.edit
        }

        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            "Attributes set in object \(outcome.value.objectID.stringValue): \(outcome.value.attributes.joined(separator: ", "))"
        }
    }
}
