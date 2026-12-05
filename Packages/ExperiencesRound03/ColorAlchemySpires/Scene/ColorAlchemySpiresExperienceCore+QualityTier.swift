// ColorAlchemySpiresExperienceCore+QualityTier — feature R03-G05-10 (T-R03G0510-012, FR-R03G0510-004; research R2 P6
// and R7; contract specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The core opts in to the
// shared `QualityTierReading` (VisualCoreExperience), so the presenter draws at `drawTier(lookCount:)`: the core's
// quality tier clamped to the look table, as the round-three presenters' own `drawTier` did. The core already holds
// `qualityTier` (0 … 3, set through `setQualityTier(_:)`); the conformance adds no member and changes no digest.
import VisualCoreExperience

/// The core's quality tier is read by the shared presenter default (no new member).
///
/// Cost: O(1). Deterministic.
extension ColorAlchemySpiresExperienceCore: QualityTierReading {}
