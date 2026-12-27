// ColorVaultsTutorial — feature R03-G16-07 T-R03G1607-007 (agent A) (FR-R03G1607-001, 002; SC-R03G1607-001; US1;
// data-model.md §Core values, §State transitions; contracts/core.md). The Color Vaults tutorial on the shared
// `TutorialContract` (VisualCoreSimulation): 4 steps — `turn` (any accepted gate turn), `check` (solve cv-001), `ring`
// (solve cv-002), `free` (acknowledge) — their texts, the restore of a stored step and the idea cards of 8 levels.
//
// Event mapping (the caller applies it): an accepted `turn` → `.moved` (`VaultTutorial.event(for:)`); a solve of level
// id → `.solved(id)`; the acknowledge control → `.acknowledged`. Undo, redo, restart and commit map to nothing (the
// caller reports a commit that solves as the solve). A refused turn, a drag on a pinned gate and a sweep brought back
// to 0 are not passed in, so none of them completes or reverses a step. A stored step is restored by the shared
// `TutorialContractProgress.restored`, which replays the canonical events. Instructions show only on cv-001 and cv-002
// and only while the tutorial setting is on. An idea card shows the catalog note of its level until the progress
// records it as seen; the notes come from the shared `LevelProgress.cardNotes(catalogNotes:)` over the bundled
// curriculum. Fixed strings and the bundled catalog only; no clock, no random source.
import VisualCoreSimulation

/// The Color Vaults tutorial: the contract, its texts, restore, the action-to-event mapping and the idea cards.
///
/// Range: 4 steps and 8 cards. Cost: see each member. Deterministic.
public enum VaultTutorial {
    /// The levels on which tutorial instructions appear: cv-001 and cv-002.
    static let tutorialLevels: [String] = ["cv-001", "cv-002"]

    /// The step texts by step id (data-model.md §Core values).
    static let texts: [String: String] = [
        "turn": "Sweep round a gate to turn it one hue, or select it and use the arrows.",
        "check": "When the chamber shows the hue marked above it, press Check.",
        "ring": "A gate turns both ways and never stops: take the shorter way round.",
        "free": "Undo, Redo and Restart are free; only turns use moves.",
    ]

    /// The contract `color-vaults-basics` with the steps `turn` (`.move`), `check` (`.solveLevel("cv-001")`), `ring`
    /// (`.solveLevel("cv-002")`) and `free` (`.acknowledge`); text keys "color-vaults.tutorial.<step id>".
    ///
    /// Range: fixed. Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty and
        // the four step ids are unique, so none of the initialisers can throw and the force-try cannot trap.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "turn", textKey: "color-vaults.tutorial.turn", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "color-vaults.tutorial.check",
                                      condition: .solveLevel("cv-001")),
            try! TutorialContractStep(id: "ring", textKey: "color-vaults.tutorial.ring",
                                      condition: .solveLevel("cv-002")),
            try! TutorialContractStep(id: "free", textKey: "color-vaults.tutorial.free", condition: .acknowledge),
        ]
        return try! TutorialContract(id: "color-vaults-basics", steps: steps)
    }()

    /// The 8 idea-card levels, sorted (``VaultLevelRules/cardIDs``).
    ///
    /// Range: fixed. Cost: O(1) after the first read. Deterministic.
    public static let cardLevels: [String] = VaultLevelRules.cardIDs

    /// The events that complete steps 0 … 3 in order.
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("cv-001"), .solved("cv-002"), .acknowledged]

    /// The catalog notes of the card levels by id: the shared `LevelProgress.cardNotes(catalogNotes:)` over the bundled
    /// curriculum's notes in catalog order, read once. A curriculum that does not load (a damaged bundle) gives no
    /// notes, so no card is shown rather than a wrong one.
    static let cardNotes: [String: String] = {
        let catalog: ColorVaultsCurriculum
        do {
            catalog = try ColorVaultsCurriculum.load()
        } catch {
            return [:]
        }
        return VaultProgress.cardNotes(catalogNotes: catalog.entries.map(\.note))
    }()

    /// The text of step `stepID`, or "" for an id that is not one of the 4 steps.
    ///
    /// Range: any id. Cost: O(1). Deterministic.
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// The tutorial event of an accepted action: a gate `turn` is a move (`.moved`); `undo`, `redo`, `restart` and
    /// `commit` give nil (a commit that solves is reported by the caller as `.solved(levelID)`). Pass only actions the
    /// play accepted: a refused turn is not a move.
    ///
    /// Range: any action. Cost: O(1). Deterministic.
    public static func event(for action: ColorVaultsAction) -> TutorialEvent? {
        switch action {
        case .turn: .moved
        case .undo, .redo, .restart, .commit: nil
        }
    }

    /// The tutorial progress on step `step`: the first `step` canonical events replayed into a fresh progress. A step
    /// below 0 gives step 0; 4 and above give the finished progress.
    ///
    /// Range: any integer. Cost: O(steps), at most 4 events. Deterministic.
    public static func restore(step: Int) -> TutorialContractProgress {
        TutorialContractProgress.restored(contract: contract, events: canonicalEvents, step: step)
    }

    /// The instruction to show: the current step's text on cv-001 or cv-002 while `enabled`; nil on other levels, when
    /// disabled, when finished or for another contract's progress (FR-R03G1607-001).
    ///
    /// Range: any progress and level id. Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        progress.instruction(in: contract, levels: tutorialLevels, levelID: levelID, enabled: enabled,
                             text: { text(stepID: $0) })
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is a card
    /// level, `progress` has not recorded the card as seen and `enabled` is true; else nil (FR-R03G1607-002). The
    /// caller records the card with `VaultProgress.markCardSeen(_:)` once shown.
    ///
    /// Range: any level id. Cost: O(cards), plus one curriculum load on the first call. Deterministic.
    public static func ideaCard(levelID: String, progress: VaultProgress, enabled: Bool) -> String? {
        progress.ideaCard(levelID: levelID, notes: cardNotes, enabled: enabled)
    }
}
