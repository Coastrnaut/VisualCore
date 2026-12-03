// HarmonicHelixTutorial — feature R03-G01-07 T-R03G0107-006 (agent A) (FR-R03G0107-001, 002, 012; SC-R03G0107-001;
// US1; research D4; data-model.md §HelixTutorial; contract
// specs/r03-g01-07-onboarding-progression-and-accessib/contracts/guide.md). The Harmonic Helix tutorial on the shared
// `TutorialContract` (VisualCoreSimulation): 4 steps — `turn` (any move), `check` (solve hh-001), `order` (solve
// hh-002), `free` (acknowledge) — their texts, the restore of a stored step and the idea cards of the 8 authored
// levels that introduce a new idea.
//
// Event mapping (the caller applies it): an accepted `turn` or `set` → `.moved`; a solve of level id → `.solved(id)`;
// the acknowledge control → `.acknowledged`. Undo, redo, restart, commits that do not solve and refused actions map to
// nothing, so they never complete or reverse a step. The shared progress has no initialiser for a later step, so a
// stored step n (0 … 4) is restored by replaying the first n canonical events into a fresh progress (research D4);
// each event meets exactly its step's condition. Instructions show only on hh-001 and hh-002 and only while the
// tutorial setting is on; an idea card shows the catalog note of its level until the progress records it as seen.
// Fixed strings and the bundled catalog only; no clock, no random source.
import Foundation
import VisualCoreSimulation

/// The Harmonic Helix tutorial: the contract, its texts, restore and the idea cards. Deterministic.
public enum HelixTutorial {
    /// The levels on which tutorial instructions appear: hh-001 and hh-002.
    static let tutorialLevels: [String] = ["hh-001", "hh-002"]

    /// The step texts by step id (spec US1).
    static let texts: [String: String] = [
        "turn": "Drag the glowing spiral along the braid to turn its dial.",
        "check": "Thread the ring, then press Check.",
        "order": "A spiral threads its rings in order, from the bottom up.",
        "free": "Undo, Redo and Restart are free; only turns use moves.",
    ]

    /// The contract `harmonic-helix-basics` with the steps `turn` (`.move`), `check` (`.solveLevel("hh-001")`),
    /// `order` (`.solveLevel("hh-002")`) and `free` (`.acknowledge`); text keys "harmonic-helix.tutorial.<step id>".
    ///
    /// Cost: built once. Deterministic.
    public static let contract: TutorialContract = {
        // Every id is a lowercase slug, every text key has 1 … 128 characters, both level identities are non-empty
        // and the four step ids are unique, so none of the initialisers can throw; the force-try cannot trap, and
        // HarmonicHelixTutorialTests pins the resulting contract.
        let steps: [TutorialContractStep] = [
            try! TutorialContractStep(id: "turn", textKey: "harmonic-helix.tutorial.turn", condition: .move),
            try! TutorialContractStep(id: "check", textKey: "harmonic-helix.tutorial.check",
                                      condition: .solveLevel("hh-001")),
            try! TutorialContractStep(id: "order", textKey: "harmonic-helix.tutorial.order",
                                      condition: .solveLevel("hh-002")),
            try! TutorialContractStep(id: "free", textKey: "harmonic-helix.tutorial.free", condition: .acknowledge),
        ]
        return try! TutorialContract(id: "harmonic-helix-basics", steps: steps)
    }()

    /// The 8 idea-card levels (authored levels whose idea is not `oneDial` or `ringOrder`), sorted: hh-021, hh-022,
    /// hh-041, hh-042, hh-061, hh-062, hh-081, hh-082.
    public static let cardLevels: [String] = HelixProgress.cardIDs

    /// The events that complete steps 0 … 3 in order (research D4).
    static let canonicalEvents: [TutorialEvent] = [.moved, .solved("hh-001"), .solved("hh-002"), .acknowledged]

    /// The catalog notes of the 8 card levels by id, read once from the bundled catalog (entry n − 1 of level n). An
    /// unreadable catalog (a damaged bundle) gives no notes, so no card is shown rather than a wrong one.
    static let cardNotes: [String: String] = {
        guard let catalog = try? HelixCurriculum.load() else { return [:] }
        var notes: [String: String] = [:]
        for id in cardLevels {
            guard let number = HelixProgress.number(of: id), number - 1 < catalog.entries.count,
                  let note = catalog.entries[number - 1].note else { continue }
            notes[id] = note
        }
        return notes
    }()

    /// The text of step `stepID` (spec US1), or "" for an id that is not one of the 4 steps. Cost: O(1).
    public static func text(stepID: String) -> String {
        texts[stepID] ?? ""
    }

    /// A progress on step `step`: the first `step` canonical events replayed into a fresh progress (research D4).
    /// A step below 0 gives step 0; above 4 gives the finished progress.
    ///
    /// Cost: O(step). Deterministic.
    public static func restore(step: Int) -> TutorialContractProgress {
        var progress: TutorialContractProgress = TutorialContractProgress(contract: contract)
        let count: Int = min(max(step, 0), canonicalEvents.count)
        for index in 0..<count { progress.apply(canonicalEvents[index], in: contract) }
        return progress
    }

    /// The instruction to show: the current step's text on hh-001 or hh-002 while `enabled`; nil on other levels,
    /// when disabled, when finished or for another contract's progress.
    ///
    /// Cost: O(1). Deterministic.
    public static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String? {
        guard enabled, tutorialLevels.contains(levelID) else { return nil }
        guard let step = progress.currentStep(in: contract) else { return nil }
        return text(stepID: step.id)
    }

    /// The idea card to show when level `levelID` opens: its catalog note (at most 80 characters) when it is one of
    /// the 8 card levels, `progress` has not recorded the card as seen and `enabled` is true; else nil. The caller
    /// records the card with ``HelixProgress/markCardSeen(_:)`` once shown.
    ///
    /// Cost: O(cards). Deterministic.
    public static func ideaCard(levelID: String, progress: HelixProgress, enabled: Bool) -> String? {
        guard enabled, cardLevels.contains(levelID), !progress.cards.contains(levelID) else { return nil }
        return cardNotes[levelID]
    }
}
