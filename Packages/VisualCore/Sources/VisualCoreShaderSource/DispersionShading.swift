// DispersionShading.swift — CPU twin of vc/disperse.glsl (feature R04-F05 T-R04F05-016; FR-R04F05-004; contract
// specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §P2).
//
// One refraction per colour channel at one facet: the ray and the normal are normalised, the normal is turned against
// the ray, and each channel is refracted with its own ratio n(outside) ÷ n(inside) or, above its critical angle, takes
// the mirror direction. The ray points into the surface; a caller with a direction to the viewer passes its negative.
// It imitates how glass looks: a rule of play takes its refraction from `LatticeRefraction` only.
//
// The operations and their order are those of the shader and of the contract; an equal formula in another order is a
// defect (twin digest). The shader clamps a ratio and falls back for a zero vector where this twin throws.

/// Why dispersed rays were refused.
public enum DispersionError: Error, Sendable, Equatable {
    /// The incident ray is not finite, shorter than 1e-10 or longer than about 1e154.
    case incident
    /// The normal is not finite, shorter than 1e-10 or longer than about 1e154.
    case normal
    /// The ratio of this channel (0 red, 1 green, 2 blue) is outside 0.5 … 2.
    case ratio(channel: Int, value: Double)
}

/// The directions of red, green and blue light behind one facet. Unit length within 1e-12, never zero.
///
/// Range: made by `DispersionShading.rays` only. Cost: three vectors, no allocation. Deterministic.
public struct DispersedRays: Sendable, Equatable {
    /// The unit direction of the red channel.
    public let red: SIMD3<Double>
    /// The unit direction of the green channel.
    public let green: SIMD3<Double>
    /// The unit direction of the blue channel.
    public let blue: SIMD3<Double>
}

/// The CPU twin of `vc/disperse.glsl`: one refraction per colour channel. It imitates how glass looks; a rule of play
/// takes its refraction from `LatticeRefraction` only.
public enum DispersionShading {
    /// The three rays of `incident` at a surface with `normal` for the index ratios outside ÷ inside per channel.
    ///
    /// Range: vector lengths 1e-10 … 1e150 (they are normalised; the normal is turned against the ray); ratios
    /// 0.5 … 2. A channel above its critical angle gives the mirror direction. Order of checks: incident, normal,
    /// ratios red to blue. Cost: O(1), at most five square roots. Deterministic. The result jumps at a
    /// critical angle.
    public static func rays(incident: SIMD3<Double>, normal: SIMD3<Double>,
                            ratios: SIMD3<Double>) throws(DispersionError) -> DispersedRays {
        guard let i: SIMD3<Double> = ShadingVector.unit(incident) else { throw .incident }
        guard var n: SIMD3<Double> = ShadingVector.unit(normal) else { throw .normal }
        for channel in 0..<3 {
            let ratio: Double = ratios[channel]
            guard ratio >= 0.5, ratio <= 2 else { throw .ratio(channel: channel, value: ratio) }
        }
        let facing: Double = ShadingVector.dot(n, i)
        if facing > 0 { n = -n }
        let c: Double = abs(facing)
        let sin2: Double = max(1 - c * c, 0)
        return DispersedRays(red: ray(i, n, c, sin2, ratios.x), green: ray(i, n, c, sin2, ratios.y),
                             blue: ray(i, n, c, sin2, ratios.z))
    }

    /// One channel: k = 1 − η · η · sin²; k ≥ 0 gives i · η + n · (η · c − √k), else i + n · (2 · c).
    ///
    /// Range: unit `i` and `n` with n against i, c = −n · i, sin2 = 1 − c · c, `eta` 0.5 … 2; not checked. Cost: O(1),
    /// at most one square root. Deterministic.
    private static func ray(_ i: SIMD3<Double>, _ n: SIMD3<Double>, _ c: Double, _ sin2: Double,
                            _ eta: Double) -> SIMD3<Double> {
        let k: Double = 1 - eta * eta * sin2
        guard k >= 0 else { return i + n * (2 * c) }
        let along: Double = eta * c - k.squareRoot()
        return i * eta + n * along
    }
}
