// PendulumTimeglassLookTests — feature R03-G19-05 T-R03G1905-011, 015, 019, 023 and 027 (agent C)
// (FR-R03G1905-001 … 007, 009, 010; SC-R03G1905-002 … 007, 009; spec US1 … US5, §Classes, §Counterexamples 1 … 3,
// §Impossible states; research D2 … D8; data-model.md; contracts/look.md, contracts/tick-blend.md). Host tests of the
// CPU side of the lit look:
// - T-011: each of the 15 surface classes equals its formula of spec §Classes, written here from the shared terms; the
//   model's luminance ranges and caps; top faces against every palette's backdrop; the film's height rule; the codes of
//   200 scenes on rows 0 … 3 against the runs of data-model.md and against the shape each vertex lies on.
// - T-015: ghost weight, sand and glass, presence, the one glowing echo, the pulse, the echo band, future echoes.
// - T-019: states against the run, the marks and the physical judgement; rings, held sectors, pt-049, broken codes.
// - T-023: reversible steps, the deformed parts against the next snapshot and against the rod's axis, the constant
//   camera, varieties, cuts, Reduce Flashing, held bobs.
// - T-027: the table, its encoding, the refusals and their order, the governor, glow bands and graphs.
//
// Expected numbers are the g1905 model's (`.autonomy/private/lead-scripts/g1905`: run_all.py, clarify.py, and the
// amendments A1, A2, A4 and A5 evaluated on its functions) or literals of the spec, never the Swift output.
//
// Readings of the documents, stated so that nobody has to guess them:
// - A brightness order against the backdrop is checked against every palette's backdrop, not only the level's own.
// - "amplitudeSum" cannot fire: the largest pulse 0.3 and the largest rhythm 0.1 add up to the limit 0.4. "light.…" and
//   the glow's own ranges cannot reach `TimeglassLook.init` either: `LitLight` and `GlowSetting` refuse them first.
// - A step's end is reached at share 1, which no present holds; frame 9,999,999 of 10,000,000 has share 1 − 2.5e-14, so
//   it lies within 1e-13 of the end and is compared with the next snapshot within 1e-12.
//
// The scenes of the 100 target runs (every tick, detail row 3) are compiled once per process by ten tasks that the
// tests await, so no test blocks a pool thread. Row-0 scenes are compiled by the case that needs them.
//
// Pin (tasks.md §RECORD rule): `pinnedLookDigest` is "RECORD" until two agreeing host runs have printed the digest;
// while it is, `PendulumTimeglassLookPinTests` prints the digest and fails.
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import Foundation
import PendulumTimeglassCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import PendulumTimeglassScene

/// The look tests of Pendulum Timeglass (R03-G19-05): twin, codes, ghosts, states, motion, table, refusals. Every
/// member is deterministic.
@Suite("PendulumTimeglassLook") struct PendulumTimeglassLookTests {
    typealias Entry = TimeglassCurriculumEntry
    typealias Level = PendulumTimeglassLevel
    typealias Snapshot = TimeglassSceneSnapshot
    typealias Part = TimeglassScenePart
    typealias Compiler = PendulumTimeglassSceneCompiler
    typealias Shading = TimeglassShading
    typealias PartClass = TimeglassPartClass
    typealias States = TimeglassStateUniforms
    typealias Present = TimeglassPresent
    typealias Inputs = TimeglassShadeInputs
    typealias Variety = TimeglassVariety
    typealias LookError = TimeglassLookError
    typealias RGB = SIMD3<Double>

    /// The pinned digest of `TimeglassLookTable.standard` (tasks.md §RECORD rule); read by the pin suite only.
    static let pinnedLookDigest: String = "79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c09d7fa02e6c39059c756d"
    /// The model's digest of the table (clarify.py), printed beside the Swift digest.
    static let modelLookDigest: String = "79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c09d7fa02e6c39059c756d"

    // MARK: Constants (spec §Input schema and model values)

    static let reasonCode: String = "r3-g19.look"
    static let brass: RGB = RGB(0.78, 0.56, 0.24)
    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    static let sand: RGB = RGB(0.86, 0.66, 0.38)
    static let slate: RGB = RGB(0.10, 0.11, 0.13)
    static let red: RGB = RGB(1.0, 0.20, 0.15)
    static let lampAlbedo: Double = 0.30
    static let cap: Double = 0.25
    static let bedCap: Double = 0.07
    static let shadowCap: Double = 0.02
    static let rimPower: Double = 2.5
    static let rimIntensity: Double = 0.35
    static let glowThreshold: Double = 0.55
    static let glowCeiling: Double = 0.96
    static let glowSoftStart: Double = 0.275
    /// The scene's layout (R03-G19-04): pivot and bob heights, the rod's span and radius, tick pitch and first z.
    static let pivotY: Double = 1.84
    static let bobY: Double = 0.62
    static let span: Double = 1.22
    static let rodRadius: Double = 0.03
    static let tickPitch: Double = 0.5
    static let firstZ: Double = 0.20
    static let presentZ: Double = 1.0
    static let dialZ: Double = 2.40
    static let pointerReach: Double = 0.55
    /// The palettes in encoding order: names, sRGB stops, backdrop inners and the shared outer colour.
    static let paletteNames: [String] = ["brass", "sandglass", "twilight", "nocturne", "aurora"]
    static let paletteCounts: [Int] = [22, 18, 19, 21, 20]
    static let stops: [[RGB]] = [
        [RGB(0.93, 0.71, 0.32), RGB(0.36, 0.71, 0.62), RGB(0.91, 0.89, 0.82), RGB(0.80, 0.42, 0.30)],
        [RGB(0.94, 0.78, 0.52), RGB(0.55, 0.74, 0.90), RGB(0.86, 0.55, 0.62), RGB(0.62, 0.82, 0.55)],
        [RGB(0.98, 0.66, 0.44), RGB(0.60, 0.62, 0.95), RGB(0.95, 0.86, 0.60), RGB(0.78, 0.55, 0.88)],
        [RGB(0.70, 0.80, 0.98), RGB(0.98, 0.82, 0.50), RGB(0.55, 0.90, 0.82), RGB(0.92, 0.62, 0.78)],
        [RGB(0.45, 0.95, 0.70), RGB(0.62, 0.70, 1.00), RGB(1.00, 0.80, 0.55), RGB(0.90, 0.55, 0.85)],
    ]
    static let inners: [RGB] = [
        RGB(0.034, 0.024, 0.010), RGB(0.030, 0.024, 0.016), RGB(0.022, 0.014, 0.034), RGB(0.008, 0.012, 0.030),
        RGB(0.006, 0.024, 0.022),
    ]
    static let outer: RGB = RGB(0.002, 0.002, 0.004)
    /// The model's stop luminances (five decimals) and backdrop centre luminances (four decimals).
    static let stopLuminances: [[Double]] = [
        [0.51702, 0.37805, 0.76683, 0.23902], [0.60956, 0.47549, 0.36408, 0.54830],
        [0.49596, 0.37686, 0.72041, 0.36361], [0.59606, 0.67501, 0.66521, 0.46201],
        [0.70516, 0.46539, 0.66347, 0.40566],
    ]
    static let centreLuminances: [Double] = [0.0251, 0.0247, 0.0171, 0.0124, 0.0200]
    /// The brightest backdrop centre of all palettes (clarify.py `brightestBackdropCentre`).
    static let brightestCentre: Double = 0.0251152
    /// The tier table (spec §Input schema).
    static let filmShares: [Double] = [0.40, 0.40, 0.25, 0]
    static let pulseAmplitudes: [Double] = [0.20, 0.20, 0.12, 0]
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    static let lineFields: [Int] = [2, 31, 146, 146, 146, 142]
    /// The still levels, their target focus ticks and the coded vertices over all their ticks on row 0 (run_all.py).
    static let stillIDs: [String] = ["pt-001", "pt-021", "pt-041", "pt-061", "pt-081"]
    static let stillTicks: [Int] = [10, 5, 10, 5, 5]
    static let stillCoded: [Int] = [9_141, 12_162, 17_864, 18_438, 21_894]
    /// Coded and echo vertices per detail row and quarter of the curriculum (starts and targets at focus ticks).
    static let codedVertices: [[Int]] = [
        [50_600, 85_024, 106_605, 165_749], [41_020, 66_140, 82_847, 126_051], [31_940, 51_588, 63_969, 98_137],
        [26_220, 40_196, 49_765, 74_637],
    ]
    static let echoVertices: [[Int]] = [
        [15_197, 23_646, 31_451, 42_734], [15_197, 23_646, 31_451, 42_734], [10_057, 14_886, 20_431, 27_574],
        [10_057, 14_886, 20_431, 27_574],
    ]
    /// Vertices per piece on detail rows 0 … 3 (data-model.md §Part codes); glyph prisms by pendulum.
    static let glyphVertices: [Int] = [72, 18, 24, 24]
    static let sectorVertices: [Int] = [84, 60, 48, 36]
    static let shadowVertices: [Int] = [52, 40, 28, 20]
    static let capsuleVertices: [Int] = [44, 44, 22, 22]
    static let freeBobVertices: [Int] = [145, 101, 65, 37]
    static let lockedBobVertices: [Int] = [380, 212, 212, 92]
    static let pointerVertices: [Int] = [37, 37, 17, 17]
    static let ringVertices: [Int] = [125, 95, 65, 45]
    static let boxEchoVertices: Int = 24

    // MARK: Helpers — vectors and colour

    /// Rec. 709 luminance, written out.
    static func luminance(_ c: RGB) -> Double { 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z }

    /// The largest channel difference of two vectors.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    static func dot(_ a: RGB, _ b: RGB) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }

    static func cross(_ a: RGB, _ b: RGB) -> RGB {
        RGB(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }

    static func length(_ v: RGB) -> Double { dot(v, v).squareRoot() }

    static func unit(_ v: RGB) -> RGB { v / length(v) }

    static func simd(_ v: Vec3) -> RGB { RGB(v.x, v.y, v.z) }

    /// The linear colour of an sRGB one (IEC 61966-2-1), written out.
    static func linear(_ c: RGB) -> RGB {
        var out: RGB = .zero
        for k in 0..<3 {
            let x: Double = c[k]
            out[k] = x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
        }
        return out
    }

    /// The sRGB encoding of a linear colour, clamped to 0 … 1, written out.
    static func encoded(_ c: RGB) -> RGB {
        var out: RGB = .zero
        for k in 0..<3 {
            let x: Double = min(max(c[k], 0), 1)
            out[k] = x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055
        }
        return out
    }

    /// `c` scaled down to luminance `limit` where it is brighter.
    static func capped(_ c: RGB, _ limit: Double) -> RGB {
        let y: Double = luminance(c)
        return y > limit ? c * (limit / y) : c
    }

    static func mix(_ a: RGB, _ b: RGB, _ share: Double) -> RGB { a + (b - a) * share }

    /// The normalised key light direction of the earlier looks.
    static var key: RGB { unit(RGB(0.35, -0.45, 0.82)) }

    /// The authored view direction (yaw 0.6, pitch 0.35).
    static var authoredView: RGB { RGB(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6)) }

    /// The model's eight face-on directions (classes.py `FACE_ON`).
    static func faceOn() -> [RGB] {
        var out: [RGB] = [RGB(0, 0, -1), RGB(0, 0, 1), RGB(0, 1, 0), RGB(1, 0, 0), RGB(-1, 0, 0)]
        out.append(key)
        out.append(unit(RGB(0, 0.6, 0.8)))
        out.append(authoredView)
        return out
    }

    /// The model's 256 Fibonacci normals (classes.py `fibonacci`).
    static func sphereNormals() -> [RGB] {
        let golden: Double = Double.pi * (3 - 5.0.squareRoot())
        var out: [RGB] = []
        for i in 0..<256 {
            let y: Double = 1 - 2 * (Double(i) + 0.5) / 256
            let r: Double = max(0, 1 - y * y).squareRoot()
            let a: Double = golden * Double(i)
            out.append(RGB(r * cos(a), y, r * sin(a)))
        }
        return out
    }

    /// The model's sample of (normal, view) pairs: every `step`-th sphere normal and the view itself, per view.
    static func pairs(step: Int) -> [(normal: RGB, view: RGB)] {
        let normals: [RGB] = sphereNormals()
        var out: [(normal: RGB, view: RGB)] = []
        for view in faceOn() {
            var i: Int = 0
            while i < normals.count {
                out.append((normal: normals[i], view: view))
                i += step
            }
            out.append((normal: view, view: view))
        }
        return out
    }

    /// Every second element of `list`, from the first (the model's `sub[::2]`).
    static func halved(_ list: [(normal: RGB, view: RGB)]) -> [(normal: RGB, view: RGB)] {
        var out: [(normal: RGB, view: RGB)] = []
        for i in 0..<list.count where i % 2 == 0 { out.append(list[i]) }
        return out
    }

    /// The lowest and highest value seen.
    struct Span: Sendable {
        var low: Double = .infinity
        var high: Double = -.infinity

        mutating func add(_ value: Double) {
            low = min(low, value)
            high = max(high, value)
        }
    }

    /// Problems found by a sweep: the count and the first 12.
    struct Problems: Sendable {
        var count: Int = 0
        var first: [String] = []

        mutating func add(_ text: @autoclosure () -> String) {
            count += 1
            if first.count < 12 { first.append(text()) }
        }
    }

    // MARK: Helpers — looks and refusals

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws -> TimeglassLook { try TimeglassLookTable.standard.look(tier: tier) }

    /// The linear colours of palette `p`, from the spec's stops.
    static func colours(_ p: Int) -> [RGB] {
        var out: [RGB] = []
        for stop in stops[p] { out.append(linear(stop)) }
        return out
    }

    /// Every field of a look, to change one before building it again.
    struct LookFields: Sendable {
        var tier: Int
        var light: LitLight
        var bedAlbedo: Double
        var brassAlbedo: Double
        var steelAlbedo: Double
        var bedCore: Double
        var brassCore: Double
        var steelCore: Double
        var bobTint: Double
        var sandTint: Double
        var glassTint: Double
        var echoShare: Double
        var ghostLife: Double
        var ghostCurve: Double
        var ghostFloor: Double
        var presentLevel: Double
        var markLevel: Double
        var ringLevel: Double
        var dimLevel: Double
        var heldCore: Double
        var slotGain: Double
        var filmMin: Double
        var filmMax: Double
        var filmIndex: Double
        var filmShare: Double
        var pulseLength: Double
        var pulseAmplitude: Double
        var rhythmAmplitude: Double
        var beatPeriod: Int
        var transitionFrames: Int
        var palettes: [Palette]
        var backdrops: [RadialGradient]
        var glow: GlowSetting?

        /// The fields of `look`.
        init(_ look: TimeglassLook) {
            tier = look.tier
            light = look.light
            bedAlbedo = look.bedAlbedo
            brassAlbedo = look.brassAlbedo
            steelAlbedo = look.steelAlbedo
            bedCore = look.bedCore
            brassCore = look.brassCore
            steelCore = look.steelCore
            bobTint = look.bobTint
            sandTint = look.sandTint
            glassTint = look.glassTint
            echoShare = look.echoShare
            ghostLife = look.ghostLife
            ghostCurve = look.ghostCurve
            ghostFloor = look.ghostFloor
            presentLevel = look.presentLevel
            markLevel = look.markLevel
            ringLevel = look.ringLevel
            dimLevel = look.dimLevel
            heldCore = look.heldCore
            slotGain = look.slotGain
            filmMin = look.filmMin
            filmMax = look.filmMax
            filmIndex = look.filmIndex
            filmShare = look.filmShare
            pulseLength = look.pulseLength
            pulseAmplitude = look.pulseAmplitude
            rhythmAmplitude = look.rhythmAmplitude
            beatPeriod = look.beatPeriod
            transitionFrames = look.transitionFrames
            palettes = look.palettes
            backdrops = look.backdrops
            glow = look.glow
        }

        /// The look of the fields (the only call of the look initialiser).
        func make() throws(TimeglassLookError) -> TimeglassLook {
            try TimeglassLook(tier: tier, light: light, bedAlbedo: bedAlbedo, brassAlbedo: brassAlbedo,
                              steelAlbedo: steelAlbedo, bedCore: bedCore, brassCore: brassCore, steelCore: steelCore,
                              bobTint: bobTint, sandTint: sandTint, glassTint: glassTint, echoShare: echoShare,
                              ghostLife: ghostLife, ghostCurve: ghostCurve, ghostFloor: ghostFloor,
                              presentLevel: presentLevel, markLevel: markLevel, ringLevel: ringLevel,
                              dimLevel: dimLevel, heldCore: heldCore, slotGain: slotGain, filmMin: filmMin,
                              filmMax: filmMax, filmIndex: filmIndex, filmShare: filmShare, pulseLength: pulseLength,
                              pulseAmplitude: pulseAmplitude, rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod,
                              transitionFrames: transitionFrames, palettes: palettes, backdrops: backdrops, glow: glow)
        }

        /// The refusal of ``make()``, or nil when it succeeds.
        var refusal: TimeglassLookError? {
            do {
                _ = try make()
                return nil
            } catch {
                return error
            }
        }
    }

    /// One number field of a look: its name, its place, its range and its values on tiers 0 … 3.
    struct NumberField {
        let name: String
        let path: WritableKeyPath<LookFields, Double>
        let range: ClosedRange<Double>
        let values: [Double]

        init(_ name: String, _ path: WritableKeyPath<LookFields, Double>, _ range: ClosedRange<Double>,
             _ values: [Double]) {
            self.name = name
            self.path = path
            self.range = range
            self.values = values.count == 4 ? values : [Double](repeating: values[0], count: 4)
        }
    }

    /// The 26 number fields in research D8's order (data-model.md §TimeglassLook values).
    static func numberFields() -> [NumberField] {
        let share: ClosedRange<Double> = 0...1
        let level: ClosedRange<Double> = 0...1.5
        var out: [NumberField] = []
        out.append(NumberField("bedAlbedo", \.bedAlbedo, share, [0.25]))
        out.append(NumberField("brassAlbedo", \.brassAlbedo, share, [0.45]))
        out.append(NumberField("steelAlbedo", \.steelAlbedo, share, [0.40]))
        out.append(NumberField("bedCore", \.bedCore, share, [0.33]))
        out.append(NumberField("brassCore", \.brassCore, share, [0.04]))
        out.append(NumberField("steelCore", \.steelCore, share, [0.03]))
        out.append(NumberField("bobTint", \.bobTint, share, [0.6]))
        out.append(NumberField("sandTint", \.sandTint, share, [0.55]))
        out.append(NumberField("glassTint", \.glassTint, share, [0.35]))
        out.append(NumberField("echoShare", \.echoShare, share, [0.8]))
        out.append(NumberField("ghostLife", \.ghostLife, 1...24, [6]))
        out.append(NumberField("ghostCurve", \.ghostCurve, 0.5...4, [1.5]))
        out.append(NumberField("ghostFloor", \.ghostFloor, 0.1...0.8, [0.35]))
        out.append(NumberField("presentLevel", \.presentLevel, level, [0.56]))
        out.append(NumberField("markLevel", \.markLevel, level, [0.68]))
        out.append(NumberField("ringLevel", \.ringLevel, level, [0.70]))
        out.append(NumberField("dimLevel", \.dimLevel, share, [0.5]))
        out.append(NumberField("heldCore", \.heldCore, share, [0.09]))
        out.append(NumberField("slotGain", \.slotGain, 1...2, [1.4]))
        out.append(NumberField("filmMin", \.filmMin, 100...1_000, [240]))
        out.append(NumberField("filmMax", \.filmMax, 100...1_000, [480]))
        out.append(NumberField("filmIndex", \.filmIndex, 1.2...2.0, [1.45]))
        out.append(NumberField("filmShare", \.filmShare, share, filmShares))
        out.append(NumberField("pulseLength", \.pulseLength, 0.05...1, [0.5]))
        out.append(NumberField("pulseAmplitude", \.pulseAmplitude, 0...0.3, pulseAmplitudes))
        out.append(NumberField("rhythmAmplitude", \.rhythmAmplitude, 0...0.1, [0.05]))
        return out
    }

    /// The shared light of the earlier looks.
    static func sharedLight() throws -> LitLight {
        try LitLight(keyLight: RGB(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: RGB(0.10, 0.11, 0.14),
                     ambientGround: RGB(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
    }

    /// The refusal of a variety, or nil when it is accepted.
    static func varietyRefusal(_ glow: Double, _ opacity: Double, _ pace: Double) -> LookError? {
        do {
            _ = try Variety(ghostGlow: glow, echoOpacity: opacity, swingPace: pace)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `TimeglassLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try TimeglassLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `TimeglassPartCodes.runs`, or nil when it succeeds.
    static func runsRefusal(_ part: Part, _ snapshot: Snapshot, _ level: Level) -> LookError? {
        do {
            _ = try TimeglassPartCodes.runs(part, snapshot: snapshot, level: level)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `TimeglassPartCodes.coded`, or nil when it succeeds.
    static func codedRefusal(_ part: Part, _ snapshot: Snapshot, _ level: Level) -> LookError? {
        do {
            _ = try TimeglassPartCodes.coded(part, snapshot: snapshot, level: level)
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is `.range` naming `field` with `value` (NaN matches NaN).
    static func isRange(_ error: LookError?, _ field: String, _ value: Double) -> Bool {
        guard case .range(let found, let got)? = error, found == field else { return false }
        return value.isNaN ? got.isNaN : got == value
    }

    // MARK: Helpers — curriculum and scenes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PendulumTimeglassCurriculum, TimeglassCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<PendulumTimeglassCurriculum, TimeglassCurriculumError> {
        do {
            return .success(try PendulumTimeglassCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] { try loaded.get().entries }

    /// The entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        var found: Entry?
        for entry in try entries() where entry.level.id == id { found = entry }
        return try #require(found, "\(id) is in the curriculum")
    }

    /// One level's scenes on detail row 3: the target at every tick 0 … horizon, the start at its focus tick.
    struct Run: Sendable {
        let entry: Entry
        let ticks: [Snapshot]
        let start: Snapshot
        let targetFocus: Int

        var level: PendulumTimeglassLevel { entry.level }
        var target: Snapshot { ticks[targetFocus] }
        /// The start and the target at their focus ticks.
        var focusScenes: [Snapshot] { [start, target] }
    }

    /// The scenes of the 100 levels, ten levels per task, compiled once per process.
    static let runTasks: [Task<[Run], any Error>] = startRunTasks()

    static func startRunTasks() -> [Task<[Run], any Error>] {
        var tasks: [Task<[Run], any Error>] = []
        for chunk in 0..<10 {
            tasks.append(Task.detached { () async throws -> [Run] in
                let all: [Entry] = try entries()
                var out: [Run] = []
                for index in (chunk * 10)..<min(chunk * 10 + 10, all.count) { out.append(try compiled(all[index])) }
                return out
            })
        }
        return tasks
    }

    /// The scenes of one entry through one cache.
    static func compiled(_ entry: Entry) throws -> Run {
        let level: Level = entry.level
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
        var ticks: [Snapshot] = []
        for tick in 0...level.horizon {
            ticks.append(try cache.snapshot(schedule: entry.target, tick: tick, tier: 3))
        }
        let focus: Int = Compiler.focusTick(level, level.startSchedule)
        let start: Snapshot = try cache.snapshot(schedule: level.startSchedule, tick: focus, tier: 3)
        return Run(entry: entry, ticks: ticks, start: start, targetFocus: Compiler.focusTick(level, entry.target))
    }

    /// The 100 runs in catalog order.
    static func runs() async throws -> [Run] {
        var out: [Run] = []
        for task in runTasks { out += try await task.value }
        try #require(out.count == 100, "the 100 levels compile")
        return out
    }

    /// The run of level `id`.
    static func run(_ id: String) async throws -> Run {
        var found: Run?
        for run in try await runs() where run.level.id == id { found = run }
        return try #require(found, "\(id) compiles")
    }

    /// `r03-g19-wide` of R03-G19-01, rebuilt here: width 24, loop 8, horizon 120.
    static func wideLevel() throws -> Level {
        try Level(id: "r03-g19-wide", width: 24, pivots: [3, 11, 20], amplitudes: [3, 4, 3], offsets: [0, -4, 1],
                  directions: [1, 1, -1], marks: [0, 15, 23], loop: 8,
                  startHolds: [[], [], [], [], [], [], [], []], horizon: 120, window: [60, 120], budget: 40)
    }

    /// The world x of a line position: x − (W − 1) ÷ 2.
    static func worldX(_ level: Level, _ position: Int) -> Double { Double(position) - Double(level.width - 1) / 2 }

    /// The part of `snapshot` with `kind` and `index`.
    static func part(_ snapshot: Snapshot, _ kind: TimeglassPartKind, _ index: Int = 0) throws -> Part {
        var found: Part?
        for part in snapshot.parts where part.kind == kind && part.index == index { found = part }
        return try #require(found, "\(kind.rawValue) \(index) is in the scene")
    }

    /// `snapshot` with some of its values replaced (the records stay as they are unless given).
    static func changed(_ snapshot: Snapshot, parts: [Part]? = nil, echoes: [TimeglassEchoRecord]? = nil,
                        verdict: String?? = nil) -> Snapshot {
        Snapshot(levelFingerprint: snapshot.levelFingerprint, schedule: snapshot.schedule, tick: snapshot.tick,
                 tier: snapshot.tier, detailTier: snapshot.detailTier, parts: parts ?? snapshot.parts,
                 echoes: echoes ?? snapshot.echoes, pendulums: snapshot.pendulums,
                 verdict: verdict ?? snapshot.verdict, readout: snapshot.readout, judgement: snapshot.judgement,
                 vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre,
                 boundsRadius: snapshot.boundsRadius)
    }

    /// `snapshot` whose part of `kind` and `index` has another mesh or records text, with that part.
    static func replacing(_ snapshot: Snapshot, _ kind: TimeglassPartKind, _ index: Int, mesh: Mesh? = nil,
                          records: String? = nil) throws -> (snapshot: Snapshot, part: Part) {
        let old: Part = try part(snapshot, kind, index)
        let new: Part = Part(kind: kind, index: index, role: old.role, mesh: mesh ?? old.mesh,
                             records: records ?? old.records)
        var parts: [Part] = []
        for part in snapshot.parts { parts.append(part.kind == kind && part.index == index ? new : part) }
        return (snapshot: changed(snapshot, parts: parts), part: new)
    }

    /// `mesh` without its last vertex and the triangles that used it.
    static func droppingLastVertex(_ mesh: Mesh) -> Mesh {
        var result: Mesh = mesh
        let kept: UInt32 = UInt32(mesh.positions.count - 1)
        result.positions.removeLast()
        result.normals.removeLast()
        result.uvs.removeLast()
        var indices: [UInt32] = []
        for t in 0..<(mesh.indices.count / 3) {
            let corner: ArraySlice<UInt32> = mesh.indices[(t * 3)..<(t * 3 + 3)]
            if corner.allSatisfy({ $0 < kept }) { indices += corner }
        }
        result.indices = indices
        return result
    }

    /// The present at frame `frame` of `length` of the step from `tick` to the next one.
    static func present(_ tick: Int, frame: Int, of length: Int) throws -> Present {
        Present(blend: try #require(TickBlend(from: tick, to: tick + 1, frame: frame, length: length)))
    }

    /// The present a hair before the end of the step from `tick` (see the file header).
    static func lastInstant(_ tick: Int) throws -> Present { try present(tick, frame: 9_999_999, of: 10_000_000) }

    /// The shading inputs of the echo of pendulum `k` at `tick`, from the states and the look's own functions.
    static func echoInputs(_ states: States, _ k: Int, tick: Int, look: TimeglassLook, palette: TimeglassPalette,
                           variety: Variety, beat: Int = 0) -> Inputs {
        let period: Int = look.beatPeriod(variety: variety)
        let side: Double = states.sand(tick: tick)
        let age: Double = abs(Double(tick) - states.present.tau)
        return Inputs(colour: look.colours(palette)[k], night: look.backdrop(palette).inner,
                      weight: Shading.ghostWeight(age: age, look: look, variety: variety), sand: side,
                      presence: states.presence(tick: tick),
                      pulse: Shading.pulse(tick: tick, horizon: states.horizon, sand: side, look: look, beat: beat,
                                           period: period),
                      breath: Shading.breath(look: look, beat: beat, period: period), ghostGlow: variety.ghostGlow)
    }

    /// The twin's luminance of a class seen face-on or from `view`.
    static func shown(_ part: PartClass, _ normal: RGB, _ view: RGB, _ look: TimeglassLook,
                      _ inputs: Inputs) -> Double {
        luminance(Shading.linear(class: part, normal: normal, toViewer: view, look: look, inputs: inputs))
    }

    // MARK: T-R03G1905-011 — classes, codes, palettes and film

    /// The formula of spec §Classes for `part`, composed here from the shared terms.
    static func formula(_ part: PartClass, normal: RGB, toViewer: RGB, look: TimeglassLook, inputs: Inputs) -> RGB {
        let base: RGB = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let shine: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        let grey: RGB = RGB(repeating: shine)
        let c: RGB = inputs.colour
        func lamp(_ colour: RGB, _ albedo: Double, _ core: Double) -> RGB {
            colour * (base * albedo + RGB(repeating: core)) + grey
        }
        let gain: Double = 1 + (look.slotGain - 1) * inputs.slotUse
        let metal: RGB = brass * (base * look.brassAlbedo + RGB(repeating: look.brassCore)) + brass * shine
        let hue: RGB = c / luminance(c)
        switch part {
        case .bed: return capped(lamp(slate, look.bedAlbedo, look.bedCore), bedCap)
        case .shadow: return capped(slate * base * (0.5 * look.bedAlbedo), shadowCap)
        case .brass: return capped(metal, cap)
        case .steel: return capped(lamp(steel, look.steelAlbedo, look.steelCore), cap)
        case .bob:
            let glass: RGB = GlassShading.colour(tint: mix(frosted, c, look.bobTint), albedo: lampAlbedo, lit: base,
                                                 specular: grey, normal: normal, toViewer: toViewer,
                                                 rimPower: rimPower, rimIntensity: rimIntensity,
                                                 thicknessNm: inputs.filmThickness, filmIndex: look.filmIndex,
                                                 filmStrength: look.filmShare, edgePower: 0)
            return capped(glass, cap)
        case .glyph: return capped(lamp(c, lampAlbedo, look.dimLevel), cap)
        case .markLit:
            return capped(lamp(c, lampAlbedo, look.dimLevel), cap) + hue * (look.markLevel * inputs.onMark)
        case .rail: return capped(lamp(frosted, lampAlbedo, look.dimLevel), cap)
        case .sectorHeld: return capped(lamp(sand, lampAlbedo, look.heldCore * gain), cap)
        case .sectorFree: return capped(metal * gain, cap)
        case .echoPast, .echoPresent, .echoFuture:
            let glassSide: RGB = mix(c, frosted, look.glassTint)
            let sandSide: RGB = mix(c, sand, look.sandTint)
            let lit: RGB = lamp(mix(glassSide, sandSide, inputs.sand), lampAlbedo, look.dimLevel)
            let faded: RGB = mix(inputs.night, lit, inputs.weight * look.echoShare * inputs.pulse)
            let level: Double = look.presentLevel * inputs.ghostGlow * inputs.presence * inputs.breath
            return capped(faded, cap) + hue * level
        case .ringSynced: return capped(lamp(c, lampAlbedo, 0), cap) + hue * look.ringLevel
        case .contact: return capped(lamp(mix(steel, red, 0.8), lampAlbedo, look.dimLevel), cap)
        case .backdrop: return inputs.night
        }
    }

    /// Inputs that vary every field with the cell number `n`; the colour is stop n mod 20 of the five palettes.
    static func variedInputs(_ n: Int) -> Inputs {
        let p: Int = n / 4 % 5
        let weights: [Double] = [0.35, 0.5798, 0.9025, 1]
        let shares: [Double] = [0, 0.25, 0.5, 1]
        let gains: [Double] = [0.8, 1, 1.2]
        return Inputs(colour: colours(p)[n % 4], night: inners[p], weight: weights[n % 4],
                      sand: shares[n / 2 % 4], presence: shares[n / 3 % 4], onMark: shares[n / 5 % 4],
                      slotUse: shares[n / 7 % 4], pulse: gains[n % 3], breath: [0.95, 1, 1.05][n / 3 % 3],
                      ghostGlow: gains[n / 9 % 3], filmThickness: 240 + Double(n % 25) * 10)
    }

    @Test(arguments: 0...3) func sharedTermsAreUsed(tier: Int) throws {
        let look: TimeglassLook = try Self.look(tier)
        let cells: [(normal: RGB, view: RGB)] = Self.pairs(step: 8)
        var problems: Problems = Problems()
        var worst: Double = 0
        for part in PartClass.allCases {
            for n in 0..<cells.count {
                let inputs: Inputs = Self.variedInputs(n)
                let normal: RGB = cells[n].normal * (n % 2 == 0 ? 1 : 2.5)
                let got: RGB = Shading.linear(class: part, normal: normal, toViewer: cells[n].view, look: look,
                                              inputs: inputs)
                let want: RGB = Self.formula(part, normal: normal, toViewer: cells[n].view, look: look,
                                             inputs: inputs)
                let gap: Double = Self.difference(got, want)
                worst = max(worst, gap)
                if !(gap <= 1e-12) { problems.add("\(part) cell \(n): \(got) for \(want)") }
                let drawn: RGB = Shading.color(class: part, normal: normal, toViewer: cells[n].view, look: look,
                                               inputs: inputs)
                let shownColour: RGB = Self.encoded(LitShading.fitted(want))
                if !(Self.difference(drawn, shownColour) <= 1e-12) { problems.add("\(part) cell \(n) encoded") }
            }
        }
        #expect(problems.count == 0, "tier \(tier): \(problems.first)")
        print("PROBE pt-twin tier \(tier) worst \(worst)")
        // The emission has the level as its luminance and keeps the hue; black stays black.
        for p in 0..<5 {
            for c in Self.colours(p) {
                let e: RGB = Shading.emission(c, level: 0.56)
                #expect(abs(Self.luminance(e) - 0.56) <= 1e-12)
                #expect(Self.difference(e * Self.luminance(c), c * 0.56) <= 1e-12)
            }
        }
        #expect(Shading.emission(.zero, level: 0.56) == .zero)
    }

    @Test func zeroVectorsGiveNoNaN() throws {
        for tier in 0...3 {
            let look: TimeglassLook = try Self.look(tier)
            for part in PartClass.allCases {
                for (normal, view) in [(RGB.zero, RGB(0, 0, 1)), (RGB(0, 0, 1), RGB.zero), (RGB.zero, RGB.zero)] {
                    let c: RGB = Shading.color(class: part, normal: normal, toViewer: view, look: look,
                                               inputs: Self.variedInputs(7))
                    for k in 0..<3 { #expect(c[k] >= 0 && c[k] <= 1, "\(part) tier \(tier): \(c)") }
                }
            }
        }
    }

    /// The states of a real scene of level `id`: its target at `tick`, or its start at `tick` 1.
    static func states(_ snapshot: Snapshot, _ level: Level, _ present: Present? = nil) -> States {
        States(snapshot: snapshot, level: level, present: present ?? Present(tick: snapshot.tick))
    }

    @Test func everyPartHasAClass() async throws {
        // Two real scenes hold all 15 classes: pt-081's target (synced, pendulum 3 locked) and pt-058's start at the
        // contact tick 1, whose echoes 2 … 6 lie ahead.
        let quad: Run = try await Self.run("pt-081")
        let swap: Run = try await Self.run("pt-058")
        #expect(quad.level.locked == [3] && quad.start.pendulums.count == 4)
        #expect(swap.start.tick == 1 && swap.start.verdict?.hasPrefix("contact:1:0,1") == true)
        let synced: States = Self.states(quad.target, quad.level)
        let contact: States = Self.states(swap.start, swap.level)
        func name(_ kind: TimeglassPartKind, _ index: Int, _ code: Int, _ states: States, z: Double = 0,
                  coded: Bool = true) -> PartClass {
            Shading.partClass(kind: kind, index: index, code: code, z: z, states: states, coded: coded)
        }
        var seen: Set<Int> = []
        func expect(_ got: PartClass, _ want: PartClass, _ what: String) {
            #expect(got == want, "\(what): \(got), expected \(want)")
            seen.insert(got.rawValue)
        }
        expect(name(.ground, 0, 0, synced), .bed, "ground")
        expect(name(.frame, 0, 0, synced), .brass, "frame")
        expect(name(.window, 0, 0, synced), .rail, "window")
        for code in 0...4 { expect(name(.cursor, 0, code, synced), .rail, "cursor \(code)") }
        for k in 0..<4 {
            expect(name(.marks, 0, k, synced), .markLit, "mark \(k) of a solved run")
            expect(name(.pendulum, k, 0, synced), .shadow, "shadow \(k)")
            expect(name(.pendulum, k, 1, synced), .brass, "rod \(k)")
            expect(name(.pendulum, k, 2, synced), k == 3 ? .steel : .bob, "bob \(k)")
            expect(name(.pendulum, k, 3, synced), .glyph, "tag \(k)")
            expect(name(.verdict, 0, k, synced), .ringSynced, "ring \(k)")
            expect(name(.dial, k, quad.level.loop, synced), .glyph, "dial glyph \(k)")
            for s in 0..<quad.level.loop {
                let isHeld: Bool = quad.entry.target.holds[s].contains(k)
                expect(name(.dial, k, s, synced), isHeld ? .sectorHeld : .sectorFree, "dial \(k) slot \(s)")
            }
        }
        // pt-058's start at tick 1: bobs on 5 and 4, marks 4 and 5, so no mark is lit.
        for k in 0..<2 { expect(name(.marks, 0, k, contact), .glyph, "unlit mark \(k)") }
        expect(name(.verdict, 0, 0, contact), .contact, "contact frame")
        #expect(name(.verdict, 0, 0, contact, coded: false) == .contact, "the contact frame carries no codes")
        for t in 0...swap.level.horizon {
            let want: PartClass = t < 1 ? .echoPast : (t == 1 ? .echoPresent : .echoFuture)
            expect(name(.echoes, 0, 0, contact, z: Self.firstZ - Self.tickPitch * Double(t)), want, "echo \(t)")
        }
        #expect(seen.count == 15 && !seen.contains(PartClass.backdrop.rawValue), "15 surface classes: \(seen.sorted())")
        #expect(PartClass.allCases.count == 16)
        // An uncoded part, and a code past the runs, take the non-emitting class of the kind.
        let kinds: [TimeglassPartKind] = [.marks, .verdict, .dial, .pendulum, .cursor]
        let quiet: [PartClass] = [.glyph, .glyph, .sectorFree, .brass, .rail]
        for i in 0..<kinds.count {
            for code in 0...8 {
                #expect(name(kinds[i], 0, code, synced, coded: false) == quiet[i], "uncoded \(kinds[i]) \(code)")
            }
            for code in [9, 15] { #expect(name(kinds[i], 0, code, synced) == quiet[i], "\(kinds[i]) code \(code)") }
        }
        let programs: [TimeglassPartKind: TimeglassProgram] = [
            .ground: .machinery, .frame: .machinery, .window: .machinery, .marks: .marks, .dial: .dial,
            .echoes: .echoes, .pendulum: .pendulum, .cursor: .cursor, .verdict: .verdict,
        ]
        for kind in TimeglassPartKind.allCases { #expect(TimeglassProgram(kind: kind) == programs[kind], "\(kind)") }
        #expect(TimeglassProgram.allCases.map(\.rawValue) == [0, 1, 2, 3, 4, 5, 6, 7])
        #expect(TimeglassProgram.backdrop.rawValue == 7)
    }

    /// A capped class at one slot use, with the model's luminance range over all normals and its top and front faces
    /// at the authored view (clarify.json; the bob's differ per tier).
    struct ModelRow {
        let part: PartClass
        let slotUse: Double
        let low: Double
        let high: Double
        let top: Double
        let front: Double

        init(_ part: PartClass, _ slotUse: Double, _ low: Double, _ high: Double, _ top: Double, _ front: Double) {
            self.part = part
            self.slotUse = slotUse
            self.low = low
            self.high = high
            self.top = top
            self.front = front
        }
    }

    static func modelRows() -> [ModelRow] {
        var out: [ModelRow] = []
        out.append(ModelRow(.bed, 0, 0.03691829, 0.07, 0.03800836, 0.0598400028))
        out.append(ModelRow(.shadow, 0, 0.000421675, 0.0137124958, 0.00096671, 0.0116094661))
        out.append(ModelRow(.brass, 0, 0.031304214, 0.25, 0.041515101, 0.246133369))
        out.append(ModelRow(.steel, 0, 0.033818516, 0.25, 0.046522068, 0.25))
        out.append(ModelRow(.rail, 0, 0.25, 0.25, 0.25, 0.25))
        out.append(ModelRow(.sectorHeld, 0, 0.067630404, 0.25, 0.075626106, 0.235426809))
        out.append(ModelRow(.sectorHeld, 1, 0.092193348, 0.25, 0.10018905, 0.25))
        out.append(ModelRow(.sectorFree, 0, 0.031304214, 0.25, 0.041515101, 0.246133369))
        out.append(ModelRow(.sectorFree, 1, 0.0438258996, 0.25, 0.0581211414, 0.25))
        out.append(ModelRow(.contact, 0, 0.230664042, 0.25, 0.235858559, 0.25))
        return out
    }

    /// The bob's lowest luminance over all normals, colours and 240, 360, 480 nm, and on its top face, per tier.
    static let bobLow: [Double] = [0.0723226368, 0.0723226368, 0.0555809178, 0.00468704664]
    static let bobTop: [Double] = [0.106867075, 0.106867075, 0.0942507722, 0.0732236017]
    /// The bob's lowest luminance on the visible half with the film by height (A5), per tier.
    static let bobVisible: [Double] = [0.12590983338, 0.12590983338, 0.09080159706, 0.01853918034]

    @Test(arguments: 0...3) func cappedClassesStayCapped(tier: Int) throws {
        let look: TimeglassLook = try Self.look(tier)
        let view: RGB = Self.authoredView
        let top: RGB = RGB(0, 1, 0)
        let printed: Double = 1e-9
        let all: [(normal: RGB, view: RGB)] = Self.pairs(step: 1)
        let some: [(normal: RGB, view: RGB)] = Self.pairs(step: 4)
        for row in Self.modelRows() {
            var span: Span = Span()
            let inputs: Inputs = Inputs(colour: Self.colours(0)[0], slotUse: row.slotUse)
            for cell in all { span.add(Self.shown(row.part, cell.normal, cell.view, look, inputs)) }
            let limit: Double = row.part == .bed ? Self.bedCap : (row.part == .shadow ? Self.shadowCap : Self.cap)
            #expect(span.high <= limit + 1e-12, "\(row.part) tier \(tier): \(span.high) above its cap")
            #expect(abs(span.low - row.low) <= printed && abs(span.high - row.high) <= printed, "\(row.part): \(span)")
            let upward: Double = Self.shown(row.part, top, view, look, inputs)
            let front: Double = Self.shown(row.part, RGB(0, 0, 1), view, look, inputs)
            #expect(abs(upward - row.top) <= printed && abs(front - row.front) <= printed,
                    "\(row.part) slot \(row.slotUse): top \(upward), front \(front)")
            // Every class but the shadow lies above every palette's backdrop, the machinery also above the bed.
            #expect(row.part == .shadow || upward > Self.brightestCentre, "\(row.part): top face \(upward)")
            if row.part != .shadow && row.part != .bed { #expect(upward > 0.03800836) }
        }
        var glyph: Span = Span()
        var glyphTop: Span = Span()
        var bob: Span = Span()
        var bobTop: Span = Span()
        var visible: Span = Span()
        let normals: [RGB] = Self.sphereNormals()
        for p in 0..<5 {
            for c in Self.colours(p) {
                let plain: Inputs = Inputs(colour: c)
                for cell in some { glyph.add(Self.shown(.glyph, cell.normal, cell.view, look, plain)) }
                glyphTop.add(Self.shown(.glyph, top, view, look, plain))
                for thickness in [240.0, 360.0, 480.0] {
                    let film: Inputs = Inputs(colour: c, filmThickness: thickness)
                    for cell in some { bob.add(Self.shown(.bob, cell.normal, cell.view, look, film)) }
                    bobTop.add(Self.shown(.bob, top, view, look, film))
                }
                for n in normals where Self.dot(n, view) > 0 {
                    let y: Double = Self.bobY + 0.22 * n.y
                    let film: Inputs = Inputs(colour: c, filmThickness: Shading.filmThickness(y: y, look: look))
                    visible.add(Self.shown(.bob, n, view, look, film))
                }
            }
        }
        #expect(glyph.high <= Self.cap + 1e-12 && bob.high <= Self.cap + 1e-12 && visible.high <= Self.cap + 1e-12)
        #expect(abs(glyph.low - 0.121679127) <= printed && abs(glyphTop.low - 0.124370719) <= printed, "\(glyph)")
        #expect(abs(bob.low - Self.bobLow[tier]) <= printed, "bob tier \(tier): \(bob)")
        #expect(abs(bobTop.low - Self.bobTop[tier]) <= printed && bobTop.low > Self.brightestCentre, "\(bobTop)")
        #expect(abs(visible.low - Self.bobVisible[tier]) <= printed, "bob by height, tier \(tier): \(visible)")
        // Echoes without presence, over both sides, the weights' ends and the pulse's ends.
        var echo: Span = Span()
        let cells: [(normal: RGB, view: RGB)] = Self.halved(some)
        for p in 0..<5 {
            for c in Self.colours(p) {
                for side in [0.0, 1.0] {
                    let dim: Inputs = Inputs(colour: c, night: Self.inners[p], weight: 0.35, sand: side, pulse: 0.8)
                    let full: Inputs = Inputs(colour: c, night: Self.inners[p], weight: 1, sand: side, pulse: 1.2)
                    for cell in cells {
                        echo.add(Self.shown(.echoPast, cell.normal, cell.view, look, dim))
                        echo.add(Self.shown(.echoFuture, cell.normal, cell.view, look, full))
                    }
                }
            }
        }
        #expect(echo.high <= Self.cap + 1e-12 && abs(echo.low - 0.0738519174) <= printed, "echoes \(echo)")
        #expect(echo.low > Self.brightestCentre, "the dimmest echo lies above every backdrop")
        // The emitting inputs do not reach a capped class.
        let loud: Inputs = Inputs(colour: Self.colours(4)[1], presence: 1, onMark: 1, slotUse: 1, pulse: 1.2,
                                  breath: 1.05, ghostGlow: 1.2)
        let quiet: [PartClass] = [.bed, .shadow, .brass, .steel, .bob, .glyph, .rail, .sectorHeld, .sectorFree,
                                  .contact]
        for part in quiet {
            for direction in Self.faceOn() {
                #expect(Self.shown(part, direction, direction, look, loud) <= Self.cap + 1e-12, "\(part) never emits")
            }
        }
    }

    @Test func filmFollowsTheHeight() throws {
        #expect(abs(Shading.filmFloor - 0.40) <= 1e-12 && abs(Shading.filmSpan - 0.44) <= 1e-12)
        for tier in 0...3 {
            let look: TimeglassLook = try Self.look(tier)
            let heights: [Double] = [0.40, 0.62, 0.84, 0.51, 0.73]
            let films: [Double] = [240, 360, 480, 300, 420]
            for i in 0..<heights.count {
                let got: Double = Shading.filmThickness(y: heights[i], look: look)
                #expect(abs(got - films[i]) <= 1e-9, "y \(heights[i]): \(got) nm")
            }
            for y in [-10.0, 0, 0.3999] { #expect(Shading.filmThickness(y: y, look: look) == 240, "below: \(y)") }
            for y in [0.8401, 1.84, 100] { #expect(Shading.filmThickness(y: y, look: look) == 480, "above: \(y)") }
            #expect(Shading.filmThickness(y: .nan, look: look) == 240, "a non-finite height counts as the foot")
        }
        // The thickness shows on tiers with a film and only there.
        let c: RGB = Self.colours(3)[0]
        for tier in 0...3 {
            let look: TimeglassLook = try Self.look(tier)
            let side: RGB = RGB(1, 0, 0)
            let thin: RGB = Shading.linear(class: .bob, normal: side, toViewer: Self.authoredView, look: look,
                                           inputs: Inputs(colour: c, filmThickness: 240))
            let thick: RGB = Shading.linear(class: .bob, normal: side, toViewer: Self.authoredView, look: look,
                                            inputs: Inputs(colour: c, filmThickness: 480))
            #expect((Self.difference(thin, thick) > 0.01) == (tier < 3), "tier \(tier): \(thin) and \(thick)")
        }
    }

    /// The expected (count, code) list of a part, or nil for an uncoded one (data-model.md §Part codes).
    static func expectedCounts(_ part: Part, row: Int, level: Level, synced: Bool) -> [Int]? {
        let n: Int = level.pendulumCount
        var out: [Int] = []
        switch part.kind {
        case .ground, .frame, .window, .echoes: return nil
        case .marks: for k in 0..<n { out.append(glyphVertices[k]) }
        case .dial:
            for _ in 0..<level.loop { out.append(sectorVertices[row]) }
            out.append(glyphVertices[part.index])
        case .pendulum:
            let locked: Bool = level.locked.contains(part.index)
            out = [shadowVertices[row], capsuleVertices[row], locked ? lockedBobVertices[row] : freeBobVertices[row],
                   glyphVertices[part.index]]
        case .cursor:
            out = [capsuleVertices[row]]
            for _ in 0..<n { out.append(pointerVertices[row]) }
        case .verdict:
            guard synced else { return nil }
            for _ in 0..<n { out.append(ringVertices[row]) }
        }
        return out
    }

    /// Whether the vertex `v` lies on the piece that `code` names, by the scene's layout alone (R03-G19-04).
    static func lies(_ v: RGB, on code: Int, of part: Part, snapshot: Snapshot, level: Level) -> Bool {
        let slack: Double = 1e-9
        func around(_ x: Double, _ z: Double) -> Double {
            ((v.x - x) * (v.x - x) + (v.z - z) * (v.z - z)).squareRoot()
        }
        func dialX(_ k: Int) -> Double { Double(k) - Double(level.pendulumCount - 1) / 2 }
        switch part.kind {
        case .marks: return around(worldX(level, level.marks[code]), presentZ) <= 0.30 + slack
        case .verdict:
            // The rings stand at the echoes of the synced tick, on the marks.
            let text: String = snapshot.verdict ?? ""
            guard text.hasPrefix("synced:"), let tick: Int = Int(text.dropFirst(7)) else { return false }
            let r: Double = around(worldX(level, level.marks[code]), firstZ - tickPitch * Double(tick))
            return r >= 0.14 && r <= 0.21 + slack
        case .dial:
            let x: Double = dialX(part.index)
            let r: Double = around(x, dialZ)
            if code == level.loop { return r <= 0.16 + slack }
            guard r >= 0.21, r <= 0.40 + slack else { return false }
            let turns: Double = atan2(v.x - x, dialZ - v.z) / (2 * Double.pi)
            let slot: Int = Int((turns * Double(level.loop)).rounded())
            return (slot + level.loop) % level.loop == code
        case .pendulum:
            let record: TimeglassPendulumRecord = snapshot.pendulums[part.index]
            let x: Double = worldX(level, record.position)
            let bob: RGB = v - RGB(x, bobY, presentZ)
            switch code {
            case 0: return around(x, presentZ) <= 0.24 + slack && v.y <= 0.16 + slack
            case 1:
                let pivot: RGB = RGB(worldX(level, record.pivot), pivotY, presentZ)
                return distance(v, from: pivot, to: RGB(x, bobY, presentZ)) <= rodRadius + slack && v.y > 0.55
            case 2:
                let reach: Double = max(abs(bob.x), abs(bob.y), abs(bob.z))
                if record.locked { return reach <= 0.18 + slack && reach >= 0.12 }
                return abs(length(bob) - 0.22) <= slack
            case 3: return v.z >= presentZ + 0.225 && abs(bob.x) <= 0.1 + slack && abs(bob.y) <= 0.1 + slack
            default: return false
            }
        case .cursor:
            if code == 0 {
                let z: Double = firstZ - tickPitch * Double(snapshot.tick)
                return abs(v.z - z) <= 0.025 + slack && abs(v.y - 0.30) <= 0.025 + slack
            }
            let angle: Double = 2 * Double.pi * Double(snapshot.tick % level.loop) / Double(level.loop)
            let centre: RGB = RGB(dialX(code - 1) + pointerReach * sin(angle), 0.16, dialZ - pointerReach * cos(angle))
            return abs(length(v - centre) - 0.05) <= slack
        case .ground, .frame, .window, .echoes: return false
        }
    }

    /// The distance of `v` from the line through `a` and `b`.
    static func distance(_ v: RGB, from a: RGB, to b: RGB) -> Double {
        let axis: RGB = unit(b - a)
        let offset: RGB = v - a
        return length(offset - axis * dot(offset, axis))
    }

    /// Coded vertices, mismatching vertices and the top code of one scene.
    struct CodeTally: Sendable {
        var coded: Int = 0
        var echoes: Int = 0
        var top: Int = 0
        var problems: Problems = Problems()
    }

    /// Checks every part of `snapshot` (codes, runs, unchanged geometry, echo ticks) and adds it to `tally`.
    static func check(_ snapshot: Snapshot, _ level: Level, into tally: inout CodeTally) throws {
        let name: String = "\(level.id) tick \(snapshot.tick)"
        let synced: Bool = snapshot.verdict?.hasPrefix("synced:") == true
        for part in snapshot.parts {
            let tag: String = "\(name) \(part.kind.rawValue) \(part.index)"
            if part.kind == .echoes {
                tally.echoes += part.mesh.positions.count
                checkEchoes(part, snapshot, tag, &tally.problems)
            }
            let runs: [VertexCodeRun]? = try TimeglassPartCodes.runs(part, snapshot: snapshot, level: level)
            let coded: Mesh? = try TimeglassPartCodes.coded(part, snapshot: snapshot, level: level)
            guard let want: [Int] = expectedCounts(part, row: snapshot.detailTier, level: level, synced: synced) else {
                if runs != nil || coded != nil { tally.problems.add("\(tag) is coded") }
                continue
            }
            guard let runs, let coded else {
                tally.problems.add("\(tag) is not coded")
                continue
            }
            if runs.map(\.count) != want || runs.map(\.code) != Array(0..<want.count) {
                tally.problems.add("\(tag) runs \(runs)")
            }
            if coded.positions != part.mesh.positions || coded.normals != part.mesh.normals
                || coded.indices != part.mesh.indices || coded.uvs.count != part.mesh.uvs.count {
                tally.problems.add("\(tag) geometry changed")
                continue
            }
            tally.coded += coded.positions.count
            tally.top = max(tally.top, want.count - 1)
            var vertex: Int = 0
            for code in 0..<want.count {
                for _ in 0..<want[code] {
                    let found: Int = VertexCode.code(uvx: coded.uvs[vertex].x, scale: 16)
                    let place: RGB = simd(coded.positions[vertex])
                    if found != code || !lies(place, on: found, of: part, snapshot: snapshot, level: level) {
                        tally.problems.add("\(tag) vertex \(vertex): code \(found), piece \(code), at \(place)")
                    }
                    vertex += 1
                }
            }
        }
    }

    /// Checks that every vertex of an echoes part decodes to the tick whose sphere or box holds it.
    static func checkEchoes(_ part: Part, _ snapshot: Snapshot, _ tag: String, _ problems: inout Problems) {
        let record: TimeglassEchoRecord = snapshot.echoes[part.index]
        var vertex: Int = 0
        for tick in 0..<record.positions.count {
            let isBox: Bool = tick > 0 && record.held[tick - 1]
            let count: Int = isBox ? boxEchoVertices : pointerVertices[snapshot.detailTier]
            for _ in 0..<count {
                guard vertex < part.mesh.positions.count else { break }
                let z: Double = part.mesh.positions[vertex].z
                let got: Int = TimeglassPartCodes.echoTick(z: z)
                if got != tick { problems.add("\(tag) vertex \(vertex) at z \(z): tick \(got), expected \(tick)") }
                vertex += 1
            }
        }
        if vertex != part.mesh.positions.count { problems.add("\(tag): \(part.mesh.positions.count) vertices") }
    }

    /// Row `job` ÷ 4 on quarter `job` mod 4 of the 100 levels, starts and targets at their focus ticks.
    @Test(arguments: 0..<16) func codesCoverEveryVertex(job: Int) throws {
        let row: Int = job / 4
        let quarter: Int = job % 4
        let all: [Entry] = try Self.entries()
        #expect(TimeglassPartCodes.scale == 16)
        var tally: CodeTally = CodeTally()
        for index in (quarter * 25)..<(quarter * 25 + 25) {
            let level: Level = all[index].level
            let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
            for schedule in [level.startSchedule, all[index].target] {
                let tick: Int = Compiler.focusTick(level, schedule)
                let snapshot: Snapshot = try cache.snapshot(schedule: schedule, tick: tick, tier: row)
                #expect(snapshot.detailTier == row)
                try Self.check(snapshot, level, into: &tally)
            }
        }
        #expect(tally.problems.count == 0, "row \(row): \(tally.problems.first)")
        #expect(tally.coded == Self.codedVertices[row][quarter], "row \(row): \(tally.coded) coded vertices")
        #expect(tally.echoes == Self.echoVertices[row][quarter], "row \(row): \(tally.echoes) echo vertices")
        #expect(tally.top <= 8, "top code \(tally.top)")
        #expect(Self.codedVertices[row].reduce(0, +) == [407_978, 316_058, 245_634, 190_818][row])
        print("PROBE pt-codes row \(row) quarter \(quarter) coded \(tally.coded) echoes \(tally.echoes)")
    }

    /// Every tick of a still level's target on row 0.
    @Test(arguments: 0..<5) func codesHoldAtEveryTickOfTheStills(still: Int) throws {
        let entry: Entry = try Self.entry(Self.stillIDs[still])
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: entry.level)
        #expect(Compiler.focusTick(entry.level, entry.target) == Self.stillTicks[still])
        var tally: CodeTally = CodeTally()
        for tick in 0...entry.level.horizon {
            try Self.check(try cache.snapshot(schedule: entry.target, tick: tick, tier: 0), entry.level, into: &tally)
        }
        #expect(tally.problems.count == 0, "\(entry.level.id): \(tally.problems.first)")
        #expect(tally.coded == Self.stillCoded[still], "\(entry.level.id): \(tally.coded)")
    }

    @Test func backdropsStayDark() throws {
        for tier in 0...3 {
            let look: TimeglassLook = try Self.look(tier)
            for p in 0..<5 {
                let palette: TimeglassPalette = TimeglassPalette.allCases[p]
                var last: Double = .infinity
                for i in 0...30 {
                    let q: Double = Double(i) / 20
                    let share: Double = pow(min(q, 1), 1.5)
                    let want: RGB = Self.mix(Self.inners[p], Self.outer, share)
                    let got: RGB = Shading.backdropLinear(q: q, look: look, palette: palette)
                    #expect(Self.difference(got, want) <= 1e-12, "\(palette) at \(q)")
                    #expect(max(got.x, got.y, got.z) <= 0.05 && min(got.x, got.y, got.z) >= 0)
                    let shown: RGB = Shading.backdrop(q: q, look: look, palette: palette)
                    #expect(Self.difference(shown, Self.encoded(want)) <= 1e-12, "\(palette) encoded at \(q)")
                    let y: Double = Self.luminance(got)
                    #expect(y <= last + 1e-15 && y <= Self.brightestCentre + 1e-9, "\(palette): darker outward")
                    last = y
                }
                let centre: RGB = Shading.backdropLinear(q: 0, look: look, palette: palette)
                #expect(abs(Self.luminance(centre) - Self.centreLuminances[p]) <= 5.1e-5, "\(palette) centre")
                let inputs: Inputs = Inputs(colour: RGB(1, 1, 1), night: centre)
                let night: RGB = Shading.linear(class: .backdrop, normal: RGB(0, 0, 1), toViewer: RGB(0, 0, 1),
                                                look: look, inputs: inputs)
                #expect(night == centre, "the backdrop class shows the night")
                for q in [-1.0, 5, .nan, .infinity] {
                    let c: RGB = Shading.backdrop(q: q, look: look, palette: palette)
                    for k in 0..<3 { #expect(c[k] >= 0 && c[k] <= 1, "\(palette) at \(q): \(c)") }
                }
            }
        }
    }

    @Test func unknownPaletteIsNocturne() throws {
        for name in ["", "nebula", "Brass", " brass", "nocturne2"] {
            #expect(TimeglassPalette(name: name) == .nocturne, "\(name)")
        }
        let look: TimeglassLook = try Self.look(0)
        #expect(TimeglassPalette.allCases.map(\.rawValue) == Self.paletteNames, "encoding order")
        for p in 0..<5 {
            let palette: TimeglassPalette = TimeglassPalette(name: Self.paletteNames[p])
            #expect(palette.rawValue == Self.paletteNames[p])
            let got: [RGB] = look.colours(palette)
            #expect(got.count == 4)
            let want: [RGB] = Self.colours(p)
            for k in 0..<min(got.count, 4) {
                #expect(Self.difference(got[k], want[k]) <= 1e-12, "\(palette) stop \(k): \(got[k])")
                #expect(abs(Self.luminance(got[k]) - Self.stopLuminances[p][k]) <= 5.1e-6, "\(palette) stop \(k)")
            }
            #expect(look.backdrop(palette).inner == Self.inners[p], "\(palette) backdrop")
        }
        var counts: [Int] = [0, 0, 0, 0, 0]
        for entry in try Self.entries() {
            let index: Int = try #require(Self.paletteNames.firstIndex(of: entry.palette), "\(entry.palette)")
            counts[index] += 1
            #expect(TimeglassPalette(name: entry.palette).rawValue == entry.palette)
        }
        #expect(counts == Self.paletteCounts)
    }

    // MARK: T-R03G1905-015 — ghosts

    /// The model's weights at ages 0 … 7 for echoOpacity 0.85, 1 and 1.15 (clarify.json `ghostWeights`).
    static let weightTable: [[Double]] = [
        [0.9025, 0.77030099, 0.650742907, 0.545338248, 0.456328675, 0.387592863, 0.35, 0.35],
        [1, 0.844471753, 0.703815185, 0.579809704, 0.475092558, 0.394226898, 0.35, 0.35],
        [1, 0.918642516, 0.756887463, 0.614281159, 0.493856442, 0.400860933, 0.35, 0.35],
    ]

    @Test func ghostWeightFollowsTheRule() throws {
        let opacities: [Double] = [0.85, 1, 1.15]
        for tier in 0...3 {
            let look: TimeglassLook = try Self.look(tier)
            for o in 0..<3 {
                let variety: Variety = try Variety(ghostGlow: 1, echoOpacity: opacities[o], swingPace: 1)
                for age in 0..<8 {
                    let got: Double = Shading.ghostWeight(age: Double(age), look: look, variety: variety)
                    #expect(abs(got - Self.weightTable[o][age]) <= 1e-9, "opacity \(opacities[o]) age \(age): \(got)")
                }
                var last: Double = 1
                for i in 0...480 {
                    let age: Double = Double(i) / 4
                    let fade: Double = pow(max(0, 1 - age / 6), 1.5)
                    let want: Double = min(1, 0.35 + 0.65 * fade * opacities[o])
                    let got: Double = Shading.ghostWeight(age: age, look: look, variety: variety)
                    #expect(abs(got - want) <= 1e-12 && got >= 0.35 && got <= last, "age \(age): \(got)")
                    last = got
                }
                for age in [-0.5, .nan, .infinity] {
                    #expect(Shading.ghostWeight(age: age, look: look, variety: variety) == 0.35, "refused age \(age)")
                }
            }
        }
    }

    @Test func sandAndGlassSplitAtTheCursor() async throws {
        let run: Run = try await Self.run("pt-041")
        let look: TimeglassLook = try Self.look(0)
        let dark: Inputs = Inputs(colour: Self.colours(1)[0], night: Self.inners[1], sand: 0)
        for a in 0...run.level.horizon {
            let rest: States = Self.states(run.ticks[a], run.level)
            for t in 0...run.level.horizon {
                #expect(rest.sand(tick: t) == (t < a ? 1 : 0), "at rest on \(a): echo \(t)")
            }
            guard a < run.level.horizon else { continue }
            var last: Double = 0
            for i in 1..<18 {
                let present: Present = try Self.present(a, frame: i, of: 18)
                let moving: States = Self.states(run.ticks[a], run.level, present)
                for t in 0...run.level.horizon {
                    let want: Double = min(max(Double(a) + present.share - Double(t), 0), 1)
                    #expect(abs(moving.sand(tick: t) - want) <= 1e-12, "tick \(a) frame \(i): echo \(t)")
                    #expect(t < a ? moving.sand(tick: t) == 1 : (t == a || moving.sand(tick: t) == 0))
                }
                #expect(moving.sand(tick: a) > last && moving.sand(tick: a) < 1, "the passing echo turns to sand")
                last = moving.sand(tick: a)
            }
        }
        // The tint: warmer (more red, less blue) on the sand side, linear between.
        let up: RGB = RGB(0, 1, 0)
        var sandy: Inputs = dark
        sandy.sand = 1
        var half: Inputs = dark
        half.sand = 0.5
        let low: TimeglassLook = try {
            var fields: LookFields = LookFields(look)
            fields.dimLevel = 0.1
            return try fields.make()
        }()
        let glass: RGB = Shading.linear(class: .echoFuture, normal: up, toViewer: up, look: low, inputs: dark)
        let warm: RGB = Shading.linear(class: .echoPast, normal: up, toViewer: up, look: low, inputs: sandy)
        let middle: RGB = Shading.linear(class: .echoPresent, normal: up, toViewer: up, look: low, inputs: half)
        #expect(warm.x / warm.z > 1.2 * glass.x / glass.z, "sand \(warm) against glass \(glass)")
        #expect(Self.difference(middle, (glass + warm) / 2) <= 1e-12, "no jump at the cursor")
    }

    @Test func presenceSumsToOne() async throws {
        for run in try await Self.runs() {
            let horizon: Int = run.level.horizon
            for a in [0, horizon / 2, horizon - 1] {
                for n in 16...20 {
                    for i in 0...n {
                        let present: Present = try Self.present(a, frame: i, of: n)
                        let states: States = Self.states(run.ticks[present.tick], run.level, present)
                        var sum: Double = 0
                        var shown: Int = 0
                        for t in 0...horizon {
                            let p: Double = states.presence(tick: t)
                            #expect(p == max(0, 1 - abs(Double(t) - present.tau)))
                            sum += p
                            shown += p > 0 ? 1 : 0
                        }
                        #expect(abs(sum - 1) <= 1e-12, "\(run.level.id) tick \(a) frame \(i) of \(n): \(sum)")
                        #expect(shown == (i == 0 || i == n ? 1 : 2), "\(shown) echoes present")
                    }
                }
            }
        }
    }

    @Test func onlyThePresentEchoGlows() async throws {
        let look: TimeglassLook = try Self.look(0)
        let view: RGB = Self.authoredView
        for run in try await Self.runs() {
            let palette: TimeglassPalette = TimeglassPalette(name: run.entry.palette)
            let variety: Variety = Variety(entry: run.entry)
            for snapshot in run.focusScenes {
                var presents: [Present] = [Present(tick: snapshot.tick)]
                if snapshot.tick < run.level.horizon {
                    presents.append(try Self.present(snapshot.tick, frame: 9, of: 18))
                }
                for present in presents {
                    let states: States = Self.states(snapshot, run.level, present)
                    for k in 0..<run.level.pendulumCount {
                        var glowing: Int = 0
                        var emitted: Double = 0
                        for t in 0...run.level.horizon {
                            let inputs: Inputs = Self.echoInputs(states, k, tick: t, look: look, palette: palette,
                                                                 variety: variety, beat: 31)
                            let z: Double = Self.firstZ - Self.tickPitch * Double(t)
                            let part: PartClass = Shading.partClass(kind: .echoes, index: k, code: 0, z: z,
                                                                    states: states)
                            let y: Double = Self.shown(part, view, view, look, inputs)
                            var unlit: Inputs = inputs
                            unlit.presence = 0
                            let extra: Double = y - Self.shown(part, view, view, look, unlit)
                            emitted += extra
                            let isPresent: Bool = t == present.tick || (present.share > 0 && t == present.tick + 1)
                            #expect((part == .echoPresent) == isPresent, "\(run.level.id) echo \(t): \(part)")
                            #expect((extra > 1e-9) == isPresent && (y > Self.cap + 1e-9) == isPresent,
                                    "\(run.level.id) echo \(t) at \(present.tau): \(y)")
                            glowing += extra > 1e-9 ? 1 : 0
                        }
                        #expect(glowing == (present.share > 0 ? 2 : 1), "\(run.level.id) stack \(k): \(glowing)")
                        let period: Int = look.beatPeriod(variety: variety)
                        let breath: Double = Shading.breath(look: look, beat: 31, period: period)
                        let whole: Double = 0.56 * variety.ghostGlow * breath
                        #expect(abs(emitted - whole) <= 1e-12, "the emissions sum to the resting one: \(emitted)")
                    }
                }
            }
        }
    }

    @Test func thePulseRunsOnThePastSideOnly() throws {
        for tier in 0...3 {
            let look: TimeglassLook = try Self.look(tier)
            let a: Double = Self.pulseAmplitudes[tier]
            for period in [218, 240, 267] {
                var span: Span = Span()
                for beat in 0..<period {
                    let turn: Double = Double(beat) / Double(period)
                    for t in 0...10 {
                        for side in [0.0, 0.5, 1.0] {
                            let got: Double = Shading.pulse(tick: t, horizon: 10, sand: side, look: look, beat: beat,
                                                            period: period)
                            let wave: Double = sin(2 * Double.pi * (Double(t) / 10 / 0.5 - turn))
                            #expect(abs(got - (1 + a * side * wave)) <= 1e-12, "tick \(t) beat \(beat): \(got)")
                            #expect(side > 0 || got == 1, "no pulse on the glass side")
                            span.add(got)
                        }
                    }
                    let breath: Double = Shading.breath(look: look, beat: beat, period: period)
                    #expect(abs(breath - (1 + 0.05 * sin(2 * Double.pi * turn))) <= 1e-12, "beat \(beat): \(breath)")
                }
                #expect(span.low >= 1 - a - 1e-12 && span.high <= 1 + a + 1e-12, "tier \(tier): \(span)")
                // The beat is reduced first, a negative one too.
                for beat in [-1, period, 7 * period + 5] {
                    let reduced: Int = (beat % period + period) % period
                    #expect(Shading.breath(look: look, beat: beat, period: period)
                        == Shading.breath(look: look, beat: reduced, period: period), "beat \(beat)")
                    #expect(Shading.pulse(tick: 3, horizon: 10, sand: 1, look: look, beat: beat, period: period)
                        == Shading.pulse(tick: 3, horizon: 10, sand: 1, look: look, beat: reduced, period: period))
                }
            }
        }
    }

    @Test func echoBandIsOneTick() async throws {
        // Every echo vertex lies within 0.12 of its tick's z; also as the GPU's single precision holds it.
        for t in 0...120 {
            let z: Double = Self.firstZ - Self.tickPitch * Double(t)
            for offset in [-0.24, -0.12, -0.10, 0, 0.10, 0.12, 0.24] {
                #expect(TimeglassPartCodes.echoTick(z: z + offset) == t, "tick \(t) offset \(offset)")
                #expect(TimeglassPartCodes.echoTick(z: Double(Float(z + offset))) == t, "tick \(t), single precision")
            }
        }
        for z in [Double.nan, .infinity, -.infinity, 1e300, -1e300] {
            #expect(TimeglassPartCodes.echoTick(z: z) == -1, "z \(z) names no tick")
        }
        var problems: Problems = Problems()
        var vertices: Int = 0
        for run in try await Self.runs() {
            for snapshot in run.focusScenes {
                for part in snapshot.parts where part.kind == .echoes {
                    Self.checkEchoes(part, snapshot, run.level.id, &problems)
                    vertices += part.mesh.positions.count
                }
            }
        }
        #expect(vertices == 72_948, "echo vertices of the 200 scenes on row 3: \(vertices)")
        let wide: Level = try Self.wideLevel()
        let long: Snapshot = try Compiler.compile(wide, schedule: wide.startSchedule, tick: 60, tier: 0)
        var count: Int = 0
        for part in long.parts where part.kind == .echoes {
            Self.checkEchoes(part, long, wide.id, &problems)
            count += part.mesh.positions.count
        }
        #expect(count == 13_431 && long.echoes[0].positions.count == 121, "121 ticks: \(count) vertices")
        #expect(problems.count == 0, "\(problems.first)")
    }

    @Test func futureEchoesAreShown() async throws {
        let look: TimeglassLook = try Self.look(0)
        let swap: Run = try await Self.run("pt-058")
        let quad: Run = try await Self.run("pt-093")
        let cache: TimeglassSceneCache = TimeglassSceneCache(level: swap.level)
        let first: Snapshot = try cache.snapshot(schedule: swap.level.startSchedule, tick: 0, tier: 3)
        #expect(quad.targetFocus == 9 && quad.level.horizon == 10)
        let scenes: [(Run, Snapshot, Present, Int)] = [
            (swap, first, try Self.present(0, frame: 9, of: 18), 10), (quad, quad.target, Present(tick: 9), 4),
        ]
        for (run, snapshot, present, wanted) in scenes {
            let states: States = Self.states(snapshot, run.level, present)
            let palette: TimeglassPalette = TimeglassPalette(name: run.entry.palette)
            let variety: Variety = Variety(entry: run.entry)
            var future: Int = 0
            for k in 0..<run.level.pendulumCount {
                var brightest: Double = 0
                var dimmestPresent: Double = .infinity
                for t in 0...run.level.horizon {
                    let z: Double = Self.firstZ - Self.tickPitch * Double(t)
                    let part: PartClass = Shading.partClass(kind: .echoes, index: k, code: 0, z: z, states: states)
                    let inputs: Inputs = Self.echoInputs(states, k, tick: t, look: look, palette: palette,
                                                         variety: variety)
                    for view in Self.faceOn() {
                        let y: Double = Self.shown(part, view, view, look, inputs)
                        if part == .echoPresent { dimmestPresent = min(dimmestPresent, y) }
                        if part == .echoFuture {
                            brightest = max(brightest, y)
                            let isShown: Bool = y > Self.brightestCentre && y <= Self.cap + 1e-12
                            #expect(isShown, "\(run.level.id) echo \(t): \(y)")
                        }
                    }
                    guard part == .echoFuture else { continue }
                    future += 1
                    #expect(Double(t) > present.tau && inputs.sand == 0 && inputs.pulse == 1 && inputs.presence == 0)
                    #expect(inputs.weight >= 0.35)
                }
                #expect(brightest < dimmestPresent, "\(run.level.id) \(k): \(brightest) under \(dimmestPresent)")
            }
            #expect(future == wanted, "\(run.level.id): \(future) future echoes")
        }
    }

    // MARK: T-R03G1905-019 — states

    /// The verdict number of a physical judgement: 0 none, 1 synced, 2 contact.
    static func verdictNumber(_ judgement: TimeglassJudgement) -> Int {
        switch judgement {
        case .synced: return 1
        case .contact: return 2
        case .unsynced, .impossible: return 0
        }
    }

    /// Compares `states` with the run's own readout, the level and `present`; adds what differs to `problems`.
    static func compare(_ states: States, _ readout: TimeglassReadout, _ level: Level, _ schedule: TimeglassSchedule,
                        _ present: Present, _ tag: String, _ problems: inout Problems) {
        let a: Int = present.tick
        let s: Double = present.share
        let n: Int = level.pendulumCount
        let here: [Int] = readout.ticks[a].positions
        let next: [Int] = readout.ticks[min(a + 1, level.horizon)].positions
        func near(_ x: Double, _ y: Double, _ name: @autoclosure () -> String) {
            if !(abs(x - y) <= 1e-12) { problems.add("\(tag) \(name()): \(x), expected \(y)") }
        }
        if states.present != present || states.horizon != level.horizon || states.loop != level.loop
            || states.pendulumCount != n {
            problems.add("\(tag) header")
        }
        let shapes: Bool = states.rods.count == 4 && states.onMark.count == 4 && states.locked.count == 4
            && states.held.count == 4 && states.held.allSatisfy { $0.count == 8 }
        guard shapes else {
            problems.add("\(tag) padding")
            return
        }
        near(states.slide, -0.5 * s, "slide")
        near(states.turn, 2 * Double.pi * s / Double(level.loop), "turn")
        near(states.dialOrigin.x, -Double(n - 1) / 2, "first dial x")
        near(states.dialOrigin.y, dialZ, "dial z")
        if states.slots != SIMD2<Int>(a % level.loop, (a + 1) % level.loop) { problems.add("\(tag) slots") }
        if states.verdict != verdictNumber(readout.judgement) { problems.add("\(tag) verdict \(states.verdict)") }
        for k in 0..<4 {
            guard k < n else {
                if states.rods[k] != SIMD4<Double>(0, 0, 0, 1) || states.onMark[k] != 0 || states.locked[k]
                    || states.held[k].contains(true) {
                    problems.add("\(tag) padding of \(k)")
                }
                continue
            }
            let reach: Double = Double(here[k] - level.pivots[k])
            let shift: Double = Double(next[k] - here[k]) * s
            near(states.rods[k].x, worldX(level, level.pivots[k]), "pivot \(k)")
            near(states.rods[k].y, reach, "reach \(k)")
            near(states.rods[k].z, shift, "shift \(k)")
            let slant: Double = (span * span + (reach + shift) * (reach + shift)).squareRoot()
            near(states.rods[k].w, slant / (span * span + reach * reach).squareRoot(), "gain \(k)")
            let on: Double = (here[k] == level.marks[k] ? 1 - s : 0) + (next[k] == level.marks[k] ? s : 0)
            near(states.onMark[k], on, "on-mark \(k)")
            if states.locked[k] != level.locked.contains(k) { problems.add("\(tag) locked \(k)") }
            for slot in 0..<8 {
                let isHeld: Bool = slot < level.loop && schedule.holds[slot].contains(k)
                if states.held[k][slot] != isHeld { problems.add("\(tag) held \(k) slot \(slot)") }
            }
        }
    }

    /// The model's state totals over 100 scenes: present echoes, lit marks, rings, contact frames, unsynced and synced
    /// verdicts, held sectors, sectors, held slots in use (run_all.py `states`).
    static let startTotals: [Int] = [236, 59, 0, 19, 81, 0, 420, 881, 109]
    static let targetTotals: [Int] = [236, 236, 236, 0, 0, 100, 474, 881, 122]

    @Test func statesEqualTheRecords() async throws {
        var problems: Problems = Problems()
        var totals: [[Int]] = [[Int](repeating: 0, count: 9), [Int](repeating: 0, count: 9)]
        for run in try await Self.runs() {
            let level: Level = run.level
            let schedules: [TimeglassSchedule] = [level.startSchedule, run.entry.target]
            for which in 0..<2 {
                let readout: TimeglassReadout = PendulumTimeglassRun.readout(level, schedules[which])
                #expect(readout.judgement == PendulumTimeglassRun.physicalJudge(level, schedules[which]))
                let focus: Snapshot = run.focusScenes[which]
                let scenes: [Snapshot] = which == 0 ? [run.start] : run.ticks
                for snapshot in scenes {
                    let tag: String = "\(level.id) \(which) tick \(snapshot.tick)"
                    var presents: [Present] = [Present(tick: snapshot.tick)]
                    if snapshot.tick < level.horizon {
                        for frame in [5, 13] { presents.append(try Self.present(snapshot.tick, frame: frame, of: 18)) }
                    }
                    for present in presents {
                        let states: States = Self.states(snapshot, level, present)
                        Self.compare(states, readout, level, schedules[which], present, tag, &problems)
                    }
                }
                let states: States = Self.states(focus, level)
                var row: [Int] = totals[which]
                for k in 0..<level.pendulumCount {
                    for t in 0...level.horizon { row[0] += states.presence(tick: t) == 1 ? 1 : 0 }
                    row[1] += states.onMark[k] == 1 ? 1 : 0
                    row[2] += states.verdict == 1 ? 1 : 0
                    for s in 0..<level.loop { row[6] += states.held[k][s] ? 1 : 0 }
                    row[7] += level.loop
                    row[8] += states.held[k][states.slots.x] ? 1 : 0
                    #expect((states.onMark[k] == 1) == focus.pendulums[k].onMark, "\(level.id): the record's own flag")
                }
                row[3] += states.verdict == 2 ? 1 : 0
                row[4] += states.verdict == 0 ? 1 : 0
                row[5] += states.verdict == 1 ? 1 : 0
                totals[which] = row
            }
        }
        #expect(problems.count == 0, "\(problems.count) differences: \(problems.first)")
        #expect(totals[0] == Self.startTotals, "starts \(totals[0])")
        #expect(totals[1] == Self.targetTotals, "targets \(totals[1])")
        print("PROBE pt-states starts \(totals[0]) targets \(totals[1])")
        #expect(States.maxPendulums == 4 && States.maxSlots == 8)
    }

    @Test func ringsNeedASyncedVerdict() async throws {
        let look: TimeglassLook = try Self.look(0)
        let front: RGB = RGB(0, 0, 1)
        for run in try await Self.runs() {
            for snapshot in run.focusScenes {
                let states: States = Self.states(snapshot, run.level)
                var hasVerdict: Bool = false
                for part in snapshot.parts where part.kind == .verdict { hasVerdict = true }
                #expect(hasVerdict == (states.verdict != 0), "\(run.level.id): no verdict part when unsynced")
                guard hasVerdict else { continue }
                for k in 0..<run.level.pendulumCount {
                    let part: PartClass = Shading.partClass(kind: .verdict, index: 0, code: k, z: 0, states: states)
                    #expect(part == (states.verdict == 1 ? .ringSynced : .contact), "\(run.level.id): \(part)")
                }
            }
        }
        // The record decides, never the positions: a solved scene with another record text changes at once.
        let run: Run = try await Self.run("pt-081")
        let texts: [String?] = [nil, "contact:5:0,1@7", "synced:5"]
        let numbers: [Int] = [0, 2, 1]
        for i in 0..<3 {
            let states: States = Self.states(Self.changed(run.target, verdict: .some(texts[i])), run.level)
            #expect(states.verdict == numbers[i], "\(texts[i] ?? "none"): \(states.verdict)")
        }
        for c in Self.colours(4) {
            let inputs: Inputs = Inputs(colour: c)
            #expect(Self.shown(.ringSynced, front, front, look, inputs) >= Self.glowThreshold)
            #expect(Self.shown(.contact, front, front, look, inputs) <= Self.cap + 1e-12, "a contact never glows")
        }
    }

    @Test func heldSectorsFollowTheDial() async throws {
        var heldSectors: Int = 0
        for run in try await Self.runs() {
            let level: Level = run.level
            for (which, snapshot) in run.focusScenes.enumerated() {
                let schedule: TimeglassSchedule = which == 0 ? level.startSchedule : run.entry.target
                let states: States = Self.states(snapshot, level)
                for k in 0..<level.pendulumCount {
                    for s in 0..<level.loop {
                        let part: PartClass = Shading.partClass(kind: .dial, index: k, code: s, z: 0, states: states)
                        let isHeld: Bool = schedule.holds[s].contains(k)
                        #expect(part == (isHeld ? .sectorHeld : .sectorFree), "\(level.id) dial \(k) slot \(s)")
                        heldSectors += part == .sectorHeld ? 1 : 0
                    }
                }
            }
        }
        #expect(heldSectors == 894, "420 at the starts and 474 at the targets: \(heldSectors)")
        // The flags come from the dial's own records text, not from the schedule beside it.
        let run: Run = try await Self.run("pt-081")
        #expect(run.level.loop == 4)
        let flags: [String] = ["0110", "1001", "1111l", "0000l"]
        for text in flags {
            let other: Snapshot = try Self.replacing(run.target, .dial, 1, records: text).snapshot
            let states: States = Self.states(other, run.level)
            for s in 0..<4 {
                let flag: Bool = Array(text)[s] == "1"
                #expect(states.held[1][s] == flag, "\(text) slot \(s)")
            }
            #expect(states.held[1][4...].allSatisfy { !$0 }, "past the loop")
            #expect(states.held[0] == Self.states(run.target, run.level).held[0], "the other dials keep theirs")
        }
        // The slot in use raises a sector inside its cap (top faces of clarify.json, tier 0).
        let look: TimeglassLook = try Self.look(0)
        let top: RGB = RGB(0, 1, 0)
        for part in [PartClass.sectorHeld, .sectorFree] {
            var last: Double = 0
            for use in [0.0, 0.25, 0.5, 0.75, 1.0] {
                let inputs: Inputs = Inputs(colour: Self.colours(0)[0], slotUse: use)
                let y: Double = Self.shown(part, top, Self.authoredView, look, inputs)
                #expect(y > last && y <= Self.cap, "\(part) at \(use): \(y)")
                last = y
            }
        }
    }

    @Test func ptFortyNineIsNotRed() async throws {
        let run: Run = try await Self.run("pt-049")
        #expect(PendulumTimeglassRun.physicalJudge(run.level, run.entry.target) == .synced(tick: 7))
        #expect(run.level.horizon == 8 && run.ticks.count == 9)
        #expect(run.ticks[8].pendulums.map(\.position) == [4, 4], "both bobs on 4 at tick 8")
        for snapshot in run.ticks {
            var presents: [Present] = [Present(tick: snapshot.tick)]
            if snapshot.tick < 8 { presents.append(try Self.present(snapshot.tick, frame: 17, of: 18)) }
            for present in presents {
                let states: States = Self.states(snapshot, run.level, present)
                #expect(states.verdict == 1, "tick \(snapshot.tick): the record stays synced:7")
                for part in snapshot.parts {
                    let coded: Mesh? = try TimeglassPartCodes.coded(part, snapshot: snapshot, level: run.level)
                    for vertex in 0..<part.mesh.positions.count {
                        let code: Int = coded.map { VertexCode.code(uvx: $0.uvs[vertex].x, scale: 16) } ?? 0
                        let name: PartClass = Shading.partClass(kind: part.kind, index: part.index, code: code,
                                                                z: part.mesh.positions[vertex].z, states: states,
                                                                coded: coded != nil)
                        if name == .contact { Issue.record("red at tick \(snapshot.tick) in \(part.kind)") }
                    }
                }
            }
        }
        let last: States = Self.states(run.ticks[8], run.level)
        #expect(Array(last.onMark[0..<2]) == [1, 0], "one mark lit at tick 8 (run_all.py)")
        for k in 0..<2 {
            #expect(Shading.partClass(kind: .verdict, index: 0, code: k, z: 0, states: last) == .ringSynced)
        }
    }

    @Test func brokenCodesFallBackSafely() async throws {
        let run: Run = try await Self.run("pt-081")
        let level: Level = run.level
        let look: TimeglassLook = try Self.look(0)
        let front: RGB = RGB(0, 0, 1)
        let kinds: [(TimeglassPartKind, Int)] = [(.marks, 0), (.dial, 2), (.pendulum, 1), (.pendulum, 3), (.cursor, 0),
                                                 (.verdict, 0)]
        let states: States = Self.states(run.target, level)
        for (kind, index) in kinds {
            let name: String = "\(kind.rawValue) \(index)"
            let whole: Part = try Self.part(run.target, kind, index)
            #expect(Self.runsRefusal(whole, run.target, level) == nil)
            #expect(Self.codedRefusal(whole, run.target, level) == nil)
            let cut: (snapshot: Snapshot, part: Part) = try Self.replacing(run.target, kind, index,
                                                                           mesh: Self.droppingLastVertex(whole.mesh))
            let first: LookError? = Self.runsRefusal(cut.part, cut.snapshot, level)
            let second: LookError? = Self.codedRefusal(cut.part, cut.snapshot, level)
            let isNamed: Bool = first == .codes(part: name) && second == .codes(part: name)
            #expect(isNamed, "\(name): \(String(describing: first)), \(String(describing: second))")
            #expect(first?.reasonCode == Self.reasonCode)
            // Another part of the same scene still codes.
            for part in cut.snapshot.parts where !(part.kind == kind && part.index == index) {
                #expect(Self.codedRefusal(part, cut.snapshot, level) == nil, "\(name) leaves \(part.kind) alone")
            }
            // Drawn uncoded, the part has code 0 everywhere and a class that never emits.
            let plain: Mesh = VertexCode.uncoded(cut.part.mesh)
            for uv in plain.uvs { #expect(VertexCode.code(uvx: uv.x, scale: 16) == 0) }
            let part: PartClass = Shading.partClass(kind: kind, index: index, code: 0, z: 1, states: states,
                                                    coded: false)
            let loud: Inputs = Inputs(colour: Self.colours(4)[0], presence: 1, onMark: 1, slotUse: 1, ghostGlow: 1.2)
            #expect(Self.shown(part, front, front, look, loud) <= Self.cap + 1e-12, "\(name) uncoded: \(part)")
            let moving: States = Self.states(run.ticks[0], level, try Self.present(0, frame: 9, of: 18))
            for code in 0...4 {
                let spot: RGB = RGB(0.3, 0.8, 1.1)
                let kept = Shading.deformed(kind: kind, index: index, code: code, position: spot, normal: front,
                                            states: moving, coded: false)
                #expect(kept.position == spot && kept.normal == front, "\(name) uncoded is not deformed")
            }
        }
        // A dial's records text of another form is refused, not guessed.
        for text in ["", "011", "01101", "01x0", "0110m", "0110ll", "l0110"] {
            let bad: (snapshot: Snapshot, part: Part) = try Self.replacing(run.target, .dial, 2, records: text)
            #expect(Self.runsRefusal(bad.part, bad.snapshot, level) == .codes(part: "dial 2"), "\"\(text)\"")
            #expect(Self.codedRefusal(bad.part, bad.snapshot, level) == .codes(part: "dial 2"), "\"\(text)\"")
        }
        let good: (snapshot: Snapshot, part: Part) = try Self.replacing(run.target, .dial, 2, records: "0110l")
        #expect(Self.runsRefusal(good.part, good.snapshot, level) == nil, "flags and an l")
    }

    // MARK: T-R03G1905-023 — motion

    /// Frame pairs and direction-of-travel mismatches of the 674 steps per N 16 … 20 (64,030 and 5,794 in all).
    static let framePairs: [Int] = [11_458, 12_132, 12_806, 13_480, 14_154]
    static let travelMismatches: [Int] = [858, 1_090, 1_452, 1_394, 1_000]

    /// Whether two state values hold the same bits in every number a step moves.
    static func sameBits(_ a: States, _ b: States) -> Bool {
        guard a == b, a.present.tau.bitPattern == b.present.tau.bitPattern,
              a.slide.bitPattern == b.slide.bitPattern, a.turn.bitPattern == b.turn.bitPattern else { return false }
        for k in 0..<a.rods.count {
            for i in 0..<4 where a.rods[k][i].bitPattern != b.rods[k][i].bitPattern { return false }
        }
        return true
    }

    @Test(arguments: 16...20) func transitionsAreReversible(length n: Int) async throws {
        var pairs: Int = 0
        var mismatches: Int = 0
        var travel: Int = 0
        var steps: Int = 0
        for run in try await Self.runs() {
            for a in 0..<run.level.horizon {
                steps += 1
                for i in 0...n {
                    pairs += 1
                    let forward: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: i, length: n))
                    let backward: TickBlend = try #require(TickBlend(from: a + 1, to: a, frame: n - i, length: n))
                    let there: Present = Present(blend: forward)
                    let back: Present = Present(blend: backward)
                    let one: States = Self.states(run.ticks[there.tick], run.level, there)
                    let two: States = Self.states(run.ticks[back.tick], run.level, back)
                    if there != back || !Self.sameBits(one, two) { mismatches += 1 }
                    if i == 0 || i == n { #expect(there == Present(tick: i == 0 ? a : a + 1), "a step ends at rest") }
                    // The rejected form: from the upper tick towards the lower one, by the backward frame.
                    let naive: Double = Double(a + 1) - ease(Double(n - i) / Double(n), .sine, .inOut)
                    if naive != Double(a) + ease(Double(i) / Double(n), .sine, .inOut) { travel += 1 }
                }
            }
        }
        #expect(steps == 674 && pairs == Self.framePairs[n - 16], "\(steps) steps, \(pairs) pairs")
        #expect(mismatches == 0, "\(mismatches) of \(pairs) pairs differ")
        #expect(travel == Self.travelMismatches[n - 16], "the travel form differs in \(travel)")
        print("PROBE pt-reversible N \(n) pairs \(pairs) mirrored \(mismatches) travel \(travel)")
    }

    /// The codes of a part, vertex by vertex.
    static func codes(_ part: Part, _ snapshot: Snapshot, _ level: Level) throws -> [Int] {
        let coded: Mesh = try #require(try TimeglassPartCodes.coded(part, snapshot: snapshot, level: level))
        var out: [Int] = []
        out.reserveCapacity(coded.uvs.count)
        for uv in coded.uvs { out.append(VertexCode.code(uvx: uv.x, scale: 16)) }
        return out
    }

    @Test func deformedCentresMeetTheNextSnapshot() async throws {
        var problems: Problems = Problems()
        var steps: Int = 0
        var compared: Int = 0
        for run in try await Self.runs() {
            let level: Level = run.level
            for a in 0..<level.horizon {
                steps += 1
                let here: Snapshot = run.ticks[a]
                let next: Snapshot = run.ticks[a + 1]
                let states: States = Self.states(here, level, try Self.lastInstant(a))
                #expect(states.present.share < 1 && states.present.share > 1 - 1e-12)
                for k in 0..<level.pendulumCount {
                    let part: Part = try Self.part(here, .pendulum, k)
                    let goal: Part = try Self.part(next, .pendulum, k)
                    let codes: [Int] = try Self.codes(part, here, level)
                    for v in 0..<codes.count where codes[v] != 1 {
                        let moved = Shading.deformed(kind: .pendulum, index: k, code: codes[v],
                                                     position: Self.simd(part.mesh.positions[v]),
                                                     normal: Self.simd(part.mesh.normals[v]), states: states)
                        compared += 1
                        if !(Self.difference(moved.position, Self.simd(goal.mesh.positions[v])) <= 1e-12)
                            || moved.normal != Self.simd(part.mesh.normals[v]) {
                            problems.add("\(level.id) step \(a) pendulum \(k) vertex \(v): \(moved.position)")
                        }
                    }
                }
                let cursor: Part = try Self.part(here, .cursor)
                let goal: Part = try Self.part(next, .cursor)
                let codes: [Int] = try Self.codes(cursor, here, level)
                let angle: Double = 2 * Double.pi * Double(a + 1) / Double(level.loop)
                for v in 0..<codes.count {
                    let normal: RGB = Self.simd(cursor.mesh.normals[v])
                    let moved = Shading.deformed(kind: .cursor, index: 0, code: codes[v],
                                                 position: Self.simd(cursor.mesh.positions[v]), normal: normal,
                                                 states: states)
                    compared += 1
                    if codes[v] == 0 {
                        let gap: Double = Self.difference(moved.position, Self.simd(goal.mesh.positions[v]))
                        if !(gap <= 1e-12) || moved.normal != normal { problems.add("\(level.id) step \(a) rail \(v)") }
                        continue
                    }
                    // A pointer is a sphere of 0.05: turned as a whole, its vertices stand off its new centre along
                    // their own turned normals.
                    let x: Double = Double(codes[v] - 1) - Double(level.pendulumCount - 1) / 2
                    let centre: RGB = RGB(x + Self.pointerReach * sin(angle), 0.16,
                                          Self.dialZ - Self.pointerReach * cos(angle))
                    if !(Self.difference(moved.position - centre, Self.unit(moved.normal) * 0.05) <= 1e-12) {
                        problems.add("\(level.id) step \(a) pointer \(codes[v]) vertex \(v): \(moved.position)")
                    }
                }
            }
        }
        #expect(steps == 674 && problems.count == 0, "\(problems.count): \(problems.first)")
        print("PROBE pt-centres steps \(steps) vertices \(compared)")
        // No other part moves.
        let run: Run = try await Self.run("pt-081")
        let states: States = Self.states(run.ticks[0], run.level, try Self.present(0, frame: 7, of: 18))
        let fixed: [TimeglassPartKind] = [.ground, .frame, .marks, .window, .dial, .echoes, .verdict]
        for kind in fixed {
            for code in 0...4 {
                let spot: RGB = RGB(0.2, 1.1, 0.4)
                let kept = Shading.deformed(kind: kind, index: 0, code: code, position: spot, normal: spot,
                                            states: states)
                #expect(kept.position == spot && kept.normal == spot, "\(kind) code \(code) stays as compiled")
            }
        }
    }

    @Test func aSwapMeetsAtTheContactFrame() async throws {
        // Counterexample 1: pt-058's start swaps bobs 0 and 1 between ticks 0 and 1; at frame 9 of 18 both stand at
        // X(4.5) = 1.5, the x of the contact frame.
        let run: Run = try await Self.run("pt-058")
        let level: Level = run.level
        let first: Snapshot = try Compiler.compile(level, schedule: level.startSchedule, tick: 0, tier: 3)
        #expect(first.echoes[0].positions[0...1] == [4, 5] && first.echoes[1].positions[0...1] == [5, 4])
        let states: States = Self.states(first, level, try Self.present(0, frame: 9, of: 18))
        #expect(states.present.share == 0.5 && states.verdict == 2)
        let back: TickBlend = try #require(TickBlend(from: 1, to: 0, frame: 9, length: 18))
        #expect(Self.sameBits(states, Self.states(first, level, Present(blend: back))), "both directions")
        for k in 0..<2 {
            let centre: RGB = RGB(Self.worldX(level, first.pendulums[k].position), Self.bobY, Self.presentZ)
            let moved = Shading.deformed(kind: .pendulum, index: k, code: 2, position: centre, normal: RGB(0, 0, 1),
                                         states: states)
            #expect(Self.difference(moved.position, RGB(1.5, Self.bobY, Self.presentZ)) <= 1e-12, "bob \(k)")
        }
        let frame: Part = try Self.part(first, .verdict)
        var span: Span = Span()
        for p in frame.mesh.positions { span.add(p.x) }
        #expect(abs((span.low + span.high) / 2 - 1.5) <= 1e-12, "the frame stands at \((span.low + span.high) / 2)")
    }

    @Test func rodRadiusIsConstant() async throws {
        // The reach pairs of the 674 steps are among those tested below.
        var reachPairs: Set<SIMD2<Int>> = []
        for run in try await Self.runs() {
            for echo in run.target.echoes {
                let pivot: Int = run.level.pivots[echo.pendulum]
                for a in 0..<run.level.horizon where echo.positions[a] != echo.positions[a + 1] {
                    reachPairs.insert(SIMD2<Int>(echo.positions[a] - pivot, echo.positions[a + 1] - pivot))
                }
            }
        }
        #expect(reachPairs.count == 12, "\(reachPairs.count) reach pairs")
        // Rods of every row from pivot 11 of the wide level, with its record rewritten to reach d and one step on.
        let wide: Level = try Self.wideLevel()
        let base: Snapshot = try Compiler.compile(wide, schedule: wide.startSchedule, tick: 0, tier: 3)
        let pivotX: Double = Self.worldX(wide, 11)
        var problems: Problems = Problems()
        var tested: Set<SIMD2<Int>> = []
        var sides: Int = 0
        var worst: Double = 0
        for d in -6...6 {
            for way in [-1, 1] {
                tested.insert(SIMD2<Int>(d, d + way))
                var echoes: [TimeglassEchoRecord] = base.echoes
                var positions: [Int] = echoes[1].positions
                positions[0] = 11 + d
                positions[1] = 11 + d + way
                echoes[1] = TimeglassEchoRecord(pendulum: 1, positions: positions, held: echoes[1].held)
                let snapshot: Snapshot = Self.changed(base, echoes: echoes)
                var presents: [Present] = [try Self.lastInstant(0)]
                for i in 0..<18 { presents.append(try Self.present(0, frame: i, of: 18)) }
                for row in 0...3 {
                    let mesh: Mesh = try Compiler.pendulumMesh(wide, pendulum: 1, position: 11 + d,
                                                               detail: TimeglassSceneDetail.table[row])
                    let from: Int = Self.shadowVertices[row]
                    let pivot: RGB = RGB(pivotX, Self.pivotY, Self.presentZ)
                    let foot: RGB = RGB(pivotX + Double(d), Self.bobY, Self.presentZ)
                    for present in presents {
                        let states: States = Self.states(snapshot, wide, present)
                        let end: RGB = foot + RGB(Double(way) * present.share, 0, 0)
                        let axis: RGB = Self.unit(end - pivot)
                        for v in from..<(from + Self.capsuleVertices[row]) {
                            let place: RGB = Self.simd(mesh.positions[v])
                            let normal: RGB = Self.simd(mesh.normals[v])
                            let before: Double = Self.distance(place, from: pivot, to: foot)
                            let moved = Shading.deformed(kind: .pendulum, index: 1, code: 1, position: place,
                                                         normal: normal, states: states)
                            let after: Double = Self.distance(moved.position, from: pivot, to: end)
                            worst = max(worst, abs(after - before))
                            let name: String = "reach \(d) by \(way) row \(row) share \(present.share) vertex \(v)"
                            if !(abs(after - before) <= 1e-12) { problems.add("\(name): \(before) became \(after)") }
                            if moved.position.y != place.y || moved.position.z != place.z {
                                problems.add("\(name) left its height or depth")
                            }
                            guard before > Self.rodRadius - 1e-9 else { continue }
                            // On the side the surface stays a cylinder: a normal pointing away from the old axis
                            // must point away from the new one.
                            sides += 1
                            if !(abs(after - 0.03) <= 1e-12) { problems.add("\(name): side at \(after)") }
                            let oldAxis: RGB = Self.unit(foot - pivot)
                            let arm: RGB = place - pivot
                            let away: RGB = (arm - oldAxis * Self.dot(arm, oldAxis)) / Self.rodRadius
                            let turned = Shading.deformed(kind: .pendulum, index: 1, code: 1, position: place,
                                                          normal: away, states: states)
                            let offset: RGB = moved.position - pivot
                            let radial: RGB = (offset - axis * Self.dot(offset, axis)) / Self.rodRadius
                            if !(Self.difference(Self.unit(turned.normal), radial) <= 1e-9) {
                                problems.add("\(name): normal \(turned.normal), radial \(radial)")
                            }
                            // The compiled normal (its rings are smoothed into the caps) stays perpendicular to what
                            // the step makes of its own tangents.
                            let side: RGB = abs(normal.x) < 0.7 ? RGB(1, 0, 0) : RGB(0, 1, 0)
                            let first: RGB = Self.unit(side - normal * Self.dot(side, normal))
                            for tangent in [first, Self.cross(normal, first)] {
                                let beside = Shading.deformed(kind: .pendulum, index: 1, code: 1,
                                                              position: place + tangent * 0.01, normal: normal,
                                                              states: states)
                                let along: RGB = Self.unit(beside.position - moved.position)
                                let tilt: Double = Self.dot(along, Self.unit(moved.normal))
                                if !(abs(tilt) <= 1e-9) { problems.add("\(name): tangent tilted by \(tilt)") }
                            }
                        }
                    }
                }
            }
        }
        #expect(tested.isSuperset(of: reachPairs), "every reach pair of the curriculum is tested")
        #expect(problems.count == 0 && sides > 0, "\(problems.count): \(problems.first)")
        print("PROBE pt-rod side vertices \(sides) worst \(worst)")
    }

    @Test func cameraIsTheSameAtEveryTick() async throws {
        var ticks: Int = 0
        for run in try await Self.runs() {
            let first: Snapshot = run.ticks[0]
            let camera: OrbitCamera = Compiler.camera(first)
            for snapshot in run.ticks + [run.start] {
                ticks += 1
                #expect(snapshot.boundsCentre == first.boundsCentre, "\(run.level.id) tick \(snapshot.tick)")
                #expect(snapshot.boundsRadius == first.boundsRadius, "\(run.level.id) tick \(snapshot.tick)")
                #expect(Compiler.camera(snapshot) == camera, "\(run.level.id) tick \(snapshot.tick)")
            }
        }
        #expect(ticks == 874, "774 ticks of the targets and 100 starts: \(ticks)")
    }

    /// `entry` with its variety values replaced.
    static func entry(_ entry: Entry, variety: [String: Double]) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
              attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
              moves: entry.moves, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: variety)
    }

    @Test func varietySweep() throws {
        let look: TimeglassLook = try Self.look(0)
        let entries: [Entry] = try Self.entries()
        #expect(entries.count == 100)
        var lengths: [Int] = [0, 0, 0, 0, 0]
        var beats: Span = Span()
        for entry in entries {
            let glow: Double = try #require(entry.variety["ghostGlow"])
            let opacity: Double = try #require(entry.variety["echoOpacity"])
            let pace: Double = try #require(entry.variety["swingPace"])
            let variety: Variety = try Variety(ghostGlow: glow, echoOpacity: opacity, swingPace: pace)
            #expect(Variety(entry: entry) == variety, "\(entry.level.id): the stored variety is accepted")
            #expect(variety.ghostGlow == glow && variety.echoOpacity == opacity && variety.swingPace == pace)
            let n: Int = look.transitionLength(variety: variety)
            #expect(n == Int((18 / pace).rounded()) && n >= 16 && n <= 20, "\(entry.level.id): N \(n)")
            if n >= 16 && n <= 20 { lengths[n - 16] += 1 }
            let period: Int = look.beatPeriod(variety: variety)
            #expect(period == Int((240 / pace).rounded()), "\(entry.level.id): period \(period)")
            beats.add(Double(period))
            for tier in 1...3 {
                let other: TimeglassLook = try Self.look(tier)
                #expect(other.transitionLength(variety: variety) == n && other.beatPeriod(variety: variety) == period)
            }
        }
        #expect(lengths == [4, 33, 28, 24, 11], "levels per N 16 … 20: \(lengths)")
        #expect(beats.low == 218 && beats.high == 265, "stored periods \(beats)")
        let slow: Variety = try Variety(ghostGlow: 0.8, echoOpacity: 0.85, swingPace: 0.9)
        let fast: Variety = try Variety(ghostGlow: 1.2, echoOpacity: 1.15, swingPace: 1.1)
        #expect(look.beatPeriod(variety: slow) == 267 && look.beatPeriod(variety: fast) == 218)
        #expect(look.transitionLength(variety: slow) == 20 && look.transitionLength(variety: fast) == 16)
        #expect(look.transitionLength(variety: .neutral) == 18 && look.beatPeriod(variety: .neutral) == 240)
        // The fixtures' table: N and beat period at each level's own pace.
        let ids: [String] = ["pt-001", "pt-021", "pt-041", "pt-061", "pt-081", "pt-058", "pt-049", "pt-093", "pt-008",
                             "pt-033"]
        let wanted: [SIMD2<Int>] = [
            SIMD2<Int>(18, 236), SIMD2<Int>(17, 226), SIMD2<Int>(19, 249), SIMD2<Int>(18, 246), SIMD2<Int>(19, 251),
            SIMD2<Int>(17, 228), SIMD2<Int>(17, 228), SIMD2<Int>(19, 257), SIMD2<Int>(17, 224), SIMD2<Int>(18, 241),
        ]
        for i in 0..<ids.count {
            let variety: Variety = Variety(entry: try Self.entry(ids[i]))
            let got: SIMD2<Int> = SIMD2<Int>(look.transitionLength(variety: variety), look.beatPeriod(variety: variety))
            #expect(got == wanted[i], "\(ids[i]): \(got)")
        }
        // A scaled length never falls into 1 … 15, and 0 stays a cut.
        var fields: LookFields = LookFields(look)
        fields.transitionFrames = 16
        #expect(try fields.make().transitionLength(variety: fast) == 16)
        fields.transitionFrames = 0
        #expect(try fields.make().transitionLength(variety: fast) == 0)
        #expect(try fields.make().transitionLength(variety: slow) == 0)
        // Refusals: a non-finite value first, then the first value out of range.
        #expect(Self.varietyRefusal(1.3, 1, 1) == .range(field: "variety.ghostGlow", value: 1.3))
        #expect(Self.varietyRefusal(0.79, 1, 1) == .range(field: "variety.ghostGlow", value: 0.79))
        #expect(Self.varietyRefusal(1, 0.84, 1) == .range(field: "variety.echoOpacity", value: 0.84))
        #expect(Self.varietyRefusal(1, 1.16, 1) == .range(field: "variety.echoOpacity", value: 1.16))
        #expect(Self.varietyRefusal(1, 1, 0.89) == .range(field: "variety.swingPace", value: 0.89))
        #expect(Self.varietyRefusal(1, 1, 1.11) == .range(field: "variety.swingPace", value: 1.11))
        #expect(Self.varietyRefusal(2, 2, 2) == .range(field: "variety.ghostGlow", value: 2))
        #expect(Self.isRange(Self.varietyRefusal(2, 1, .nan), "variety.swingPace", .nan), "the NaN is named first")
        #expect(Self.varietyRefusal(1, .infinity, 1) == .range(field: "variety.echoOpacity", value: .infinity))
        #expect(Self.varietyRefusal(1.3, 1, 1)?.reasonCode == Self.reasonCode)
        // Neutral: outside the curriculum, for a missing value and for a refused one.
        let ones: Variety = try Variety(ghostGlow: 1, echoOpacity: 1, swingPace: 1)
        #expect(Variety.neutral == ones)
        #expect(Variety(entry: nil) == .neutral)
        let refused: [String: Double] = ["ghostGlow": 1.3, "echoOpacity": 1.1, "swingPace": 1]
        let missing: [String: Double] = ["ghostGlow": 1.1, "echoOpacity": 1.1]
        let broken: [String: Double] = ["ghostGlow": 1.1, "echoOpacity": .nan, "swingPace": 1.05]
        for values in [refused, missing, broken, [:]] {
            #expect(Variety(entry: Self.entry(entries[0], variety: values)) == .neutral, "\(values)")
        }
    }

    @Test func reducedMotionCuts() async throws {
        // A cut is a present at rest. The drawing cuts when no blend exists: jumps, N = 0 and bad frames.
        for (from, to) in [(0, 2), (2, 0), (3, 3), (5, 1)] {
            #expect(TickBlend(from: from, to: to, frame: 1, length: 18) == nil, "\(from) to \(to) is no step")
        }
        #expect(TickBlend(from: 0, to: 1, frame: 0, length: 0) == nil, "N = 0 cuts")
        #expect(Present(tick: 4).share == 0 && Present(tick: 4).tau == 4)
        for run in try await Self.runs() where Self.stillIDs.contains(run.level.id) || run.level.id == "pt-033" {
            let level: Level = run.level
            for a in 0...level.horizon {
                let snapshot: Snapshot = run.ticks[a]
                let rest: States = Self.states(snapshot, level)
                #expect(rest.slide == 0 && rest.turn == 0 && rest.present == Present(tick: a))
                for k in 0..<4 {
                    #expect(rest.rods[k].z == 0 && rest.rods[k].w == 1, "\(level.id) tick \(a): rod \(k) at rest")
                }
                for (kind, index) in [(TimeglassPartKind.pendulum, 0), (.cursor, 0)] {
                    let part: Part = try Self.part(snapshot, kind, index)
                    let codes: [Int] = try Self.codes(part, snapshot, level)
                    for v in 0..<codes.count {
                        let place: RGB = Self.simd(part.mesh.positions[v])
                        let normal: RGB = Self.simd(part.mesh.normals[v])
                        let kept = Shading.deformed(kind: kind, index: index, code: codes[v], position: place,
                                                    normal: normal, states: rest)
                        #expect(kept.position == place && kept.normal == normal, "\(kind) at rest")
                    }
                }
                // A present of another tick, or a share after the horizon, is drawn at rest on the snapshot's tick.
                for other in [a - 1, a + 1] where other >= 0 {
                    let odd: States = Self.states(snapshot, level, try Self.present(other, frame: 6, of: 18))
                    #expect(odd == rest, "\(level.id): a present of tick \(other) on the scene of \(a)")
                }
                if a == level.horizon {
                    let past: States = Self.states(snapshot, level, try Self.present(a, frame: 6, of: 18))
                    #expect(past == rest, "\(level.id): no step after the horizon")
                }
            }
        }
        // At the held beat 0 nothing breathes; the pulse stands still.
        for tier in 0...3 {
            #expect(Shading.breath(look: try Self.look(tier), beat: 0, period: 240) == 1)
        }
    }

    @Test func reducedFlashingHalvesTheGlow() throws {
        for tier in 0...2 {
            let look: TimeglassLook = try Self.look(tier)
            let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(reduced.passes.first?.params["intensity"]?.first)
            #expect(full == Self.glowIntensities[tier] && half == full / 2, "tier \(tier): \(full), \(half)")
            #expect(graph.passes.count == 1 && reduced.passes.count == 2, "tier \(tier): one pass appended")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(limit.type == "flashLimit" && limit.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(reduced.output == GlowSetting.flashLimitOutput, "tier \(tier): the limit is the output")
            for name in ["threshold", "knee", "radius", "quality"] {
                #expect(graph.passes[0].params[name] == reduced.passes[0].params[name], "tier \(tier): \(name) kept")
            }
        }
        let last: TimeglassLook = try Self.look(3)
        #expect(last.glowGraph(reduceFlashing: true) == nil && last.glowGraph(reduceFlashing: false) == nil)
    }

    @Test func noShiftWhenHeld() async throws {
        var heldSteps: Int = 0
        var freeSteps: Int = 0
        for run in try await Self.runs() {
            let level: Level = run.level
            let readout: TimeglassReadout = PendulumTimeglassRun.readout(level, run.entry.target)
            for a in 0..<level.horizon {
                for i in [1, 9, 17] {
                    let present: Present = try Self.present(a, frame: i, of: 18)
                    let states: States = Self.states(run.ticks[a], level, present)
                    for k in 0..<level.pendulumCount {
                        let shift: Double = states.rods[k].z
                        let name: String = "\(level.id) step \(a) pendulum \(k)"
                        guard readout.ticks[a + 1].held[k] else {
                            freeSteps += i == 9 ? 1 : 0
                            #expect(abs(abs(shift) - present.share) <= 1e-12, "\(name): a free bob moves one position")
                            continue
                        }
                        heldSteps += i == 9 ? 1 : 0
                        #expect(shift == 0 && states.rods[k].w == 1, "\(name): held, yet \(shift)")
                        for code in 0...3 {
                            let spot: RGB = RGB(0.31, 1.2, 1.02)
                            let kept = Shading.deformed(kind: .pendulum, index: k, code: code, position: spot,
                                                        normal: spot, states: states)
                            #expect(kept.position == spot && kept.normal == spot, "\(name) code \(code)")
                        }
                    }
                }
            }
        }
        #expect(heldSteps == 856 && freeSteps == 720, "\(heldSteps) held and \(freeSteps) free steps")
    }

    // MARK: T-R03G1905-027 — table, encoding, refusals and glow

    @Test func standardTableHasFourTiers() throws {
        let table: TimeglassLookTable = TimeglassLookTable.standard
        try #require(table.looks.count == 4)
        #expect(table.looks.count == TimeglassSceneDetail.table.count, "one look per detail row")
        let fields: [NumberField] = Self.numberFields()
        #expect(fields.count == 26)
        for tier in 0...3 {
            let look: TimeglassLook = table.looks[tier]
            let found: TimeglassLook = try Self.look(tier)
            #expect(found == look && look.tier == tier, "tiers in order")
            let values: LookFields = LookFields(look)
            let again: TimeglassLook = try values.make()
            #expect(again == look, "tier \(tier) passes its own checks")
            for field in fields {
                let got: Double = values[keyPath: field.path]
                #expect(got == field.values[tier] && field.range.contains(got), "tier \(tier) \(field.name): \(got)")
            }
            #expect(look.beatPeriod == 240 && look.transitionFrames == 18)
            let light: LitLight = try Self.sharedLight()
            #expect(look.light == light, "the shared light")
            try #require(look.palettes.count == 5 && look.backdrops.count == 5)
            for p in 0..<5 {
                #expect(look.palettes[p].stops == Self.stops[p], "tier \(tier) \(Self.paletteNames[p])")
                #expect(look.backdrops[p].inner == Self.inners[p] && look.backdrops[p].outer == Self.outer)
                #expect(look.backdrops[p].radius == 1 && look.backdrops[p].falloff == 1.5)
            }
            guard tier < 3 else {
                #expect(look.glow == nil, "tier 3 has no glow")
                continue
            }
            let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
            #expect(glow.threshold == 0.55 && glow.knee == 0.5 && glow.intensity == Self.glowIntensities[tier])
            #expect(glow.radius == Self.glowRadii[tier] && glow.quality == Self.glowQualities[tier])
        }
        #expect(Shading.constants == Self.expectedConstants(), "the eighteen constants in encoding order")
        for tier in [-1, 4, 100] {
            #expect(Self.tierRefusal(tier) == .tier(tier) && Self.tierRefusal(tier)?.reasonCode == Self.reasonCode)
        }
    }

    /// The 18 constants of spec §Canonical encoding.
    static func expectedConstants() -> [LookConstant] {
        var out: [LookConstant] = []
        for color in [brass, steel, frosted, sand, slate, red] { out.append(.color(color)) }
        let numbers: [Double] = [lampAlbedo, cap, bedCap, shadowCap, rimPower, rimIntensity, glowThreshold, 0, pivotY,
                                 span, tickPitch, firstZ]
        for value in numbers { out.append(.scalar(value)) }
        return out
    }

    /// The line of `tier`, written from the spec's numbers (not from the look).
    static func tierLine(_ tier: Int) throws -> String {
        var fields: [String] = [String(tier)]
        fields += try sharedLight().encodingFields
        for field in numberFields() { fields.append(LookEncoding.number(field.values[tier])) }
        fields += ["240", "18"]
        for palette in stops {
            for stop in palette { fields.append(LookEncoding.vector(stop)) }
        }
        for inner in inners {
            fields += [LookEncoding.vector(inner), LookEncoding.vector(outer), "1", "1.5"]
        }
        if tier < 3 {
            fields += [LookEncoding.number(0.55), "0.5", LookEncoding.number(glowIntensities[tier])]
            fields += [String(glowRadii[tier]), String(glowQualities[tier])]
        } else {
            fields.append("none")
        }
        return fields.joined(separator: " ") + "\n"
    }

    @Test func linesHaveTheContractShape() throws {
        let table: TimeglassLookTable = TimeglassLookTable.standard
        let lines: [String] = table.lines()
        try #require(lines.count == 6)
        for i in 0..<6 {
            #expect(lines[i].hasSuffix("\n") && lines[i].filter { $0 == "\n" }.count == 1, "line \(i) ends in one LF")
            let count: Int = lines[i].dropLast().split(separator: " ", omittingEmptySubsequences: false).count
            #expect(count == Self.lineFields[i], "line \(i): \(count) fields")
        }
        #expect(lines[0] == "pt-look 1\n")
        #expect(lines[1] == LookEncoding.constantsLine(Self.expectedConstants()))
        for tier in 0...3 {
            let want: String = try Self.tierLine(tier)
            #expect(lines[tier + 2] == want, "tier \(tier) field by field")
        }
        #expect(table.encoded() == lines.joined(), "no separator")
        let digest: String = table.digest
        print("PROBE pt-look-digest \(digest)")
        print("PROBE pt-look-digest-model \(Self.modelLookDigest)")
        #expect(digest.count == 64 && digest == LookEncoding.digest(lines), "SHA-256 of the lines")
        for character in digest { #expect("0123456789abcdef".contains(character)) }
    }

    /// Expects `fields` to be refused as `.range` of `field` with `value`, and counts it.
    static func expectRefused(_ fields: LookFields, _ field: String, _ value: Double, _ count: inout Int) {
        let error: LookError? = fields.refusal
        #expect(isRange(error, field, value), "\(field) \(value): \(String(describing: error))")
        #expect(error?.reasonCode == reasonCode)
        count += error == nil ? 0 : 1
    }

    @Test func invalidLooksAreRefused() throws {
        let good: LookFields = LookFields(try Self.look(0))
        #expect(good.refusal == nil)
        var count: Int = 0
        // Every number below, above and at NaN and infinity; its range ends are accepted.
        for field in Self.numberFields() {
            let bad: [Double] = [field.range.lowerBound - 0.01, field.range.upperBound + 0.01, .nan, .infinity]
            for value in bad {
                var f: LookFields = good
                f[keyPath: field.path] = value
                Self.expectRefused(f, field.name, value, &count)
            }
            for value in [field.range.lowerBound, field.range.upperBound] {
                var f: LookFields = good
                f[keyPath: field.path] = value
                if field.name == "filmMin" && value == 1_000 { continue }
                if field.name == "filmMax" && value == 100 { continue }
                #expect(f.refusal == nil, "\(field.name) \(value): \(String(describing: f.refusal))")
            }
        }
        #expect(count == 104, "26 numbers, four refusals each: \(count)")
        var f: LookFields = good
        for tier in [-1, 4] {
            f.tier = tier
            #expect(f.refusal == .tier(tier) && f.refusal?.reasonCode == Self.reasonCode)
        }
        // The film's ends in order: equal and reversed are refused with filmMin's value.
        for (low, high) in [(480.0, 480.0), (600.0, 500.0), (1_000.0, 480.0), (240.0, 100.0)] {
            f = good
            f.filmMin = low
            f.filmMax = high
            Self.expectRefused(f, "filmOrder", low, &count)
        }
        f = good
        f.pulseAmplitude = 0.3
        f.rhythmAmplitude = 0.1
        #expect(f.refusal == nil, "0.3 + 0.1 is the limit 0.4 itself")
        for period in [59, 721, 0, -240] {
            f = good
            f.beatPeriod = period
            Self.expectRefused(f, "beatPeriod", Double(period), &count)
        }
        for frames in [-1, 1, 15, 61] {
            f = good
            f.transitionFrames = frames
            Self.expectRefused(f, "transitionFrames", Double(frames), &count)
        }
        for (period, frames) in [(60, 0), (720, 16), (240, 60)] {
            f = good
            f.beatPeriod = period
            f.transitionFrames = frames
            #expect(f.refusal == nil, "\(period) and \(frames) are range ends")
        }
        // Palettes and backdrops: the counts, a palette's stops, a channel above 0.05.
        f = good
        f.palettes.removeLast()
        Self.expectRefused(f, "palettes", 4, &count)
        f.palettes = []
        Self.expectRefused(f, "palettes", 0, &count)
        f = good
        f.backdrops.append(good.backdrops[0])
        Self.expectRefused(f, "backdrops", 6, &count)
        for p in 0..<5 {
            let name: String = Self.paletteNames[p]
            f = good
            f.palettes[p] = try Palette(id: name, name: name, stops: Array(Self.stops[p][0..<3]))
            Self.expectRefused(f, "palette." + name, 3, &count)
            f = good
            var inner: RGB = Self.inners[p]
            inner[p % 3] = 0.06
            f.backdrops[p] = try RadialGradient(inner: inner, outer: Self.outer, radius: 1, falloff: 1.5)
            Self.expectRefused(f, "backdrop." + name + ".inner." + ["r", "g", "b"][p % 3], 0.06, &count)
        }
        f = good
        f.backdrops[3] = try RadialGradient(inner: Self.inners[3], outer: RGB(0, 0, 0.051), radius: 1, falloff: 1.5)
        Self.expectRefused(f, "backdrop.nocturne.outer.b", 0.051, &count)
        f.backdrops[3] = try RadialGradient(inner: RGB(0.05, 0.05, 0.05), outer: Self.outer, radius: 1, falloff: 1.5)
        #expect(f.refusal == nil, "0.05 itself is accepted")
        // A glow whose soft start does not lie above the cap: 0.5 · 0.5 = 0.25 and 0.55 · 0.
        f = good
        f.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0)
        Self.expectRefused(f, "glow.softStart", 0.25, &count)
        f.glow = nil
        #expect(f.refusal == nil, "no glow is a look")
        print("PROBE pt-refusals \(count + 2)")
    }

    @Test func theFirstRefusalIsNamed() throws {
        let good: LookFields = LookFields(try Self.look(0))
        var count: Int = 0
        // Breaks that are tried in pairs, in research D8's order after the numbers.
        let narrow: Palette = try Palette(id: "narrow", name: "narrow", stops: Array(Self.stops[1][0..<3]))
        let bright: RadialGradient = try RadialGradient(inner: RGB(0.2, 0, 0), outer: Self.outer, radius: 1,
                                                        falloff: 1.5)
        let dull: GlowSetting = try GlowSetting(threshold: 0.4, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                                                softStartAbove: 0)
        var stages: [(name: String, value: Double, apply: (inout LookFields) -> Void)] = []
        stages.append((name: "bedAlbedo", value: -0.5, apply: { $0.bedAlbedo = -0.5 }))
        stages.append((name: "ghostLife", value: 25, apply: { $0.ghostLife = 25 }))
        stages.append((name: "rhythmAmplitude", value: 0.2, apply: { $0.rhythmAmplitude = 0.2 }))
        stages.append((name: "filmOrder", value: 500, apply: { $0.filmMin = 500 }))
        stages.append((name: "beatPeriod", value: 59, apply: { $0.beatPeriod = 59 }))
        stages.append((name: "transitionFrames", value: 15, apply: { $0.transitionFrames = 15 }))
        stages.append((name: "palettes", value: 6, apply: { $0.palettes.append($0.palettes[0]) }))
        stages.append((name: "palette.sandglass", value: 3, apply: { $0.palettes[1] = narrow }))
        stages.append((name: "backdrops", value: 6, apply: { $0.backdrops.append($0.backdrops[0]) }))
        stages.append((name: "backdrop.brass.inner.r", value: 0.2, apply: { $0.backdrops[0] = bright }))
        stages.append((name: "glow.softStart", value: 0.2, apply: { $0.glow = dull }))
        for i in 0..<stages.count {
            var late: LookFields = good
            for j in stride(from: stages.count - 1, through: i, by: -1) { stages[j].apply(&late) }
            Self.expectRefused(late, stages[i].name, stages[i].value, &count)
            late.tier = 7
            #expect(late.refusal == .tier(7), "the tier comes first")
        }
        #expect(count == 11)
        // An early value out of range and a late NaN: the NaN is named (analyze A31).
        var f: LookFields = good
        f.bedAlbedo = 2
        f.rhythmAmplitude = .nan
        Self.expectRefused(f, "rhythmAmplitude", .nan, &count)
        f.ghostCurve = -.infinity
        Self.expectRefused(f, "ghostCurve", -.infinity, &count)
    }

    @Test func governorStepsThroughTheTable() throws {
        let table: TimeglassLookTable = TimeglassLookTable.standard
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level)
            #expect(governor.budget == 1.0 / 60 && governor.levelCount == 4 && governor.level == level)
        }
        #expect(try table.governor(level: 1, budget: 1.0 / 30).budget == 1.0 / 30, "the budget is in seconds")
        for level in [-1, 4] {
            #expect(throws: FrameTimeGovernorError.self) { try table.governor(level: level) }
        }
        for budget in [0, -1, .nan, .infinity] {
            #expect(throws: FrameTimeGovernorError.self) { try table.governor(level: 0, budget: budget) }
        }
        // Slow frames walk down every tier once and stop at the last; fast frames walk back up.
        var governor: FrameTimeGovernor = try table.governor(level: 0)
        var visited: [Int] = [try table.look(tier: governor.level).tier]
        for _ in 0..<2_000 {
            let level: Int = governor.step(delta: 0.03)
            if level != visited.last { visited.append(try table.look(tier: level).tier) }
        }
        #expect(visited == [0, 1, 2, 3], "\(visited)")
        for _ in 0..<2_000 {
            let level: Int = governor.step(delta: 0.004)
            if level != visited.last { visited.append(try table.look(tier: level).tier) }
        }
        #expect(visited == [0, 1, 2, 3, 2, 1, 0], "\(visited)")
    }

    @Test func glowBandsClearTheSoftStart() throws {
        let views: [RGB] = Self.faceOn()
        for tier in 0...2 {
            let look: TimeglassLook = try Self.look(tier)
            let glow: GlowSetting = try #require(look.glow)
            #expect(abs(glow.softStart - Self.glowSoftStart) <= 1e-12 && glow.softStart > Self.cap)
            var present: Span = Span()
            var mark: Span = Span()
            var ring: Span = Span()
            var half: Span = Span()
            var halfMark: Span = Span()
            for p in 0..<5 {
                for c in Self.colours(p) {
                    for view in views {
                        mark.add(Self.shown(.markLit, view, view, look, Inputs(colour: c, onMark: 1)))
                        halfMark.add(Self.shown(.markLit, view, view, look, Inputs(colour: c, onMark: 0.5)))
                        ring.add(Self.shown(.ringSynced, view, view, look, Inputs(colour: c)))
                        for opacity in [0.85, 1, 1.15] {
                            let v: Variety = try Variety(ghostGlow: 1, echoOpacity: opacity, swingPace: 1)
                            for glowing in [0.8, 1.2] {
                                // The breath's ends stand at a quarter and three quarters of the beat.
                                for beat in [60, 180] {
                                    let breath: Double = Shading.breath(look: look, beat: beat, period: 240)
                                    var inputs: Inputs = Inputs(colour: c, night: Self.inners[p], presence: 1,
                                                                breath: breath, ghostGlow: glowing)
                                    inputs.weight = Shading.ghostWeight(age: 0, look: look, variety: v)
                                    present.add(Self.shown(.echoPresent, view, view, look, inputs))
                                    inputs.presence = 0.5
                                    inputs.weight = Shading.ghostWeight(age: 0.5, look: look, variety: v)
                                    half.add(Self.shown(.echoPresent, view, view, look, inputs))
                                    inputs.sand = 0.5
                                    half.add(Self.shown(.echoPresent, view, view, look, inputs))
                                }
                            }
                        }
                    }
                }
            }
            for band in [present, mark, ring] {
                #expect(band.low >= Self.glowThreshold && band.high <= Self.glowCeiling, "tier \(tier): \(band)")
            }
            // Model values: a resting present is on the glass side and does not pulse (A1, A2).
            #expect(abs(present.low - 0.60780408367) <= 1e-9 && abs(present.high - 0.9556) <= 1e-9, "\(present)")
            #expect(abs(mark.low - 0.80167912695) <= 1e-9 && abs(mark.high - 0.93) <= 1e-9, "\(mark)")
            #expect(abs(ring.low - 0.70216708040) <= 1e-9 && abs(ring.high - 0.95) <= 1e-9, "\(ring)")
            #expect(half.low >= 0.3541727 && half.high <= 0.6028001, "at half presence: \(half)")
            #expect(abs(halfMark.low - 0.461679127) <= 1e-9 && abs(halfMark.high - 0.59) <= 1e-9, "\(halfMark)")
        }
    }

    @Test func glowGraphsFitTheQuota() throws {
        for tier in 0...2 {
            let look: TimeglassLook = try Self.look(tier)
            for reduce in [false, true] {
                let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: reduce))
                #expect(graph == look.glow?.graph(reduceFlashing: reduce), "tier \(tier): the shared glow's graph")
                for size in [SIMD2<Int>(1_290, 2_796), SIMD2<Int>(2_048, 2_732), SIMD2<Int>(2_732, 2_048)] {
                    _ = try EffectGraphValidator.validate(graph, width: size.x, height: size.y,
                                                          quotaBytes: EffectGraphValidator.defaultQuota)
                }
            }
        }
        #expect(try Self.look(3).glowGraph(reduceFlashing: false) == nil)
    }
}

/// The look-digest pin (tasks.md §RECORD rule). Compared in debug only: a digest is never pinned across optimisers.
@Suite("PendulumTimeglassLookPin") struct PendulumTimeglassLookPinTests {
    /// Prints `PROBE pt-look-digest <hex>` and compares it with the pin; fails while the pin is "RECORD".
    @Test func lookDigestIsPinned() {
        let digest: String = TimeglassLookTable.standard.digest
        print("PROBE pt-look-digest \(digest)")
        #if DEBUG
        #expect(digest == PendulumTimeglassLookTests.pinnedLookDigest, "the pinned look digest")
        #endif
    }
}
