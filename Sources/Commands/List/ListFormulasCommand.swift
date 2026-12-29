//
//  ListFormulasCommand.swift
//  poietic
//
//  Created by Stefan Urbanek on 25/12/2026.
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore

// TODO: Should we return just valid – string formulas? 'valid' is ambiguous word here (we do not care about syntax errors here).
extension PoieticTool {
    struct ListFormulas: ProjectedOutcomeCommand {
        static let configuration = CommandConfiguration(
            commandName: "formulas",
            abstract: "List object formulas in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        @OptionGroup var options: ListObjectOptions

        struct FormulaEntry {
            let object: ObjectVersion
            // Invalid formula representation stored as nil
            let formula: String?
        }
        typealias Value = [FormulaEntry]

        struct MachineContent: MachinePayload {
            struct Formula: Encodable {
                let object: Output.ObjectReference
                let formula: String
            }

            var kind: Output.ContentKind { .formulas }

            let formulas: [Formula]
        }

        mutating func perform(context: ExecutionContext) throws -> Outcome<Value> {
            let session = try context.openDesign(at: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try filteredObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            var formulas: [FormulaEntry] = []
            for object in objects {
                guard let rawFormula = object["formula"] else { continue }
                let formula = try? rawFormula.stringValue()
                formulas.append(FormulaEntry(object: object, formula: formula))
            }

            formulas = sortedByNameThenID(
                formulas,
                name: { $0.object.name },
                id: { $0.object.objectID.stringValue }
            )

            return Outcome(value: formulas)
        }

        func machineContent(for outcome: Outcome<Value>,
                            in context: ExecutionContext) -> MachineContent? {
            let formulas = outcome.value.map {
                MachineContent.Formula(
                    object: Output.ObjectReference($0.object),
                    formula: $0.formula ?? "(invalid formula representation)"
                )
            }
            return MachineContent(formulas: formulas)
        }

        // DECISION: CustomReport preserves the old "name = formula" lines.
        func humanReport(for outcome: Outcome<Value>,
                         in context: ExecutionContext) -> any HumanReport {
            return FormattedList(collection: outcome.value) {
                    let name = $0.object.name ?? "(unnamed)"
                    let formula = $0.formula ?? "(invalid formula representation)"
                    return "\(name) = \(formula)"
            }

        }
    }
}
