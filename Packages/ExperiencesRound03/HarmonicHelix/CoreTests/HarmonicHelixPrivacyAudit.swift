// HarmonicHelixPrivacyAudit — feature R03-G01-08 (FR-R03G0108-010; SC-R03G0108-005; clarification 5; research D8;
// contracts/persistence.md). A pure source audit: the host test lists every Swift source of the game's Core, Scene and
// Experience folders and fails on any finding of `findings(source:)`; a seeded source string proves the audit fails.
// Comments are stripped first by a small state machine that respects string literals (plain, multi-line and raw), so a
// forbidden word in a comment is ignored while one in a string literal is found. Imports are matched on `import X`
// lines, with attributes (`@preconcurrency`, `@testable`), access modifiers and import kinds (`import struct X.Y`).
// Tokens are matched as substrings of the stripped line. This file is scanned too, so the forbidden words are built
// by concatenation and never appear verbatim outside comments. No clock, no random source.
// Since 2026-12-03 the audit lives in the test target, not the Core: the app links the Core since X-R03-G01, and a
// Release build folds the concatenations into whole literals, so the shipped binary carried the denylist's words
// and the app's own tracking scan (`scripts/check_no_tracking.py`, UA-F11) failed on them.
import Foundation

/// The game's privacy audit: forbidden imports and tokens in its Swift sources (clarification 5).
public enum HelixPrivacyAudit {
    /// The modules the game may not import: Network, StoreKit, AdSupport, AppTrackingTransparency, CoreLocation,
    /// WebKit, CFNetwork, GameKit, AuthenticationServices.
    public static let forbiddenImports: [String] = [
        "Net" + "work", "Store" + "Kit", "Ad" + "Support", "AppTracking" + "Transparency", "Core" + "Location",
        "Web" + "Kit", "CF" + "Network", "Game" + "Kit", "Authentication" + "Services",
    ]

    /// The tokens the game's sources may not contain: URLSession, URLRequest, NWConnection, identifierForVendor,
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
