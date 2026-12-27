// PhotonOrchardLookProbeTests — feature R03-G17-05 T-R03G1705-016 (lead; drafted by agent B) (research D1, D3, D15;
// plan §Run-checks row 15). A non-failing probe: it asserts nothing and only prints PROBE lines; a thrown error is
// printed as `PROBE error <text>`. Committed code only: it is installed before the look files, so the proposed constants
// of research D3 are written inline below. Lines, in order:
//   PROBE runs row=<r> lantern=<n> badge-circle=<n> badge-triangle=<n> badge-square=<n> badge-diamond=<n> mark=<n>
//         crystal=<n> prism-body=<n> pointer-sphere=<n> pointer-cube=<n> crown=<n>       (r = 0 … 3)
//   PROBE class-luminance <class> min=<x> mean=<m> max=<x>     (linear luminance over 64 normals facing the authored
//         view; hue classes over the 12 hues, crystals and crowns over fruitGlow 0.8, 1 and 1.2, prisms over 5 film
//         heights, the beam over 48 fractional steps at gain 1; pulse and rhythm amplitudes 0; backdrops at the centre)
//   PROBE ground-face <face> <luminance>                        (the ground at its real face normals)
//   PROBE glass-over <lit|dark> <ground|foliage|backdrop> mean=<m> max=<x>     (a prism body at opacity 0.50 over the
//         ground's lit top, the foliage's mean and the brightest backdrop centre, blended in encoded space)
//   PROBE glow-reach <class> <face-on luminance>                (normal = view; the least over the hues or steps)
//   PROBE under-backdrop <palette> <classes>|none               (the classes but the ground whose mean is not above that
//         palette's centre)
//   PROBE acceptance <rule> yes|no                              (research D3 "Probe acceptance", rule by rule)
// The counts come from the scene compiler's own builders at each detail row. Deterministic; no seed, no time.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import PhotonOrchardScene

/// The probe of the Photon Orchard lit look (R03-G17-05 T-R03G1705-016): run lengths per kind and detail row, and the
/// research D3 class luminances at the proposed constants on the shared functions only. Non-failing (file header).
@Suite("PhotonOrchardLookProbeTests")
struct PhotonOrchardLookProbeTests {
    fileprivate typealias Compiler = PhotonOrchardSceneCompiler

    // MARK: Proposed constants (research D3; tier 0)

    fileprivate static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    fileprivate static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    fileprivate static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    fileprivate static let soil: SIMD3<Double> = SIMD3<Double>(0.10, 0.12, 0.10)
    fileprivate static let leaf: SIMD3<Double> = SIMD3<Double>(0.066, 0.176, 0.088)
    fileprivate static let albedo: Double = 0.30
    fileprivate static let lampAlbedo: Double = 0.15
    fileprivate static let cap: Double = 0.25
    fileprivate static let metalCap: Double = 0.07
    fileprivate static let glassCap: Double = 0.20
    fileprivate static let darkGlassCap: Double = 0.12
    fileprivate static let rimPower: Double = 2.5
    fileprivate static let rimIntensity: Double = 0.35
    fileprivate static let glowThreshold: Double = 0.55
    fileprivate static let filmEdgePower: Double = 0
    fileprivate static let lanternTint: Double = 0.5
    fileprivate static let prismTint: Double = 0.15
    fileprivate static let prismAlpha: Double = 0.50
    fileprivate static let warnTint: Double = 0.8
    fileprivate static let fruitCore: Double = 0.70
    fileprivate static let crownCore: Double = 0.70
    fileprivate static let beamCore: Double = 1.6
    fileprivate static let pointerCore: Double = 0.5
    fileprivate static let badgeCore: Double = 0.5
    fileprivate static let filmMin: Double = 250
    fileprivate static let filmMax: Double = 520
    fileprivate static let filmIndex: Double = 1.45
    fileprivate static let filmShare: Double = 0.50
    fileprivate static let fruitGlows: [Double] = [0.8, 1.0, 1.2]
    /// The five backdrop inner colours in palette order; the backdrop's centre shows its inner colour.
    fileprivate static let paletteNames: [String] = ["dawn", "verdant", "prism", "dusk", "aurora"]
    fileprivate static let paletteInners: [SIMD3<Double>] = [
        SIMD3<Double>(0.034, 0.020, 0.014), SIMD3<Double>(0.010, 0.030, 0.014), SIMD3<Double>(0.020, 0.016, 0.036),
        SIMD3<Double>(0.030, 0.014, 0.026), SIMD3<Double>(0.008, 0.030, 0.028),
    ]

    /// The direction from the surface to the viewer of the authored camera (yaw 0.6, pitch 0.35).
    fileprivate static let view: SIMD3<Double> = SIMD3<Double>(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6))

    /// 64 unit normals of the hemisphere facing ``view`` (8 polar × 8 azimuth rings). Cost: O(64). Deterministic.
    fileprivate static func normals() -> [SIMD3<Double>] {
        let right: SIMD3<Double> = SIMD3<Double>(cos(0.6), 0, -sin(0.6))
        let up: SIMD3<Double> = SIMD3<Double>(-sin(0.35) * sin(0.6), cos(0.35), -sin(0.35) * cos(0.6))
        var result: [SIMD3<Double>] = []
        result.reserveCapacity(64)
        for i in 0..<8 {
            let polar: Double = (Double(i) + 0.5) / 8 * Double.pi / 2
            for j in 0..<8 {
                let azimuth: Double = Double(j) / 8 * 2 * Double.pi
                let across: SIMD3<Double> = right * cos(azimuth) + up * sin(azimuth)
                result.append(across * sin(polar) + view * cos(polar))
            }
        }
        return result
    }

    /// A number with six decimals. Cost: O(1).
    fileprivate static func text(_ value: Double) -> String {
        String(format: "%.6f", value)
    }

    // MARK: Test 1: run lengths

    /// Prints the run lengths of research D1 per detail row; never fails.
    @Test func runLengths() {
        let shapes: [String] = ["circle", "triangle", "square", "diamond"]
        for (row, detail) in PhotonSceneDetail.table.enumerated() {
            do throws(MeshError) {
                var line: String = "PROBE runs row=\(row)"
                line += " lantern=\(try Compiler.lanternMesh(centre: .zero, detail: detail).positions.count)"
                var mark: Int = 0
                for (shape, name) in shapes.enumerated() {
                    guard let hue = (0..<12).first(where: { HueStep(wrapping: $0).glyph.shape == shape }) else {
                        print("PROBE error no hue has glyph shape \(shape)")
                        continue
                    }
                    let badge: [Mesh] = try Compiler.badgeMeshes(centre: .zero, lift: 0, hue: hue, detail: detail)
                    line += " badge-\(name)=\(badge[0].positions.count)"
                    if badge.count > 1 { mark = badge[1].positions.count }
                }
                line += " mark=\(mark)"
                line += " crystal=\(try Compiler.crystalMesh(centre: .zero).positions.count)"
                line += " prism-body=\(try Compiler.prismBodyMesh(centre: .zero).positions.count)"
                let ball: Mesh = try Compiler.pointerMesh(at: .zero, adjustable: true, detail: detail)
                let cube: Mesh = try Compiler.pointerMesh(at: .zero, adjustable: false, detail: detail)
                line += " pointer-sphere=\(ball.positions.count) pointer-cube=\(cube.positions.count)"
                line += " crown=\(try Compiler.crownMesh(centre: .zero, bruised: false, detail: detail).positions.count)"
                print(line)
            } catch {
                print("PROBE error runs row=\(row) \(error)")
            }
        }
    }

    // MARK: Test 2: class luminances

    /// Prints research D3's class luminances, the glass composites, the glow reach and the acceptance rules at the
    /// proposed constants; never fails.
    @Test func classLuminance() {
        let light: LitLight
        do {
            light = try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: 0.9,
                                 ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                 ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                 specularIntensity: 0.35)
        } catch {
            print("PROBE error light \(error)")
            return
        }
        let shade: OrchardProbeShade = OrchardProbeShade(light: light)
        let normals: [SIMD3<Double>] = Self.normals()
        let warn: SIMD3<Double> = GlassShading.tint(white: Self.steel, colour: Self.red, share: Self.warnTint)
        var tallies: [String: OrchardProbeTally] = [:]
        for n in normals {
            tallies["ground", default: OrchardProbeTally()].add(shade.matte(Self.soil, n))
            tallies["foliage", default: OrchardProbeTally()].add(shade.matte(Self.leaf, n))
            tallies["pointerPinned", default: OrchardProbeTally()].add(shade.matte(Self.steel, n))
            tallies["pointerTurn", default: OrchardProbeTally()].add(shade.signal(Self.frosted, n, Self.pointerCore))
            tallies["warn", default: OrchardProbeTally()].add(shade.signal(warn, n, Self.badgeCore))
            for step in 0...4 {
                let height: Double = Double(step) / 4
                tallies["prismLit", default: OrchardProbeTally()].add(shade.prism(n, height, Self.glassCap))
                tallies["prismDark", default: OrchardProbeTally()].add(shade.prism(n, height, Self.darkGlassCap))
            }
            for hue in 0..<12 {
                let h: SIMD3<Double> = HueWheel.z12.linear(wrapping: hue)
                tallies["lantern", default: OrchardProbeTally()].add(shade.lantern(h, n))
                tallies["badge", default: OrchardProbeTally()].add(shade.signal(h, n, Self.badgeCore))
                tallies["crystalDark", default: OrchardProbeTally()].add(shade.matte(h, n))
                for glow in Self.fruitGlows {
                    let crown: SIMD3<Double> = shade.levelledLamp(h, n, Self.crownCore * glow)
                    tallies["crystalRipe", default: OrchardProbeTally()].add(
                        shade.levelledLamp(h, n, Self.fruitCore * glow))
                    tallies["crownBlaze", default: OrchardProbeTally()].add(crown)
                    tallies["crownHeld", default: OrchardProbeTally()].add(
                        LitShading.capLuminance(crown, cap: Self.cap))
                }
            }
            for step in 0..<48 {
                tallies["beam", default: OrchardProbeTally()].add(shade.beam(step: Double(step) / 4, n))
            }
        }
        let order: [String] = ["ground", "foliage", "lantern", "badge", "prismLit", "prismDark", "pointerTurn",
                               "pointerPinned", "crystalRipe", "crystalDark", "warn", "crownHeld", "crownBlaze", "beam"]
        for name in order {
            guard let tally = tallies[name] else { continue }
            print("PROBE class-luminance \(name) \(tally.text)")
        }
        var night: SIMD3<Double> = .zero
        for (name, inner) in zip(Self.paletteNames, Self.paletteInners) {
            print("PROBE class-luminance backdrop-\(name) centre=\(Self.text(LitShading.luminance(inner)))")
            if LitShading.luminance(inner) > LitShading.luminance(night) { night = inner }
        }
        let faces: [(String, SIMD3<Double>)] = [
            ("+y", SIMD3<Double>(0, 1, 0)), ("+x", SIMD3<Double>(1, 0, 0)), ("-x", SIMD3<Double>(-1, 0, 0)),
            ("+z", SIMD3<Double>(0, 0, 1)), ("-z", SIMD3<Double>(0, 0, -1)),
        ]
        for (name, face) in faces {
            print("PROBE ground-face \(name) \(Self.text(LitShading.luminance(shade.matte(Self.soil, face))))")
        }

        // The translucent bodies over the three dark backgrounds.
        let top: SIMD3<Double> = shade.matte(Self.soil, SIMD3<Double>(0, 1, 0))
        let leaves: SIMD3<Double> = tallies["foliage"]?.meanColour ?? .zero
        var glass: [String: OrchardProbeTally] = [:]
        for n in normals {
            for step in 0...4 {
                let height: Double = Double(step) / 4
                for (state, limit) in [("lit", Self.glassCap), ("dark", Self.darkGlassCap)] {
                    let body: SIMD3<Double> = shade.prism(n, height, limit)
                    for (name, behind) in [("ground", top), ("foliage", leaves), ("backdrop", night)] {
                        glass["\(state) \(name)", default: OrchardProbeTally()].add(
                            OrchardProbeShade.over(body, Self.prismAlpha, behind))
                    }
                }
            }
        }
        for state in ["lit", "dark"] {
            for name in ["ground", "foliage", "backdrop"] {
                guard let tally = glass["\(state) \(name)"] else { continue }
                print("PROBE glass-over \(state) \(name) \(tally.text)")
            }
        }

        // Face-on reach of the glowing classes at their weakest variety.
        var crystalFace: Double = .infinity
        var crownFace: Double = .infinity
        var beamFace: Double = .infinity
        for hue in 0..<12 {
            let h: SIMD3<Double> = HueWheel.z12.linear(wrapping: hue)
            crystalFace = min(crystalFace, LitShading.luminance(shade.levelledLamp(h, Self.view, Self.fruitCore * 0.8)))
            crownFace = min(crownFace, LitShading.luminance(shade.levelledLamp(h, Self.view, Self.crownCore * 0.8)))
        }
        for step in 0..<48 {
            beamFace = min(beamFace, LitShading.luminance(shade.beam(step: Double(step) / 4, Self.view)))
        }
        print("PROBE glow-reach crystalRipe \(Self.text(crystalFace))")
        print("PROBE glow-reach crownBlaze \(Self.text(crownFace))")
        print("PROBE glow-reach beam \(Self.text(beamFace))")

        // Research D3, rule by rule.
        func mean(_ name: String) -> Double { tallies[name]?.mean ?? .nan }
        func over(_ name: String) -> Double { glass[name]?.mean ?? .nan }
        let ground: Double = LitShading.luminance(top)
        let centre: Double = LitShading.luminance(night)
        let glowing: [String] = ["crystalRipe", "crownBlaze", "beam"]
        var above: Bool = true
        var below: Bool = true
        for name in glowing { above = above && mean(name) > max(mean("prismLit"), over("lit backdrop")) }
        for name in order { below = below && mean(name) < 1 }
        let bodiesClear: Bool = over("lit backdrop") > centre && over("dark backdrop") > centre
        var clear: Bool = bodiesClear
        for (palette, inner) in zip(Self.paletteNames, Self.paletteInners) {
            let y: Double = LitShading.luminance(inner)
            var under: [String] = []
            for name in order where name != "ground" && mean(name) <= y { under.append(name) }
            clear = clear && under.isEmpty
            print("PROBE under-backdrop \(palette) \(under.isEmpty ? "none" : under.joined(separator: ","))")
        }
        let caps: [(String, Double)] = [
            ("ground", Self.metalCap), ("foliage", Self.metalCap), ("crystalDark", Self.metalCap),
            ("pointerPinned", Self.metalCap), ("prismDark", Self.darkGlassCap), ("prismLit", Self.glassCap),
            ("lantern", Self.glassCap), ("badge", Self.cap), ("pointerTurn", Self.cap), ("warn", Self.cap),
            ("crownHeld", Self.cap),
        ]
        var capped: Bool = true
        for (name, limit) in caps { capped = capped && (tallies[name]?.top ?? .nan) <= limit + 1e-12 }
        let reach: Bool = min(crystalFace, crownFace, beamFace) >= Self.glowThreshold
        let rules: [(String, Bool)] = [
            ("glowing-above-prism-bodies", above),
            ("bodies-over-ground-above-ground", over("lit ground") > ground && over("dark ground") > ground),
            ("entered-over-ground-above-foliage", over("lit ground") > mean("foliage")),
            ("all-but-ground-above-backdrop", clear), ("means-below-one", below), ("caps-kept", capped),
            ("glow-threshold-reached", reach),
        ]
        for (name, held) in rules { print("PROBE acceptance \(name) \(held ? "yes" : "no")") }
    }
}

/// The least, mean and largest linear luminance of the colours added, and their mean colour.
fileprivate struct OrchardProbeTally {
    var sum: SIMD3<Double> = .zero
    var total: Double = 0
    var count: Int = 0
    var low: Double = .infinity
    var top: Double = 0

    /// Adds `colour`.
    mutating func add(_ colour: SIMD3<Double>) {
        let y: Double = LitShading.luminance(colour)
        sum += colour
        total += y
        count += 1
        low = min(low, y)
        top = max(top, y)
    }

    var mean: Double { count > 0 ? total / Double(count) : .nan }
    var meanColour: SIMD3<Double> { count > 0 ? sum / Double(count) : .zero }
    var text: String {
        "min=\(String(format: "%.6f", low)) mean=\(String(format: "%.6f", mean)) max=\(String(format: "%.6f", top))"
    }
}

/// The research D3 class formulas on the shared functions at the probe's constants, one light and the authored view
/// (linear colours before the fit). Cost: O(1) per call. Deterministic.
fileprivate struct OrchardProbeShade {
    typealias Probe = PhotonOrchardLookProbeTests
    let light: LitLight

    /// The base term at `n`.
    func base(_ n: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.base(normal: n, toViewer: Probe.view, light: light)
    }

    /// The grey specular at `n`.
    func spec(_ n: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(repeating: LitShading.specular(normal: n, toViewer: Probe.view, light: light))
    }

    /// The dark classes: colour · albedo · base + spec, capped at 0.07.
    func matte(_ colour: SIMD3<Double>, _ n: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.capLuminance(colour * Probe.albedo * base(n) + spec(n), cap: Probe.metalCap)
    }

    /// The signal classes (badge, turnable pointer, warn): the lamp at albedo 0.30, capped at 0.25.
    func signal(_ colour: SIMD3<Double>, _ n: SIMD3<Double>, _ core: Double) -> SIMD3<Double> {
        LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: Probe.albedo, base: base(n), specular: spec(n),
                                                core: core), cap: Probe.cap)
    }

    /// Crystals and crowns: the lamp of the hue at luminance 1, uncapped (the lift's formula, inline: the probe reads
    /// committed code only).
    func levelledLamp(_ h: SIMD3<Double>, _ n: SIMD3<Double>, _ core: Double) -> SIMD3<Double> {
        LitShading.lamp(colour: h / LitShading.luminance(h), albedo: Probe.lampAlbedo, base: base(n),
                        specular: spec(n), core: core)
    }

    /// The beam at a fractional hue step and gain 1, uncapped.
    func beam(step: Double, _ n: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.lamp(colour: HueWheel.z12.linear(step: step), albedo: Probe.lampAlbedo, base: base(n),
                        specular: spec(n), core: Probe.beamCore)
    }

    /// The lit glass of `tint` with a flat film of `thickness` nm, uncapped.
    func glass(_ tint: SIMD3<Double>, _ n: SIMD3<Double>, _ thickness: Double) -> SIMD3<Double> {
        GlassShading.colour(tint: tint, albedo: Probe.albedo, lit: base(n), specular: spec(n), normal: n,
                            toViewer: Probe.view, rimPower: Probe.rimPower, rimIntensity: Probe.rimIntensity,
                            thicknessNm: thickness, filmIndex: Probe.filmIndex, filmStrength: Probe.filmShare,
                            edgePower: Probe.filmEdgePower)
    }

    /// A lantern of hue `h`: tinted glass at the thick film, capped at 0.20.
    func lantern(_ h: SIMD3<Double>, _ n: SIMD3<Double>) -> SIMD3<Double> {
        let tint: SIMD3<Double> = GlassShading.tint(white: Probe.frosted, colour: h, share: Probe.lanternTint)
        return LitShading.capLuminance(glass(tint, n, Probe.filmMax), cap: Probe.glassCap)
    }

    /// A prism body at film height `height`, capped at `limit`.
    func prism(_ n: SIMD3<Double>, _ height: Double, _ limit: Double) -> SIMD3<Double> {
        let tint: SIMD3<Double> = GlassShading.tint(white: Probe.frosted, colour: Probe.frosted, share: Probe.prismTint)
        let film: Double = Probe.filmMin + (Probe.filmMax - Probe.filmMin) * height
        return LitShading.capLuminance(glass(tint, n, film), cap: limit)
    }

    /// The composite of `body` at `opacity` over `behind`, blended after the fit and the sRGB encoding, linear again.
    static func over(_ body: SIMD3<Double>, _ opacity: Double, _ behind: SIMD3<Double>) -> SIMD3<Double> {
        let source: SIMD3<Double> = LitShading.encode(LitShading.fitted(body))
        let target: SIMD3<Double> = LitShading.encode(LitShading.fitted(behind))
        let mixed: SIMD3<Double> = source * opacity + target * (1 - opacity)
        return PerceptualColor.linear(fromSRGB: mixed)
    }
}
