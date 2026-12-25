//
//  ListFormulasCommand.swift
//  poietic
//

@preconcurrency import ArgumentParser
import Foundation
import PoieticCore

extension PoieticTool {
    struct ListFormulas: StructuredOutputCommand {
        static let configuration = CommandConfiguration(
            commandName: "formulas",
            abstract: "List object formulas in a composite version"
        )

        @OptionGroup var globalOptions: Options
        @OptionGroup var outputOptions: OutputOptions
        var outputMode: OutputMode {
            outputOptions.jsonResponse ? .json : .text
        }
        @OptionGroup var options: ListObjectOptions

        struct Payload: Encodable, OutputTextPresentable {
            struct Formula: Encodable {
                let object: Output.ObjectReference
                let formula: String
            }

            let formulas: [Formula]

            var outputText: String {
                formulas.map { formula in
                    let name = formula.object.name ?? "(unnamed)"
                    return "\(name) = \(formula.formula)"
                }.joined(separator: "\n")
            }
        }

        mutating func perform() throws -> Output.Result<Payload> {
            let session = try DesignSession(location: globalOptions.designLocation)
            let composite = try session.setVersion(options.compositeRef)
            let objects = try resolveListedObjects(
                in: composite,
                typeName: options.typeName,
                metamodel: session.design.metamodel
            )

            var formulas: [Payload.Formula] = []
            for object in objects {
                guard let rawFormula = object["formula"] else { continue }
                let formula = (try? rawFormula.stringValue()) ?? "(invalid formula representation)"
                formulas.append(Payload.Formula(
                    object: Output.ObjectReference(object),
                    formula: formula
                ))
            }

            formulas.sort { lhs, rhs in
                let leftName = (lhs.object.name ?? "").localizedLowercase
                let rightName = (rhs.object.name ?? "").localizedLowercase
                if leftName != rightName {
                    return leftName.lexicographicallyPrecedes(rightName)
                }
                return lhs.object.id.localizedStandardCompare(rhs.object.id) == .orderedAscending
            }

            return Output.Result(kind: .formulas, content: Payload(formulas: formulas))
        }
    }
}
