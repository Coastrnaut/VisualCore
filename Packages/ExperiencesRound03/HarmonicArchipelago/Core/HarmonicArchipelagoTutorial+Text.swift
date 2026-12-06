// HarmonicArchipelagoTutorial+Text — feature R03-G06-10 T-R03G0610-007 (FR-R03G0610-012; research R2 Q1; contract
// specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). Harmonic Archipelago's tutorial adopts the
// shared `PuzzleTutorialText` of VisualCoreExperience with an empty conformance: `restore(step:)`,
// `instruction(progress:levelID:enabled:)` and `ideaCard(levelID:progress:enabled:)` of `ArchipelagoTutorial`
// (R03-G04-07) already have its signatures, and `Rules` is inferred as `ArchipelagoLevelRules` from the progress type
// of `ideaCard`. The presenter's `GuideTutorialState<ArchipelagoTutorial>` reads them; no text or step changes.
// R03-G06-10 (T-R03G0610-007, research R2): adopts Q1 PuzzleTutorialText.
import VisualCoreExperience

/// Harmonic Archipelago's tutorial texts as the shared `PuzzleTutorialText` (see the file header).
///
/// Cost: as ``ArchipelagoTutorial``'s members. Deterministic.
extension ArchipelagoTutorial: PuzzleTutorialText {}
