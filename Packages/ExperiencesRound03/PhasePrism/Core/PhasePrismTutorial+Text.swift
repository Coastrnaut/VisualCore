// PhasePrismTutorial+Text — feature R03-G08-10 (T-R03G0810-018; FR-R03G0810-002; research R10; contract
// specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md). Phase Prism's tutorial as the shared
// `PuzzleTutorialText` (VisualCoreExperience), so the presenter holds its tutorial step and dismissed idea cards in a
// `GuideTutorialState<PrismTutorial>` through the shared guide wiring (Bessel Fountain's form, R03-G07-10).
// `PrismTutorial` already declares `restore(step:)`, `instruction(progress:levelID:enabled:)` and
// `ideaCard(levelID:progress:enabled:)` with the protocol's signatures; `Rules` is inferred as `PrismLevelRules` from
// `ideaCard`'s `PrismProgress` (`LevelProgress<PrismLevelRules>`). The conformance adds no member and changes no
// text, step or digest.
import VisualCoreExperience

/// The Phase Prism tutorial read by the shared guide tutorial state (no new member).
///
/// Cost: the tutorial's own (O(step) restore, O(1) instruction, O(cards) idea card). Deterministic.
extension PrismTutorial: PuzzleTutorialText {}
