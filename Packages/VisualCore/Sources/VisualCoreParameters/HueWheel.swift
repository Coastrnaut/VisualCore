// HueWheel — feature R03-G03-05 T-R03G0305-005 (agent B) (FR-R03G0305-003; research D2; data-model.md §HueWheel;
// contracts/look.md). A wheel of `steps` hues at constant OKLCh lightness and chroma: step k (any finite real, reduced
// modulo `steps`, so fractional steps lie between wheel colours) has the hue angle start + 2π · k ÷ steps, is brought
// into the sRGB gamut by PerceptualColor's 24-step chroma bisection at constant L and h, and is returned in linear
// sRGB clamped to 0…1. The step is a number, not a HueStep, so VisualCoreParameters keeps no dependency
// (clarification 5). The GPU twin is vc_hueWheel of vc/hue.glsl (VisualCoreRendering), equal within 2/255.
import Foundation

/// Why a `HueWheel` was refused.
public enum HueWheelError: Error, Sendable, Equatable {
    /// The step count is outside 2 … 360.
    case steps(Int)
    /// `field` ("lightness", "chroma" or "startDegrees") is non-finite or outside its range; `value` is the input.
    case range(field: String, value: Double)
}

/// A wheel of evenly spaced OKLCh hues at one lightness and chroma, in linear sRGB (see the file header).
///
/// Range: steps 2 … 360, lightness 0.05 … 0.95, chroma 0 … 0.37, startDegrees any finite value.
/// Cost: `linear(step:)` is one OKLCh → linear conversion, plus 24 more when the colour leaves the gamut.
/// Deterministic: a pure function of its fields and the step; no time, randomness or global state.
public struct HueWheel: Sendable, Equatable {
    /// The twelve-step wheel of the Z₁₂ hue games: L 0.72, C 0.13, step 0 at 29°, 30° per step.
    public static let z12: HueWheel = HueWheel(checked: 12, lightness: 0.72, chroma: 0.13, startDegrees: 29)

    /// The number of steps in one turn, 2 … 360.
    public let steps: Int
    /// The OKLab lightness L of every colour, 0.05 … 0.95.
    public let lightness: Double
    /// The OKLCh chroma before gamut mapping, 0 … 0.37.
    public let chroma: Double
    /// The hue angle of step 0 in degrees (finite).
    public let startDegrees: Double

    /// Creates a checked wheel.
    ///
    /// Range: steps 2 … 360, lightness 0.05 … 0.95, chroma 0 … 0.37, startDegrees finite.
    /// Cost: constant. Deterministic.
    /// - Throws: `HueWheelError.steps` for a step count outside 2 … 360, then `.range(field:value:)` for the first
    ///   of lightness, chroma and startDegrees that is non-finite or out of range, with the value given.
    public init(steps: Int = 12, lightness: Double = 0.72, chroma: Double = 0.13,
                startDegrees: Double = 29) throws(HueWheelError) {
        guard (2...360).contains(steps) else { throw .steps(steps) }
        guard lightness.isFinite, (0.05...0.95).contains(lightness) else {
            throw .range(field: "lightness", value: lightness)
        }
        guard chroma.isFinite, (0...0.37).contains(chroma) else { throw .range(field: "chroma", value: chroma) }
        guard startDegrees.isFinite else { throw .range(field: "startDegrees", value: startDegrees) }
        self.init(checked: steps, lightness: lightness, chroma: chroma, startDegrees: startDegrees)
    }

    /// Stores already checked fields.
    private init(checked steps: Int, lightness: Double, chroma: Double, startDegrees: Double) {
        self.steps = steps
        self.lightness = lightness
        self.chroma = chroma
        self.startDegrees = startDegrees
    }

    /// `a` reduced into 0 ..< 2π.
    private static func wrap(_ a: Double) -> Double {
        let tau: Double = 2 * Double.pi
        var r: Double = a.truncatingRemainder(dividingBy: tau)
        if r < 0 { r += tau }
        if r >= tau { r = 0 }
        return r
    }

    /// The hue angle of `step` in radians: startDegrees · π ÷ 180 + 2π · (step mod steps) ÷ steps, reduced into
    /// 0 ..< 2π. A non-finite step gives the start angle.
    ///
    /// Range: any step; result 0 ..< 2π. Cost: two remainders. Deterministic.
    public func angle(step: Double) -> Double {
        let n: Double = Double(steps)
        var s: Double = step.isFinite ? step.truncatingRemainder(dividingBy: n) : 0
        if s < 0 { s += n }
        if s >= n { s = 0 }
        return Self.wrap(startDegrees * Double.pi / 180 + 2 * Double.pi * s / n)
    }

    /// The linear sRGB colour of `step`: OKLCh (lightness, chroma, `angle(step:)`) brought into the gamut by
    /// `PerceptualColor.intoGamut(oklch:)` (constant L and h), converted to linear sRGB and clamped to 0…1 per
    /// channel. A non-finite step gives the chroma-0 grey of `lightness`.
    ///
    /// Range: any step; channels 0…1. Cost: one conversion, plus 24 when gamut-mapped. Deterministic.
    public func linear(step: Double) -> SIMD3<Double> {
        let lch: SIMD3<Double> = step.isFinite
            ? PerceptualColor.intoGamut(oklch: SIMD3<Double>(lightness, chroma, angle(step: step)))
            : SIMD3<Double>(lightness, 0, 0)
        let c: SIMD3<Double> = PerceptualColor.linear(fromOklab: PerceptualColor.oklab(fromOklch: lch))
        return SIMD3<Double>(min(max(c.x, 0), 1), min(max(c.y, 0), 1), min(max(c.z, 0), 1))
    }

    /// The wheel as shader uniforms for vc_hueWheel of vc/hue.glsl: (steps, lightness, chroma, start in radians).
    ///
    /// Range: the fields' ranges. Cost: constant. Deterministic.
    public var uniforms: SIMD4<Float> {
        SIMD4<Float>(Float(steps), Float(lightness), Float(chroma), Float(startDegrees * Double.pi / 180))
    }
}

// R03-G06-05 T-R03G0605-036 (convergence round 2; CLAUDE.md rule 13): the integer hue colour that the shading twins of
// Color Alchemy Spires and Gradient Locksmith each held as `hueColor(_:)`.
extension HueWheel {
    /// The linear colour of the integer hue `hue` reduced into 0 … steps − 1 first (exact for every Int), then
    /// `linear(step:)`. Cost: as `linear(step:)`. Deterministic.
    public func linear(wrapping hue: Int) -> SIMD3<Double> {
        let step: Int = ((hue % steps) + steps) % steps
        return linear(step: Double(step))
    }
}
