//
//  TextOutput.swift
//  poietic
//
//  Created by Stefan Urbanek on 07/11/2025.
//

import PoieticCore
import Foundation

extension String {
    func padded(toWidth width: Int, padding: Character = " ") -> String {
        let suffix = String(repeating: padding, count: max(0, width - self.count))
        return self + suffix
    }
}

extension DesignMetricValue {
    var displayText: String {
        switch self {
        case .int(let value):
            return String(value)
        case .double(let value):
            return String(value)
        case .string(let value):
            return value
        case .id(let value):
            return value.stringValue
        case .idList(let values):
            return "[" + values.map { $0.stringValue }.joined(separator: ", ") + "]"
        case .idMap(let values):
            return values.keys.sorted().map { key in
                "\(key):\(values[key]!.stringValue)"
            }.joined(separator: " ")
        }
    }
}

func formatLabelledList(_ items: [(String?, String?)],
                        separator: String = ": ",
                        minimumWidth: Int = 0) -> [String] {
    let maxWidth = items.map { $0.0?.count ?? 0 }.max() ?? 0
    let width = max(maxWidth, minimumWidth)

    var result: [String] = []
    
    for (label, value) in items {
        let item: String

        if let label {
            let padding = String(repeating: " ", count: width - label.count)
            if let value {
                item = "\(label)\(padding)\(separator)\(value)"
            }
            else {
                item = "\(label)"
            }
        }
        else {
            if let value {
                let padding = String(repeating: " ", count: width)
                item = "\(padding)\(value)"
            }
            else {
                item = ""
            }
        }
        
        result.append(item)
    }
    
    return result
}

/// Print a string to `stderr`.
func errorPrint(_ string: String) {
    if let data = (string + "\n").data(using: .utf8) {
        FileHandle.standardError.write(data)
    }
}

/// Print a status information message.
func infoPrint(_ string: String) {
    // Just forward it to stderr.
    errorPrint(string)
}

func printIssues(_ world: World) {
    guard let version = world.version else { return }
    printIssues(world.issues, version: version)
}
func printIssues(_ issues: [ObjectID:[Issue]], version: some CompositeContent) {
    errorPrint("DESIGN ISSUES:")
    for (objectID, objectIssues) in issues {
        printObjectIssues(objectID, issues: objectIssues, version: version)
    }
}

func printObjectIssues(_ objectID: ObjectID, issues: [Issue], version: some CompositeContent) {
    /*
     [1234] Stock (ProductionRate):
     error: Cycle detected in flow network
     warning: Unused stock - no incoming flows
     error: Initial value must be positive
     
     [2545] Flow (DrainRate) [1234 → 1235]:
     error: Negative flow rate not allowed
     warning: Flow rate exceeds capacity limits
     */
    guard let object = version[objectID] else { return }
    let identity = "[\(objectID)] \(object.type.name)"
    let name: String = object.name.map { " (\($0))" } ?? ""
    let topology: String
    
    switch object.topology {
    case .unstructured, .node:
        topology = ""
    case .edge(let origin, let target):
        topology = "[\(origin) → \(target)]"
    }
    
    errorPrint(identity + name + topology + ":")
    let indent = "    "
    
    for issue in issues {
        let severity = issue.severity.description
        let message = issue.message
        let line = severity + ": " + message
        errorPrint(indent + line)
    }
}
func printDesignIssues(_ issues: [Issue], version: some CompositeContent) {
    errorPrint("[design]")
    
    for issue in issues {
        let severity = issue.severity.description
        let message = issue.message
        let line = severity + ": " + message
        errorPrint("    " + line)
    }
}

func printValidationResult(_ result: CompositeValidationResult, in version: some CompositeContent) {
    printDesignIssues(result.violationsAsIssues(), version: version)
    printIssues(result.objectIssues(), version: version)
}

