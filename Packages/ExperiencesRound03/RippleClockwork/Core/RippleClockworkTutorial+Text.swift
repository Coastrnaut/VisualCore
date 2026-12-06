// RippleClockworkTutorial+Text — feature R03-G06-10 T-R03G0610-007 (agent M) (FR-R03G0610-012; research R2 Q1;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). Ripple Clockwork's tutorial texts
// adopt the shared `PuzzleTutorialText` (VisualCoreExperience) with an empty conformance: `ClockTutorial` already
// declares `restore(step:)`, `instruction(progress:levelID:enabled:)` and `ideaCard(levelID:progress:enabled:)` with
// the protocol's signatures, and `Rules` is inferred as `ClockLevelRules` from `ideaCard`'s `ClockProgress`. The
// presenter's `GuideTutorialState<ClockTutorial>` reads them. Adds no stored state, word or rule. R03-G06-10 lift
// adopted: Q1. No clock, no random source.
import VisualCoreExperience
import VisualCoreSimulation

/// The tutorial texts of Ripple Clockwork as the shared `PuzzleTutorialText` (R03-G06-10 Q1); the members are
/// `ClockTutorial`'s own. Cost: as `ClockTutorial`'s members. Deterministic.
extension ClockTutorial: PuzzleTutorialText {}
