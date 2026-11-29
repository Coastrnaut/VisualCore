// ErosionPainterIdentifierTests — feature 529 (R02-G23-09) T-R02G2309-003 (FR-R02G2309-001; clarification Q1),
// modelled on feature 519 (`MyceliumArchitectIdentifierTests.swift`). The control panel's accessibility identifiers:
// `ErosionPainterControls.identifierNames` holds exactly the 55 names the panel gives, as built by features 523 … 527,
// each once (the set is compared, and every name is counted); the panel's source gives each name once, through
// `port.identifier("<name>")` or, for the four tool buttons, through `toolButton(…, name: "<name>")`, except `failure`,
// which the failure line and the explanation both carry on two branches never shown together (the explanation shows
// only when there is one, the failure line only when there is none); no other name is given and no panel text is
// exempt; and for a session opened through the one app's session host, the shell's port turns every name into
// `experience.r02-g23.erosion-painter.<name>`, and the 55 identifiers are unique. The `.accessibilityIdentifier`
// modifiers in the view body are not inspectable from a unit test (SwiftUI's accessibility tree), so the source is read
// (`#filePath`, as the accessibility tests do); the UI tests of the gate find the identifiers on screen. Synthetic
// data, explicit types, plain loops, no sleep, no wall-clock assertion; each test well under 10 s. iOS only, as the
// target.
#if os(iOS)
import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

@MainActor
@Suite(.serialized) struct ErosionPainterIdentifierTests {
    /// The identifier names as built, in the panel list's order (features 523 … 527).
    static let expectedNames: [String] = ["actions", "status", "tutorial", "failure", "progress", "ledger", "message",
                                          "preview", "column-minus", "column-plus", "row-minus", "row-plus", "cell",
                                          "tool-raise", "tool-lower", "tool-spillway", "tool-rain", "apply",
                                          "inspect-none", "inspect-detail", "raise", "lower", "spillway", "rain",
                                          "clear", "epoch-minus", "epoch", "epoch-plus", "run", "undo", "redo",
                                          "next-level", "reset-view", "dismiss-tutorial", "hint", "hint-text", "band",
                                          "stars", "goal", "mode", "campaign", "daily", "practice", "level-minus",
                                          "level-picked", "level-plus", "play-level", "column", "row", "summary",
                                          "sound", "replay", "replay-position", "replay-step", "replay-stop"]

    /// The number of names.
    static let count: Int = 55

    /// The names the panel gives through `toolButton(…, name:)` rather than a literal `port.identifier` call.
    static let toolNames: [String] = ["tool-raise", "tool-lower", "tool-spillway", "tool-rain"]

    /// The one name the panel gives on two exclusive branches: the failure line and the explanation.
    static let twoBranchName: String = "failure"

    /// The identifier prefix of the experience `r02-g23.erosion-painter`.
    static let prefix: String = "experience.r02-g23.erosion-painter."

    /// The panel's source text (`Experience/ErosionPainterControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("ErosionPainterControls.swift")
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

    /// `identifierNames` is exactly the 55 names as built, each listed once, in the list's order.
    @Test func theNamesAreTheBuiltFiftyFive() {
        let names: [String] = ErosionPainterControls.identifierNames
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

    /// `failure` is given exactly twice, once on the failure line (shown only without an explanation) and once on the
    /// explanation (shown only with one), so at most one element carries it at a time.
    @Test func theFailureNameIsOnTwoExclusiveBranches() throws {
        let source: String = try Self.panelSource()
        #expect(Self.occurrences(of: "port.identifier(\"failure\")", in: source) == 2)
        #expect(source.contains("if let failure = mirror.failureText, mirror.explanation == nil {"),
                "the failure line shows only without an explanation")
        #expect(source.contains("if let explanation = mirror.explanation {"), "the explanation shows only with one")
    }

    /// Every name is a non-empty, lower-case, hyphenated token without digits, so the identifier stays a plain dotted
    /// path.
    @Test func theNamesAreLowerCaseTokens() {
        let allowed: Set<Character> = Set("abcdefghijklmnopqrstuvwxyz-")
        for name in ErosionPainterControls.identifierNames {
            #expect(!name.isEmpty)
            var plain: Bool = true
            for character in name where !allowed.contains(character) { plain = false }
            #expect(plain, "\(name)")
            #expect(!name.hasPrefix("-") && !name.hasSuffix("-"), "\(name)")
            #expect(!name.contains("--"), "\(name)")
        }
    }

    /// The panel's source gives every listed name once — the tool buttons' names through `name: "<name>"`, the others
    /// through `port.identifier("<name>")`, `failure` twice — and no identifier that is not listed: the literal calls
    /// plus the one call inside `toolButton` (`port.identifier(name)`) account for every identifier call.
    @Test func thePanelUsesEveryNameOnce() throws {
        let source: String = try Self.panelSource()
        let names: [String] = ErosionPainterControls.identifierNames
        for name in names {
            let call: String = "port.identifier(\"\(name)\")"
            let tool: String = "name: \"\(name)\")"
            let literal: Int = Self.occurrences(of: call, in: source)
            let viaTool: Int = Self.occurrences(of: tool, in: source)
            let expected: Int = name == Self.twoBranchName ? 2 : 1
            #expect(literal + viaTool == expected, "\(name)")
            #expect(viaTool == (Self.toolNames.contains(name) ? 1 : 0), "\(name)")
        }
        let literalCalls: Int = names.count - Self.toolNames.count + 1
        #expect(Self.occurrences(of: "port.identifier(\"", in: source) == literalCalls,
                "every literal identifier the panel gives is listed")
        #expect(Self.occurrences(of: "port.identifier(name)", in: source) == 1, "the tool buttons' one call")
        #expect(Self.occurrences(of: "port.identifier(", in: source) == literalCalls + 1,
                "every identifier call is a literal name or the tool buttons' call")
    }

    /// For an opened session, the shell's port gives `experience.r02-g23.erosion-painter.<name>` for every name, and
    /// the 55 identifiers are unique.
    @Test func thePortPrefixesEveryName() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: ErosionPainterTest.Shell = try await ErosionPainterTest.open(session, seed: 0)
        var identifiers: [String] = []
        for name in ErosionPainterControls.identifierNames {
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
