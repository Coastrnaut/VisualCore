// ColorAlchemySpiresTutorial — feature R03-G05-07 T-R03G0507-006 (agent B) (FR-R03G0507-001, 002; SC-R03G0507-001;
// US1; edge cases "tutorial during a refused action", "undo, redo, restart and commit in the tutorial", "leaving level
// 1 mid-tutorial"; research D7; plan analysis amendment A1; contract
// specs/r03-g05-07-onboarding-progression-and-accessib/contracts/guide.md §Color Alchemy Spires Core). The Color
// Alchemy Spires tutorial on the shared `TutorialContract` (VisualCoreSimulation): 4 steps — `place` (any move),
// `check` (solve cas-001), `lift` (solve cas-002), `free` (acknowledge) — their texts, the restore of a stored step and
// the idea cards of the 8 authored levels that introduce a new idea.
//
// Event mapping (the caller applies it, plan A1): an accepted `place` or `lift` → `.moved`
// (`SpireTutorial.event(for:)`); a solve of level id → `.solved(id)`; the acknowledge control → `.acknowledged`. Undo,
// redo, restart and commit map to nothing (a commit that solves is reported by the caller as the solve), and a refused
// action is not passed in, so none of them completes or reverses a step. The shared progress has no initialiser for a
// later step, so a stored step n (0 … 4) is restored by replaying the first n canonical events into a fresh progress;
// each event meets exactly its step's condition. Instructions show only on cas-001 and cas-002 and only while the
// tutorial setting is on; a step left mid-way on cas-001 resumes the next time cas-001 or cas-002 opens. An idea card
// shows the catalog note of its level until the progress records it as seen. Fixed strings and the bundled catalog
// only; no clock, no random source. Modelled on Harmonic Archipelago's tutorial (R03-G04-07).
//
// Feature R03-G06-07 T-R03G0607-007 (agent H2) (research D2; contracts/guide.md §L2): the card-notes loader delegates
// to the shared `LevelProgress.cardNotes(catalogNotes:)` (VisualCoreSimulation); the notes, cards and texts are
// unchanged.
import Foundation
import VisualCoreSimulation

/// The Color Alchemy Spires tutorial: the contract, its texts, restore, the action-to-event mapping and the idea cards.
/// Deterministic.
public enum SpireTutorial {
    /// The levels on which tutorial instructions appear: cas-001 and cas-002.
    static let tutorialLevels: [String] = ["cas-001", "cas-002"]

    /// The step texts by step id (spec US1 scenarios 1 … 3).
    static let texts: [String: String] = [
        "place": "Drag a disc from the tray onto a plinth, or tap a tray disc and then the plinth.",
        "check": "Make every beam arrive at the hue its receiver shows, then press Check.",
        "lift": "A wrong disc must come off first: drag it back to the tray.",
        "free": "Undo, Redo and Restart are free; only places and lifts use moves.",
    ]

    /// The contract `color-alchemy-spires-basics` with the steps `place` (`.move`), `check`
    /// (`.solveLevel("cas-001")`), `lift` (`.solveLevel("cas-002")`) and `free` (`.acknowledge`); text keys
    /// "color-alchemy-spires.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // ColorAlchemySpiresTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "place", textKey: "color-alchemy-spires.tutorial.place", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "color-alchemy-spires.tutorial.check",
                                      condition: .solveLevel("cas-001")),
            try! TutorialContractStep(id: "lift", textKey: "color-alchemy-spires.tutorial.lift",
                                      condition: .solveLevel("cas-002")),
            try! TutorialContractStep(id: "free", textKey: "color-alchemy-spires.tutorial.free",
                                      condition: .acknowledge),
        ]
        return try! TutorialContract(id: "color-alchemy-spires-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `oneBeam` or `liftFirst`), sorted: cas-021, cas-022,
    /// cas-041, cas-042, cas-061, cas-062, cas-081, cas-082 (``SpireLevelRules/cardIDs``).
    public static let cardLevels: [String] = SpireLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("cas-001"), .solved("cas-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id, read once from the bundled catalog through the shared
    /// `LevelProgress.cardNotes(catalogNotes:)` (R03-G06-07 L2): the note of catalog entry n − 1 for card level n (the
    /// bundled catalog, pinned by its digest, lists cas-001 … cas-100 in order, so that entry is the one whose level
    /// id is the card id). An unreadable catalog (a damaged bundle) gives no notes, so no card is shown rather than a
    /// wrong one.
    ///
    /// Range: keys ⊆ ``cardLevels``. Cost: one catalog load, built once. Deterministic.
    static let cardNotes: [String: String] = {
        let catalog: SpireCurriculum
        do {
            catalog = try SpireCurriculum.load()
        } catch {
            return [:]
        }
        return SpireProgress.cardNotes(catalogNotes: catalog.entries.map(\.note))
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    /// Deterministic.
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action (plan A1): `place` and `lift` are moves (`.moved`); `undo`, `redo`,
    /// `restart` and `commit` give nil (they are not moves; a commit that solves is reported by the caller as
    /// `.solved(levelID)`). Pass only actions the play accepted: a refused action is not a move (spec edge cases).
    ///
    /// Range: any action. Cost: O(1). Deterministic.
    public static func event(for action: ColorAlchemySpiresAction) -> TutorialEvent? {
        switch action {
        case .place, .lift: .moved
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

    /// The instruction to show: the current step's text on cas-001 or cas-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress (FR-R03G0507-001).
    ///
    /// Range: any progress and level id. Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        progress.instruction(in: contract, levels: tutorialLevels, levelID: levelID, enabled: enabled,
                             text: { text(stepID: $0) })
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil
    /// (FR-R03G0507-002). The caller records the card with `SpireProgress.markCardSeen(_:)` once shown.
    ///
    /// Range: any level id. Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: SpireProgress, enabled: Bool) -> String? {
        progress.ideaCard(levelID: levelID, notes: cardNotes, enabled: enabled)
    }
}
