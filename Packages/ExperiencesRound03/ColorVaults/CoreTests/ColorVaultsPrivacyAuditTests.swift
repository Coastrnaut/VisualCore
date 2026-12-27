// ColorVaultsPrivacyAuditTests — feature R03-G16-08 T-R03G1608-023 (agent D) (FR-R03G1608-009, 010; SC-R03G1608-005;
// US5; data-model.md §Saved state). The privacy audit of the game's own sources through the shared
// `SourcePrivacyAudit` (VisualCoreTestSupport; the game keeps no copy of the denylist):
//   - everyGameSourceIsClean: every `.swift` file under ColorVaults/Core, Scene and Experience (located from
//     `#filePath`; test folders are not scanned) has 0 findings; each folder holds at least one file. Prints `PROBE
//     privacy-audit files=<n> findings=<m>`. The number is printed, not pinned: the core is installed before the scene.
//   - seededSourceFails: a seeded source with a store import and a session use, built at run time, gives exactly 2
//     findings; every listed import and token alone gives a finding; inside comments they give none.
//   - savedPartsHoldNoTimeIdentifierOrLocale: the parts of the save this target can encode for real (a kept solution
//     and its actions, the shared settings form, the embedded progress) have exactly the data model's keys, and none
//     names a time, an identifier or a locale.
//   - testFoldersAreNotScanned: the scanned folders do not include this file.
// The keys of the whole save and of its play object are checked in the Scene tests: the save type lies outside this
// target. Explicit types, plain loops. The forbidden words are built from pieces (`Self.storeKit`, `Self.session`), so
// the repository's compliance scan does not flag this test.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorVaultsCore

@Suite struct ColorVaultsPrivacyAuditTests {
    /// The store framework's name, built from pieces.
    static let storeKit: String = "Store" + "Kit"
    /// The URL session type's name, built from pieces.
    static let session: String = "URL" + "Session"
    /// The scanned source folders of the game (tests excluded).
    static let scannedFolders: [String] = ["Core", "Scene", "Experience"]

    /// The kept solution's keys (shared `KeptSolution`).
    static let keptKeys: Set<String> = ["actions", "level", "moves"]
    /// A kept turn's keys (the action's synthesized form).
    static let turnKeys: Set<String> = ["direction", "gate", "tick"]
    /// A kept commit's keys (the action's synthesized form).
    static let commitKeys: Set<String> = ["tick"]
    /// The settings' keys (shared settings form).
    static let settingsKeys: Set<String> = ["clues", "tutorial"]
    /// The R03-G16-07 progress object's keys (shared `LevelProgress`).
    static let progressKeys: Set<String> = ["cards", "last", "schema", "solved", "tutorialStep", "unaided"]
    /// Word pieces no saved key may contain (lower-cased): times, identifiers, devices and locales.
    static let forbiddenKeyPieces: [String] = [
        "time", "date", "clock", "identifier", "uuid", "device", "vendor", "advert", "user", "account", "locale",
        "language", "region", "zone", "country", "location",
    ]

    /// The ColorVaults folder: this file's folder (CoreTests) and one level up.
    static func gameFolder(_ file: String = #filePath) -> URL {
        URL(fileURLWithPath: file).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// The keys of the JSON object in `data`, or nil when it is no object.
    static func objectKeys(_ data: Data) -> Set<String>? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return Set(object.keys)
    }

    /// The keys of the one object nested under the single key of the JSON object in `data` (an enum case's
    /// synthesized form `{"case":{…}}`), with that case name; nil when the shape differs.
    static func caseKeys(_ data: Data) -> (name: String, keys: Set<String>)? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any], object.count == 1,
              let name = object.keys.first, let inner = object[name] as? [String: Any] else { return nil }
        return (name: name, keys: Set(inner.keys))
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
        #expect(scanned > 0, "no source files under \(root.lastPathComponent)")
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
        // Each listed import and each listed token alone gives a finding; inside comments they give none.
        for module in SourcePrivacyAudit.forbiddenImports {
            #expect(!SourcePrivacyAudit.findings(source: "import " + module + "\n").isEmpty, "\(module)")
            #expect(SourcePrivacyAudit.findings(source: "// import " + module + "\n").isEmpty, "\(module) comment")
        }
        for token in SourcePrivacyAudit.forbiddenTokens {
            // Inside a string literal, so a scheme's two slashes are not read as a line comment.
            let use: String = "let x = \"" + token + "\"\n"
            #expect(!SourcePrivacyAudit.findings(source: use).isEmpty, "\(token)")
            #expect(SourcePrivacyAudit.findings(source: "/* " + token + " */\n").isEmpty, "\(token) comment")
        }
    }

    @Test func savedPartsHoldNoTimeIdentifierOrLocale() throws {
        // The kept solution's keys from its real encoding.
        let actions: [ColorVaultsAction] = [
            .turn(gate: "g1", direction: 1, tick: 1), .turn(gate: "g1", direction: 1, tick: 2),
            .turn(gate: "g1", direction: 1, tick: 3), .commit(tick: 4),
        ]
        let kept: VaultKeptSolution = VaultKeptSolution(level: "cv-001", actions: actions, moves: 3)
        let keptData: Data = try JSONEncoder().encode(kept)
        #expect(Self.objectKeys(keptData) == Self.keptKeys)
        // The kept actions' keys from their real encoding.
        let turn: (name: String, keys: Set<String>)? = Self.caseKeys(try JSONEncoder().encode(actions[0]))
        #expect(turn?.name == "turn" && turn?.keys == Self.turnKeys)
        let commit: (name: String, keys: Set<String>)? = Self.caseKeys(try JSONEncoder().encode(actions[3]))
        #expect(commit?.name == "commit" && commit?.keys == Self.commitKeys)
        // The settings' keys from the shared settings form.
        #expect(GuideSettings.jsonKeys == Self.settingsKeys)
        #expect(Set(GuideSettings.standard.jsonObject.keys) == Self.settingsKeys)
        // The embedded progress's keys from its canonical encoding.
        #expect(Self.objectKeys(VaultProgress.fresh.encoded()) == Self.progressKeys)
        // No key of any part names a time, an identifier or a locale.
        let parts: [(String, Set<String>)] = [
            ("kept", Self.keptKeys), ("turn", Self.turnKeys), ("commit", Self.commitKeys),
            ("settings", Self.settingsKeys), ("progress", Self.progressKeys),
        ]
        var keyCount: Int = 0
        for (part, keys) in parts {
            for key in keys {
                keyCount += 1
                let lower: String = key.lowercased()
                #expect(lower != "id", "\(part).\(key) is an identifier")
                for piece in Self.forbiddenKeyPieces {
                    #expect(!lower.contains(piece), "\(part).\(key) contains \(piece)")
                }
            }
        }
        #expect(keyCount == 15)
    }

    @Test func testFoldersAreNotScanned() {
        let here: String = URL(fileURLWithPath: #filePath).standardizedFileURL.path
        let root: URL = Self.gameFolder()
        for name in Self.scannedFolders {
            let folder: String = root.appendingPathComponent(name, isDirectory: true).standardizedFileURL.path
            #expect(!here.hasPrefix(folder + "/"), "this test lies under the scanned folder \(name)")
        }
        #expect(here.hasSuffix("CoreTests/ColorVaultsPrivacyAuditTests.swift"))
    }
}
