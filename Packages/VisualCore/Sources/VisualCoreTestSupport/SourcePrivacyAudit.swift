// SourcePrivacyAudit.swift — feature R03-G02-08 (FR-R03G0208-010; SC-R03G0208-005; clarification 5; research D9;
// contracts/persistence.md). The source privacy audit lifted from Harmonic Helix (R03-G01-08) so every game shares one
// denylist: Ripple Clockwork's audit uses it and `HelixPrivacyAudit` forwards to it with identical findings.
// Test-only (rule R5): VisualCoreTestSupport is never linked by the app, so the denylist never ships (a Release build
// folds the concatenations below into whole literals, which the app's tracking scan would flag).
// Comments are stripped first by a small state machine that respects string literals (plain, multi-line and raw), so a
// forbidden word in a comment is ignored while one in a string literal is found. Imports are matched on `import X`
// lines, with attributes (`@preconcurrency`, `@testable`), access modifiers and import kinds (`import struct X.Y`).
// Tokens are matched as substrings of the stripped line. This file is scanned too, so the forbidden words are built
// by concatenation and never appear verbatim outside comments. No clock, no random source.
import Foundation

/// A pure audit of Swift sources for forbidden imports and tokens (clarification 5): the games' privacy promise.
public enum SourcePrivacyAudit {
    /// The modules a game may not import: Network, StoreKit, AdSupport, AppTrackingTransparency, CoreLocation,
    /// WebKit, CFNetwork, GameKit, AuthenticationServices.
    public static let forbiddenImports: [String] = [
        "Net" + "work", "Store" + "Kit", "Ad" + "Support", "AppTracking" + "Transparency", "Core" + "Location",
        "Web" + "Kit", "CF" + "Network", "Game" + "Kit", "Authentication" + "Services",
    ]

    /// The tokens a game's sources may not contain: URLSession, URLRequest, NWConnection, identifierForVendor,
    /// ASIdentifierManager, the http and https schemes, the current-date initializer call and UserDefaults.
    public static let forbiddenTokens: [String] = [
        "URL" + "Session", "URL" + "Request", "NW" + "Connection", "identifier" + "ForVendor",
        "ASIdentifier" + "Manager", "http" + ":" + "/" + "/", "https" + ":" + "/" + "/", "Da" + "te" + "()",
        "User" + "Defaults",
    ]

    /// The findings in `source` after its comments are stripped, in source order: per line, at most one
    /// `import <Module>` for a forbidden import and one `token <Token>` per forbidden token present, ordered by the
    /// column where each first occurs (ties in list order). Empty when the source is clean. Deterministic;
    /// cost O(source length × tokens).
    public static func findings(source: String) -> [String] {
        let stripped: String = stripComments(source)
        var result: [String] = []
        for line in stripped.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let text: String = String(line)
            var hits: [(column: Int, order: Int, finding: String)] = []
            if let module = importedModule(text), forbiddenImports.contains(module),
               let range = text.range(of: "import") {
                hits.append((column: text.distance(from: text.startIndex, to: range.lowerBound), order: -1,
                             finding: "import " + module))
            }
            for (order, token) in forbiddenTokens.enumerated() {
                if let range = text.range(of: token) {
                    hits.append((column: text.distance(from: text.startIndex, to: range.lowerBound), order: order,
                                 finding: "token " + token))
                }
            }
            hits.sort { ($0.column, $0.order) < ($1.column, $1.order) }
            for hit in hits { result.append(hit.finding) }
        }
        return result
    }

    /// The findings of every `.swift` file under `directory`, recursively, as `(file, findings)` pairs sorted by the
    /// file's path relative to `directory` (components separated by `/`). Clean files are listed with no findings.
    /// Symbolic links to folders are not followed. Throws when `directory` cannot be listed or a file is not UTF-8.
    /// Deterministic; cost O(total source length × tokens).
    public static func scan(directory: URL) throws -> [(file: String, findings: [String])] {
        let manager: FileManager = FileManager.default
        let paths: [String] = try manager.subpathsOfDirectory(atPath: directory.path)
        var files: [String] = []
        for path in paths where path.hasSuffix(".swift") {
            var isFolder: ObjCBool = false
            let full: String = directory.appendingPathComponent(path).path
            if manager.fileExists(atPath: full, isDirectory: &isFolder) && !isFolder.boolValue {
                files.append(path)
            }
        }
        files.sort()
        var result: [(file: String, findings: [String])] = []
        for path in files {
            let source: String = try String(contentsOf: directory.appendingPathComponent(path), encoding: .utf8)
            result.append((file: path, findings: findings(source: source)))
        }
        return result
    }

    /// The module an import line names (the part before the first dot), or nil when `line` is no import. Leading
    /// attributes (`@…`) and access modifiers are skipped; an import kind (`struct`, `func`, …) is skipped too.
    static func importedModule(_ line: String) -> String? {
        let modifiers: Set<String> = ["public", "internal", "package", "fileprivate", "private", "open"]
        let kinds: Set<String> = ["struct", "class", "enum", "protocol", "typealias", "func", "let", "var", "actor"]
        let words: [String] = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard let position = words.firstIndex(of: "import") else { return nil }
        for word in words[..<position] where !word.hasPrefix("@") && !modifiers.contains(word) {
            return nil
        }
        var next: Int = position + 1
        if next < words.count && kinds.contains(words[next]) { next += 1 }
        guard next < words.count else { return nil }
        let path: String = words[next]
        guard let module = path.split(separator: ".").first else { return nil }
        return String(module)
    }

    /// `source` with every line comment and (nested) block comment removed; the newlines inside block comments are
    /// kept so line numbers do not change. String literals are copied unchanged: plain ones with backslash escapes,
    /// multi-line ones (three quotes) and raw ones (`#` delimiters, no escapes). Cost O(source length).
    static func stripComments(_ source: String) -> String {
        let characters: [Character] = Array(source)
        let quote: Character = "\""
        let slash: Character = "/"
        let star: Character = "*"
        let hash: Character = "#"
        let backslash: Character = "\\"
        var output: String = ""
        var index: Int = 0

        /// Whether `count` copies of `character` start at `start`.
        func run(of character: Character, count: Int, at start: Int) -> Bool {
            guard count > 0 else { return true }
            guard start + count <= characters.count else { return false }
            for offset in 0..<count where characters[start + offset] != character { return false }
            return true
        }

        while index < characters.count {
            let character: Character = characters[index]
            let next: Character? = index + 1 < characters.count ? characters[index + 1] : nil
            if character == slash && next == slash {
                while index < characters.count && !characters[index].isNewline { index += 1 }
                continue
            }
            if character == slash && next == star {
                var depth: Int = 1
                index += 2
                while index < characters.count && depth > 0 {
                    let inner: Character = characters[index]
                    let after: Character? = index + 1 < characters.count ? characters[index + 1] : nil
                    if inner == slash && after == star {
                        depth += 1
                        index += 2
                    } else if inner == star && after == slash {
                        depth -= 1
                        index += 2
                    } else {
                        if inner.isNewline { output.append(inner) }
                        index += 1
                    }
                }
                output.append(" ")
                continue
            }
            var hashes: Int = 0
            while run(of: hash, count: hashes + 1, at: index) { hashes += 1 }
            guard index + hashes < characters.count, characters[index + hashes] == quote else {
                output.append(character)
                index += 1
                continue
            }
            // A string literal: copy the opening delimiter, then the body up to the matching closing delimiter.
            let multiLine: Bool = run(of: quote, count: 3, at: index + hashes)
            let quotes: Int = multiLine ? 3 : 1
            let opening: Int = hashes + quotes
            for offset in 0..<opening { output.append(characters[index + offset]) }
            index += opening
            while index < characters.count {
                let inner: Character = characters[index]
                if hashes == 0 && inner == backslash && index + 1 < characters.count {
                    output.append(inner)
                    output.append(characters[index + 1])
                    index += 2
                    continue
                }
                if run(of: quote, count: quotes, at: index) && run(of: hash, count: hashes, at: index + quotes) {
                    for offset in 0..<(quotes + hashes) { output.append(characters[index + offset]) }
                    index += quotes + hashes
                    break
                }
                if !multiLine && inner.isNewline { break }
                output.append(inner)
                index += 1
            }
        }
        return output
    }
}
