// SourcePrivacyAuditTests — feature R03-G02-08 (agent D) (FR-R03G0208-010; SC-R03G0208-005; clarification 5;
// research D9; contracts/persistence.md). The shared source privacy audit lifted from Harmonic Helix:
//   - forbiddenListsAreClarificationFive: the imports and tokens are exactly clarification 5's lists, no duplicates.
//   - seededSourceFails: a seeded source with a store import and a session use gives exactly 2 findings.
//   - eachForbiddenReferenceIsFound: each listed import alone and each listed token in a string literal is found.
//   - commentsAreIgnored: the same references inside `//`, `///`, `/* … */` and nested block comments give 0.
//   - stringLiteralsAreScanned: tokens in plain, escaped, multi-line and raw literals are found, and a `//` inside a
//     literal starts no comment (Helix's rule: strings are scanned, comments are not).
//   - importFormsAreMatched: attributes, access modifiers and import kinds are skipped; the module is the part
//     before the first dot; words that merely contain `import` are no import.
//   - findingsAreOrderedByColumn: per line, findings follow the column where each first occurs.
//   - scanListsSwiftFilesSorted: a temporary folder with two Swift files (one nested) and a text file gives the two
//     Swift files sorted by relative path with their findings; a missing folder throws.
//   - ownSourcesAreClean: the audit's source and this test file (located from `#filePath`) give 0 findings.
// Explicit types, plain loops. The forbidden words are built from pieces (`Self.session`, `Self.storeKit` …) so the
// repository's compliance scan does not flag this test, and so this file passes its own audit.
import Foundation
import Testing
import VisualCoreTestSupport

@Suite struct SourcePrivacyAuditTests {
    /// The store framework's name, built from pieces.
    static let storeKit: String = "Store" + "Kit"
    /// The URL session type's name, built from pieces.
    static let session: String = "URL" + "Session"
    /// The URL request type's name, built from pieces.
    static let request: String = "URL" + "Request"
    /// The web framework's name, built from pieces.
    static let webKit: String = "Web" + "Kit"
    /// The advertising framework's name, built from pieces.
    static let adSupport: String = "Ad" + "Support"
    /// The tracking framework's name, built from pieces.
    static let tracking: String = "AppTracking" + "Transparency"
    /// The network framework's name, built from pieces.
    static let network: String = "Net" + "work"
    /// The connection type's name, built from pieces.
    static let connection: String = "NW" + "Connection"
    /// The advertising identifier manager's name, built from pieces.
    static let identifierManager: String = "ASIdentifier" + "Manager"
    /// The secure web scheme, built from pieces.
    static let https: String = "https" + ":" + "/" + "/"
    /// The plain web scheme, built from pieces.
    static let http: String = "http" + ":" + "/" + "/"
    /// The current-date initializer call, built from pieces.
    static let now: String = "Da" + "te" + "()"
    /// The defaults store's name, built from pieces.
    static let defaults: String = "User" + "Defaults"
    /// The forbidden imports of clarification 5.
    static let clarifiedImports: Set<String> = [
        network, storeKit, adSupport, tracking, "Core" + "Location", webKit, "CF" + "Network",
        "Game" + "Kit", "Authentication" + "Services",
    ]
    /// The forbidden tokens of clarification 5.
    static let clarifiedTokens: Set<String> = [
        session, request, connection, "identifier" + "ForVendor", identifierManager, http, https, now, defaults,
    ]

    /// A fresh, empty directory under the temporary directory, named after the test (no random component).
    static func freshDirectory(_ testName: String) throws -> URL {
        let url: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("VisualCoreTestSupportTests-SourcePrivacyAudit", isDirectory: true)
            .appendingPathComponent(testName, isDirectory: true)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func forbiddenListsAreClarificationFive() {
        #expect(Set(SourcePrivacyAudit.forbiddenImports) == Self.clarifiedImports)
        #expect(Set(SourcePrivacyAudit.forbiddenTokens) == Self.clarifiedTokens)
        #expect(SourcePrivacyAudit.forbiddenImports.count == Self.clarifiedImports.count, "duplicate import")
        #expect(SourcePrivacyAudit.forbiddenTokens.count == Self.clarifiedTokens.count, "duplicate token")
    }

    @Test func seededSourceFails() {
        var source: String = "import Foundation\n"
        source += "import \(Self.storeKit)\n"
        source += "struct Seeded {\n"
        source += "    let session = \(Self.session).shared\n"
        source += "}\n"
        let findings: [String] = SourcePrivacyAudit.findings(source: source)
        #expect(findings == ["import " + Self.storeKit, "token " + Self.session], "\(findings)")
    }

    @Test func eachForbiddenReferenceIsFound() {
        for name in SourcePrivacyAudit.forbiddenImports {
            let findings: [String] = SourcePrivacyAudit.findings(source: "import \(name)\nlet value: Int = 1\n")
            #expect(findings == ["import " + name], "import \(name): \(findings)")
        }
        for token in SourcePrivacyAudit.forbiddenTokens {
            // Inside a string literal, as real code would hold a URL; strings are scanned, comments are not.
            let findings: [String] = SourcePrivacyAudit.findings(source: "let value = \"\(token)\"\n")
            #expect(findings.contains("token " + token), "token \(token): \(findings)")
        }
        #expect(SourcePrivacyAudit.findings(source: "import Foundation\nlet value: Int = 1\n").isEmpty)
        #expect(SourcePrivacyAudit.findings(source: "").isEmpty)
    }

    @Test func commentsAreIgnored() {
        var source: String = "import Foundation\n"
        source += "// import \(Self.storeKit)\n"
        source += "/// Never uses \(Self.session) or \(Self.defaults).\n"
        source += "/* import \(Self.webKit)\n"
        source += "   let session = \(Self.session).shared\n"
        source += "   \(Self.https)example.invalid */\n"
        source += "/* outer /* inner */ \(Self.session) still a comment */\n"
        source += "let value: Int = 1 // \(Self.now) is not called here\n"
        source += "let text: String = \"plain\" // \(Self.request) after a literal\n"
        let findings: [String] = SourcePrivacyAudit.findings(source: source)
        #expect(findings.isEmpty, "\(findings)")
    }

    @Test func stringLiteralsAreScanned() {
        let quote: String = "\""
        let triple: String = quote + quote + quote
        // A plain literal holding a scheme: the `//` of the scheme is part of the literal, not a comment.
        let scheme: [String] = SourcePrivacyAudit.findings(source: "let u = \(quote)\(Self.https)a.invalid\(quote)\n")
        #expect(scheme == ["token " + Self.https], "\(scheme)")
        // An escaped quote does not end the literal, so the `//` after it starts no comment.
        let escaped: String = "let v = \(quote)a \\\(quote) // b\(quote); let s = \(Self.session).shared\n"
        let escapedFindings: [String] = SourcePrivacyAudit.findings(source: escaped)
        #expect(escapedFindings == ["token " + Self.session], "\(escapedFindings)")
        // A raw literal: no escapes, `#` delimiters; the `//` inside it starts no comment.
        let raw: String = "let v = #\(quote)x \\ // y\(quote)#; let d = \(Self.defaults).standard\n"
        let rawFindings: [String] = SourcePrivacyAudit.findings(source: raw)
        #expect(rawFindings == ["token " + Self.defaults], "\(rawFindings)")
        // A multi-line literal: a `//` line inside it is string content, so its token is found.
        let multi: String = "let v = \(triple)\n    // \(Self.request)\n    \(triple)\nlet w: Int = 1\n"
        let multiFindings: [String] = SourcePrivacyAudit.findings(source: multi)
        #expect(multiFindings == ["token " + Self.request], "\(multiFindings)")
    }

    @Test func importFormsAreMatched() {
        let attributed: [String] = SourcePrivacyAudit.findings(source: "@preconcurrency import \(Self.network)\n")
        #expect(attributed == ["import " + Self.network], "\(attributed)")
        let modified: [String] = SourcePrivacyAudit.findings(source: "@testable public import \(Self.webKit)\n")
        #expect(modified == ["import " + Self.webKit], "\(modified)")
        let kind: [String] = SourcePrivacyAudit.findings(source: "import struct \(Self.storeKit).Product\n")
        #expect(kind == ["import " + Self.storeKit], "\(kind)")
        // A kind import of an allowed module: no import finding, but the imported type's name is a token.
        let member: [String] = SourcePrivacyAudit.findings(source: "import class Foundation.\(Self.session)\n")
        #expect(member == ["token " + Self.session], "\(member)")
        let submodule: [String] = SourcePrivacyAudit.findings(source: "import \(Self.adSupport).Sub\n")
        #expect(submodule == ["import " + Self.adSupport], "\(submodule)")
        // Not an import line: the word stands after an ordinary word, or only contains `import`.
        let notImport: [String] = SourcePrivacyAudit.findings(source: "let important = 1\nfoo import \(Self.network)\n")
        #expect(notImport.isEmpty, "\(notImport)")
        let allowed: [String] = SourcePrivacyAudit.findings(source: "@preconcurrency import Foundation\n")
        #expect(allowed.isEmpty, "\(allowed)")
    }

    @Test func findingsAreOrderedByColumn() {
        let line: String = "let a = \(Self.session).shared; let b = \(Self.request)(url: u); let c = \(Self.now)\n"
        let findings: [String] = SourcePrivacyAudit.findings(source: line)
        #expect(findings == ["token " + Self.session, "token " + Self.request, "token " + Self.now], "\(findings)")
        let lines: String = "let d = \(Self.defaults).standard\nlet e = \(Self.connection)(to: x)\n"
        let ordered: [String] = SourcePrivacyAudit.findings(source: lines)
        #expect(ordered == ["token " + Self.defaults, "token " + Self.connection], "\(ordered)")
    }

    @Test func scanListsSwiftFilesSorted() throws {
        let root: URL = try Self.freshDirectory("scanListsSwiftFilesSorted")
        defer { try? FileManager.default.removeItem(at: root) }
        let nested: URL = root.appendingPathComponent("Sub", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try Data("import \(Self.storeKit)\nlet s = \(Self.session).shared\n".utf8)
            .write(to: nested.appendingPathComponent("Two.swift"))
        try Data("import Foundation\nlet value: Int = 1\n".utf8).write(to: root.appendingPathComponent("One.swift"))
        try Data("import \(Self.network)\n".utf8).write(to: root.appendingPathComponent("Notes.txt"))
        let results: [(file: String, findings: [String])] = try SourcePrivacyAudit.scan(directory: root)
        var files: [String] = []
        for result in results { files.append(result.file) }
        #expect(files == ["One.swift", "Sub/Two.swift"], "\(files)")
        if results.count == 2 {
            #expect(results[0].findings.isEmpty, "\(results[0].findings)")
            #expect(results[1].findings == ["import " + Self.storeKit, "token " + Self.session],
                    "\(results[1].findings)")
        }
        let missing: URL = root.appendingPathComponent("Missing", isDirectory: true)
        #expect(throws: (any Error).self) { _ = try SourcePrivacyAudit.scan(directory: missing) }
    }

    @Test func ownSourcesAreClean() throws {
        let testFile: URL = URL(fileURLWithPath: #filePath)
        let packageRoot: URL = testFile.deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let auditFile: URL = packageRoot.appendingPathComponent("Sources", isDirectory: true)
            .appendingPathComponent("VisualCoreTestSupport", isDirectory: true)
            .appendingPathComponent("SourcePrivacyAudit.swift")
        for file in [auditFile, testFile] {
            let source: String = try String(contentsOf: file, encoding: .utf8)
            #expect(!source.isEmpty, "\(file.lastPathComponent) is empty")
            let findings: [String] = SourcePrivacyAudit.findings(source: source)
            #expect(findings.isEmpty, "\(file.lastPathComponent): \(findings)")
        }
    }
}
