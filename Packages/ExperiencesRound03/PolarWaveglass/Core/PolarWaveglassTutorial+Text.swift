// PolarWaveglassTutorial+Text — feature R03-G09-07 T-R03G0907-008 (agent B) (FR-R03G0907-001; research D7; data-model
// §PolarTutorial; contracts/guide.md §PolarWaveglassCore). Polar Waveglass's tutorial as the shared
// `PuzzleTutorialText` (VisualCoreExperience), so a presenter can hold its tutorial step and dismissed idea cards in a
// `GuideTutorialState<PolarTutorial>` through the shared guide wiring (Phase Prism's form, R03-G08-10).
// `PolarTutorial` already declares `restore(step:)`, `instruction(progress:levelID:enabled:)` and
// `ideaCard(levelID:progress:enabled:)` with the protocol's signatures; `Rules` is inferred as `PolarLevelRules` from
// `ideaCard`'s `PolarProgress` (`LevelProgress<PolarLevelRules>`). The conformance adds no member and changes no
// text, step or digest.
import VisualCoreExperience

/// The Polar Waveglass tutorial read by the shared guide tutorial state (no new member).
///
/// Cost: the tutorial's own (O(step) restore, O(1) instruction, O(cards) idea card). Deterministic.
extension PolarTutorial: PuzzleTutorialText {}
