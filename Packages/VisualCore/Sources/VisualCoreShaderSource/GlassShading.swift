// GlassShading — feature R03-G06-05 T-R03G0605-036 (convergence round 2; CLAUDE.md rule 13). The CPU glass terms that
// the shading twins of Color Alchemy Spires and Gradient Locksmith each held with identical bodies:
//   - `facing(normal:toViewer:)`: cosθ = n̂ · v̂ clamped to 0 … 1; 0 when either squared length is below
//     `LitShading.zeroLengthSquared` or not finite, or the cosine is not finite;
//   - `rim(normal:toViewer:power:intensity:)`: `SurfaceShading.rimEmission`, 0 when it refuses;
//   - `film(cosTheta:thicknessNm:filmIndex:strength:)`: zero when `strength` is not above 0, else
//     `SurfaceShading.thinFilm` (zero when it refuses); the strength itself is applied by the caller;
//   - `tint(white:colour:share:)`: white + (colour − white) · share.
// Pure and deterministic; no heap allocation.

/// The shared CPU glass terms of the lit games' shading twins (see the file header).
public enum GlassShading {
    /// cosθ = clamp(n̂ · v̂, 0, 1); 0 for a zero, tiny or non-finite vector. Cost: O(1): two square roots.
    /// Deterministic.
    public static func facing(normal: SIMD3<Double>, toViewer: SIMD3<Double>) -> Double {
        let nn: Double = (normal * normal).sum()
        let vv: Double = (toViewer * toViewer).sum()
        guard nn >= LitShading.zeroLengthSquared, vv >= LitShading.zeroLengthSquared, nn.isFinite, vv.isFinite else {
            return 0
        }
        let cosine: Double = (normal * toViewer).sum() / (nn.squareRoot() * vv.squareRoot())
        guard cosine.isFinite else { return 0 }
        return min(max(cosine, 0), 1)
    }

    /// `SurfaceShading.rimEmission(normal:toViewer:power:intensity:)`, or 0 when it refuses its arguments.
    /// Cost: O(1). Deterministic.
    public static func rim(normal: SIMD3<Double>, toViewer: SIMD3<Double>, power: Double,
                           intensity: Double) -> Double {
        do throws(SurfaceShadingError) {
            return try SurfaceShading.rimEmission(normal: normal, toViewer: toViewer, power: power,
                                                  intensity: intensity)
        } catch {
            return 0
        }
    }

    /// The thin-film colour `SurfaceShading.thinFilm(cosTheta:thicknessNm:filmIndex:)`; zero when `strength` is not
    /// above 0 or the film is refused. The caller scales it by the strength. Cost: O(1). Deterministic.
    public static func film(cosTheta: Double, thicknessNm: Double, filmIndex: Double,
                            strength: Double) -> SIMD3<Double> {
        guard strength > 0 else { return .zero }
        do throws(SurfaceShadingError) {
            return try SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: thicknessNm, filmIndex: filmIndex)
        } catch {
            return .zero
        }
    }

    /// The glass tint white + (colour − white) · share. Range: any values. Cost: O(1). Deterministic.
    public static func tint(white: SIMD3<Double>, colour: SIMD3<Double>, share: Double) -> SIMD3<Double> {
        white + (colour - white) * share
    }
}
