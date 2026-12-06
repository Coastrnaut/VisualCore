// PrismSymphonyTutorial+Text — feature R03-G06-10 T-R03G0610-007 (research R2 Q1; contract
// specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). Prism Symphony's tutorial adopts the shared
// `PuzzleTutorialText` (VisualCoreExperience) with its existing `restore(step:)`, `instruction(progress:levelID:
// enabled:)` and `ideaCard(levelID:progress:enabled:)`, so the presenter's tutorial step and dismissed idea cards are
// the shared `GuideTutorialState<PrismTutorial>`. No new member, word or behaviour; no clock, no random source.
import VisualCoreExperience

/// The Prism Symphony tutorial's texts as the shared `PuzzleTutorialText`: its rules are ``PrismLevelRules`` (the
/// progress type of ``PrismTutorial/ideaCard(levelID:progress:enabled:)``).
extension PrismTutorial: PuzzleTutorialText {
    /// The progression rules whose progress holds the seen idea cards: ``PrismLevelRules``.
    public typealias Rules = PrismLevelRules
}
