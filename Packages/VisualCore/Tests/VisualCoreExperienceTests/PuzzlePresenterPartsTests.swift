// PuzzlePresenterPartsTests — R03-G04-10 (T-R03G0410-003, research R2 L4/L5/L6; tasks amendment A3). The pieces
// that Ripple Clockwork's and Prism Symphony's presenters held word for word, lifted into VisualCoreExperience.
// Written before the code:
// - `outcomeText`: "level-solved" → "solved", "level-failed" → "failed", nil or any other code → "not solved yet";
// - `probeValues(levelID:solved:)`: {"level": id, "solved": "true"/"false"};
// - `statusText(sentence:solved:)`: "Solved"/"Playing" without a sentence (nil or empty), "Solved. s" or "s";
// - `cluesIndex`: system 0, on 1, off 2 (the inverse of `applyGuideSetting`'s clue values);
// - `refusalText(code:codes:notPossible:lockedText:)`: the four non-play codes in words (locked uses the progress'
//   words when given, else "That level is locked."; not-whole is `notPossible`); any other code is nil;
// - `PuzzleInputSource` and `PuzzleHintKey` equality;
// - `GuideComfort(settings:reduceMotion:reduceFlashing:system:)` equals the existing initializer with the Bool flags
//   mapped to `.on`/`.off`, for every settings choice, both flags and the four system flags (A3).
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience

/// The test prefix, declared here.
private enum PartsCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-g02" }
}

@Suite struct PuzzlePresenterPartsTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice
    fileprivate typealias Rule = PuzzleRuleCode<PartsCodes>

    /// The shared "not possible" words the presenters pass in (`SceneAnnouncements.notPossible`).
    static let notPossible: String = "That move is not possible"

    @Test func outcomeText() {
        #expect(PuzzleCoreParts.outcomeText(ExperienceOutcome(code: "level-solved")) == "solved")
        #expect(PuzzleCoreParts.outcomeText(ExperienceOutcome(code: "level-failed")) == "failed")
        #expect(PuzzleCoreParts.outcomeText(ExperienceOutcome(code: "other")) == "not solved yet")
        #expect(PuzzleCoreParts.outcomeText(nil) == "not solved yet")
    }

    @Test func probeValues() {
        let open: [String: String] = PuzzleCoreParts.probeValues(levelID: "tt-001", solved: false)
        let done: [String: String] = PuzzleCoreParts.probeValues(levelID: "tt-009", solved: true)
        #expect(open == ["level": "tt-001", "solved": "false"])
        #expect(done == ["level": "tt-009", "solved": "true"])
    }

    @Test func statusText() {
        #expect(PuzzleCoreParts.statusText(sentence: nil, solved: false) == "Playing")
        #expect(PuzzleCoreParts.statusText(sentence: nil, solved: true) == "Solved")
        #expect(PuzzleCoreParts.statusText(sentence: "", solved: false) == "Playing")
        #expect(PuzzleCoreParts.statusText(sentence: "", solved: true) == "Solved")
        #expect(PuzzleCoreParts.statusText(sentence: "Close.", solved: false) == "Close.")
        #expect(PuzzleCoreParts.statusText(sentence: "In tune.", solved: true) == "Solved. In tune.")
    }

    @Test func cluesIndexInvertsTheGuideSetting() {
        #expect(PuzzleCoreParts.cluesIndex(.system) == 0)
        #expect(PuzzleCoreParts.cluesIndex(.on) == 1)
        #expect(PuzzleCoreParts.cluesIndex(.off) == 2)
        for value in 0...2 {
            var settings: GuideSettings = .standard
            PuzzleCoreParts.applyGuideSetting(control: "settings.clues", value: value, to: &settings)
            #expect(PuzzleCoreParts.cluesIndex(settings.clues) == value)
        }
    }

    @Test func refusalTextOfNonPlayCodes() {
        func words(_ code: String, locked: String? = nil) -> String? {
            PuzzleCoreParts.refusalText(code: code, codes: PartsCodes.self, notPossible: Self.notPossible,
                                        lockedText: { locked })
        }
        #expect(words(Rule.locked) == "That level is locked.")
        #expect(words(Rule.locked, locked: "Solve 5 levels of band 1 first.") == "Solve 5 levels of band 1 first.")
        #expect(words(Rule.noSolution) == "There is no kept solution to watch.")
        #expect(words(Rule.watchEnd) == "The kept solution has no more steps.")
        #expect(words(Rule.watching) == "Stop watching first.")
        #expect(words(Rule.notWhole) == Self.notPossible)
        #expect(words(Rule.play("staleTick")) == nil)
        #expect(words("other.locked") == nil)
    }

    @Test func lockedTextIsAskedOnlyForLocked() {
        var asked: Int = 0
        let codes: [String] = [Rule.noSolution, Rule.watchEnd, Rule.watching, Rule.notWhole, Rule.play("x")]
        for code in codes {
            _ = PuzzleCoreParts.refusalText(code: code, codes: PartsCodes.self, notPossible: Self.notPossible,
                                            lockedText: { asked += 1; return nil })
        }
        #expect(asked == 0)
        _ = PuzzleCoreParts.refusalText(code: Rule.locked, codes: PartsCodes.self, notPossible: Self.notPossible,
                                        lockedText: { asked += 1; return nil })
        #expect(asked == 1)
    }

    @Test func inputSourceAndHintKey() {
        #expect(PuzzleInputSource.canvas != PuzzleInputSource.panel)
        let key: PuzzleHintKey = PuzzleHintKey(fingerprint: "f1", level: 2)
        #expect(key == PuzzleHintKey(fingerprint: "f1", level: 2))
        #expect(key != PuzzleHintKey(fingerprint: "f1", level: 3))
        #expect(key != PuzzleHintKey(fingerprint: "f2", level: 2))
        #expect(key.fingerprint == "f1")
        #expect(key.level == 2)
    }

    @Test func comfortConvenienceForwards() {
        let choices: [Choice] = [.system, .on, .off]
        for tutorial in [false, true] {
            for clues in choices {
                let settings: GuideSettings = GuideSettings(tutorial: tutorial, clues: clues)
                for mask in 0..<64 {
                    let motion: Bool = mask & 1 != 0
                    let flashing: Bool = mask & 2 != 0
                    let system: GuideSystemFlags = GuideSystemFlags(
                        differentiateWithoutColor: mask & 4 != 0, reduceMotion: mask & 8 != 0,
                        reduceFlashing: mask & 16 != 0, colorVisionStandard: mask & 32 == 0)
                    let short: GuideComfort = GuideComfort(settings: settings, reduceMotion: motion,
                                                           reduceFlashing: flashing, system: system)
                    let long: GuideComfort = GuideComfort(settings: settings,
                                                          shellReduceFlashing: flashing ? .on : .off,
                                                          shellReduceMotion: motion ? .on : .off, system: system)
                    #expect(short == long)
                    #expect(short.reduceMotion == motion)
                    #expect(short.reduceFlashing == flashing)
                }
            }
        }
    }
}
