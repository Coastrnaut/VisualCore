// GuideTutorialStepsTests — feature R03-G05-10 T-R03G0510-004 (agent C) (research R2 P7; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). Written before the code it proves: the shared
// step rule gives, for every step 0 … 4, every control a presenter sends, both solved values and the levels around
// the tutorial's two, exactly what each of the four presenters' `advanceTutorial` gave (copied below as references,
// game types replaced by their values).
import Testing
import VisualCoreExperience

@Suite struct GuideTutorialStepsTests {
    /// Harmonic Archipelago's `advanceTutorial` (2026-12-05), verbatim apart from the core's values.
    private static func archipelago(step: Int, control: String, solved: Bool, levelID: String) -> Int {
        var tutorialStep: Int = step
        if control.hasPrefix("island."), tutorialStep == 0 {
            tutorialStep = 1
        }
        if control == "play.commit", solved {
            if levelID == "ha-001", tutorialStep == 1 { tutorialStep = 2 }
            if levelID == "ha-002", tutorialStep == 2 { tutorialStep = 3 }
        }
        return tutorialStep
    }

    /// Ripple Clockwork's `advanceTutorial`.
    private static func ripple(step: Int, control: String, solved: Bool, levelID: String) -> Int {
        var tutorialStep: Int = step
        if control == "dial.turn" || control == "dial.set" || control == "selector.shift", tutorialStep == 0 {
            tutorialStep = 1
        }
        if control == "play.commit", solved {
            if levelID == "rc-001", tutorialStep == 1 { tutorialStep = 2 }
            if levelID == "rc-002", tutorialStep == 2 { tutorialStep = 3 }
        }
        return tutorialStep
    }

    /// Prism Symphony's `advanceTutorial`.
    private static func prism(step: Int, control: String, solved: Bool, levelID: String) -> Int {
        var tutorialStep: Int = step
        if control == "prism.turn" || control == "prism.set", tutorialStep == 0 {
            tutorialStep = 1
        }
        if control == "play.commit", solved {
            if levelID == "ps-001", tutorialStep == 1 { tutorialStep = 2 }
            if levelID == "ps-002", tutorialStep == 2 { tutorialStep = 3 }
        }
        return tutorialStep
    }

    /// Harmonic Helix's `advanceTutorial`.
    private static func helix(step: Int, control: String, solved: Bool, levelID: String) -> Int {
        var tutorialStep: Int = step
        if (control == "dial.turn" || control == "dial.set"), tutorialStep == 0 { tutorialStep = 1 }
        if control == "play.commit", solved {
            if levelID == "hh-001", tutorialStep == 1 { tutorialStep = 2 }
            if levelID == "hh-002", tutorialStep == 2 { tutorialStep = 3 }
        }
        return tutorialStep
    }

    /// The controls an accepted send can carry, of any of the four games.
    private static let controls: [String] = [
        "island.tuneMode", "island.tunePhase", "island.setMode", "island.setPhase", "dial.turn", "dial.set",
        "selector.shift", "prism.turn", "prism.set", "play.undo", "play.redo", "play.restart", "play.commit",
        "level.open", "hint.next", "watch.start", "watch.step", "watch.stop", "settings.tutorial", "settings.clues",
    ]

    /// Checks the shared rule against `reference` over every case, for a game with `moveControls` and `prefix`.
    private static func check(prefix: String, moveControls: Set<String>,
                              reference: (Int, String, Bool, String) -> Int) {
        let levels: [String] = [prefix + "-001", prefix + "-002", prefix + "-003"]
        for step in 0...4 {
            for control in controls {
                for solved in [false, true] {
                    for level in levels {
                        let shared: Int = GuideTutorialSteps.advance(
                            step: step, control: control, moveControls: moveControls, solved: solved,
                            levelID: level, first: levels[0], second: levels[1])
                        #expect(shared == reference(step, control, solved, level),
                                "\(prefix) step \(step) \(control) solved \(solved) \(level)")
                    }
                }
            }
        }
    }

    @Test func theRuleIsEachPresentersAdvanceTutorial() {
        Self.check(prefix: "ha",
                   moveControls: ["island.tuneMode", "island.tunePhase", "island.setMode", "island.setPhase"],
                   reference: Self.archipelago)
        Self.check(prefix: "rc", moveControls: ["dial.turn", "dial.set", "selector.shift"], reference: Self.ripple)
        Self.check(prefix: "ps", moveControls: ["prism.turn", "prism.set"], reference: Self.prism)
        Self.check(prefix: "hh", moveControls: ["dial.turn", "dial.set"], reference: Self.helix)
    }

    /// A move that is also a solved commit takes steps 0 → 1 → 2 in one call, as the four presenters did.
    @Test func theStepsChainWithinOneCall() {
        #expect(GuideTutorialSteps.advance(step: 0, control: "play.commit", moveControls: ["play.commit"],
                                           solved: true, levelID: "x-001", first: "x-001", second: "x-002") == 2)
        #expect(GuideTutorialSteps.advance(step: 1, control: "play.commit", moveControls: [], solved: true,
                                           levelID: "x-001", first: "x-001", second: "x-002") == 2)
        #expect(GuideTutorialSteps.advance(step: 2, control: "play.commit", moveControls: [], solved: false,
                                           levelID: "x-002", first: "x-001", second: "x-002") == 2)
        #expect(GuideTutorialSteps.advance(step: 4, control: "dial.turn", moveControls: ["dial.turn"], solved: true,
                                           levelID: "x-001", first: "x-001", second: "x-002") == 4)
    }
}
