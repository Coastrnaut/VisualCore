// GradientLocksmithLookProbeTests — feature R03-G06-05 T-R03G0605-002 (research D2, D8; plan §Implementation
// split). Before agents' look is installed, evaluates the research D2 class formulas directly on the shared functions
// (`LitShading`, `SurfaceShading`, `HueWheel.z12`, `TravellingWave`) at the proposed constants over 64 normals facing
// a fixed view and prints `PROBE class-luminance <class> mean=<m> max=<x>`. The constants stand when open hub > held
// ring > glass > metal (silver and gold) > backdrop by mean linear luminance, every non-emissive class stays below its
// cap, and the ring's peak sRGB luminance is at least 0.6 for every hue. Shared functions only: the look types are not
// used. Deterministic; no seed.
import Foundation
import Testing
import VisualCoreParameters
import VisualCoreShaderSource

@Suite("GradientLocksmithLookProbe")
struct GradientLocksmithLookProbeTests {
    /// The proposed light (research D8), the same as Color Alchemy Spires'.
    static func light() throws -> LitLight {
        let key: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
        return try LitLight(keyLight: key / (key * key).sum().squareRoot(), keyIntensity: 0.9,
                            ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                            ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                            specularIntensity: 0.35)
    }

    /// The fixed view direction from the surface to the viewer: from above and in front.
    static let toViewer: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)

    /// 64 unit normals of the hemisphere facing the viewer (8 polar × 8 azimuth rings).
    static var normals: [SIMD3<Double>] {
        var result: [SIMD3<Double>] = []
        for i in 0..<8 {
            let polar: Double = (Double(i) + 0.5) / 8 * Double.pi / 2
            for j in 0..<8 {
                let azimuth: Double = Double(j) / 8 * 2 * Double.pi
                let local: SIMD3<Double> = SIMD3<Double>(sin(polar) * cos(azimuth), sin(polar) * sin(azimuth),
                                                         cos(polar))
                // Rotate local +z onto the view direction (0, 0.6, 0.8): rotation about x.
                let c: Double = 0.8, s: Double = 0.6
                result.append(SIMD3<Double>(local.x, c * local.y + s * local.z, -s * local.y + c * local.z))
            }
        }
        return result
    }

    // Proposed constants (research D2).
    static let glassWhite: SIMD3<Double> = SIMD3<Double>(0.90, 0.90, 0.95)
    static let glassAlbedo: Double = 0.30
    static let glassTint: Double = 0.7
    static let glassCap: Double = 0.25
    static let sheenEdgePower: Double = 8
    static let silverColor: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    static let goldColor: SIMD3<Double> = SIMD3<Double>(1.00, 0.80, 0.40)
    static let metalAlbedo: Double = 0.30
    static let metalCap: Double = 0.18
    static let pegAlbedo: Double = 0.30
    static let pegCore: Double = 1.6
    static let dimLevel: Double = 0.5
    static let dimCap: Double = 0.25
    static let amber: SIMD3<Double> = SIMD3<Double>(1.00, 0.70, 0.35)
    static let beltAlbedo: Double = 0.15
    static let beltCore: Double = 0.15
    static let beltCap: Double = 0.25
    static let warm: SIMD3<Double> = SIMD3<Double>(1.00, 0.92, 0.75)
    static let hubCore: Double = 2.0
    static let backdropInner: SIMD3<Double> = SIMD3<Double>(0.020, 0.025, 0.050)

    /// Mean and max linear luminance of `shade` over the normals.
    static func stats(_ shade: (SIMD3<Double>) throws -> SIMD3<Double>) rethrows -> (mean: Double, max: Double) {
        var sum: Double = 0
        var top: Double = 0
        for n in normals {
            let l: Double = LitShading.luminance(try shade(n))
            sum += l
            top = max(top, l)
        }
        return (sum / Double(normals.count), top)
    }

    /// One probe line.
    static func line(_ name: String, _ value: (mean: Double, max: Double)) {
        print("PROBE class-luminance \(name) mean=\(String(format: "%.4f", value.mean)) "
              + "max=\(String(format: "%.4f", value.max))")
    }

    @Test("the proposed constants give the class order, the caps and bright held rings")
    func classLuminance() throws {
        let light: LitLight = try Self.light()
        let v: SIMD3<Double> = Self.toViewer
        func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
        }
        func base(_ n: SIMD3<Double>) -> SIMD3<Double> { LitShading.base(normal: n, toViewer: v, light: light) }
        let wheel: HueWheel = HueWheel.z12

        let silver = Self.stats { n in
            LitShading.capLuminance(Self.silverColor * Self.metalAlbedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let gold = Self.stats { n in
            LitShading.capLuminance(Self.goldColor * Self.metalAlbedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let hubOpen = Self.stats { n in Self.warm * (Self.metalAlbedo * base(n) + Self.hubCore) + spec(n) }
        // Belt at a pulse crest (wave phase 1/4 at beat 0: position = length / 4), tier 0 amplitudes.
        let beltGain: Double = TravellingWave.gain(core: Self.beltCore, wave: 0.30, length: 0.25, rhythm: 0.10,
                                                   position: 0.0625, beat: 0, period: 480)
        let belt = Self.stats { n in
            LitShading.capLuminance(Self.amber * (Self.beltAlbedo * base(n) + beltGain), cap: Self.beltCap)
        }
        var glassMean: Double = .infinity
        var glassMax: Double = 0
        var ringMean: Double = .infinity
        var ringMaxMean: Double = 0
        var ringPeakSRGB: Double = .infinity
        var dimMax: Double = 0
        for hue in 0..<12 {
            let h: SIMD3<Double> = wheel.linear(step: Double(hue))
            let tint: SIMD3<Double> = Self.glassWhite + (h - Self.glassWhite) * Self.glassTint
            let glass = try Self.stats { n in
                let cosTheta: Double = min(max((n * v).sum() / (v * v).sum().squareRoot(), 0), 1)
                let rim: Double = try SurfaceShading.rimEmission(normal: n, toViewer: v, power: 2.5, intensity: 0.35)
                let film: SIMD3<Double> = try SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: 420,
                                                                       filmIndex: 1.45)
                let c: SIMD3<Double> = tint * Self.glassAlbedo * base(n) + spec(n) + tint * rim
                    + film * (0.40 * pow(1 - cosTheta, Self.sheenEdgePower))
                return LitShading.capLuminance(c, cap: Self.glassCap)
            }
            Self.line("glass-\(hue)", glass)
            glassMean = min(glassMean, glass.mean)
            glassMax = max(glassMax, glass.max)
            let ring = Self.stats { n in h * Self.pegAlbedo * base(n) + spec(n) + h * Self.pegCore }
            let peak: Double = Self.normals.map { n in
                LitShading.luminance(LitShading.encode(LitShading.fitted(
                    h * Self.pegAlbedo * base(n) + spec(n) + h * Self.pegCore)))
            }.max() ?? 0
            let dim = Self.stats { n in
                LitShading.capLuminance(h * (Self.pegAlbedo * base(n) + Self.dimLevel) + spec(n), cap: Self.dimCap)
            }
            print("PROBE class-luminance ring-\(hue) mean=\(String(format: "%.4f", ring.mean)) "
                  + "peakSRGB=\(String(format: "%.4f", peak)) dim-mean=\(String(format: "%.4f", dim.mean)) "
                  + "dim-max=\(String(format: "%.4f", dim.max))")
            ringMean = min(ringMean, ring.mean)
            ringMaxMean = max(ringMaxMean, ring.mean)
            ringPeakSRGB = min(ringPeakSRGB, peak)
            dimMax = max(dimMax, dim.max)
        }
        let backdrop: Double = LitShading.luminance(Self.backdropInner)
        Self.line("silver", silver)
        Self.line("gold", gold)
        Self.line("hub-open", hubOpen)
        Self.line("belt-crest", belt)
        print("PROBE class-luminance backdrop centre=\(String(format: "%.4f", backdrop))")
        print("PROBE class-luminance glass-min-mean=\(String(format: "%.4f", glassMean)) "
              + "ring-min-mean=\(String(format: "%.4f", ringMean)) "
              + "ring-max-mean=\(String(format: "%.4f", ringMaxMean))")
        #expect(hubOpen.mean > ringMaxMean)
        #expect(ringMean > glassMean)
        #expect(glassMean > max(silver.mean, gold.mean))
        #expect(min(silver.mean, gold.mean) > backdrop)
        #expect(silver.max <= Self.metalCap + 1e-9)
        #expect(gold.max <= Self.metalCap + 1e-9)
        #expect(glassMax <= Self.glassCap + 1e-9)
        #expect(dimMax <= Self.dimCap + 1e-9)
        #expect(belt.max <= Self.beltCap + 1e-9)
        #expect(ringPeakSRGB >= 0.6)
    }
}
