// ColorVaultsLookProbeTests — feature R03-G16-05 T-R03G1605-016 (lead) (research D1, D3; plan §Run-checks row 24,
// §Order of work 3; spec §Model predictions; checklist CHK015, CHK050). A non-failing probe: it asserts nothing and
// only prints PROBE lines; a thrown error is printed as `PROBE error <text>`. Shared and committed code only: the look
// types of agent B are not installed, so the proposed constants of research D3 and spec §Input schema are written
// inline below. Lines, in order:
//   PROBE runs row=<r> hexagon=<n> tile=<n> sphere=<n> cube=<n> tube=<n>     (r = 0 … 3, `VaultSceneDetail.table`)
//   PROBE class-luminance <class> mean=<m> max=<x>     (linear luminance over 64 normals facing one fixed view; the
//         hue classes over the 12 hues, the floors over a grid of points of the hexagon, the tube over 48 fractional
//         steps; pulse and rhythm amplitudes 0; the backdrop per palette at its centre)
//   PROBE glow-reach <class> <face-on luminance>       (normal = view; the least over the hues, or over the 48 tube
//         steps; the solved pool centre at q = 0)
// The runs come from the compiler's own builders (`vaultMesh`, `gateMesh`, `lightsMesh`) and the shared
// `Mesh.sectorRing` it calls, at each detail row, on the compiler's `layout` of a three-chamber probe level (gate 1
// turns, gate 2 is pinned). Deterministic; no seed, no time.
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import ColorVaultsScene

/// The probe of the Color Vaults lit look (R03-G16-05 T-R03G1605-016): part-code run lengths per detail row and the
/// research D3 class luminances at the proposed constants, evaluated on the shared functions only. Non-failing: it
/// prints PROBE lines and never records an issue (see the file header).
@Suite("ColorVaultsLookProbeTests")
struct ColorVaultsLookProbeTests {
    fileprivate typealias Compiler = ColorVaultsSceneCompiler
    fileprivate typealias Level = ColorVaultsLevel

    // MARK: Proposed constants (research D3; spec §Input schema; tier 0, neutral variety)

    fileprivate static let probeSteel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    fileprivate static let probeFrosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    fileprivate static let probeRed: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    fileprivate static let probeAlbedo: Double = 0.30
    fileprivate static let probeTubeAlbedo: Double = 0.15
    fileprivate static let probeCap: Double = 0.25
    fileprivate static let probeMetalCap: Double = 0.07
    fileprivate static let probeFloorCap: Double = 0.25
    fileprivate static let probeTileCap: Double = 0.20
    fileprivate static let probeGlassCap: Double = 0.12
    fileprivate static let probeRimPower: Double = 2.5
    fileprivate static let probeRimIntensity: Double = 0.35
    fileprivate static let probeFilmEdgePower: Double = 0
    fileprivate static let probeFloorTint: Double = 0.5
    fileprivate static let probeTileTint: Double = 0.7
    fileprivate static let probeFilterAlbedo: Double = 0.30
    fileprivate static let probeWarnTint: Double = 0.8
    fileprivate static let probePoolLevel: Double = 0.28
    fileprivate static let probePoolRadius: Double = 0.85
    fileprivate static let probePoolFalloff: Double = 1.5
    fileprivate static let probeSolvedGain: Double = 2.5
    fileprivate static let probeTubeCore: Double = 1.6
    fileprivate static let probeBeaconCore: Double = 1.6
    fileprivate static let probeStarCore: Double = 0.65
    fileprivate static let probePointerCore: Double = 0.5
    fileprivate static let probeDimLevel: Double = 0.5
    fileprivate static let probeFilmMin: Double = 250
    fileprivate static let probeFilmMax: Double = 520
    fileprivate static let probeFilmIndex: Double = 1.45
    fileprivate static let probeFilmShare: Double = 0.50
    fileprivate static let probePulseLength: Double = 0.5
    fileprivate static let probeBeatPeriod: Int = 240
    /// The five backdrop inners in palette order (prism, amber, glacier, orchid, ember); one outer, radius 1,
    /// falloff 1.5.
    fileprivate static let probePaletteNames: [String] = ["prism", "amber", "glacier", "orchid", "ember"]
    fileprivate static let probePaletteInners: [SIMD3<Double>] = [
        SIMD3<Double>(0.020, 0.016, 0.036), SIMD3<Double>(0.034, 0.022, 0.008), SIMD3<Double>(0.008, 0.022, 0.034),
        SIMD3<Double>(0.030, 0.012, 0.030), SIMD3<Double>(0.034, 0.014, 0.008),
    ]
    fileprivate static let probeBackdropOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)

    /// The fixed view direction from the surface to the viewer (from above and in front, as the earlier probes).
    fileprivate static let probeView: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)

    /// The proposed light (the shared light of the earlier looks). Throws `LitShadingError`.
    fileprivate static func probeLight() throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: 0.9,
                     ambientSky: SIMD3<Double>(0.10, 0.11, 0.14), ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                     specularPower: 48, specularIntensity: 0.35)
    }

    /// 64 unit normals of the hemisphere facing `probeView` (8 polar × 8 azimuth rings, local +z rotated about x onto
    /// the view). Cost: O(64). Deterministic.
    fileprivate static func probeNormals() -> [SIMD3<Double>] {
        var result: [SIMD3<Double>] = []
        result.reserveCapacity(64)
        let c: Double = 0.8
        let s: Double = 0.6
        for i in 0..<8 {
            let polar: Double = (Double(i) + 0.5) / 8 * Double.pi / 2
            for j in 0..<8 {
                let azimuth: Double = Double(j) / 8 * 2 * Double.pi
                let x: Double = sin(polar) * cos(azimuth)
                let y: Double = sin(polar) * sin(azimuth)
                let z: Double = cos(polar)
                result.append(SIMD3<Double>(x, c * y + s * z, -s * y + c * z))
            }
        }
        return result
    }

    /// The pool distances q (fraction of the circumradius) of the centres of a 1/8 grid inside a pointy-top hexagon
    /// of circumradius 1. Cost: O(256). Deterministic.
    fileprivate static func probeHexagonQs() -> [Double] {
        var result: [Double] = []
        let half: Double = 3.0.squareRoot() / 2
        for i in 0..<16 {
            for j in 0..<16 {
                let x: Double = -1 + (Double(i) + 0.5) / 8
                let y: Double = -1 + (Double(j) + 0.5) / 8
                if abs(x) <= half && abs(y) <= 1 - abs(x) / 3.0.squareRoot() {
                    result.append((x * x + y * y).squareRoot())
                }
            }
        }
        return result
    }

    /// A running mean and maximum of linear luminances.
    fileprivate struct ProbeTally {
        var sum: Double = 0
        var count: Int = 0
        var top: Double = 0
        /// Adds the luminance of `c`.
        mutating func add(_ c: SIMD3<Double>) {
            let l: Double = LitShading.luminance(c)
            sum += l
            count += 1
            top = max(top, l)
        }
        var mean: Double { count > 0 ? sum / Double(count) : 0 }
    }

    /// Prints one class line.
    fileprivate static func probeLine(_ name: String, _ tally: ProbeTally) {
        print("PROBE class-luminance \(name) mean=\(String(format: "%.6f", tally.mean)) "
              + "max=\(String(format: "%.6f", tally.top))")
    }

    // MARK: Test 1 — run lengths

    /// The three-chamber probe level: chamber 0 with children 1 and 2, gate 2 pinned, a target on chamber 1. Throws
    /// the level's `ColorVaultsError`.
    fileprivate static func probeLevel() throws(ColorVaultsError) -> Level {
        try Level(id: "r03-g16-05-look-probe", parents: [-1, 0, 0], source: 0, shifts: [0, 0, 0],
                  filterStarts: [0, 0, 0], filterWidths: [0, 0, 0], pinned: [2], targets: [Level.noTarget, 2,
                  Level.noTarget], budget: 1)
    }

    /// The gate ring of `gate` as the compiler builds it (`Mesh.sectorRing` at the row's arc steps). Throws
    /// `MeshError`.
    fileprivate static func probeRing(_ level: Level, gate: Int, room: VaultRoom,
                                      detail: VaultSceneDetail) throws(MeshError) -> Mesh {
        let r: Double = room.radius
        let heights: [Double] = Compiler.tileHeights(level, gate: gate, radius: r)
        return try Mesh.sectorRing(around: Vec3(room.x, room.bottom, room.z), inner: Compiler.ringInner * r,
                                   outer: Compiler.ringOuter * r, heights: heights, share: Compiler.tileShare,
                                   firstSpoke: 0, steps: detail.arcSteps)
    }

    /// Prints the run lengths of research D1 per detail row; never fails.
    @Test func runLengths() {
        let level: Level
        do throws(ColorVaultsError) {
            level = try Self.probeLevel()
        } catch {
            print("PROBE error level \(error.reasonCode) \(error.detail)")
            return
        }
        let rooms: [VaultRoom] = Compiler.layout(level)
        var floors: [VaultRoom] = []
        floors.append(rooms[1])
        var lit: [Int] = []
        lit.append(1)
        for (row, detail) in VaultSceneDetail.table.enumerated() {
            do throws(MeshError) {
                let hexagon: Int = try Compiler.vaultMesh(floors).positions.count
                let ring: Int = try Self.probeRing(level, gate: 1, room: rooms[1], detail: detail).positions.count
                let pinnedRing: Int = try Self.probeRing(level, gate: 2, room: rooms[2], detail: detail)
                    .positions.count
                let turn: Int = try Compiler.gateMesh(level, gate: 1, hue: 0, room: rooms[1], detail: detail)
                    .positions.count
                let pinned: Int = try Compiler.gateMesh(level, gate: 2, hue: 0, room: rooms[2], detail: detail)
                    .positions.count
                let tube: Int = try Compiler.lightsMesh(level, lit: lit, rooms: rooms, detail: detail)
                    .positions.count
                let tiles: Int = Compiler.tileCount
                if ring % tiles != 0 || pinnedRing != ring {
                    print("PROBE error runs row=\(row) ring \(ring) pinned ring \(pinnedRing) not 12 equal tiles")
                }
                print("PROBE runs row=\(row) hexagon=\(hexagon) tile=\(ring / tiles) sphere=\(turn - ring) "
                      + "cube=\(pinned - pinnedRing) tube=\(tube)")
            } catch {
                print("PROBE error runs row=\(row) \(error)")
            }
        }
    }

    // MARK: Test 2 — class luminances

    /// Prints research D3's class luminances and the face-on glow reach at the proposed constants; never fails.
    @Test func classLuminance() {
        let light: LitLight
        let backdrops: [RadialGradient]
        let pool: RadialGradient
        do {
            light = try Self.probeLight()
            var built: [RadialGradient] = []
            for inner in Self.probePaletteInners {
                built.append(try RadialGradient(inner: inner, outer: Self.probeBackdropOuter, radius: 1,
                                                falloff: 1.5))
            }
            backdrops = built
            pool = try RadialGradient(inner: SIMD3<Double>(repeating: 1), outer: SIMD3<Double>(repeating: 0),
                                      radius: Self.probePoolRadius, falloff: Self.probePoolFalloff)
        } catch {
            print("PROBE error setup \(error)")
            return
        }
        let shade: ProbeShade = ProbeShade(light: light, pool: pool)
        let normals: [SIMD3<Double>] = Self.probeNormals()
        let qs: [Double] = Self.probeHexagonQs()
        let view: SIMD3<Double> = Self.probeView

        var floorOpen: ProbeTally = ProbeTally()
        var floorSolved: ProbeTally = ProbeTally()
        var floorDark: ProbeTally = ProbeTally()
        var tileOpen: ProbeTally = ProbeTally()
        var tileFilter: ProbeTally = ProbeTally()
        var pointerPass: ProbeTally = ProbeTally()
        var beaconHeld: ProbeTally = ProbeTally()
        var beaconDim: ProbeTally = ProbeTally()
        for hue in 0..<12 {
            let h: SIMD3<Double> = HueWheel.z12.linear(wrapping: hue)
            for n in normals {
                for q in qs {
                    floorOpen.add(shade.floorLit(h: h, n: n, q: q, solved: false))
                    floorSolved.add(shade.floorLit(h: h, n: n, q: q, solved: true))
                }
                floorDark.add(shade.matte(h, albedo: Self.probeAlbedo, n: n, cap: Self.probeMetalCap))
                tileOpen.add(shade.tileOpen(h: h, n: n))
                tileFilter.add(shade.matte(h, albedo: Self.probeFilterAlbedo, n: n, cap: Self.probeMetalCap))
                pointerPass.add(LitShading.capLuminance(shade.lamp(h, albedo: Self.probeAlbedo, n: n,
                                                                   core: Self.probePointerCore), cap: Self.probeCap))
                beaconHeld.add(shade.lamp(h, albedo: Self.probeAlbedo, n: n, core: Self.probeBeaconCore))
                beaconDim.add(LitShading.capLuminance(shade.lamp(h, albedo: Self.probeAlbedo, n: n,
                                                                 core: Self.probeDimLevel), cap: Self.probeCap))
            }
        }
        var pointerClosed: ProbeTally = ProbeTally()
        var starHeld: ProbeTally = ProbeTally()
        var warn: ProbeTally = ProbeTally()
        let warnColour: SIMD3<Double> = GlassShading.tint(white: Self.probeSteel, colour: Self.probeRed,
                                                          share: Self.probeWarnTint)
        for n in normals {
            pointerClosed.add(shade.matte(Self.probeSteel, albedo: Self.probeAlbedo, n: n, cap: Self.probeMetalCap))
            starHeld.add(shade.lamp(Self.probeFrosted, albedo: Self.probeAlbedo, n: n, core: Self.probeStarCore))
            warn.add(LitShading.capLuminance(shade.lamp(warnColour, albedo: Self.probeAlbedo, n: n,
                                                        core: Self.probeDimLevel), cap: Self.probeCap))
        }
        var tube: ProbeTally = ProbeTally()
        var tubeFace: Double = .infinity
        for step in 0..<48 {
            let h: SIMD3<Double> = HueWheel.z12.linear(step: Double(step) / 4)
            let s: Double = Double(step) / 48
            for n in normals {
                tube.add(shade.tube(h: h, n: n, s: s))
            }
            tubeFace = min(tubeFace, LitShading.luminance(shade.tube(h: h, n: view, s: s)))
        }
        Self.probeLine("floorLit-unsolved", floorOpen)
        Self.probeLine("floorLit-solved", floorSolved)
        Self.probeLine("floorDark", floorDark)
        Self.probeLine("tileOpen", tileOpen)
        Self.probeLine("tileFilter", tileFilter)
        Self.probeLine("pointerPass", pointerPass)
        Self.probeLine("pointerClosed", pointerClosed)
        Self.probeLine("tube", tube)
        Self.probeLine("beaconHeld", beaconHeld)
        Self.probeLine("beaconDim", beaconDim)
        Self.probeLine("starHeld", starHeld)
        Self.probeLine("warn", warn)
        for (index, gradient) in backdrops.enumerated() {
            var centre: ProbeTally = ProbeTally()
            centre.add(gradient.color(at: 0))
            Self.probeLine("backdrop-\(Self.probePaletteNames[index])", centre)
        }
        var heldFace: Double = .infinity
        var poolFace: Double = .infinity
        for hue in 0..<12 {
            let h: SIMD3<Double> = HueWheel.z12.linear(wrapping: hue)
            heldFace = min(heldFace, LitShading.luminance(shade.lamp(h, albedo: Self.probeAlbedo, n: view,
                                                                     core: Self.probeBeaconCore)))
            poolFace = min(poolFace, LitShading.luminance(shade.floorLit(h: h, n: view, q: 0, solved: true)))
        }
        let starFace: Double = LitShading.luminance(shade.lamp(Self.probeFrosted, albedo: Self.probeAlbedo, n: view,
                                                               core: Self.probeStarCore))
        print("PROBE glow-reach tube \(String(format: "%.6f", tubeFace))")
        print("PROBE glow-reach beaconHeld \(String(format: "%.6f", heldFace))")
        print("PROBE glow-reach starHeld \(String(format: "%.6f", starFace))")
        print("PROBE glow-reach solvedPoolCentre \(String(format: "%.6f", poolFace))")
    }
}

/// The research D3 class formulas on the shared functions at the probe's constants and one light (linear colours,
/// before `fitted` and `encode`). Cost: O(1) per call. Deterministic.
fileprivate struct ProbeShade {
    typealias Probe = ColorVaultsLookProbeTests
    let light: LitLight
    /// The pool weight w(q): inner 1, outer 0 at the pool radius and falloff.
    let pool: RadialGradient

    /// The base term at `n` for the fixed view.
    func base(_ n: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.base(normal: n, toViewer: Probe.probeView, light: light)
    }

    /// The grey specular at `n` for the fixed view.
    func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: Probe.probeView, light: light))
    }

    /// `LitShading.lamp(colour, albedo, base, spec, core)`, uncapped.
    func lamp(_ colour: SIMD3<Double>, albedo: Double, n: SIMD3<Double>, core: Double) -> SIMD3<Double> {
        LitShading.lamp(colour: colour, albedo: albedo, base: base(n), specular: spec(n), core: core)
    }

    /// capLuminance(colour · albedo · base + spec, cap): dark floors, filter tiles, closed pointers.
    func matte(_ colour: SIMD3<Double>, albedo: Double, n: SIMD3<Double>, cap: Double) -> SIMD3<Double> {
        LitShading.capLuminance(colour * albedo * base(n) + spec(n), cap: cap)
    }

    /// The lit glass of `tint` with the film at `thickness` (edge power 0), uncapped.
    func glass(_ tint: SIMD3<Double>, n: SIMD3<Double>, thickness: Double) -> SIMD3<Double> {
        GlassShading.colour(tint: tint, albedo: Probe.probeAlbedo, lit: base(n), specular: spec(n), normal: n,
                            toViewer: Probe.probeView, rimPower: Probe.probeRimPower,
                            rimIntensity: Probe.probeRimIntensity, thicknessNm: thickness,
                            filmIndex: Probe.probeFilmIndex, filmStrength: Probe.probeFilmShare,
                            edgePower: Probe.probeFilmEdgePower)
    }

    /// A lit floor: unsolved capLuminance(G + P, floor cap); solved capLuminance(G, glass cap) + solvedGain · P.
    func floorLit(h: SIMD3<Double>, n: SIMD3<Double>, q: Double, solved: Bool) -> SIMD3<Double> {
        let tint: SIMD3<Double> = GlassShading.tint(white: Probe.probeFrosted, colour: h, share: Probe.probeFloorTint)
        let clamped: Double = min(max(q, 0), 1)
        let thickness: Double = Probe.probeFilmMin + (Probe.probeFilmMax - Probe.probeFilmMin) * clamped
        let g: SIMD3<Double> = glass(tint, n: n, thickness: thickness)
        let weight: Double = pool.color(at: q).x
        let p: SIMD3<Double> = h / LitShading.luminance(h) * (Probe.probePoolLevel * weight)
        if solved {
            return LitShading.capLuminance(g, cap: Probe.probeGlassCap) + p * Probe.probeSolvedGain
        }
        return LitShading.capLuminance(g + p, cap: Probe.probeFloorCap)
    }

    /// An open tile: capLuminance(glass of tint(frosted, h, tileTint) at filmMax, tile cap).
    func tileOpen(h: SIMD3<Double>, n: SIMD3<Double>) -> SIMD3<Double> {
        let tint: SIMD3<Double> = GlassShading.tint(white: Probe.probeFrosted, colour: h, share: Probe.probeTileTint)
        return LitShading.capLuminance(glass(tint, n: n, thickness: Probe.probeFilmMax), cap: Probe.probeTileCap)
    }

    /// A tube at arc fraction `s`: lamp(h, tube albedo, tubeCore · g(s)), pulse and rhythm amplitudes 0 (g = 1).
    func tube(h: SIMD3<Double>, n: SIMD3<Double>, s: Double) -> SIMD3<Double> {
        let gain: Double = TravellingWave.gain(core: 1, wave: 0, length: Probe.probePulseLength, rhythm: 0,
                                               position: s, beat: 0, period: Probe.probeBeatPeriod)
        return lamp(h, albedo: Probe.probeTubeAlbedo, n: n, core: Probe.probeTubeCore * gain)
    }
}
