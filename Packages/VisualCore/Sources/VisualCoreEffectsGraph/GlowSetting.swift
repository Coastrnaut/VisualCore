// GlowSetting — feature R03-G03-05 T-R03G0305-003 (agent A) (FR-R03G0305-007, 012; data-model.md §GlowSetting;
// research D1; contract specs/r03-g03-05-glsl-lighting-and-post-processing-v/contracts/look.md). A checked glow
// setting of the shared `emissive` pass and the effect graph it configures, lifted from the game-private copies of
// R03-G01-05 and R03-G02-05 so a third game does not repeat them.
//
// Validation order: non-finite (threshold, knee, intensity, softStartAbove), then the ranges in field order
// (threshold, knee, intensity, radius, quality, softStartAbove ≥ 0), then the cap rule
// `threshold · (1 − knee)` > softStartAbove ("softStart"). The first failure throws; a non-finite value is reported
// as `.range(field:value:)` with the value found. Nothing here reads time, randomness, GPU state or UIKit.
import VisualCoreMath

/// Why a glow setting was refused.
///
/// Range: one case; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal errors.
public enum GlowSettingError: Error, Sendable, Equatable {
    /// A field is non-finite or outside its range: the field's name ("threshold", "knee", "intensity", "radius",
    /// "quality", "softStartAbove" or "softStart") and the value found. The cap rule reports field "softStart" with
    /// `threshold · (1 − knee)`.
    case range(field: String, value: Double)
}

/// The glow of one quality tier: the settings of the shared `emissive` pass (exposure 0 and tone map 0 are fixed)
/// and, under Reduce Flashing, the shared flash limiter behind it.
///
/// Range: threshold 0 … 16, knee 0 … 1, intensity 0 … 1.5 (`intensityCap`), radius 1 … 16, quality 0 (half-size
/// blur) or 1 (quarter size); the soft start `threshold · (1 − knee)` lies above the caller's part luminance cap.
/// Cost: O(1). Deterministic.
public struct GlowSetting: Sendable, Equatable {
    /// The highest glow intensity a setting may use: 1.5.
    public static let intensityCap: Double = 1.5
    /// The pass id of the glow: "glow".
    public static let passID: String = "glow"
    /// The output of the glow pass: "out".
    public static let output: String = "out"
    /// The pass id of the flash limiter under Reduce Flashing: "flashLimit".
    public static let flashLimitPassID: String = "flashLimit"
    /// The output of the flash limiter under Reduce Flashing: "limited".
    public static let flashLimitOutput: String = "limited"

    /// The luminance threshold of the prefilter, 0 … 16.
    public let threshold: Double
    /// The soft knee as a fraction of the threshold, 0 … 1.
    public let knee: Double
    /// The glow intensity, 0 … 1.5 (before Reduce Flashing halves it).
    public let intensity: Double
    /// The blur radius in blur-target pixels, 1 … 16.
    public let radius: Int
    /// The `emissive` quality: 0 for half-size blur targets, 1 for quarter size.
    public let quality: Int

    /// The soft start of the prefilter, `threshold · (1 − knee)`: the lowest linear luminance that glows.
    ///
    /// Range: 0 … 16; above the `softStartAbove` the setting was checked against. Cost: O(1). Deterministic.
    public var softStart: Double {
        threshold * (1 - knee)
    }

    /// A checked glow. Order: non-finite (threshold, knee, intensity, softStartAbove), the ranges in field order
    /// (threshold, knee, intensity, radius, quality, softStartAbove ≥ 0), then the cap rule.
    ///
    /// - Parameters:
    ///   - threshold: The prefilter threshold, 0 … 16.
    ///   - knee: The soft knee, 0 … 1.
    ///   - intensity: The glow intensity, 0 … `intensityCap`.
    ///   - radius: The blur radius, 1 … 16.
    ///   - quality: 0 (half-size blur) or 1 (quarter size).
    ///   - softStartAbove: The caller's part luminance cap, finite and ≥ 0; the soft start must exceed it.
    /// - Throws: `.range(field:value:)` naming the first non-finite or out-of-range value, and
    ///   `.range(field: "softStart", value:)` when `threshold · (1 − knee)` is not above `softStartAbove`.
    /// - Complexity: O(1). Deterministic.
    public init(threshold: Double, knee: Double, intensity: Double, radius: Int, quality: Int,
                softStartAbove: Double) throws(GlowSettingError) {
        let finite: [(String, Double)] = [
            ("threshold", threshold), ("knee", knee), ("intensity", intensity), ("softStartAbove", softStartAbove),
        ]
        if let refusal = FieldRangeCheck.firstNonFinite(finite) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard threshold >= 0, threshold <= 16 else { throw .range(field: "threshold", value: threshold) }
        guard knee >= 0, knee <= 1 else { throw .range(field: "knee", value: knee) }
        guard intensity >= 0, intensity <= Self.intensityCap else {
            throw .range(field: "intensity", value: intensity)
        }
        guard radius >= 1, radius <= 16 else { throw .range(field: "radius", value: Double(radius)) }
        guard quality == 0 || quality == 1 else { throw .range(field: "quality", value: Double(quality)) }
        guard softStartAbove >= 0 else { throw .range(field: "softStartAbove", value: softStartAbove) }
        let softStart: Double = threshold * (1 - knee)
        guard softStart > softStartAbove else { throw .range(field: "softStart", value: softStart) }
        self.threshold = threshold
        self.knee = knee
        self.intensity = intensity
        self.radius = radius
        self.quality = quality
    }

    /// This glow with its intensity scaled by `factor` and capped at `intensityCap` (R03-G10-05, research D0: the
    /// variety-scaled glow of round-three looks). Threshold, knee, radius and quality are kept, so the soft start is
    /// unchanged; the result is rebuilt and checked against `softStartAbove`.
    ///
    /// Range: a factor that is not finite or not above 0, or a rebuild the checked initializer refuses, returns this
    /// setting unchanged. Cost: O(1). Deterministic.
    public func scaled(by factor: Double, softStartAbove: Double) -> GlowSetting {
        guard factor.isFinite, factor > 0 else { return self }
        let intensity: Double = min(self.intensity * factor, Self.intensityCap)
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            return self
        }
    }

    /// The shared effect graph of this glow: one `emissive` pass "glow" from the scene to "out" (scale 1, exposure 0,
    /// tone map 0). With Reduce Flashing the intensity is halved and the shared `flashLimit` pass "flashLimit"
    /// (limit `FlashLimiterModel().limitPerSecond`, linear 1) reads "out" and writes "limited", the graph output.
    ///
    /// Range: one or two passes; valid under `EffectGraphValidator` within the default quota at phone and tablet
    /// sizes. Cost: O(1). Deterministic: equal settings give equal graphs.
    public func graph(reduceFlashing: Bool) -> EffectGraphDescription {
        let shown: Double = reduceFlashing ? intensity * 0.5 : intensity
        let emissive: EffectPassDescription = EffectPassDescription(
            id: Self.passID, type: "emissive", inputs: ["input": effectSceneSource], output: Self.output, scale: 1,
            params: [
                "threshold": [threshold], "knee": [knee], "intensity": [shown], "radius": [Double(radius)],
                "quality": [Double(quality)], "exposure": [0], "tonemap": [0],
            ])
        guard reduceFlashing else {
            return EffectGraphDescription(passes: [emissive], output: Self.output)
        }
        // The shared limiter at its default rate, measuring linear light behind the emissive pass (feature 207).
        let limiter: EffectPassDescription = EffectPassDescription(
            id: Self.flashLimitPassID, type: "flashLimit", inputs: ["input": Self.output],
            output: Self.flashLimitOutput, scale: 1,
            params: ["limit": [FlashLimiterModel().limitPerSecond], "linear": [1]])
        return EffectGraphDescription(passes: [emissive, limiter], output: Self.flashLimitOutput)
    }
}
