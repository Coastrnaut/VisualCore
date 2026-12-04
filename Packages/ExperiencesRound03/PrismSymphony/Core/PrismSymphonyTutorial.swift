// PrismSymphonyTutorial — feature R03-G03-07 T-R03G0307-009 (agent D) (FR-R03G0307-001, 002; US1; edge cases
// "tutorial during a refused action", "undo, redo, restart and commit in the tutorial", "leaving level 1
// mid-tutorial"; research D8; contract specs/r03-g03-07-onboarding-progression-and-accessib/contracts/guide.md §Prism
// Symphony Core). The Prism Symphony tutorial on the shared `TutorialContract` (VisualCoreSimulation): 4 steps —
// `turn` (any move), `check` (solve ps-001), `back` (solve ps-002), `free` (acknowledge) — their texts, the restore of
// a stored step and the idea cards of the 8 authored levels that introduce a new idea.
//
// Event mapping (the caller applies it): an accepted `turn` or `set` → `.moved` (`PrismTutorial.event(for:)`); a solve
// of level id → `.solved(id)`; the acknowledge control → `.acknowledged`. Undo, redo, restart and commit map to
// nothing (a commit that solves is reported by the caller as the solve), and a refused action is not passed in, so
// none of them completes or reverses a step. The shared progress has no initialiser for a later step, so a stored
// step n (0 … 4) is restored by replaying the first n canonical events into a fresh progress; each event meets
// exactly its step's condition. Instructions show only on ps-001 and ps-002 and only while the tutorial setting is
// on; a step left mid-way on ps-001 resumes the next time ps-001 or ps-002 opens. An idea card shows the catalog note
// of its level until the progress records it as seen. Fixed strings and the bundled catalog only; no clock, no random
// source.
import Foundation
import VisualCoreSimulation

/// The Prism Symphony tutorial: the contract, its texts, restore, the action-to-event mapping and the idea cards.
/// Deterministic.
public enum PrismTutorial {
    /// The levels on which tutorial instructions appear: ps-001 and ps-002.
    static let tutorialLevels: [String] = ["ps-001", "ps-002"]

    /// The step texts by step id (spec US1 scenarios 1 … 3).
    static let texts: [String: String] = [
        "turn": "Drag around a prism to turn it; the voices passing through change hue.",
        "check": "Make the three voices sound the ring's chord, then press Check.",
        "back": "A prism turns both ways: going back round its list can be shorter.",
        "free": "Undo, Redo and Restart are free; only turns and sets use moves.",
    ]

    /// The contract `prism-symphony-basics` with the steps `turn` (`.move`), `check` (`.solveLevel("ps-001")`),
    /// `back` (`.solveLevel("ps-002")`) and `free` (`.acknowledge`); text keys "prism-symphony.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // PrismSymphonyTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "turn", textKey: "prism-symphony.tutorial.turn", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "prism-symphony.tutorial.check",
                                      condition: .solveLevel("ps-001")),
            try! TutorialContractStep(id: "back", textKey: "prism-symphony.tutorial.back",
                                      condition: .solveLevel("ps-002")),
            try! TutorialContractStep(id: "free", textKey: "prism-symphony.tutorial.free", condition: .acknowledge),
        ]
        return try! TutorialContract(id: "prism-symphony-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `oneChord` or `turnBack`), sorted: ps-021, ps-022,
    /// ps-041, ps-042, ps-061, ps-062, ps-081, ps-082 (``PrismLevelRules/cardIDs``).
    public static let cardLevels: [String] = PrismLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("ps-001"), .solved("ps-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id, read once from the bundled catalog (entry n − 1 of level n). An
    /// unreadable catalog (a damaged bundle) gives no notes, so no card is shown rather than a wrong one.
    static let cardNotes: [String: String] = {
        guard let catalog = try? PrismCurriculum.load() else { return [:] }
        var notes: [String: String] = [:]
        for id in cardLevels {
            guard let number = PrismProgress.number(of: id), number - 1 < catalog.entries.count,
                  let note = catalog.entries[number - 1].note else { continue }
            notes[id] = note
        }
        return notes
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action: `turn` and `set` are moves (`.moved`); `undo`, `redo`, `restart` and
    /// `commit` give nil (they are not moves; a commit that solves is reported by the caller as `.solved(levelID)`).
    /// Pass only actions the play accepted: a refused action is not a move (spec edge cases).
    ///
    /// Cost: O(1). Deterministic.
    public static func event(for action: PrismSymphonyAction) -> TutorialEvent? {
        switch action {
        case .turn, .set: .moved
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

    /// The instruction to show: the current step's text on ps-001 or ps-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress (FR-R03G0307-001).
    ///
    /// Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        guard enabled, tutorialLevels.contains(levelID) else { return nil }
        guard let step = progress.currentStep(in: contract) else { return nil }
        return text(stepID: step.id)
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil
    /// (FR-R03G0307-002). The caller records the card with `PrismProgress.markCardSeen(_:)` once shown.
    ///
    /// Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: PrismProgress, enabled: Bool) -> String? {
        guard enabled, cardLevels.contains(levelID), !progress.cards.contains(levelID) else { return nil }
        return cardNotes[levelID]
    }
}
