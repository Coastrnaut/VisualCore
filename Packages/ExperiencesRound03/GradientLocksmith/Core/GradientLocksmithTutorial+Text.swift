// GradientLocksmithTutorial+Text — feature R03-G06-10 (T-R03G0610-012, FR-R03G0610-002; research R2 Q1 and R7;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). Gradient Locksmith's tutorial as the
// shared `PuzzleTutorialText` (VisualCoreExperience), so the presenter holds its tutorial step and dismissed idea cards
// in a `GuideTutorialState<LockTutorial>`. `LockTutorial` already declares `restore(step:)`,
// `instruction(progress:levelID:enabled:)` and `ideaCard(levelID:progress:enabled:)` with the protocol's signatures;
// `Rules` is inferred as `LockLevelRules` from `ideaCard`'s `LockProgress`. The conformance adds no member and changes
// no text, step or digest.
import VisualCoreExperience

/// The Gradient Locksmith tutorial read by the shared guide tutorial state (no new member).
///
/// Cost: the tutorial's own (O(step) restore, O(1) instruction, O(cards) idea card). Deterministic.
extension LockTutorial: PuzzleTutorialText {}
