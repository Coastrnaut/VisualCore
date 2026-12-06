// RadialGradient — feature R03-G05-05 T-R03G0505-004 (agent A) (research D1; contracts/look.md; data-model.md). The
// luminous radial backdrop gradient shared by the round-three looks so the next game does not copy it: at distance q
// from the centre the colour is inner + (outer − inner) · t with t = clamp(q ÷ radius, 0, 1)^falloff, so q = 0 gives
// `inner`, q ≥ radius gives `outer` and `falloff` shapes the glow (below 1 a wide core, above 1 a tight one). The
// construction is checked: every channel finite and 0 … 1, radius and falloff finite and above 0, the first refused
// field named by `RadialGradientError.range(field:value:)`, so the shader never sees a refused value. The GPU twin is
// vc_radialGradient of vc/radial.glsl (VisualCoreRendering), equal within 2/255 per channel. Foundation only, so
// VisualCoreParameters keeps no dependency.
import Foundation

/// Why a `RadialGradient` was refused.
public enum RadialGradientError: Error, Sendable, Equatable {
    /// `field` ("inner.r" … "inner.b", "outer.r" … "outer.b", "radius" or "falloff") holds the refused `value`: a
    /// channel non-finite or outside 0 … 1, or a radius or falloff non-finite or not above 0.
    case range(field: String, value: Double)

    /// The field prefix of a look's backdrop refusal (R03-G06-05 T-R03G0605-043).
    public static let lookPrefix: String = "backdrop."

    /// This refusal as a look refusal: the field with `prefix` in front (default "backdrop.", for example
    /// "backdrop.inner.r" or "backdrop.falloff") and the same value (a NaN stays NaN).
    ///
    /// - Parameter prefix: The text put in front of the field; any string.
    /// - Returns: The prefixed field and the value found.
    /// - Complexity: O(field length). Deterministic.
    public func prefixed(_ prefix: String = RadialGradientError.lookPrefix) -> (field: String, value: Double) {
        switch self {
        case let .range(field, value):
            return (prefix + field, value)
        }
    }
}

/// A radial gradient from an inner colour at the centre to an outer colour at `radius` (see the file header).
///
/// Range: every channel of `inner` and `outer` finite and 0 … 1; `radius` and `falloff` finite and above 0.
/// Cost: O(1) per evaluation: one division and one `pow`.
/// Deterministic: a pure value; no time, randomness or global state.
public struct RadialGradient: Sendable, Equatable {
    /// The colour at the centre (q = 0); each channel 0 … 1.
    public let inner: SIMD3<Double>
    /// The colour at and beyond `radius`; each channel 0 … 1.
    public let outer: SIMD3<Double>
    /// The distance at which the colour reaches `outer`; finite, above 0.
    public let radius: Double
    /// The exponent applied to the normalised distance; finite, above 0 (1 is a linear blend).
    public let falloff: Double

    /// A checked gradient. Refuses, in the order inner r, g, b, outer r, g, b, radius, falloff, the first field that
    /// is out of range with `.range(field:value:)`: a channel that is non-finite or outside 0 … 1, a radius or
    /// falloff that is non-finite or not above 0.
    ///
    /// Cost: O(1). Deterministic.
    public init(inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                falloff: Double) throws(RadialGradientError) {
        let channels: [(name: String, value: Double)] = [
            ("inner.r", inner.x), ("inner.g", inner.y), ("inner.b", inner.z),
            ("outer.r", outer.x), ("outer.g", outer.y), ("outer.b", outer.z)
        ]
        for channel in channels where !(channel.value.isFinite && channel.value >= 0 && channel.value <= 1) {
            throw .range(field: channel.name, value: channel.value)
        }
        guard radius.isFinite, radius > 0 else { throw .range(field: "radius", value: radius) }
        guard falloff.isFinite, falloff > 0 else { throw .range(field: "falloff", value: falloff) }
        self.inner = inner
        self.outer = outer
        self.radius = radius
        self.falloff = falloff
    }

    /// The colour at distance `q`: inner + (outer − inner) · t, t = clamp(q ÷ radius, 0, 1)^falloff.
    ///
    /// Range: any q; a non-finite q counts as 0 (gives `inner`), a negative q gives `inner`, q ≥ radius gives
    /// `outer`. Each channel lies between the inner and outer channel, so in 0 … 1.
    /// Cost: O(1): one division and one `pow`. Deterministic.
    public func color(at q: Double) -> SIMD3<Double> {
        let distance: Double = q.isFinite ? q : 0
        let base: Double = min(max(distance / radius, 0), 1)
        let t: Double = base > 0 ? pow(base, falloff) : 0
        return inner + (outer - inner) * t
    }

    /// The shader uniforms of vc_radialGradient: the inner and outer colours and shape = (radius, falloff), as Float.
    ///
    /// Cost: O(1). Deterministic.
    public var uniforms: (inner: SIMD3<Float>, outer: SIMD3<Float>, shape: SIMD2<Float>) {
        (SIMD3<Float>(inner), SIMD3<Float>(outer), SIMD2<Float>(Float(radius), Float(falloff)))
    }
}

// R03-G06-05 T-R03G0605-031 (convergence round 1; CLAUDE.md rule 13): the backdrop brightness check that Color Alchemy
// Spires and Gradient Locksmith each held, lifted with the same field names and order.
extension RadialGradient {
    /// The first channel, in the order inner r, g, b, outer r, g, b, that is not at or below `cap` (NaN included), as
    /// the field "<prefix>.inner.r" … "<prefix>.outer.b" and its value; nil when every channel is at or below `cap`.
    ///
    /// Range: any `cap`; `prefix` any text ("backdrop" in the games). Cost: O(1). Deterministic.
    public func firstChannel(above cap: Double, prefix: String = "backdrop") -> (field: String, value: Double)? {
        let channels: [(String, Double)] = [
            ("inner.r", inner.x), ("inner.g", inner.y), ("inner.b", inner.z),
            ("outer.r", outer.x), ("outer.g", outer.y), ("outer.b", outer.z),
        ]
        for (name, value) in channels where !(value <= cap) {
            return (prefix + "." + name, value)
        }
        return nil
    }
}
