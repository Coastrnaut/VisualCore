// HarmonicArchipelagoTutorial — feature R03-G04-07 T-R03G0407-008 (agent C) (FR-R03G0407-001, 002; SC-R03G0407-001;
// US1; edge cases "tutorial during a refused action", "undo, redo, restart and commit in the tutorial", "leaving level
// 1 mid-tutorial"; research D7; contract specs/r03-g04-07-onboarding-progression-and-accessib/contracts/guide.md
// §Harmonic Archipelago Core). The Harmonic Archipelago tutorial on the shared `TutorialContract`
// (VisualCoreSimulation): 4 steps — `tune` (any move), `check` (solve ha-001), `back` (solve ha-002), `free`
// (acknowledge) — their texts, the restore of a stored step and the idea cards of the 8 authored levels that introduce
// a new idea.
//
// Event mapping (the caller applies it): an accepted `tuneMode`, `tunePhase`, `setMode` or `setPhase` → `.moved`
// (`ArchipelagoTutorial.event(for:)`); a solve of level id → `.solved(id)`; the acknowledge control → `.acknowledged`.
// Undo, redo, restart and commit map to nothing (a commit that solves is reported by the caller as the solve), and a
// refused action is not passed in, so none of them completes or reverses a step. The shared progress has no
// initialiser for a later step, so a stored step n (0 … 4) is restored by replaying the first n canonical events into
// a fresh progress; each event meets exactly its step's condition. Instructions show only on ha-001 and ha-002 and
// only while the tutorial setting is on; a step left mid-way on ha-001 resumes the next time ha-001 or ha-002 opens.
// An idea card shows the catalog note of its level until the progress records it as seen. Fixed strings and the
// bundled catalog only; no clock, no random source. Modelled on Prism Symphony's tutorial (R03-G03-07).
//
// Feature R03-G06-07 T-R03G0607-007 (agent H2) (research D2; contracts/guide.md §L2): the card-notes loader delegates
// to the shared `LevelProgress.cardNotes(catalogNotes:)` (VisualCoreSimulation); the notes, cards and texts are
// unchanged.
import Foundation
import VisualCoreSimulation

/// The Harmonic Archipelago tutorial: the contract, its texts, restore, the action-to-event mapping and the idea
/// cards. Deterministic.
public enum ArchipelagoTutorial {
    /// The levels on which tutorial instructions appear: ha-001 and ha-002.
    static let tutorialLevels: [String] = ["ha-001", "ha-002"]

    /// The step texts by step id (spec US1 scenarios 1 … 3).
    static let texts: [String: String] = [
        "tune": "Twist an island's crown to shift its wave, or drag its rock to change the wave's shape.",
        "check": "Make the bridge pass both stepping stones in order, then press Check.",
        "back": "Tunes wrap round: one step back can be shorter than three forward.",
        "free": "Undo, Redo and Restart are free; only tunes and sets use moves.",
    ]

    /// The contract `harmonic-archipelago-basics` with the steps `tune` (`.move`), `check` (`.solveLevel("ha-001")`),
    /// `back` (`.solveLevel("ha-002")`) and `free` (`.acknowledge`); text keys
    /// "harmonic-archipelago.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // HarmonicArchipelagoTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "tune", textKey: "harmonic-archipelago.tutorial.tune", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "harmonic-archipelago.tutorial.check",
                                      condition: .solveLevel("ha-001")),
            try! TutorialContractStep(id: "back", textKey: "harmonic-archipelago.tutorial.back",
                                      condition: .solveLevel("ha-002")),
            try! TutorialContractStep(id: "free", textKey: "harmonic-archipelago.tutorial.free",
                                      condition: .acknowledge),
        ]
        return try! TutorialContract(id: "harmonic-archipelago-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `oneBridge` or `tuneBack`), sorted: ha-021, ha-022,
    /// ha-041, ha-042, ha-061, ha-062, ha-081, ha-082 (``ArchipelagoLevelRules/cardIDs``).
    public static let cardLevels: [String] = ArchipelagoLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("ha-001"), .solved("ha-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id, read once from the bundled catalog through the shared
    /// `LevelProgress.cardNotes(catalogNotes:)` (R03-G06-07 L2): the note of catalog entry n − 1 for card level n (the
    /// bundled catalog, pinned by its digest, lists ha-001 … ha-100 in order, so that entry is the one whose level id
    /// is the card id). An unreadable catalog (a damaged bundle) gives no notes, so no card is shown rather than a
    /// wrong one.
    ///
    /// Range: keys ⊆ ``cardLevels``. Cost: one catalog load, built once. Deterministic.
    static let cardNotes: [String: String] = {
        guard let catalog = try? ArchipelagoCurriculum.load() else { return [:] }
        return ArchipelagoProgress.cardNotes(catalogNotes: catalog.entries.map(\.note))
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action: `tuneMode`, `tunePhase`, `setMode` and `setPhase` are moves
    /// (`.moved`); `undo`, `redo`, `restart` and `commit` give nil (they are not moves; a commit that solves is
    /// reported by the caller as `.solved(levelID)`). Pass only actions the play accepted: a refused action is not a
    /// move (spec edge cases).
    ///
    /// Cost: O(1). Deterministic.
    public static func event(for action: HarmonicArchipelagoAction) -> TutorialEvent? {
        switch action {
        case .tuneMode, .tunePhase, .setMode, .setPhase: .moved
        case .undo, .redo, .restart, .commit: nil
        }
    }

    /// A progress on step `step`: the first `step` canonical events replayed into a fresh progress (research D7).
    /// A step below 0 gives step 0; above 4 gives the finished progress.
    ///
    /// Cost: O(step). Deterministic.
    public static func restore(step: Int) -> TutorialContractProgress {
        TutorialContractProgress.restored(contract: contract, events: canonicalEvents, step: step)
    }

    /// The instruction to show: the current step's text on ha-001 or ha-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress (FR-R03G0407-001).
    ///
    /// Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        progress.instruction(in: contract, levels: tutorialLevels, levelID: levelID, enabled: enabled,
                             text: { text(stepID: $0) })
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil
    /// (FR-R03G0407-002). The caller records the card with `ArchipelagoProgress.markCardSeen(_:)` once shown.
    ///
    /// Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: ArchipelagoProgress, enabled: Bool) -> String? {
        progress.ideaCard(levelID: levelID, notes: cardNotes, enabled: enabled)
    }
}
