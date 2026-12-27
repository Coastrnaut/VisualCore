// PhaseGardenLookTests — feature R03-G21-05 T-R03G2105-006, 010, 014, 018 and 022 (agent B)
// (FR-R03G2105-001 … 011; SC-R03G2105-003, 004, 005, 007; spec §Surface classes, §State cues, §Counterexamples 1 … 3;
// contracts/look.md, motion.md). Host tests of the CPU side of the lit look, written from the documents before the
// sources existed:
// - T-006: every class equals its formula composed here from the shared terms; caps and class order; the rosette; the
//   draw order of the petals.
// - T-010: the band rule on every bead vertex; ghost weight, past weight and presence; births from the trail.
// - T-014: codes against the place each vertex lies at; states against the rules' own run; the lost garden; parts whose
//   codes are refused.
// - T-018: reversible steps, the ring that fills before it opens, moved vertices against the next tick, the camera, the
//   band of the glowing classes.
// - T-022: the table, its lines, the refusals and their order, the variety ranges, the tiers, the play; the pin suite.
//
// Expected numbers are literals of the spec and the contracts or figures of the g2105 model
// (`.autonomy/private/lead-scripts/g2105`, out.txt), never Swift output.
//
// Readings of the documents, stated so that nobody has to guess them:
// - A class is compared with its formula within 1e-12: the order of the scalar factors is not written down.
// - Codes are checked by geometry (radius, height and angle of the compiled vertex), not by a second run list, so a
//   wrong run order cannot agree with itself. The 200 focus scenes reach code 25; code 29 needs stamina 6, which only
//   the fixture `r03-g21-wide` has.
// - No present has share 1, and no frame has share exactly 0.6. The end of a step is frame 9,999,999 of 10,000,000
//   (share 1 − 2.5e-14), compared within 1e-12. "At p = 0.6" is a look whose `bloomHold` is the share of frame 10 of
//   18 (0.587, inside 0.4 … 0.8), so that the growth is exactly 1 and the opening exactly 0.
// - A petal is lit when its flower bloomed with all the others and the physical verdict is `synced`.
// - A glow refusal is named by `GlowSettingError.prefixed()`: "glow.softStart".
// - "Pulse plus rhythm at most 0.4" cannot fire: the largest pulse 0.3 and the largest rhythm 0.1 add up to the limit.
//
// Compiling is what costs here, so no scene is compiled twice: every tick of the 200 runs (start and target of 100
// levels) once per process on detail row 3 and the 200 focus scenes once on rows 0 … 2. Their meshes are judged in that
// walk and dropped; the tests read the tallies and the records.
//
// Pin: `pinnedLookDigest` is "RECORD" until two agreeing host runs have printed the digest; while it is, the pin suite
// prints the digest and fails. The digest is compared in `#if DEBUG` only.
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import Dispatch
import Foundation
import PhaseGardenCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import PhaseGardenScene

// MARK: - Shared data of the look tests

/// One gust loop of a level with the rules' own run and the records of every tick.
struct BloomLookRun: Sendable {
    /// The curriculum entry, or nil for a fixture.
    let entry: PhaseGardenCurriculumEntry?
    /// "<level id> start", "<level id> target" or a fixture's name.
    let label: String
    /// The level.
    let level: PhaseGardenLevel
    /// The loop.
    let gusts: GustLoop
    /// What the core says about it.
    let truth: BloomSceneTruth
    /// The snapshots of ticks 0 … H on row 3 without their parts; empty when a compile failed.
    let records: [BloomSceneSnapshot]
    /// The meshes of those ticks, judged while they exist: codes at the focus tick, beads and steps at every tick.
    let walk: BloomLookWalk
}

/// What the mesh walks of one or more scenes found.
struct BloomLookWalk: Sendable {
    /// Codes of coded vertices (`codesDecodeToTheirPiece`).
    var codes: BloomLookTally = BloomLookTally()
    /// Codes of coded vertices at every tick of the five still levels on row 3.
    var stillCodes: BloomLookTally = BloomLookTally()
    /// Ticks of bead vertices (`beadsDecodeToTheirTick`).
    var beads: BloomLookTally = BloomLookTally()
    /// Moved vertices at the end of a step (`stepEndsOnTheUpperMesh`).
    var steps: BloomLookTally = BloomLookTally()

    /// Adds another walk.
    mutating func merge(_ other: BloomLookWalk) {
        codes.merge(other.codes)
        stillCodes.merge(other.stillCodes)
        beads.merge(other.beads)
        steps.merge(other.steps)
    }
}

/// The states one frame must have, from the rules' run and the step rule of contracts/motion.md.
struct BloomExpectedStates {
    var periods: [Int] = [0, 0, 0, 0]
    var slotFlowers: [Int] = [Int](repeating: 0, count: 8)
    var slots: SIMD2<Int> = .zero
    var linkSources: [Int] = [Int](repeating: 0, count: 12)
    var births: [[Int]] = [[Int]](repeating: [Int](repeating: -1, count: 12), count: 4)
    var shares: [[Double]] = [[Double]](repeating: [Double](repeating: 0, count: 12), count: 4)
    var shades: [[Double]] = [[Double]](repeating: [Double](repeating: 0.30, count: 12), count: 4)
    var scales: [[Double]] = [[Double]](repeating: [Double](repeating: 1, count: 12), count: 4)
    var spent: [[Double]] = [[Double]](repeating: [Double](repeating: 0, count: 6), count: 4)
    var pipScales: [[Double]] = [[Double]](repeating: [Double](repeating: 1, count: 6), count: 4)
    var corollas: [Double] = [0, 0, 0, 0]
    var lights: [Double] = [0, 0, 0, 0]
    var greys: [Double] = [0, 0, 0, 0]
    var verdict: Int = 0
    var synced: Double = 0
    var held: Double = 0
    var ringShift: Double = 0
    var pointerShift: SIMD2<Double> = .zero
}

/// Counts and the first problems of a walk.
struct BloomLookTally: Sendable {
    /// Named counts.
    var counts: [String: Int] = [:]
    /// The number of problems.
    var wrong: Int = 0
    /// The first eight of them.
    var problems: [String] = []

    /// Adds `amount` to a count.
    mutating func add(_ name: String, _ amount: Int = 1) { counts[name, default: 0] += amount }

    /// Notes a problem unless `condition` holds.
    mutating func need(_ condition: Bool, _ text: @autoclosure () -> String) {
        if condition { return }
        wrong += 1
        if problems.count < 8 { problems.append(text()) }
    }

    /// Adds another tally.
    mutating func merge(_ other: BloomLookTally) {
        for (name, value) in other.counts { counts[name, default: 0] += value }
        wrong += other.wrong
        for text in other.problems where problems.count < 8 { problems.append(text) }
    }

    /// The count of `name`, 0 when it was never met.
    subscript(_ name: String) -> Int { counts[name] ?? 0 }
}

/// The values, formulas and runs of the look tests. Every member is deterministic.
enum BloomLookModel {
    typealias RGB = SIMD3<Double>
    typealias Snapshot = BloomSceneSnapshot
    typealias Level = PhaseGardenLevel
    typealias Model = BloomSceneModel

    /// A normal and the direction to the viewer.
    struct Sight: Sendable {
        let normal: RGB
        let view: RGB
    }

    // MARK: Constants (spec §Input schema)

    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let slate: RGB = RGB(0.10, 0.11, 0.13)
    static let red: RGB = RGB(1.0, 0.20, 0.15)
    static let pebble: RGB = RGB(0.26, 0.27, 0.28)
    static let sap: RGB = RGB(0.34, 0.52, 0.26)
    static let ash: RGB = RGB(0.42, 0.40, 0.38)
    static let lampAlbedo: Double = 0.30
    static let cap: Double = 0.25
    static let bedCap: Double = 0.07

    /// The palettes in encoding order: sRGB stops of flowers 0 … 3 and the pollen light, and the backdrop's centre.
    static let paletteNames: [String] = ["dawn", "meadow", "lilac", "amber", "nightbloom"]
    static let stops: [[RGB]] = [
        [RGB(1.00, 0.62, 0.66), RGB(1.00, 0.80, 0.52), RGB(0.56, 0.76, 1.00), RGB(0.84, 0.70, 1.00),
         RGB(1.00, 0.94, 0.78)],
        [RGB(0.98, 0.86, 0.40), RGB(0.96, 0.60, 0.78), RGB(0.64, 0.80, 1.00), RGB(0.62, 0.94, 0.78),
         RGB(0.96, 1.00, 0.82)],
        [RGB(0.80, 0.66, 1.00), RGB(1.00, 0.68, 0.90), RGB(0.62, 0.86, 0.96), RGB(0.98, 0.86, 0.66),
         RGB(0.96, 0.92, 1.00)],
        [RGB(1.00, 0.76, 0.34), RGB(1.00, 0.56, 0.40), RGB(0.96, 0.90, 0.62), RGB(0.66, 0.80, 0.92),
         RGB(1.00, 0.92, 0.70)],
        [RGB(0.56, 0.70, 1.00), RGB(0.86, 0.62, 1.00), RGB(0.50, 0.92, 0.88), RGB(1.00, 0.72, 0.80),
         RGB(0.90, 0.96, 1.00)],
    ]
    static let inners: [RGB] = [
        RGB(0.034, 0.018, 0.018), RGB(0.010, 0.026, 0.012), RGB(0.022, 0.014, 0.034), RGB(0.034, 0.022, 0.008),
        RGB(0.006, 0.012, 0.034),
    ]
    static let outer: RGB = RGB(0.002, 0.002, 0.004)

    // MARK: Colour

    /// Rec. 709 luminance, written out.
    static func luminance(_ c: RGB) -> Double { 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z }

    static func dot(_ a: RGB, _ b: RGB) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }

    /// The largest channel difference; infinite for a NaN.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        let d: Double = max(abs(a.x - b.x), max(abs(a.y - b.y), abs(a.z - b.z)))
        return d.isNaN ? .infinity : d
    }

    static func isFinite(_ c: RGB) -> Bool { c.x.isFinite && c.y.isFinite && c.z.isFinite }

    static func mix(_ a: RGB, _ b: RGB, _ share: Double) -> RGB { a + (b - a) * share }

    /// sRGB to linear, written out.
    static func linear(_ c: RGB) -> RGB {
        var out: RGB = c
        for i in 0..<3 {
            let s: Double = c[i]
            out[i] = s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return out
    }

    /// The linear stops of palette `p`.
    static func colours(_ p: Int) -> [RGB] {
        var out: [RGB] = []
        for stop in stops[p] { out.append(linear(stop)) }
        return out
    }

    // MARK: Directions

    /// The authored view direction (yaw 0.6, pitch 0.35).
    static let camera: RGB = RGB(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6))
    static let up: RGB = RGB(0, 1, 0)
    static let front: RGB = RGB(0, 0, 1)
    static let views: [RGB] = [camera, RGB(0, 0, 1), RGB(1, 0, 0), RGB(0, 1, 0)]

    /// The model's 256 Fibonacci normals.
    static let normals: [RGB] = {
        let golden: Double = Double.pi * (3 - 5.0.squareRoot())
        var out: [RGB] = []
        for i in 0..<256 {
            let y: Double = 1 - 2 * (Double(i) + 0.5) / 256
            let r: Double = (1 - y * y).squareRoot()
            let a: Double = golden * Double(i)
            out.append(RGB(r * cos(a), y, r * sin(a)))
        }
        return out
    }()

    /// Every normal of the sweep with n · v above `limit`, per view.
    static func sights(above limit: Double) -> [Sight] {
        var out: [Sight] = []
        for view in views {
            for normal in normals where dot(normal, view) > limit { out.append(Sight(normal: normal, view: view)) }
        }
        return out
    }

    // MARK: Class formulas (spec §Surface classes)

    /// The linear colour of `surface`, composed from the shared terms with the table's literals.
    static func linear(_ surface: BloomSurface, _ sight: Sight, _ look: BloomLook, _ i: BloomShadeInputs) -> RGB {
        let base: RGB = LitShading.base(normal: sight.normal, toViewer: sight.view, light: look.light)
        let shine: Double = LitShading.specular(normal: sight.normal, toViewer: sight.view, light: look.light)
        let spec: RGB = RGB(repeating: shine)
        func lamp(_ colour: RGB, _ core: Double, albedo: Double = 0.30, limit: Double = 0.25) -> RGB {
            LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: spec,
                                                    core: core), cap: limit)
        }
        switch surface {
        case .bed: return lamp(mix(slate, i.light, 0.10 * i.line), 0.33, albedo: 0.25, limit: 0.07)
        case .gust: return lamp(i.colour, 0.10 * i.use * i.wind)
        case .calm: return lamp(pebble, 0.10 * i.use)
        case .glyph: return lamp(i.colour, 0.5)
        case .frosted: return lamp(frosted, 0.5)
        case .steel: return lamp(steel, 0.03, albedo: 0.40)
        case .arc: return lamp(mix(slate, i.colour, 0.35), 0.25)
        case .nudge: return lamp(i.light, 0.12 * (1 + 0.8 * i.released))
        case .stem: return lamp(sap, 0.22)
        case .pip: return lamp(mix(frosted, ash, i.spent), 0.5 - 0.4 * i.spent)
        case .corolla:
            let dark: RGB = lamp(mix(i.colour, ash, 0.8 * i.grey), 0.20)
            return mix(dark, LitShading.levelled(i.colour, luminance: i.level), i.bloom)
        case .petal:
            let tint: RGB = mix(frosted, mix(i.colour, ash, 0.8 * i.grey), 0.65)
            let lit: RGB = base + RGB(repeating: 0.10 / 0.30)
            let glass: RGB = GlassShading.colour(tint: tint, albedo: 0.30, lit: lit, specular: spec,
                                                 normal: sight.normal, toViewer: sight.view, rimPower: 2.5,
                                                 rimIntensity: 0.35, thicknessNm: i.thickness, filmIndex: 1.45,
                                                 filmStrength: filmShares[look.tier] * (1 - i.grey), edgePower: 0)
            return mix(LitShading.capLuminance(glass, cap: 0.25) * i.share,
                       LitShading.levelled(i.colour, luminance: i.level), i.bloom)
        case .bead:
            let hue: RGB = mix(mix(i.colour, frosted, 0.35), mix(i.colour, i.light, 0.35), i.past)
            let lit: RGB = LitShading.lamp(colour: hue, albedo: 0.30, base: base, specular: spec, core: 0.30)
            let ghost: RGB = mix(i.night, lit, i.weight * 0.8 * i.pulse)
            return LitShading.capLuminance(ghost, cap: 0.25)
                + LitShading.levelled(i.colour, luminance: 0.62 * i.presence * i.breath)
        case .sync: return lamp(i.light, 0.10 * (1 + 0.8 * i.synced))
        case .hold: return lamp(i.light, 0.10) + LitShading.levelled(i.light, luminance: 0.66 * i.held)
        case .contact: return lamp(mix(steel, red, 0.8), 0.5)
        }
    }

    /// The ghost weight: w = min(1, floor + (1 − floor) · (1 − age ÷ 8)^1.5 · opacity).
    static func weight(age: Double, floor: Double, opacity: Double) -> Double {
        let fade: Double = age >= 8 ? 0 : pow(1 - age / 8, 1.5)
        return min(1, floor + (1 - floor) * fade * opacity)
    }

    // MARK: Table (spec §Input schema)

    static let filmShares: [Double] = [0.40, 0.40, 0.25, 0]
    static let pulseAmplitudes: [Double] = [0.20, 0.20, 0.12, 0]
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]

    /// One of the 44 number fields: its name, its range and its values on tiers 0 … 3.
    struct NumberField {
        let name: String
        let path: KeyPath<BloomLook, Double>
        let range: ClosedRange<Double>
        let values: [Double]

        init(_ name: String, _ path: KeyPath<BloomLook, Double>, _ range: ClosedRange<Double>, _ values: [Double]) {
            self.name = name
            self.path = path
            self.range = range
            self.values = values.count == 4 ? values : [Double](repeating: values[0], count: 4)
        }
    }

    /// The number fields in table order; `beatPeriod` and `transitionFrames` stand before the last one.
    static func numberFields() -> [NumberField] {
        let share: ClosedRange<Double> = 0...1
        let gain: ClosedRange<Double> = 1...3
        let level: ClosedRange<Double> = 0...1.5
        let film: ClosedRange<Double> = 100...1_000
        var out: [NumberField] = []
        out.append(NumberField("bedAlbedo", \.bedAlbedo, share, [0.25]))
        out.append(NumberField("steelAlbedo", \.steelAlbedo, share, [0.40]))
        out.append(NumberField("bedCore", \.bedCore, share, [0.33]))
        out.append(NumberField("calmCore", \.calmCore, share, [0.10]))
        out.append(NumberField("gustCore", \.gustCore, share, [0.10]))
        out.append(NumberField("dimLevel", \.dimLevel, share, [0.5]))
        out.append(NumberField("steelCore", \.steelCore, share, [0.03]))
        out.append(NumberField("arcCore", \.arcCore, share, [0.25]))
        out.append(NumberField("nudgeCore", \.nudgeCore, share, [0.12]))
        out.append(NumberField("stemCore", \.stemCore, share, [0.22]))
        out.append(NumberField("spentCore", \.spentCore, share, [0.10]))
        out.append(NumberField("petalCore", \.petalCore, share, [0.10]))
        out.append(NumberField("corollaCore", \.corollaCore, share, [0.20]))
        out.append(NumberField("syncCore", \.syncCore, share, [0.10]))
        out.append(NumberField("trailCore", \.trailCore, share, [0.30]))
        out.append(NumberField("mandalaShare", \.mandalaShare, 0...0.5, [0.10]))
        out.append(NumberField("scallop", \.scallop, share, [0.5]))
        out.append(NumberField("lineSharp", \.lineSharp, 1...16, [4]))
        out.append(NumberField("slotGain", \.slotGain, 1...2, [1.6]))
        out.append(NumberField("releaseGain", \.releaseGain, gain, [1.8]))
        out.append(NumberField("syncGain", \.syncGain, gain, [1.8]))
        out.append(NumberField("arcTint", \.arcTint, share, [0.35]))
        out.append(NumberField("petalTint", \.petalTint, share, [0.65]))
        out.append(NumberField("ashShare", \.ashShare, share, [0.8]))
        out.append(NumberField("pastTint", \.pastTint, share, [0.35]))
        out.append(NumberField("futureTint", \.futureTint, share, [0.35]))
        out.append(NumberField("petalFloor", \.petalFloor, 0.1...0.9, [0.55]))
        out.append(NumberField("budShade", \.budShade, 0...0.8, [0.30]))
        out.append(NumberField("petalAlpha", \.petalAlpha, 0.3...1, [0.70]))
        out.append(NumberField("trailShare", \.trailShare, share, [0.8]))
        out.append(NumberField("ghostLife", \.ghostLife, 1...24, [8]))
        out.append(NumberField("ghostCurve", \.ghostCurve, 0.5...4, [1.5]))
        out.append(NumberField("ghostFloor", \.ghostFloor, 0.1...0.8, [0.35]))
        out.append(NumberField("presentLevel", \.presentLevel, level, [0.62]))
        out.append(NumberField("bloomLevel", \.bloomLevel, level, [0.74]))
        out.append(NumberField("holdLevel", \.holdLevel, level, [0.66]))
        out.append(NumberField("filmMin", \.filmMin, film, [240]))
        out.append(NumberField("filmMax", \.filmMax, film, [480]))
        out.append(NumberField("filmIndex", \.filmIndex, 1.2...2.0, [1.45]))
        out.append(NumberField("filmShare", \.filmShare, share, filmShares))
        out.append(NumberField("pulseLength", \.pulseLength, 0.05...1, [0.5]))
        out.append(NumberField("pulseAmplitude", \.pulseAmplitude, 0...0.3, pulseAmplitudes))
        out.append(NumberField("rhythmAmplitude", \.rhythmAmplitude, 0...0.1, [0.05]))
        out.append(NumberField("bloomHold", \.bloomHold, 0.4...0.8, [0.6]))
        return out
    }

    /// The parts of a look, changeable one by one.
    struct Fields {
        var tier: Int
        var numbers: [String: Double]
        var beatPeriod: Int = 240
        var transitionFrames: Int = 18
        var palettes: [Palette]
        var backdrops: [RadialGradient]
        var glow: GlowSetting?

        /// The documented values of tier `tier`.
        init(tier: Int) throws {
            self.tier = tier
            var numbers: [String: Double] = [:]
            for field in BloomLookModel.numberFields() { numbers[field.name] = field.values[tier] }
            self.numbers = numbers
            palettes = []
            backdrops = []
            for (p, name) in BloomLookModel.paletteNames.enumerated() {
                palettes.append(try Palette(id: name, name: name, stops: BloomLookModel.stops[p]))
                backdrops.append(try RadialGradient(inner: BloomLookModel.inners[p], outer: BloomLookModel.outer,
                                                    radius: 1, falloff: 1.5))
            }
            glow = tier == 3 ? nil : try GlowSetting(threshold: 0.55, knee: 0.5,
                                                     intensity: BloomLookModel.glowIntensities[tier],
                                                     radius: BloomLookModel.glowRadii[tier],
                                                     quality: BloomLookModel.glowQualities[tier], softStartAbove: 0.25)
        }

        /// The look of these parts; a missing number is NaN and refused.
        func make() throws -> BloomLook {
            func v(_ name: String) -> Double { numbers[name] ?? .nan }
            let light: LitLight = try BloomLookModel.sharedLight()
            return try BloomLook(
                tier: tier, light: light, bedAlbedo: v("bedAlbedo"), steelAlbedo: v("steelAlbedo"),
                bedCore: v("bedCore"), calmCore: v("calmCore"), gustCore: v("gustCore"), dimLevel: v("dimLevel"),
                steelCore: v("steelCore"), arcCore: v("arcCore"), nudgeCore: v("nudgeCore"), stemCore: v("stemCore"),
                spentCore: v("spentCore"), petalCore: v("petalCore"), corollaCore: v("corollaCore"),
                syncCore: v("syncCore"), trailCore: v("trailCore"), mandalaShare: v("mandalaShare"),
                scallop: v("scallop"), lineSharp: v("lineSharp"), slotGain: v("slotGain"),
                releaseGain: v("releaseGain"), syncGain: v("syncGain"), arcTint: v("arcTint"),
                petalTint: v("petalTint"), ashShare: v("ashShare"), pastTint: v("pastTint"),
                futureTint: v("futureTint"), petalFloor: v("petalFloor"), budShade: v("budShade"),
                petalAlpha: v("petalAlpha"), trailShare: v("trailShare"), ghostLife: v("ghostLife"),
                ghostCurve: v("ghostCurve"), ghostFloor: v("ghostFloor"), presentLevel: v("presentLevel"),
                bloomLevel: v("bloomLevel"), holdLevel: v("holdLevel"), filmMin: v("filmMin"), filmMax: v("filmMax"),
                filmIndex: v("filmIndex"), filmShare: v("filmShare"), pulseLength: v("pulseLength"),
                pulseAmplitude: v("pulseAmplitude"), rhythmAmplitude: v("rhythmAmplitude"), beatPeriod: beatPeriod,
                transitionFrames: transitionFrames, bloomHold: v("bloomHold"), palettes: palettes,
                backdrops: backdrops, glow: glow)
        }

        /// The refusal of `make`, or nil when the look is accepted.
        func refusal() -> BloomLookError? {
            do {
                _ = try make()
                return nil
            } catch {
                return error as? BloomLookError
            }
        }
    }

    /// The shared light of the earlier looks.
    static func sharedLight() throws -> LitLight {
        try LitLight(keyLight: RGB(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: RGB(0.10, 0.11, 0.14),
                     ambientGround: RGB(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
    }

    // MARK: Runs

    /// `snapshot` without its parts, optionally with other records.
    static func stripped(_ s: Snapshot, tick: Int? = nil, trails: [BloomTrailRecord]? = nil,
                         flowers: [BloomFlowerRecord]? = nil) -> Snapshot {
        Snapshot(fingerprint: s.fingerprint, gusts: s.gusts, tick: tick ?? s.tick, tier: s.tier,
                 detailTier: s.detailTier, parts: [], trails: trails ?? s.trails, flowers: flowers ?? s.flowers,
                 verdict: s.verdict, readout: s.readout, judgement: s.judgement, vertexCount: 0, drawCalls: 0,
                 boundsCentre: s.boundsCentre, boundsRadius: s.boundsRadius)
    }

    /// The run of `gusts` with the records of every tick; `judged` also walks the meshes (the steps of a target only),
    /// `still` the codes of every tick.
    static func run(_ level: Level, _ gusts: GustLoop, label: String, entry: PhaseGardenCurriculumEntry? = nil,
                    judged: Bool = false, steps: Bool = false, still: Bool = false) -> BloomLookRun {
        let cache: BloomSceneCache = BloomSceneCache(level: level)
        let truth: BloomSceneTruth = Model.truth(level, gusts)
        let look: BloomLook? = steps ? try? BloomLookTable.standard.look(tier: 0) : nil
        var walk: BloomLookWalk = BloomLookWalk()
        var records: [Snapshot] = []
        var last: Snapshot?
        for tick in 0...level.horizon {
            guard let scene = try? cache.snapshot(gusts: gusts, tick: tick, tier: 3) else { break }
            records.append(stripped(scene))
            guard judged else { continue }
            walkBeads(scene, level, truth, label, &walk.beads)
            if tick == truth.focus { walkCodes(scene, level, truth, label, &walk.codes) }
            if still { walkCodes(scene, level, truth, label, &walk.stillCodes) }
            if let look, let last { walkStep(last, scene, level, label, look, &walk.steps) }
            last = scene
        }
        return BloomLookRun(entry: entry, label: label, level: level, gusts: gusts, truth: truth,
                            records: records.count == level.horizon + 1 ? records : [], walk: walk)
    }

    /// The 200 runs in catalog order, start then target.
    static let runs: [BloomLookRun] = {
        let entries: [PhaseGardenCurriculumEntry] = BloomSceneFixtures.entries
        return parallel(entries.count * 2) { (index: Int) -> BloomLookRun in
            let entry: PhaseGardenCurriculumEntry = entries[index / 2]
            let start: Bool = index % 2 == 0
            return run(entry.level, start ? entry.level.startGusts : entry.target,
                       label: entry.level.id + (start ? " start" : " target"), entry: entry, judged: true,
                       steps: !start, still: BloomSceneFixtures.pinnedIndices.contains(index / 2))
        }
    }()

    /// The 200 focus scenes on rows 0 … 2 and everything the runs found on row 3.
    static let walked: BloomLookWalk = {
        let runs: [BloomLookRun] = Self.runs
        let parts: [BloomLookWalk] = parallel(runs.count) { (index: Int) -> BloomLookWalk in
            let run: BloomLookRun = runs[index]
            let cache: BloomSceneCache = BloomSceneCache(level: run.level)
            var walk: BloomLookWalk = run.walk
            for tier in 0...2 {
                guard let scene = try? cache.snapshot(gusts: run.gusts, tick: run.truth.focus, tier: tier) else {
                    walk.codes.need(false, "\(run.label) tier \(tier) does not compile")
                    continue
                }
                walkCodes(scene, run.level, run.truth, run.label, &walk.codes)
                walkBeads(scene, run.level, run.truth, run.label, &walk.beads)
            }
            return walk
        }
        var sum: BloomLookWalk = BloomLookWalk()
        for part in parts { sum.merge(part) }
        return sum
    }()

    /// The 100 target runs.
    static var targets: [BloomLookRun] {
        var out: [BloomLookRun] = []
        for index in runs.indices where index % 2 == 1 { out.append(runs[index]) }
        return out
    }

    /// The run named `label`, or nil.
    static func named(_ label: String) -> BloomLookRun? {
        for run in runs where run.label == label { return run }
        return nil
    }

    /// `body` for 0 ..< count on at most eight threads (debug code gains nothing from more); results in index order.
    static func parallel<Value: Sendable>(_ count: Int, _ body: @escaping @Sendable (Int) -> Value) -> [Value] {
        let box: BloomIndexBox<Value> = BloomIndexBox(count: count)
        let workers: Int = min(8, count)
        DispatchQueue.concurrentPerform(iterations: workers) { (worker: Int) in
            for index in stride(from: worker, to: count, by: workers) { box.set(index, body(index)) }
        }
        return box.all()
    }

    /// `body` for 0 ..< count on several threads, merged in index order.
    static func tally(_ count: Int, _ body: @escaping @Sendable (Int, inout BloomLookTally) -> Void) -> BloomLookTally {
        let parts: [BloomLookTally] = parallel(count) { (index: Int) -> BloomLookTally in
            var part: BloomLookTally = BloomLookTally()
            body(index, &part)
            return part
        }
        var sum: BloomLookTally = BloomLookTally()
        for part in parts { sum.merge(part) }
        return sum
    }

    // MARK: Expected states (contracts/motion.md §Step rule)

    /// The states of `run` at share `p` of the step from tick `a`; `p` 0 is the tick at rest.
    static func expected(_ run: BloomLookRun, tick a: Int, share p: Double, hold: Double = 0.6) -> BloomExpectedStates {
        let level: Level = run.level
        let ticks: [BloomTick] = run.truth.ticks
        let n: Int = level.flowerCount
        let b: Int = p > 0 ? a + 1 : a
        let grown: Double = min(max(p / hold, 0), 1)
        let opened: Double = min(max((p - hold) / (1 - hold), 0), 1)
        var out: BloomExpectedStates = BloomExpectedStates()
        for (s, value) in run.gusts.values.enumerated() { out.slotFlowers[s] = value }
        for (link, source) in level.linkFrom.enumerated() { out.linkSources[link] = source }
        out.slots = SIMD2(a % level.loop, b % level.loop)
        var syncTick: Int = Int.max
        var wiltTick: Int = Int.max
        var wilted: Int = -1
        switch run.truth.physical {
        case .synced(let tick): (syncTick, out.verdict) = (tick, 1)
        case .wilted(let tick, let flower): (wiltTick, wilted, out.verdict) = (tick, flower, 2)
        case .unsynced, .impossible: break
        }
        func reached(_ tick: Int) -> Double { (a >= tick ? 1 - opened : 0) + (b >= tick ? opened : 0) }
        if out.verdict == 1 {
            out.synced = reached(syncTick)
            out.held = level.hold > 0 ? reached(syncTick + level.hold) : 0
        }
        for k in 0..<n {
            let period: Int = level.periods[k]
            let opens: Bool = p > 0 && ticks[b].bloomed.contains(k)
            out.periods[k] = period
            var since: Int = 0
            for t in 0...a where ticks[t].bloomed.contains(k) { since = t }
            for j in 0..<period {
                let compiled: Double = j < ticks[a].phases[k] ? 0.12 : 0.04
                if j < ticks[a].phases[k] {
                    var born: Int = since
                    while ticks[born].phases[k] <= j { born += 1 }
                    out.births[k][j] = born
                    out.shares[k][j] = 1
                } else if opens || j < ticks[b].phases[k] {
                    out.births[k][j] = b
                    out.shares[k][j] = grown
                }
                if opens { out.shares[k][j] *= 1 - opened }
                if out.births[k][j] >= 0 {
                    let age: Double = max(0, Double(a) + p - Double(out.births[k][j]))
                    let shade: Double = weight(age: age, floor: 0.55, opacity: 1)
                    out.shades[k][j] = 0.30 + (shade - 0.30) * out.shares[k][j]
                }
                out.scales[k][j] = (0.04 + 0.08 * out.shares[k][j]) / compiled
            }
            for i in 0..<level.stamina[k] {
                let before: Double = i < ticks[a].lone[k] ? 1 : 0
                let after: Double = i < ticks[b].lone[k] ? 1 : 0
                out.spent[k][i] = before + (after - before) * opened
                out.pipScales[k][i] = (0.04 + 0.06 * out.spent[k][i]) / (before > 0 ? 0.10 : 0.04)
            }
            let old: Double = ticks[a].bloomed.contains(k) ? (p > 0 ? 1 - grown : 1) : 0
            out.corollas[k] = max(old, opens ? opened : 0)
            let oldLit: Bool = out.verdict == 1 && ticks[a].bloomed.count == n
            let newLit: Bool = p > 0 && out.verdict == 1 && ticks[b].bloomed.count == n
            out.lights[k] = max(oldLit ? old : 0, newLit ? opened : 0)
            out.greys[k] = k == wilted ? reached(wiltTick) : 0
        }
        out.ringShift = 0.40 * p
        let from: Double = 2 * Double.pi * Double(a % level.loop) / Double(level.loop)
        let to: Double = from + 2 * Double.pi * p / Double(level.loop)
        out.pointerShift = SIMD2(sin(to) - sin(from), cos(from) - cos(to))
        return out
    }

    /// Notes every member of `states` that differs from `want` (integers exactly, numbers within 1e-12).
    static func compare(_ states: BloomStateUniforms, _ want: BloomExpectedStates, _ run: BloomLookRun, _ label: String,
                        _ tally: inout BloomLookTally) {
        func near(_ x: [Double], _ y: [Double]) -> Bool {
            guard x.count == y.count else { return false }
            for i in x.indices where !(abs(x[i] - y[i]) <= 1e-12) { return false }
            return true
        }
        func near(_ x: [[Double]], _ y: [[Double]]) -> Bool {
            guard x.count == y.count else { return false }
            for i in x.indices where !near(x[i], y[i]) { return false }
            return true
        }
        tally.need(states.horizon == run.level.horizon && states.loop == run.level.loop
                   && states.flowerCount == run.level.flowerCount, "\(label) level numbers")
        tally.need(states.periods == want.periods, "\(label) periods \(states.periods)")
        tally.need(states.slotFlowers == want.slotFlowers, "\(label) slotFlowers \(states.slotFlowers)")
        tally.need(states.slots == want.slots, "\(label) slots \(states.slots)")
        tally.need(states.linkSources == want.linkSources, "\(label) linkSources \(states.linkSources)")
        tally.need(states.births == want.births, "\(label) births \(states.births) not \(want.births)")
        tally.need(near(states.petalShares, want.shares), "\(label) petalShares \(states.petalShares)")
        tally.need(near(states.petalShades, want.shades), "\(label) petalShades \(states.petalShades)")
        tally.need(near(states.petalScales, want.scales), "\(label) petalScales \(states.petalScales)")
        tally.need(near(states.spent, want.spent), "\(label) spent \(states.spent)")
        tally.need(near(states.pipScales, want.pipScales), "\(label) pipScales \(states.pipScales)")
        tally.need(near(states.corollas, want.corollas), "\(label) corollas \(states.corollas)")
        tally.need(near(states.lights, want.lights), "\(label) lights \(states.lights)")
        tally.need(near(states.released, want.corollas), "\(label) released \(states.released)")
        tally.need(near(states.greys, want.greys), "\(label) greys \(states.greys)")
        tally.need(states.verdict == want.verdict, "\(label) verdict \(states.verdict)")
        tally.need(near([states.synced, states.held], [want.synced, want.held]), "\(label) rings")
        tally.need(near([states.ringShift, states.pointerShift.x, states.pointerShift.y],
                        [want.ringShift, want.pointerShift.x, want.pointerShift.y]), "\(label) cursor shifts")
    }

    /// The present of frame `frame` of `length` of a step up from tick `a`, or nil outside the step.
    static func present(_ a: Int, frame: Int, of length: Int) -> BloomPresent? {
        TickBlend(from: a, to: a + 1, frame: frame, length: length).map { BloomPresent(blend: $0) }
    }

    /// The states of `run` at `present`, at rest or in the step from its tick.
    static func states(_ run: BloomLookRun, _ present: BloomPresent, _ look: BloomLook) -> BloomStateUniforms {
        let moving: Bool = present.share > 0
        return BloomStateUniforms(lower: run.records[present.tick], upper: moving ? run.records[present.tick + 1] : nil,
                                  level: run.level, present: present, look: look)
    }

    /// Notes every drawn piece of `run` whose class or shaded colour differs from the documents: `surface` and
    /// `inputs` are judged through `linear`, so only the inputs a class reads count.
    static func shade(_ run: BloomLookRun, _ present: BloomPresent, beat: Int, _ look: BloomLook,
                      _ tally: inout BloomLookTally) {
        let level: Level = run.level
        let n: Int = level.flowerCount
        let palette: BloomPalette = BloomPalette(name: run.entry?.palette ?? "")
        let p: Int = paletteNames.firstIndex(of: run.entry?.palette ?? "") ?? 4
        let variety: BloomVariety = BloomVariety(entry: run.entry)
        let period: Int = Int((240 / variety.swayPace).rounded())
        let stops: [RGB] = colours(p)
        let want: BloomExpectedStates = expected(run, tick: present.tick, share: present.share)
        let states: BloomStateUniforms = states(run, present, look)
        let sight: Sight = Sight(normal: up, view: camera)
        let phase: Double = Double(beat % period) / Double(period)
        let breath: Double = 1 + 0.05 * sin(2 * Double.pi * phase)
        let tau: Double = Double(present.tick) + present.share
        func piece(_ kind: BloomDrawKind, _ index: Int, _ code: Int, _ place: Vec3, _ surface: BloomSurface,
                   _ set: (inout BloomShadeInputs) -> Void) {
            var inputs: BloomShadeInputs = BloomShadeInputs()
            inputs.light = stops[4]
            inputs.night = inners[p]
            inputs.breath = breath
            set(&inputs)
            let position: RGB = RGB(place.x, place.y, place.z)
            let found: BloomSurface = BloomShading.surface(kind: kind, code: code, states: states)
            let given: BloomShadeInputs = BloomShading.inputs(kind: kind, index: index, code: code, position: position,
                                                              states: states, look: look, palette: palette,
                                                              variety: variety, beat: beat)
            let colour: RGB = BloomShading.linear(class: found, normal: sight.normal, toViewer: sight.view, look: look,
                                                  inputs: given)
            tally.add("pieces")
            tally.need(found == surface && difference(colour, linear(surface, sight, look, inputs)) <= 1e-9,
                       "\(run.label) \(present.tick)+\(present.share) \(kind) \(index) code \(code): \(found)")
        }
        let bedPlace: Vec3 = Model.spoke(0, of: n, radius: Model.tickRadius(1), y: 0.10)
        piece(.ground, 0, 0, bedPlace, .bed) { $0.line = weight(age: abs(1 - tau), floor: 0.35, opacity: 1) }
        for (s, value) in run.gusts.values.enumerated() {
            let used: Double = (s == want.slots.x ? 1 - present.share : 0) + (s == want.slots.y ? present.share : 0)
            let along: Double = Double(s) / Double(level.loop) - phase
            piece(.loop, 0, s, .zero, value > 0 ? .gust : .calm) {
                if value > 0 { $0.colour = stops[value - 1] }
                $0.use = 1 + 0.6 * used
                $0.wind = 1 + pulseAmplitudes[look.tier] * sin(2 * Double.pi * along)
            }
            if value > 0 { piece(.loop, 0, 8 + s, .zero, .glyph) { $0.colour = stops[value - 1] } }
        }
        piece(.loop, 0, 16, .zero, .frosted) { _ in }
        piece(.loop, 0, 17, .zero, .steel) { _ in }
        for (link, source) in level.linkFrom.enumerated() {
            piece(.pollen, 0, 2 * link, .zero, .arc) { $0.colour = stops[source] }
            piece(.pollen, 0, 2 * link + 1, .zero, .nudge) { $0.released = want.corollas[source] }
        }
        for k in 0..<n {
            let glow: Double = 0.74 * variety.petalGlow * breath
            piece(.plant, k, 0, .zero, .stem) { _ in }
            piece(.plant, k, 1, .zero, .glyph) { $0.colour = stops[k] }
            for i in 0..<level.stamina[k] { piece(.plant, k, 24 + i, .zero, .pip) { $0.spent = want.spent[k][i] } }
            func head(_ inputs: inout BloomShadeInputs) {
                inputs.colour = stops[k]
                inputs.grey = want.greys[k]
                inputs.bloom = want.lights[k]
                inputs.level = glow
            }
            piece(.corolla, k, 2, .zero, .corolla) { head(&$0) }
            for j in 0..<level.periods[k] {
                piece(.petals, k, 8 + j, .zero, .petal) {
                    head(&$0)
                    $0.share = want.shades[k][j]
                    $0.thickness = 240 + 240 * (Double(j) + 0.5) / Double(level.periods[k])
                }
            }
            for (t, tick) in run.truth.ticks.enumerated() {
                let place: Vec3 = Model.beadCentre(level, k, tick: t, phase: tick.phases[k])
                let age: Double = abs(Double(t) - tau)
                let past: Double = min(max(tau - Double(t), 0), 1)
                let along: Double = Double(t) / Double(level.horizon) / 0.5 - phase
                piece(.trail, k, 0, place, .bead) {
                    $0.colour = stops[k]
                    $0.past = past
                    $0.presence = max(0, 1 - age)
                    $0.weight = weight(age: age, floor: 0.35, opacity: variety.ghostTrail)
                    $0.pulse = 1 + pulseAmplitudes[look.tier] * past * sin(2 * Double.pi * along)
                }
            }
        }
        piece(.cursor, 0, 0, .zero, .frosted) { _ in }
        piece(.cursor, 0, 1, .zero, .frosted) { _ in }
        if want.verdict == 1 {
            piece(.verdict, 0, 0, .zero, .sync) { $0.synced = want.synced }
            if level.hold > 0 { piece(.verdict, 0, 1, .zero, .hold) { $0.held = want.held } }
        }
        if want.verdict == 2 { piece(.verdict, 0, 0, .zero, .contact) { _ in } }
    }

    // MARK: Places of coded vertices

    /// The code of a compiled vertex by where it lies, from the layout of R03-G21-04; −1 where nothing should be.
    static func code(_ part: BloomScenePart, _ v: Vec3, level: Level, truth: BloomSceneTruth) -> Int {
        let radius: Double = (v.x * v.x + v.z * v.z).squareRoot()
        func spoke(_ x: Double, _ z: Double, of count: Int) -> Int {
            let turn: Double = atan2(x, -z) / (2 * Double.pi) * Double(count)
            return (Int(turn.rounded()) + count) % count
        }
        switch part.kind {
        case .loop:
            let slot: Int = spoke(v.x, v.z, of: level.loop)
            if radius > 0.75 { return level.locked.contains(slot) ? 17 : 16 }
            return v.y > 0.2825 ? 8 + slot : slot
        case .pollen:
            let link: Int = Int(((v.y - Model.arcBase) / Model.arcStep).rounded())
            guard level.linkFrom.indices.contains(link) else { return -1 }
            let y: Double = Model.arcBase + Model.arcStep * Double(link)
            let n: Int = level.flowerCount
            let from: Vec3 = Model.spoke(level.linkFrom[link], of: n, radius: Model.headRadius, y: y)
            let to: Vec3 = Model.spoke(level.linkTo[link], of: n, radius: Model.headRadius, y: y)
            for bead in 0..<level.linkNudge[link] {
                let f: Double = Model.nudgeFractions[bead]
                let dx: Double = v.x - (from.x + (to.x - from.x) * f)
                let dz: Double = v.z - (from.z + (to.z - from.z) * f)
                let dy: Double = v.y - y
                if (dx * dx + dy * dy + dz * dz).squareRoot() <= Model.nudgeRadius + 1e-6 { return 2 * link + 1 }
            }
            return 2 * link
        case .flower:
            let k: Int = part.index
            let head: Vec3 = Model.spoke(k, of: level.flowerCount, radius: Model.headRadius, y: 0)
            let x: Double = v.x - head.x
            let z: Double = v.z - head.z
            let reach: Double = (x * x + z * z).squareRoot()
            if v.y > 1.0 { return 1 }
            if v.y > 0.85 && reach > 0.44 { return 2 }
            if v.y > 0.85 && reach > 0.09 { return 8 + spoke(x, z, of: level.periods[k]) }
            if v.y < 0.21 && reach > 0.11 { return level.stamina[k] > 0 ? 24 + spoke(x, z, of: level.stamina[k]) : -1 }
            return reach < 0.05 ? 0 : -1
        case .cursor: return radius > 1.5 ? 0 : 1
        case .verdict:
            guard case .synced(let tick) = truth.physical else { return -1 }
            return radius > Model.tickRadius(tick) + 0.25 ? 1 : 0
        case .ground, .trail: return -1
        }
    }

    // MARK: Mesh walks

    /// The code of every vertex of a coded mesh.
    static func codes(_ mesh: Mesh) -> [Int] {
        var out: [Int] = []
        out.reserveCapacity(mesh.uvs.count)
        for uv in mesh.uvs { out.append(VertexCode.code(uvx: uv.x, scale: 64)) }
        return out
    }

    static func simd(_ v: Vec3) -> RGB { RGB(v.x, v.y, v.z) }

    /// Notes every bead vertex of `scene` whose tick is not the one of the bead it belongs to.
    static func walkBeads(_ scene: Snapshot, _ level: Level, _ truth: BloomSceneTruth, _ label: String,
                          _ tally: inout BloomLookTally) {
        tally.add("scenes")
        for k in 0..<level.flowerCount {
            guard let part = BloomSceneFixtures.part(scene, .trail, k) else {
                tally.need(false, "\(label): no trail \(k)")
                continue
            }
            var centres: [Vec3] = []
            for (t, tick) in truth.ticks.enumerated() {
                centres.append(Model.beadCentre(level, k, tick: t, phase: tick.phases[k]))
            }
            let spoke: Vec3 = Model.spoke(k, of: level.flowerCount, radius: 1, y: 0)
            for v in part.mesh.positions {
                let along: Double = v.x * spoke.x + v.z * spoke.z
                let t: Int = min(max(Int(((along - 2.40) / 0.40).rounded()), 0), centres.count - 1)
                let gap: RGB = simd(v) - simd(centres[t])
                tally.need(dot(gap, gap).squareRoot() <= 0.24, "\(label): a vertex far from its bead")
                tally.need(BloomPartCodes.beadTick(x: v.x, z: v.z) == t, "\(label) flower \(k) tick \(t): \(v)")
            }
            tally.add("vertices", part.mesh.positions.count)
            tally.add("trails")
        }
    }

    /// Notes every coded vertex of `scene` whose code is not the one of the piece it lies on.
    static func walkCodes(_ scene: Snapshot, _ level: Level, _ truth: BloomSceneTruth, _ label: String,
                          _ tally: inout BloomLookTally) {
        let row: Int = scene.detailTier
        var largest: Int = 0
        tally.add("scenes")
        for part in scene.parts {
            let name: String = "\(label) row \(row) \(part.kind) \(part.index)"
            let coded: Mesh?
            do {
                coded = try BloomPartCodes.coded(part, snapshot: scene, level: level)
                let runs: [VertexCodeRun]? = try BloomPartCodes.runs(part, snapshot: scene, level: level)
                tally.need((runs == nil) == (coded == nil), "\(name) runs without codes")
            } catch {
                tally.need(false, "\(name): \(error)")
                continue
            }
            var plain: Bool = part.kind == .ground || part.kind == .trail
            if part.kind == .verdict, case .wilted = truth.physical { plain = true }
            tally.need((coded == nil) == plain, "\(name) coded \(coded != nil)")
            guard let coded else { continue }
            tally.need(coded.positions == part.mesh.positions && coded.normals == part.mesh.normals
                       && coded.indices == part.mesh.indices, "\(name) changes its shape")
            let found: [Int] = codes(coded)
            for (i, v) in part.mesh.positions.enumerated() {
                let want: Int = code(part, v, level: level, truth: truth)
                tally.need(found[i] == want, "\(name) vertex \(i): \(found[i]) not \(want)")
                largest = max(largest, found[i])
            }
            tally.add("row \(row)", found.count)
            if part.kind == .flower { walkSplit(coded, part.index, scene, level, name, &tally) }
        }
        tally.add("largest \(largest)")
    }

    /// The three drawn meshes of a coded flower: every triangle once, petals in the blocks of the order.
    static func walkSplit(_ coded: Mesh, _ flower: Int, _ scene: Snapshot, _ level: Level, _ name: String,
                          _ tally: inout BloomLookTally) {
        let period: Int = level.periods[flower]
        let block: Int = [52, 36, 28, 20][scene.detailTier]
        let order: [Int] = (0..<period).map { ($0 * 2 + 1) % period }
        let turned: [Int] = Set(order).count == period ? order : Array((0..<period).reversed())
        let split: (plant: Mesh, corolla: Mesh?, petals: Mesh) = BloomPartCodes.split(coded, order: turned)
        let bloomed: Bool = scene.flowers[flower].bloom != nil
        tally.need((split.corolla != nil) == bloomed, "\(name) corolla")
        let corolla: Int = split.corolla?.triangleCount ?? 0
        tally.need(split.plant.triangleCount + corolla + split.petals.triangleCount == coded.triangleCount,
                   "\(name) triangles")
        tally.need(split.petals.triangleCount == period * block, "\(name) petals \(split.petals.triangleCount)")
        let petals: [Int] = codes(split.petals)
        for t in 0..<split.petals.triangleCount where t / block < period {
            for corner in 0..<3 {
                let code: Int = petals[Int(split.petals.indices[3 * t + corner])]
                tally.need(code == 8 + turned[t / block], "\(name) triangle \(t) of petal \(code - 8)")
            }
        }
        // A sub-mesh may keep vertices it does not draw, so only the vertices of its triangles count.
        let plant: [Int] = codes(split.plant)
        for i in split.plant.indices {
            let code: Int = plant[Int(i)]
            tally.need(code < 2 || code >= 24, "\(name) plant draws \(code)")
        }
        guard let ring = split.corolla else { return }
        let drawn: [Int] = codes(ring)
        for i in ring.indices { tally.need(drawn[Int(i)] == 2, "\(name) corolla draws \(drawn[Int(i)])") }
    }

    /// Notes every moved vertex of `lower` that does not lie on `upper` at the end of the step between them.
    static func walkStep(_ lower: Snapshot, _ upper: Snapshot, _ level: Level, _ label: String, _ look: BloomLook,
                         _ tally: inout BloomLookTally) {
        guard let end = present(lower.tick, frame: 9_999_999, of: 10_000_000) else {
            tally.need(false, "\(label): no step from \(lower.tick)")
            return
        }
        let states: BloomStateUniforms = BloomStateUniforms(lower: lower, upper: upper, level: level, present: end,
                                                            look: look)
        do {
            try meet(lower, upper, level, label, states, every: lower.tick == 0, &tally)
        } catch {
            tally.need(false, "\(label) step \(lower.tick): \(error)")
        }
        tally.add("steps")
        if upper.tick % level.loop == 0 { tally.add("wraps") }
    }

    /// Compares the moved vertices of `lower` with the vertices of `upper`, part by part; `every` also checks that the
    /// parts without motion stay.
    static func meet(_ lower: Snapshot, _ upper: Snapshot, _ level: Level, _ name: String,
                     _ states: BloomStateUniforms, every: Bool, _ tally: inout BloomLookTally) throws {
        func drawn(_ kind: BloomPartKind, _ code: Int) -> BloomDrawKind {
            switch kind {
            case .ground: return .ground
            case .loop: return .loop
            case .pollen: return .pollen
            case .flower: return code == 2 ? .corolla : (code >= 8 && code < 24 ? .petals : .plant)
            case .trail: return .trail
            case .cursor: return .cursor
            case .verdict: return .verdict
            }
        }
        func places(_ part: BloomScenePart, _ scene: Snapshot, corolla: Bool, moving: Bool) throws -> [RGB] {
            let codes: [Int]? = try BloomPartCodes.coded(part, snapshot: scene, level: level).map { codes($0) }
            let index: Int = part.kind == .flower ? part.index : 0
            var out: [RGB] = []
            for (i, v) in part.mesh.positions.enumerated() {
                let code: Int = codes?[i] ?? 0
                let isCorolla: Bool = part.kind == .flower && code == 2
                guard isCorolla == corolla else { continue }
                guard moving else {
                    out.append(simd(v))
                    continue
                }
                let normal: RGB = simd(part.mesh.normals[i])
                let moved: (position: RGB, normal: RGB) = BloomShading.moved(
                    kind: drawn(part.kind, code), index: index, code: code, position: simd(v), normal: normal,
                    states: states)
                tally.need(moved.normal == normal, "\(name) \(part.kind) turns a normal")
                out.append(moved.position)
            }
            return out
        }
        for part in lower.parts where every || part.kind == .flower || part.kind == .cursor {
            guard let next = BloomSceneFixtures.part(upper, part.kind, part.index) else {
                tally.need(false, "\(name): no \(part.kind) \(part.index) above")
                continue
            }
            let label: String = "\(name) \(lower.tick) \(part.kind) \(part.index)"
            let moved: [RGB] = try places(part, lower, corolla: false, moving: true)
            let want: [RGB] = try places(next, upper, corolla: false, moving: false)
            tally.need(moved.count == want.count, "\(label): \(moved.count) vertices not \(want.count)")
            for (a, b) in zip(moved, want) { tally.need(difference(a, b) <= 1e-12, "\(label): \(a) not \(b)") }
            guard part.kind == .flower, upper.flowers[part.index].bloom != nil else { continue }
            let opened: [RGB] = try places(next, upper, corolla: true, moving: true)
            let ring: [RGB] = try places(next, upper, corolla: true, moving: false)
            tally.add("corollas")
            tally.need(!ring.isEmpty, "\(label) has no corolla")
            for (a, b) in zip(opened, ring) { tally.need(difference(a, b) <= 1e-12, "\(label) corolla") }
        }
    }
}

// MARK: - Look tests

/// The look tests of Phase Garden (R03-G21-05): twin, codes, ghosts, states, motion, table and refusals. Every member
/// is deterministic.
@Suite("PhaseGardenLookTests") struct PhaseGardenLookTests {
    typealias Level = PhaseGardenLevel
    typealias Snapshot = BloomSceneSnapshot
    typealias Fixtures = BloomSceneFixtures
    typealias Model = BloomSceneModel
    typealias Look = BloomLookModel
    typealias Tally = BloomLookTally
    typealias Run = BloomLookRun
    typealias Shading = BloomShading
    typealias Codes = BloomPartCodes
    typealias States = BloomStateUniforms
    typealias RGB = SIMD3<Double>
    typealias Sight = BloomLookModel.Sight

    /// The pinned digest of `BloomLookTable.standard`; read by the pin suite only.
    static let pinnedLookDigest: String = "7e22c576174bcc5f175564c235b534bab37180ea8ca3b089cbfea27af7e38a35"
    /// The model's prediction of the digest (out.txt), printed beside the Swift digest and never compared.
    static let modelLookDigest: String = "7e22c576174bcc5f175564c235b534bab37180ea8ca3b089cbfea27af7e38a35"

    // MARK: Helpers

    /// The standard look of `tier`.
    static func look(_ tier: Int) throws -> BloomLook { try BloomLookTable.standard.look(tier: tier) }

    /// The refusal of `body`, or nil when it succeeds.
    static func refusal(_ body: () throws -> Void) -> BloomLookError? {
        do {
            try body()
            return nil
        } catch {
            return error as? BloomLookError
        }
    }

    /// Whether `error` is `.range` naming `field` with `value` (NaN matches NaN).
    static func isRange(_ error: BloomLookError?, _ field: String, _ value: Double) -> Bool {
        guard case .range(let found, let got)? = error, found == field else { return false }
        return value.isNaN ? got.isNaN : got == value
    }

    /// `entry` with other variety values.
    static func entry(_ e: PhaseGardenCurriculumEntry, variety: [String: Double]) -> PhaseGardenCurriculumEntry {
        PhaseGardenCurriculumEntry(
            index: e.index, band: e.band, world: e.world, tier: e.tier, slot: e.slot, attempt: e.attempt,
            authored: e.authored, level: e.level, target: e.target, moves: e.moves, moveCount: e.moveCount,
            solutionCount: e.solutionCount, work: e.work, repairs: e.repairs, contrast: e.contrast, idea: e.idea,
            note: e.note, palette: e.palette, variety: variety)
    }

    /// The inputs of flower `k` in palette `p`, changed by `set`.
    static func inputs(_ p: Int, _ k: Int, _ set: (inout BloomShadeInputs) -> Void = { _ in }) -> BloomShadeInputs {
        let stops: [RGB] = Look.colours(p)
        var inputs: BloomShadeInputs = BloomShadeInputs()
        inputs.colour = stops[k]
        inputs.light = stops[4]
        inputs.night = Look.inners[p]
        inputs.level = 0.74
        inputs.thickness = 360
        set(&inputs)
        return inputs
    }

    /// The luminance of a class at one sight.
    static func lum(_ surface: BloomSurface, _ sight: Sight, _ look: BloomLook, _ inputs: BloomShadeInputs) -> Double {
        Look.luminance(Shading.linear(class: surface, normal: sight.normal, toViewer: sight.view, look: look,
                                      inputs: inputs))
    }

    /// The smallest and largest luminance of a class over 5 palettes, 4 flowers and `sights`.
    static func span(_ surface: BloomSurface, _ sights: [Sight], _ look: BloomLook,
                     _ set: @escaping @Sendable (inout BloomShadeInputs) -> Void = { _ in })
        -> (low: Double, high: Double) {
        let parts: [SIMD2<Double>] = Look.parallel(20) { (index: Int) -> SIMD2<Double> in
            let given: BloomShadeInputs = inputs(index / 4, index % 4, set)
            var range: SIMD2<Double> = SIMD2(.infinity, -.infinity)
            for sight in sights {
                let value: Double = lum(surface, sight, look, given)
                range = SIMD2(min(range.x, value), max(range.y, value))
            }
            return range
        }
        var out: (low: Double, high: Double) = (.infinity, -.infinity)
        for part in parts { out = (min(out.low, part.x), max(out.high, part.y)) }
        return out
    }

    /// `mesh` without its last vertex and the triangles that use it.
    static func droppingLastVertex(_ mesh: Mesh) -> Mesh {
        var out: Mesh = mesh
        let last: UInt32 = UInt32(mesh.positions.count - 1)
        out.positions.removeLast()
        out.normals.removeLast()
        out.uvs.removeLast()
        out.indices = []
        for t in 0..<mesh.triangleCount {
            let triangle: ArraySlice<UInt32> = mesh.indices[(3 * t)..<(3 * t + 3)]
            if !triangle.contains(last) { out.indices += triangle }
        }
        return out
    }

    // MARK: T-R03G2105-006 — classes, rosette, draw order (US1)

    /// Every class equals its formula over 256 normals, 4 views and 5 palettes; caps and order hold.
    @Test func classOrderAndCaps() throws {
        #expect(BloomSurface.allCases.count == 16 && BloomSurface.bed.rawValue == 0
                && BloomSurface.contact.rawValue == 15)
        let glowing: Set<BloomSurface> = [.bead, .hold, .corolla, .petal]
        for tier in [0, 3] {
            let look: BloomLook = try Self.look(tier)
            let tally: Tally = Look.tally(20) { (index: Int, tally: inout Tally) in
                let plain: BloomShadeInputs = Self.inputs(index / 4, index % 4) { $0.share = 0.55 }
                let full: BloomShadeInputs = Self.inputs(index / 4, index % 4) {
                    $0.line = 1; $0.use = 1.6; $0.wind = 1.2; $0.released = 1; $0.spent = 1; $0.weight = 0.6
                    $0.past = 1; $0.pulse = 1.2; $0.thickness = 250; $0.grey = 1; $0.synced = 1
                }
                let lit: BloomShadeInputs = Self.inputs(index / 4, index % 4) {
                    $0.line = 0.4; $0.released = 0.5; $0.spent = 0.5; $0.past = 0.5; $0.presence = 0.5
                    $0.breath = 1.05; $0.thickness = 470; $0.grey = 0.3; $0.bloom = 0.7; $0.synced = 0.5
                    $0.held = 0.5
                }
                for surface in BloomSurface.allCases {
                    let limit: Double = surface == .bed ? 0.07 : 0.25
                    for (set, given) in [plain, full, lit].enumerated() {
                        for view in Look.views {
                            for normal in Look.normals {
                                let sight: Sight = Sight(normal: normal, view: view)
                                let found: RGB = Shading.linear(class: surface, normal: normal, toViewer: view,
                                                                look: look, inputs: given)
                                let want: RGB = Look.linear(surface, sight, look, given)
                                tally.add("pairs")
                                tally.need(Look.difference(found, want) <= 1e-12, "\(surface) set \(set): \(found)")
                                if set < 2 || !glowing.contains(surface) {
                                    let value: Double = Look.luminance(found)
                                    tally.need(value <= limit + 1e-12 && value >= 0, "\(surface) cap: \(value)")
                                    if value >= limit - 1e-12 { tally.add("capped") }
                                }
                            }
                        }
                        let zero: [Sight] = [
                            Sight(normal: .zero, view: Look.camera), Sight(normal: Look.up, view: .zero),
                            Sight(normal: .zero, view: .zero),
                        ]
                        for sight in zero {
                            let colour: RGB = Shading.color(class: surface, normal: sight.normal, toViewer: sight.view,
                                                            look: look, inputs: given)
                            tally.need(Look.isFinite(colour), "\(surface) of a zero vector: \(colour)")
                        }
                        let raw: RGB = Shading.linear(class: surface, normal: Look.up, toViewer: Look.camera,
                                                      look: look, inputs: given)
                        let shown: RGB = Shading.color(class: surface, normal: Look.up, toViewer: Look.camera,
                                                       look: look, inputs: given)
                        tally.need(Look.difference(shown, LitShading.encode(LitShading.fitted(raw))) <= 1e-12,
                                   "\(surface) encoded")
                    }
                }
            }
            #expect(tally.wrong == 0, "tier \(tier): \(tally.wrong) wrong: \(tally.problems)")
            #expect(tally["pairs"] == 20 * 16 * 3 * 1_024 && tally["capped"] > 0)
        }
        try Self.expectFigures()
        try Self.expectOrder()
        try Self.expectGlassAndBackdrop()
    }

    /// The model's class luminances at the authored view (out.txt, six decimals).
    static func expectFigures() throws {
        let look: BloomLook = try look(0)
        let top: [Sight] = [Sight(normal: Look.up, view: Look.camera)]
        let front: [Sight] = [Sight(normal: Look.front, view: Look.camera)]
        func check(_ name: String, _ found: (low: Double, high: Double), _ low: Double, _ high: Double) {
            #expect(abs(found.low - low) <= 1e-6 && abs(found.high - high) <= 1e-6, "\(name): \(found)")
        }
        check("bed top", span(.bed, top, look), 0.038008, 0.038008)
        check("bed front", span(.bed, front, look), 0.059840, 0.059840)
        check("line", span(.bed, top, look) { $0.line = 1 }, 0.063277, 0.067394)
        check("line at the floor", span(.bed, top, look) { $0.line = 0.35 }, 0.046852, 0.048293)
        check("gust", span(.gust, top, look), 0.050322, 0.094437)
        check("gust in use", span(.gust, top, look) { $0.use = 1.6 }, 0.075404, 0.141335)
        check("calm", span(.calm, top, look), 0.032538, 0.032538)
        check("calm in use", span(.calm, top, look) { $0.use = 1.6 }, 0.048654, 0.048654)
        check("glyph", span(.glyph, top, look), 0.217539, 0.25)
        check("frosted", span(.frosted, top, look), 0.25, 0.25)
        check("steel top", span(.steel, top, look), 0.046522, 0.046522)
        check("steel front", span(.steel, front, look), 0.25, 0.25)
        check("arc", span(.arc, top, look), 0.058832, 0.093361)
        check("pollen", span(.nudge, top, look), 0.117867, 0.134648)
        check("pollen released", span(.nudge, top, look) { $0.released = 1 }, 0.198202, 0.226333)
        check("stem", span(.stem, top, look), 0.111578, 0.111578)
        check("pip spent", span(.pip, top, look) { $0.spent = 1 }, 0.048770, 0.048770)
        check("pip left", span(.pip, top, look), 0.25, 0.25)
        check("dark corolla", span(.corolla, top, look), 0.092126, 0.172601)
        check("sync ahead", span(.sync, top, look), 0.101131, 0.115547)
        check("sync reached", span(.sync, top, look) { $0.synced = 1 }, 0.168077, 0.191951)
        check("contact", span(.contact, top, look), 0.235859, 0.235859)
        check("bead at weight 1, future", span(.bead, top, look) { _ in }, 0.149531, 0.217643, past: true)
        check("bead at the floor", span(.bead, top, look) { $0.weight = 0.35 }, 0.063327, 0.091476, past: true)
        func check(_ name: String, _ found: (low: Double, high: Double), _ low: Double, _ high: Double, past: Bool) {
            let other: (low: Double, high: Double) = span(.bead, top, look) { given in
                given.past = 1
                if name.hasSuffix("floor") { given.weight = 0.35 }
            }
            check(name, (min(found.low, other.low), max(found.high, other.high)), low, high)
        }
        let facing: [Sight] = Look.sights(above: 0)
        for (name, share, low, high) in [("newest", 1.0, 0.135649, 0.25), ("oldest", 0.55, 0.074607, 0.1375),
                                         ("low", 0.30, 0.040695, 0.075)] {
            var found: (low: Double, high: Double) = (.infinity, 0)
            for film in [240.0, 360, 480] {
                let one: (low: Double, high: Double) = span(.petal, facing, look) { given in
                    given.share = share
                    given.thickness = film
                }
                found = (min(found.low, one.low), max(found.high, one.high))
            }
            check("petal \(name)", found, low, high)
        }
        let grey: (low: Double, high: Double) = span(.petal, facing, look) { given in
            given.share = 0.30
            given.grey = 1
        }
        #expect(grey.high <= 0.075 + 1e-12, "a grey low petal: \(grey)")
        // Dawn's flower 0 facing the camera, petals 0, 2 … 10 of 12, in 8 bits.
        let wanted: [[Int]] = [[119, 141, 146], [140, 139, 98], [178, 124, 112], [191, 107, 180], [142, 133, 158],
                               [110, 147, 97]]
        for (step, want) in wanted.enumerated() {
            let film: Double = Shading.filmThickness(petal: 2 * step, of: 12, look: look)
            #expect(abs(film - (240 + 20 * (Double(2 * step) + 0.5))) <= 1e-9)
            let c: RGB = Shading.color(class: .petal, normal: Look.camera, toViewer: Look.camera, look: look,
                                       inputs: inputs(0, 0) { $0.thickness = film })
            let found: [Int] = [Int((c.x * 255).rounded()), Int((c.y * 255).rounded()), Int((c.z * 255).rounded())]
            #expect(found == want, "petal \(2 * step): \(found)")
        }
    }

    /// The class luminance order of spec §Surface classes at every normal that faces a view.
    static func expectOrder() throws {
        let look: BloomLook = try look(0)
        let facing: [Sight] = Look.sights(above: 0)
        let tally: Tally = Look.tally(20) { (index: Int, tally: inout Tally) in
            let given: BloomShadeInputs = inputs(index / 4, index % 4)
            var used: BloomShadeInputs = given
            used.use = 1.6
            used.wind = 1.2
            var done: BloomShadeInputs = given
            done.spent = 1
            done.synced = 1
            for sight in facing {
                let gust: Double = lum(.gust, sight, look, given)
                let calm: Double = lum(.calm, sight, look, given)
                tally.add("pairs")
                if abs(gust - calm) < 1e-12 { tally.add("equal") }
                tally.need(gust >= calm - 1e-12, "gust \(gust) below calm \(calm)")
                tally.need(lum(.glyph, sight, look, given) >= gust - 1e-12, "badge below its sector")
                tally.need(lum(.pip, sight, look, given) >= lum(.pip, sight, look, done) - 1e-12,
                           "left pip below spent")
                tally.need(lum(.sync, sight, look, done) >= lum(.sync, sight, look, given) - 1e-12,
                           "reached ring below")
                for film in [240.0, 360, 480] {
                    var old: BloomShadeInputs = given
                    old.thickness = film
                    old.share = 0.55
                    var low: BloomShadeInputs = old
                    low.share = 0.30
                    let ratio: Double = lum(.petal, sight, look, old) / lum(.petal, sight, look, low)
                    tally.need(abs(ratio - 0.55 / 0.30) <= 1e-9, "oldest over low \(ratio)")
                }
            }
            let top: Sight = Sight(normal: Look.up, view: Look.camera)
            let badge: Double = lum(.glyph, top, look, given)
            tally.need(badge >= 2.6473 * lum(.gust, top, look, given) - 1e-4, "badge over its sector")
            tally.need(badge >= 1.502876 * lum(.gust, top, look, used) - 1e-6, "badge over its sector in use")
            tally.need(lum(.gust, top, look, given) > lum(.calm, top, look, given), "gust over calm from above")
            tally.need(lum(.pip, top, look, given) > lum(.pip, top, look, done), "left pip over spent from above")
            tally.need(lum(.sync, top, look, done) > lum(.sync, top, look, given), "reached ring from above")
            tally.need(0.62 * 0.95 >= 2.35 * lum(.sync, top, look, done), "a lit bead over the reached ring")
            let centre: Double = Look.luminance(Look.inners[index / 4])
            var dimmest: BloomShadeInputs = given
            (dimmest.weight, dimmest.share, dimmest.spent) = (0.35, 0.30, 1)
            for surface in BloomSurface.allCases {
                tally.need(lum(surface, top, look, dimmest) > centre, "\(surface) at or below the backdrop centre")
            }
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["pairs"] == 10_300 && tally["equal"] == 220, "\(tally.counts)")
    }

    /// The blend of a petal over what stands behind it, and the backdrops.
    static func expectGlassAndBackdrop() throws {
        let look: BloomLook = try look(0)
        #expect(Shading.opacity(look: look, bloom: 0) == 0.70 && Shading.opacity(look: look, bloom: 1) == 1)
        #expect(abs(Shading.opacity(look: look, bloom: 0.5) - 0.85) <= 1e-12)
        let top: Sight = Sight(normal: Look.up, view: Look.camera)
        let faces: [RGB] = [Look.up, Look.front, Look.camera]
        var low: Double = .infinity
        var high: Double = 0
        for p in 0..<5 {
            for k in 0..<4 {
                let bead: RGB = Shading.color(class: .bead, normal: Look.camera, toViewer: Look.camera, look: look,
                                              inputs: inputs(p, k) { $0.presence = 1 })
                let bed: RGB = Shading.color(class: .bed, normal: top.normal, toViewer: top.view, look: look,
                                             inputs: inputs(p, k))
                for face in faces {
                    for film in [240.0, 360, 480] {
                        for share in [0.55, 0.30, 1] {
                            let petal: RGB = Shading.color(class: .petal, normal: face, toViewer: Look.camera,
                                                           look: look, inputs: inputs(p, k) {
                                                               $0.thickness = film
                                                               $0.share = share
                                                           })
                            let over: RGB = Shading.composite(petal: petal, opacity: 0.70, over: bead)
                            let ground: RGB = Shading.composite(petal: petal, opacity: 0.70, over: bed)
                            #expect(Look.difference(over, petal * 0.70 + bead * 0.30) <= 1e-12)
                            let ratio: Double = Look.luminance(Look.linear(over)) / Look.luminance(Look.linear(ground))
                            low = min(low, ratio)
                            high = max(high, ratio)
                        }
                    }
                }
            }
        }
        #expect(low >= 2, "a present bead behind one petal over the bed: \(low)")
        #expect(abs(low - 2.336513) <= 1e-5 && abs(high - 3.729531) <= 1e-5, "\(low) … \(high)")
        for tier in 0...3 {
            let look: BloomLook = try Self.look(tier)
            for (p, palette) in BloomPalette.allCases.enumerated() {
                for step in 0...20 {
                    let q: Double = Double(step) / 10
                    let shown: RGB = Shading.backdrop(q: q, look: look, palette: palette)
                    let share: Double = pow(min(q, 1), 1.5)
                    let want: RGB = LitShading.encode(Look.mix(Look.inners[p], Look.outer, share))
                    #expect(Look.difference(shown, want) <= 1e-12, "\(palette) at \(q): \(shown)")
                    #expect(Look.linear(shown).max() <= 0.05, "\(palette) at \(q)")
                }
            }
        }
    }

    /// The rosette is 1 at every bead of a whole tick, 0 halfway and inside radius 2.20, and carries the shared weight.
    @Test func rosetteMeetsEveryBead() throws {
        let look: BloomLook = try Self.look(0)
        var beads: Int = 0
        for n in 2...4 {
            for k in 0..<n {
                for t in 0...16 {
                    let at: Vec3 = Model.spoke(k, of: n, radius: Model.tickRadius(t), y: 0)
                    let line: Double = Shading.rosette(x: at.x, z: at.z, flowers: n, tau: Double(t), look: look)
                    #expect(abs(line - 1) <= 1e-9, "\(n) flowers, spoke \(k), tick \(t): \(line)")
                    for tau in [0.0, 2.5, 7, 16] {
                        let want: Double = Look.weight(age: abs(Double(t) - tau), floor: 0.35, opacity: 1)
                        let found: Double = Shading.rosette(x: at.x, z: at.z, flowers: n, tau: tau, look: look)
                        #expect(abs(found - want) <= 1e-9, "tick \(t) at \(tau): \(found) not \(want)")
                    }
                    let half: Vec3 = Model.spoke(k, of: n, radius: Model.tickRadius(t) + 0.20, y: 0)
                    #expect(abs(Shading.rosette(x: half.x, z: half.z, flowers: n, tau: 0, look: look)) <= 1e-9)
                    // Between two spokes the line of tick t lies half a tick farther out (scallop 0.5).
                    let turn: Double = 2 * Double.pi * (Double(k) + 0.5) / Double(n)
                    let far: Double = Model.tickRadius(t) + 0.20
                    let lobe: Double = Shading.rosette(x: far * sin(turn), z: -far * cos(turn), flowers: n,
                                                       tau: Double(t), look: look)
                    #expect(abs(lobe - 1) <= 1e-9, "lobe \(k) of \(n), tick \(t): \(lobe)")
                    beads += 1
                }
                for radius in [0.0, 0.7, 1.6, 2.19] {
                    let inside: Vec3 = Model.spoke(k, of: n, radius: radius, y: 0)
                    #expect(Shading.rosette(x: inside.x, z: inside.z, flowers: n, tau: 0, look: look) == 0, "\(radius)")
                }
            }
        }
        #expect(beads == 9 * 17)
    }

    /// Petals and heads are ordered far to near for every eye; ties go by index; 2P changes in one turn.
    @Test func petalOrderIsExact() {
        @Sendable func distance(_ a: Vec3, _ b: Vec3) -> Double {
            let d: RGB = Look.simd(a) - Look.simd(b)
            return Look.dot(d, d).squareRoot()
        }
        let tally: Tally = Look.tally(10) { (index: Int, tally: inout Tally) in
            let period: Int = index + 3
            let count: Int = 2 + index % 3
            let flower: Int = index % count
            let head: Vec3 = Model.spoke(flower, of: count, radius: 1.60, y: 0.86)
            var centres: [Vec3] = []
            for j in 0..<period {
                let petal: Vec3 = Model.spoke(j, of: period, radius: 0.26, y: 0)
                centres.append(Vec3(head.x + petal.x, 0.86, head.z + petal.z))
            }
            func order(_ eye: Vec3) -> [Int] { Codes.petalOrder(flower: flower, of: count, period: period, eye: eye) }
            for q in 0..<720 {
                let turn: Double = Double.pi * Double(q) / 360
                let eye: Vec3 = Vec3(head.x + 6 * sin(turn), 0.86, head.z - 6 * cos(turn))
                let found: [Int] = order(eye)
                tally.need(found.sorted() == Array(0..<period), "\(period) petals: \(found)")
                for i in found.indices {
                    for j in (i + 1)..<max(found.count, i + 1) {
                        tally.add("pairs")
                        let far: Double = distance(centres[found[i]], eye)
                        let near: Double = distance(centres[found[j]], eye)
                        tally.need(far >= near - 1e-9, "\(period) petals, eye \(q): \(found)")
                    }
                }
            }
            var last: [Int] = []
            var first: [Int] = []
            var changes: Int = 0
            for q in 0..<3_600 {
                let turn: Double = Double.pi * (Double(q) + 0.5) / 1_800
                let found: [Int] = order(Vec3(head.x + 4.25 * sin(turn), 1.9, head.z - 4.25 * cos(turn)))
                if q == 0 { first = found } else if found != last { changes += 1 }
                last = found
            }
            if last != first { changes += 1 }
            tally.need(changes == 2 * period, "\(period) petals: \(changes) changes in one turn")
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["pairs"] == 205_200, "\(tally.counts)")
        for n in 2...4 {
            #expect(Codes.headOrder(flowers: n, eye: Vec3(0, 9, 0)) == Array(0..<n), "an eye above the garden")
            for q in 0..<360 {
                let turn: Double = Double.pi * (Double(q) + 0.25) / 180
                let eye: Vec3 = Vec3(12 * sin(turn), 4, -12 * cos(turn))
                let found: [Int] = Codes.headOrder(flowers: n, eye: eye)
                #expect(found.sorted() == Array(0..<n))
                for i in 1..<n {
                    let far: Double = distance(Model.spoke(found[i - 1], of: n, radius: 1.60, y: 0.86), eye)
                    let near: Double = distance(Model.spoke(found[i], of: n, radius: 1.60, y: 0.86), eye)
                    #expect(far >= near - 1e-9, "\(n) heads, eye \(q): \(found)")
                }
            }
            // An eye straight above a head at the height where rounding is the same for all petals.
            for period in 3...12 {
                let head: Vec3 = Model.spoke(0, of: n, radius: 1.60, y: 0.86)
                let found: [Int] = Codes.petalOrder(flower: 0, of: n, period: period, eye: Vec3(head.x, 1e9, head.z))
                #expect(found == Array(0..<period), "ties of \(period) petals: \(found)")
            }
        }
    }

    // MARK: T-R03G2105-010 — ghosts and births (US2)

    /// Every bead vertex reads its own tick from its distance to the axis: the 200 focus scenes on every row, every
    /// tick of every run on row 3 (the still levels among them) and the 121 ticks and 4 trails of `r03-g21-wide`.
    @Test func beadsDecodeToTheirTick() throws {
        let tally: Tally = Look.walked.beads
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        var ticks: Int = 0
        for run in Look.runs { ticks += run.level.horizon + 1 }
        #expect(Look.runs.count == 200 && tally["scenes"] == 600 + ticks && tally["vertices"] > 0, "\(tally.counts)")
        let level: Level = try Fixtures.wide()
        let truth: BloomSceneTruth = Model.truth(level, level.startGusts)
        let scene: Snapshot = try PhaseGardenSceneCompiler.compile(level, gusts: level.startGusts, tick: 0, tier: 0)
        var wide: Tally = Tally()
        Look.walkBeads(scene, level, truth, level.id, &wide)
        #expect(wide.wrong == 0 && wide["trails"] == 4 && truth.ticks.count == 121,
                "\(wide.wrong) wrong: \(wide.problems)")
    }

    /// Ghost weight, past weight, presence and pulse of the beads.
    @Test func ghostWeightsStayInRange() throws {
        let look: BloomLook = try Self.look(0)
        let table: [(age: Double, want: [Double])] = [
            (0, [0.9025, 1, 1]), (3, [0.622994, 0.671169, 0.719344]), (6, [0.419063, 0.431250, 0.443437]),
            (8, [0.35, 0.35, 0.35]), (40, [0.35, 0.35, 0.35]),
        ]
        for (o, trail) in [0.85, 1, 1.15].enumerated() {
            let variety: BloomVariety = try BloomVariety(petalGlow: 1, ghostTrail: trail, swayPace: 1)
            for row in table {
                let found: Double = Shading.ghostWeight(age: row.age, look: look, variety: variety)
                #expect(abs(found - row.want[o]) <= 1e-6, "age \(row.age), trail \(trail): \(found)")
            }
            var last: Double = 1
            for step in 0...1_200 {
                let age: Double = Double(step) / 10
                let found: Double = Shading.ghostWeight(age: age, look: look, variety: variety)
                let want: Double = Look.weight(age: age, floor: 0.35, opacity: trail)
                #expect(found <= last && found >= 0.35 && abs(found - want) <= 1e-12, "age \(age): \(found)")
                last = found
            }
        }
        let run: Run = try #require(Look.named("pg-061 target"))
        try #require(!run.records.isEmpty)
        let horizon: Int = run.level.horizon
        for a in [0, 4, horizon - 1] {
            for frame in 0..<18 {
                let present: BloomPresent = try #require(Look.present(a, frame: frame, of: 18))
                let states: States = Look.states(run, present, look)
                var sum: Double = 0
                for t in 0...horizon {
                    let place: Vec3 = Model.beadCentre(run.level, 0, tick: t, phase: run.truth.ticks[t].phases[0])
                    let given: BloomShadeInputs = Shading.inputs(kind: .trail, index: 0, code: 0,
                                                                 position: Look.simd(place), states: states, look: look,
                                                                 palette: .meadow, variety: .neutral, beat: 70)
                    let tau: Double = Double(a) + present.share
                    #expect(abs(given.past - min(max(tau - Double(t), 0), 1)) <= 1e-12, "past \(t) at \(tau)")
                    #expect(given.weight.isFinite && given.weight >= 0.35 && given.weight <= 1)
                    if given.past == 0 { #expect(given.pulse == 1, "a bead ahead does not pulse") }
                    sum += given.presence
                }
                #expect(abs(sum - 1) <= 1e-12, "presences at \(a)+\(present.share) sum to \(sum)")
            }
        }
        for beat in [-1, 0, 59, 60, 180, 240, 1_000_003] {
            let b: Double = Double(((beat % 240) + 240) % 240) / 240
            let breath: Double = 1 + 0.05 * sin(2 * Double.pi * b)
            #expect(abs(Shading.breath(look: look, beat: beat, period: 240) - breath) <= 1e-12, "beat \(beat)")
            let wind: Double = 1 + 0.20 * sin(2 * Double.pi * (3.0 / 8 - b))
            #expect(abs(Shading.wind(slot: 3, loop: 8, look: look, beat: beat, period: 240) - wind) <= 1e-12)
            let pulse: Double = 1 + 0.10 * sin(2 * Double.pi * (5.0 / 12 / 0.5 - b))
            let found: Double = Shading.pulse(tick: 5, horizon: 12, past: 0.5, look: look, beat: beat, period: 240)
            #expect(abs(found - pulse) <= 1e-12, "pulse at beat \(beat): \(found)")
        }
    }

    /// Births do not fall with j, lie between the last bloom and the shown tick, and are shared exactly by the petals
    /// that one tick raised.
    @Test func birthsComeFromTheTrail() throws {
        let look: BloomLook = try Self.look(0)
        let runs: [Run] = Look.runs
        let tally: Tally = Look.tally(runs.count) { (index: Int, tally: inout Tally) in
            let run: Run = runs[index]
            tally.need(!run.records.isEmpty, "\(run.label) does not compile")
            for tick in run.records.indices {
                let states: States = Look.states(run, BloomPresent(tick: tick), look)
                let want: BloomExpectedStates = Look.expected(run, tick: tick, share: 0)
                for k in 0..<run.level.flowerCount {
                    let births: [Int] = states.births[k]
                    let label: String = "\(run.label) tick \(tick) flower \(k): \(births)"
                    tally.need(births == want.births[k], label)
                    var since: Int = 0
                    for t in 0...tick where run.truth.ticks[t].bloomed.contains(k) { since = t }
                    let phase: Int = run.truth.ticks[tick].phases[k]
                    for j in 0..<12 {
                        guard j < phase else {
                            tally.need(births[j] == -1, label)
                            continue
                        }
                        tally.add("raised")
                        tally.need(births[j] >= since && births[j] <= tick, label)
                        guard j > 0 else { continue }
                        tally.need(births[j] >= births[j - 1], label)
                        if births[j] == births[j - 1] { tally.add("shared") }
                    }
                    for t in since...tick {
                        let before: Int = t == since ? 0 : run.truth.ticks[t - 1].phases[k]
                        let born: Int = births.filter { $0 == t }.count
                        tally.need(born == run.truth.ticks[t].phases[k] - before, "\(label) at tick \(t)")
                    }
                }
            }
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["raised"] == 17_305 && tally["shared"] == 5_760, "\(tally.counts)")
    }

    /// Counterexample 3: pg-061's target at tick 9 shows six ages on flower 0's ten petals, not ten.
    @Test func agesAreNotIndices() throws {
        let look: BloomLook = try Self.look(0)
        let run: Run = try #require(Look.named("pg-061 target"))
        try #require(run.records.count > 9)
        let states: States = Look.states(run, BloomPresent(tick: 9), look)
        #expect(Array(states.births[0].prefix(10)) == [4, 5, 5, 6, 6, 7, 7, 8, 9, 9], "\(states.births[0])")
        #expect(run.truth.ticks[9].phases[0] == 10)
        let shades: [Double] = Array(states.petalShades[0].prefix(10))
        #expect(Set(shades).count == 6, "\(shades)")
        for (j, born) in [4, 5, 5, 6, 6, 7, 7, 8, 9, 9].enumerated() {
            let want: Double = Look.weight(age: Double(9 - born), floor: 0.55, opacity: 1)
            #expect(abs(shades[j] - want) <= 1e-12, "petal \(j): \(shades[j])")
        }
    }

    // MARK: T-R03G2105-014 — codes and states (US3)

    /// Every coded vertex of 200 scenes on 4 rows carries the code of the piece it lies on.
    @Test func codesDecodeToTheirPiece() throws {
        #expect(Codes.scale == 64)
        let tally: Tally = Look.walked.codes
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["scenes"] == 800 && tally["row 0"] == 1_003_192, "\(tally.counts)")
        // The five still levels at every tick, start and target (SC-R03G2105-003).
        let still: Tally = Look.walked.stillCodes
        var ticks: Int = 0
        for index in Fixtures.pinnedIndices { ticks += 2 * (Fixtures.entries[index].level.horizon + 1) }
        var checked: Int = 0
        for row in 0...3 { checked += still["row \(row)"] }
        print("PROBE codes-every-tick \(still["scenes"]) \(checked) \(still.wrong)")
        #expect(still.wrong == 0 && still["scenes"] == ticks && checked > 0, "\(still.wrong): \(still.problems)")
        #expect(tally["largest 25"] > 0 && tally["largest 26"] == 0, "the curriculum reaches 25: \(tally.counts)")
        #expect(Fixtures.entries.contains { $0.level.linkCount == 0 }, "a level without links")
        #expect(Fixtures.entries.contains { $0.level.stamina.contains(0) }, "a flower without pips")
        // The largest code 29 needs stamina 6, which only the fixture has.
        var fixture: Tally = Tally()
        for level in [try Fixtures.wide(), try Fixtures.locked(), try Fixtures.quad()] {
            let scene: Snapshot = try PhaseGardenSceneCompiler.compile(level, gusts: level.startGusts, tick: 1, tier: 0)
            Look.walkCodes(scene, level, Model.truth(level, level.startGusts), level.id, &fixture)
        }
        #expect(fixture.wrong == 0, "\(fixture.wrong) wrong: \(fixture.problems)")
        #expect(fixture["scenes"] == 3 && fixture["largest 29"] == 1, "\(fixture.counts)")
    }

    /// Every state at every tick of 200 runs equals the rules', and every drawn piece is shaded from it.
    @Test func statesEqualTheRules() throws {
        let look: BloomLook = try Self.look(0)
        let runs: [Run] = Look.runs
        #expect(runs.count == 200)
        let tally: Tally = Look.tally(runs.count) { (index: Int, tally: inout Tally) in
            let run: Run = runs[index]
            tally.need(!run.records.isEmpty, "\(run.label) does not compile")
            let still: Bool = Fixtures.pinnedIndices.contains(index / 2)
            for tick in run.records.indices {
                let states: States = Look.states(run, BloomPresent(tick: tick), look)
                Look.compare(states, Look.expected(run, tick: tick, share: 0), run, "\(run.label) tick \(tick)", &tally)
                tally.add("ticks")
                if still || tick == run.truth.focus {
                    Look.shade(run, BloomPresent(tick: tick), beat: 37 + tick, look, &tally)
                }
                guard tick == run.truth.focus else { continue }
                let side: String = index % 2 == 0 ? "start" : "target"
                tally.add(side + " slots", run.level.loop)
                tally.add(side + " gusts", states.slotFlowers.filter { $0 > 0 }.count)
                tally.add(side + " petals", run.level.periods.reduce(0, +))
                tally.add(side + " open", states.corollas.filter { $0 == 1 }.count)
                tally.add(side + " lit", states.lights.filter { $0 == 1 }.count)
                tally.add(side + " links", run.level.linkCount)
                tally.add(side + " released", run.level.linkFrom.filter { states.released[$0] == 1 }.count)
                tally.add(side + " pips", run.level.stamina.reduce(0, +))
                tally.add(side + " grey", states.greys.filter { $0 == 1 }.count)
                for k in 0..<4 {
                    tally.add(side + " raised", states.petalShares[k].filter { $0 == 1 }.count)
                    tally.add(side + " spent", states.spent[k].filter { $0 == 1 }.count)
                }
            }
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        let want: [String: Int] = [
            "start slots": 540, "start gusts": 392, "start petals": 2_255, "start raised": 771, "start open": 126,
            "start lit": 0, "start links": 91, "start released": 35, "start pips": 139, "start spent": 139,
            "start grey": 96, "target slots": 540, "target gusts": 485, "target petals": 2_255, "target raised": 0,
            "target open": 280, "target lit": 280, "target links": 91, "target released": 91, "target pips": 139,
            "target spent": 139, "target grey": 0,
        ]
        for (name, value) in want { #expect(tally[name] == value, "\(name): \(tally[name]) not \(value)") }
        // The fixtures; the two certified impossible ones follow the physical verdict.
        for level in try Fixtures.all() {
            let run: Run = Look.run(level, level.startGusts, label: level.id)
            var one: Tally = Tally()
            one.need(!run.records.isEmpty, "\(level.id) does not compile")
            for tick in run.records.indices {
                let states: States = Look.states(run, BloomPresent(tick: tick), look)
                Look.compare(states, Look.expected(run, tick: tick, share: 0), run, "\(level.id) tick \(tick)", &one)
            }
            #expect(one.wrong == 0, "\(one.wrong) wrong: \(one.problems)")
        }
        let wilt: Level = try Fixtures.cxWilt()
        let lost: Run = Look.run(wilt, wilt.startGusts, label: wilt.id)
        #expect(lost.truth.physical == .wilted(tick: 1, flower: 1) && lost.truth.judgement == "impossible")
        try #require(lost.records.count > 1)
        let grey: States = Look.states(lost, BloomPresent(tick: 1), look)
        #expect(grey.verdict == 2 && grey.greys == [0, 1, 0, 0])
        #expect(Look.states(lost, BloomPresent(tick: 0), look).greys == [0, 0, 0, 0])
        let late: Level = try Fixtures.cxLate()
        let never: Run = Look.run(late, late.startGusts, label: late.id)
        #expect(never.truth.physical == .unsynced)
        for tick in never.records.indices {
            let states: States = Look.states(never, BloomPresent(tick: tick), look)
            #expect(states.verdict == 0 && states.lights == [0, 0, 0, 0] && states.greys == [0, 0, 0, 0])
        }
    }

    /// Counterexample 2: a common bloom in a lost run stays dark (pg-005's start and 7 of 411 witness loops).
    @Test func lostGardenStaysDark() throws {
        let look: BloomLook = try Self.look(0)
        let run: Run = try #require(Look.named("pg-005 start"))
        try #require(run.records.count > 4)
        #expect(run.gusts.values == [1, 2, 0] && run.truth.physical == .wilted(tick: 2, flower: 0))
        let n: Int = run.level.flowerCount
        let states: States = Look.states(run, BloomPresent(tick: 4), look)
        #expect(states.corollas.filter { $0 == 1 }.count == n, "every flower opens at tick 4")
        #expect(states.lights == [0, 0, 0, 0] && states.verdict == 2 && states.greys[0] == 1 && states.held == 0)
        for frame in 0...18 {
            let present: BloomPresent = try #require(Look.present(3, frame: frame, of: 18))
            #expect(Look.states(run, present, look).lights == [0, 0, 0, 0], "frame \(frame)")
        }
        for kind in [BloomDrawKind.corolla, .petals] {
            for k in 0..<n {
                let given: BloomShadeInputs = Shading.inputs(kind: kind, index: k, code: kind == .corolla ? 2 : 8,
                                                             position: .zero, states: states, look: look,
                                                             palette: .dawn, variety: .neutral, beat: 60)
                #expect(given.bloom == 0, "\(kind) \(k)")
            }
        }
        var loops: [(run: Int, level: Level, gusts: GustLoop, start: Bool)] = []
        for (index, walk) in Fixtures.witnesses.enumerated() {
            for (step, gusts) in walk.enumerated() {
                loops.append((index, Fixtures.entries[index].level, gusts, step == 0))
            }
        }
        #expect(loops.count == 411)
        let jobs: [(run: Int, level: Level, gusts: GustLoop, start: Bool)] = loops
        let tally: Tally = Look.tally(jobs.count) { (index: Int, tally: inout Tally) in
            let job: (run: Int, level: Level, gusts: GustLoop, start: Bool) = jobs[index]
            let truth: BloomSceneTruth = Model.truth(job.level, job.gusts)
            if case .synced = truth.physical { return }
            var common: [Int] = []
            for tick in truth.ticks where tick.bloomed.count == job.level.flowerCount { common.append(tick.tick) }
            guard !common.isEmpty else { return }
            tally.add("lost")
            if job.start { tally.add("starts") }
            let lost: Run = Look.run(job.level, job.gusts, label: job.level.id)
            tally.need(!lost.records.isEmpty, "\(job.level.id) does not compile")
            for tick in lost.records.indices {
                let states: States = Look.states(lost, BloomPresent(tick: tick), look)
                tally.need(states.lights == [0, 0, 0, 0], "\(job.level.id) \(job.gusts.values) tick \(tick) is lit")
            }
        }
        #expect(tally.wrong == 0, "\(tally.problems)")
        #expect(tally["lost"] == 7 && tally["starts"] == 2, "\(tally.counts)")
    }

    /// A part whose vertices do not add up is refused by name; without codes nothing emits and nothing moves.
    @Test func uncodedPartsAreDark() throws {
        let look: BloomLook = try Self.look(0)
        let run: Run = try #require(Look.named("pg-061 target"))
        let focus: Int = run.truth.focus
        let scene: Snapshot = try PhaseGardenSceneCompiler.compile(run.level, gusts: run.gusts, tick: focus, tier: 0)
        var refused: Set<String> = []
        for part in scene.parts {
            let broken: BloomScenePart = BloomScenePart(kind: part.kind, index: part.index,
                                                        mesh: Self.droppingLastVertex(part.mesh), records: part.records,
                                                        role: part.role)
            let name: String = "\(part.kind.rawValue) \(part.index)"
            let runs: BloomLookError? = Self.refusal {
                _ = try Codes.runs(broken, snapshot: scene, level: run.level)
            }
            let coded: BloomLookError? = Self.refusal {
                _ = try Codes.coded(broken, snapshot: scene, level: run.level)
            }
            let plain: Bool = part.kind == .ground || part.kind == .trail
            let want: BloomLookError? = plain ? nil : .codes(part: name)
            #expect(runs == want && coded == want, "\(name): \(String(describing: runs))")
            #expect(want == nil || runs?.reasonCode == "r3-g21.look")
            if want != nil { refused.insert(part.kind.rawValue) }
        }
        #expect(refused == ["loop", "pollen", "flower", "cursor", "verdict"], "\(refused)")
        // The brightest frame: every flower lit, and a step in which pips, rings and pointer move.
        let mid: BloomPresent = try #require(Look.present(focus - 1, frame: 15, of: 18))
        let sights: [Sight] = Look.sights(above: 0)
        let dark: [BloomDrawKind: BloomSurface] = [.ground: .bed, .loop: .calm, .pollen: .arc, .plant: .stem,
                                                   .corolla: .corolla, .petals: .petal, .cursor: .frosted,
                                                   .verdict: .sync]
        for present in [BloomPresent(tick: focus), mid] {
            let states: States = Look.states(run, present, look)
            #expect(states.lights[0] > 0)
            for (kind, surface) in dark {
                for code in [0, 1, 2, 8, 16, 24] {
                    let found: BloomSurface = Shading.surface(kind: kind, code: code, states: states, coded: false)
                    #expect(found == surface, "\(kind) code \(code) uncoded: \(found)")
                    let place: RGB = RGB(1.7, 0.95, -0.4)
                    let given: BloomShadeInputs = Shading.inputs(kind: kind, index: 0, code: code, position: place,
                                                                 states: states, look: look, palette: .amber,
                                                                 variety: .neutral, beat: 60, coded: false)
                    if kind == .loop { #expect(given.use == 1, "uncoded calm has use 1") }
                    var highest: Double = 0
                    for sight in sights { highest = max(highest, Self.lum(found, sight, look, given)) }
                    #expect(highest <= 0.25 + 1e-12, "\(kind) code \(code) uncoded glows: \(highest)")
                    let moved: (position: RGB, normal: RGB) = Shading.moved(
                        kind: kind, index: 0, code: code, position: place, normal: Look.up, states: states,
                        coded: false)
                    #expect(moved.position == place && moved.normal == Look.up, "\(kind) code \(code) moves uncoded")
                }
            }
        }
    }

    // MARK: T-R03G2105-018 — motion and glow ranges (US4)

    /// Forward frame i and backward frame N − i of every step of the 100 target runs give the same bits; frames 0 and N
    /// rest; ticks that are not adjacent have no blend.
    @Test func stepIsReversible() throws {
        let look: BloomLook = try Self.look(0)
        let runs: [Run] = Look.targets
        #expect(runs.count == 100)
        let tally: Tally = Look.tally(runs.count) { (index: Int, tally: inout Tally) in
            let run: Run = runs[index]
            tally.need(!run.records.isEmpty, "\(run.label) does not compile")
            let stored: Int = look.stepLength(variety: BloomVariety(entry: run.entry))
            for a in run.records.indices.dropLast() {
                tally.add("steps")
                for length in 16...20 {
                    for frame in 0...length {
                        let label: String = "\(run.label) \(a) frame \(frame) of \(length)"
                        guard let up = TickBlend(from: a, to: a + 1, frame: frame, length: length),
                              let down = TickBlend(from: a + 1, to: a, frame: length - frame, length: length) else {
                            tally.need(false, "\(label) has no blend")
                            continue
                        }
                        let present: BloomPresent = BloomPresent(blend: up)
                        let back: BloomPresent = BloomPresent(blend: down)
                        if length == stored { tally.add("stored pairs") }
                        tally.need(present == back && present.tau == back.tau, "\(label) \(present) \(back)")
                        if frame == 0 || frame == length {
                            let rest: BloomPresent = BloomPresent(tick: frame == 0 ? a : a + 1)
                            tally.need(present == rest && present.share == 0, "\(label) does not rest: \(present)")
                            continue
                        }
                        tally.need(present.tick == a && present.share > 0 && present.share < 1, label)
                        let states: States = Look.states(run, present, look)
                        tally.need(states == Look.states(run, back, look), "\(label) differs backward")
                        if length == stored {
                            Look.compare(states, Look.expected(run, tick: a, share: up.progress), run, label, &tally)
                        }
                    }
                }
                if let mid = Look.present(a, frame: 11, of: 18) { Look.shade(run, mid, beat: 20 + a, look, &tally) }
            }
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["steps"] == 748 && tally["stored pairs"] == 14_235, "\(tally.counts)")
        for (from, to) in [(3, 5), (3, 3), (5, 3), (0, Int.max)] {
            #expect(TickBlend(from: from, to: to, frame: 1, length: 18) == nil, "\(from) to \(to)")
        }
        let run: Run = try #require(runs.first)
        try #require(run.records.count > 2)
        #expect(Codes.joins(run.records[0], run.records[1]))
        #expect(!Codes.joins(run.records[1], run.records[0]) && !Codes.joins(run.records[0], run.records[2])
                && !Codes.joins(run.records[0], run.records[0]))
        let other: Run = try #require(Look.runs.first)
        #expect(!Codes.joins(run.records[0], other.records[1]), "another loop")
        let coarse: Snapshot = try PhaseGardenSceneCompiler.compile(run.level, gusts: run.gusts, tick: 1, tier: 2)
        #expect(!Codes.joins(run.records[0], coarse), "another tier")
    }

    /// Every blooming flower raises all its petals before its corolla opens, and each share runs one way on both sides
    /// of the hold; a flower that blooms in two ticks running closes and opens again without light.
    @Test func ringFillsBeforeItOpens() throws {
        let look: BloomLook = try Self.look(0)
        let runs: [Run] = Look.targets
        // The share of frame 10 of 18 as the hold: the growth is exactly 1 and the opening exactly 0 there.
        let full: BloomPresent = try #require(Look.present(0, frame: 10, of: 18))
        var fields: BloomLookModel.Fields = try BloomLookModel.Fields(tier: 0)
        fields.numbers["bloomHold"] = full.share
        let exact: BloomLook = try fields.make()
        #expect(full.growth(hold: full.share) == 1 && full.opening(hold: full.share) == 0)
        let tally: Tally = Look.tally(runs.count) { (index: Int, tally: inout Tally) in
            let run: Run = runs[index]
            for a in run.records.indices.dropLast() {
                let blooming: [Int] = run.truth.ticks[a + 1].bloomed
                guard !blooming.isEmpty, let held = Look.present(a, frame: 10, of: 18) else { continue }
                let filled: States = Look.states(run, held, exact)
                for k in blooming {
                    let period: Int = run.level.periods[k]
                    tally.add("blooms")
                    tally.add("low petals", period - run.truth.ticks[a].phases[k])
                    tally.need(filled.petalShares[k].prefix(period).allSatisfy { $0 == 1 } && filled.corollas[k] == 0
                               && filled.lights[k] == 0, "\(run.label) \(a) flower \(k) at the hold")
                }
                var last: States = Look.states(run, BloomPresent(tick: a), look)
                for frame in 1..<18 {
                    guard let present = Look.present(a, frame: frame, of: 18) else { continue }
                    let states: States = Look.states(run, present, look)
                    for k in blooming {
                        let label: String = "\(run.label) \(a) flower \(k) frame \(frame)"
                        let before: Bool = present.share <= 0.6
                        for j in 0..<run.level.periods[k] {
                            let rise: Double = states.petalShares[k][j] - last.petalShares[k][j]
                            if before { tally.need(rise >= 0, "\(label) petal \(j) sinks before the hold") }
                            if last.present.share > 0.6 { tally.need(rise <= 0, "\(label) petal \(j) rises") }
                        }
                        if before { tally.need(states.corollas[k] == 0, "\(label) opens too early") }
                        if !before { tally.need(states.corollas[k] > last.corollas[k], "\(label) does not open") }
                    }
                    last = states
                }
            }
        }
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["blooms"] == 419 && tally["low petals"] == 669, "\(tally.counts)")
        try Self.expectTwoBloomsRunning(look)
    }

    /// The hand-built pair: flower 0 blooms alone at ticks 2 and 3. It occurs in no run.
    static func expectTwoBloomsRunning(_ look: BloomLook) throws {
        let run: Run = try #require(Look.named("pg-001 target"))
        try #require(run.records.count > 3)
        let n: Int = run.level.flowerCount
        func scene(_ tick: Int) -> Snapshot {
            var trails: [BloomTrailRecord] = []
            var flowers: [BloomFlowerRecord] = []
            for k in 0..<n {
                var phases: [Int] = [Int](repeating: 0, count: run.level.horizon + 1)
                phases[1] = k == 0 ? 1 : 0
                var blooms: [Character] = [Character](repeating: ".", count: run.level.horizon + 1)
                if k == 0 { (blooms[2], blooms[3]) = ("l", "l") }
                trails.append(BloomTrailRecord(flower: k, phases: phases, blooms: blooms))
                flowers.append(BloomFlowerRecord(flower: k, phase: 0, lone: 0, stamina: run.level.stamina[k],
                                                 bloom: k == 0 ? "l" : nil))
            }
            return Look.stripped(run.records[tick], trails: trails, flowers: flowers)
        }
        let lower: Snapshot = scene(2)
        let upper: Snapshot = scene(3)
        var closed: Bool = false
        for frame in 1..<18 {
            let present: BloomPresent = try #require(Look.present(2, frame: frame, of: 18))
            let states: States = States(lower: lower, upper: upper, level: run.level, present: present, look: look)
            let grown: Double = min(present.share / 0.6, 1)
            let opened: Double = max((present.share - 0.6) / 0.4, 0)
            #expect(abs(states.corollas[0] - max(1 - grown, opened)) <= 1e-12, "frame \(frame): \(states.corollas)")
            #expect(abs(states.released[0] - states.corollas[0]) <= 1e-12 && states.lights == [0, 0, 0, 0])
            #expect(states.corollas[1] == 0)
            for j in 0..<run.level.periods[0] {
                #expect(abs(states.petalShares[0][j] - grown * (1 - opened)) <= 1e-12 && states.births[0][j] == 3)
            }
            if states.corollas[0] < 0.1 { closed = true }
        }
        #expect(closed, "the corolla closes between the two blooms")
    }

    /// Counterexample 1: pg-042's flower 0 stands at 7 of 9 petals at tick 6 and never sinks before its ring is full.
    @Test func bloomNeverShrinksFirst() throws {
        let look: BloomLook = try Self.look(0)
        let run: Run = try #require(Look.named("pg-042 target"))
        try #require(run.records.count > 7)
        #expect(run.gusts.values == [2, 2, 2, 1, 2] && run.level.periods[0] == 9)
        #expect(run.truth.ticks[6].phases[0] == 7 && run.truth.ticks[7].phases[0] == 0)
        #expect(run.truth.ticks[7].bloomed.contains(0))
        for frame in 0..<18 {
            let present: BloomPresent = try #require(Look.present(6, frame: frame, of: 18))
            let states: States = Look.states(run, present, look)
            let shares: [Double] = Array(states.petalShares[0].prefix(9))
            if present.share <= 0.6 {
                #expect(shares.prefix(7).allSatisfy { $0 == 1 }, "frame \(frame): \(shares)")
                #expect(states.corollas[0] == 0 && states.lights[0] == 0, "frame \(frame)")
            }
            if frame == 9 {
                #expect(abs(present.share - 0.5) <= 1e-12 && abs(shares[8] - 0.833333) <= 1e-6, "\(shares)")
                #expect(present.opening(hold: 0.6) == 0)
            }
            if frame == 15 {
                #expect(abs(present.share - 0.933013) <= 1e-6 && present.growth(hold: 0.6) == 1)
                #expect(abs(present.opening(hold: 0.6) - 0.832532) <= 1e-6)
                #expect(abs(states.corollas[0] - 0.832532) <= 1e-6 && abs(shares[0] - 0.167468) <= 1e-6)
            }
        }
        // The first frame with a full head for N = 16 … 20.
        for (index, want) in [10, 10, 11, 11, 12].enumerated() {
            let length: Int = 16 + index
            var first: Int = 0
            while first < length, try #require(Look.present(6, frame: first, of: length)).growth(hold: 0.6) < 1 {
                first += 1
            }
            #expect(first == want, "N \(length): full at frame \(first)")
        }
    }

    /// At the end of every step of the 100 target runs the moved vertices of the lower mesh lie on the upper one.
    @Test func stepEndsOnTheUpperMesh() {
        let tally: Tally = Look.walked.steps
        #expect(tally.wrong == 0, "\(tally.wrong) wrong: \(tally.problems)")
        #expect(tally["steps"] == 748 && tally["wraps"] > 0 && tally["corollas"] == 419, "\(tally.counts)")
    }

    /// One camera for every tick of a level.
    @Test func cameraIsConstantOverTicks() {
        for run in Look.runs {
            guard let first = run.records.first else {
                Issue.record("\(run.label) does not compile")
                continue
            }
            let camera: OrbitCamera = PhaseGardenSceneCompiler.camera(first)
            for scene in run.records {
                #expect(PhaseGardenSceneCompiler.camera(scene) == camera, "\(run.label) tick \(scene.tick)")
            }
        }
        for index in 0..<(Look.runs.count / 2) {
            let start: Snapshot? = Look.runs[2 * index].records.first
            let target: Snapshot? = Look.runs[2 * index + 1].records.first
            #expect(start.map(PhaseGardenSceneCompiler.camera) == target.map(PhaseGardenSceneCompiler.camera))
        }
    }

    /// The glowing classes at rest over 5 palettes, the variety ranges and a beat period; every other class stays at
    /// or below its cap (`classOrderAndCaps`).
    @Test func glowRangesAtRest() throws {
        let run: Run = try #require(Look.named("pg-021 target"))
        let focus: Int = run.truth.focus
        try #require(run.records.count > focus + run.level.hold)
        #expect(run.level.hold > 0)
        let facing: [Sight] = Look.sights(above: 0)
        let edge: [Sight] = Look.sights(above: 0.2)
        for tier in 0...2 {
            let look: BloomLook = try Self.look(tier)
            let states: States = Look.states(run, BloomPresent(tick: focus), look)
            let held: States = Look.states(run, BloomPresent(tick: focus + run.level.hold), look)
            let bead: RGB = Look.simd(Model.beadCentre(run.level, 0, tick: focus,
                                                       phase: run.truth.ticks[focus].phases[0]))
            #expect(states.lights[0] == 1 && held.held == 1)
            var ranges: [String: SIMD2<Double>] = [:]
            func note(_ name: String, _ c: RGB) {
                let value: Double = Look.luminance(LitShading.fitted(c))
                let old: SIMD2<Double> = ranges[name] ?? SIMD2(.infinity, -.infinity)
                ranges[name] = SIMD2(min(old.x, value), max(old.y, value))
            }
            for (p, palette) in BloomPalette.allCases.enumerated() {
                for glow in [0.8, 1.2] {
                    for trail in [0.85, 1.15] {
                        for pace in [0.9, 1.1] {
                            let variety: BloomVariety = try BloomVariety(petalGlow: glow, ghostTrail: trail,
                                                                         swayPace: pace)
                            let period: Int = look.beatPeriod(variety: variety)
                            func given(_ kind: BloomDrawKind, _ k: Int, _ code: Int, _ at: RGB, _ s: States,
                                       _ beat: Int) -> BloomShadeInputs {
                                Shading.inputs(kind: kind, index: k, code: code, position: at, states: s, look: look,
                                               palette: palette, variety: variety, beat: beat)
                            }
                            // The beat enters through the breath alone: the whole period is read, its ends are shaded.
                            var low: Int = 0
                            var high: Int = 0
                            for beat in 0..<period {
                                let breath: Double = Shading.breath(look: look, beat: beat, period: period)
                                #expect(breath >= 0.95 - 1e-12 && breath <= 1.05 + 1e-12)
                                if breath < Shading.breath(look: look, beat: low, period: period) { low = beat }
                                if breath > Shading.breath(look: look, beat: high, period: period) { high = beat }
                            }
                            for beat in [low, high] {
                                for k in 0..<run.level.flowerCount {
                                    let petal: BloomShadeInputs = given(.petals, k, 8, .zero, states, beat)
                                    let ring: BloomShadeInputs = given(.corolla, k, 2, .zero, states, beat)
                                    let light: BloomShadeInputs = given(.trail, k, 0, bead, states, beat)
                                    #expect(light.presence == 1 && light.past == 0 && light.pulse == 1)
                                    for sight in p == 0 ? facing : edge {
                                        for (name, surface, inputs) in [("petal", BloomSurface.petal, petal),
                                                                        ("corolla", .corolla, ring),
                                                                        ("bead", .bead, light)] {
                                            let c: RGB = Shading.linear(class: surface, normal: sight.normal,
                                                                        toViewer: sight.view, look: look,
                                                                        inputs: inputs)
                                            note(name, c)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                let ring: BloomShadeInputs = Shading.inputs(kind: .verdict, index: 0, code: 1, position: .zero,
                                                            states: held, look: look, palette: palette,
                                                            variety: .neutral, beat: 0)
                for sight in edge {
                    note("hold", Shading.linear(class: .hold, normal: sight.normal, toViewer: sight.view, look: look,
                                                inputs: ring))
                }
            }
            for (name, range) in ranges {
                #expect(range.x >= 0.55 && range.y <= 0.96, "tier \(tier) \(name): \(range)")
            }
            for name in ["petal", "corolla"] {
                let range: SIMD2<Double> = ranges[name] ?? .zero
                #expect(abs(range.x - 0.5624) <= 1e-4 && abs(range.y - 0.9324) <= 1e-4, "\(name): \(range)")
            }
            let bright: SIMD2<Double> = ranges["bead"] ?? .zero
            #expect(bright.x >= 0.7278 && bright.y <= 0.9011, "bead \(bright)")
            let hold: SIMD2<Double> = ranges["hold"] ?? .zero
            #expect(abs(hold.x - 0.751733) <= 1e-5 && abs(hold.y - 0.91) <= 1e-5, "hold ring \(hold)")
        }
    }

    // MARK: T-R03G2105-022 — table, refusals, play (US5)

    /// Four tiers with the documented values; equal light, palettes and motion; no film, pulse or glow on tier 3.
    @Test func lookTableIsComplete() throws {
        let table: BloomLookTable = .standard
        #expect(table.looks.count == 4)
        let light: LitLight = try Look.sharedLight()
        for tier in 0...3 {
            let look: BloomLook = try Self.look(tier)
            #expect(look == table.looks[tier] && look.tier == tier && look.light == light)
            for field in Look.numberFields() {
                let value: Double = look[keyPath: field.path]
                #expect(value == field.values[tier] && field.range.contains(value),
                        "tier \(tier) \(field.name): \(value)")
            }
            #expect(look.beatPeriod == 240 && look.transitionFrames == 18)
            let fields: BloomLookModel.Fields = try BloomLookModel.Fields(tier: tier)
            #expect(look.glow == fields.glow && look.backdrops == fields.backdrops && look.palettes.count == 5)
            let made: BloomLook = try fields.make()
            #expect(made.light == look.light && made.glow == look.glow, "the documented look is accepted")
            for (p, palette) in BloomPalette.allCases.enumerated() {
                #expect(palette.rawValue == Look.paletteNames[p] && BloomPalette(name: palette.rawValue) == palette)
                #expect(look.palettes[p].stops == Look.stops[p], "\(palette)")
                #expect(look.backdrop(palette) == fields.backdrops[p])
                let colours: [RGB] = look.colours(palette)
                #expect(colours.count == 5)
                for (found, want) in zip(colours, Look.colours(p)) { #expect(Look.difference(found, want) <= 1e-12) }
            }
            guard tier < 3 else { continue }
            let plain: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
            let calmed: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
            #expect(plain.passes.count == 1 && plain.passes.first?.params["intensity"] == [Look.glowIntensities[tier]])
            #expect(calmed.passes.count == 2 && calmed.passes.last?.type == "flashLimit")
            #expect(calmed.passes.first?.params["intensity"] == [Look.glowIntensities[tier] * 0.5])
            #expect(abs((look.glow?.softStart ?? 0) - 0.275) <= 1e-12)
        }
        let last: BloomLook = try Self.look(3)
        #expect(last.filmShare == 0 && last.pulseAmplitude == 0 && last.glow == nil)
        #expect(last.glowGraph(reduceFlashing: false) == nil && last.glowGraph(reduceFlashing: true) == nil)
        #expect(BloomPalette(name: "") == .nightbloom && BloomPalette(name: "Dawn") == .nightbloom)
        let colours: [RGB] = [Shading.frosted, Shading.steel, Shading.slate, Shading.red, Shading.pebble, Shading.sap,
                              Shading.ash]
        #expect(colours == [Look.frosted, Look.steel, Look.slate, Look.red, Look.pebble, Look.sap, Look.ash])
        let scalars: [Double] = [Shading.lampAlbedo, Shading.cap, Shading.bedCap, Shading.rimPower,
                                 Shading.rimIntensity, Shading.filmEdgePower, Shading.glowThreshold]
        let wanted: [Double] = [0.30, 0.25, 0.07, 2.5, 0.35, 0, 0.55]
        #expect(scalars == wanted)
        #expect(Shading.constants == colours.map { LookConstant.color($0) } + wanted.map { LookConstant.scalar($0) })
        let layout: [(Double, Double)] = [
            (Shading.tickOrigin, 2.40), (Shading.tickPitch, 0.40), (Shading.headRadius, 1.60), (Shading.headY, 0.86),
            (Shading.petalRaised, 0.12), (Shading.petalFlat, 0.04), (Shading.pipBase, 0.10), (Shading.pipRaised, 0.10),
            (Shading.pipFlat, 0.04), (Shading.petalCentre, 0.26), (Shading.pointerReach, 1.00),
        ]
        for (found, want) in layout { #expect(abs(found - want) <= 1e-12, "\(found) not \(want)") }
    }

    /// Six lines, each ended by one LF, with 2, 29, 179, 179, 179 and 175 fields in the documented order.
    @Test func encodedFieldCounts() throws {
        let table: BloomLookTable = .standard
        let lines: [String] = table.lines()
        try #require(lines.count == 6)
        var counts: [Int] = []
        for line in lines {
            #expect(line.hasSuffix("\n") && line.filter { $0 == "\n" }.count == 1)
            counts.append(line.split(separator: " ").count)
        }
        #expect(counts == [2, 29, 179, 179, 179, 175], "\(counts)")
        #expect(lines[0] == "pg-look 1\n" && lines[1] == LookEncoding.constantsLine(Shading.constants))
        #expect(table.encoded() == lines.joined())
        for tier in 0...3 {
            let fields: BloomLookModel.Fields = try BloomLookModel.Fields(tier: tier)
            var want: [String] = [String(tier)] + (try Look.sharedLight()).encodingFields
            for field in Look.numberFields() {
                if field.name == "bloomHold" { want += ["240", "18"] }
                want.append(LookEncoding.number(field.values[tier]))
            }
            for stops in Look.stops { for stop in stops { want.append(LookEncoding.vector(stop)) } }
            for backdrop in fields.backdrops { want += backdrop.encodingFields }
            want += GlowSetting.encodingFields(fields.glow)
            #expect(lines[2 + tier] == LookEncoding.line(want), "tier \(tier): \(lines[2 + tier])")
        }
        #expect(table.digest.count == 64 && table.digest == LookEncoding.digest(lines))
        print("PROBE pg-look-digest \(table.digest)")
        print("PROBE pg-look-digest-model \(Self.modelLookDigest)")
    }

    /// The 14 refused looks, each naming its field, in the refusal order, and the refused variety values.
    @Test func refusalsNameTheirField() throws {
        typealias Fields = BloomLookModel.Fields
        let good: Fields = try Fields(tier: 0)
        #expect(good.refusal() == nil)
        func with(_ values: [String: Double], _ set: (inout Fields) -> Void = { _ in }) -> Fields {
            var fields: Fields = good
            for (name, value) in values { fields.numbers[name] = value }
            set(&fields)
            return fields
        }
        #expect(with([:], { $0.tier = 4 }).refusal() == .tier(4))
        #expect(with(["bedAlbedo": 2], { $0.tier = -1 }).refusal() == .tier(-1), "the tier comes first")
        #expect(Self.isRange(with(["filmIndex": .nan, "bedAlbedo": 2]).refusal(), "filmIndex", .nan))
        let single: [(String, Double)] = [
            ("bedAlbedo", 1.1), ("lineSharp", 0.5), ("petalFloor", 0.05), ("filmMin", 480), ("budShade", 0.55),
            ("ghostFloor", 0.85), ("bloomHold", 0.39), ("presentLevel", 1.6),
        ]
        for (name, value) in single {
            let error: BloomLookError? = with([name: value]).refusal()
            #expect(Self.isRange(error, name, value), "\(name) \(value): \(String(describing: error))")
            #expect(error?.reasonCode == "r3-g21.look")
        }
        for beat in [59, 721] {
            #expect(Self.isRange(with([:], { $0.beatPeriod = beat }).refusal(), "beatPeriod", Double(beat)))
        }
        for frames in [-1, 1, 15, 61] {
            let error: BloomLookError? = with([:], { $0.transitionFrames = frames }).refusal()
            #expect(Self.isRange(error, "transitionFrames", Double(frames)), "\(frames)")
        }
        for frames in [0, 16, 60] { #expect(with([:], { $0.transitionFrames = frames }).refusal() == nil) }
        let bright: RadialGradient = try RadialGradient(inner: RGB(0.01, 0.051, 0.01), outer: Look.outer, radius: 1,
                                                        falloff: 1.5)
        let lit: Fields = with([:]) { $0.backdrops[1] = bright }
        #expect(Self.isRange(lit.refusal(), "backdrop.meadow.inner.g", 0.051), "\(String(describing: lit.refusal()))")
        let early: GlowSetting = try GlowSetting(threshold: 0.4, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                                                 softStartAbove: 0)
        let hazy: Fields = with([:]) { $0.glow = early }
        #expect(Self.isRange(hazy.refusal(), "glow.softStart", 0.2), "\(String(describing: hazy.refusal()))")
        let short: Fields = with([:]) { $0.palettes.removeLast() }
        #expect(short.refusal() != nil, "four palettes")
        // Every number: just outside its range, and not finite.
        for field in Look.numberFields() {
            for value in [field.range.lowerBound - 0.01, field.range.upperBound + 0.01, .nan, .infinity] {
                #expect(Self.isRange(with([field.name: value]).refusal(), field.name, value), "\(field.name) \(value)")
            }
        }
        // Of two neighbours of the table outside their range, the upper one is named.
        let order: [BloomLookModel.NumberField] = Look.numberFields()
        for (first, second) in zip(order, order.dropFirst()) {
            let (one, two): (Double, Double) = (first.range.upperBound + 0.01, second.range.upperBound + 0.01)
            let error: BloomLookError? = with([first.name: one, second.name: two]).refusal()
            #expect(Self.isRange(error, first.name, one), "\(first.name) before \(second.name)")
        }
        let slow: Fields = with(["rhythmAmplitude": 0.11]) { $0.beatPeriod = 59 }
        #expect(Self.isRange(slow.refusal(), "rhythmAmplitude", 0.11))
        // The order: table order, then transitionFrames, the two pairs, the backdrops and the glow.
        let all: Fields = with(["filmMin": 480, "budShade": 0.55]) {
            $0.transitionFrames = 15
            $0.beatPeriod = 59
            $0.numbers["bloomHold"] = 0.39
            $0.backdrops[0] = bright
            $0.glow = early
        }
        var step: Fields = all
        #expect(Self.isRange(step.refusal(), "beatPeriod", 59))
        step.beatPeriod = 240
        #expect(Self.isRange(step.refusal(), "bloomHold", 0.39))
        step.numbers["bloomHold"] = 0.6
        #expect(Self.isRange(step.refusal(), "transitionFrames", 15))
        step.transitionFrames = 18
        #expect(Self.isRange(step.refusal(), "filmMin", 480))
        step.numbers["filmMin"] = 240
        #expect(Self.isRange(step.refusal(), "budShade", 0.55))
        step.numbers["budShade"] = 0.30
        #expect(Self.isRange(step.refusal(), "backdrop.dawn.inner.g", 0.051))
        step.backdrops = good.backdrops
        #expect(Self.isRange(step.refusal(), "glow.softStart", 0.2))
        // Pulse plus rhythm above 0.4 cannot fire: both field maxima together are the limit.
        #expect(with(["pulseAmplitude": 0.3, "rhythmAmplitude": 0.1]).refusal() == nil)
        for tier in [-1, 4] {
            #expect(Self.refusal { _ = try BloomLookTable.standard.look(tier: tier) } == .tier(tier))
        }
    }

    /// The stored paces and ranges of the 100 entries, and the refused variety values.
    @Test func varietySweep() throws {
        let look: BloomLook = try Self.look(0)
        let entries: [PhaseGardenCurriculumEntry] = Fixtures.entries
        #expect(entries.count == 100)
        var lengths: [Int: Int] = [:]
        var periods: [Int] = []
        for entry in entries {
            let glow: Double = try #require(entry.variety["petalGlow"])
            let trail: Double = try #require(entry.variety["ghostTrail"])
            let pace: Double = try #require(entry.variety["swayPace"])
            let variety: BloomVariety = try BloomVariety(petalGlow: glow, ghostTrail: trail, swayPace: pace)
            #expect(BloomVariety(entry: entry) == variety, "\(entry.level.id)")
            #expect(BloomPalette(name: entry.palette).rawValue == entry.palette, "\(entry.palette)")
            let length: Int = look.stepLength(variety: variety)
            #expect(length == max(16, Int((18 / pace).rounded())), "\(entry.level.id): \(length)")
            lengths[length, default: 0] += 1
            periods.append(look.beatPeriod(variety: variety))
            #expect(periods.last == Int((240 / pace).rounded()))
            #expect(abs(Shading.level(look: look, variety: variety, breath: 1.05) - 0.74 * glow * 1.05) <= 1e-12)
        }
        #expect(lengths == [16: 5, 17: 32, 18: 31, 19: 22, 20: 10], "\(lengths)")
        #expect(periods.min() == 218 && periods.max() == 265)
        for (pace, length, period) in [(0.9, 20, 267), (1.0, 18, 240), (1.1, 16, 218)] {
            let variety: BloomVariety = try BloomVariety(petalGlow: 1, ghostTrail: 1, swayPace: pace)
            #expect(look.stepLength(variety: variety) == length && look.beatPeriod(variety: variety) == period)
        }
        var still: BloomLookModel.Fields = try BloomLookModel.Fields(tier: 0)
        still.transitionFrames = 0
        #expect(try still.make().stepLength(variety: .neutral) == 0)
        #expect(BloomVariety(entry: nil) == .neutral)
        #expect(BloomVariety.neutral.petalGlow == 1 && BloomVariety.neutral.ghostTrail == 1
                && BloomVariety.neutral.swayPace == 1)
        let bad: [(String, [Double], Double)] = [
            ("variety.petalGlow", [0.79, 1, 1], 0.79), ("variety.petalGlow", [1.21, 1, 1], 1.21),
            ("variety.ghostTrail", [1, 0.84, 1], 0.84), ("variety.ghostTrail", [1, 1.16, 1], 1.16),
            ("variety.swayPace", [1, 1, 0.89], 0.89), ("variety.swayPace", [1, 1, 1.11], 1.11),
            ("variety.swayPace", [2, 1, .nan], .nan), ("variety.petalGlow", [2, 2, 2], 2),
        ]
        let entry: PhaseGardenCurriculumEntry = try #require(entries.first)
        for (field, v, value) in bad {
            let error: BloomLookError? = Self.refusal {
                _ = try BloomVariety(petalGlow: v[0], ghostTrail: v[1], swayPace: v[2])
            }
            #expect(Self.isRange(error, field, value), "\(v): \(String(describing: error))")
            let changed: [String: Double] = ["petalGlow": v[0], "ghostTrail": v[1], "swayPace": v[2]]
            #expect(BloomVariety(entry: Self.entry(entry, variety: changed)) == .neutral, "\(v)")
        }
        #expect(BloomVariety(entry: Self.entry(entry, variety: [:])) == .neutral)
    }

    /// One look per detail row, and the governor walks them.
    @Test func tiersEqualDetailRows() throws {
        let table: BloomLookTable = .standard
        #expect(table.looks.count == BloomSceneDetail.table.count && table.looks.count == 4)
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level)
            #expect(governor.level == level && governor.levelCount == 4 && governor.budget == 1.0 / 60)
            #expect(try table.look(tier: governor.level).tier == level)
        }
        #expect(try table.governor(level: 0, budget: 1.0 / 120).budget == 1.0 / 120)
        for level in [-1, 4] {
            #expect(throws: FrameTimeGovernorError.self) { try table.governor(level: level) }
        }
    }

    /// A look, a refused action and a step leave the play's fingerprint as it was.
    @Test func playIsUntouched() throws {
        let look: BloomLook = try Self.look(0)
        for index in Fixtures.pinnedIndices {
            let run: Run = try #require(Look.runs.indices.contains(2 * index) ? Look.runs[2 * index] : nil)
            try #require(run.records.count > 1)
            var play: PhaseGardenPlay = PhaseGardenPlay(level: run.level)
            let before: PhaseGardenPlay = play
            let fingerprint: String = play.fingerprint
            let scene: Snapshot = try PhaseGardenSceneCompiler.compile(play.level, gusts: play.gusts, tick: 0, tier: 3)
            for part in scene.parts { _ = try Codes.coded(part, snapshot: scene, level: play.level) }
            let present: BloomPresent = try #require(Look.present(0, frame: 7, of: 18))
            let states: States = Look.states(run, present, look)
            _ = Shading.inputs(kind: .loop, index: 0, code: 0, position: .zero, states: states, look: look,
                               palette: .dawn, variety: BloomVariety(entry: run.entry), beat: 5)
            #expect(play.fingerprint == fingerprint && play == before, "\(run.label) after a look and a step")
            let refused: Result<PhaseGardenPlay.Outcome, ActionRejected> = play.apply(
                .setGust(slot: "s0", flower: "f9", tick: 1))
            if case .success = refused { Issue.record("\(run.label): flower f9 is accepted") }
            #expect(play.fingerprint == fingerprint && play == before, "\(run.label) after a refused action")
        }
    }
}

// MARK: - Pin

/// The look-digest pin (tasks.md §RECORD rule), in its own suite so that the rows of the look tests do not run it.
/// Compared in debug only: a digest is never pinned across optimisers.
@Suite("PhaseGardenLookPinTests") struct PhaseGardenLookPinTests {
    /// Prints `PROBE pg-look-digest <hex>` and compares it with the pin; fails while the pin is "RECORD".
    @Test func lookDigestIsPinned() {
        let digest: String = BloomLookTable.standard.digest
        print("PROBE pg-look-digest \(digest)")
        #if DEBUG
        #expect(digest == PhaseGardenLookTests.pinnedLookDigest, "the pinned look digest")
        #endif
    }
}
