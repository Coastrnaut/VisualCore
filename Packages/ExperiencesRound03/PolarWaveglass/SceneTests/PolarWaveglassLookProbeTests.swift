// PolarWaveglassLookProbeTests — feature R03-G09-05 T-R03G0905-002 (research D1, D3, D5, D6; plan §Implementation
// decisions). Before the agents' look is installed: (1) prints the vertex count of every shape the scene compiler
// merges, per detail row, built with the same shared builders and arguments (`PROBE runs …`), so the part-code runs of
// research D1 are measured rather than assumed; (2) evaluates the research D3 class formulas directly on the shared
// functions (`LitShading`, `GlassShading`) at the proposed constants over 64 normals facing a fixed view and prints
// `PROBE class-luminance <class> mean=<m> max=<x>`. The constants stand when a held bead > the solved rim (ρ averaged)
// > a holding gate > the disk > the lenses > metal > the backdrop by mean linear luminance with every compared mean
// below 1, every capped class stays at or below its cap, the unsolved rim's whole face-on colour at ρ = 1 with the
// largest shimmer and rhythm gain stays below the glow threshold while the solved rim at ρ = 0.5, a held bead and a
// holding gate exceed it face-on, and the films at ρ = 0, 0.5 and 1 differ pairwise by at least 0.05. The lens mask is
// the centre sphere, pointer and adjustable marks; locks and fixed marks count as metal. Shared functions only: the
// look types are not used. Tuned in run 2 (2026-12-11): rimBase 0.12, rimSpan 0.20, solvedGain 3.5, gateCore 0.55,
// pointerCore 0.05, lens cap 0.10 and the ember rim (1.00, 0.70, 0.45); run 1 failed the open-rim threshold, the
// rim-over-gate order and the disk-over-lens order. Deterministic; no seed.
import Foundation
import PolarWaveglassScene
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

@Suite("PolarWaveglassLookProbe")
struct PolarWaveglassLookProbeTests {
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
    static let palettes: [(name: String, rim: SIMD3<Double>, inner: SIMD3<Double>)] = [
        ("moonglass", SIMD3<Double>(0.75, 0.85, 1.00), SIMD3<Double>(0.016, 0.020, 0.034)),
        ("tidepool", SIMD3<Double>(0.35, 0.95, 0.85), SIMD3<Double>(0.006, 0.024, 0.026)),
        ("nacre", SIMD3<Double>(1.00, 0.85, 0.92), SIMD3<Double>(0.026, 0.020, 0.024)),
        ("aurora", SIMD3<Double>(0.45, 1.00, 0.55), SIMD3<Double>(0.010, 0.026, 0.018)),
        ("ember", SIMD3<Double>(1.00, 0.70, 0.45), SIMD3<Double>(0.032, 0.014, 0.008)),
    ]
    static let albedo: Double = 0.30
    static let rimBase: Double = 0.12
    static let rimSpan: Double = 0.20
    static let solvedGain: Double = 3.5
    static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.80, 0.35)
    static let beadCore: Double = 1.05
    static let amber: SIMD3<Double> = SIMD3<Double>(0.60, 0.40, 0.12)
    static let cyan: SIMD3<Double> = SIMD3<Double>(0.55, 0.95, 1.0)
    static let gateCore: Double = 0.55
    static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    static let warnTint: Double = 0.8
    static let cap: Double = 0.25
    static let metalCap: Double = 0.07
    static let frost: SIMD3<Double> = SIMD3<Double>(0.10, 0.10, 0.16)
    static let glassCap: Double = 0.12
    /// The lens cap: the lens glass and pointer stay below the disk (probe run 1, 2026-12-11).
    static let lensCap: Double = 0.10
    static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    static let filmMin: Double = 250
    static let filmMax: Double = 520
    static let filmIndex: Double = 1.45
    static let filmShare: Double = 0.60
    static let pointerCore: Double = 0.05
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
        for detail in PolarSceneDetail.table {
            let outline: [Vec2] = try MeshOutline.polar(radii: [Double](repeating: 2, count: 24),
                                                        samples: detail.samples)
            let path: [Vec3] = outline.map { Vec3($0.x, $0.y, 0.05) }
            let tube: Mesh = try Mesh.tube(path: path, radius: 0.035, sides: detail.tubeSides, caps: false,
                                           closed: true)
            let sphere: Mesh = try Mesh.sphere(centre: Vec3(0, 0, 0), radius: 0.08, segments: detail.sphereSegments)
            let capsule: Mesh = try Mesh.capsule(from: Vec3(0, 0, 0), to: Vec3(0.28, 0, 0), radius: 0.03,
                                                 segments: detail.capsuleSegments)
            let box: Mesh = try Mesh.bevelledBox(size: Vec3(0.18, 0.18, 0.18), radius: 0.03,
                                                 segments: detail.bevelSegments)
            let cube: Mesh = try Mesh.bevelledBox(size: Vec3(0.07, 0.07, 0.07), radius: 0.015,
                                                  segments: detail.bevelSegments)
            let sector: [Vec2] = try MeshOutline.annularSector(inner: 1.0, outer: 1.1, from: 0,
                                                               to: 2 * Double.pi / 24, steps: detail.samples)
            let band: Mesh = try Mesh.extrusion(outline: sector, depth: 0.04, caps: true)
            print("PROBE runs row=\(detail.tier) tube=\(tube.positions.count) "
                  + "tubePerPoint=\(tube.positions.count / path.count) sphere=\(sphere.positions.count) "
                  + "capsule=\(capsule.positions.count) box=\(box.positions.count) cube=\(cube.positions.count) "
                  + "band=\(band.positions.count)")
            let s: Int = detail.sphereSegments
            #expect(sphere.positions.count == 4 * s * s + 1)
            #expect(box.positions.count == cube.positions.count)
            #expect(tube.positions.count == (path.count + 1) * (detail.tubeSides + 1))
        }
    }

    @Test("the proposed constants give the class order, the caps, the glow threshold and distinct disk films")
    func classLuminance() throws {
        let light: LitLight = try Self.light()
        let v: SIMD3<Double> = Self.toViewer
        func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
        }
        func base(_ n: SIMD3<Double>) -> SIMD3<Double> { LitShading.base(normal: n, toViewer: v, light: light) }
        func rimGain(_ rho: Double, solved: Bool) -> Double {
            (Self.rimBase + Self.rimSpan * rho) * (solved ? Self.solvedGain : 1)
        }
        // The rim per palette: unsolved and solved at ρ = 0, 0.5, 1; the solved mean averaged over ρ.
        var solvedRimMeans: [Double] = []
        var openFacePeak: Double = 0
        var solvedFaceLeast: Double = .infinity
        var compared: [Double] = []
        for palette in Self.palettes {
            var solvedSum: Double = 0
            for rho in [0.0, 0.5, 1.0] {
                for solved in [false, true] {
                    let value = Self.stats { n in
                        palette.rim * (Self.albedo * base(n) + rimGain(rho, solved: solved)) + spec(n)
                    }
                    Self.line("rim-\(palette.name)-rho\(rho)-\(solved ? "solved" : "open")", value)
                    if solved { solvedSum += value.mean }
                }
            }
            solvedRimMeans.append(solvedSum / 3)
            let open: SIMD3<Double> = palette.rim * (Self.albedo * base(v) + rimGain(1, solved: false)
                                                     * Self.shimmerTop) + spec(v)
            openFacePeak = max(openFacePeak, LitShading.luminance(open))
            let solvedFace: SIMD3<Double> = palette.rim * (Self.albedo * base(v) + rimGain(0.5, solved: true))
                + spec(v)
            solvedFaceLeast = min(solvedFaceLeast, LitShading.luminance(solvedFace))
        }
        let held = Self.stats { n in Self.gold * (Self.albedo * base(n) + Self.beadCore) + spec(n) }
        let heldFace: Double = LitShading.luminance(Self.gold * (Self.albedo * base(v) + Self.beadCore) + spec(v))
        let misplaced = Self.stats { n in
            LitShading.capLuminance(Self.amber * (Self.albedo * base(n) + Self.beadCore) + spec(n), cap: Self.cap)
        }
        let warn: SIMD3<Double> = GlassShading.tint(white: Self.steel, colour: Self.red, share: Self.warnTint)
        let stray = Self.stats { n in
            LitShading.capLuminance(warn * Self.albedo * base(n) + spec(n), cap: Self.cap)
        }
        let gate = Self.stats { n in Self.cyan * (Self.albedo * base(n) + Self.gateCore) + spec(n) }
        let gateFace: Double = LitShading.luminance(Self.cyan * (Self.albedo * base(v) + Self.gateCore) + spec(v))
        let metal = Self.stats { n in
            LitShading.capLuminance(Self.steel * Self.albedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let shardFrost = Self.stats { n in
            LitShading.capLuminance(Self.frost * Self.albedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let shardCrossed = Self.stats { n in
            LitShading.capLuminance(warn * Self.albedo * base(n) + spec(n), cap: Self.cap)
        }
        var diskMeans: [Double] = []
        for rho in [0.0, 0.5, 1.0] {
            let thickness: Double = Self.filmMin + (Self.filmMax - Self.filmMin) * rho
            let value = Self.stats { n in
                LitShading.capLuminance(GlassShading.colour(tint: Self.frosted, albedo: Self.albedo, lit: base(n),
                                                            specular: spec(n), normal: n, toViewer: v,
                                                            rimPower: 2.5, rimIntensity: 0.35,
                                                            thicknessNm: thickness, filmIndex: Self.filmIndex,
                                                            filmStrength: Self.filmShare, edgePower: 0),
                                        cap: Self.glassCap)
            }
            diskMeans.append(value.mean)
            Self.line("disk-rho\(rho)", value)
        }
        // The lens mask: the centre sphere and adjustable marks (lit frosted glass, no film) and the pointer.
        let lensGlass = Self.stats { n in
            LitShading.capLuminance(GlassShading.colour(tint: Self.frosted, albedo: Self.albedo, lit: base(n),
                                                        specular: spec(n), normal: n, toViewer: v,
                                                        rimPower: 2.5, rimIntensity: 0.35, thicknessNm: 250,
                                                        filmIndex: Self.filmIndex, filmStrength: 0, edgePower: 0),
                                    cap: Self.lensCap)
        }
        let pointer = Self.stats { n in
            LitShading.capLuminance(Self.frosted * (Self.albedo * base(n) + Self.pointerCore) + spec(n),
                                    cap: Self.lensCap)
        }
        Self.line("bead-held", held)
        Self.line("bead-misplaced", misplaced)
        Self.line("bead-stray", stray)
        Self.line("gate-holds", gate)
        Self.line("metal", metal)
        Self.line("shard-frost", shardFrost)
        Self.line("shard-crossed", shardCrossed)
        Self.line("lens-glass", lensGlass)
        Self.line("pointer", pointer)
        var backdropTop: Double = 0
        for palette in Self.palettes {
            let l: Double = LitShading.luminance(palette.inner)
            backdropTop = max(backdropTop, l)
            print("PROBE class-luminance backdrop-\(palette.name) centre=\(String(format: "%.4f", l))")
        }
        // Film colours at ρ = 0, 0.5, 1 at a typical facing (cosθ 0.8) and their least pairwise distance.
        let filmColours: [SIMD3<Double>] = [0.0, 0.5, 1.0].map { rho in
            GlassShading.film(cosTheta: 0.8, thicknessNm: Self.filmMin + (Self.filmMax - Self.filmMin) * rho,
                              filmIndex: Self.filmIndex, strength: 1) * Self.filmShare
        }
        var leastDistance: Double = .infinity
        for a in 0..<filmColours.count {
            for b in (a + 1)..<filmColours.count {
                let d: SIMD3<Double> = filmColours[a] - filmColours[b]
                leastDistance = min(leastDistance, (d * d).sum().squareRoot())
            }
        }
        let solvedRim: Double = solvedRimMeans.max() ?? 0
        let lensMean: Double = (lensGlass.mean + pointer.mean) / 2
        print("PROBE class-luminance solved-rim-mean max=\(String(format: "%.4f", solvedRim)) "
              + "least=\(String(format: "%.4f", solvedRimMeans.min() ?? 0)) "
              + "open-face-peak=\(String(format: "%.4f", openFacePeak)) "
              + "solved-face-least=\(String(format: "%.4f", solvedFaceLeast)) "
              + "held-face=\(String(format: "%.4f", heldFace)) gate-face=\(String(format: "%.4f", gateFace)) "
              + "lens-mean=\(String(format: "%.4f", lensMean)) "
              + "film-least-distance=\(String(format: "%.4f", leastDistance))")
        compared = [held.mean, solvedRim, gate.mean]
        #expect(held.mean > solvedRim)
        #expect((solvedRimMeans.min() ?? 0) > gate.mean)
        #expect(gate.mean > (diskMeans.max() ?? 1))
        #expect((diskMeans.min() ?? 0) > lensMean)
        #expect(lensMean > metal.mean)
        #expect(metal.mean > backdropTop)
        #expect(compared.allSatisfy { $0 < 1 })
        #expect(metal.max <= Self.metalCap + 1e-9)
        #expect(shardFrost.max <= Self.metalCap + 1e-9)
        #expect(misplaced.max <= Self.cap + 1e-9)
        #expect(stray.max <= Self.cap + 1e-9)
        #expect(shardCrossed.max <= Self.cap + 1e-9)
        #expect(pointer.max <= Self.lensCap + 1e-9)
        #expect((diskMeans.max() ?? 1) <= Self.glassCap + 1e-9)
        #expect(openFacePeak < Self.threshold)
        #expect(solvedFaceLeast > Self.threshold)
        #expect(heldFace > Self.threshold)
        #expect(gateFace > Self.threshold)
        #expect(leastDistance >= 0.05)
    }
}
