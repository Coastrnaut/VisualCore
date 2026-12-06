// HarmonicHelixTutorial+Text — feature R03-G06-10 T-R03G0610-007 (agent L) (FR-R03G0610-012; research R2 Q1;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). `HelixTutorial` adopts the shared
// `PuzzleTutorialText` (VisualCoreExperience) with its existing `restore(step:)`, `instruction(progress:levelID:
// enabled:)` and `ideaCard(levelID:progress:enabled:)`; `Rules` is `HelixLevelRules`, the rules of ``HelixProgress``.
// The presenter's `GuideTutorialState<HelixTutorial>` reads it. Nothing is added to the tutorial: every text, step and
// card is unchanged. No clock, no random source.
import VisualCoreExperience
import VisualCoreSimulation

/// The Harmonic Helix tutorial's texts for the shared `GuideTutorialState` (see the file header).
extension HelixTutorial: PuzzleTutorialText {
    /// The progression rules of the progress that holds the seen idea cards: `HelixLevelRules`.
    public typealias Rules = HelixLevelRules
}
