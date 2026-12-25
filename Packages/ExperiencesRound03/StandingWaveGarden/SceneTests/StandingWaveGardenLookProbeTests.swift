// StandingWaveGardenLookProbeTests — feature R03-G10-05 T-R03G1005-005 (research D1, D3, D5, D6; plan
// §Implementation decisions). Before the agents' look is installed: (1) prints the vertex count of every shape the
// scene compiler merges, per detail row, built with the compiler's own builders and sizes (`PROBE runs …`), so the
// part-code runs of research D1 are measured rather than assumed; (2) evaluates the research D3 class formulas directly
// on the shared functions (`LitShading`, `GlassShading`) at the proposed constants over 64 normals facing a fixed view
// and prints `PROBE class-luminance <class> mean=<m> max=<x>`. The constants stand when a placed seed > the solved
// membrane (η averaged) > a lit socket > pale glass > metal > the backdrop by mean linear luminance with every compared
// mean below 1, every capped class stays at or below its cap, the unsolved membrane's whole face-on colour at η = 1
// with the largest pulse stays below the glow threshold while the solved membrane at η = 0.5, a placed seed and a lit
// socket exceed it face-on, and the films at η = 0, 0.5 and 1 differ pairwise by at least 0.05. Shared functions only:
// the look types are not used. Run 1 passed at the proposed constants; the GL stills then tuned crestBase 0.20,
// crestSpan 0.19 and seedCore 1.20 (research D3, 2026-12-25), which pass here too. Deterministic; no seed.
import Foundation
@testable import StandingWaveGardenScene
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

@Suite("StandingWaveGardenLookProbe")
struct StandingWaveGardenLookProbeTests {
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
                let c: Double = 0.8, s: Double = 0.6
                result.append(SIMD3<Double>(local.x, c * local.y + s * local.z, -s * local.y + c * local.z))
            }
        }
        return result
    }

    // Proposed constants (research D3, D6; spec input schema).
    static let palettes: [(name: String, crest: SIMD3<Double>, inner: SIMD3<Double>)] = [
        ("meadow", SIMD3<Double>(0.55, 1.00, 0.60), SIMD3<Double>(0.010, 0.026, 0.016)),
        ("tidewater", SIMD3<Double>(0.40, 0.85, 1.00), SIMD3<Double>(0.006, 0.020, 0.030)),
        ("dusk", SIMD3<Double>(0.85, 0.65, 1.00), SIMD3<Double>(0.022, 0.014, 0.030)),
        ("coral", SIMD3<Double>(1.00, 0.65, 0.55), SIMD3<Double>(0.030, 0.016, 0.012)),
        ("frost", SIMD3<Double>(0.85, 0.95, 1.00), SIMD3<Double>(0.018, 0.022, 0.030)),
    ]
    static let albedo: Double = 0.30
    static let crestBase: Double = 0.20
    static let crestSpan: Double = 0.19
    static let solvedGain: Double = 3.0
    static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.80, 0.35)
    static let seedCore: Double = 1.2
    static let amber: SIMD3<Double> = SIMD3<Double>(0.60, 0.40, 0.12)
    static let green: SIMD3<Double> = SIMD3<Double>(0.55, 0.95, 0.70)
    static let socketCore: Double = 0.55
    static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    static let white: SIMD3<Double> = SIMD3<Double>(0.95, 0.95, 0.92)
    static let warnTint: Double = 0.8
    static let cap: Double = 0.25
    static let metalCap: Double = 0.07
    static let frost: SIMD3<Double> = SIMD3<Double>(0.10, 0.10, 0.16)
    static let glassCap: Double = 0.12
    static let markCap: Double = 0.10
    static let markCore: Double = 0.05
    static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    static let filmMin: Double = 250
    static let filmMax: Double = 520
    static let filmIndex: Double = 1.45
    static let filmShare: Double = 0.60
    static let threshold: Double = 0.55
    /// The largest tier-0 pulse: 1 + pulse 0.25 · the largest ripple 1.15.
    static let pulseTop: Double = 1 + 0.25 * 1.15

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
        typealias C = StandingWaveGardenSceneCompiler
        for detail in GardenSceneDetail.table {
            let bead: Mesh = try Mesh.sphere(centre: Vec3(0, 0, C.frontZ), radius: C.beadRadius,
                                             segments: detail.sphereSegments)
            let rise: Mesh = try Mesh.capsule(from: Vec3(0, 0, C.frontZ), to: Vec3(0, 1, C.frontZ),
                                              radius: C.riseRadius, segments: detail.capsuleSegments)
            let socket: Mesh = try Mesh.capsule(from: Vec3(0, 0, C.backZ), to: Vec3(0, 0.5, C.backZ),
                                                radius: C.socketRadius, segments: detail.capsuleSegments)
            let thorn: Mesh = try Mesh.bevelledBox(size: Vec3(C.thornWidth, 0.5, C.thornDepth),
                                                   radius: C.thornBevel, segments: detail.bevelSegments)
            let post: Mesh = try Mesh.bevelledBox(size: C.postSize, radius: C.postBevel,
                                                  segments: detail.bevelSegments)
            let ground: Mesh = try Mesh.capsule(from: Vec3(0, 0, C.backZ), to: Vec3(2, 0, C.backZ),
                                                radius: C.groundRadius, segments: detail.capsuleSegments)
            let wallMark: Mesh = try Mesh.sphere(centre: Vec3(0, C.wallMarkY, 0), radius: C.wallMarkRadius,
                                                 segments: detail.sphereSegments)
            let modeSphere: Mesh = try Mesh.dialMark(at: Vec3(0, C.modeTop, 0), adjustable: true,
                                                     radius: C.modeMarkRadius, cubeSize: C.modeMarkSize,
                                                     cubeBevel: C.modeMarkBevel,
                                                     sphereSegments: detail.sphereSegments,
                                                     bevelSegments: detail.bevelSegments)
            let modeCube: Mesh = try Mesh.dialMark(at: Vec3(0, C.modeTop, 0), adjustable: false,
                                                   radius: C.modeMarkRadius, cubeSize: C.modeMarkSize,
                                                   cubeBevel: C.modeMarkBevel,
                                                   sphereSegments: detail.sphereSegments,
                                                   bevelSegments: detail.bevelSegments)
            print("PROBE runs row=\(detail.tier) bead=\(bead.positions.count) rise=\(rise.positions.count) "
                  + "socket=\(socket.positions.count) thorn=\(thorn.positions.count) post=\(post.positions.count) "
                  + "ground=\(ground.positions.count) wallMark=\(wallMark.positions.count) "
                  + "modeSphere=\(modeSphere.positions.count) modeCube=\(modeCube.positions.count)")
            let s: Int = detail.sphereSegments
            #expect(bead.positions.count == 4 * s * s + 1)
            #expect(wallMark.positions.count == bead.positions.count)
            #expect(modeSphere.positions.count == bead.positions.count)
            #expect(rise.positions.count == socket.positions.count)
            #expect(rise.positions.count == ground.positions.count)
            #expect(thorn.positions.count == post.positions.count)
        }
    }

    @Test("the proposed constants give the class order, the caps, the glow threshold and distinct films")
    func classLuminance() throws {
        let light: LitLight = try Self.light()
        let v: SIMD3<Double> = Self.toViewer
        func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
            SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: v, light: light))
        }
        func base(_ n: SIMD3<Double>) -> SIMD3<Double> { LitShading.base(normal: n, toViewer: v, light: light) }
        func glass(_ n: SIMD3<Double>, film: Double, share: Double) -> SIMD3<Double> {
            LitShading.capLuminance(GlassShading.colour(tint: Self.frosted, albedo: Self.albedo, lit: base(n),
                                                        specular: spec(n), normal: n, toViewer: v,
                                                        rimPower: 2.5, rimIntensity: 0.35, thicknessNm: film,
                                                        filmIndex: Self.filmIndex, filmStrength: share,
                                                        edgePower: 0),
                                    cap: Self.glassCap)
        }
        func film(_ eta: Double) -> Double { Self.filmMin + (Self.filmMax - Self.filmMin) * eta }
        func gain(_ eta: Double, pulse: Double, solved: Bool) -> Double {
            (Self.crestBase + Self.crestSpan * eta * pulse) * (solved ? Self.solvedGain : 1)
        }
        func membrane(_ n: SIMD3<Double>, crest: SIMD3<Double>, eta: Double, pulse: Double,
                      solved: Bool) -> SIMD3<Double> {
            glass(n, film: film(eta), share: Self.filmShare) + crest * gain(eta, pulse: pulse, solved: solved)
        }
        var solvedMeans: [Double] = []
        var openFacePeak: Double = 0
        var solvedFaceLeast: Double = .infinity
        for palette in Self.palettes {
            var solvedSum: Double = 0
            for eta in [0.0, 0.5, 1.0] {
                for solved in [false, true] {
                    let value = Self.stats { n in membrane(n, crest: palette.crest, eta: eta, pulse: 1,
                                                           solved: solved) }
                    Self.line("membrane-\(palette.name)-eta\(eta)-\(solved ? "solved" : "open")", value)
                    if solved { solvedSum += value.mean }
                }
            }
            solvedMeans.append(solvedSum / 3)
            let open: SIMD3<Double> = membrane(v, crest: palette.crest, eta: 1, pulse: Self.pulseTop, solved: false)
            openFacePeak = max(openFacePeak, LitShading.luminance(open))
            let solvedFace: SIMD3<Double> = membrane(v, crest: palette.crest, eta: 0.5, pulse: 1, solved: true)
            solvedFaceLeast = min(solvedFaceLeast, LitShading.luminance(solvedFace))
        }
        let seed = Self.stats { n in Self.gold * (Self.albedo * base(n) + Self.seedCore * 0.9) + spec(n) }
        let seedFace: Double = LitShading.luminance(Self.gold * (Self.albedo * base(v) + Self.seedCore * 0.9)
                                                    + spec(v))
        let unplaced = Self.stats { n in
            LitShading.capLuminance(Self.amber * (Self.albedo * base(n) + Self.seedCore * 1.1) + spec(n),
                                    cap: Self.cap)
        }
        let socket = Self.stats { n in Self.green * (Self.albedo * base(n) + Self.socketCore) + spec(n) }
        let socketFace: Double = LitShading.luminance(Self.green * (Self.albedo * base(v) + Self.socketCore)
                                                      + spec(v))
        let warn: SIMD3<Double> = GlassShading.tint(white: Self.steel, colour: Self.red, share: Self.warnTint)
        let snagged = Self.stats { n in LitShading.capLuminance(warn * Self.albedo * base(n) + spec(n), cap: Self.cap) }
        let metal = Self.stats { n in
            LitShading.capLuminance(Self.steel * Self.albedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let thornFrost = Self.stats { n in
            LitShading.capLuminance(Self.frost * Self.albedo * base(n) + spec(n), cap: Self.metalCap)
        }
        let pale = Self.stats { n in glass(n, film: Self.filmMin, share: 0) }
        let mark = Self.stats { n in
            LitShading.capLuminance(Self.white * (Self.albedo * base(n) + Self.markCore) + spec(n), cap: Self.markCap)
        }
        Self.line("seed-placed", seed)
        Self.line("seed-unplaced", unplaced)
        Self.line("socket-lit", socket)
        Self.line("thorn-snagged", snagged)
        Self.line("thorn-frost", thornFrost)
        Self.line("pale-glass", pale)
        Self.line("wall-mark", mark)
        Self.line("metal", metal)
        var backdropTop: Double = 0
        for palette in Self.palettes {
            let l: Double = LitShading.luminance(palette.inner)
            backdropTop = max(backdropTop, l)
            print("PROBE class-luminance backdrop-\(palette.name) centre=\(String(format: "%.4f", l))")
        }
        let filmColours: [SIMD3<Double>] = [0.0, 0.5, 1.0].map { eta in
            GlassShading.film(cosTheta: 0.8, thicknessNm: film(eta), filmIndex: Self.filmIndex, strength: 1)
                * Self.filmShare
        }
        var leastDistance: Double = .infinity
        for a in 0..<filmColours.count {
            for b in (a + 1)..<filmColours.count {
                let d: SIMD3<Double> = filmColours[a] - filmColours[b]
                leastDistance = min(leastDistance, (d * d).sum().squareRoot())
            }
        }
        let solvedTop: Double = solvedMeans.max() ?? 0
        let solvedLeast: Double = solvedMeans.min() ?? 0
        print("PROBE class-luminance solved-membrane-mean max=\(String(format: "%.4f", solvedTop)) "
              + "least=\(String(format: "%.4f", solvedLeast)) "
              + "open-face-peak=\(String(format: "%.4f", openFacePeak)) "
              + "solved-face-least=\(String(format: "%.4f", solvedFaceLeast)) "
              + "seed-face=\(String(format: "%.4f", seedFace)) socket-face=\(String(format: "%.4f", socketFace)) "
              + "film-least-distance=\(String(format: "%.4f", leastDistance))")
        #expect(seed.mean > solvedTop)
        #expect(solvedLeast > socket.mean)
        #expect(socket.mean > pale.mean)
        #expect(pale.mean > metal.mean)
        #expect(metal.mean > backdropTop)
        #expect([seed.mean, solvedTop, socket.mean].allSatisfy { $0 < 1 })
        #expect(metal.max <= Self.metalCap + 1e-9)
        #expect(thornFrost.max <= Self.metalCap + 1e-9)
        #expect(unplaced.max <= Self.cap + 1e-9)
        #expect(snagged.max <= Self.cap + 1e-9)
        #expect(mark.max <= Self.markCap + 1e-9)
        #expect(pale.max <= Self.glassCap + 1e-9)
        #expect(openFacePeak < Self.threshold)
        #expect(solvedFaceLeast > Self.threshold)
        #expect(seedFace > Self.threshold)
        #expect(socketFace > Self.threshold)
        #expect(leastDistance >= 0.05)
    }
}
