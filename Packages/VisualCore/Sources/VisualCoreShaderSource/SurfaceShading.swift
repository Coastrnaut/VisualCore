// SurfaceShading.swift — CPU twin of vc/surface.glsl (feature R03-F05 T-R03F05-003; FR-R03F05, spec clarifications of
// 2026-12-01). Contract: specs/r03-f05-shader-variant-compilation-and-emis/contracts/shading-api.md.
//
// The same formulas as the GLSL library in Double. Where the shader clamps an out-of-range input, the twin refuses it
// with a typed error, so a caller learns about a bad parameter on the host instead of seeing a silently clamped glow.
import Foundation

/// Why a surface-shading input was refused; the associated value is the input given.
public enum SurfaceShadingError: Error, Sendable, Equatable {
    /// The rim power is outside 0.5…16 (or not a number).
    case power(Double)
    /// The rim intensity is outside 0…16 (or not a number).
    case intensity(Double)
    /// The thin-film cosine of the incidence angle is outside 0…1 (or not a number).
    case cosTheta(Double)
    /// The film thickness in nanometres is outside 100…1,000 (or not a number).
    case thickness(Double)
    /// The film refractive index is outside 1.2…2.0 (or not a number).
    case filmIndex(Double)
    /// The ghost age is negative or not finite.
    case age(Double)
    /// The ghost life is not greater than 0 or not finite.
    case life(Double)
    /// The ghost curve exponent is outside 0.5…4 (or not a number).
    case curve(Double)
}

/// Emissive surface terms of Round 3: rim emission, thin-film iridescence and the ghost-trail fade.
///
/// This is the reference for GPU parity: `vc_rimEmission`, `vc_thinFilm` and `vc_ghostFade` in `vc/surface.glsl`
/// match it within 2/255 per 8-bit channel (rim divided by its intensity). Every function is pure, allocation-free
/// and O(1).
public enum SurfaceShading {
    /// The sampled wavelengths in nanometres for red, green and blue: (650, 532, 450).
    public static let wavelengthsNm: SIMD3<Double> = SIMD3<Double>(650, 532, 450)

    /// Rim emission `intensity · pow(1 − clamp(dot(n̂, v̂), 0, 1), power)`, in 0…intensity.
    ///
    /// - Parameters:
    ///   - normal: The surface normal, any length; the zero vector gives 0.
    ///   - toViewer: The direction from the surface to the viewer, any length; the zero vector gives 0.
    ///   - power: The falloff exponent, 0.5…16; larger values narrow the glow to the silhouette.
    ///   - intensity: The peak emission at grazing view, 0…16.
    /// - Returns: 0 when the normal faces the viewer, `intensity` when it is perpendicular to the view direction.
    /// - Throws: `.power` or `.intensity` for an input outside its range.
    /// - Complexity: O(1): two square roots and one `pow`. GPU parity within 2/255 of `value / intensity`.
    public static func rimEmission(normal: SIMD3<Double>, toViewer: SIMD3<Double>, power: Double,
                                   intensity: Double) throws(SurfaceShadingError) -> Double {
        guard power >= 0.5, power <= 16 else { throw .power(power) }
        guard intensity >= 0, intensity <= 16 else { throw .intensity(intensity) }
        let normalLengthSquared: Double = (normal * normal).sum()
        let viewerLengthSquared: Double = (toViewer * toViewer).sum()
        if normalLengthSquared < 1e-20 || viewerLengthSquared < 1e-20 { return 0 }
        let lengths: Double = normalLengthSquared.squareRoot() * viewerLengthSquared.squareRoot()
        let cosine: Double = (normal * toViewer).sum() / lengths
        let facing: Double = min(max(cosine, 0), 1)
        return intensity * pow(1 - facing, power)
    }

    /// Two-beam thin-film reflectance per channel `0.5 · (1 − cos(4π · n · d · cosθt / λ))` with
    /// `cosθt = sqrt(max(0, 1 − (1 − cos²θ) / n²))` and λ from `wavelengthsNm`.
    ///
    /// - Parameters:
    ///   - cosTheta: The cosine of the incidence angle, 0…1 (1 is normal incidence).
    ///   - thicknessNm: The film thickness in nanometres, 100…1,000 inclusive.
    ///   - filmIndex: The refractive index of the film, 1.2…2.0.
    /// - Returns: Linear RGB with each channel in 0…1 by construction; the hue cycles with the thickness.
    /// - Throws: `.cosTheta`, `.thickness` or `.filmIndex` for an input outside its range.
    /// - Complexity: O(1): one square root and three cosines. GPU parity within 2/255 per channel.
    public static func thinFilm(cosTheta: Double, thicknessNm: Double,
                                filmIndex: Double) throws(SurfaceShadingError) -> SIMD3<Double> {
        guard cosTheta >= 0, cosTheta <= 1 else { throw .cosTheta(cosTheta) }
        guard thicknessNm >= 100, thicknessNm <= 1000 else { throw .thickness(thicknessNm) }
        guard filmIndex >= 1.2, filmIndex <= 2.0 else { throw .filmIndex(filmIndex) }
        let cosT: Double = max(0, 1 - (1 - cosTheta * cosTheta) / (filmIndex * filmIndex)).squareRoot()
        let path: Double = 4 * Double.pi * filmIndex * thicknessNm * cosT
        var result: SIMD3<Double> = .zero
        for channel in 0..<3 {
            result[channel] = 0.5 * (1 - cos(path / wavelengthsNm[channel]))
        }
        return result
    }

    /// Ghost-trail fade `pow(1 − clamp(age / life, 0, 1), curve)`, in 0…1.
    ///
    /// - Parameters:
    ///   - age: The time since the ghost was emitted, ≥ 0 and finite.
    ///   - life: The time after which the ghost has faded out, > 0 and finite.
    ///   - curve: The fade exponent, 0.5…4; 1 is linear, larger values fade faster at first.
    /// - Returns: 1 at age 0, 0 at age ≥ life, non-increasing in age.
    /// - Throws: `.age`, `.life` or `.curve` for an input outside its range.
    /// - Complexity: O(1): one `pow`. GPU parity within 2/255.
    public static func ghostFade(age: Double, life: Double, curve: Double) throws(SurfaceShadingError) -> Double {
        guard age >= 0, age.isFinite else { throw .age(age) }
        guard life > 0, life.isFinite else { throw .life(life) }
        guard curve >= 0.5, curve <= 4 else { throw .curve(curve) }
        let t: Double = min(max(age / life, 0), 1)
        return pow(1 - t, curve)
    }
}
