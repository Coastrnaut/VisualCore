// BesselFountainTutorial — feature R03-G07-07 T-R03G0707-008 (agent B) (FR-R03G0707-001, 002; SC-R03G0707-001; US1;
// edge cases "tutorial during a refused action", "undo, redo, restart and commit in the tutorial", "leaving level 1
// mid-tutorial"; research D7; contracts/guide.md §BesselFountainCore). The Bessel Fountain tutorial on the shared
// `TutorialContract` (VisualCoreSimulation): 4 steps — `step` (any accepted step), `check` (solve bf-001), `lower`
// (solve bf-002), `free` (acknowledge) — their texts, the restore of a stored step and the idea cards of the 8 authored
// levels that introduce a new idea.
//
// Event mapping (the caller applies it): an accepted `step` → `.moved` (`FountainTutorial.event(for:)`); a solve of
// level id → `.solved(id)`; the acknowledge control → `.acknowledged`. Undo, redo, restart and commit map to nothing (a
// commit that solves is reported by the caller as the solve), and a refused step, or a gesture the interaction stops
// before sending, is not passed in, so none of them completes or reverses a step. A stored step n (0 … 4) is restored
// by the shared `TutorialContractProgress.restored`, which replays the first n canonical events; each event meets
// exactly its step's condition. Instructions show only on bf-001 and bf-002 and only while the tutorial setting is on;
// a step left mid-way on bf-001 resumes the next time bf-001 or bf-002 opens. An idea card shows the catalog note of
// its level until the progress records it as seen; the notes come from the shared
// `LevelProgress.cardNotes(catalogNotes:)` over the bundled curriculum. Fixed strings and the bundled catalog only; no
// clock, no random source. Modelled on Gradient Locksmith's tutorial (R03-G06-07).
import Foundation
import VisualCoreSimulation

/// The Bessel Fountain tutorial: the contract, its texts, restore, the action-to-event mapping and the idea cards.
/// Deterministic.
public enum FountainTutorial {
    /// The levels on which tutorial instructions appear: bf-001 and bf-002.
    static let tutorialLevels: [String] = ["bf-001", "bf-002"]

    /// The step texts by step id (spec US1 scenarios 1 … 3).
    static let texts: [String: String] = [
        "step": "Sweep sideways on an emitter's column to step its level, or select it and use the arrows.",
        "check": "When the crest passes through every crown, press Check.",
        "lower": "A level can go below zero: the sunken wave lifts the outer rings.",
        "free": "Undo, Redo and Restart are free; only steps use moves.",
    ]

    /// The contract `bessel-fountain-basics` with the steps `step` (`.move`), `check` (`.solveLevel("bf-001")`),
    /// `lower` (`.solveLevel("bf-002")`) and `free` (`.acknowledge`); text keys "bessel-fountain.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // BesselFountainTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "step", textKey: "bessel-fountain.tutorial.step", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "bessel-fountain.tutorial.check",
                                      condition: .solveLevel("bf-001")),
            try! TutorialContractStep(id: "lower", textKey: "bessel-fountain.tutorial.lower",
                                      condition: .solveLevel("bf-002")),
            try! TutorialContractStep(id: "free", textKey: "bessel-fountain.tutorial.free",
                                      condition: .acknowledge),
        ]
        return try! TutorialContract(id: "bessel-fountain-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `oneCrown` or `lower`), sorted: bf-021, bf-022,
    /// bf-041, bf-042, bf-061, bf-062, bf-081, bf-082 (``FountainLevelRules/cardIDs``).
    public static let cardLevels: [String] = FountainLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("bf-001"), .solved("bf-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id: the shared `LevelProgress.cardNotes(catalogNotes:)` over the
    /// bundled curriculum's notes in catalog order (entry index i is level bf-(i + 1)), read once. An unreadable
    /// catalog (a damaged bundle) gives no notes, so no card is shown rather than a wrong one.
    static let cardNotes: [String: String] = {
        let catalog: FountainCurriculum
        do {
            catalog = try FountainCurriculum.load()
        } catch {
            return [:]
        }
        return FountainProgress.cardNotes(catalogNotes: catalog.entries.map(\.note))
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    /// Deterministic.
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action: a `step` is a move (`.moved`); `undo`, `redo`, `restart` and
    /// `commit` give nil (they are not moves; a commit that solves is reported by the caller as `.solved(levelID)`).
    /// Pass only actions the play accepted: a refused step is not a move (spec edge cases).
    ///
    /// Range: any action. Cost: O(1). Deterministic.
    public static func event(for action: BesselFountainAction) -> TutorialEvent? {
        switch action {
        case .step: .moved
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

    /// The instruction to show: the current step's text on bf-001 or bf-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress (FR-R03G0707-001).
    ///
    /// Range: any progress and level id. Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        progress.instruction(in: contract, levels: tutorialLevels, levelID: levelID, enabled: enabled,
                             text: { text(stepID: $0) })
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil
    /// (FR-R03G0707-002). The caller records the card with `FountainProgress.markCardSeen(_:)` once shown.
    ///
    /// Range: any level id. Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: FountainProgress, enabled: Bool) -> String? {
        progress.ideaCard(levelID: levelID, notes: cardNotes, enabled: enabled)
    }
}
