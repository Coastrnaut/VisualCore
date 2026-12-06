// GradientLocksmithExperienceCore+QualityTier — feature R03-G06-10 (T-R03G0610-019, analysis A5; FR-R03G0610-004;
// research R2 P6 of R03-G05-10; contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). The
// core opts in to the shared `QualityTierReading` (VisualCoreExperience), so the presenter draws at
// `drawTier(lookCount:)`: the core's quality tier clamped to the look table, as the round-three presenters do. The core
// already holds `qualityTier` (0 … 3, set through `setQualityTier(_:)`); the conformance adds no member and changes no
// digest.
import VisualCoreExperience

/// The core's quality tier is read by the shared presenter default (no new member).
///
/// Cost: O(1). Deterministic.
extension GradientLocksmithExperienceCore: QualityTierReading {}
