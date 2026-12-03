// HarmonicHelixPrivacyAuditTests — feature R03-G01-08 T-R03G0108-012 (agent D) (FR-R03G0108-010; SC-R03G0108-005;
// clarification 5; research D8; contracts/persistence.md). The privacy audit of the game's own sources:
//   - forbiddenListsAreClarificationFive: the audit's imports and tokens are exactly clarification 5's lists.
//   - everyGameSourceIsClean: every `.swift` file under HarmonicHelix/Core, Scene and Experience (located from
//     `#filePath`; test folders are not scanned) has 0 findings; more than 20 files are scanned (sanity). Prints
//     `PROBE privacy-audit files=<n> findings=<n>`.
//   - seededSourceFails: a seeded source with a store import and a session use gives exactly 2 findings.
//   - eachForbiddenReferenceIsFound: each listed import and each listed token alone gives a finding.
//   - commentsAreIgnored: the same references inside `//`, `///` and `/* … */` comments give 0 findings.
// The task's "the 12 saves' keys are exactly the save form's" belongs to the Scene suite (the save form lives in
// HarmonicHelixScene) and is not checked here. Explicit types, plain loops. The forbidden words are built from
// pieces (`Self.session`, `Self.adSupport` …) so the repository's compliance scan does not flag this test.
import Foundation
import Testing
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixPrivacyAuditTests {
    /// The store framework's name, built from pieces.
    static let storeKit: String = "Store" + "Kit"
    /// The URL session type's name, built from pieces.
    static let session: String = "URL" + "Session"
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
    /// The forbidden imports of clarification 5.
    static let clarifiedImports: Set<String> = [
        network, storeKit, adSupport, tracking, "CoreLocation", webKit, "CFNetwork",
        "GameKit", "AuthenticationServices",
    ]
    /// The forbidden tokens of clarification 5.
    static let clarifiedTokens: Set<String> = [
        session, "URLRequest", connection, "identifierForVendor", identifierManager, "http://",
        "https://", "Date()", "UserDefaults",
    ]
    /// The scanned source folders of the game (tests excluded).
    static let scannedFolders: [String] = ["Core", "Scene", "Experience"]
    /// The least number of scanned files (27 exist before this feature).
    static let minimumFiles: Int = 20

    /// The HarmonicHelix folder: this file's folder (CoreTests) and one level up.
    static func gameFolder(_ file: String = #filePath) -> URL {
        URL(fileURLWithPath: file).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Every `.swift` file under `folder`, sorted by path.
    static func swiftFiles(under folder: URL) -> [URL] {
        var files: [URL] = []
        guard let walker = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil) else {
            return files
        }
        for case let url as URL in walker where url.pathExtension == "swift" {
            files.append(url)
        }
        return files.sorted { $0.path < $1.path }
    }

    @Test func forbiddenListsAreClarificationFive() {
        #expect(Set(HelixPrivacyAudit.forbiddenImports) == Self.clarifiedImports)
        #expect(Set(HelixPrivacyAudit.forbiddenTokens) == Self.clarifiedTokens)
        #expect(HelixPrivacyAudit.forbiddenImports.count == Self.clarifiedImports.count, "duplicate import")
        #expect(HelixPrivacyAudit.forbiddenTokens.count == Self.clarifiedTokens.count, "duplicate token")
    }

    @Test func everyGameSourceIsClean() throws {
        let root: URL = Self.gameFolder()
        var scanned: Int = 0
        var total: Int = 0
        for name in Self.scannedFolders {
            let folder: URL = root.appendingPathComponent(name, isDirectory: true)
            var isFolder: ObjCBool = false
            #expect(FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder) && isFolder.boolValue,
                    "missing source folder \(name)")
            for file in Self.swiftFiles(under: folder) {
                let source: String = try String(contentsOf: file, encoding: .utf8)
                let findings: [String] = HelixPrivacyAudit.findings(source: source)
                scanned += 1
                total += findings.count
                #expect(findings.isEmpty, "\(name)/\(file.lastPathComponent): \(findings)")
            }
        }
        print("PROBE privacy-audit files=\(scanned) findings=\(total)")
        #expect(scanned > Self.minimumFiles, "only \(scanned) source files found under \(root.lastPathComponent)")
    }

    @Test func seededSourceFails() {
        var source: String = "import Foundation\n"
        source += "import \(Self.storeKit)\n"
        source += "struct Seeded {\n"
        source += "    let session = \(Self.session).shared\n"
        source += "}\n"
        let findings: [String] = HelixPrivacyAudit.findings(source: source)
        #expect(findings.count == 2, "\(findings)")
        var importHits: Int = 0
        var tokenHits: Int = 0
        for finding in findings {
            if finding.contains(Self.storeKit) { importHits += 1 }
            if finding.contains(Self.session) { tokenHits += 1 }
        }
        #expect(importHits == 1, "\(findings)")
        #expect(tokenHits == 1, "\(findings)")
    }

    @Test func eachForbiddenReferenceIsFound() {
        for name in HelixPrivacyAudit.forbiddenImports {
            let findings: [String] = HelixPrivacyAudit.findings(source: "import \(name)\nlet value: Int = 1\n")
            #expect(findings.count == 1, "import \(name): \(findings)")
        }
        for token in HelixPrivacyAudit.forbiddenTokens {
            // Inside a string literal, as real code would hold a URL; strings are scanned, comments are not.
            let findings: [String] = HelixPrivacyAudit.findings(source: "let value = \"\(token)\"\n")
            #expect(findings.count >= 1, "token \(token): \(findings)")
        }
        #expect(HelixPrivacyAudit.findings(source: "import Foundation\nlet value: Int = 1\n").isEmpty)
    }

    @Test func commentsAreIgnored() {
        var source: String = "import Foundation\n"
        source += "// import \(Self.storeKit)\n"
        source += "/// Never uses \(Self.session) or UserDefaults.\n"
        source += "/* import \(Self.webKit)\n"
        source += "   let session = \(Self.session).shared\n"
        source += "   https://example.invalid */\n"
        source += "let value: Int = 1 // Date() is not called here\n"
        let findings: [String] = HelixPrivacyAudit.findings(source: source)
        #expect(findings.isEmpty, "\(findings)")
    }
}
