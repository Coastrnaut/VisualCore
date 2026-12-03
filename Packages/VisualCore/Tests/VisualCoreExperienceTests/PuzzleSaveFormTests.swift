// PuzzleSaveFormTests — feature R03-G02-08 T-R03G0208-005 (agent B) (FR-R03G0208-001, 007; clarifications 2 and 7;
// research D2, D5, D7; contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/persistence.md
// §PuzzleSaveForm). The shared save form of VisualCoreExperience, over two private code prefixes ("r03-g01" as
// Harmonic Helix's, "r03-g02" as Ripple Clockwork's) so nothing here depends on either game. Written before the code.
// - every `PuzzleSaveRefusal` case has the code "<prefix>.save.<case>" with Helix's eight case names (damaged,
//   tooLarge, unknownLevel, lockedLevel, invalidPlay, statusMismatch, badSolution, badSettings), the associated
//   strings not part of the code;
// - `PuzzleRuleCode` strings "<prefix>.locked", ".no-solution", ".watch-end", ".watching", ".not-whole" and
//   `play("staleTick")` → "<prefix>.staleTick";
// - `GuideSettings.jsonObject` is exactly {"clues": "system"|"on"|"off", "tutorial": Bool} and round-trips through
//   `GuideSettings.decode(jsonObject:)` for all three clue values and both tutorial values, also after JSON bytes;
// - decode refusals: `"clues": "maybe"`, a non-string clue or a non-boolean tutorial (1) → `.value` (Helix's
//   `badSettings`); a missing or extra key or a value that is not an object → `.shape` (Helix's `damaged`).
// Plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence

/// Harmonic Helix's prefix, declared here.
private enum HelixLikeCodes: PuzzleCodePrefix {
    static var codePrefix: String { "r03-g01" }
}

/// Ripple Clockwork's prefix, declared here.
private enum ClockLikeCodes: PuzzleCodePrefix {
    static var codePrefix: String { "r03-g02" }
}

@Suite struct PuzzleSaveFormTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    // MARK: Helpers

    /// Every refusal case of `Game` with its case name.
    fileprivate static func refusals<Game: PuzzleCodePrefix>(_ game: Game.Type)
        -> [(refusal: PuzzleSaveRefusal<Game>, name: String)] {
        var cases: [(refusal: PuzzleSaveRefusal<Game>, name: String)] = []
        cases.append((refusal: .damaged, name: "damaged"))
        cases.append((refusal: .tooLarge, name: "tooLarge"))
        cases.append((refusal: .unknownLevel("xx-101"), name: "unknownLevel"))
        cases.append((refusal: .lockedLevel("xx-050"), name: "lockedLevel"))
        cases.append((refusal: .invalidPlay, name: "invalidPlay"))
        cases.append((refusal: .statusMismatch, name: "statusMismatch"))
        cases.append((refusal: .badSolution("xx-007"), name: "badSolution"))
        cases.append((refusal: .badSettings, name: "badSettings"))
        return cases
    }

    /// Checks every refusal code of `Game` against `prefix`.
    fileprivate static func checkRefusalCodes<Game: PuzzleCodePrefix>(_ game: Game.Type, prefix: String) {
        let cases: [(refusal: PuzzleSaveRefusal<Game>, name: String)] = refusals(game)
        #expect(cases.count == 8)
        var codes: Set<String> = []
        for entry in cases {
            #expect(entry.refusal.code == prefix + ".save." + entry.name)
            codes.insert(entry.refusal.code)
        }
        #expect(codes.count == 8)
    }

    /// Checks every rule code of `Game` against `prefix`.
    fileprivate static func checkRuleCodes<Game: PuzzleCodePrefix>(_ game: Game.Type, prefix: String) {
        #expect(PuzzleRuleCode<Game>.locked == prefix + ".locked")
        #expect(PuzzleRuleCode<Game>.noSolution == prefix + ".no-solution")
        #expect(PuzzleRuleCode<Game>.watchEnd == prefix + ".watch-end")
        #expect(PuzzleRuleCode<Game>.watching == prefix + ".watching")
        #expect(PuzzleRuleCode<Game>.notWhole == prefix + ".not-whole")
        #expect(PuzzleRuleCode<Game>.play("staleTick") == prefix + ".staleTick")
    }

    /// The settings decoded from `value`.
    static func decode(_ value: Any?) -> Result<GuideSettings, GuideSettingsFormError> {
        GuideSettings.decode(jsonObject: value)
    }

    // MARK: Codes

    @Test func prefixes() {
        #expect(HelixLikeCodes.codePrefix == "r03-g01")
        #expect(ClockLikeCodes.codePrefix == "r03-g02")
    }

    @Test func refusalCodesForHelixPrefix() {
        Self.checkRefusalCodes(HelixLikeCodes.self, prefix: "r03-g01")
        #expect(PuzzleSaveRefusal<HelixLikeCodes>.tooLarge.code == "r03-g01.save.tooLarge")
    }

    @Test func refusalCodesForClockPrefix() {
        Self.checkRefusalCodes(ClockLikeCodes.self, prefix: "r03-g02")
        #expect(PuzzleSaveRefusal<ClockLikeCodes>.badSettings.code == "r03-g02.save.badSettings")
    }

    @Test func refusalCodeIgnoresAssociatedString() {
        let one: PuzzleSaveRefusal<ClockLikeCodes> = .unknownLevel("rc-001")
        let other: PuzzleSaveRefusal<ClockLikeCodes> = .unknownLevel("rc-100")
        #expect(one.code == other.code)
        #expect(one != other)
        #expect(one.code == "r03-g02.save.unknownLevel")
    }

    @Test func ruleCodesForBothPrefixes() {
        Self.checkRuleCodes(HelixLikeCodes.self, prefix: "r03-g01")
        Self.checkRuleCodes(ClockLikeCodes.self, prefix: "r03-g02")
        #expect(PuzzleRuleCode<ClockLikeCodes>.play("budgetSpent") == "r03-g02.budgetSpent")
    }

    // MARK: Settings form

    @Test func settingsJSONObjectShape() {
        let tutorials: [Bool] = [true, false]
        for clues in Choice.allCases {
            for tutorial in tutorials {
                let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                let object: [String: Any] = settings.jsonObject
                #expect(Set(object.keys) == ["clues", "tutorial"])
                #expect(object["clues"] as? String == clues.rawValue)
                #expect(StrictJSON.boolean(object["tutorial"]) == tutorial)
            }
        }
        #expect(Choice.allCases.count == 3)
    }

    @Test func settingsRoundTripForEveryValue() {
        let tutorials: [Bool] = [true, false]
        for clues in Choice.allCases {
            for tutorial in tutorials {
                let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                #expect(Self.decode(settings.jsonObject) == .success(settings))
            }
        }
    }

    @Test func settingsRoundTripThroughBytes() throws {
        let tutorials: [Bool] = [true, false]
        for clues in Choice.allCases {
            for tutorial in tutorials {
                let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                let data: Data = StrictJSON.canonical(settings.jsonObject)
                let expected: String = #"{"clues":""# + clues.rawValue + #"","tutorial":"# + String(tutorial) + "}"
                #expect(String(data: data, encoding: .utf8) == expected)
                let parsed: Any = try JSONSerialization.jsonObject(with: data)
                #expect(Self.decode(parsed) == .success(settings))
            }
        }
    }

    @Test func standardSettingsForm() {
        let data: Data = StrictJSON.canonical(GuideSettings.standard.jsonObject)
        #expect(String(data: data, encoding: .utf8) == #"{"clues":"system","tutorial":true}"#)
    }

    @Test func unknownClueValueIsValueRefusal() throws {
        let parsed: Any = try JSONSerialization.jsonObject(with: Data(#"{"clues":"maybe","tutorial":true}"#.utf8))
        #expect(Self.decode(parsed) == .failure(.value))
        let literal: [String: Any] = ["clues": "maybe", "tutorial": false]
        #expect(Self.decode(literal) == .failure(.value))
        let upper: [String: Any] = ["clues": "System", "tutorial": false]
        #expect(Self.decode(upper) == .failure(.value))
    }

    @Test func mistypedValuesAreValueRefusals() throws {
        let texts: [String] = [#"{"clues":1,"tutorial":true}"#, #"{"clues":"on","tutorial":1}"#,
                               #"{"clues":"on","tutorial":"true"}"#, #"{"clues":null,"tutorial":true}"#]
        for text in texts {
            let parsed: Any = try JSONSerialization.jsonObject(with: Data(text.utf8))
            #expect(Self.decode(parsed) == .failure(.value), "text \(text)")
        }
    }

    @Test func missingOrExtraKeysAreShapeRefusals() throws {
        let texts: [String] = [#"{"clues":"on"}"#, #"{"tutorial":true}"#, "{}",
                               #"{"clues":"on","tutorial":true,"extra":0}"#]
        for text in texts {
            let parsed: Any = try JSONSerialization.jsonObject(with: Data(text.utf8))
            #expect(Self.decode(parsed) == .failure(.shape), "text \(text)")
        }
    }

    @Test func nonObjectsAreShapeRefusals() throws {
        let texts: [String] = [#"["on",true]"#, #""on""#, "true", "1", "null"]
        for text in texts {
            let parsed: Any = try JSONSerialization.jsonObject(with: Data(text.utf8), options: [.fragmentsAllowed])
            #expect(Self.decode(parsed) == .failure(.shape), "text \(text)")
        }
        #expect(Self.decode(nil) == .failure(.shape))
    }
}
