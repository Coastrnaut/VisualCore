// PhasePrismLookProbeTests — feature R03-G08-05 T-R03G0805-002 (research D1, D3, D5, D6; plan §Implementation
// decisions). Before the agents' look is installed: (1) prints the vertex count of every shape the scene compiler
// merges, per detail row, built with the same shared builders and arguments (`PROBE runs …`), so the part-code runs of
// research D1 are measured rather than assumed; (2) evaluates the research D3 class formulas directly on the shared
// functions (`LitShading`, `GlassShading`) at the proposed constants over 64 normals facing a fixed view and prints
// `PROBE class-luminance <class> mean=<m> max=<x>`. The constants stand when a full ring > a solved bead at full
// intensity > a source > a chamber > metal > the backdrop by mean linear luminance, every capped class stays at or
// below its cap, the unsolved bead at full intensity with the largest shimmer and rhythm gain stays below the glow
// threshold while the solved one and a face-on full ring exceed it, and the four dial films differ pairwise by at
// least 0.05; the chamber glass is capped at 0.12. Shared functions only: the look types are not used. Deterministic;
// no seed.
import Foundation
import PhasePrismScene
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

@Suite("PhasePrismLookProbe")
struct PhasePrismLookProbeTests {
    /// The proposed light (research D3), the same as the other round-three games'.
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

    // Proposed constants (research D3, D6; spec input schema).
    static let packets: [(name: String, colour: SIMD3<Double>)] = [("cyan", SIMD3<Double>(0.25, 0.85, 1.0)),
                                                                   ("magenta", SIMD3<Double>(1.0, 0.35, 0.85)),
                                                                   ("amber", SIMD3<Double>(1.0, 0.70, 0.25))]
    static let albedo: Double = 0.30
    static let beadBase: Double = 0.15
    static let beadSpan: Double = 0.28
    static let solvedGain: Double = 2.5
    static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.80, 0.35)
    static let ringCore: Double = 1.05
    static let dimLevel: Double = 0.10
    static let cap: Double = 0.25
    static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    static let cageTint: Double = 0.8
    static let metalCap: Double = 0.07
    /// The chamber glass cap: the full film otherwise reaches the 0.25 cap and outshines a magenta source (probe run
    /// 1, 2026-12-10); the luminance cap keeps the film's hue, so the dial stays readable.
    static let glassCap: Double = 0.12
    static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    static let films: [Double] = [250, 330, 410, 490]
    static let filmIndex: Double = 1.45
    static let filmShare: Double = 0.60
    static let pointerCore: Double = 0.20
    static let sourceCore: Double = 0.15
    static let palettes: [(name: String, inner: SIMD3<Double>)] = [("quartz", SIMD3<Double>(0.020, 0.018, 0.030)),
                                                                    ("citrine", SIMD3<Double>(0.030, 0.022, 0.008)),
                                                                    ("amethyst", SIMD3<Double>(0.022, 0.010, 0.035)),
                                                                    ("sapphire", SIMD3<Double>(0.008, 0.016, 0.040)),
                                                                    ("opal", SIMD3<Double>(0.018, 0.026, 0.030))]
    static let threshold: Double = 0.55
    /// The largest tier-0 shimmer gain: 1 + shimmer 0.25 + rhythm 0.10.
    static let shimmerTop: Double = 1.35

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

    @Test("the shapes the compiler merges have fixed vertex counts per detail row")
    func runLengths() throws {
        for detail in PrismSceneDetail.table {
            let box: Mesh = try Mesh.bevelledBox(size: Vec3(0.70, 0.16, 0.16), radius: 0.04,
                                                 segments: detail.bevelSegments)
            let guide: Mesh = try Mesh.bevelledBox(size: Vec3(0.12, 3.30, 0.12), radius: 0.03,
                                                   segments: detail.bevelSegments)
            let lock: Mesh = try Mesh.bevelledBox(size: Vec3(0.12, 0.12, 0.12), radius: 0.03,
                                                  segments: detail.bevelSegments)
            let capsule: Mesh = try Mesh.capsule(from: Vec3(0, 0, 0), to: Vec3(0, 0.16, 0), radius: 0.035,
                                                 segments: detail.capsuleSegments)
            let bar: Mesh = try Mesh.capsule(from: Vec3(0, -0.22, 0), to: Vec3(0, 0.22, 0), radius: 0.025,
                                             segments: detail.capsuleSegments)
            let sphere: Mesh = try Mesh.sphere(centre: Vec3(0, 0, 0), radius: 0.1, segments: detail.sphereSegments)
            let band: Mesh = try Mesh.band(inner: 0.17, outer: 0.20, bottom: -0.03, top: 0.03,
                                           segments: detail.bandSegments)
            print("PROBE runs row=\(detail.tier) box=\(box.positions.count) guide=\(guide.positions.count) "
                  + "lock=\(lock.positions.count) capsule=\(capsule.positions.count) bar=\(bar.positions.count) "
                  + "sphere=\(sphere.positions.count) band=\(band.positions.count)")
            let s: Int = detail.sphereSegments
            #expect(sphere.positions.count == 4 * s * s + 1)
            #expect(band.positions.count == 5 * (detail.bandSegments + 1))
            #expect(box.positions.count == lock.positions.count)
            #expect(box.positions.count == guide.positions.count)
            #expect(capsule.positions.count == bar.positions.count)
        }
    }

    @Test("the proposed constants give the class order, the caps, the glow threshold and distinct dial films")
    func classLuminance() throws {
        let light: LitLight = try Self.light()
        let v: SIMD3<Double> = Self.toViewer
        func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
        }
        func base(_ n: SIMD3<Double>) -> SIMD3<Double> { LitShading.base(normal: n, toViewer: v, light: light) }
        func beadGain(_ t: Double, solved: Bool) -> Double {
            (Self.beadBase + Self.beadSpan * t.squareRoot()) * (solved ? Self.solvedGain : 1)
        }
        var solvedTop: [Double] = []
        var unsolvedPeak: Double = 0
        for packet in Self.packets {
            for t in [1.0 / 64, 0.25, 1.0] {
                for solved in [false, true] {
                    let value = Self.stats { n in
                        packet.colour * (Self.albedo * base(n) + beadGain(t, solved: solved)) + spec(n)
                    }
                    Self.line("bead-\(packet.name)-t\(String(format: "%.4f", t))-\(solved ? "solved" : "open")",
                              value)
                    if t == 1, solved { solvedTop.append(value.mean) }
                }
            }
            // The whole face-on colour (lit, specular and emission), as the glow's threshold sees it.
            let face: SIMD3<Double> = packet.colour * (Self.albedo * base(v) + beadGain(1, solved: false)
                                                       * Self.shimmerTop) + spec(v)
            unsolvedPeak = max(unsolvedPeak, LitShading.luminance(face))
        }
        let solvedPeak: Double = Self.packets.map { packet in
            LitShading.luminance(packet.colour * beadGain(1, solved: true))
        }.min() ?? 0
        print("PROBE class-luminance bead-emission open-peak=\(String(format: "%.4f", unsolvedPeak)) "
              + "solved-least=\(String(format: "%.4f", solvedPeak))")
        let ringFull = Self.stats { n in Self.gold * (Self.albedo * base(n) + Self.ringCore) + spec(n) }
        let ringFaceOn: Double = LitShading.luminance(Self.gold * (Self.albedo * base(v) + Self.ringCore) + spec(v))
        let ringDim = Self.stats { n in
            LitShading.capLuminance(Self.gold * (Self.albedo * base(n) + Self.dimLevel) + spec(n), cap: Self.cap)
        }
        let cageTinted: SIMD3<Double> = GlassShading.tint(white: Self.steel, colour: Self.red, share: Self.cageTint)
        let cageLit = Self.stats { n in
            LitShading.capLuminance(cageTinted * Self.albedo * base(n) + spec(n), cap: Self.cap)
        }
        let metal = Self.stats { n in
            LitShading.capLuminance(Self.steel * Self.albedo * base(n) + spec(n), cap: Self.metalCap)
        }
        var chamberMeans: [Double] = []
        for (dial, thickness) in Self.films.enumerated() {
            let value = Self.stats { n in
                LitShading.capLuminance(GlassShading.colour(tint: Self.frosted, albedo: Self.albedo, lit: base(n),
                                                            specular: spec(n), normal: n, toViewer: v,
                                                            rimPower: 2.5, rimIntensity: 0.35,
                                                            thicknessNm: thickness, filmIndex: Self.filmIndex,
                                                            filmStrength: Self.filmShare, edgePower: 0),
                                        cap: Self.glassCap)
            }
            chamberMeans.append(value.mean)
            Self.line("chamber-dial\(dial)", value)
        }
        let pointer = Self.stats { n in
            LitShading.capLuminance(Self.frosted * (Self.albedo * base(n) + Self.pointerCore) + spec(n),
                                    cap: Self.cap)
        }
        var sourceMeans: [Double] = []
        for packet in Self.packets {
            let value = Self.stats { n in
                LitShading.capLuminance(packet.colour * (Self.albedo * base(n) + Self.sourceCore) + spec(n),
                                        cap: Self.cap)
            }
            sourceMeans.append(value.mean)
            Self.line("source-\(packet.name)", value)
        }
        Self.line("ring-full", ringFull)
        Self.line("ring-dim", ringDim)
        Self.line("cage-lit", cageLit)
        Self.line("metal", metal)
        Self.line("pointer", pointer)
        var backdropTop: Double = 0
        for palette in Self.palettes {
            let l: Double = LitShading.luminance(palette.inner)
            backdropTop = max(backdropTop, l)
            print("PROBE class-luminance backdrop-\(palette.name) centre=\(String(format: "%.4f", l))")
        }
        // Film colours of the four dials at a typical facing (cosθ 0.8) and their least pairwise distance.
        let filmColours: [SIMD3<Double>] = Self.films.map { thickness in
            GlassShading.film(cosTheta: 0.8, thicknessNm: thickness, filmIndex: Self.filmIndex, strength: 1)
                * Self.filmShare
        }
        var leastDistance: Double = .infinity
        for a in 0..<filmColours.count {
            for b in (a + 1)..<filmColours.count {
                let d: SIMD3<Double> = filmColours[a] - filmColours[b]
                leastDistance = min(leastDistance, (d * d).sum().squareRoot())
            }
        }
        print("PROBE class-luminance ring-face-on=\(String(format: "%.4f", ringFaceOn)) "
              + "film-least-distance=\(String(format: "%.4f", leastDistance))")
        let solvedLeast: Double = solvedTop.min() ?? 0
        #expect(ringFull.mean > (solvedTop.max() ?? 0))
        #expect(solvedLeast > (sourceMeans.max() ?? 0))
        #expect((sourceMeans.min() ?? 0) > (chamberMeans.max() ?? 0))
        #expect((chamberMeans.min() ?? 0) > metal.mean)
        #expect(metal.mean > backdropTop)
        #expect(metal.max <= Self.metalCap + 1e-9)
        #expect(ringDim.max <= Self.cap + 1e-9)
        #expect(cageLit.max <= Self.cap + 1e-9)
        #expect(pointer.max <= Self.cap + 1e-9)
        #expect((chamberMeans.max() ?? 1) <= Self.glassCap + 1e-9)
        #expect(unsolvedPeak < Self.threshold)
        #expect(solvedPeak > Self.threshold)
        #expect(ringFaceOn > Self.threshold)
        #expect(leastDistance >= 0.05)
    }
}
