// GuideTutorialStateTests — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q1; contract
// specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). Written before the code it proves, over a
// test-only tutorial (`TutorText`, levels "tu-001" … "tu-003", idea card on "tu-003") declared here:
// - `instruction` is `Text.instruction` of `Text.restore(step:)` for every step, level and switch;
// - `card` hides a dismissed card and is `Text.ideaCard` otherwise;
// - `acknowledge` dismisses a shown card, finishes step 3 (to 4) and otherwise does nothing, returning the decision;
// - `follow` keeps the larger step; `advance` is `GuideTutorialSteps.advance` with the init's controls and levels;
// - a scripted session gives, after every operation, the same step, instruction, card and "nothing" decisions as a
//   verbatim copy of Harmonic Archipelago's presenter lines (`tutorialStep`, `dismissedCards`, `acknowledge`,
//   `advanceTutorial`, the first lines of `showGuide`), the five presenters' lines being the same.
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreSimulation

// MARK: - The test-only tutorial

/// The progression rules of the tutorial test: "tu-001" … "tu-003" in one band, the idea card on "tu-003".
enum TutorRules: LevelProgressRules {
    static var idPrefix: String { "tu-" }
    static var levelCount: Int { 3 }
    static var perBand: Int { 3 }
    static var bandOpening: Int { 2 }
    static var finishedStep: Int { 4 }
    static var cardIDs: [String] { ["tu-003"] }
    static var reasonCode: String { "tt-g10.progress" }
    static var completeHeader: String { "Every test level solved" }
}

/// A four-step tutorial in the round-three shape: `move` (any move), `check` (solve tu-001), `back` (solve tu-002),
/// `free` (acknowledge); instructions on tu-001 and tu-002; one idea card.
enum TutorText: PuzzleTutorialText {
    /// The levels that show instructions.
    static let levels: [String] = ["tu-001", "tu-002"]
    /// The step texts by step id.
    static let texts: [String: String] = ["move": "Move once.", "check": "Solve one.", "back": "Solve two.",
                                          "free": "Undo is free."]
    /// The card notes by level id.
    static let notes: [String: String] = ["tu-003": "A new idea."]
    /// The canonical events of steps 0 … 3.
    static let events: [TutorialEvent] = [.moved, .solved("tu-001"), .solved("tu-002"), .acknowledged]
    /// The contract. The ids are slugs, the text keys short and the levels named, so no initializer can throw.
    static let contract: TutorialContract = {
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "move", textKey: "tutor.move", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "tutor.check", condition: .solveLevel("tu-001")),
            try! TutorialContractStep(id: "back", textKey: "tutor.back", condition: .solveLevel("tu-002")),
            try! TutorialContractStep(id: "free", textKey: "tutor.free", condition: .acknowledge),
        ]
        return try! TutorialContract(id: "tutor-basics", steps: steps)
    }()

    static func restore(step: Int) -> TutorialContractProgress {
        TutorialContractProgress.restored(contract: contract, events: events, step: step)
    }

    static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        progress.instruction(in: contract, levels: levels, levelID: levelID, enabled: enabled,
                             text: { (id: String) -> String in texts[id] ?? "" })
    }

    static func ideaCard(levelID: String, progress: LevelProgress<TutorRules>, enabled: Bool) -> String? {
        progress.ideaCard(levelID: levelID, notes: notes, enabled: enabled)
    }
}

// MARK: - The presenter reference

/// Harmonic Archipelago's presenter lines (2026-12-06), verbatim apart from the core's values and the tutorial type.
private struct PresenterReference {
    var tutorialStep: Int = 0
    var dismissedCards: Set<String> = []
    var said: [String] = []

    mutating func follow(progress: LevelProgress<TutorRules>) {
        tutorialStep = max(tutorialStep, progress.tutorialStep)
    }

    func guideLines(levelID: String, progress: LevelProgress<TutorRules>,
                    enabled: Bool) -> (instruction: String?, card: String?) {
        let instruction: String? = TutorText.instruction(
            progress: TutorText.restore(step: tutorialStep), levelID: levelID, enabled: enabled)
        var card: String?
        if !dismissedCards.contains(levelID) {
            card = TutorText.ideaCard(levelID: levelID, progress: progress, enabled: enabled)
        }
        return (instruction, card)
    }

    mutating func advanceTutorial(after control: String, solved: Bool, levelID: String) {
        tutorialStep = GuideTutorialSteps.advance(step: tutorialStep, control: control,
                                                  moveControls: GuideTutorialStateTests.moves, solved: solved,
                                                  levelID: levelID, first: "tu-001", second: "tu-002")
    }

    mutating func acknowledge(levelID: String, progress: LevelProgress<TutorRules>, enabled: Bool) {
        let card: String? = TutorText.ideaCard(levelID: levelID, progress: progress, enabled: enabled)
        switch GuideAcknowledgement.decide(cardShown: card != nil, cardDismissed: dismissedCards.contains(levelID),
                                           tutorialStep: tutorialStep) {
        case .dismissCard:
            dismissedCards.insert(levelID)
        case .finishTutorial:
            tutorialStep = GuideAcknowledgement.lastTutorialStep + 1
        case .nothing:
            said.append("nothing")
            return
        }
    }
}

@Suite struct GuideTutorialStateTests {
    /// The test game's move controls.
    static let moves: Set<String> = ["tile.turn", "tile.set"]
    /// Every level id the tests read, the tutorial's two, the card level and one outside the catalog.
    static let levelIDs: [String] = ["tu-001", "tu-002", "tu-003", "zz-001"]

    /// A fresh state over the test tutorial.
    private static func fresh() -> GuideTutorialState<TutorText> {
        GuideTutorialState<TutorText>(moveControls: moves, first: "tu-001", second: "tu-002")
    }

    /// The state after `follow` of a progress on step `step`.
    private static func onStep(_ step: Int) -> GuideTutorialState<TutorText> {
        var state: GuideTutorialState<TutorText> = fresh()
        state.follow(LevelProgress<TutorRules>.fresh.setTutorialStep(step))
        return state
    }

    @Test func freshStateIsStepZeroWithNoDismissedCard() {
        let state: GuideTutorialState<TutorText> = Self.fresh()
        #expect(state.step == 0)
        #expect(state.dismissedCards.isEmpty)
        #expect(state.moveControls == Self.moves)
        #expect(state.first == "tu-001")
        #expect(state.second == "tu-002")
    }

    @Test func instructionIsTheTextOfTheRestoredStep() {
        for step in 0...4 {
            let state: GuideTutorialState<TutorText> = Self.onStep(step)
            #expect(state.step == step)
            for levelID in Self.levelIDs {
                for enabled in [true, false] {
                    let expected: String? = TutorText.instruction(progress: TutorText.restore(step: step),
                                                                  levelID: levelID, enabled: enabled)
                    #expect(state.instruction(levelID: levelID, enabled: enabled) == expected,
                            "step \(step) \(levelID) \(enabled)")
                }
            }
        }
        #expect(Self.onStep(0).instruction(levelID: "tu-001", enabled: true) == "Move once.")
        #expect(Self.onStep(2).instruction(levelID: "tu-002", enabled: true) == "Solve two.")
        #expect(Self.onStep(4).instruction(levelID: "tu-001", enabled: true) == nil)
        #expect(Self.onStep(0).instruction(levelID: "tu-003", enabled: true) == nil)
        #expect(Self.onStep(0).instruction(levelID: "tu-001", enabled: false) == nil)
    }

    @Test func followKeepsTheLargerStep() {
        var state: GuideTutorialState<TutorText> = Self.onStep(3)
        state.follow(LevelProgress<TutorRules>.fresh.setTutorialStep(1))
        #expect(state.step == 3)
        state.follow(LevelProgress<TutorRules>.fresh.setTutorialStep(4))
        #expect(state.step == 4)
    }

    @Test func cardIsHiddenOnlyOnceDismissed() {
        let progress: LevelProgress<TutorRules> = .fresh
        var state: GuideTutorialState<TutorText> = Self.fresh()
        #expect(state.card(levelID: "tu-003", progress: progress, enabled: true) == "A new idea.")
        #expect(state.card(levelID: "tu-003", progress: progress, enabled: false) == nil)
        #expect(state.card(levelID: "tu-003", progress: progress.markCardSeen("tu-003"), enabled: true) == nil)
        #expect(state.card(levelID: "tu-001", progress: progress, enabled: true) == nil)
        #expect(state.acknowledge(levelID: "tu-003", progress: progress, enabled: true) == .dismissCard)
        #expect(state.dismissedCards == ["tu-003"])
        #expect(state.card(levelID: "tu-003", progress: progress, enabled: true) == nil)
    }

    @Test func acknowledgeDismissesFinishesOrDoesNothing() {
        let progress: LevelProgress<TutorRules> = .fresh
        var state: GuideTutorialState<TutorText> = Self.fresh()
        #expect(state.acknowledge(levelID: "tu-001", progress: progress, enabled: true) == .nothing)
        #expect(state.step == 0)
        #expect(state.dismissedCards.isEmpty)
        #expect(state.acknowledge(levelID: "tu-003", progress: progress, enabled: true) == .dismissCard)
        #expect(state.acknowledge(levelID: "tu-003", progress: progress, enabled: true) == .nothing)
        var last: GuideTutorialState<TutorText> = Self.onStep(3)
        #expect(last.acknowledge(levelID: "tu-003", progress: progress, enabled: true) == .dismissCard)
        #expect(last.step == 3, "a shown card is dismissed before the tutorial finishes")
        #expect(last.acknowledge(levelID: "tu-003", progress: progress, enabled: true) == .finishTutorial)
        #expect(last.step == 4)
        #expect(last.acknowledge(levelID: "tu-002", progress: progress, enabled: true) == .nothing)
        #expect(last.step == 4)
    }

    @Test func advanceIsTheSharedStepRule() {
        let controls: [String] = ["tile.turn", "tile.set", "play.commit", "play.undo", "level.open", "hint.next"]
        for step in 0...4 {
            for control in controls {
                for solved in [true, false] {
                    for levelID in Self.levelIDs {
                        var state: GuideTutorialState<TutorText> = Self.onStep(step)
                        state.advance(after: control, solved: solved, levelID: levelID)
                        let expected: Int = GuideTutorialSteps.advance(
                            step: step, control: control, moveControls: Self.moves, solved: solved,
                            levelID: levelID, first: "tu-001", second: "tu-002")
                        #expect(state.step == expected, "\(step) \(control) \(solved) \(levelID)")
                    }
                }
            }
        }
    }

    @Test func scriptedSessionMatchesThePresenterLines() {
        /// One operation of the script: follow a stored step, an accepted control, or an acknowledge press.
        enum Operation {
            case follow(Int)
            case accepted(String, solved: Bool, level: String)
            case acknowledge(level: String, seen: Bool)
        }
        let script: [Operation] = [
            .acknowledge(level: "tu-001", seen: false),
            .accepted("play.undo", solved: false, level: "tu-001"),
            .accepted("tile.turn", solved: false, level: "tu-001"),
            .accepted("play.commit", solved: true, level: "tu-001"),
            .acknowledge(level: "tu-003", seen: false),
            .acknowledge(level: "tu-003", seen: false),
            .acknowledge(level: "tu-003", seen: true),
            .follow(1),
            .accepted("play.commit", solved: true, level: "tu-002"),
            .acknowledge(level: "tu-002", seen: false),
            .acknowledge(level: "tu-002", seen: false),
            .follow(2),
            .accepted("tile.set", solved: false, level: "tu-001"),
        ]
        var reference: PresenterReference = PresenterReference()
        var state: GuideTutorialState<TutorText> = Self.fresh()
        var nothing: Int = 0
        for (index, operation) in script.enumerated() {
            var progress: LevelProgress<TutorRules> = .fresh
            switch operation {
            case .follow(let step):
                progress = progress.setTutorialStep(step)
                reference.follow(progress: progress)
                state.follow(progress)
            case .accepted(let control, let solved, let level):
                reference.advanceTutorial(after: control, solved: solved, levelID: level)
                state.advance(after: control, solved: solved, levelID: level)
            case .acknowledge(let level, let seen):
                if seen { progress = progress.markCardSeen(level) }
                reference.acknowledge(levelID: level, progress: progress, enabled: true)
                if state.acknowledge(levelID: level, progress: progress, enabled: true) == .nothing { nothing += 1 }
            }
            #expect(state.step == reference.tutorialStep, "step after operation \(index)")
            #expect(state.dismissedCards == reference.dismissedCards, "cards after operation \(index)")
            #expect(nothing == reference.said.count, "nothing decisions after operation \(index)")
            for levelID in Self.levelIDs {
                for enabled in [true, false] {
                    let lines: (instruction: String?, card: String?) = reference.guideLines(
                        levelID: levelID, progress: progress, enabled: enabled)
                    #expect(state.instruction(levelID: levelID, enabled: enabled) == lines.instruction)
                    #expect(state.card(levelID: levelID, progress: progress, enabled: enabled) == lines.card)
                }
            }
        }
        #expect(state.step == 4)
        #expect(nothing == 4)
    }
}
