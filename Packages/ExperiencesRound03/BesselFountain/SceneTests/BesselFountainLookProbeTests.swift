// BesselFountainLookProbeTests — feature R03-G07-05 T-R03G0705-002 (research D2, D8, D10; plan §Implementation
// split). Before the agents' look is installed, evaluates the research D2 class formulas directly on the shared
// functions (`LitShading`, `SurfaceShading`, `GlassShading`, `TravellingWave`) at the proposed constants over 64
// normals facing a fixed view and prints `PROBE class-luminance <class> mean=<m> max=<x>`. The constants stand when
// passed crown > rising water at the top of the ramp > beads > metal > backdrop by mean linear luminance, every
// non-emissive class stays at or below its cap, the not-rising water emission at the top of the ramp with the
// largest ripple and rhythm gain stays below the glow threshold while the rising emission exceeds it, and a passed
// crown exceeds the threshold at a face-on normal. Shared functions only: the look types are not used.
// Deterministic; no seed. The constants are the probe's proposals as revised by the still measures (glowBase 0.15,
// risingGain 4.0; plan §Implementation decisions).
import Foundation
import Testing
import VisualCoreShaderSource

@Suite("BesselFountainLookProbe")
struct BesselFountainLookProbeTests {
    /// The proposed light (research D8), the same as the other round-three games'.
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

    // Proposed constants (research D2, D8).
    static let water: SIMD3<Double> = SIMD3<Double>(0.20, 0.65, 0.95)
    static let waterAlbedo: Double = 0.30
    static let glowBase: Double = 0.15
    static let glowSpan: Double = 0.30
    static let risingGain: Double = 4.0
    static let silver: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    static let metalAlbedo: Double = 0.30
    static let metalCap: Double = 0.07
    static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.78, 0.35)
    static let crownAlbedo: Double = 0.30
    static let crownCore: Double = 1.4
    static let dimLevel: Double = 0.10
    static let cap: Double = 0.25
    static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    static let amber: SIMD3<Double> = SIMD3<Double>(1.0, 0.55, 0.15)
    static let glassAlbedo: Double = 0.30
    static let lidTint: Double = 0.8
    static let lidSheen: Double = 0.40
    static let cool: SIMD3<Double> = SIMD3<Double>(0.85, 0.90, 1.0)
    static let cyan: SIMD3<Double> = SIMD3<Double>(0.30, 0.90, 1.0)
    static let magenta: SIMD3<Double> = SIMD3<Double>(1.0, 0.35, 0.80)
    static let beadAlbedo: Double = 0.30
    static let beadCore: Double = 0.15
    static let tileAmber: SIMD3<Double> = SIMD3<Double>(1.0, 0.70, 0.30)
    static let pumpCore: Double = 0.15
    static let backdropInner: SIMD3<Double> = SIMD3<Double>(0.010, 0.030, 0.040)
    static let threshold: Double = 0.55
    /// The largest tier-0 ripple gain: 1 + ripple 0.25 + rhythm 0.10.
    static let rippleTop: Double = 1.35

    /// Mean and max linear luminance of `shade` over the normals.
    static func stats(_ shade: (SIMD3<Double>) -> SIMD3<Double>) -> (mean: Double, max: Double) {
        var sum: Double = 0
        var top: Double = 0
        for n in normals {
            let l: Double = LitShading.luminance(shade(n))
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

    @Test("the proposed constants give the class order, the caps and the rising threshold")
    func classLuminance() throws {
        let light: LitLight = try Self.light()
        let v: SIMD3<Double> = Self.toViewer
        func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
        }
        func base(_ n: SIMD3<Double>) -> SIMD3<Double> { LitShading.base(normal: n, toViewer: v, light: light) }
        func waterColour(_ n: SIMD3<Double>, t: Double, ripple: Double, rising: Bool) -> SIMD3<Double> {
            let rim: Double = GlassShading.rim(normal: n, toViewer: v, power: 2.5, intensity: 0.35)
            let gain: Double = (Self.glowBase + Self.glowSpan * t) * (rising ? Self.risingGain : 1)
            return Self.water * Self.waterAlbedo * base(n) + spec(n) + Self.water * rim + Self.water * gain * ripple
        }
        var waterLines: [String: (mean: Double, max: Double)] = [:]
        for t in [0.0, 0.5, 1.0] {
            for rising in [false, true] {
                let name: String = "water-t\(t)-\(rising ? "rising" : "still")"
                let value = Self.stats { n in waterColour(n, t: t, ripple: 1, rising: rising) }
                waterLines[name] = value
                Self.line(name, value)
            }
        }
        let emissionStill: Double = LitShading.luminance(Self.water * (Self.glowBase + Self.glowSpan) * Self.rippleTop)
        let emissionRising: Double = LitShading.luminance(Self.water * (Self.glowBase + Self.glowSpan)
                                                              * Self.risingGain)
        print("PROBE class-luminance water-emission still-peak=\(String(format: "%.4f", emissionStill)) "
              + "rising-at-1=\(String(format: "%.4f", emissionRising))")
        let metal = Self.stats { n in
            LitShading.capLuminance(Self.silver * Self.metalAlbedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let crownPassed = Self.stats { n in Self.gold * (Self.crownAlbedo * base(n) + Self.crownCore) + spec(n) }
        let crownFaceOn: Double = LitShading.luminance(Self.gold * (Self.crownAlbedo * base(v / 1) + Self.crownCore)
                                                           + spec(v))
        let crownDim = Self.stats { n in
            LitShading.capLuminance(Self.gold * (Self.crownAlbedo * base(n) + Self.dimLevel) + spec(n), cap: Self.cap)
        }
        func glass(_ tint: SIMD3<Double>) -> (mean: Double, max: Double) {
            Self.stats { n in
                LitShading.capLuminance(GlassShading.colour(tint: tint, albedo: Self.glassAlbedo, lit: base(n),
                                                            specular: spec(n), normal: n, toViewer: v, rimPower: 2.5,
                                                            rimIntensity: 0.35, thicknessNm: 420, filmIndex: 1.45,
                                                            filmStrength: Self.lidSheen, edgePower: 8),
                                        cap: Self.cap)
            }
        }
        let lidClear = glass(Self.frosted)
        let lidTouched = glass(GlassShading.tint(white: Self.frosted, colour: Self.amber, share: Self.lidTint))
        func bead(_ colour: SIMD3<Double>) -> (mean: Double, max: Double) {
            Self.stats { n in
                LitShading.capLuminance(colour * (Self.beadAlbedo * base(n) + Self.beadCore) + spec(n), cap: Self.cap)
            }
        }
        let modeBead = bead(Self.cool)
        let beadPositive = bead(Self.cyan)
        let beadNegative = bead(Self.magenta)
        let tileUsed = Self.stats { n in
            LitShading.capLuminance(Self.tileAmber * (Self.metalAlbedo * base(n) + Self.pumpCore) + spec(n),
                                    cap: Self.cap)
        }
        let backdrop: Double = LitShading.luminance(Self.backdropInner)
        Self.line("metal", metal)
        Self.line("crown-passed", crownPassed)
        Self.line("crown-dim", crownDim)
        Self.line("lid-clear", lidClear)
        Self.line("lid-touched", lidTouched)
        Self.line("mode-bead", modeBead)
        Self.line("bead-positive", beadPositive)
        Self.line("bead-negative", beadNegative)
        Self.line("tile-used", tileUsed)
        print("PROBE class-luminance crown-face-on=\(String(format: "%.4f", crownFaceOn)) "
              + "backdrop centre=\(String(format: "%.4f", backdrop))")
        let risingTop: Double = waterLines["water-t1.0-rising"]?.mean ?? 0
        let beadsMax: Double = max(modeBead.mean, beadPositive.mean, beadNegative.mean)
        let beadsMin: Double = min(modeBead.mean, beadPositive.mean, beadNegative.mean)
        #expect(crownPassed.mean > risingTop)
        #expect(risingTop > beadsMax)
        #expect(beadsMin > metal.mean)
        #expect(metal.mean > backdrop)
        #expect(metal.max <= Self.metalCap + 1e-9)
        for value in [crownDim, lidClear, lidTouched, modeBead, beadPositive, beadNegative, tileUsed] {
            #expect(value.max <= Self.cap + 1e-9)
        }
        #expect(emissionStill < Self.threshold)
        #expect(emissionRising > Self.threshold)
        #expect(crownFaceOn > Self.threshold)
    }
}
