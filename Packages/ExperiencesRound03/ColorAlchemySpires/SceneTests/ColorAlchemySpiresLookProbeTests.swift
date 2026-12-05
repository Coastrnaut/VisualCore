// ColorAlchemySpiresLookProbeTests — feature R03-G05-05 T-R03G0505-002 (research D3, D10; plan §Implementation
// split). Before agents draft the look, evaluates the research D3 class formulas directly on the shared functions
// (`LitShading`, `SurfaceShading`, `HueWheel.z12`, `TravellingWave`) at the proposed constants over 64 normals facing
// a fixed view and prints `PROBE class-luminance <class> mean=<m> max=<x>`. The constants stand when held beam > glass
// > stone > rock > backdrop by mean linear luminance, every non-emissive class stays below its cap, and the held beam
// peak sRGB luminance at a pulse crest is at least 0.6 for every hue. Shared functions only: the look types are not
// used. Deterministic; no seed.
import Foundation
import Testing
import VisualCoreParameters
import VisualCoreShaderSource

@Suite("ColorAlchemySpiresLookProbe")
struct ColorAlchemySpiresLookProbeTests {
    /// The proposed light (research D10), the same as Harmonic Archipelago's.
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

    // Proposed constants (research D3).
    static let stoneColor: SIMD3<Double> = SIMD3<Double>(0.80, 0.86, 1.00)
    static let stoneAlbedo: Double = 0.30
    static let stoneCap: Double = 0.18
    static let glassWhite: SIMD3<Double> = SIMD3<Double>(0.90, 0.90, 0.95)
    static let glassAlbedo: Double = 0.30
    static let glassTint: Double = 0.7
    static let glassCap: Double = 0.25
    static let tipColor: SIMD3<Double> = SIMD3<Double>(1.00, 0.85, 0.45)
    static let tipAlbedo: Double = 0.35
    static let rockColor: SIMD3<Double> = SIMD3<Double>(0.45, 0.40, 0.38)
    static let rockAlbedo: Double = 0.25
    static let rockCap: Double = 0.08
    static let beamAlbedo: Double = 0.15
    static let dimLevel: Double = 0.6
    static let backdropInner: SIMD3<Double> = SIMD3<Double>(0.030, 0.020, 0.045)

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

    @Test("the proposed constants give the class order, the caps and bright held beams")
    func classLuminance() throws {
        let light: LitLight = try Self.light()
        let v: SIMD3<Double> = Self.toViewer
        func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
        }
        func base(_ n: SIMD3<Double>) -> SIMD3<Double> { LitShading.base(normal: n, toViewer: v, light: light) }
        let wheel: HueWheel = HueWheel.z12

        let stone = Self.stats { n in
            LitShading.capLuminance(Self.stoneColor * Self.stoneAlbedo * base(n) + spec(n), cap: Self.stoneCap)
        }
        let rock = Self.stats { n in
            LitShading.capLuminance(Self.rockColor * Self.rockAlbedo * base(n) + spec(n), cap: Self.rockCap)
        }
        let tip = Self.stats { n in
            LitShading.capLuminance(Self.tipColor * Self.tipAlbedo * base(n) + spec(n), cap: Self.glassCap)
        }
        var glassMean: Double = .infinity
        var glassMax: Double = 0
        var heldMean: Double = .infinity
        var heldPeakSRGB: Double = .infinity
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
                    + film * (0.35 * (1 - cosTheta))
                return LitShading.capLuminance(c, cap: Self.glassCap)
            }
            print("PROBE class-luminance glass-\(hue) mean=\(String(format: "%.4f", glass.mean)) "
                  + "max=\(String(format: "%.4f", glass.max))")
            glassMean = min(glassMean, glass.mean)
            glassMax = max(glassMax, glass.max)
            // Held beam at a pulse crest (wave phase 1/4 at beat 0: position = length / 4).
            let gain: Double = TravellingWave.gain(core: 1.6, wave: 0.20, length: 0.25, rhythm: 0.10,
                                                   position: 0.0625, beat: 0, period: 480)
            let held = Self.stats { n in h * Self.beamAlbedo * base(n) + h * gain }
            let peak: Double = Self.normals.map { n in
                LitShading.luminance(LitShading.encode(LitShading.fitted(h * Self.beamAlbedo * base(n) + h * gain)))
            }.max() ?? 0
            let dim = Self.stats { n in
                LitShading.capLuminance(h * (Self.beamAlbedo * base(n) + Self.dimLevel) + spec(n), cap: 0.25)
            }
            print("PROBE class-luminance held-\(hue) mean=\(String(format: "%.4f", held.mean)) "
                  + "peakSRGB=\(String(format: "%.4f", peak)) dim-max=\(String(format: "%.4f", dim.max))")
            heldMean = min(heldMean, held.mean)
            heldPeakSRGB = min(heldPeakSRGB, peak)
            dimMax = max(dimMax, dim.max)
        }
        let backdrop: Double = LitShading.luminance(Self.backdropInner)
        print("PROBE class-luminance stone mean=\(String(format: "%.4f", stone.mean)) "
              + "max=\(String(format: "%.4f", stone.max))")
        print("PROBE class-luminance rock mean=\(String(format: "%.4f", rock.mean)) "
              + "max=\(String(format: "%.4f", rock.max))")
        print("PROBE class-luminance tip mean=\(String(format: "%.4f", tip.mean)) "
              + "max=\(String(format: "%.4f", tip.max))")
        print("PROBE class-luminance backdrop centre=\(String(format: "%.4f", backdrop))")
        print("PROBE class-luminance glass-min-mean=\(String(format: "%.4f", glassMean)) "
              + "held-min-mean=\(String(format: "%.4f", heldMean))")
        #expect(heldMean > glassMean)
        #expect(glassMean > stone.mean)
        #expect(stone.mean > rock.mean)
        #expect(rock.mean > backdrop)
        #expect(stone.max <= Self.stoneCap + 1e-9)
        #expect(rock.max <= Self.rockCap + 1e-9)
        #expect(glassMax <= Self.glassCap + 1e-9)
        #expect(tip.max <= Self.glassCap + 1e-9)
        #expect(dimMax <= 0.25 + 1e-9)
        #expect(heldPeakSRGB >= 0.6)
    }
}
