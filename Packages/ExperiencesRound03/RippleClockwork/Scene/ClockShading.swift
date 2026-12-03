// ClockShading — feature R03-G02-05 T-R03G0205-011 (agent B) (FR-R03G0205-001 … 004; data-model.md §ClockShading;
// research D1, D2, D6; contract specs/r03-g02-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin
// of the Ripple Clockwork shading function `rc_shade`, built on the shared terms only: the base lighting of
// `LitShading` (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance, luminance cap,
// sRGB encode) and the emissive surface terms of `SurfaceShading` (rim emission, thin film). The GLSL mirrors it term
// by term (parity 2/255 per channel).
//
// Per class, from base = role · LitShading.base + LitShading.specular (white):
// - path, particle, node: + rim · role + core · mix(role, white, 0.5), the class's own core gain; a node is then
//   capped at linear luminance `ClockLook.nodeLuminanceCap` (0.37);
// - ring: + thin film (when `iridescence`, at cosθ = clamp(n̂ · v̂, 0, 1)) · 0.5, then capped at 0.25; a highlighted
//   ring (R03-G02-06 T-R03G0206-007, research D7) also adds highlight · role before a cap of 0.40;
// - matte: capped at 0.25;
// - sheet: the role is replaced by the spectrum colour at the normalised height s (OKLab interpolation of deep blue
//   → violet), then capped at 0.25;
// then clamped to 0 … 1 and sRGB-encoded. Nothing here allocates on the heap or reads global state.
import Foundation
import VisualCoreParameters
import VisualCoreShaderSource

/// The CPU twin of the lit part shading (data-model.md §ClockShading).
///
/// Range: any role, normal and view vector; the look is a checked `ClockLook`. Cost: O(1) per call. Deterministic:
/// pure Double arithmetic.
public enum ClockShading {
    /// The ripple spectrum's colour at s = −1, linear RGB: deep blue (0.02, 0.05, 0.35).
    public static let sheetLow: SIMD3<Double> = SIMD3<Double>(0.02, 0.05, 0.35)
    /// The ripple spectrum's colour at s = 1, linear RGB: violet (0.30, 0.08, 0.45).
    public static let sheetHigh: SIMD3<Double> = SIMD3<Double>(0.30, 0.08, 0.45)
    /// The weight of white in the emissive core colour mix(role, white, 0.5): 0.5.
    static let coreWhite: Double = 0.5
    /// The weight of the thin-film reflectance added to a gear ring: 0.5.
    static let filmWeight: Double = 0.5

    /// sRGB-encoded colour 0 … 1 of a part class (see the file header); zero vectors give the guarded shared terms.
    ///
    /// - Parameters:
    ///   - partClass: The shading class (path, particle, node, ring, matte or sheet).
    ///   - role: The role colour in linear RGB (`ClockColorRole.linear`); ignored by the sheet class.
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - sheet: The normalised ripple height s, −1 … 1 (clamped), used only by the sheet class; 0 by default.
    ///   - highlight: The selection highlight gain, 0 … 1, used only by the ring class (R03-G02-06): when > 0 the ring
    ///     adds `highlight · role` and is capped at `ClockLook.highlightLuminanceCap` (0.40) instead of 0.25; 0 by
    ///     default, which gives the R03-G02-05 output bit for bit. A non-finite or negative gain counts as 0.
    /// - Returns: `LitShading.encode(clamp(c, 0, 1))`; each channel in 0 … 1.
    /// - Complexity: O(1): a few square roots, at most two `pow` calls, three cosines (ring) or two cube-root colour
    ///   conversions (sheet). Deterministic.
    public static func shade(_ partClass: ClockPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: ClockLook, sheet: Double = 0,
                             highlight: Double = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linearColor(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                           sheet: sheet, highlight: highlight)
        let clamped: SIMD3<Double> = SIMD3<Double>(min(max(c.x, 0), 1), min(max(c.y, 0), 1), min(max(c.z, 0), 1))
        return LitShading.encode(clamped)
    }

    /// The same shading with the colour-independent clue of R03-G02-07 (T-R03G0207-017, research D5): after the
    /// class colour and before the clamp and encode, the linear colour is multiplied by
    /// `1 − ClockClueSet.darkening · SurfaceClue.coverage(position:normal:cell:shape:pattern:antialias:)` with
    /// `ClockClueSet.antialias`. `clue: nil` equals ``shade(_:role:normal:toViewer:look:sheet:highlight:)`` bit for
    /// bit.
    ///
    /// - Parameters:
    ///   - partClass: The shading class, as in the plain overload (also role, normal, toViewer, look, sheet and
    ///     highlight).
    ///   - clue: The part's clue (`ClockClueSet.clue(kind:index:level:)`), or nil (clues off, unclued parts).
    ///   - position: The world-space surface position the clue is evaluated at.
    ///   - cell: The clue cell size in world units (from the same lookup).
    /// - Returns: `LitShading.encode(clamp(c · (1 − 0.45 · coverage), 0, 1))`; each channel in 0 … 1.
    /// - Complexity: O(1) plus one clue coverage. Deterministic.
    public static func shade(_ partClass: ClockPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: ClockLook, sheet: Double = 0, highlight: Double = 0,
                             clue: ClockClue?, position: SIMD3<Double>, cell: Double) -> SIMD3<Double> {
        var c: SIMD3<Double> = linearColor(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                           sheet: sheet, highlight: highlight)
        if let clue {
            let coverage: Double = SurfaceClue.coverage(position: position, normal: normal, cell: cell,
                                                        shape: clue.shape, pattern: clue.pattern,
                                                        antialias: ClockClueSet.antialias)
            c *= 1 - ClockClueSet.darkening * coverage
        }
        let clamped: SIMD3<Double> = SIMD3<Double>(min(max(c.x, 0), 1), min(max(c.y, 0), 1), min(max(c.z, 0), 1))
        return LitShading.encode(clamped)
    }

    /// The ripple spectrum's linear colour at normalised height `s`: OKLab interpolation from ``sheetLow`` (s = −1)
    /// to ``sheetHigh`` (s = 1) with t = (clamp(s, −1, 1) + 1) ÷ 2, through the shared `PerceptualColor`.
    ///
    /// Range: any s (clamped; a NaN counts as 0). Cost: O(1): two conversions to OKLab and one back. Deterministic.
    public static func spectrum(_ s: Double) -> SIMD3<Double> {
        let height: Double = s.isNaN ? 0 : min(max(s, -1), 1)
        let t: Double = (height + 1) / 2
        let low: SIMD3<Double> = PerceptualColor.oklab(fromLinear: sheetLow)
        let high: SIMD3<Double> = PerceptualColor.oklab(fromLinear: sheetHigh)
        return PerceptualColor.linear(fromOklab: low + (high - low) * t)
    }

    /// The linear colour c of a part class before the clamp and encode (see the file header).
    ///
    /// Cost: O(1). Deterministic.
    static func linearColor(_ partClass: ClockPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                            toViewer: SIMD3<Double>, look: ClockLook, sheet: Double,
                            highlight selection: Double = 0) -> SIMD3<Double> {
        let albedo: SIMD3<Double> = partClass == .sheet ? spectrum(sheet) : role
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let highlight: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        let base: SIMD3<Double> = albedo * lit + SIMD3<Double>(repeating: highlight)
        switch partClass {
        case .path:
            return base + emission(role: role, normal: normal, toViewer: toViewer, look: look, core: look.pathCore)
        case .particle:
            return base + emission(role: role, normal: normal, toViewer: toViewer, look: look,
                                   core: look.particleCore)
        case .node:
            let c: SIMD3<Double> = base + emission(role: role, normal: normal, toViewer: toViewer, look: look,
                                                   core: look.nodeCore)
            return LitShading.capLuminance(c, cap: ClockLook.nodeLuminanceCap)
        case .ring:
            var c: SIMD3<Double> = base
            if look.iridescence {
                c += film(normal: normal, toViewer: toViewer, look: look) * filmWeight
            }
            let gain: Double = selection.isFinite ? max(selection, 0) : 0
            if gain > 0 {
                c += role * gain
                return LitShading.capLuminance(c, cap: ClockLook.highlightLuminanceCap)
            }
            return LitShading.capLuminance(c, cap: ClockLook.partLuminanceCap)
        case .matte, .sheet:
            return LitShading.capLuminance(base, cap: ClockLook.partLuminanceCap)
        }
    }

    /// The emission of an emitter: `rim · role + core · mix(role, white, 0.5)` with the shared rim term.
    ///
    /// The look's rim ranges lie inside the shared ones, so the shared term never refuses (a refusal would give 0).
    private static func emission(role: SIMD3<Double>, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                                 look: ClockLook, core: Double) -> SIMD3<Double> {
        let rim: Double = (try? SurfaceShading.rimEmission(normal: normal, toViewer: toViewer, power: look.rimPower,
                                                           intensity: look.rimIntensity)) ?? 0
        let whiter: SIMD3<Double> = role * (1 - coreWhite) + SIMD3<Double>(repeating: coreWhite)
        return role * rim + whiter * core
    }

    /// The shared thin-film reflectance at cosθ = clamp(n̂ · v̂, 0, 1) (0 for a zero vector).
    ///
    /// The look's film ranges equal the shared ones, so the shared term never refuses (a refusal would give 0).
    private static func film(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: ClockLook) -> SIMD3<Double> {
        let nn: Double = (normal * normal).sum()
        let vv: Double = (toViewer * toViewer).sum()
        var cosine: Double = 0
        if nn >= LitShading.zeroLengthSquared, vv >= LitShading.zeroLengthSquared {
            cosine = (normal * toViewer).sum() / (nn.squareRoot() * vv.squareRoot())
        }
        let cosTheta: Double = min(max(cosine, 0), 1)
        return (try? SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: look.filmThicknessNm,
                                             filmIndex: look.filmIndex)) ?? .zero
    }
}
