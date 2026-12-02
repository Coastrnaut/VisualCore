// WitnessFiles.swift — checks or rewrites stored level witness files (feature R03-F07 T-R03F07-009; FR-R03F07-005).
// Test-only (rule R5). Files are named 001.witness.json … NNN.witness.json and compared byte for byte.
import Foundation

/// One difference between a directory of stored witness files and the expected witnesses.
public struct WitnessFileDifference: Sendable, Equatable {
    /// How a stored file differs from the expected set.
    public enum Kind: String, Sendable {
        /// The expected file does not exist.
        case missing
        /// The file exists but its bytes differ from the expected witness.
        case different
        /// A `*.witness.json` file exists that is not in the expected set.
        case extra
    }

    /// The file name inside the directory, for example `001.witness.json`.
    public let name: String
    /// The kind of difference.
    public let kind: Kind

    /// A difference for `name` of `kind`, so a game's tests can state the differences they expect. Cost: O(1).
    public init(name: String, kind: Kind) {
        self.name = name
        self.kind = kind
    }
}

/// Compares, and on request rewrites, a directory of witness files.
public enum WitnessFiles {
    /// The suffix every witness file name ends with.
    static let suffix: String = ".witness.json"

    /// The file name of the witness at zero-based `index`: index 0 gives `001.witness.json`.
    public static func fileName(_ index: Int) -> String {
        return String(format: "%03d.witness.json", index + 1)
    }

    /// Compares the files in `directory` byte for byte with `witnesses` (witness `i` is stored as `fileName(i)`).
    ///
    /// Any other `*.witness.json` file in the directory is reported as `.extra`. A missing directory makes every
    /// witness `.missing`. Nothing is written unless `rewrite` is true; then the directory is created if needed,
    /// every missing or different file is written atomically and every extra file is removed.
    ///
    /// - Returns: The differences found before any rewrite, sorted by file name.
    /// - Throws: A file system error when the directory cannot be listed or a file cannot be read, written or removed.
    public static func check(directory: URL, witnesses: [Data], rewrite: Bool) throws -> [WitnessFileDifference] {
        let manager: FileManager = FileManager.default
        var isDirectory: ObjCBool = false
        let exists: Bool = manager.fileExists(atPath: directory.path, isDirectory: &isDirectory)
        var present: Set<String> = []
        if exists {
            let names: [String] = try manager.contentsOfDirectory(atPath: directory.path)
            for name in names where name.hasSuffix(suffix) {
                present.insert(name)
            }
        }

        var differences: [WitnessFileDifference] = []
        var expected: Set<String> = []
        for index in 0..<witnesses.count {
            let name: String = fileName(index)
            expected.insert(name)
            if !present.contains(name) {
                differences.append(WitnessFileDifference(name: name, kind: .missing))
                continue
            }
            let stored: Data = try Data(contentsOf: directory.appendingPathComponent(name))
            if stored != witnesses[index] {
                differences.append(WitnessFileDifference(name: name, kind: .different))
            }
        }
        for name in present where !expected.contains(name) {
            differences.append(WitnessFileDifference(name: name, kind: .extra))
        }
        differences.sort { (a: WitnessFileDifference, b: WitnessFileDifference) -> Bool in a.name < b.name }

        if rewrite && !differences.isEmpty {
            if !exists {
                try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            }
            var indexByName: [String: Int] = [:]
            for index in 0..<witnesses.count {
                indexByName[fileName(index)] = index
            }
            for difference in differences {
                let url: URL = directory.appendingPathComponent(difference.name)
                switch difference.kind {
                case .missing, .different:
                    if let index: Int = indexByName[difference.name] {
                        try witnesses[index].write(to: url, options: .atomic)
                    }
                case .extra:
                    try manager.removeItem(at: url)
                }
            }
        }
        return differences
    }
}
