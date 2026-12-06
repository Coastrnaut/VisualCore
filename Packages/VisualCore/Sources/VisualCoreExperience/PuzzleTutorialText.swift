// PuzzleTutorialText — feature R03-G06-10 T-R03G0610-003 (agent B) (FR-R03G0610-012; research R2 Q1; contract
// specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). The three static members every round-three
// tutorial enum already declares with the same signatures (Harmonic Helix's `HelixTutorial`, Ripple Clockwork's
// `ClockTutorial`, Prism Symphony's `PrismTutorial`, Harmonic Archipelago's `ArchipelagoTutorial`, Color Alchemy
// Spires' `SpireTutorial`): the restore of a stored step, the instruction of a step on a level and the idea card of a
// level. A tutorial enum adopts it with an empty conformance in its own Core module (every Core module imports
// VisualCoreExperience); `Rules` is inferred from the progress type of `ideaCard`. `GuideTutorialState` reads it.
// Strings, integers and booleans only; no clock, no random source, no UIKit.
import VisualCoreSimulation

/// The tutorial texts of a round-three puzzle: restore, instruction and idea card (see the file header).
///
/// Every member is pure. Cost: as the conforming tutorial's. Deterministic.
public protocol PuzzleTutorialText {
    /// The progression rules of the game whose progress holds the seen idea cards.
    associatedtype Rules: LevelProgressRules

    /// The tutorial progress on stored step `step` (the first `step` canonical events replayed into a fresh
    /// progress); below 0 gives step 0, past the last gives the finished progress.
    ///
    /// Cost: O(step). Deterministic.
    static func restore(step: Int) -> TutorialContractProgress

    /// The instruction shown on level `levelID`: the current step's text on the tutorial's levels while `enabled`,
    /// else nil (also nil once finished).
    ///
    /// Cost: O(1). Deterministic.
    static func instruction(progress: TutorialContractProgress, levelID: String, enabled: Bool) -> String?

    /// The idea card of level `levelID`: its note when the level is a card level, `progress` has not recorded the
    /// card as seen and `enabled` is true, else nil.
    ///
    /// Cost: O(cards). Deterministic.
    static func ideaCard(levelID: String, progress: LevelProgress<Rules>, enabled: Bool) -> String?
}
