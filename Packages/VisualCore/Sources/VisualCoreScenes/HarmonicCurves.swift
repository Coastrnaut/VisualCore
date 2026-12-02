// HarmonicCurves.swift — feature R03-F04 T-R03F04-009 (FR-R03F04-007 … 009; spec Clarification 5; research D5).
// Turns the integer samples of an R03-F03 `HarmonicPath` (Q30 fixed point) into `CurveSamples` in world units, so the
// existing parallel-transport ribbon and tube compilers can be built along a harmonic curve. Pure: no GPU, UIKit or
// time.
import VisualCoreMath

/// Conversion of `HarmonicSample` values (Q30 fixed point) into `CurveSamples` in world units.
public enum HarmonicCurves {
    /// The Q30 unit as a Double, 2³⁰ = 1,073,741,824 (exactly representable).
    private static let q30: Double = 1_073_741_824

    /// The curve through `samples` in world units: a Q30 value v becomes `Double(v) / 2³⁰ × scale`.
    ///
    /// Range: at least 2 samples, in the order given (ticks are not read); `scale` finite and greater than 0, in
    /// world units per amplitude unit (spec Clarification 5). Coordinates of a valid `HarmonicPath` lie within ±2⁴⁸
    /// Q30 units, i.e. ±2¹⁸ amplitude units before the scale.
    ///
    /// Exactness: `Double(v)` is exact for |v| < 2⁵³ (path values are below 2⁴⁸); the division by 2³⁰ only changes
    /// the exponent and is exact; the multiplication by `scale` rounds once (within half an ulp, and exact when
    /// `scale` is a power of two). Consecutive positions that coincide within the tolerance of
    /// ``CurveSamples/init(positions:closed:)`` (1e-9 × (1 + extent) per component) are merged there.
    ///
    /// Cost: O(n) for n samples: one array of n positions, then the O(n) tangent and arc-length pass of
    /// `CurveSamples`.
    ///
    /// - Throws: ``MeshError/invalidInput(_:)`` for a `scale` that is not finite or not greater than 0, for fewer
    ///   than 2 samples, and (from `CurveSamples`) for a non-finite world position (a scale so large that a
    ///   coordinate overflows) or fewer than 2 distinct positions (3 when `closed`).
    public static func samples(_ samples: [HarmonicSample], scale: Double,
                               closed: Bool) throws(MeshError) -> CurveSamples {
        guard scale.isFinite else { throw .invalidInput("harmonic curve scale \(scale) is not finite") }
        guard scale > 0 else { throw .invalidInput("harmonic curve scale \(scale) is not greater than 0") }
        guard samples.count >= 2 else {
            throw .invalidInput("harmonic curve needs at least 2 samples, got \(samples.count)")
        }
        var positions: [Vec3] = []
        positions.reserveCapacity(samples.count)
        for sample in samples {
            positions.append(Vec3(Double(sample.x) / q30 * scale,
                                  Double(sample.y) / q30 * scale,
                                  Double(sample.z) / q30 * scale))
        }
        return try CurveSamples(positions: positions, closed: closed)
    }
}
