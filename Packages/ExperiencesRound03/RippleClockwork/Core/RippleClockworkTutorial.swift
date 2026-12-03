// RippleClockworkTutorial — feature R03-G02-07 T-R03G0207-011 (agent D) (FR-R03G0207-001, 002, 012; SC-R03G0207-001;
// US1; edge cases "tutorial during a refused action", "undo, redo, restart and commit", "leaving level 1", "a shift";
// research D8; contract specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §Ripple Clockwork).
// The Ripple Clockwork tutorial on the shared `TutorialContract` (VisualCoreSimulation): 4 steps — `turn` (any move),
// `check` (solve rc-001), `order` (solve rc-002), `free` (acknowledge) — their texts, the restore of a stored step and
// the idea cards of the 8 authored levels that introduce a new idea.
//
// Event mapping (the caller applies it): an accepted `turn`, `set` or `shift` → `.moved` (`ClockTutorial.event(for:)`);
// a solve of level id → `.solved(id)`; the acknowledge control → `.acknowledged`. Undo, redo, restart and commit map
// to nothing (a commit that solves is reported by the caller as the solve), and a refused action is not passed in, so
// none of them completes or reverses a step. The shared progress has no initialiser for a later step, so a stored
// step n (0 … 4) is restored by replaying the first n canonical events into a fresh progress; each event meets
// exactly its step's condition. Instructions show only on rc-001 and rc-002 and only while the tutorial setting is
// on; a step left mid-way on rc-001 resumes the next time rc-001 or rc-002 opens. An idea card shows the catalog note
// of its level until the progress records it as seen. Fixed strings and the bundled catalog only; no clock, no random
// source.
import Foundation
import VisualCoreSimulation

/// The Ripple Clockwork tutorial: the contract, its texts, restore, the action-to-event mapping and the idea cards.
/// Deterministic.
public enum ClockTutorial {
    /// The levels on which tutorial instructions appear: rc-001 and rc-002.
    static let tutorialLevels: [String] = ["rc-001", "rc-002"]

    /// The step texts by step id (spec US1 scenarios 1 … 3).
    static let texts: [String: String] = [
        "turn": "Drag around a gear to turn its dial; the wave point follows.",
        "check": "Bring the wave point into the node, then press Check.",
        "order": "Visit the nodes in order: circle first, then triangle.",
        "free": "Undo, Redo and Restart are free; only turns and shifts use moves.",
    ]

    /// The contract `ripple-clockwork-basics` with the steps `turn` (`.move`), `check` (`.solveLevel("rc-001")`),
    /// `order` (`.solveLevel("rc-002")`) and `free` (`.acknowledge`); text keys "ripple-clockwork.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // RippleClockworkTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "turn", textKey: "ripple-clockwork.tutorial.turn", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "ripple-clockwork.tutorial.check",
                                      condition: .solveLevel("rc-001")),
            try! TutorialContractStep(id: "order", textKey: "ripple-clockwork.tutorial.order",
                                      condition: .solveLevel("rc-002")),
            try! TutorialContractStep(id: "free", textKey: "ripple-clockwork.tutorial.free", condition: .acknowledge),
        ]
        return try! TutorialContract(id: "ripple-clockwork-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `oneDial` or `nodeOrder`), sorted: rc-021, rc-022,
    /// rc-041, rc-042, rc-061, rc-062, rc-081, rc-082 (``ClockLevelRules/cardIDs``).
    public static let cardLevels: [String] = ClockLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("rc-001"), .solved("rc-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id, read once from the bundled catalog (entry n − 1 of level n). An
    /// unreadable catalog (a damaged bundle) gives no notes, so no card is shown rather than a wrong one.
    static let cardNotes: [String: String] = {
        guard let catalog = try? ClockCurriculum.load() else { return [:] }
        var notes: [String: String] = [:]
        for id in cardLevels {
            guard let number = ClockProgress.number(of: id), number - 1 < catalog.entries.count,
                  let note = catalog.entries[number - 1].note else { continue }
            notes[id] = note
        }
        return notes
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action: `turn`, `set` and `shift` are moves (`.moved`); `undo`, `redo`,
    /// `restart` and `commit` give nil (they are not moves; a commit that solves is reported by the caller as
    /// `.solved(levelID)`). Pass only actions the play accepted: a refused action is not a move (spec edge cases).
    ///
    /// Cost: O(1). Deterministic.
    public static func event(for action: RippleClockworkAction) -> TutorialEvent? {
        switch action {
        case .turn, .set, .shift: .moved
        case .undo, .redo, .restart, .commit: nil
        }
    }

    /// A progress on step `step`: the first `step` canonical events replayed into a fresh progress (research D8).
    /// A step below 0 gives step 0; above 4 gives the finished progress.
    ///
    /// Cost: O(step). Deterministic.
    public static func restore(step: Int) -> TutorialContractProgress {
        var progress: TutorialContractProgress = TutorialContractProgress(contract: contract)
        let count: Int = min(max(step, 0), canonicalEvents.count)
        for index in 0..<count { progress.apply(canonicalEvents[index], in: contract) }
        return progress
    }

    /// The instruction to show: the current step's text on rc-001 or rc-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress (FR-R03G0207-001).
    ///
    /// Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        guard enabled, tutorialLevels.contains(levelID) else { return nil }
        guard let step = progress.currentStep(in: contract) else { return nil }
        return text(stepID: step.id)
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil
    /// (FR-R03G0207-002). The caller records the card with `ClockProgress.markCardSeen(_:)` once shown.
    ///
    /// Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: ClockProgress, enabled: Bool) -> String? {
        guard enabled, cardLevels.contains(levelID), !progress.cards.contains(levelID) else { return nil }
        return cardNotes[levelID]
    }
}
