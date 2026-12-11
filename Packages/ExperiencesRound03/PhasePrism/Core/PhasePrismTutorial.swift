// PhasePrismTutorial — feature R03-G08-07 T-R03G0807-008 (agent B) (FR-R03G0807-001, 002; SC-R03G0807-001; US1;
// edge cases "tutorial during a refused action", "undo, redo, restart and commit in the tutorial", "leaving level 1
// mid-tutorial"; research D7; contracts/guide.md §PhasePrismCore). The Phase Prism tutorial on the shared
// `TutorialContract` (VisualCoreSimulation): 4 steps — `turn` (any accepted turn), `check` (solve pp-001), `back`
// (solve pp-002), `free` (acknowledge) — their texts, the restore of a stored step and the idea cards of the 8 authored
// levels that introduce a new idea.
//
// Event mapping (the caller applies it): an accepted `phase` or `harmonic` turn → `.moved`
// (`PrismTutorial.event(for:)`); a solve of level id → `.solved(id)`; the acknowledge control → `.acknowledged`. Undo,
// redo, restart and commit map to nothing (a commit that solves is reported by the caller as the solve), and a refused
// turn (a fixed chamber, a locked harmonic, a spent budget), or a gesture the interaction stops before sending, is not
// passed in, so none of them completes or reverses a step. A stored step n (0 … 4) is restored by the shared
// `TutorialContractProgress.restored`, which replays the first n canonical events; each event meets exactly its step's
// condition. Instructions show only on pp-001 and pp-002 and only while the tutorial setting is on; a step left mid-way
// on pp-001 resumes the next time pp-001 or pp-002 opens. An idea card shows the catalog note of its level until the
// progress records it as seen; the notes come from the shared `LevelProgress.cardNotes(catalogNotes:)` over the bundled
// curriculum. Fixed strings and the bundled catalog only; no clock, no random source. Modelled on Bessel Fountain's
// tutorial (R03-G07-07).
import Foundation
import VisualCoreSimulation

/// The Phase Prism tutorial: the contract, its texts, restore, the action-to-event mapping and the idea cards.
/// Deterministic.
public enum PrismTutorial {
    /// The levels on which tutorial instructions appear: pp-001 and pp-002.
    static let tutorialLevels: [String] = ["pp-001", "pp-002"]

    /// The step texts by step id (spec US1 scenarios 1 … 3).
    static let texts: [String: String] = [
        "turn": "Sweep around a chamber to turn its dial, or select it and use the arrows.",
        "check": "When every gold ring is full and every cage dark, press Check.",
        "back": "Dials turn both ways: one step back can beat three forward.",
        "free": "Undo, Redo and Restart are free; only turns use moves.",
    ]

    /// The contract `phase-prism-basics` with the steps `turn` (`.move`), `check` (`.solveLevel("pp-001")`), `back`
    /// (`.solveLevel("pp-002")`) and `free` (`.acknowledge`); text keys "phase-prism.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // PhasePrismTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "turn", textKey: "phase-prism.tutorial.turn", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "phase-prism.tutorial.check",
                                      condition: .solveLevel("pp-001")),
            try! TutorialContractStep(id: "back", textKey: "phase-prism.tutorial.back",
                                      condition: .solveLevel("pp-002")),
            try! TutorialContractStep(id: "free", textKey: "phase-prism.tutorial.free",
                                      condition: .acknowledge),
        ]
        return try! TutorialContract(id: "phase-prism-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `beads` or `turnBack`), sorted: pp-021, pp-022,
    /// pp-041, pp-042, pp-061, pp-062, pp-081, pp-082 (``PrismLevelRules/cardIDs``).
    public static let cardLevels: [String] = PrismLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("pp-001"), .solved("pp-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id: the shared `LevelProgress.cardNotes(catalogNotes:)` over the
    /// bundled curriculum's notes in catalog order (entry index i is level pp-(i + 1)), read once. An unreadable
    /// catalog (a damaged bundle) gives no notes, so no card is shown rather than a wrong one.
    static let cardNotes: [String: String] = {
        let catalog: PrismCurriculum
        do {
            catalog = try PrismCurriculum.load()
        } catch {
            return [:]
        }
        return PrismProgress.cardNotes(catalogNotes: catalog.entries.map(\.note))
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    /// Deterministic.
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action: a `phase` or `harmonic` turn is a move (`.moved`); `undo`, `redo`,
    /// `restart` and `commit` give nil (they are not moves; a commit that solves is reported by the caller as
    /// `.solved(levelID)`). Pass only actions the play accepted: a refused turn is not a move (spec edge cases).
    ///
    /// Range: any action. Cost: O(1). Deterministic.
    public static func event(for action: PhasePrismAction) -> TutorialEvent? {
        switch action {
        case .phase, .harmonic: .moved
        case .undo, .redo, .restart, .commit: nil
        }
    }

    /// A progress on step `step`: the first `step` canonical events replayed into a fresh progress (research D7).
    /// A step below 0 gives step 0; above 4 gives the finished progress.
    ///
    /// Range: any integer. Cost: O(step). Deterministic.
    public static func restore(step: Int) -> TutorialContractProgress {
        TutorialContractProgress.restored(contract: contract, events: canonicalEvents, step: step)
    }

    /// The instruction to show: the current step's text on pp-001 or pp-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress (FR-R03G0807-001).
    ///
    /// Range: any progress and level id. Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        progress.instruction(in: contract, levels: tutorialLevels, levelID: levelID, enabled: enabled,
                             text: { text(stepID: $0) })
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil
    /// (FR-R03G0807-002). The caller records the card with `PrismProgress.markCardSeen(_:)` once shown.
    ///
    /// Range: any level id. Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: PrismProgress, enabled: Bool) -> String? {
        progress.ideaCard(levelID: levelID, notes: cardNotes, enabled: enabled)
    }
}
