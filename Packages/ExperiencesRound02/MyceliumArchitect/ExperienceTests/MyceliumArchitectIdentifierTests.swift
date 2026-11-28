// MyceliumArchitectIdentifierTests — feature 519 (R02-G22-09) T-R02G2209-003 (FR-R02G2209-001; clarification Q1),
// modelled on feature 509 (`BinaryGardensIdentifierTests.swift`). The control panel's accessibility identifiers:
// `MyceliumArchitectControls.identifierNames` holds exactly the 56 names the panel gives, as built by features
// 513 … 517 plus `explanation` (feature 519: the failure explanation had shared `failure` with the short failure line),
// each once (the set is compared, and every name is counted); the panel's source gives each name exactly once, through
// `port.identifier("<name>")` or, for the two tool buttons, through `toolButton(…, name: "<name>")`, and no other name
// (the level line carries none); and for a session opened through the one app's session host, the shell's port turns
// every name into `experience.r02-g22.mycelium-architect.<name>`, and the 56 identifiers are unique. The
// `.accessibilityIdentifier` modifiers in the view body are not inspectable from a unit test (SwiftUI's accessibility
// tree), so the source is read (`#filePath`, as the accessibility tests do); the UI tests of the gate find the
// identifiers on screen. Synthetic data, explicit types, plain loops, no sleep, no wall-clock assertion; each test well
// under 10 s. iOS only, as the target.
#if os(iOS)
import Foundation
import MyceliumArchitectCore
import Testing
@testable import MyceliumArchitectExperience
import VisualCoreExperience
import VisualCoreExperienceHost

@MainActor
@Suite(.serialized) struct MyceliumArchitectIdentifierTests {
    /// The identifier names as built, in the panel list's order (features 513 … 517, then `explanation`).
    static let expectedNames: [String] = ["actions", "status", "tutorial", "failure", "progress", "message",
                                          "column-minus", "column-plus", "row-minus", "row-plus", "cell", "nutrient",
                                          "blocker", "clear", "direction-minus", "direction", "direction-plus",
                                          "seed", "unseed", "pulse-minus", "pulse", "pulse-plus", "run", "terminals",
                                          "undo", "redo", "next-level", "tool-nutrient", "tool-blocker", "place",
                                          "preview", "inspect-cursor", "inspect-none", "inspect-detail",
                                          "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "stars",
                                          "goal", "mode", "campaign", "daily", "practice", "level-picker",
                                          "play-level", "column", "row", "summary", "sound", "replay",
                                          "replay-position", "replay-step", "replay-stop", "explanation"]

    /// The number of names.
    static let count: Int = 56

    /// The names the panel gives through `toolButton(…, name:)` rather than a literal `port.identifier` call.
    static let toolNames: [String] = ["tool-nutrient", "tool-blocker"]

    /// The identifier prefix of the experience `r02-g22.mycelium-architect`.
    static let prefix: String = "experience.r02-g22.mycelium-architect."

    /// The panel's source text (`Experience/MyceliumArchitectControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("MyceliumArchitectControls.swift")
        return try String(contentsOf: file, encoding: .utf8)
    }

    /// The number of times `needle` occurs in `text` (non-overlapping).
    static func occurrences(of needle: String, in text: String) -> Int {
        var count: Int = 0
        var rest: Substring = Substring(text)
        while let range = rest.range(of: needle) {
            count += 1
            rest = rest[range.upperBound...]
        }
        return count
    }

    /// `identifierNames` is exactly the 56 names as built, each listed once, in the list's order.
    @Test func theNamesAreTheBuiltFiftySix() {
        let names: [String] = MyceliumArchitectControls.identifierNames
        #expect(Self.expectedNames.count == Self.count)
        #expect(Set(Self.expectedNames).count == Self.count, "the expected names are unique")
        #expect(names.count == Self.count)
        #expect(Set(names).count == names.count, "every name is unique")
        #expect(Set(names) == Set(Self.expectedNames))
        #expect(names == Self.expectedNames, "the list's order")
        for name in Self.expectedNames {
            var count: Int = 0
            for candidate in names where candidate == name { count += 1 }
            #expect(count == 1, "\(name)")
        }
    }

    /// The failure explanation has its own identifier `explanation`, apart from the failure line's `failure`, and the
    /// panel's source gives each of the two exactly once.
    @Test func theExplanationHasItsOwnName() throws {
        let names: [String] = MyceliumArchitectControls.identifierNames
        #expect(names.contains("explanation"))
        #expect(names.contains("failure"))
        let source: String = try Self.panelSource()
        #expect(Self.occurrences(of: "port.identifier(\"failure\")", in: source) == 1, "the failure line only")
        #expect(Self.occurrences(of: "port.identifier(\"explanation\")", in: source) == 1, "the explanation")
    }

    /// Every name is a non-empty, lower-case, hyphenated token without digits, so the identifier stays a plain dotted
    /// path.
    @Test func theNamesAreLowerCaseTokens() {
        let allowed: Set<Character> = Set("abcdefghijklmnopqrstuvwxyz-")
        for name in MyceliumArchitectControls.identifierNames {
            #expect(!name.isEmpty)
            var plain: Bool = true
            for character in name where !allowed.contains(character) { plain = false }
            #expect(plain, "\(name)")
            #expect(!name.hasPrefix("-") && !name.hasSuffix("-"), "\(name)")
            #expect(!name.contains("--"), "\(name)")
        }
    }

    /// The panel's source gives every listed name exactly once — the tool buttons' names through `name: "<name>"`, the
    /// others through `port.identifier("<name>")` — and no identifier that is not listed: the literal calls plus the
    /// one call inside `toolButton` (`port.identifier(name)`) account for every identifier call.
    @Test func thePanelUsesEveryNameOnce() throws {
        let source: String = try Self.panelSource()
        let names: [String] = MyceliumArchitectControls.identifierNames
        for name in names {
            let call: String = "port.identifier(\"\(name)\")"
            let tool: String = "name: \"\(name)\")"
            let literal: Int = Self.occurrences(of: call, in: source)
            let viaTool: Int = Self.occurrences(of: tool, in: source)
            #expect(literal + viaTool == 1, "\(name)")
            #expect(viaTool == (Self.toolNames.contains(name) ? 1 : 0), "\(name)")
        }
        let literalNames: Int = names.count - Self.toolNames.count
        #expect(Self.occurrences(of: "port.identifier(\"", in: source) == literalNames,
                "every literal identifier the panel gives is listed")
        #expect(Self.occurrences(of: "port.identifier(name)", in: source) == 1, "the tool buttons' one call")
        #expect(Self.occurrences(of: "port.identifier(", in: source) == literalNames + 1,
                "every identifier call is a literal name or the tool buttons' call")
    }

    /// For an opened session, the shell's port gives `experience.r02-g22.mycelium-architect.<name>` for every name,
    /// and the 56 identifiers are unique.
    @Test func thePortPrefixesEveryName() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: MyceliumArchitectTest.Shell = try await MyceliumArchitectTest.open(session, seed: 0)
        var identifiers: [String] = []
        for name in MyceliumArchitectControls.identifierNames {
            let identifier: String = shell.port.identifier(name)
            #expect(identifier.hasPrefix(Self.prefix), "\(identifier)")
            #expect(identifier == Self.prefix + name, "\(name)")
            identifiers.append(identifier)
        }
        #expect(identifiers.count == Self.count)
        #expect(Set(identifiers).count == identifiers.count, "every identifier is unique")
    }
}
#endif
