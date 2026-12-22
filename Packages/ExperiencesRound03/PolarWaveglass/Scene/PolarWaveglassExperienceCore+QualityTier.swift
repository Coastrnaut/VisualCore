// PolarWaveglassExperienceCore+QualityTier — feature R03-G09-10 T-R03G0910-020 (agent D) (FR-R03G0910-002; research
// R10; contract specs/r03-g09-10-implementation-lock-and-device-read/contracts/api.md). The core opts in to the shared
// `QualityTierReading` (VisualCoreExperience), so the presenter draws at `drawTier(lookCount:)`: the core's quality
// tier clamped to the look table, as the round-three presenters do (Phase Prism's form, R03-G08-10). The core already
// holds `qualityTier` (0 … 3, set through `setQualityTier(_:)`, `qualityTiers` 4); the conformance adds no member and
// changes no digest or text.
import VisualCoreExperience

/// The core's quality tier is read by the shared presenter default (no new member).
///
/// Cost: O(1). Deterministic.
extension PolarWaveglassExperienceCore: QualityTierReading {}
