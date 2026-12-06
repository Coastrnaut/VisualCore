// GlassShadingTests — feature R03-G06-05 T-R03G0605-036 (convergence round 2). GlassShading: `facing` is 1 for equal
// unit vectors (clamped when rounding lands above 1), 0 for opposite, zero, tiny, NaN or infinite vectors; `rim`
// equals `SurfaceShading.rimEmission` for valid arguments and 0 for a refused power or intensity; `film` is zero at
// strength 0 and equals `SurfaceShading.thinFilm` above it (zero when refused); `tint` interpolates white → colour.
// Pure CPU; explicit types, plain loops.
import Testing
@testable import VisualCoreShaderSource

/// The shared CPU glass terms of the lit games' shading twins.
@Suite struct GlassShadingTests {
    /// Unit vectors that are not axis-aligned, so the cosine may round above 1 and must be clamped.
    static let units: [SIMD3<Double>] = [
        SIMD3<Double>(0, 0, 1),
        SIMD3<Double>(1, 2, 2) / 3,
        SIMD3<Double>(0.6, -0.8, 0),
        SIMD3<Double>(-2, 3, 6) / 7,
    ]

    @Test func facingIsOneForEqualUnitVectors() {
        for v in Self.units {
            let cosine: Double = GlassShading.facing(normal: v, toViewer: v)
            #expect(cosine == 1, "v \(v)")
        }
    }

    @Test func facingIsZeroForOppositeVectors() {
        for v in Self.units {
            let cosine: Double = GlassShading.facing(normal: v, toViewer: -v)
            #expect(cosine == 0, "v \(v)")
        }
    }

    @Test func facingIgnoresLengthAndStaysInUnitRange() {
        let n: SIMD3<Double> = SIMD3<Double>(0, 0, 5)
        let v: SIMD3<Double> = SIMD3<Double>(0, 3, 3)
        let cosine: Double = GlassShading.facing(normal: n, toViewer: v)
        #expect(abs(cosine - 0.5.squareRoot()) < 1e-12)
        for v in Self.units {
            for w in Self.units {
                let c: Double = GlassShading.facing(normal: v * 4, toViewer: w * 0.25)
                #expect(c >= 0 && c <= 1, "v \(v) w \(w)")
            }
        }
    }

    @Test func facingIsZeroForZeroTinyAndNonFiniteVectors() {
        let good: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let bad: [SIMD3<Double>] = [
            SIMD3<Double>.zero,
            SIMD3<Double>(1e-11, 0, 0),
            SIMD3<Double>(Double.nan, 0, 1),
            SIMD3<Double>(0, Double.infinity, 1),
            SIMD3<Double>(0, 0, -Double.infinity),
        ]
        for b in bad {
            #expect(GlassShading.facing(normal: b, toViewer: good) == 0, "normal \(b)")
            #expect(GlassShading.facing(normal: good, toViewer: b) == 0, "viewer \(b)")
        }
    }

    @Test func rimEqualsSurfaceShadingForValidArguments() throws {
        let normals: [SIMD3<Double>] = [SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 0, 0), SIMD3<Double>(1, 1, 1)]
        let viewer: SIMD3<Double> = SIMD3<Double>(0, 0.5, 2)
        let powers: [Double] = [0.5, 2, 16]
        let intensities: [Double] = [0, 1.5, 16]
        for n in normals {
            for power in powers {
                for intensity in intensities {
                    let want: Double = try SurfaceShading.rimEmission(normal: n, toViewer: viewer, power: power,
                                                                      intensity: intensity)
                    let got: Double = GlassShading.rim(normal: n, toViewer: viewer, power: power,
                                                       intensity: intensity)
                    #expect(got == want, "n \(n) power \(power) intensity \(intensity)")
                }
            }
        }
    }

    @Test func rimIsZeroWhenRefused() {
        let n: SIMD3<Double> = SIMD3<Double>(1, 0, 0)
        let v: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        // Grazing view: a valid rim would give the full intensity, so 0 shows the refusal.
        let badPowers: [Double] = [0.25, 17, Double.nan]
        for power in badPowers {
            #expect(GlassShading.rim(normal: n, toViewer: v, power: power, intensity: 2) == 0, "power \(power)")
        }
        let badIntensities: [Double] = [-1, 17, Double.nan]
        for intensity in badIntensities {
            #expect(GlassShading.rim(normal: n, toViewer: v, power: 2, intensity: intensity) == 0,
                    "intensity \(intensity)")
        }
        #expect(GlassShading.rim(normal: n, toViewer: v, power: 2, intensity: 2) == 2)
    }

    @Test func filmIsZeroWithoutStrength() {
        let strengths: [Double] = [0, -1, Double.nan]
        for strength in strengths {
            let rgb: SIMD3<Double> = GlassShading.film(cosTheta: 0.7, thicknessNm: 420, filmIndex: 1.5,
                                                       strength: strength)
            #expect(rgb == SIMD3<Double>.zero, "strength \(strength)")
        }
    }

    @Test func filmEqualsSurfaceShadingAboveZeroStrength() throws {
        let cosines: [Double] = [0, 0.5, 1]
        let thicknesses: [Double] = [100, 420, 1000]
        let indices: [Double] = [1.2, 1.5, 2.0]
        for cosTheta in cosines {
            for thickness in thicknesses {
                for index in indices {
                    let want: SIMD3<Double> = try SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: thickness,
                                                                          filmIndex: index)
                    let weak: SIMD3<Double> = GlassShading.film(cosTheta: cosTheta, thicknessNm: thickness,
                                                                filmIndex: index, strength: 0.1)
                    let strong: SIMD3<Double> = GlassShading.film(cosTheta: cosTheta, thicknessNm: thickness,
                                                                  filmIndex: index, strength: 3)
                    #expect(weak == want, "cos \(cosTheta) d \(thickness) n \(index)")
                    #expect(strong == want, "the caller applies the strength")
                }
            }
        }
    }

    @Test func filmIsZeroWhenRefused() {
        let cases: [(Double, Double, Double)] = [
            (-0.1, 420, 1.5), (1.1, 420, 1.5), (0.5, 99, 1.5), (0.5, 1001, 1.5), (0.5, 420, 1.1), (0.5, 420, 2.1),
            (Double.nan, 420, 1.5),
        ]
        for (cosTheta, thickness, index) in cases {
            let rgb: SIMD3<Double> = GlassShading.film(cosTheta: cosTheta, thicknessNm: thickness, filmIndex: index,
                                                       strength: 1)
            #expect(rgb == SIMD3<Double>.zero, "cos \(cosTheta) d \(thickness) n \(index)")
        }
    }

    @Test func tintInterpolatesFromWhiteToColour() {
        let white: SIMD3<Double> = SIMD3<Double>(1, 1, 1)
        let colour: SIMD3<Double> = SIMD3<Double>(0.2, 0.6, 0.9)
        #expect(GlassShading.tint(white: white, colour: colour, share: 0) == white)
        // white + (colour - white) × 1 rounds in the last place (the games' formula, kept byte-identical).
        let full: SIMD3<Double> = GlassShading.tint(white: white, colour: colour, share: 1)
        for c in 0..<3 {
            #expect(abs(full[c] - colour[c]) < 1e-15, "full channel \(c)")
        }
        let mid: SIMD3<Double> = GlassShading.tint(white: white, colour: colour, share: 0.5)
        let want: SIMD3<Double> = SIMD3<Double>(0.6, 0.8, 0.95)
        for c in 0..<3 {
            #expect(abs(mid[c] - want[c]) < 1e-15, "channel \(c)")
        }
    }
}
