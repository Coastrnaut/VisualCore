// HelixShading — feature R03-G01-05 T-R03G0105-005 (agent A) (FR-R03G0105-001, 002, 003; data-model.md
// §HelixShading; research D1, D2; contract specs/r03-g01-05-glsl-lighting-and-post-processing-v/contracts/look.md).
// The CPU twin of the Harmonic Helix shading function `hh_shade`: hemisphere ambient, Lambert key light, Blinn–Phong
// specular, then per class the spiral rim and emissive core, the ring thin film, and the ring and matte luminance
// cap of 0.25; the result is clamped to 0 … 1 and sRGB-encoded. The GLSL mirrors it term by term (parity 2/255).
//
// Zero vectors: a vector whose squared length is below 1e-20 normalises to the zero vector, so every dot product
// that uses it is 0 (the ambient then takes the midpoint of ground and sky). The specular term is 0 when the normal,
// the view or the half vector is zero. Nothing here allocates or reads global state.
import Foundation
import VisualCoreParameters
import VisualCoreShaderSource

/// The CPU twin of the lit part shading (data-model.md §HelixShading).
///
/// Range: any role, normal and view vector; the look is a checked `HelixLook`. Cost: O(1) per call. Deterministic:
/// pure Double arithmetic.
public enum HelixShading {
    /// The squared length below which a vector counts as zero: 1e-20.
    public static let zeroLengthSquared: Double = 1e-20

    /// sRGB-encoded colour 0…1 of a part class (see data-model.md); zero vectors give the guarded terms.
    ///
    /// - Parameters:
    ///   - partClass: Spiral (rim and core emission), ring (thin film, capped) or matte (capped).
    ///   - role: The role colour b in linear RGB (`HelixColorRole.linear`).
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    /// - Returns: `sRGBEncode(clamp(c, 0, 1))` per channel; each channel in 0 … 1.
    /// - Complexity: O(1): a few square roots, two `pow` calls and at most three cosines. Deterministic.
    public static func shade(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: HelixLook) -> SIMD3<Double> {
        shade(partClass, role: role, normal: normal, toViewer: toViewer, look: look, highlight: 1)
    }

    /// The same shading with the selection highlight of R03-G01-06 (research D7, amendment 1): `highlight`
    /// multiplies the spiral's emission (rim and core); rings and matte parts ignore it. `highlight: 1` equals
    /// ``shade(_:role:normal:toViewer:look:)`` bit for bit.
    ///
    /// - Parameters:
    ///   - partClass: Spiral (rim and core emission), ring (thin film, capped) or matte (capped).
    ///   - role: The role colour b in linear RGB (`HelixColorRole.linear`).
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - highlight: The rim factor, 1 … 1.5 (`HelixInputSettings.highlightRim` on the selected spiral, else 1).
    /// - Returns: `sRGBEncode(clamp(c, 0, 1))` per channel; each channel in 0 … 1.
    /// - Complexity: O(1). Deterministic.
    public static func shade(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: HelixLook, highlight: Double) -> SIMD3<Double> {
        let c: SIMD3<Double> = linearColor(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                           highlight: highlight)
        return encoded(c)
    }

    /// The same shading with the colour-independent clue of R03-G01-07 (research D2): after the class colour and
    /// before the clamp and encode, the linear colour is multiplied by
    /// `1 − HelixClueSet.darkening · SurfaceClue.coverage(position:normal:cell:shape:pattern:antialias:)` with
    /// `HelixClueSet.antialias`. `clue: nil` equals ``shade(_:role:normal:toViewer:look:highlight:)`` bit for bit.
    ///
    /// - Parameters:
    ///   - partClass: Spiral, ring or matte.
    ///   - role: The role colour b in linear RGB.
    ///   - normal: The surface normal n, any length.
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - highlight: The emission factor, 1 … 1.6 (selection or celebration), else 1.
    ///   - clue: The clue of the part's spiral, or nil (clues off, volumes, markers).
    ///   - position: The world-space surface position the clue is evaluated at.
    ///   - cell: The clue cell size in world units (`HelixClueSet.cell(for:)`).
    /// - Returns: `sRGBEncode(clamp(c · (1 − 0.45 · coverage), 0, 1))` per channel; each channel in 0 … 1.
    /// - Complexity: O(1). Deterministic.
    public static func shade(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                             toViewer: SIMD3<Double>, look: HelixLook, highlight: Double, clue: HelixClue?,
                             position: SIMD3<Double>, cell: Double) -> SIMD3<Double> {
        var c: SIMD3<Double> = linearColor(partClass, role: role, normal: normal, toViewer: toViewer, look: look,
                                           highlight: highlight)
        if let clue {
            let coverage: Double = SurfaceClue.coverage(position: position, normal: normal, cell: cell,
                                                        shape: clue.shape, pattern: clue.pattern,
                                                        antialias: HelixClueSet.antialias)
            c *= 1 - HelixClueSet.darkening * coverage
        }
        return encoded(c)
    }

    /// The linear (unclamped) colour c of a part class before the clamp and encode.
    private static func linearColor(_ partClass: HelixPartClass, role: SIMD3<Double>, normal: SIMD3<Double>,
                                    toViewer: SIMD3<Double>, look: HelixLook, highlight: Double) -> SIMD3<Double> {
        let n: SIMD3<Double> = normalized(normal)
        let v: SIMD3<Double> = normalized(toViewer)
        let l: SIMD3<Double> = normalized(look.keyLight)
        let skyWeight: Double = 0.5 + 0.5 * n.z
        let ambient: SIMD3<Double> = look.ambientGround + (look.ambientSky - look.ambientGround) * skyWeight
        let diffuse: Double = look.keyIntensity * max(dot(n, l), 0)
        var spec: Double = 0
        let h: SIMD3<Double> = normalized(l + v)
        if isNonZero(n), isNonZero(v), isNonZero(h) {
            spec = look.specularIntensity * pow(max(dot(n, h), 0), look.specularPower)
        }
        let base: SIMD3<Double> = role * (ambient + SIMD3<Double>(repeating: diffuse)) + SIMD3<Double>(repeating: spec)
        let facing: Double = max(dot(n, v), 0)
        var c: SIMD3<Double>
        switch partClass {
        case .spiral:
            let rim: Double = (try? SurfaceShading.rimEmission(normal: normal, toViewer: toViewer,
                                                               power: look.rimPower,
                                                               intensity: look.rimIntensity)) ?? 0
            let whiter: SIMD3<Double> = role * 0.5 + SIMD3<Double>(repeating: 0.5)
            c = base + whiter * ((rim + look.spiralCore * facing) * highlight)
        case .ring:
            c = base
            if look.iridescence {
                let film: SIMD3<Double> = (try? SurfaceShading.thinFilm(cosTheta: min(facing, 1),
                                                                        thicknessNm: look.filmThicknessNm,
                                                                        filmIndex: look.filmIndex)) ?? .zero
                c += film * 0.5
            }
            c = capped(c)
        case .matte:
            c = capped(base)
        }
        return c
    }

    /// `sRGBEncode(clamp(c, 0, 1))` per channel.
    private static func encoded(_ c: SIMD3<Double>) -> SIMD3<Double> {
        var out: SIMD3<Double> = .zero
        for channel in 0..<3 {
            out[channel] = encode(min(max(c[channel], 0), 1))
        }
        return out
    }

    /// Rec. 709 relative luminance `0.2126 r + 0.7152 g + 0.0722 b` of a linear colour. Cost: O(1). Deterministic.
    public static func luminance(_ linear: SIMD3<Double>) -> Double {
        0.2126 * linear.x + 0.7152 * linear.y + 0.0722 * linear.z
    }

    /// The exact piecewise sRGB encoding: `12.92 x` for x ≤ 0.0031308, else `1.055 x^(1/2.4) − 0.055`.
    ///
    /// Range: meant for 0 … 1 (the caller clamps). Cost: O(1): at most one `pow`. Deterministic.
    public static func encode(_ linear: Double) -> Double {
        linear <= 0.0031308 ? 12.92 * linear : 1.055 * pow(linear, 1 / 2.4) - 0.055
    }

    // MARK: Helpers

    /// `c · min(1, 0.25 / max(Y(c), 1e-5))`: holds the luminance at or below `HelixLook.partLuminanceCap`.
    private static func capped(_ c: SIMD3<Double>) -> SIMD3<Double> {
        c * min(1, HelixLook.partLuminanceCap / max(luminance(c), 1e-5))
    }

    /// The unit vector along `vector`, or the zero vector when its squared length is below 1e-20.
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
