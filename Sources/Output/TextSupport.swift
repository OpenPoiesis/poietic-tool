//
//  TextSupport.swift
//  poietic
//
//  Created by Stefan Urbanek on 07/11/2025.
//

import Foundation

extension String {
    func padded(toWidth width: Int, padding: Character = " ") -> String {
        let suffix = String(repeating: padding, count: max(0, width - self.count))
        return self + suffix
    }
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
