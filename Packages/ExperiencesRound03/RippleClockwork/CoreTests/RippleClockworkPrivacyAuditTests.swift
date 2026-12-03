// RippleClockworkPrivacyAuditTests — feature R03-G02-08 T-R03G0208-020 (agent H) (FR-R03G0208-010; SC-R03G0208-005;
// clarification 5; research D9; contracts/persistence.md). The privacy audit of the game's own sources through the
// shared `SourcePrivacyAudit` (VisualCoreTestSupport; Ripple keeps no copy of the list):
//   - everyGameSourceIsClean: every `.swift` file under RippleClockwork/Core, Scene and Experience (located from
//     `#filePath`; test folders are not scanned) has 0 findings; more than 25 files are scanned (sanity). Prints
//     `PROBE privacy-audit files=<n> findings=<m>`.
//   - seededSourceFails: a seeded source with a store import and a session use gives exactly 2 findings, one each.
//   - testFoldersAreNotScanned: the scanned folders do not include this file.
// The task's "the save fixtures' keys are exactly the save form's" belongs to the Scene suite (the save form and its
// fixtures live in RippleClockworkScene) and is not checked here. Explicit types, plain loops. The forbidden words are
// built from pieces (`Self.storeKit`, `Self.session`) so the repository's compliance scan does not flag this test.
import Foundation
import Testing
import VisualCoreTestSupport
@testable import RippleClockworkCore

@Suite struct RippleClockworkPrivacyAuditTests {
    /// The store framework's name, built from pieces.
    static let storeKit: String = "Store" + "Kit"
    /// The URL session type's name, built from pieces.
    static let session: String = "URL" + "Session"
    /// The scanned source folders of the game (tests excluded).
    static let scannedFolders: [String] = ["Core", "Scene", "Experience"]
    /// The least number of scanned files (Core 12, Scene 10 and Experience 5 exist with this feature's first source).
    static let minimumFiles: Int = 25

    /// The RippleClockwork folder: this file's folder (CoreTests) and one level up.
    static func gameFolder(_ file: String = #filePath) -> URL {
        URL(fileURLWithPath: file).deletingLastPathComponent().deletingLastPathComponent()
    }

    @Test func everyGameSourceIsClean() throws {
        let root: URL = Self.gameFolder()
        var scanned: Int = 0
        var total: Int = 0
        for name in Self.scannedFolders {
            let folder: URL = root.appendingPathComponent(name, isDirectory: true)
            var isFolder: ObjCBool = false
            let exists: Bool = FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder)
            #expect(exists && isFolder.boolValue, "missing source folder \(name)")
            guard exists && isFolder.boolValue else { continue }
            let results: [(file: String, findings: [String])] = try SourcePrivacyAudit.scan(directory: folder)
            var inFolder: Int = 0
            for result in results {
                scanned += 1
                inFolder += 1
                total += result.findings.count
                #expect(result.findings.isEmpty, "\(name)/\(result.file): \(result.findings)")
            }
            #expect(inFolder > 0, "no source files under \(name)")
        }
        print("PROBE privacy-audit files=\(scanned) findings=\(total)")
        #expect(total == 0)
        #expect(scanned > Self.minimumFiles, "only \(scanned) source files found under \(root.lastPathComponent)")
    }

    @Test func seededSourceFails() {
        var source: String = "import Foundation\n"
        source += "import \(Self.storeKit)\n"
        source += "struct Seeded {\n"
        source += "    let session = \(Self.session).shared\n"
        source += "}\n"
        let findings: [String] = SourcePrivacyAudit.findings(source: source)
        #expect(findings.count == 2, "\(findings)")
        var importHits: Int = 0
        var tokenHits: Int = 0
        for finding in findings {
            if finding.contains(Self.storeKit) { importHits += 1 }
            if finding.contains(Self.session) { tokenHits += 1 }
        }
        #expect(importHits == 1, "\(findings)")
        #expect(tokenHits == 1, "\(findings)")
        // The same source without the two references is clean.
        let clean: String = "import Foundation\nstruct Seeded {\n    let value: Int = 1\n}\n"
        #expect(SourcePrivacyAudit.findings(source: clean).isEmpty)
    }

    @Test func testFoldersAreNotScanned() {
        let here: String = URL(fileURLWithPath: #filePath).standardizedFileURL.path
        let root: URL = Self.gameFolder()
        for name in Self.scannedFolders {
            let folder: String = root.appendingPathComponent(name, isDirectory: true).standardizedFileURL.path
            #expect(!here.hasPrefix(folder + "/"), "this test lies under the scanned folder \(name)")
        }
        #expect(here.hasSuffix("CoreTests/RippleClockworkPrivacyAuditTests.swift"))
    }
}
