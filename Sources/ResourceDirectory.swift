//
//  ResourceDirectory.swift
//  poietic
//
//  Created by Stefan Urbanek on 31/12/2026.
//

import Foundation

// Adapted from poietic-playground

struct ResourceError: Error, CustomStringConvertible {
    enum Kind {
        case notFound
        case unreadable(details: String)
    }

    let kind: Kind
    let path: String
    let root: URL?

    var description: String {
        let location = root?.path ?? "<no resource directory>"
        switch kind {
        case .notFound:
            return "Resource '\(path)' not found in `\(location)`"
        case .unreadable(details: let details):
            return "Unable to read resource '\(path)' from '\(location)': \(details)"
        }
    }
}

/// A directory with the tool's resources, currently pictogram notations.
///
/// ``find()`` accepts the first root that contains the sentinel file
/// specified in ``Sentinel`` (`notations/StockFlow-Standard.json`).
///
/// The roots are searched in this order:
///
/// 1. The directory named by the `POIETIC_RESOURCES` environment variable.
/// 2. The Swift Package Manager resource directory: `poietic_poietic.bundle`
///    (or `.resources` under the native build system) next to the executable.
/// 3. The platform data directory for `poietic`:
///    - macOS: `~/Library/Application Support/poietic`
///    - Linux: `poietic` inside the XDG data directories:
///      `XDG_DATA_HOME` (default `$HOME/.local/share`), then the entries of
///      `XDG_DATA_DIRS` (default `/usr/local/share:/usr/share`).
///
/// - Note: Windows support is not implemented yet.
struct ResourceDirectory {
    static let ResourcesEnvironmentKey = "POIETIC_RESOURCES"
    static let InstallDirectoryName = "poietic"

    /// Swift Package Manager resource directory name, without the suffix.
    ///
    /// The suffix follows the build system rather than the platform: the current
    /// one appends `.bundle` everywhere, while the native one appends `.resources`
    /// outside Apple platforms. Both are tried, so that neither can break the lookup.
    static let SwiftPMBundleName = "poietic_poietic"
    static let SwiftPMBundleSuffixes = [".bundle", ".resources"]

    /// A root is accepted only when it contains this file.
    static let Sentinel = "notations/StockFlow-Standard.json"

    
    // Known resources
    static let NotationExtension = "json"
    static let NotationsDirectory = "notations"
    static let DefaultNotationName = "StockFlow-Standard"
    
    let rootURL: URL

    /// The first resource root that is accepted, or `nil` when there is none.
    static func find() -> ResourceDirectory? {
        for root in candidateRoots() {
            if isResourceRoot(root) {
                return ResourceDirectory(rootURL: root)
            }
        }
        return nil
    }
    
    /// Resource roots to try, in order of precedence.
    ///
    static func candidateRoots() -> [URL] {
        var roots: [URL] = []

        if let url = locationFromEnvironmentOverride() {
            roots.append(url)
        }

        roots += locationsFromSwiftPM()
        roots += platformLocations()

        return roots
    }

    /// Whether the given location is a resource root, that is, whether it
    /// contains the sentinel file (see ``Sentinel``).
    static func isResourceRoot(_ location: URL) -> Bool {
        FileManager.default.fileExists(atPath: location.appending(path: Self.Sentinel).path)
    }

    func url(forPath path: String) -> URL? {
        let url = rootURL.appending(path: path)
        if FileManager.default.isReadableFile(atPath: url.absoluteURL.path)  {
            return url
        }
        else {
            return nil
        }
    }

    func url(forResource resource: String, extension ext: String? = nil, directory: String? = nil) -> URL? {
        var url = self.rootURL
        if let directory {
            url = url.appending(path: directory)
        }
        url = url.appending(path: resource)
        if let ext {
            url = url.appendingPathExtension(ext)
        }
        if FileManager.default.isReadableFile(atPath: url.absoluteURL.path) {
            return url
        }
        else {
            return nil
        }
    }

    func data(forPath path: String) throws (ResourceError) -> Data {
        guard let fileURL = url(forPath: path) else {
            throw ResourceError(kind: .notFound, path: path, root: rootURL)
        }
        do {
            return try Data(contentsOf: fileURL)
        }
        catch {
            let details = error.localizedDescription
            throw ResourceError(kind: .unreadable(details: details), path: path, root: rootURL)
        }
    }

    private static func locationFromEnvironmentOverride() -> URL? {
        guard let path = ProcessInfo.processInfo.environment[Self.ResourcesEnvironmentKey],
              !path.isEmpty
        else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    /// Resource roots created by Swift Package Manager, if any.
    ///
    /// `Bundle(path:)` accepts the flat resource directory as well as the bundle,
    /// and `resourceURL` is the directory containing the resources in both cases.
    private static func locationsFromSwiftPM() -> [URL] {
        // For a command line executable the bundle URL is the directory
        // containing the executable.
        let bases: [URL?] = [
            Bundle.main.resourceURL,
            Bundle.main.bundleURL,
        ]

        var locations: [URL] = []
        for base in bases {
            guard let base else { continue }

            for suffix in Self.SwiftPMBundleSuffixes {
                let directory = base.appending(path: Self.SwiftPMBundleName + suffix,
                                               directoryHint: .isDirectory)
                guard let bundle = Bundle(path: directory.path),
                      let root = bundle.resourceURL
                else { continue }
                locations.append(root)
            }
        }
        return locations
    }

    private static func platformLocations() -> [URL] {
#if os(macOS)
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory,
                                                     in: .userDomainMask).first
        else { return [] }
        return [support.appending(path: Self.InstallDirectoryName, directoryHint: .isDirectory)]
#elseif os(Linux)
        let environment = ProcessInfo.processInfo.environment
        return dataDirectories(in: environment).map {
            $0.appending(path: Self.InstallDirectoryName, directoryHint: .isDirectory)
        }
#elseif os(Windows)
        // TODO: Add and test Windows resource discovery, at least basic one.
        return []
#else
        return []
#endif
    }

    /// Base data directories, in the order they should be searched.
    ///
    /// Reads paths based on the XDG Base Directory specification:
    ///
    /// 1. `XDG_DATA_HOME` (default `$HOME/.local/share`)
    /// 2. The entries of `XDG_DATA_DIRS` (default `/usr/local/share` and `/usr/share`).
    ///
    /// Relative paths are ignored.
    static func dataDirectories(in environment: [String: String]) -> [URL] {
        var paths: [String] = []

        if let dataHome = environment["XDG_DATA_HOME"], !dataHome.isEmpty {
            paths.append(dataHome)
        }
        else if let home = environment["HOME"], !home.isEmpty {
            paths.append(home + "/.local/share")
        }

        if let dataDirs = environment["XDG_DATA_DIRS"], !dataDirs.isEmpty {
            paths.append(contentsOf: dataDirs.split(separator: ":").map(String.init))
        }
        else {
            paths.append(contentsOf: ["/usr/local/share", "/usr/share"])
        }

        return paths.filter { $0.hasPrefix("/") }
                    .map { URL(fileURLWithPath: $0, isDirectory: true) }
    }
}
