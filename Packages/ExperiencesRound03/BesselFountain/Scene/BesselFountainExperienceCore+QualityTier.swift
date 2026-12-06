// BesselFountainExperienceCore+QualityTier — feature R03-G07-10 (T-R03G0710-007, analysis A1; FR-R03G0710-004;
// research R2 P6 of R03-G05-10; contract specs/r03-g07-10-implementation-lock-and-device-read/contracts/api.md). The
// core opts in to the shared `QualityTierReading` (VisualCoreExperience), so the presenter draws at
// `drawTier(lookCount:)`: the core's quality tier clamped to the look table, as the round-three presenters do
// (Gradient Locksmith's form, R03-G06-10 A5). The core already holds `qualityTier` (0 … 3, set through
// `setQualityTier(_:)`, `qualityTiers` 4); the conformance adds no member and changes no digest.
import VisualCoreExperience

/// The core's quality tier is read by the shared presenter default (no new member).
///
/// Cost: O(1). Deterministic.
extension BesselFountainExperienceCore: QualityTierReading {}
