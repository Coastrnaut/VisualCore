// BesselFountainTutorial+Text — feature R03-G07-10 (T-R03G0710-007, analysis A2; FR-R03G0710-002; research R2 and R7;
// contract specs/r03-g07-10-implementation-lock-and-device-read/contracts/api.md). Bessel Fountain's tutorial as the
// shared `PuzzleTutorialText` (VisualCoreExperience), so the presenter holds its tutorial step and dismissed idea cards
// in a `GuideTutorialState<FountainTutorial>` through the shared guide wiring (Gradient Locksmith's form, R03-G06-10
// I2). `FountainTutorial` already declares `restore(step:)`, `instruction(progress:levelID:enabled:)` and
// `ideaCard(levelID:progress:enabled:)` with the protocol's signatures; `Rules` is inferred as `FountainLevelRules`
// from `ideaCard`'s `FountainProgress` (`LevelProgress<FountainLevelRules>`). The conformance adds no member and
// changes no text, step or digest.
import VisualCoreExperience

/// The Bessel Fountain tutorial read by the shared guide tutorial state (no new member).
///
/// Cost: the tutorial's own (O(step) restore, O(1) instruction, O(cards) idea card). Deterministic.
extension FountainTutorial: PuzzleTutorialText {}
