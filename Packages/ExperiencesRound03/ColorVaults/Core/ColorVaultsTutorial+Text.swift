// ColorVaultsTutorial+Text — feature R03-G16-07 T-R03G1607-007 (agent A) (FR-R03G1607-001; contracts/core.md). Color
// Vaults' tutorial as the shared `PuzzleTutorialText` (VisualCoreExperience), so a presenter can hold its tutorial step
// and idea cards in a `GuideTutorialState<VaultTutorial>`. `VaultTutorial` already declares the protocol's three
// members; `Rules` is inferred as `VaultLevelRules` from `ideaCard`'s `VaultProgress`. The conformance adds no member
// and changes no text.
import VisualCoreExperience

/// The Color Vaults tutorial read by the shared guide tutorial state (no new member).
///
/// Range: the tutorial's own. Cost: the tutorial's own. Deterministic.
extension VaultTutorial: PuzzleTutorialText {}
