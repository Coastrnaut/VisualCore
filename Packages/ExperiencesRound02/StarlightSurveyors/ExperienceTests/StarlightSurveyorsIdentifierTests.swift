// StarlightSurveyorsIdentifierTests — feature 549 (R02-G25-09) T-R02G2509-003 (FR-R02G2509-001; SC-R02G2509-006;
// clarification Q1), modelled on feature 539 (`CrystalQuarryIdentifierTests.swift`). The control panel's accessibility
// identifiers: `StarlightSurveyorsControls.identifierNames` holds exactly the 57 names the panel gives (56 of features
// 543 … 547 plus `target`, the level description `Text(mirror.targetLabel)`), each once, as unique lower-case
// tokens; the panel's source gives each of the 44 literal names (with `target`) once through
// `port.identifier("<name>")`; `failure` exactly twice, on the failure line and the explanation, two branches never
// shown together; the 12 gimbal names through four interpolated templates (`turn-\(lower)-minus`,
// `turn-\(lower)-plus`, `gimbal-\(lower)`, `inspect-gimbal-\(name)`), each template once, expanded over x, y and z to
// exactly the 12 listed gimbal names; 50 `port.identifier(` calls in all (44 + 2 + 4), so no other identifier is given
// and no panel text is exempt; and for a session opened through the one app's session host, the shell's port turns
// every name into `experience.r02-g25.starlight-surveyors.<name>`, and the 57 identifiers are unique. The
// `.accessibilityIdentifier` modifiers in the view body are not inspectable from a unit test (SwiftUI's accessibility
// tree), so the source is read (`#filePath`, as the accessibility tests do); the UI tests of the gate find the
// identifiers on screen. Synthetic data, explicit types, plain loops, no sleep, no wall-clock assertion; each test
// well under 10 s. iOS only, as the target.
#if os(iOS)
import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

@MainActor
@Suite(.serialized) struct StarlightSurveyorsIdentifierTests {
    /// The identifier names as built, in the panel list's order (features 543 … 547, `target` since feature 549).
    static let expectedNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "pose", "text-line", "target", "message",
        "preview", "turn-x-minus", "turn-x-plus", "turn-y-minus", "turn-y-plus", "turn-z-minus", "turn-z-plus",
        "zoom-minus", "zoom-plus", "lock", "unlock", "commit", "undo", "redo", "next-level", "inspect-next-star",
        "inspect-next-lens", "inspect-gimbal-x", "inspect-gimbal-y", "inspect-gimbal-z", "inspect-checkpoint",
        "inspect-none", "inspect-detail", "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "goal",
        "stars", "mode", "campaign", "daily", "practice", "level-minus", "level-picked", "level-plus", "play-level",
        "gimbal-x", "gimbal-y", "gimbal-z", "zoom", "summary", "sound", "replay", "replay-step", "replay-stop",
        "replay-position",
    ]

    /// The number of names.
    static let count: Int = 57

    /// The number of names given literally once each (`target` among them).
    static let literalCount: Int = 44

    /// The one name the panel gives on two exclusive branches: the failure line and the explanation.
    static let twoBranchName: String = "failure"

    /// The four interpolated templates as they stand in the panel's source, each given once.
    static let templates: [String] = ["port.identifier(\"turn-\\(lower)-minus\")",
                                      "port.identifier(\"turn-\\(lower)-plus\")",
                                      "port.identifier(\"gimbal-\\(lower)\")",
                                      "port.identifier(\"inspect-gimbal-\\(name)\")"]

    /// The templates' name patterns, `#` standing for the gimbal letter.
    static let templatePatterns: [String] = ["turn-#-minus", "turn-#-plus", "gimbal-#", "inspect-gimbal-#"]

    /// The gimbal letters the templates expand over.
    static let letters: [String] = ["x", "y", "z"]

    /// The 12 gimbal names the templates give.
    static let gimbalNames: [String] = ["turn-x-minus", "turn-x-plus", "turn-y-minus", "turn-y-plus", "turn-z-minus",
                                        "turn-z-plus", "gimbal-x", "gimbal-y", "gimbal-z", "inspect-gimbal-x",
                                        "inspect-gimbal-y", "inspect-gimbal-z"]

    /// The number of `port.identifier(` calls in the panel: 44 literal, `failure` twice, 4 templates.
    static let callCount: Int = 50

    /// The identifier prefix of the experience `r02-g25.starlight-surveyors`.
    static let prefix: String = "experience.r02-g25.starlight-surveyors."

    /// The panel's source text (`Experience/StarlightSurveyorsControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("StarlightSurveyorsControls.swift")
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

    /// The templates expanded over x, y and z.
    static func expandedGimbalNames() -> [String] {
        var names: [String] = []
        for pattern in templatePatterns {
            for letter in letters {
                names.append(pattern.replacingOccurrences(of: "#", with: letter))
            }
        }
        return names
    }

    /// `identifierNames` is exactly the 57 names as built, each listed once, in the list's order.
    @Test func theNamesAreTheBuiltFiftySeven() {
        let names: [String] = StarlightSurveyorsControls.identifierNames
        #expect(Self.expectedNames.count == Self.count)
        #expect(Set(Self.expectedNames).count == Self.count, "the expected names are unique")
        #expect(names.count == Self.count)
        #expect(Set(names).count == names.count, "every name is unique")
        #expect(Set(names) == Set(Self.expectedNames))
        #expect(names == Self.expectedNames, "the list's order")
        #expect(names.contains("target"), "the level description is named")
        for name in Self.expectedNames {
            var count: Int = 0
            for candidate in names where candidate == name { count += 1 }
            #expect(count == 1, "\(name)")
        }
    }

    /// Every name is a non-empty, lower-case, hyphenated token without digits, so the identifier stays a plain dotted
    /// path.
    @Test func theNamesAreLowerCaseTokens() {
        let allowed: Set<Character> = Set("abcdefghijklmnopqrstuvwxyz-")
        for name in StarlightSurveyorsControls.identifierNames {
            #expect(!name.isEmpty)
            var plain: Bool = true
            for character in name where !allowed.contains(character) { plain = false }
            #expect(plain, "\(name)")
            #expect(!name.hasPrefix("-") && !name.hasSuffix("-"), "\(name)")
            #expect(!name.contains("--"), "\(name)")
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

    /// The four templates are each given once and expand over x, y and z to exactly the 12 listed gimbal names.
    @Test func theTemplatesExpandToTheTwelveGimbalNames() throws {
        let source: String = try Self.panelSource()
        for template in Self.templates {
            #expect(Self.occurrences(of: template, in: source) == 1, "\(template)")
        }
        let expanded: [String] = Self.expandedGimbalNames()
        #expect(expanded.count == 12)
        #expect(Set(expanded) == Set(Self.gimbalNames))
        let names: [String] = StarlightSurveyorsControls.identifierNames
        for name in Self.gimbalNames {
            #expect(names.contains(name), "\(name)")
            let literal: String = "port.identifier(\"\(name)\")"
            #expect(Self.occurrences(of: literal, in: source) == 0, "\(name) is not literal")
        }
    }

    /// The panel's source gives each of the 44 literal names once through `port.identifier("<name>")` (`target`
    /// among them), and the 50 calls (44 + `failure` twice + 4 templates) account for every identifier call.
    @Test func thePanelUsesEveryNameOnce() throws {
        let source: String = try Self.panelSource()
        let names: [String] = StarlightSurveyorsControls.identifierNames
        let gimbal: Set<String> = Set(Self.gimbalNames)
        var literal: Int = 0
        for name in names where !gimbal.contains(name) && name != Self.twoBranchName {
            let call: String = "port.identifier(\"\(name)\")"
            #expect(Self.occurrences(of: call, in: source) == 1, "\(name)")
            literal += 1
        }
        #expect(literal == Self.literalCount)
        #expect(Self.occurrences(of: "port.identifier(\"target\")", in: source) == 1)
        #expect(source.contains("Text(mirror.targetLabel)"), "the level description is in the panel")
        let expectedCalls: Int = Self.literalCount + 2 + Self.templates.count
        #expect(expectedCalls == Self.callCount)
        #expect(Self.occurrences(of: "port.identifier(", in: source) == Self.callCount,
                "every identifier call is a listed name or template")
    }

    /// For an opened session, the shell's port gives `experience.r02-g25.starlight-surveyors.<name>` for every name,
    /// and the 57 identifiers are unique.
    @Test func thePortPrefixesEveryName() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: StarlightSurveyorsTest.Shell = try await StarlightSurveyorsTest.open(session)
        var identifiers: [String] = []
        for name in StarlightSurveyorsControls.identifierNames {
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
