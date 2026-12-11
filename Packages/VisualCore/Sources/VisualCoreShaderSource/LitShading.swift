// LitShading.swift — CPU twin of vc/lighting.glsl (feature R03-G02-05 T-R03G0205-005; FR-R03G0205-001; data-model.md
// §LitLight and LitShading; research D6; spec clarification 3; contract
// specs/r03-g02-05-glsl-lighting-and-post-processing-v/contracts/look.md).
//
// The shared base lighting of lit experiences: hemisphere ambient (sky weight 0.5 + 0.5 n̂.z), Lambert key light,
// Blinn–Phong specular, Rec. 709 luminance with a luminance cap, and the piecewise sRGB encode. It generalises the
// private Harmonic Helix terms (R03-G01-05). The GLSL functions `vc_litBase`, `vc_litSpecular` and `vc_capLuminance`
// mirror it term by term with the same zero guards (GPU parity within 2/255 per 8-bit channel).
//
// Zero vectors: a vector whose squared length is below `zeroLengthSquared` (1e-20) normalises to the zero vector, so
// every dot product that uses it is 0 (the ambient then takes the midpoint of ground and sky). The specular term is 0
// when the normal, the view or the half vector is zero. Nothing here allocates or reads global state.
import Foundation

/// Why a light was refused; the associated value is the input given.
public enum LitShadingError: Error, Sendable, Equatable {
    /// The key light direction is not finite or has zero length.
    case keyLight
    /// The key light intensity is outside 0 … 4 (or not a number).
    case keyIntensity(Double)
    /// An ambient sky or ground channel is outside 0 … 1 (or not a number).
    case ambient
    /// The specular exponent is outside 1 … 128 (or not a number).
    case specularPower(Double)
    /// The specular intensity is outside 0 … 1 (or not a number).
    case specularIntensity(Double)
}

/// A checked light for `LitShading`: one directional key light and a two-colour hemisphere ambient.
///
/// Range: see each property; the initialiser refuses anything else. Cost: O(1) to create. Deterministic.
public struct LitLight: Sendable, Equatable {
    /// The unit direction from the surface towards the key light (stored normalised).
    public let keyLight: SIMD3<Double>
    /// The key light intensity, 0 … 4, added equally to every channel of the base term.
    public let keyIntensity: Double
    /// The linear RGB ambient seen by a normal pointing up (+z), each channel 0 … 1.
    public let ambientSky: SIMD3<Double>
    /// The linear RGB ambient seen by a normal pointing down (−z), each channel 0 … 1.
    public let ambientGround: SIMD3<Double>
    /// The Blinn–Phong exponent, 1 … 128; larger values give a smaller highlight.
    public let specularPower: Double
    /// The peak specular intensity, 0 … 1.
    public let specularIntensity: Double

    /// A light from its parts; `keyLight` may have any non-zero finite length and is stored normalised.
    ///
    /// - Parameters:
    ///   - keyLight: The direction towards the key light, finite with squared length ≥ 1e-20.
    ///   - keyIntensity: The key light intensity, 0 … 4.
    ///   - ambientSky: The linear RGB ambient from above, each channel 0 … 1.
    ///   - ambientGround: The linear RGB ambient from below, each channel 0 … 1.
    ///   - specularPower: The Blinn–Phong exponent, 1 … 128.
    ///   - specularIntensity: The peak specular intensity, 0 … 1.
    /// - Throws: `.keyLight`, `.keyIntensity`, `.ambient`, `.specularPower` or `.specularIntensity` for an input
    ///   outside its range (NaN included), checked in that order.
    /// - Complexity: O(1): one square root. Deterministic.
    public init(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                ambientGround: SIMD3<Double>, specularPower: Double,
                specularIntensity: Double) throws(LitShadingError) {
        let lengthSquared: Double = (keyLight * keyLight).sum()
        guard keyLight.x.isFinite, keyLight.y.isFinite, keyLight.z.isFinite, lengthSquared.isFinite,
              lengthSquared >= LitShading.zeroLengthSquared else { throw .keyLight }
        guard keyIntensity >= 0, keyIntensity <= 4 else { throw .keyIntensity(keyIntensity) }
        for channel in 0..<3 {
            guard ambientSky[channel] >= 0, ambientSky[channel] <= 1,
                  ambientGround[channel] >= 0, ambientGround[channel] <= 1 else { throw .ambient }
        }
        guard specularPower >= 1, specularPower <= 128 else { throw .specularPower(specularPower) }
        guard specularIntensity >= 0, specularIntensity <= 1 else { throw .specularIntensity(specularIntensity) }
        self.keyLight = keyLight / lengthSquared.squareRoot()
        self.keyIntensity = keyIntensity
        self.ambientSky = ambientSky
        self.ambientGround = ambientGround
        self.specularPower = specularPower
        self.specularIntensity = specularIntensity
    }
}

/// The base lighting terms of lit experiences, the reference for `vc/lighting.glsl`.
///
/// Every function is pure, allocation-free and O(1); equal inputs give equal outputs bit for bit.
public enum LitShading {
    /// The squared length below which a vector counts as zero: 1e-20.
    public static let zeroLengthSquared: Double = 1e-20

    /// The diffuse base `ground + (sky − ground) · (0.5 + 0.5 n̂.z) + keyIntensity · max(n̂ · l̂, 0)`, the scalar key
    /// term added to every channel. A caller multiplies it by the surface colour.
    ///
    /// - Parameters:
    ///   - normal: The surface normal n, any length; the zero vector gives the ambient midpoint and no key term.
    ///   - toViewer: The direction from the surface to the viewer; the base does not depend on it (it is taken so
    ///     the base and `specular` share one call shape, as in `vc_litBase`).
    ///   - light: The checked light.
    /// - Returns: Linear RGB, each channel in 0 … 5 (ambient ≤ 1 plus key ≤ 4).
    /// - Complexity: O(1): one square root. GPU parity within 2/255 of `vc_litBase`.
    public static func base(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight) -> SIMD3<Double> {
        let n: SIMD3<Double> = normalized(normal)
        let skyWeight: Double = 0.5 + 0.5 * n.z
        let ambient: SIMD3<Double> = light.ambientGround + (light.ambientSky - light.ambientGround) * skyWeight
        let diffuse: Double = light.keyIntensity * max(dot(n, light.keyLight), 0)
        return ambient + SIMD3<Double>(repeating: diffuse)
    }

    /// The Blinn–Phong specular `specularIntensity · max(n̂ · ĥ, 0)^specularPower` with ĥ = normalise(l̂ + v̂).
    ///
    /// - Parameters:
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - light: The checked light.
    /// - Returns: 0 … specularIntensity; exactly 0 when n, v or the half vector h has squared length below 1e-20.
    /// - Complexity: O(1): three square roots and one `pow`. GPU parity within 2/255 of `vc_litSpecular`.
    public static func specular(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight) -> Double {
        let n: SIMD3<Double> = normalized(normal)
        let v: SIMD3<Double> = normalized(toViewer)
        let h: SIMD3<Double> = normalized(light.keyLight + v)
        guard isNonZero(n), isNonZero(v), isNonZero(h) else { return 0 }
        return light.specularIntensity * pow(max(dot(n, h), 0), light.specularPower)
    }

    /// Rec. 709 relative luminance `0.2126 r + 0.7152 g + 0.0722 b` of a linear colour.
    ///
    /// - Parameter c: Linear RGB, any values.
    /// - Returns: The weighted sum (the weights add up to 1).
    /// - Complexity: O(1). Deterministic.
    public static func luminance(_ c: SIMD3<Double>) -> Double {
        0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
    }

    /// A highlighted uncapped colour `c` that the fit would draw white (``luminance(_:)`` ≥ 1, where nothing added
    /// could show): `role` at full saturation (divided by its largest channel, which the fit keeps); else `c`
    /// unchanged (R03-G08-06 lift M7, from Bessel Fountain's R03-G07-06 `saturatedIfWhite`). GPU twin
    /// `vc_saturatedIfWhite` (vc/saturate.glsl).
    ///
    /// - Parameters:
    ///   - c: Linear RGB, any finite values.
    ///   - role: The highlight's role colour; a role without a positive channel leaves `c` unchanged.
    /// - Returns: `role / max(role)` when luminance(c) ≥ 1 and max(role) > 0, else `c`.
    /// - Complexity: O(1). Deterministic. GPU parity within 2/255 after the fit.
    public static func saturatedIfWhite(_ c: SIMD3<Double>, role: SIMD3<Double>) -> SIMD3<Double> {
        let peak: Double = max(role.x, role.y, role.z)
        guard luminance(c) >= 1, peak > 0 else { return c }
        return role / peak
    }

    /// `c · min(1, cap ÷ max(luminance(c), 1e-5))`: scales a colour down until its luminance is at most `cap`.
    ///
    /// The scale is one factor for all channels, so the hue (channel ratios) is kept; a colour already at or below the
    /// cap is returned unchanged.
    ///
    /// - Parameters:
    ///   - c: Linear RGB, channels ≥ 0.
    ///   - cap: The largest luminance kept, ≥ 0.
    /// - Returns: The capped colour; its luminance is min(luminance(c), cap) for luminance(c) ≥ 1e-5.
    /// - Complexity: O(1). GPU parity within 2/255 of `vc_capLuminance`.
    public static func capLuminance(_ c: SIMD3<Double>, cap: Double) -> SIMD3<Double> {
        c * min(1, cap / max(luminance(c), 1e-5))
    }

    /// `c` with negative channels raised to 0 and, when a channel exceeds 1, moved towards its own grey Y
    /// (``luminance(_:)``) until the largest channel is exactly 1: c + t · (Y − c), t = (peak − 1) ÷ (peak − Y);
    /// white when Y ≥ 1.
    ///
    /// The mix with grey keeps the linear luminance and the hue, so a bright emitter neither dims nor turns where one
    /// channel saturates (a plain clamp turns it). Lifted from Prism Symphony and Harmonic Archipelago (R03-G04-05).
    ///
    /// - Parameter c: Linear RGB, any finite values.
    /// - Returns: Channels in 0 … 1.
    /// - Complexity: O(1). Deterministic. GPU twin `vc_fitLuminance` of `vc/fit.glsl` (VisualCoreRendering).
    public static func fitted(_ c: SIMD3<Double>) -> SIMD3<Double> {
        let positive: SIMD3<Double> = SIMD3<Double>(max(c.x, 0), max(c.y, 0), max(c.z, 0))
        let peak: Double = max(positive.x, positive.y, positive.z)
        guard peak > 1 else { return positive }
        let y: Double = luminance(positive)
        guard y < 1 else { return SIMD3<Double>(repeating: 1) }
        let t: Double = (peak - 1) / (peak - y)
        let mixed: SIMD3<Double> = positive + t * (SIMD3<Double>(repeating: y) - positive)
        return SIMD3<Double>(min(mixed.x, 1), min(mixed.y, 1), min(mixed.z, 1))
    }

    /// The sRGB encoding of a linear colour: each channel clamped to 0 … 1, then `12.92 x` for x ≤ 0.0031308, else
    /// `1.055 x^(1/2.4) − 0.055`.
    ///
    /// - Parameter c: Linear RGB, any values (NaN channels encode as 0).
    /// - Returns: sRGB-encoded channels in 0 … 1.
    /// - Complexity: O(1): at most three `pow` calls. Matches `vc_srgbEncode` of `vc/color.glsl`.
    public static func encode(_ c: SIMD3<Double>) -> SIMD3<Double> {
        var out: SIMD3<Double> = .zero
        for channel in 0..<3 {
            let value: Double = c[channel]
            let x: Double = value.isNaN ? 0 : min(max(value, 0), 1)
            out[channel] = x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055
        }
        return out
    }

    // MARK: Helpers

    /// The unit vector along `vector`, or the zero vector when its squared length is below `zeroLengthSquared`.
    private static func normalized(_ vector: SIMD3<Double>) -> SIMD3<Double> {
        let lengthSquared: Double = (vector * vector).sum()
        guard lengthSquared >= zeroLengthSquared else { return .zero }
        return vector / lengthSquared.squareRoot()
    }

    /// True when `vector` is not the guarded zero vector.
    private static func isNonZero(_ vector: SIMD3<Double>) -> Bool {
        (vector * vector).sum() >= zeroLengthSquared
    }

    /// The dot product.
    private static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        (a * b).sum()
    }
}
