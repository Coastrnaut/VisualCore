// TimeLockLabyrinthLookTests — feature R03-G20-05 T-R03G2005-014, 018, 022, 026 and 030 (agent C)
// (FR-R03G2005-001 … 011; SC-R03G2005-003, 004, 005, 007; spec §State cues, §Surface classes, §Counterexamples 1 … 3;
// research D2 … D8; data-model.md; contracts/look.md, ghost-trail.md, shaders.md §Rules). Host tests of the CPU side of
// the lit look, written from the documents before the sources existed:
// - T-014: every surface class equals its formula composed here from the shared terms; caps; class order; the codes of
//   200 row-0 scenes against the place each vertex lies at; uncoded parts; slats, film and draw order of the panes.
// - T-018: the band rule on every echo vertex; presence, past weight and ghost weight around a present.
// - T-022: states and classes against the rules' own run (`LabyrinthTruth`), the goal, the door spans.
// - T-026: the door's hold, a swap, reversible steps, moved vertices against the next tick, the loop wrap, the camera,
//   the band of the glowing classes.
// - T-030: the table's lines, the refusals and their order, the variety ranges, the tiers; the pin suite.
//
// Expected numbers are literals of the spec and data-model.md or figures of the g2005 model
// (`.autonomy/private/lead-scripts/g2005`, out.txt), never Swift output.
//
// Readings of the documents, stated so that nobody has to guess them:
// - "Bit for bit" is asked where a class is one composition of shared terms. Where the spec multiplies three or more
//   scalars (lintel, both sectors, path echoes) the order of the factors is not written down, so 1e-15 is allowed.
// - Class ratios (`classesKeepTheirOrder`) are taken before the fit, glow bands after it, both as in the model.
// - `tile` and `goalDim` are the unwalked tile and the dark ring: they ignore `walked` and `goal` ("inputs a class does
//   not use are ignored"); a tile or ring on its way is `tileWalked` or `goalLit` with its weight.
// - At rest `indices.y` and `slots.y` name tick a + 1 with weight 0; `indices.y` is clamped at H. At H itself
//   `slots.y` is not asserted: (H + 1) mod L and H mod L both fit the documents, and nothing is drawn from it.
// - The half-presence bound includes the trail pulse at past weight 0.5 (model row "glow half", full normals).
// - A step's end is reached at share 1, which no present holds; frame 9,999,999 of 10,000,000 has share 1 − 2.5e-14, so
//   it lies within 1e-13 of the end and is compared with the next snapshot within 1e-12.
// - "amplitudeSum" cannot fire: the largest pulse 0.3 and the largest rhythm 0.1 add up to the limit 0.4.
//
// All ticks of the 200 pattern sets (start and target of 100 levels) are compiled once per process on detail row 3; the
// row-0 focus scenes are compiled and read inside one parallel walk and not kept.
//
// Pin: `pinnedLookDigest` is "RECORD" until two agreeing host runs have printed the digest; while it is, the pin suite
// prints the digest and fails. The digest is compared in `#if DEBUG` only.
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import TimeLockLabyrinthScene

/// The look tests of Time-Lock Labyrinth (R03-G20-05): twin, codes, echoes, states, motion, table and refusals. Every
/// member is deterministic.
@Suite("TimeLockLabyrinthLookTests") struct TimeLockLabyrinthLookTests {
    typealias Entry = LabyrinthCurriculumEntry
    typealias Level = TimeLockLabyrinthLevel
    typealias Snapshot = LabyrinthSceneSnapshot
    typealias Part = LabyrinthScenePart
    typealias Compiler = TimeLockLabyrinthSceneCompiler
    typealias Scene = TimeLockLabyrinthSceneTests
    typealias Fixtures = LabyrinthSceneFixtures
    typealias Expected = LabyrinthExpectedScene
    typealias Shading = LabyrinthShading
    typealias PartClass = LabyrinthPartClass
    typealias Codes = LabyrinthPartCodes
    typealias States = LabyrinthStateUniforms
    typealias Present = LabyrinthPresent
    typealias Inputs = LabyrinthShadeInputs
    typealias Variety = LabyrinthVariety
    typealias Values = LabyrinthLookValues
    typealias LookError = LabyrinthLookError
    typealias RGB = SIMD3<Double>
    typealias Plan = SIMD2<Double>
    typealias Sight = (normal: RGB, view: RGB)
    typealias Shade = (partClass: PartClass, inputs: Inputs)

    /// The pinned digest of `LabyrinthLookTable.standard`; read by the pin suite only.
    static let pinnedLookDigest: String = "87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64"
    /// The model's prediction of the digest (out.txt), printed beside the Swift digest and never compared.
    static let modelLookDigest: String = "87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64"

    // MARK: Constants (spec §Input schema)

    static let reasonCode: String = "r3-g20.look"
    static let brass: RGB = RGB(0.78, 0.56, 0.24)
    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    static let slate: RGB = RGB(0.10, 0.11, 0.13)
    static let red: RGB = RGB(1.0, 0.20, 0.15)
    static let stone: RGB = RGB(0.62, 0.58, 0.50)
    static let lampAlbedo: Double = 0.30
    static let cap: Double = 0.25
    static let bedCap: Double = 0.07
    static let paneCap: Double = 0.20
    static let closedCap: Double = 0.1625
    static let glowFloor: Double = 0.55
    static let glowCeiling: Double = 0.96
    /// The palettes in encoding order: sRGB stops, backdrop inners and the shared outer colour.
    static let paletteNames: [String] = ["brass", "verdigris", "ember", "nocturne", "aurora"]
    static let stops: [[RGB]] = [
        [RGB(1.00, 0.93, 0.72), RGB(0.96, 0.70, 0.30), RGB(0.46, 0.72, 0.80), RGB(0.80, 0.48, 0.36),
         RGB(0.66, 0.78, 0.52)],
        [RGB(0.90, 1.00, 0.86), RGB(0.40, 0.86, 0.70), RGB(0.90, 0.66, 0.42), RGB(0.62, 0.66, 0.92),
         RGB(0.88, 0.84, 0.58)],
        [RGB(1.00, 0.88, 0.66), RGB(1.00, 0.52, 0.26), RGB(0.50, 0.70, 0.90), RGB(0.78, 0.56, 0.84),
         RGB(0.62, 0.82, 0.62)],
        [RGB(0.96, 0.95, 0.84), RGB(0.58, 0.70, 1.00), RGB(0.90, 0.72, 0.48), RGB(0.52, 0.84, 0.80),
         RGB(0.86, 0.60, 0.76)],
        [RGB(0.94, 1.00, 0.90), RGB(0.44, 0.95, 0.72), RGB(0.72, 0.66, 1.00), RGB(1.00, 0.76, 0.54),
         RGB(0.90, 0.56, 0.80)],
    ]
    static let inners: [RGB] = [
        RGB(0.034, 0.024, 0.010), RGB(0.008, 0.026, 0.020), RGB(0.036, 0.016, 0.008), RGB(0.008, 0.012, 0.030),
        RGB(0.006, 0.024, 0.022),
    ]
    static let outer: RGB = RGB(0.002, 0.002, 0.004)
    /// The tier table (spec §Input schema).
    static let filmShares: [Double] = [0.40, 0.40, 0.25, 0]
    static let pulseAmplitudes: [Double] = [0.20, 0.20, 0.12, 0]
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    static let lineFields: [Int] = [2, 27, 179, 179, 179, 175]
    /// The five still levels (tasks.md §Fixtures).
    static let stillIDs: [String] = ["tl-001", "tl-021", "tl-041", "tl-061", "tl-081"]

    // MARK: Helpers — colour

    /// Rec. 709 luminance, written out.
    static func luminance(_ c: RGB) -> Double { 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z }

    static func dot(_ a: RGB, _ b: RGB) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }

    static func unit(_ v: RGB) -> RGB { v / dot(v, v).squareRoot() }

    static func simd(_ v: Vec3) -> RGB { RGB(v.x, v.y, v.z) }

    /// The largest channel difference of two vectors; infinity when a channel is not finite.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        let d: RGB = a - b
        guard d.x.isFinite, d.y.isFinite, d.z.isFinite else { return .infinity }
        return max(abs(d.x), abs(d.y), abs(d.z))
    }

    static func isFinite(_ c: RGB) -> Bool { c.x.isFinite && c.y.isFinite && c.z.isFinite }

    /// The linear colour of an sRGB one (IEC 61966-2-1), written out.
    static func linear(_ c: RGB) -> RGB {
        var out: RGB = .zero
        for k in 0..<3 {
            let x: Double = c[k]
            out[k] = x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
        }
        return out
    }

    /// The luminance a pixel of `shade` shows: after the shared fit.
    static func shown(_ shade: Shade, _ sight: Sight, _ look: LabyrinthLook) -> Double {
        luminance(LitShading.fitted(raw(shade, sight, look)))
    }

    /// The twin's linear colour of `shade`.
    static func raw(_ shade: Shade, _ sight: Sight, _ look: LabyrinthLook) -> RGB {
        Shading.linear(class: shade.partClass, normal: sight.normal, toViewer: sight.view, look: look,
                       inputs: shade.inputs)
    }

    /// The authored view direction (yaw 0.6, pitch 0.35).
    static var authoredView: RGB { RGB(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6)) }

    /// The model's four views: the authored camera, front, side and top.
    static func views() -> [RGB] { [authoredView, RGB(0, 0, 1), RGB(1, 0, 0), RGB(0, 1, 0)] }

    /// The model's visible (normal, view) pairs: every `step`-th of 256 Fibonacci normals per view with n · v > 0.
    static func sights(step: Int) -> [Sight] {
        let golden: Double = Double.pi * (3 - 5.0.squareRoot())
        var out: [Sight] = []
        for view in views() {
            var i: Int = 0
            while i < 256 {
                let y: Double = 1 - 2 * (Double(i) + 0.5) / 256
                let r: Double = max(0, 1 - y * y).squareRoot()
                let a: Double = golden * Double(i)
                let normal: RGB = RGB(r * cos(a), y, r * sin(a))
                if dot(normal, view) > 0 { out.append((normal: normal, view: view)) }
                i += step
            }
        }
        return out
    }

    /// The lowest and highest value seen.
    struct Span: Sendable {
        var low: Double = .infinity
        var high: Double = -.infinity

        mutating func add(_ value: Double) {
            low = value.isNaN ? -.infinity : min(low, value)
            high = value.isNaN ? .infinity : max(high, value)
        }
    }

    /// Problems found by a sweep: the count and the first eight.
    struct Problems: Sendable {
        var count: Int = 0
        var first: [String] = []

        mutating func add(_ text: @autoclosure () -> String) {
            count += 1
            if first.count < 8 { first.append(text()) }
        }

        mutating func merge(_ other: Problems) {
            count += other.count
            for text in other.first where first.count < 8 { first.append(text) }
        }
    }

    // MARK: Helpers — looks and shade cases

    static func look(_ tier: Int) throws -> LabyrinthLook { try LabyrinthLookTable.standard.look(tier: tier) }

    /// A resting point of palette `p` with every input written out, so that no default is taken for granted.
    static func point(_ look: LabyrinthLook, _ p: LabyrinthPalette, stop: Int = 2) -> Inputs {
        var inputs: Inputs = Inputs(look: look, palette: p, stop: stop)
        inputs.walked = 0
        inputs.goal = 0
        inputs.openness = 0
        inputs.slotUse = 0
        inputs.presence = 0
        inputs.weight = 1
        inputs.past = 0
        inputs.pulse = 1
        inputs.breath = 1
        inputs.doorGlow = 1
        inputs.bright = true
        inputs.filmThickness = 360
        return inputs
    }

    /// Every shade of a class that must not glow, at the ends of its inputs, for palette `p`.
    static func cappedShades(_ look: LabyrinthLook, _ p: LabyrinthPalette) -> [Shade] {
        let rest: Inputs = point(look, p)
        var out: [Shade] = [(.bed, rest), (.tile, rest), (.goalDim, rest), (.brass, rest), (.lintelOpen, rest),
                            (.hubFree, rest), (.hubLocked, rest), (.contact, rest)]
        var i: Inputs = rest
        i.walked = 1
        out.append((.tileWalked, i))
        for stop in 2...4 {
            i = point(look, p, stop: stop)
            out.append((.rail, i))
            out.append((.glyph, i))
            out.append((.body, i))
            for weight in [0.35, 1.0] {
                i.weight = weight
                out.append((.sweep, i))
            }
        }
        for bright in [true, false] {
            for thickness in [240.0, 360.0, 480.0] {
                i = rest
                i.bright = bright
                i.filmThickness = thickness
                out.append((.pane, i))
            }
        }
        for use in [0.0, 1.0] {
            i = rest
            i.slotUse = use
            out.append((.sectorClosed, i))
            for pulse in [0.8, 1.2] {
                i.pulse = pulse
                out.append((.sectorOpen, i))
            }
        }
        for weight in [0.35, 1.0] {
            i = rest
            i.weight = weight
            out.append((.echoFuture, i))
            i.past = 1
            for pulse in [0.8, 1.2] {
                i.pulse = pulse
                out.append((.echoPast, i))
            }
        }
        return out
    }

    /// The shades of the five glowing classes at the ends of the variety ranges and of the breath.
    static func glowingShades(_ look: LabyrinthLook, _ p: LabyrinthPalette) -> [Shade] {
        var out: [Shade] = []
        for breath in [0.95, 1.05] {
            var i: Inputs = point(look, p)
            i.breath = breath
            i.goal = 1
            i.openness = 1
            out.append((.traveler, i))
            out.append((.goalLit, i))
            out.append((.ring, i))
            for doorGlow in [0.8, 1.2] {
                i.doorGlow = doorGlow
                out.append((.lintelOpen, i))
            }
            i.presence = 1
            for opacity in [0.85, 1.15] {
                i.weight = ghost(age: 0, look, opacity: opacity)
                out.append((.echoPresent, i))
            }
        }
        return out
    }

    /// The shared ghost weight at the look's life, curve and floor.
    static func ghost(age: Double, _ look: LabyrinthLook, opacity: Double) -> Double {
        GhostTrail.weight(age: age, life: look.ghostLife, curve: look.ghostCurve, ghostFloor: look.ghostFloor,
                          opacity: opacity)
    }

    /// The formula of spec §Surface classes for `shade`, composed from the shared terms and this file's constants.
    static func composed(_ shade: Shade, _ sight: Sight, _ look: LabyrinthLook) -> RGB {
        let i: Inputs = shade.inputs
        let base: RGB = LitShading.base(normal: sight.normal, toViewer: sight.view, light: look.light)
        let spec: Double = LitShading.specular(normal: sight.normal, toViewer: sight.view, light: look.light)
        let grey: RGB = RGB(repeating: spec)
        func lamp(_ colour: RGB, _ albedo: Double, _ core: Double, _ limit: Double) -> RGB {
            let lit: RGB = LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: grey, core: core)
            return LitShading.capLuminance(lit, cap: limit)
        }
        func tint(_ a: RGB, _ b: RGB, _ share: Double) -> RGB { GlassShading.tint(white: a, colour: b, share: share) }
        func level(_ colour: RGB, _ y: Double) -> RGB { LitShading.levelled(colour, luminance: y) }
        let metal: RGB = LitShading.lamp(colour: brass, albedo: look.brassAlbedo, base: base, specular: brass * spec,
                                         core: look.brassCore)
        let metalCapped: RGB = LitShading.capLuminance(metal, cap: cap)
        let use: Double = 1 + (look.slotGain - 1) * i.slotUse
        switch shade.partClass {
        case .bed: return lamp(slate, look.bedAlbedo, look.bedCore, bedCap)
        case .tile: return lamp(stone, look.stoneAlbedo, look.tileCore, cap)
        case .tileWalked:
            let core: Double = look.tileCore * (1 + (look.walkedGain - 1) * i.walked)
            return lamp(tint(stone, i.light, look.walkedTint * i.walked), look.stoneAlbedo, core, cap)
        case .goalDim: return lamp(i.light, lampAlbedo, look.goalCore, cap)
        case .goalLit:
            return lamp(i.light, lampAlbedo, look.goalCore, cap) + level(i.light, look.goalLevel * i.goal)
        case .rail: return lamp(tint(slate, i.stop, look.railTint), lampAlbedo, look.railCore, cap)
        case .glyph: return lamp(i.stop, lampAlbedo, look.dimLevel, cap)
        case .brass: return metalCapped
        case .lintelOpen:
            return tint(metalCapped, level(i.door, look.openLevel * i.doorGlow * i.breath), i.openness)
        case .pane:
            let glass: RGB = GlassShading.colour(
                tint: tint(frosted, i.door, look.panelTint), albedo: lampAlbedo, lit: base, specular: grey,
                normal: sight.normal, toViewer: sight.view, rimPower: 2.5, rimIntensity: 0.35,
                thicknessNm: i.filmThickness, filmIndex: look.filmIndex, filmStrength: look.filmShare, edgePower: 0)
            return LitShading.capLuminance(glass, cap: paneCap) * (i.bright ? 1 : look.slatDark)
        case .sectorOpen: return lamp(i.door, lampAlbedo, look.openCore * use * i.pulse, cap)
        case .sectorClosed:
            return LitShading.capLuminance(metal * look.closedShade * use, cap: cap * look.closedShade)
        case .hubFree: return lamp(frosted, lampAlbedo, look.dimLevel, cap)
        case .hubLocked: return lamp(steel, look.steelAlbedo, look.steelCore, cap)
        case .echoPast, .echoPresent, .echoFuture:
            let mixed: RGB = tint(tint(i.light, frosted, look.futureTint), tint(i.light, i.door, look.pastTint), i.past)
            let lit: RGB = LitShading.lamp(colour: mixed, albedo: lampAlbedo, base: base, specular: grey,
                                           core: look.echoCore)
            let faded: RGB = tint(i.night, lit, i.weight * look.pathShare * i.pulse)
            return LitShading.capLuminance(faded, cap: cap)
                + level(i.light, look.presentLevel * i.presence * i.breath)
        case .sweep:
            let lit: RGB = LitShading.lamp(colour: i.stop, albedo: lampAlbedo, base: base, specular: grey,
                                           core: look.echoCore)
            return LitShading.capLuminance(tint(i.night, lit, i.weight * look.sweepShare), cap: cap)
        case .traveler:
            return lamp(i.light, lampAlbedo, look.travelerCore, cap) + level(i.light, look.travelerLevel * i.breath)
        case .body: return lamp(tint(steel, i.stop, look.bodyTint), look.steelAlbedo, look.bodyCore, cap)
        case .ring: return lamp(i.light, lampAlbedo, 0, cap) + level(i.light, look.ringLevel)
        case .contact: return lamp(tint(steel, red, 0.8), lampAlbedo, look.dimLevel, cap)
        case .backdrop: return i.night
        }
    }

    // MARK: Helpers — runs, states and places

    /// One pattern set with the rules' own truth and its scenes at every tick 0 … H on detail row 3.
    struct Run: Sendable {
        /// "start" or "target".
        let setting: String
        let entry: Entry
        let patterns: LabyrinthPatterns
        let truth: LabyrinthTruth
        /// Tick t at index t; shorter than H + 1 only when a tick did not compile.
        let ticks: [Snapshot]
        /// The error of a tick that did not compile.
        let failure: String?

        var level: Level { entry.level }
        /// The last route index.
        var last: Int { entry.level.route.count - 1 }
        /// Whether the verdict is an escape.
        var escaped: Bool { truth.verdict.map { !$0.contact } ?? false }
    }

    /// Start and target of every level, in catalog order (index 2 i start, 2 i + 1 target).
    static let runs: [Run] = {
        let entries: [Entry] = Scene.entries
        return Scene.parallel("look-runs", count: entries.count * 2) { (job: Int) -> [Run] in
            let entry: Entry = entries[job / 2]
            let start: Bool = job % 2 == 0
            let patterns: LabyrinthPatterns = start ? entry.level.startPatterns : entry.target
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: entry.level)
            var ticks: [Snapshot] = []
            var failure: String?
            do {
                for tick in 0...entry.level.horizon {
                    ticks.append(try cache.snapshot(patterns: patterns, tick: tick, tier: 3))
                }
            } catch {
                failure = "\(entry.level.id) tick \(ticks.count): \(error)"
            }
            return [Run(setting: start ? "start" : "target", entry: entry, patterns: patterns,
                        truth: LabyrinthTruth(entry.level, patterns), ticks: ticks, failure: failure)]
        }
    }()

    /// The 200 runs, every tick compiled.
    static func checkedRuns() throws -> [Run] {
        let all: [Run] = runs
        for run in all { try #require(run.failure == nil && run.ticks.count == run.level.horizon + 1) }
        try #require(all.count == 200)
        return all
    }

    /// The 100 target runs.
    static func targetRuns() throws -> [Run] { try checkedRuns().filter { $0.setting == "target" } }

    /// The run of `id` at `setting`.
    static func run(_ id: String, _ setting: String) throws -> Run {
        try #require(try checkedRuns().first { $0.level.id == id && $0.setting == setting })
    }

    /// The states at rest on `snapshot`.
    static func rest(_ snapshot: Snapshot, _ level: Level, _ look: LabyrinthLook) -> States {
        States(lower: snapshot, upper: nil, level: level, present: Present(tick: snapshot.tick), look: look)
    }

    /// The states of `blend` over `ticks` (tick t at index t).
    static func states(_ ticks: [Snapshot], _ blend: TickBlend, _ level: Level, _ look: LabyrinthLook) -> States {
        let present: Present = Present(blend: blend)
        let next: Int = present.tick + 1
        let upper: Snapshot? = present.share > 0 && next < ticks.count ? ticks[next] : nil
        return States(lower: ticks[present.tick], upper: upper, level: level, present: present, look: look)
    }

    /// The plan position (x, z) of `cell`: x = column − (C − 1) ÷ 2, z = (R − 1) ÷ 2 − row.
    static func plan(_ level: Level, _ cell: Int) -> Plan {
        let x: Double = Double(cell % level.columns) - Double(level.columns - 1) / 2
        let z: Double = Double(level.rows - 1) / 2 - Double(cell / level.columns)
        return Plan(x, z)
    }

    /// The cell under the plan position (x, z), rounded to the nearest column and row.
    static func cellUnder(_ level: Level, _ x: Double, _ z: Double) -> Int {
        let column: Int = Int((x + Double(level.columns - 1) / 2).rounded())
        let row: Int = Int((Double(level.rows - 1) / 2 - z).rounded())
        return row * level.columns + column
    }

    static func gateCell(_ level: Level, _ gate: Int) -> Int { level.route[level.gateIndices[gate]] }

    /// A pointer's place relative to its dial's axis at `turn` slots: 0.50 along the spoke, clockwise from −z.
    static func spoke(_ turn: Double, loop: Int) -> Plan {
        let theta: Double = 2 * Double.pi * turn / Double(loop)
        return Plan(0.50 * sin(theta), -0.50 * cos(theta))
    }

    static func gap(_ a: Plan, _ b: Plan) -> Double {
        let d: Plan = a - b
        return d.x.isFinite && d.y.isFinite ? max(abs(d.x), abs(d.y)) : .infinity
    }

    /// The whole codes of `part`; nil for a part without codes.
    static func codes(_ part: Part, _ snapshot: Snapshot, _ level: Level) throws -> [Int]? {
        guard let coded = try Codes.coded(part, snapshot: snapshot, level: level) else { return nil }
        let scale: Int = part.kind == .route ? Codes.routeScale : Codes.scale
        var out: [Int] = []
        out.reserveCapacity(coded.uvs.count)
        for uv in coded.uvs { out.append(VertexCode.code(uvx: uv.x, scale: scale)) }
        return out
    }

    // MARK: T-R03G2005-014 — classes, caps, codes, panes, film

    /// The classes whose formula multiplies three or more scalars (see the readings in the file header).
    static let factored: Set<PartClass> = [.lintelOpen, .sectorOpen, .sectorClosed, .echoPast, .echoPresent,
                                           .echoFuture]

    @Test func sharedTermsAreTheSharedTerms() throws {
        var problems: Problems = Problems()
        var seen: Set<PartClass> = []
        let sights: [Sight] = Self.sights(step: 8)
        for tier in 0...3 {
            let look: LabyrinthLook = try Self.look(tier)
            for palette in LabyrinthPalette.allCases {
                var shades: [Shade] = Self.cappedShades(look, palette) + Self.glowingShades(look, palette)
                shades.append((.backdrop, Self.point(look, palette)))
                var half: Inputs = Self.point(look, palette)
                half.walked = 0.5
                half.openness = 0.5
                half.slotUse = 0.5
                half.goal = 0.5
                half.presence = 0.5
                half.past = 0.5
                half.breath = 1.02
                for partClass in PartClass.allCases { shades.append((partClass, half)) }
                for shade in shades {
                    seen.insert(shade.partClass)
                    let allowed: Double = Self.factored.contains(shade.partClass) ? 1e-15 : 0
                    for sight in sights {
                        let twin: RGB = Self.raw(shade, sight, look)
                        let off: Double = Self.difference(twin, Self.composed(shade, sight, look))
                        if off > allowed { problems.add("tier \(tier) \(palette) \(shade.partClass): \(off)") }
                    }
                    let sight: Sight = sights[0]
                    let shown: RGB = Shading.color(class: shade.partClass, normal: sight.normal, toViewer: sight.view,
                                                   look: look, inputs: shade.inputs)
                    let encoded: RGB = LitShading.encode(LitShading.fitted(Self.raw(shade, sight, look)))
                    if shown != encoded { problems.add("\(shade.partClass): fit and encode") }
                    // A zero-length normal takes the shared guard.
                    let flat: Sight = (normal: .zero, view: sight.view)
                    if !Self.isFinite(Self.raw(shade, flat, look)) { problems.add("\(shade.partClass): zero normal") }
                }
            }
        }
        #expect(problems.count == 0, "\(problems.count): \(problems.first)")
        #expect(seen.count == 23, "every class was compared")
        try Self.checkInputsAndConstants()
        // The ghost weight of the look: 1 or 0.9025 at the present, the floor from life on, 0.35 … 1 between.
        let look: LabyrinthLook = try Self.look(0)
        for opacity in [0.85, 1.0, 1.15] {
            for step in 0...120 {
                let weight: Double = Self.ghost(age: Double(step) / 4, look, opacity: opacity)
                #expect(weight >= 0.35 && weight <= 1, "age \(Double(step) / 4) at \(opacity): \(weight)")
                if step >= 32 { #expect(weight == 0.35, "the floor from 8 ticks on") }
            }
        }
        #expect(abs(Self.ghost(age: 0, look, opacity: 0.85) - 0.9025) < 1e-12)
        #expect(abs(Self.ghost(age: 3, look, opacity: 1) - 0.671169) < 1e-6, "the model's weight three ticks away")
    }

    /// The colours a shaded point takes from its palette, the breath, the composite, the backdrop and the constants.
    static func checkInputsAndConstants() throws {
        let look: LabyrinthLook = try Self.look(0)
        for (p, palette) in LabyrinthPalette.allCases.enumerated() {
            #expect(palette.rawValue == paletteNames[p])
            let colours: [RGB] = look.colours(palette)
            try #require(colours.count == 5)
            for k in 0..<5 { #expect(difference(colours[k], linear(stops[p][k])) < 1e-12, "\(palette) stop \(k)") }
            for stop in 2...4 {
                let i: Inputs = Inputs(look: look, palette: palette, stop: stop)
                #expect(i.light == colours[0] && i.door == colours[1] && i.stop == colours[stop])
                #expect(i.night == inners[p], "the night is the backdrop's inner colour")
            }
            for step in 0...12 {
                let q: Double = Double(step) / 8
                let t: Double = pow(min(q, 1), 1.5)
                let want: RGB = LitShading.encode(inners[p] + (outer - inners[p]) * t)
                let got: RGB = Shading.backdrop(q: q, look: look, palette: palette)
                #expect(difference(got, want) < 1e-12, "\(palette) backdrop at \(q)")
            }
        }
        for period in [218, 240, 267] {
            for beat in 0..<period {
                let want: Double = 1 + 0.05 * sin(2 * Double.pi * Double(beat) / Double(period))
                let got: Double = Shading.breath(look: look, beat: beat, period: period)
                #expect(abs(got - want) < 1e-12, "beat \(beat) of \(period)")
            }
        }
        let front: RGB = RGB(0.2, 0.6, 1)
        let back: RGB = RGB(0.8, 0.1, 0.4)
        let mixed: RGB = Shading.composite(pane: front, over: back, look: look)
        #expect(difference(mixed, front * 0.55 + back * 0.45) < 1e-15)
        let close: [(Double, Double)] = [
            (Shading.paneTop, 0.84), (Shading.paneWidth, 0.56), (Shading.paneHeight, 0.68),
            (Shading.bandOrigin, 1.60), (Shading.tickPitch, 0.25), (Shading.cap, cap), (Shading.bedCap, bedCap),
            (Shading.paneCap, paneCap), (Shading.lampAlbedo, lampAlbedo), (Shading.glowThreshold, 0.55),
        ]
        for (value, want) in close { #expect(abs(value - want) < 1e-12, "\(value) against \(want)") }
    }

    @Test func cappedClassesKeepTheirCaps() throws {
        var spans: [PartClass: Span] = [:]
        let sights: [Sight] = Self.sights(step: 4)
        for tier in 0...3 {
            let look: LabyrinthLook = try Self.look(tier)
            for palette in LabyrinthPalette.allCases {
                for shade in Self.cappedShades(look, palette) {
                    var span: Span = spans[shade.partClass] ?? Span()
                    for sight in sights { span.add(Self.luminance(Self.raw(shade, sight, look))) }
                    spans[shade.partClass] = span
                }
            }
            for (p, gradient) in look.backdrops.enumerated() {
                for channel in 0..<3 {
                    #expect(gradient.inner[channel] <= 0.05 && gradient.outer[channel] <= 0.05, "backdrop \(p)")
                }
                for step in 0...16 {
                    let colour: RGB = gradient.color(at: Double(step) / 8)
                    #expect(max(colour.x, colour.y, colour.z) <= 0.05, "backdrop \(p) at \(Double(step) / 8)")
                }
            }
        }
        #expect(LabyrinthLook.backdropChannelCap == 0.05)
        #expect(spans.count == 18, "every capped class: \(spans.count)")
        // Reached caps show that the bound is the cap and not only an upper estimate.
        let reached: Set<PartClass> = [.bed, .pane, .sectorClosed, .hubFree, .tileWalked, .glyph]
        for (partClass, span) in spans {
            var limit: Double = Self.cap
            if partClass == .bed { limit = Self.bedCap }
            if partClass == .pane { limit = Self.paneCap }
            if partClass == .sectorClosed { limit = Self.closedCap }
            #expect(span.high <= limit + 1e-12, "\(partClass) reaches \(span.high), cap \(limit)")
            #expect(span.low > 0, "\(partClass) is lit at every visible normal")
            if reached.contains(partClass) {
                #expect(span.high >= limit - 1e-9, "\(partClass) reaches its cap: \(span.high)")
            }
        }
    }

    @Test func classesKeepTheirOrder() throws {
        let look: LabyrinthLook = try Self.look(0)
        let sights: [Sight] = Self.sights(step: 1)
        let top: Sight = (normal: RGB(0, 1, 0), view: Self.authoredView)
        // Use, pulse, the task's bound and the model's least ratio (tl_figures.py, ruling R1).
        let cases: [(use: Double, pulse: Double, bound: Double, model: Double)] = [
            (0, 1, 1.13, 1.1331), (1, 1, 1.19, 1.1943), (0, 0.8, 1.026, 1.0294), (1, 0.8, 1.026, 1.0266),
        ]
        for one in cases {
            var ratio: Span = Span()
            for palette in LabyrinthPalette.allCases {
                var i: Inputs = Self.point(look, palette)
                i.slotUse = one.use
                var lit: Inputs = i
                lit.pulse = one.pulse
                for sight in sights {
                    let open: Double = Self.luminance(Self.raw((.sectorOpen, lit), sight, look))
                    let closed: Double = Self.luminance(Self.raw((.sectorClosed, i), sight, look))
                    ratio.add(open / closed)
                }
            }
            #expect(ratio.low >= one.bound, "open over closed at use \(one.use), pulse \(one.pulse): \(ratio.low)")
            #expect(abs(ratio.low - one.model) < 1e-3, "the model gives \(one.model), the twin \(ratio.low)")
        }
        var centre: Double = 0
        for inner in Self.inners { centre = max(centre, Self.luminance(inner)) }
        #expect(abs(centre - 0.025115) < 1e-6, "the brightest backdrop centre")
        for palette in LabyrinthPalette.allCases {
            let rest: Inputs = Self.point(look, palette)
            var walked: Inputs = rest
            walked.walked = 1
            for sight in sights {
                let bed: Double = Self.luminance(Self.raw((.bed, rest), sight, look))
                let tile: Double = Self.luminance(Self.raw((.tile, rest), sight, look))
                let after: Double = Self.luminance(Self.raw((.tileWalked, walked), sight, look))
                #expect(bed < tile && tile <= after + 1e-12, "\(palette): \(bed), \(tile), \(after)")
            }
            let tile: Double = Self.shown((.tile, rest), top, look)
            #expect(Self.shown((.tileWalked, walked), top, look) > 1.8 * tile, "a walked tile stands out on top")
            var least: Double = .infinity
            for shade in Self.glowingShades(look, palette) { least = min(least, Self.shown(shade, top, look)) }
            for shade in Self.cappedShades(look, palette) where shade.partClass != .pane {
                let y: Double = Self.shown(shade, top, look)
                #expect(y > centre, "\(palette) \(shade.partClass) above every backdrop centre: \(y)")
                #expect(y < least, "\(palette) \(shade.partClass) below every glowing class: \(y)")
            }
        }
    }

    /// The code of a vertex of `part` from the place it lies at (contract scene.md §3), nil for a part without codes.
    static func placedCode(_ part: Part, _ at: Vec3, _ level: Level, slot: Int) -> Int? {
        switch part.kind {
        case .ground, .path, .sweep, .traveler, .verdict:
            return nil
        case .route:
            let cell: Int = cellUnder(level, at.x, at.z)
            let away: Plan = Plan(at.x, at.z) - plan(level, cell)
            let radius: Double = (away.x * away.x + away.y * away.y).squareRoot()
            // Tiles reach 0.40 from their centre, the goal ring starts at 0.42.
            return radius > 0.41 ? level.route.count : level.route.firstIndex(of: cell)
        case .corridors:
            let cell: Int = cellUnder(level, at.x, at.z)
            for j in 0..<level.sentinelCount {
                for offset in -level.sentinelAmplitudes[j]...level.sentinelAmplitudes[j]
                where level.sentinelCell(j, offset: offset) == cell {
                    return at.y > 0.125 ? 2 * j + 1 : 2 * j
                }
            }
            return nil
        case .door:
            let away: Plan = Plan(at.x, at.z) - plan(level, gateCell(level, part.index))
            let across: Double = stepsAlongX(level, part.index) ? away.y : away.x
            if at.y > 0.89 { return 2 }
            if abs(across) < 0.29 { return 3 }
            return across < 0 ? 0 : 1
        case .dial:
            let away: Plan = Plan(at.x, at.z) - plan(level, gateCell(level, part.index))
            if (away.x * away.x + away.y * away.y).squareRoot() < 0.18 { return level.loop }
            let turn: Double = atan2(away.x, -away.y) / (2 * Double.pi) * Double(level.loop)
            let sector: Int = Int(turn.rounded())
            return (sector + level.loop) % level.loop
        case .sentinel:
            return at.y > 0.565 ? 1 : 0
        case .cursor:
            if at.y > 1.3 { return 0 }
            for gate in 0..<level.gateCount {
                let centre: Plan = plan(level, gateCell(level, gate)) + spoke(Double(slot), loop: level.loop)
                if gap(Plan(at.x, at.z), centre) < 0.06 { return gate + 1 }
            }
            return nil
        }
    }

    /// Whether the step into gate `gate` runs along x, so that its door spans z.
    static func stepsAlongX(_ level: Level, _ gate: Int) -> Bool {
        let place: Int = level.gateIndices[gate]
        return level.route[place] / level.columns == level.route[place - 1] / level.columns
    }

    /// What one scene's codes and echoes add up to.
    struct CodeRow: Sendable {
        var scenes: Int = 0
        var vertices: Int = 0
        var expected: Int = 0
        var mismatches: Int = 0
        var echoes: Int = 0
        var echoMismatches: Int = 0
        var largestTile: Int = 0
        var largestOther: Int = 0
        var problems: Problems = Problems()

        mutating func merge(_ other: CodeRow) {
            scenes += other.scenes
            vertices += other.vertices
            expected += other.expected
            mismatches += other.mismatches
            echoes += other.echoes
            echoMismatches += other.echoMismatches
            largestTile = max(largestTile, other.largestTile)
            largestOther = max(largestOther, other.largestOther)
            problems.merge(other.problems)
        }
    }

    /// Reads every coded part of `snapshot` against the place of each vertex, and the split of every door.
    static func readCodes(_ snapshot: Snapshot, _ level: Level, _ truth: LabyrinthTruth,
                          into row: inout CodeRow) throws {
        let scene: Expected = Expected(level: level, patterns: snapshot.patterns, truth: truth, tick: snapshot.tick,
                                       row: snapshot.detailTier)
        row.scenes += 1
        for part in snapshot.parts {
            let name: String = "\(level.id) \(part.kind) \(part.index)"
            guard let coded = try Codes.coded(part, snapshot: snapshot, level: level) else {
                let bare: Bool = try Codes.runs(part, snapshot: snapshot, level: level) == nil
                let place: Int? = placedCode(part, part.mesh.positions[0], level, slot: scene.slot)
                if place != nil || !bare { row.problems.add("\(name) has no codes") }
                continue
            }
            row.expected += scene.count(part.kind, part.index).v
            row.vertices += coded.uvs.count
            let isSame: Bool = coded.positions == part.mesh.positions && coded.normals == part.mesh.normals
                && coded.indices == part.mesh.indices
            if !isSame { row.problems.add("\(name): coding changed the mesh") }
            let scale: Int = part.kind == .route ? 64 : 16
            for v in 0..<coded.positions.count {
                let code: Int = VertexCode.code(uvx: coded.uvs[v].x, scale: scale)
                if placedCode(part, coded.positions[v], level, slot: scene.slot) != code {
                    row.mismatches += 1
                    row.problems.add("\(name) vertex \(v) has code \(code)")
                }
                if part.kind == .route {
                    row.largestTile = max(row.largestTile, code)
                } else {
                    row.largestOther = max(row.largestOther, code)
                }
            }
            if part.kind == .door {
                let open: Bool = snapshot.patterns.isOpen(part.index, atTick: snapshot.tick, loop: level.loop)
                readDoor(coded, open: open, name: name, into: &row)
            }
        }
    }

    /// Checks that the frame holds the triangles of codes 0 … 2, the pane those of code 3, and both every vertex.
    static func readDoor(_ coded: Mesh, open: Bool, name: String, into row: inout CodeRow) {
        let pieces: (frame: Mesh, pane: Mesh?) = Codes.doorPieces(coded)
        var kept: Int = pieces.frame.indices.count
        if (pieces.pane == nil) != open { row.problems.add("\(name): a pane exists for a closed door only") }
        if pieces.frame.positions != coded.positions { row.problems.add("\(name): the frame lost vertices") }
        for index in pieces.frame.indices
        where VertexCode.code(uvx: pieces.frame.uvs[Int(index)].x, scale: 16) == 3 {
            row.problems.add("\(name): the frame draws the pane")
        }
        if let pane = pieces.pane {
            kept += pane.indices.count
            if pane.positions != coded.positions { row.problems.add("\(name): the pane lost vertices") }
            for index in pane.indices where VertexCode.code(uvx: pane.uvs[Int(index)].x, scale: 16) != 3 {
                row.problems.add("\(name): the pane draws the frame")
            }
        }
        if kept != coded.indices.count { row.problems.add("\(name): \(kept) of \(coded.indices.count) indices") }
    }

    /// Checks the band rule on every path and sweep vertex: echoes stand in tick order, a box of 24 vertices where the
    /// traveler waited, a sphere elsewhere, a glyph prism for a sentinel.
    static func readEchoes(_ snapshot: Snapshot, _ level: Level, _ truth: LabyrinthTruth, into row: inout CodeRow) {
        let ball: Int = Expected.sphereCount(LabyrinthSceneDetail.table[snapshot.detailTier].echoSegments).v
        for part in snapshot.parts where part.kind == .path || part.kind == .sweep {
            var at: Int = 0
            for tick in 0...level.horizon {
                var count: Int = 6 * Expected.glyphPoints[part.index]
                if part.kind == .path { count = truth.readout.ticks[tick].waited ? 24 : ball }
                for _ in 0..<count where at < part.mesh.positions.count {
                    row.echoes += 1
                    let found: Int = Codes.echoTick(y: part.mesh.positions[at].y)
                    if found != tick {
                        row.echoMismatches += 1
                        row.problems.add("\(level.id) \(part.kind) \(part.index) tick \(tick): \(found)")
                    }
                    at += 1
                }
                if at > part.mesh.positions.count { break }
            }
            if at != part.mesh.positions.count { row.problems.add("\(level.id) \(part.kind): \(at) echo vertices") }
        }
    }

    /// Codes and echoes of start and target of every level at the focus tick on detail row 0.
    static let focusCodes: CodeRow = {
        let entries: [Entry] = Scene.entries
        let rows: [CodeRow] = Scene.parallel("look-codes", count: entries.count * 2) { (job: Int) -> [CodeRow] in
            let level: Level = entries[job / 2].level
            let patterns: LabyrinthPatterns = job % 2 == 0 ? level.startPatterns : entries[job / 2].target
            let truth: LabyrinthTruth = LabyrinthTruth(level, patterns)
            var row: CodeRow = CodeRow()
            do {
                let snapshot: Snapshot = try Compiler.compile(level, patterns: patterns, tick: truth.focus, tier: 0)
                if snapshot.detailTier != 0 { row.problems.add("\(level.id) stepped down to \(snapshot.detailTier)") }
                try readCodes(snapshot, level, truth, into: &row)
                readEchoes(snapshot, level, truth, into: &row)
            } catch {
                row.problems.add("\(level.id): \(error)")
            }
            return [row]
        }
        var sum: CodeRow = CodeRow()
        for row in rows { sum.merge(row) }
        return sum
    }()

    @Test func everyCodedVertexDecodes() throws {
        let sum: CodeRow = Self.focusCodes
        print("PROBE codes \(sum.scenes) \(sum.vertices) \(sum.mismatches)")
        #expect(sum.scenes == 200 && sum.vertices == 1_056_648 && sum.mismatches == 0)
        #expect(sum.vertices == sum.expected, "the builders' formulas give \(sum.expected)")
        #expect(sum.problems.count == 0, "\(sum.problems.count): \(sum.problems.first)")
        // The rules maxima: 32 tiles and the ring below 64, loop 8 and its hub below 16.
        let wide: Level = try Fixtures.wide()
        let truth: LabyrinthTruth = LabyrinthTruth(wide, wide.startPatterns)
        let snapshot: Snapshot = try Compiler.compile(wide, patterns: wide.startPatterns, tick: 5, tier: 0)
        var row: CodeRow = CodeRow()
        try Self.readCodes(snapshot, wide, truth, into: &row)
        #expect(row.mismatches == 0 && row.problems.count == 0, "\(row.problems.first)")
        #expect(row.largestTile == 32 && row.largestOther == 8, "\(row.largestTile) and \(row.largestOther)")
        #expect(Codes.routeScale == 64 && Codes.scale == 16)
        // A part that lost a vertex is refused by name; its neighbours still code.
        for (kind, index) in [(LabyrinthPartKind.route, 0), (.door, 1), (.dial, 2), (.sentinel, 0), (.cursor, 0)] {
            let whole: Part = try #require(Scene.part(snapshot, kind, index))
            var mesh: Mesh = whole.mesh
            mesh.positions.removeLast()
            mesh.normals.removeLast()
            mesh.uvs.removeLast()
            let cut: Part = Part(kind: kind, index: index, role: whole.role, mesh: mesh, records: whole.records)
            #expect(Self.codeRefusal(cut, snapshot, wide) == .codes(part: "\(kind.rawValue) \(index)"))
            #expect(Self.codeRefusal(cut, snapshot, wide)?.reasonCode == Self.reasonCode)
            #expect(Self.codeRefusal(whole, snapshot, wide) == nil)
        }
    }

    /// The refusal of `coded`, or nil.
    static func codeRefusal(_ part: Part, _ snapshot: Snapshot, _ level: Level) -> LookError? {
        do {
            _ = try Codes.coded(part, snapshot: snapshot, level: level)
            return nil
        } catch {
            return error
        }
    }

    @Test func uncodedPartsStayDark() throws {
        let look: LabyrinthLook = try Self.look(0)
        let dark: [(kind: LabyrinthPartKind, partClass: PartClass)] = [
            (.route, .tile), (.corridors, .rail), (.door, .brass), (.dial, .sectorClosed), (.sentinel, .body),
            (.cursor, .hubFree),
        ]
        let run: Run = try Self.run("tl-061", "target")
        let normal: RGB = Self.unit(RGB(0.2, 0.9, 0.3))
        let spot: RGB = RGB(0.3, 0.6, 1.1)
        var moving: Int = 0
        for a in 0..<run.level.horizon {
            let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: 16, length: 18))
            let states: States = Self.states(run.ticks, blend, run.level, look)
            for part in dark {
                for index in 0...5 {
                    for code in [0, 1, 2, 3, 7, 15, 40] {
                        let shown: PartClass = Shading.partClass(kind: part.kind, index: index, code: code, y: 0.5,
                                                                 states: states, coded: false)
                        #expect(shown == part.partClass, "\(part.kind) \(index) code \(code): \(shown)")
                        let kept: (position: RGB, normal: RGB)? = Shading.moved(
                            kind: part.kind, index: index, code: code, position: spot, normal: normal, states: states,
                            coded: false)
                        #expect(kept?.position == spot && kept?.normal == normal, "\(part.kind) \(index) moved")
                    }
                }
            }
            // The traveler has no codes: it moves with the flag or without it.
            let step: Plan = Self.plan(run.level, run.truth.readout.ticks[a + 1].cells[0])
                - Self.plan(run.level, run.truth.readout.ticks[a].cells[0])
            let want: RGB = spot + RGB(step.x, 0, step.y) * blend.progress
            for coded in [true, false] {
                let walked: (position: RGB, normal: RGB)? = Shading.moved(
                    kind: .traveler, index: 0, code: 0, position: spot, normal: normal, states: states, coded: coded)
                let place: RGB = try #require(walked).position
                #expect(Self.difference(place, want) < 1e-12 && walked?.normal == normal, "the traveler of step \(a)")
            }
            // The coded cursor does move in the same step, so the rule above says something.
            let rail: (position: RGB, normal: RGB)? = Shading.moved(
                kind: .cursor, index: 0, code: 0, position: spot, normal: normal, states: states)
            if let rail, rail.position != spot { moving += 1 }
        }
        #expect(moving == run.level.horizon, "the coded rail rises in every step")
        for palette in LabyrinthPalette.allCases {
            var loud: Inputs = Self.point(look, palette)
            loud.goal = 0
            loud.openness = 1
            loud.presence = 1
            loud.slotUse = 1
            loud.doorGlow = 1.2
            loud.breath = 1.05
            for part in dark {
                for sight in Self.sights(step: 16) {
                    let y: Double = Self.shown((part.partClass, loud), sight, look)
                    #expect(y <= Self.cap + 1e-12, "\(part.partClass) emits nothing: \(y)")
                }
            }
        }
    }

    @Test func panesShowThePattern() throws {
        // Slot 0 is at the left from the camera's side: the across coordinate of shaders.md, projected.
        let run: Run = try Self.run("tl-061", "target")
        let camera: Mat4 = Compiler.camera(run.ticks[0]).viewProjection(aspect: 1)
        let half: Double = 0.28
        let y: Double = 0.50
        let acrossX: [Vec3] = [Vec3(-half, y, 0), Vec3(half, y, 0)]
        let acrossZ: [Vec3] = [Vec3(0, y, half), Vec3(0, y, -half)]
        for ends in [acrossX, acrossZ] {
            #expect(camera.applyPoint(ends[0]).x < camera.applyPoint(ends[1]).x, "x = 0 lies left of x = 1")
        }
        for loop in 2...8 {
            for lit in 0..<loop {
                var open: [Bool] = Array(repeating: false, count: 8)
                open[lit] = true
                for slot in 0..<loop {
                    for inside in [0.02, 0.5, 0.98] {
                        let x: Double = (Double(slot) + inside) / Double(loop)
                        #expect(Shading.slatIsOpen(x: x, open: open, loop: loop) == (slot == lit), "x \(x), L \(loop)")
                    }
                }
                // Clamped to the first and the last slot.
                for x in [-0.4, 0.0] { #expect(Shading.slatIsOpen(x: x, open: open, loop: loop) == (lit == 0)) }
                for x in [1.0, 1.3] { #expect(Shading.slatIsOpen(x: x, open: open, loop: loop) == (lit == loop - 1)) }
            }
        }
        // Contrast of the slats over the bed, and the traveler behind a pane against the pane over the bed.
        var ratio: Span = Span()
        var behind: Span = Span()
        let camera3: RGB = Self.authoredView
        for tier in 0...3 {
            let look: LabyrinthLook = try Self.look(tier)
            for palette in LabyrinthPalette.allCases {
                let rest: Inputs = Self.point(look, palette)
                let bed: RGB = Shading.color(class: .bed, normal: RGB(0, 1, 0), toViewer: camera3, look: look,
                                             inputs: rest)
                let body: RGB = Shading.color(class: .traveler, normal: camera3, toViewer: camera3, look: look,
                                              inputs: rest)
                for face in [RGB(0, 0, 1), RGB(1, 0, 0)] {
                    var overBed: [Double] = []
                    for bright in [true, false] {
                        var i: Inputs = rest
                        i.bright = bright
                        let pane: RGB = Shading.color(class: .pane, normal: face, toViewer: camera3, look: look,
                                                      inputs: i)
                        let empty: RGB = Shading.composite(pane: pane, over: bed, look: look)
                        let full: RGB = Shading.composite(pane: pane, over: body, look: look)
                        let low: Double = Self.luminance(Self.linear(empty))
                        overBed.append(low)
                        behind.add(Self.luminance(Self.linear(full)) / low)
                    }
                    ratio.add(overBed[0] / overBed[1])
                }
            }
        }
        #expect(ratio.low >= 1.76, "a bright slat over a dark one: \(ratio.low)")
        #expect(behind.low >= 3, "the traveler behind a pane: \(behind.low)")
        #expect(abs(ratio.low - 1.7685) < 1e-3 && abs(ratio.high - 1.8464) < 1e-3, "the model's slats: \(ratio)")
        #expect(abs(behind.low - 4.0969) < 1e-3, "the model's traveler: \(behind.low)")
    }

    @Test func filmFollowsTheDrawnHeight() throws {
        for tier in 0...3 {
            let look: LabyrinthLook = try Self.look(tier)
            for (y, want) in [(0.16, 240.0), (0.33, 300.0), (0.50, 360.0), (0.67, 420.0), (0.84, 480.0)] {
                #expect(abs(Shading.filmThickness(y: y, look: look) - want) <= 1e-9, "\(want) nm at \(y)")
            }
            for y in [-1.0, 0.0, 0.15] { #expect(Shading.filmThickness(y: y, look: look) == 240, "below the pane") }
            for y in [0.85, 1.0, 9.0] { #expect(Shading.filmThickness(y: y, look: look) == 480, "above the pane") }
        }
    }

    @Test func panesAreFarToNear() throws {
        let look: LabyrinthLook = try Self.look(0)
        let sets: [Run] = try Self.checkedRuns()
        var most: Int = 0
        for run in sets {
            let level: Level = run.level
            let camera: OrbitCamera = Compiler.camera(run.ticks[0])
            var centres: [Vec3] = []
            for gate in 0..<level.gateCount {
                centres.append(Compiler.cellCentre(level, Self.gateCell(level, gate), y: 0.50))
            }
            let order: [Int] = SphereFraming.farToNear(centres, eye: camera.eye)
            #expect(order == Self.sortedByDistance(centres, camera.eye), "\(level.id) \(run.setting)")
            for snapshot in run.ticks {
                let states: States = Self.rest(snapshot, level, look)
                var panes: Int = 0
                for gate in 0..<level.gateCount {
                    let open: Bool = run.patterns.isOpen(gate, atTick: snapshot.tick, loop: level.loop)
                    #expect(states.hasPane(gate) == !open, "\(level.id) tick \(snapshot.tick) gate \(gate)")
                    if states.hasPane(gate) { panes += 1 }
                }
                #expect(!states.hasPane(-1) && !states.hasPane(level.gateCount) && !states.hasPane(6))
                most = max(most, panes)
            }
        }
        #expect(most == 4, "most panes in a curriculum scene: \(most)")
        // During a step a gate has a pane when it is closed at either end.
        let run: Run = try Self.run("tl-061", "target")
        for a in 0..<run.level.horizon {
            let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: 3, length: 18))
            let states: States = Self.states(run.ticks, blend, run.level, look)
            for gate in 0..<run.level.gateCount {
                let first: Bool = run.patterns.isOpen(gate, atTick: a, loop: run.level.loop)
                let second: Bool = run.patterns.isOpen(gate, atTick: a + 1, loop: run.level.loop)
                #expect(states.hasPane(gate) == !(first && second), "step \(a), gate \(gate)")
            }
        }
        let wide: Level = try Fixtures.wide()
        let closed: Snapshot = try Compiler.compile(wide, patterns: wide.startPatterns, tick: 0, tier: 3)
        let states: States = Self.rest(closed, wide, look)
        var panes: Int = 0
        for gate in 0..<6 where states.hasPane(gate) { panes += 1 }
        #expect(panes == 6, "every gate of r03-g20-wide is closed")
        // Equal distances keep the gate order.
        let eye: Vec3 = Vec3(0, 0, 0)
        let ring: [Vec3] = [Vec3(1, 0, 0), Vec3(0, 0, 2), Vec3(0, 0, 1), Vec3(-2, 0, 0), Vec3(-1, 0, 0)]
        #expect(SphereFraming.farToNear(ring, eye: eye) == [1, 3, 0, 2, 4])
    }

    /// The indices of `centres` by falling squared distance from `eye`, equal ones by index: one insertion at a time.
    static func sortedByDistance(_ centres: [Vec3], _ eye: Vec3) -> [Int] {
        var order: [Int] = []
        var keys: [Double] = []
        for i in 0..<centres.count {
            let away: RGB = simd(centres[i]) - simd(eye)
            let key: Double = dot(away, away)
            var at: Int = 0
            while at < keys.count && keys[at] >= key { at += 1 }
            keys.insert(key, at: at)
            order.insert(i, at: at)
        }
        return order
    }

    // MARK: T-R03G2005-018 — echoes

    @Test func everyEchoFindsItsTick() throws {
        let sum: CodeRow = Self.focusCodes
        print("PROBE echo-band \(sum.scenes) \(sum.echoes) \(sum.echoMismatches)")
        #expect(sum.scenes == 200 && sum.echoes == 368_391 && sum.echoMismatches == 0, "\(sum.problems.first)")
        // Every tick of the five stills (row 0, start and target) and of r03-g20-wide's 121 (row 3).
        var jobs: [(level: Level, patterns: LabyrinthPatterns, tier: Int)] = []
        for id in Self.stillIDs {
            for setting in ["start", "target"] {
                let run: Run = try Self.run(id, setting)
                jobs.append((level: run.level, patterns: run.patterns, tier: 0))
            }
        }
        let wide: Level = try Fixtures.wide()
        jobs.append((level: wide, patterns: wide.startPatterns, tier: 3))
        let list: [(level: Level, patterns: LabyrinthPatterns, tier: Int)] = jobs
        let rows: [CodeRow] = Scene.parallel("look-echoes", count: list.count) { (job: Int) -> [CodeRow] in
            let level: Level = list[job].level
            let truth: LabyrinthTruth = LabyrinthTruth(level, list[job].patterns)
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
            var row: CodeRow = CodeRow()
            do {
                for tick in 0...level.horizon {
                    let snapshot: Snapshot = try cache.snapshot(patterns: list[job].patterns, tick: tick,
                                                                tier: list[job].tier)
                    if list[job].tier == 0 {
                        try Self.readCodes(snapshot, level, truth, into: &row)
                    } else {
                        row.scenes += 1
                    }
                    Self.readEchoes(snapshot, level, truth, into: &row)
                }
            } catch {
                row.problems.add("\(level.id): \(error)")
            }
            return [row]
        }
        var every: CodeRow = CodeRow()
        for row in rows { every.merge(row) }
        #expect(every.scenes == 2 * (7 + 10 + 13 + 18 + 27) + 121, "\(every.scenes) scenes")
        #expect(every.echoMismatches == 0 && every.problems.count == 0, "\(every.problems.first)")
        // The codes of the five stills at every tick, too (SC-R03G2005-003).
        print("PROBE codes-every-tick \(every.scenes - 121) \(every.vertices) \(every.mismatches)")
        #expect(every.mismatches == 0 && every.vertices > 0 && every.vertices == every.expected)
        // Every tick 0 … 120 at the farthest an echo reaches from its centre.
        for tick in 0...120 {
            let height: Double = 1.60 + 0.25 * Double(tick)
            for away in [-0.10, 0, 0.10] {
                #expect(Codes.echoTick(y: height + away) == tick, "tick \(tick) at \(away)")
            }
        }
        for y in [Double.nan, .infinity, -.infinity] { #expect(Codes.echoTick(y: y) == -1, "no tick at \(y)") }
        try Self.checkEchoWeights()
    }

    /// Presence, past weight and ghost weight of every echo around every present of a run of 26 ticks at N = 18.
    static func checkEchoWeights() throws {
        let look: LabyrinthLook = try Self.look(0)
        let horizon: Int = 26
        for a in 0..<horizon {
            for frame in 0...18 {
                let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: frame, length: 18))
                let tau: Double = Present(blend: blend).tau
                #expect(tau == blend.tau)
                let pair: Double = GhostTrail.presence(tick: a, present: tau)
                    + GhostTrail.presence(tick: a + 1, present: tau)
                #expect(abs(pair - 1) < 1e-12, "the two echoes of the step share one presence")
                #expect(GhostTrail.presence(tick: -1, present: tau) == 0)
                for opacity in [0.85, 1.15] {
                    var last: Double = 2
                    for t in stride(from: a, through: 0, by: -1) {
                        let weight: Double = ghost(age: abs(Double(t) - tau), look, opacity: opacity)
                        #expect(weight <= last && weight >= 0.35 && weight <= 1, "tick \(t) at \(tau)")
                        last = weight
                    }
                    last = 2
                    for t in (a + 1)...horizon {
                        let weight: Double = ghost(age: abs(Double(t) - tau), look, opacity: opacity)
                        #expect(weight <= last && weight >= 0.35 && weight <= 1, "tick \(t) at \(tau)")
                        last = weight
                    }
                }
                for t in 0...horizon {
                    let want: Double = tau - Double(t) <= 0 ? 0 : min(tau - Double(t), 1)
                    #expect(GhostTrail.past(tick: t, present: tau) == want, "past weight of tick \(t) at \(tau)")
                    if t < a || t > a + 1 { #expect(GhostTrail.presence(tick: t, present: tau) == 0) }
                }
            }
        }
        // Without presence an echo emits nothing, whatever its class.
        for palette in LabyrinthPalette.allCases {
            var i: Inputs = point(look, palette)
            i.breath = 1.05
            i.weight = 0.35
            for partClass in [PartClass.echoPast, .echoPresent, .echoFuture] {
                for sight in sights(step: 16) {
                    let y: Double = shown((partClass, i), sight, look)
                    #expect(y <= cap + 1e-12, "\(partClass) without presence: \(y)")
                }
            }
        }
    }

    // MARK: T-R03G2005-022 — states

    /// The counts of SC-R03G2005-003 over the runs of one setting at their focus ticks.
    struct Tally: Sendable, Equatable {
        var doors: Int = 0
        var doorsOpen: Int = 0
        var sectors: Int = 0
        var sectorsOpen: Int = 0
        var tiles: Int = 0
        var walked: Int = 0
        var atExit: Int = 0
        var goals: Int = 0
        var rings: Int = 0
        var contacts: Int = 0
        var swaps: Int = 0
        var stranded: Int = 0
    }

    /// The states and classes of `snapshot` at rest against the rules' run; adds the classes shown to `classes`.
    static func checkRest(_ snapshot: Snapshot, _ level: Level, _ truth: LabyrinthTruth, _ look: LabyrinthLook,
                          tally: inout Tally, classes: inout [PartClass: Int], problems: inout Problems) {
        let t: Int = snapshot.tick
        let patterns: LabyrinthPatterns = snapshot.patterns
        let name: String = "\(level.id) \(patterns.line) tick \(t)"
        let states: States = rest(snapshot, level, look)
        let shown: LabyrinthTick = truth.readout.ticks[t]
        let next: Int = min(t + 1, level.horizon)
        let last: Int = level.route.count - 1
        var wrong: [String] = []
        var seen: [PartClass] = []
        func expect(_ held: Bool, _ text: @autoclosure () -> String) {
            if !held { wrong.append("\(name): \(text())") }
        }
        func see(_ kind: LabyrinthPartKind, _ index: Int, _ code: Int, _ want: PartClass, y: Double = 0.5) {
            let got: PartClass = Shading.partClass(kind: kind, index: index, code: code, y: y, states: states)
            expect(got == want, "\(kind) \(index) code \(code) is \(got), not \(want)")
            seen.append(got)
        }
        expect(states.present == Present(tick: t) && states.present.share == 0, "present")
        expect(states.horizon == level.horizon && states.loop == level.loop, "horizon or loop")
        expect(states.tileCount == level.route.count, "tile count")
        expect(states.indices.x == shown.routeIndex, "route index \(states.indices)")
        expect(states.indices.y == truth.readout.ticks[next].routeIndex, "next route index \(states.indices)")
        expect(states.slots.x == t % level.loop, "slot in use \(states.slots)")
        if t < level.horizon { expect(states.slots.y == (t + 1) % level.loop, "next slot \(states.slots)") }
        expect(states.travelerShift == .zero && states.rise == 0, "nothing moves at rest")
        expect(states.sentinelShifts.count == 3 && states.pointerShifts.count == 6, "padded shifts")
        for shift in states.sentinelShifts + states.pointerShifts { expect(shift == .zero, "a shift at rest") }
        let isPadded: Bool = states.closure.count == 6 && states.open.count == 6 && states.locked.count == 6
            && states.centres.count == 6 && states.spansZ.count == 6 && states.panes.count == 6
        guard isPadded else {
            problems.add("\(name): arrays are not padded to 6 gates")
            return
        }
        see(.ground, 0, 0, .bed)
        for gate in 0..<level.gateCount {
            let flags: [Int] = patterns.gates[gate]
            let open: Bool = flags[t % level.loop] == 1
            tally.doors += 1
            tally.doorsOpen += open ? 1 : 0
            expect(states.closure[gate] == (open ? 0 : 1), "closure of gate \(gate)")
            expect(states.locked[gate] == level.locked.contains(gate), "lock of gate \(gate)")
            expect(gap(states.centres[gate], plan(level, gateCell(level, gate))) < 1e-12, "centre of gate \(gate)")
            expect(states.open[gate].count == 8, "8 pattern flags")
            see(.door, gate, 0, .brass)
            see(.door, gate, 1, .brass)
            see(.door, gate, 2, open ? .lintelOpen : .brass)
            if !open { see(.door, gate, 3, .pane) }
            for slot in 0..<8 where slot < states.open[gate].count {
                let bright: Bool = slot < level.loop && flags[slot] == 1
                expect(states.open[gate][slot] == bright, "slat \(slot) of gate \(gate)")
                if slot >= level.loop { continue }
                tally.sectors += 1
                tally.sectorsOpen += bright ? 1 : 0
                see(.dial, gate, slot, bright ? .sectorOpen : .sectorClosed)
            }
            see(.dial, gate, level.loop, level.locked.contains(gate) ? .hubLocked : .hubFree)
            see(.cursor, 0, gate + 1, .hubFree)
        }
        see(.cursor, 0, 0, .hubFree)
        for tile in 0...last {
            tally.tiles += 1
            tally.walked += tile <= shown.routeIndex ? 1 : 0
            see(.route, 0, tile, tile <= shown.routeIndex ? .tileWalked : .tile)
        }
        let exit: Bool = shown.routeIndex == last
        let escaped: Bool = truth.verdict.map { !$0.contact } ?? false
        tally.atExit += exit ? 1 : 0
        tally.goals += states.goal == 1 ? 1 : 0
        expect(states.goal == (exit && escaped ? 1 : 0), "goal \(states.goal)")
        see(.route, 0, last + 1, exit && escaped ? .goalLit : .goalDim)
        for j in 0..<level.sentinelCount {
            see(.corridors, 0, 2 * j, .rail)
            see(.corridors, 0, 2 * j + 1, .glyph)
            see(.sentinel, j, 0, .body)
            see(.sentinel, j, 1, .glyph)
            see(.sweep, j, 0, .sweep, y: Expected.height(t))
        }
        see(.traveler, 0, 0, .traveler)
        for tick in 0...level.horizon {
            let want: PartClass = tick < t ? .echoPast : (tick == t ? .echoPresent : .echoFuture)
            see(.path, 0, 0, want, y: Expected.height(tick))
        }
        for text in wrong { problems.add(text) }
        for partClass in seen { classes[partClass, default: 0] += 1 }
        checkVerdict(snapshot, level, truth, states, tally: &tally, classes: &classes, problems: &problems)
    }

    /// The verdict's state, class and bands: one ring per tick of the hold, or one square frame.
    static func checkVerdict(_ snapshot: Snapshot, _ level: Level, _ truth: LabyrinthTruth, _ states: States,
                             tally: inout Tally, classes: inout [PartClass: Int], problems: inout Problems) {
        let name: String = "\(level.id) \(snapshot.patterns.line) tick \(snapshot.tick) verdict"
        guard let verdict = truth.verdict else {
            tally.stranded += 1
            if states.verdict != 0 || Scene.part(snapshot, .verdict) != nil { problems.add("\(name): stranded") }
            return
        }
        let got: PartClass = Shading.partClass(kind: .verdict, index: 0, code: 0, y: 2, states: states)
        let vertices: Int = Scene.part(snapshot, .verdict)?.mesh.positions.count ?? 0
        let segments: Int = verdict.contact ? 4 : LabyrinthSceneDetail.table[snapshot.detailTier].ringSegments
        let band: Int = Expected.bandCount(segments).v
        let bands: Int = vertices / band
        if vertices % band != 0 { problems.add("\(name): \(vertices) vertices") }
        classes[got, default: 0] += bands
        if verdict.contact {
            tally.contacts += bands
            tally.swaps += verdict.swapped ? 1 : 0
            if states.verdict != 2 || got != .contact || bands != 1 { problems.add("\(name): \(got), \(bands)") }
        } else {
            tally.rings += bands
            let isRight: Bool = states.verdict == 1 && got == .ring && bands == level.hold + 1
            if !isRight { problems.add("\(name): \(got), \(bands)") }
        }
    }

    @Test func statesEqualTheRules() throws {
        let look: LabyrinthLook = try Self.look(0)
        let sets: [Run] = try Self.checkedRuns()
        var tallies: [String: Tally] = ["start": Tally(), "target": Tally()]
        var counts: [String: [PartClass: Int]] = ["start": [:], "target": [:]]
        var problems: Problems = Problems()
        for run in sets {
            for snapshot in run.ticks {
                let isFocus: Bool = snapshot.tick == run.truth.focus
                var tally: Tally = isFocus ? tallies[run.setting] ?? Tally() : Tally()
                var classes: [PartClass: Int] = isFocus ? counts[run.setting] ?? [:] : [:]
                Self.checkRest(snapshot, run.level, run.truth, look, tally: &tally, classes: &classes,
                               problems: &problems)
                if isFocus {
                    tallies[run.setting] = tally
                    counts[run.setting] = classes
                }
            }
        }
        #expect(problems.count == 0, "\(problems.count): \(problems.first)")
        for setting in ["start", "target"] {
            for partClass in PartClass.allCases {
                print("PROBE classes \(setting) \(partClass) \(counts[setting]?[partClass] ?? 0)")
            }
        }
        // SC-R03G2005-003 (the model's `targets` and `starts` rows).
        let targets: Tally = Tally(doors: 225, doorsOpen: 83, sectors: 760, sectorsOpen: 265, tiles: 868, walked: 868,
                                   atExit: 100, goals: 100, rings: 236, contacts: 0, swaps: 0, stranded: 0)
        let starts: Tally = Tally(doors: 225, doorsOpen: 105, sectors: 760, sectorsOpen: 377, tiles: 868, walked: 533,
                                  atExit: 24, goals: 0, rings: 0, contacts: 86, swaps: 13, stranded: 14)
        #expect(tallies["target"] == targets, "\(String(describing: tallies["target"]))")
        #expect(tallies["start"] == starts, "\(String(describing: tallies["start"]))")
        try Self.checkEdgeStarts(sets, look)
        try Self.checkFixtureVerdicts(look)
        try Self.checkUnmatchedUpper(look)
    }

    /// The starts with a gate that never opens (a pane at every tick) and tl-001's start `111` (never one).
    static func checkEdgeStarts(_ sets: [Run], _ look: LabyrinthLook) throws {
        var never: Int = 0
        for run in sets where run.setting == "start" {
            var shut: [Int] = []
            for gate in 0..<run.level.gateCount where !run.patterns.gates[gate].contains(1) { shut.append(gate) }
            never += shut.isEmpty ? 0 : 1
            for snapshot in run.ticks {
                let states: States = rest(snapshot, run.level, look)
                for gate in shut { #expect(states.closure[gate] == 1 && states.hasPane(gate), "\(run.level.id)") }
            }
        }
        #expect(never == 18, "starts with a gate that never opens: \(never)")
        let open: Run = try run("tl-001", "start")
        #expect(open.patterns.line == "111")
        for a in 0..<open.level.horizon {
            for frame in 0...18 {
                let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: frame, length: 18))
                let states: States = Self.states(open.ticks, blend, open.level, look)
                #expect(states.closure[0] == 0 && !states.hasPane(0), "always open at \(a), frame \(frame)")
            }
        }
    }

    /// The physical verdicts of the two fixtures at every tick: no red after the hold, red on an impossible level.
    static func checkFixtureVerdicts(_ look: LabyrinthLook) throws {
        let after: Level = try Fixtures.cxAfter()
        let swap: Level = try Fixtures.cxSwap()
        let cases: [(level: Level, patterns: LabyrinthPatterns)] = [
            (level: after, patterns: Fixtures.cxAfterSolution), (level: swap, patterns: swap.startPatterns),
        ]
        for one in cases {
            let truth: LabyrinthTruth = LabyrinthTruth(one.level, one.patterns)
            var classes: [PartClass: Int] = [:]
            var tally: Tally = Tally()
            var problems: Problems = Problems()
            for tick in 0...one.level.horizon {
                let snapshot: Snapshot = try Compiler.compile(one.level, patterns: one.patterns, tick: tick, tier: 3)
                checkRest(snapshot, one.level, truth, look, tally: &tally, classes: &classes, problems: &problems)
            }
            #expect(problems.count == 0, "\(problems.first)")
            if one.level.id == after.id {
                #expect(truth.verdict?.text == "escaped:7+2", "\(String(describing: truth.verdict))")
                let late: LabyrinthTick = truth.readout.ticks[10]
                #expect(late.cells[0] == late.cells[1], "the sentinel stands on the exit at tick 10")
                #expect(classes[.contact] == nil && classes[.ring] == 3 * 11, "rings only")
            } else {
                #expect(truth.judgement == "impossible" && truth.verdict?.text == "caught:3:0s@3,2")
                #expect(classes[.contact] == 12 && classes[.ring] == nil, "one frame at each of 12 ticks")
            }
        }
    }

    /// During a step without the snapshot of the next tick the states rest on the lower tick.
    static func checkUnmatchedUpper(_ look: LabyrinthLook) throws {
        let run: Run = try Self.run("tl-061", "target")
        let other: Run = try Self.run("tl-061", "start")
        let level: Level = run.level
        let a: Int = 5
        let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: 9, length: 18))
        let present: Present = Present(blend: blend)
        let resting: States = rest(run.ticks[a], level, look)
        let rich: Snapshot = try Compiler.compile(level, patterns: run.patterns, tick: a + 1, tier: 0)
        let foreign: Snapshot = try Self.run("tl-081", "target").ticks[a + 1]
        let uppers: [(name: String, snapshot: Snapshot?)] = [
            (name: "none", snapshot: nil), (name: "the same tick", snapshot: run.ticks[a]),
            (name: "two ticks on", snapshot: run.ticks[a + 2]), (name: "other patterns", snapshot: other.ticks[a + 1]),
            (name: "another tier", snapshot: rich), (name: "another level", snapshot: foreign),
        ]
        for upper in uppers {
            let states: States = States(lower: run.ticks[a], upper: upper.snapshot, level: level, present: present,
                                        look: look)
            #expect(states == resting, "\(upper.name) rests on tick \(a)")
        }
        let moving: States = States(lower: run.ticks[a], upper: run.ticks[a + 1], level: level, present: present,
                                    look: look)
        #expect(moving != resting && moving.rise > 0, "the matching snapshot does move")
    }

    @Test func goalReadsTheVerdict() throws {
        let look: LabyrinthLook = try Self.look(0)
        var standing: Int = 0
        for run in try Self.checkedRuns() where run.setting == "start" {
            let focus: Int = run.truth.focus
            let exit: Bool = run.truth.readout.ticks[focus].routeIndex == run.last
            standing += exit && run.truth.verdict?.contact == true ? 1 : 0
            for snapshot in run.ticks {
                #expect(Self.rest(snapshot, run.level, look).goal == 0, "\(run.level.id) tick \(snapshot.tick)")
            }
        }
        #expect(standing == 24, "travelers on the exit of a caught start: \(standing)")
        let caught: Run = try Self.run("tl-001", "start")
        let shown: Snapshot = try #require(caught.ticks.count > 4 ? caught.ticks[4] : nil)
        #expect(caught.truth.focus == 4 && shown.verdict?.hasPrefix("caught:4:0") == true)
        #expect(caught.truth.readout.ticks[4].routeIndex == caught.last, "it stands on the exit")
        let dark: States = Self.rest(shown, caught.level, look)
        #expect(dark.goal == 0 && dark.verdict == 2)
        #expect(Shading.partClass(kind: .route, index: 0, code: caught.last + 1, y: 0.13, states: dark) == .goalDim)
        // In an escaped run the goal lights with the step that reaches the exit, by its share.
        for run in try Self.targetRuns() {
            let arrival: Int = run.truth.focus
            #expect(run.escaped && run.truth.readout.ticks[arrival - 1].routeIndex == run.last - 1)
            for frame in [0, 5, 9, 15, 18] {
                let blend: TickBlend = try #require(TickBlend(from: arrival - 1, to: arrival, frame: frame, length: 18))
                let goal: Double = Self.states(run.ticks, blend, run.level, look).goal
                #expect(abs(goal - blend.progress) < 1e-12, "\(run.level.id) frame \(frame): \(goal)")
            }
        }
    }

    @Test func doorsSpanAsCompiled() throws {
        let look: LabyrinthLook = try Self.look(0)
        var alongX: Int = 0
        var alongZ: Int = 0
        for run in try Self.targetRuns() {
            let states: States = Self.rest(run.ticks[0], run.level, look)
            for gate in 0..<run.level.gateCount {
                let part: Part = try #require(Scene.part(run.ticks[0], .door, gate))
                let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(part.mesh)
                let x: Double = box.hi.x - box.lo.x
                let z: Double = box.hi.z - box.lo.z
                #expect(abs(max(x, z) - 0.84) < 1e-9 && abs(min(x, z) - 0.12) < 1e-9, "\(run.level.id) gate \(gate)")
                #expect(states.spansZ[gate] == (z > x), "\(run.level.id) gate \(gate)")
                let middle: Plan = Plan((box.hi.x + box.lo.x) / 2, (box.hi.z + box.lo.z) / 2)
                #expect(Self.gap(states.centres[gate], middle) < 1e-9, "\(run.level.id) gate \(gate)")
                if z > x { alongZ += 1 } else { alongX += 1 }
            }
        }
        #expect(alongX + alongZ == 225 && alongX > 0 && alongZ > 0, "\(alongX) along x, \(alongZ) along z")
    }

    // MARK: T-R03G2005-026 — motion and glow

    /// The closure share d(p) = clamp((p − 0.75) ÷ 0.25, 0, 1), written out.
    static func doorShare(_ p: Double) -> Double { min(max((p - 0.75) / 0.25, 0), 1) }

    @Test func doorsHoldThroughThePassage() throws {
        let look: LabyrinthLook = try Self.look(0)
        for step in 0...40 {
            let p: Double = Double(step) / 40
            #expect(abs(Shading.doorShare(p, look: look) - Self.doorShare(p)) < 1e-12, "d(\(p))")
        }
        #expect(Shading.doorShare(0.75, look: look) == 0 && Shading.doorShare(1, look: look) == 1)
        var passages: Int = 0
        var shut: Int = 0
        var early: Int = 0
        var problems: Problems = Problems()
        for run in try Self.targetRuns() {
            let level: Level = run.level
            let ticks: [LabyrinthTick] = run.truth.readout.ticks
            for a in 0..<level.horizon {
                Self.checkClosures(run, a, look, &problems)
                for gate in 0..<level.gateCount {
                    let place: Int = level.gateIndices[gate]
                    guard ticks[a].routeIndex != place, ticks[a + 1].routeIndex == place else { continue }
                    passages += 1
                    #expect(run.patterns.isOpen(gate, atTick: a, loop: level.loop), "no passage through a closed door")
                    if run.patterns.isOpen(gate, atTick: a + 1, loop: level.loop) { continue }
                    shut += 1
                    for n in 16...20 {
                        for frame in 0...n {
                            let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: frame, length: n))
                            let closure: Double = Self.states(run.ticks, blend, level, look).closure[gate]
                            if blend.progress <= 0.75 && closure != 0 { early += 1 }
                            if frame == n && closure != 1 { problems.add("\(level.id) gate \(gate) is open at p = 1") }
                        }
                    }
                }
            }
        }
        print("PROBE passages \(shut) \(early)")
        #expect(passages == 225 && shut == 209, "\(passages) passages, \(shut) shut in the next slot")
        #expect(early == 0, "no pane falls before p = 0.75")
        #expect(problems.count == 0, "\(problems.count): \(problems.first)")
        try Self.checkRollingPane(look)
    }

    /// Every gate's closure over the 19 frames of step a: the written-out mix, and never back towards its start.
    static func checkClosures(_ run: Run, _ a: Int, _ look: LabyrinthLook, _ problems: inout Problems) {
        let level: Level = run.level
        var last: [Double] = Array(repeating: 0, count: level.gateCount)
        for frame in 0...18 {
            guard let blend = TickBlend(from: a, to: a + 1, frame: frame, length: 18) else {
                problems.add("\(level.id) step \(a) has no frame \(frame)")
                return
            }
            let states: States = states(run.ticks, blend, level, look)
            for gate in 0..<level.gateCount {
                let from: Double = run.patterns.isOpen(gate, atTick: a, loop: level.loop) ? 0 : 1
                let to: Double = run.patterns.isOpen(gate, atTick: a + 1, loop: level.loop) ? 0 : 1
                let want: Double = from + (to - from) * doorShare(blend.progress)
                let got: Double = states.closure[gate]
                let isMonotone: Bool = frame == 0 || (got - last[gate]) * (to - from) >= 0
                let isStill: Bool = from != to || got == from
                if abs(got - want) > 1e-12 || !isMonotone || !isStill {
                    problems.add("\(level.id) step \(a) frame \(frame) gate \(gate): \(got), not \(want)")
                }
                last[gate] = got
            }
        }
    }

    /// The pane of tl-061's changing doors: y′ = 0.84 − (0.84 − y) · c, n = (n.x, n.y ÷ c, n.z), none at c = 0.
    static func checkRollingPane(_ look: LabyrinthLook) throws {
        let run: Run = try Self.run("tl-061", "target")
        let level: Level = run.level
        var rolled: Int = 0
        for a in 0..<level.horizon {
            for gate in 0..<level.gateCount {
                let first: Bool = run.patterns.isOpen(gate, atTick: a, loop: level.loop)
                let second: Bool = run.patterns.isOpen(gate, atTick: a + 1, loop: level.loop)
                if first == second { continue }
                let holder: Snapshot = first ? run.ticks[a + 1] : run.ticks[a]
                let part: Part = try #require(Scene.part(holder, .door, gate))
                let codes: [Int] = try #require(try Self.codes(part, holder, level))
                for frame in [0, 9, 12, 13, 15, 17, 18] {
                    let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: frame, length: 18))
                    let states: States = Self.states(run.ticks, blend, level, look)
                    rolled += try roll(part, codes, gate, states)
                }
            }
        }
        #expect(rolled > 0, "some pane rolled")
    }

    /// Checks every vertex of one coded door under `states`; returns the pane vertices drawn.
    static func roll(_ part: Part, _ codes: [Int], _ gate: Int, _ states: States) throws -> Int {
        let closure: Double = states.closure[gate]
        var drawn: Int = 0
        for v in 0..<codes.count {
            let at: RGB = simd(part.mesh.positions[v])
            let normal: RGB = simd(part.mesh.normals[v])
            let got: (position: RGB, normal: RGB)? = Shading.moved(
                kind: .door, index: gate, code: codes[v], position: at, normal: normal, states: states)
            if codes[v] != 3 {
                #expect(got?.position == at && got?.normal == normal, "the frame of a door stands still")
                continue
            }
            guard closure > 0 else {
                #expect(got == nil, "no pane at closure 0")
                continue
            }
            let want: RGB = RGB(at.x, 0.84 - (0.84 - at.y) * closure, at.z)
            let slope: RGB = unit(RGB(normal.x, normal.y / closure, normal.z))
            let found: (position: RGB, normal: RGB) = try #require(got)
            #expect(difference(found.position, want) < 1e-12, "pane vertex \(v) at closure \(closure)")
            #expect(difference(unit(found.normal), slope) < 1e-9, "pane normal \(v) at \(closure)")
            drawn += 1
        }
        return drawn
    }

    @Test func swappingBodiesMeet() throws {
        let look: LabyrinthLook = try Self.look(0)
        let run: Run = try Self.run("tl-063", "start")
        let level: Level = run.level
        #expect(run.patterns.line == "0001|0100|0001")
        let ticks: [LabyrinthTick] = run.truth.readout.ticks
        #expect(ticks[4].cells[0] == 13 && ticks[5].cells[0] == 12, "the traveler steps from 13 to 12")
        #expect(ticks[4].cells[2] == 12 && ticks[5].cells[2] == 13, "sentinel 1 steps from 12 to 13")
        #expect(run.truth.verdict?.swapped == true && run.truth.verdict?.tick == 5)
        let blend: TickBlend = try #require(TickBlend(from: 4, to: 5, frame: 9, length: 18))
        #expect(abs(blend.progress - 0.5) < 1e-12)
        let states: States = Self.states(run.ticks, blend, level, look)
        let middle: Plan = (Self.plan(level, 13) + Self.plan(level, 12)) / 2
        #expect(Self.gap(Self.plan(level, 13) + states.travelerShift, middle) < 1e-12, "the traveler")
        #expect(Self.gap(Self.plan(level, 12) + states.sentinelShifts[1], middle) < 1e-12, "sentinel 1")
        // The drawn bodies meet as well, and the contact frame stands over the place.
        let bodies: [(kind: LabyrinthPartKind, index: Int)] = [(.traveler, 0), (.sentinel, 1)]
        for body in bodies {
            let part: Part = try #require(Scene.part(run.ticks[4], body.kind, body.index))
            // The tag of sentinel 1 is a triangle and not centred on its box, so the body's 6 (2 b + 2)² − 4 vertices
            // alone are read.
            let bevel: Int = LabyrinthSceneDetail.table[3].bevelSegments
            let count: Int = body.kind == .sentinel ? Expected.boxCount(bevel).v : part.mesh.positions.count
            var x: Span = Span()
            var z: Span = Span()
            for v in 0..<count {
                let moved: (position: RGB, normal: RGB) = try #require(Shading.moved(
                    kind: body.kind, index: body.index, code: 0, position: Self.simd(part.mesh.positions[v]),
                    normal: Self.simd(part.mesh.normals[v]), states: states))
                x.add(moved.position.x)
                z.add(moved.position.z)
            }
            let centre: Plan = Plan((x.low + x.high) / 2, (z.low + z.high) / 2)
            #expect(Self.gap(centre, middle) < 1e-9, "\(body.kind) \(body.index) at \(centre)")
        }
        let frame: Part = try #require(Scene.part(run.ticks[4], .verdict))
        let box: (lo: Vec3, hi: Vec3) = LabyrinthMeshCheck.box(frame.mesh)
        let over: Plan = Plan((box.lo.x + box.hi.x) / 2, (box.lo.z + box.hi.z) / 2)
        #expect(Self.gap(over, middle) < 1e-9 && states.verdict == 2, "the contact frame")
    }

    /// What the frame pairs of one run add up to.
    struct ReverseRow: Sendable {
        var steps: Int = 0
        var waits: Int = 0
        var pairs: Int = 0
        var mismatches: Int = 0
        var naive: Int = 0
        var problems: Problems = Problems()
    }

    /// Every step of `run` forward and backward at N 16 … 20.
    static func reverse(_ run: Run, _ look: LabyrinthLook) -> ReverseRow {
        var row: ReverseRow = ReverseRow()
        let ticks: [LabyrinthTick] = run.truth.readout.ticks
        for a in 0..<run.level.horizon {
            row.steps += 1
            let waits: Bool = ticks[a].routeIndex == ticks[a + 1].routeIndex
            row.waits += waits ? 1 : 0
            for n in 16...20 {
                for frame in 0...n {
                    guard let there = TickBlend(from: a, to: a + 1, frame: frame, length: n),
                          let back = TickBlend(from: a + 1, to: a, frame: n - frame, length: n) else {
                        row.problems.add("\(run.level.id) step \(a): no blend")
                        continue
                    }
                    row.pairs += 1
                    let one: States = states(run.ticks, there, run.level, look)
                    let two: States = states(run.ticks, back, run.level, look)
                    let isSame: Bool = one == two && one.present.tau.bitPattern == two.present.tau.bitPattern
                    row.mismatches += isSame ? 0 : 1
                    if frame == 0 || frame == n {
                        let tick: Int = frame == 0 ? a : a + 1
                        let resting: States = rest(run.ticks[tick], run.level, look)
                        if one != resting || one.present != Present(tick: tick) {
                            row.problems.add("\(run.level.id) step \(a) frame \(frame) of \(n) does not rest")
                        }
                    } else if one.present.share != there.progress || one.present.tick != a {
                        row.problems.add("\(run.level.id) step \(a) frame \(frame) of \(n): \(one.present)")
                    }
                    if waits && one.travelerShift != .zero {
                        row.problems.add("\(run.level.id) step \(a): a waiting traveler moves")
                    }
                    // The rejected form: from the upper tick down, by the backward frame.
                    let down: Double = ease(Double(n - frame) / Double(n), .sine, .inOut)
                    let up: Double = ease(Double(frame) / Double(n), .sine, .inOut)
                    row.naive += Double(a) + up != Double(a + 1) - down ? 1 : 0
                }
            }
        }
        return row
    }

    @Test func stepsAreReversible() throws {
        let look: LabyrinthLook = try Self.look(0)
        let targets: [Run] = try Self.targetRuns()
        let rows: [ReverseRow] = Scene.parallel("look-steps", count: targets.count) { (job: Int) -> [ReverseRow] in
            [Self.reverse(targets[job], look)]
        }
        var sum: ReverseRow = ReverseRow()
        for row in rows {
            sum.steps += row.steps
            sum.waits += row.waits
            sum.pairs += row.pairs
            sum.mismatches += row.mismatches
            sum.naive += row.naive
            sum.problems.merge(row.problems)
        }
        print("PROBE reversible \(sum.pairs) \(sum.mismatches) naive=\(sum.naive)")
        #expect(sum.steps == 1_365 && sum.pairs == 129_675 && sum.mismatches == 0)
        #expect(sum.naive == 7_468, "the form by travel direction differs in \(sum.naive) pairs")
        #expect(sum.waits > 0 && sum.problems.count == 0, "\(sum.problems.count): \(sum.problems.first)")
        // The ends of the run: no snapshot before tick 0 or past H, so a step there has nothing to blend with.
        let run: Run = targets[0]
        let horizon: Int = run.level.horizon
        for tick in [-1, horizon + 1] {
            var refused: Int?
            if case .failure(.tick(let value)) = Scene.outcome(run.level, run.patterns, tick: tick, tier: 3) {
                refused = value
            }
            #expect(refused == tick, "tick \(tick) is outside the run")
        }
        let past: TickBlend = try #require(TickBlend(from: horizon, to: horizon + 1, frame: 9, length: 18))
        #expect(Self.states(run.ticks, past, run.level, look) == Self.rest(run.ticks[horizon], run.level, look))
        #expect(TickBlend(from: 0, to: 0, frame: 0, length: 18) == nil, "no step to the same tick")
        #expect(TickBlend(from: 0, to: 2, frame: 1, length: 18) == nil, "no step over a tick")
    }

    /// What the vertices of one run's steps add up to.
    struct MoveRow: Sendable {
        var vertices: Int = 0
        var problems: Problems = Problems()
    }

    @Test func movedVerticesMeetTheNextTick() throws {
        let look: LabyrinthLook = try Self.look(0)
        let targets: [Run] = try Self.targetRuns()
        let rows: [MoveRow] = Scene.parallel("look-moves", count: targets.count) { (job: Int) -> [MoveRow] in
            var row: MoveRow = MoveRow()
            for a in 0..<targets[job].level.horizon {
                do {
                    row.vertices += try Self.meet(targets[job], a, look, &row.problems)
                } catch {
                    row.problems.add("\(targets[job].level.id) step \(a): \(error)")
                }
            }
            return [row]
        }
        var sum: MoveRow = MoveRow()
        for row in rows {
            sum.vertices += row.vertices
            sum.problems.merge(row.problems)
        }
        #expect(sum.problems.count == 0, "\(sum.problems.count) of \(sum.vertices): \(sum.problems.first)")
        // On row 3 a step holds at least a traveler (37), a rail (22), a pointer (17) and a sentinel (92 and 72: its
        // circle tag; sentinel 0 is always there).
        #expect(sum.vertices >= 1_365 * (37 + 22 + 17 + 92 + 72), "\(sum.vertices) vertices were compared")
    }

    /// Compares every moved vertex of traveler, sentinels, rail and pointers at the end of step a with tick a + 1.
    static func meet(_ run: Run, _ a: Int, _ look: LabyrinthLook, _ problems: inout Problems) throws -> Int {
        let n: Int = 10_000_000
        let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: n - 1, length: n))
        let states: States = Self.states(run.ticks, blend, run.level, look)
        var parts: [(kind: LabyrinthPartKind, index: Int)] = [(.traveler, 0), (.cursor, 0)]
        for j in 0..<run.level.sentinelCount { parts.append((.sentinel, j)) }
        var count: Int = 0
        for wanted in parts {
            let lower: Part = try #require(Scene.part(run.ticks[a], wanted.kind, wanted.index))
            let upper: Part = try #require(Scene.part(run.ticks[a + 1], wanted.kind, wanted.index))
            let codes: [Int]? = try Self.codes(lower, run.ticks[a], run.level)
            try #require(lower.mesh.positions.count == upper.mesh.positions.count)
            for v in 0..<lower.mesh.positions.count {
                let moved: (position: RGB, normal: RGB)? = Shading.moved(
                    kind: wanted.kind, index: wanted.index, code: codes?[v] ?? 0,
                    position: simd(lower.mesh.positions[v]), normal: simd(lower.mesh.normals[v]), states: states)
                count += 1
                guard let moved else {
                    problems.add("\(run.level.id) step \(a) \(wanted.kind) vertex \(v) is not drawn")
                    continue
                }
                let off: Double = difference(moved.position, simd(upper.mesh.positions[v]))
                let turned: Double = difference(moved.normal, simd(upper.mesh.normals[v]))
                if off > 1e-12 || turned > 1e-12 {
                    problems.add("\(run.level.id) step \(a) \(wanted.kind) \(wanted.index) vertex \(v): \(off)")
                }
            }
        }
        return count
    }

    /// r03-g20-wide's board with all gates closed over a loop of `loop` slots.
    static func wide(loop: Int) throws -> Level {
        let wide: Level = try Fixtures.wide()
        let closed: [Int] = Array(repeating: 0, count: loop)
        return try Level(
            id: "r03-g20-loop-\(loop)", columns: wide.columns, rows: wide.rows, route: wide.route,
            gateIndices: wide.gateIndices, gatePatterns: Array(repeating: closed, count: wide.gateCount), loop: loop,
            sentinelPivots: wide.sentinelPivots, sentinelAxes: wide.sentinelAxes,
            sentinelAmplitudes: wide.sentinelAmplitudes, sentinelOffsets: wide.sentinelOffsets,
            sentinelDirections: wide.sentinelDirections, hold: wide.hold, horizon: wide.horizon, budget: wide.budget)
    }

    @Test func pointersWrapWithTheLoop() throws {
        let look: LabyrinthLook = try Self.look(0)
        for loop in 2...8 {
            let level: Level = try Self.wide(loop: loop)
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
            var ticks: [Snapshot] = []
            for tick in 0...(2 * loop) {
                ticks.append(try cache.snapshot(patterns: level.startPatterns, tick: tick, tier: 3))
            }
            for a in 0..<(2 * loop) { try Self.turn(level, ticks, a, look) }
        }
    }

    /// Follows the pointers of `level` through step a: one slot clockwise, also from the last slot to the first.
    static func turn(_ level: Level, _ ticks: [Snapshot], _ a: Int, _ look: LabyrinthLook) throws {
        let loop: Int = level.loop
        let full: Double = 2 * Double.pi / Double(loop)
        var last: Double = -1
        for frame in 0...18 {
            let blend: TickBlend = try #require(TickBlend(from: a, to: a + 1, frame: frame, length: 18))
            let states: States = Self.states(ticks, blend, level, look)
            let tick: Int = frame == 18 ? a + 1 : a
            let slot: Int = tick % loop
            #expect(states.slots == SIMD2<Int>(slot, (tick + 1) % loop), "loop \(loop), step \(a), frame \(frame)")
            let share: Double = frame > 0 && frame < 18 ? blend.progress : 0
            let from: Plan = spoke(Double(slot), loop: loop)
            let want: Plan = spoke(Double(slot) + share, loop: loop) - from
            for gate in 0..<6 {
                #expect(gap(states.pointerShifts[gate], want) < 1e-12, "gate \(gate), frame \(frame)")
            }
            // The turn since the start of the step, clockwise from above: it only grows, up to 2π ÷ L.
            let start: Plan = spoke(Double(a % loop), loop: loop)
            let here: Plan = from + states.pointerShifts[0]
            let cross: Double = start.x * here.y - start.y * here.x
            let along: Double = start.x * here.x + start.y * here.y
            var turned: Double = atan2(cross, along)
            if turned < -1e-9 { turned += 2 * Double.pi }
            #expect(turned > last - 1e-12 && turned < full + 1e-9, "loop \(loop), step \(a): \(turned)")
            last = turned
        }
        #expect(abs(last - full) < 1e-9, "loop \(loop), step \(a) turns one slot")
    }

    @Test func cameraIsTheSameAtEveryTick() throws {
        var ticks: Int = 0
        for run in try Self.checkedRuns() {
            let first: OrbitCamera = Compiler.camera(run.ticks[0])
            for snapshot in run.ticks {
                ticks += 1
                #expect(Compiler.camera(snapshot) == first, "\(run.level.id) \(run.setting) tick \(snapshot.tick)")
            }
        }
        #expect(ticks == 2 * (1_365 + 100), "\(ticks) ticks")
    }

    @Test func glowingClassesKeepTheirBand() throws {
        let look: LabyrinthLook = try Self.look(0)
        let sights: [Sight] = Self.sights(step: 1)
        // The breath over one beat period stays within the ends the shades below are taken at.
        var breath: Span = Span()
        for period in [218, 240, 267] {
            for beat in 0..<period { breath.add(Shading.breath(look: look, beat: beat, period: period)) }
        }
        #expect(breath.low >= 0.95 - 1e-12 && breath.high <= 1.05 + 1e-12, "\(breath)")
        #expect(breath.low < 0.9501 && breath.high > 1.0499, "the breath reaches its ends: \(breath)")
        // The model's full ranges (tl_figures.py, every visible normal, after the fit).
        let model: [(partClass: PartClass, low: Double, high: Double)] = [
            (.lintelOpen, 0.5624, 0.9324), (.traveler, 0.7117, 0.9430), (.echoPresent, 0.7788, 0.9010),
            (.goalLit, 0.8379, 0.9100), (.ring, 0.7071, 0.9500),
        ]
        var spans: [PartClass: Span] = [:]
        var half: Span = Span()
        for palette in LabyrinthPalette.allCases {
            var own: [PartClass: Span] = [:]
            for shade in Self.glowingShades(look, palette) {
                var span: Span = own[shade.partClass] ?? Span()
                for sight in sights { span.add(Self.shown(shade, sight, look)) }
                own[shade.partClass] = span
            }
            for one in model {
                let span: Span = own[one.partClass] ?? Span()
                print("PROBE glow-range \(one.partClass) \(palette) \(Self.fixed(span.low)) \(Self.fixed(span.high))")
                #expect(span.low >= Self.glowFloor && span.high <= Self.glowCeiling, "\(one.partClass) \(palette)")
                var all: Span = spans[one.partClass] ?? Span()
                all.add(span.low)
                all.add(span.high)
                spans[one.partClass] = all
            }
            let echo: Span = Self.halfPresence(look, palette, sights)
            print("PROBE glow-range halfPresence \(palette) \(Self.fixed(echo.low)) \(Self.fixed(echo.high))")
            half.add(echo.low)
            half.add(echo.high)
        }
        for one in model {
            let span: Span = spans[one.partClass] ?? Span()
            #expect(abs(span.low - one.low) < 1e-4, "\(one.partClass) from \(span.low), the model \(one.low)")
            #expect(abs(span.high - one.high) < 1e-4, "\(one.partClass) to \(span.high), the model \(one.high)")
        }
        #expect(half.low > 0.4408 && half.high < 0.5756, "each echo at half presence: \(half)")
        #expect(abs(half.low - 0.4409) < 1e-4 && abs(half.high - 0.5755) < 1e-4, "the model's half: \(half)")
    }

    /// Four decimals.
    static func fixed(_ value: Double) -> String { String(format: "%.4f", value) }

    /// The range of one of the two echoes half a step from the present: the upper one (past 0) and the lower one (past
    /// 0.5, with the pulse 1 ± 0.2 · 0.5).
    static func halfPresence(_ look: LabyrinthLook, _ palette: LabyrinthPalette, _ sights: [Sight]) -> Span {
        var span: Span = Span()
        let sides: [(past: Double, pulse: Double)] = [(0, 1), (0.5, 0.9), (0.5, 1.1)]
        for breath in [0.95, 1.05] {
            for opacity in [0.85, 1.15] {
                for side in sides {
                    var i: Inputs = point(look, palette)
                    i.breath = breath
                    i.presence = GhostTrail.presence(tick: 4, present: 4.5)
                    i.weight = ghost(age: 0.5, look, opacity: opacity)
                    i.past = side.past
                    i.pulse = side.pulse
                    for sight in sights { span.add(shown((.echoPresent, i), sight, look)) }
                }
            }
        }
        return span
    }

    // MARK: T-R03G2005-030 — table, refusals, varieties, tiers

    /// One plain number of a look: its name, its place in the values, its range and its value on tiers 0 … 3.
    struct NumberField {
        let name: String
        let path: WritableKeyPath<Values, Double>
        let range: ClosedRange<Double>
        let values: [Double]

        init(_ name: String, _ path: WritableKeyPath<Values, Double>, _ range: ClosedRange<Double>,
             _ values: Double...) {
            self.name = name
            self.path = path
            self.range = range
            self.values = values.count == 1 ? Array(repeating: values[0], count: 4) : values
        }
    }

    /// The numbers before the two integers, in declaration order (data-model.md §LabyrinthLook values).
    static func numberFields() -> [NumberField] {
        var out: [NumberField] = []
        out.append(NumberField("bedAlbedo", \Values.bedAlbedo, 0...1, 0.25))
        out.append(NumberField("stoneAlbedo", \Values.stoneAlbedo, 0...1, 0.30))
        out.append(NumberField("brassAlbedo", \Values.brassAlbedo, 0...1, 0.45))
        out.append(NumberField("steelAlbedo", \Values.steelAlbedo, 0...1, 0.40))
        out.append(NumberField("bedCore", \Values.bedCore, 0...1, 0.33))
        out.append(NumberField("tileCore", \Values.tileCore, 0...1, 0.12))
        out.append(NumberField("goalCore", \Values.goalCore, 0...1, 0.22))
        out.append(NumberField("railCore", \Values.railCore, 0...1, 0.25))
        out.append(NumberField("brassCore", \Values.brassCore, 0...1, 0.04))
        out.append(NumberField("steelCore", \Values.steelCore, 0...1, 0.03))
        out.append(NumberField("bodyCore", \Values.bodyCore, 0...1, 0.06))
        out.append(NumberField("travelerCore", \Values.travelerCore, 0...1, 0.10))
        out.append(NumberField("echoCore", \Values.echoCore, 0...1, 0.30))
        out.append(NumberField("openCore", \Values.openCore, 0...1, 0.22))
        out.append(NumberField("dimLevel", \Values.dimLevel, 0...1, 0.5))
        out.append(NumberField("walkedTint", \Values.walkedTint, 0...1, 0.4))
        out.append(NumberField("walkedGain", \Values.walkedGain, 1...3, 1.8))
        out.append(NumberField("railTint", \Values.railTint, 0...1, 0.35))
        out.append(NumberField("bodyTint", \Values.bodyTint, 0...1, 0.2))
        out.append(NumberField("panelTint", \Values.panelTint, 0...1, 0.35))
        out.append(NumberField("closedShade", \Values.closedShade, 0...1, 0.65))
        out.append(NumberField("slotGain", \Values.slotGain, 1...2, 1.6))
        out.append(NumberField("slatDark", \Values.slatDark, 0...1, 0.4))
        out.append(NumberField("panelAlpha", \Values.panelAlpha, 0.2...0.8, 0.55))
        out.append(NumberField("pastTint", \Values.pastTint, 0...1, 0.35))
        out.append(NumberField("futureTint", \Values.futureTint, 0...1, 0.35))
        out.append(NumberField("pathShare", \Values.pathShare, 0...1, 0.8))
        out.append(NumberField("sweepShare", \Values.sweepShare, 0...1, 0.55))
        out.append(NumberField("ghostLife", \Values.ghostLife, 1...24, 8))
        out.append(NumberField("ghostCurve", \Values.ghostCurve, 0.5...4, 1.5))
        out.append(NumberField("ghostFloor", \Values.ghostFloor, 0.1...0.8, 0.35))
        out.append(NumberField("travelerLevel", \Values.travelerLevel, 0...1.5, 0.66))
        out.append(NumberField("presentLevel", \Values.presentLevel, 0...1.5, 0.62))
        out.append(NumberField("openLevel", \Values.openLevel, 0...1.5, 0.74))
        out.append(NumberField("goalLevel", \Values.goalLevel, 0...1.5, 0.66))
        out.append(NumberField("ringLevel", \Values.ringLevel, 0...1.5, 0.70))
        out.append(NumberField("filmMin", \Values.filmMin, 100...1_000, 240))
        out.append(NumberField("filmMax", \Values.filmMax, 100...1_000, 480))
        out.append(NumberField("filmIndex", \Values.filmIndex, 1.2...2.0, 1.45))
        out.append(NumberField("filmShare", \Values.filmShare, 0...1, 0.40, 0.40, 0.25, 0))
        out.append(NumberField("pulseLength", \Values.pulseLength, 0.05...1, 0.5))
        out.append(NumberField("pulseAmplitude", \Values.pulseAmplitude, 0...0.3, 0.20, 0.20, 0.12, 0))
        out.append(NumberField("rhythmAmplitude", \Values.rhythmAmplitude, 0...0.1, 0.05))
        return out
    }

    /// The door hold, the 46th number, written after the two integers.
    static func holdField() -> NumberField { NumberField("doorHold", \Values.doorHold, 0.5...0.9, 0.75) }

    /// The shared light of the earlier looks.
    static func sharedLight() throws -> LitLight {
        try LitLight(keyLight: RGB(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: RGB(0.10, 0.11, 0.14),
                     ambientGround: RGB(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
    }

    /// The line of `tier` from the numbers of the spec, in the order of data-model.md §Canonical encoding.
    static func tierLine(_ tier: Int) throws -> String {
        var fields: [String] = [String(tier)]
        fields += try sharedLight().encodingFields
        for field in numberFields() { fields.append(LookEncoding.number(field.values[tier])) }
        fields += ["240", "18", LookEncoding.number(0.75)]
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

    @Test func digestAndLines() throws {
        let table: LabyrinthLookTable = LabyrinthLookTable.standard
        let lines: [String] = table.lines()
        try #require(lines.count == 6)
        for i in 0..<6 {
            let breaks: Int = lines[i].filter { $0 == "\n" }.count
            #expect(lines[i].hasSuffix("\n") && breaks == 1, "line \(i) ends in one LF")
            let count: Int = lines[i].dropLast().split(separator: " ", omittingEmptySubsequences: false).count
            #expect(count == Self.lineFields[i], "line \(i): \(count) fields")
        }
        #expect(lines[0] == "tl-look 1\n")
        var constants: [LookConstant] = []
        for colour in [Self.brass, Self.steel, Self.frosted, Self.slate, Self.red, Self.stone] {
            constants.append(.color(colour))
        }
        for scalar in [0.30, 0.25, 0.07, 0.20, 2.5, 0.35, 0, 0.55] { constants.append(.scalar(scalar)) }
        #expect(lines[1] == LookEncoding.constantsLine(constants))
        #expect(Shading.constants == constants, "the constants have one owner")
        for tier in 0...3 {
            let want: String = try Self.tierLine(tier)
            #expect(lines[tier + 2] == want, "tier \(tier) field by field")
        }
        let digest: String = table.digest
        print("PROBE tl-look-digest \(digest)")
        print("PROBE tl-look-digest-model \(Self.modelLookDigest)")
        #expect(digest.count == 64 && digest == LookEncoding.digest(lines), "SHA-256 of the lines")
        for character in digest { #expect("0123456789abcdef".contains(character)) }
    }

    /// The refusal of `values`, or nil for an accepted look.
    static func refusal(_ values: Values) -> LookError? {
        refusal { () throws(LookError) in _ = try LabyrinthLook(values: values) }
    }

    /// The refusal of `body`, or nil.
    static func refusal(of body: () throws(LookError) -> Void) -> LookError? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is the range refusal of exactly `field` with `value` (a NaN equals a NaN).
    static func isRange(_ error: LookError?, _ field: String, _ value: Double) -> Bool {
        guard case let .range(found, number)? = error, error?.reasonCode == reasonCode else { return false }
        return found == field && (number == value || (number.isNaN && value.isNaN))
    }

    /// Expects `values` to be refused as `field` with `value`, and counts it.
    static func expectRefused(_ values: Values, _ field: String, _ value: Double, _ count: inout Int) {
        let error: LookError? = refusal(values)
        #expect(isRange(error, field, value), "\(field) \(value): \(String(describing: error))")
        count += error == nil ? 0 : 1
    }

    @Test func invalidLooksAreRefused() throws {
        for tier in 0...3 { #expect(Self.refusal(Values(tier: tier)) == nil, "standard tier \(tier)") }
        let good: Values = Values(tier: 0)
        var count: Int = 0
        for tier in [-1, 4] {
            let error: LookError? = Self.refusal(Values(tier: tier))
            #expect(error == .tier(tier) && error?.reasonCode == Self.reasonCode)
        }
        // Every number below, above, at NaN and at infinity; its range ends are accepted.
        for field in Self.numberFields() + [Self.holdField()] {
            let bad: [Double] = [field.range.lowerBound - 0.01, field.range.upperBound + 0.01, .nan, .infinity]
            for value in bad {
                var v: Values = good
                v[keyPath: field.path] = value
                Self.expectRefused(v, field.name, value, &count)
            }
            for value in [field.range.lowerBound, field.range.upperBound] {
                if field.name == "filmMin" && value == 1_000 { continue }
                if field.name == "filmMax" && value == 100 { continue }
                var v: Values = good
                v[keyPath: field.path] = value
                #expect(Self.refusal(v) == nil, "\(field.name) \(value) is a range end")
            }
        }
        #expect(count == 176, "44 numbers, four refusals each: \(count)")
        for period in [59, 721, 0, -240] {
            var v: Values = good
            v.beatPeriod = period
            Self.expectRefused(v, "beatPeriod", Double(period), &count)
        }
        for frames in [-1, 1, 15, 61] {
            var v: Values = good
            v.transitionFrames = frames
            Self.expectRefused(v, "transitionFrames", Double(frames), &count)
        }
        for (period, frames) in [(60, 0), (720, 16), (240, 60)] {
            var v: Values = good
            v.beatPeriod = period
            v.transitionFrames = frames
            #expect(Self.refusal(v) == nil, "\(period) and \(frames) are range ends")
        }
        for (low, high) in [(480.0, 480.0), (600.0, 500.0), (1_000.0, 480.0), (240.0, 100.0)] {
            var v: Values = good
            v.filmMin = low
            v.filmMax = high
            Self.expectRefused(v, "filmOrder", low, &count)
        }
        // "amplitudeSum" cannot fire: the largest pair the two ranges allow is accepted.
        var limit: Values = good
        limit.pulseAmplitude = 0.3
        limit.rhythmAmplitude = 0.1
        #expect(Self.refusal(limit) == nil, "0.3 + 0.1 is the limit 0.4 itself")
        try Self.checkCollectionRefusals(good, &count)
        try Self.checkLaterBackdrop(good, &count)
        #expect(count == 176 + 12 + 10 + 2, "\(count) refusals")
        try Self.checkRefusalOrder(good)
        Self.checkHelperRefusals()
    }

    /// The ten looks whose palettes, backdrops or glow `init(values:)` refuses.
    static func checkCollectionRefusals(_ good: Values, _ count: inout Int) throws {
        var v: Values = good
        v.palettes.removeLast()
        expectRefused(v, "palettes", 4, &count)
        v = good
        v.palettes[2] = try Palette(id: "short", name: "short", stops: Array(stops[2].dropLast()))
        expectRefused(v, "palette.ember", 4, &count)
        v = good
        v.backdrops.append(v.backdrops[0])
        expectRefused(v, "backdrops", 6, &count)
        let names: [String] = ["inner.r", "inner.g", "inner.b", "outer.r", "outer.g", "outer.b"]
        for (k, name) in names.enumerated() {
            var inner: RGB = inners[1]
            var edge: RGB = outer
            if k < 3 { inner[k] = 0.051 } else { edge[k - 3] = 0.051 }
            v = good
            v.backdrops[1] = try RadialGradient(inner: inner, outer: edge, radius: 1, falloff: 1.5)
            expectRefused(v, "backdrop.verdigris.\(name)", 0.051, &count)
        }
        // 0.5 · (1 − 0.5) = 0.25 is not above the cap 0.25.
        v = good
        v.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0.1)
        expectRefused(v, "glow.softStart", 0.25, &count)
    }

    /// Later palettes with a backdrop of their own (outer colour, radius and falloff unlike the first one's): each is
    /// checked, kept and drawn for itself.
    static func checkLaterBackdrop(_ good: Values, _ count: inout Int) throws {
        let edge: RGB = RGB(0.012, 0.020, 0.031)
        let changed: [(palette: LabyrinthPalette, gradient: RadialGradient)] = [
            (.ember, try RadialGradient(inner: inners[2], outer: edge, radius: 1, falloff: 1.5)),
            (.nocturne, try RadialGradient(inner: inners[3], outer: outer, radius: 0.8, falloff: 1.5)),
            (.aurora, try RadialGradient(inner: inners[4], outer: outer, radius: 1, falloff: 2.5)),
        ]
        var v: Values = good
        for (k, one) in changed.enumerated() { v.backdrops[k + 2] = one.gradient }
        let look: LabyrinthLook = try LabyrinthLook(values: v)
        for one in changed {
            #expect(look.backdrop(one.palette) == one.gradient, "\(one.palette) keeps its own backdrop")
            for step in 1...8 {
                let q: Double = Double(step) / 8
                let want: RGB = LitShading.encode(one.gradient.color(at: q))
                #expect(difference(Shading.backdrop(q: q, look: look, palette: one.palette), want) < 1e-12)
            }
        }
        for p in 0..<2 {
            let gradient: RadialGradient = look.backdrop(LabyrinthPalette.allCases[p])
            #expect(gradient == good.backdrops[p] && gradient.inner == inners[p] && gradient.outer == outer)
            #expect(gradient.radius == 1 && gradient.falloff == 1.5)
        }
        v.backdrops[3] = try RadialGradient(inner: inners[3], outer: RGB(0.01, 0.06, 0.01), radius: 0.8, falloff: 2)
        expectRefused(v, "backdrop.nocturne.outer.g", 0.06, &count)
        v.backdrops[3] = good.backdrops[3]
        v.backdrops[4] = try RadialGradient(inner: inners[4], outer: RGB(0.01, 0.01, 0.07), radius: 2, falloff: 1)
        expectRefused(v, "backdrop.aurora.outer.b", 0.07, &count)
    }

    /// Research D8's order: each look breaks two rules, the earlier one is named.
    static func checkRefusalOrder(_ good: Values) throws {
        var v: Values = good
        v.tier = 7
        v.bedAlbedo = .nan
        #expect(refusal(v) == .tier(7), "the tier comes first")
        v = good
        v.bedAlbedo = 2
        v.doorHold = .nan
        #expect(isRange(refusal(v), "doorHold", .nan), "a late NaN is named before an early value out of range")
        v = good
        v.stoneAlbedo = -1
        v.bedCore = 3
        #expect(isRange(refusal(v), "stoneAlbedo", -1), "the first value out of range")
        v = good
        v.transitionFrames = 5
        v.doorHold = 0.95
        #expect(isRange(refusal(v), "doorHold", 0.95), "the plain ranges come before the step's length")
        v.doorHold = 0.75
        v.filmMin = 700
        #expect(isRange(refusal(v), "transitionFrames", 5), "the step's length before the film's order")
        v.transitionFrames = 18
        v.palettes.removeLast()
        #expect(isRange(refusal(v), "filmOrder", 700), "the film's order before the palettes")
        v.filmMin = 240
        v.backdrops.removeLast()
        #expect(isRange(refusal(v), "palettes", 4), "the palettes before the backdrops")
        v.palettes = good.palettes
        v.glow = try GlowSetting(threshold: 0.4, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0.1)
        #expect(isRange(refusal(v), "backdrops", 4), "the backdrops before the glow")
    }

    /// The fields of a broken light, glow or gradient, named by the three internal helpers.
    static func checkHelperRefusals() {
        let sky: RGB = RGB(0.10, 0.11, 0.14)
        let ground: RGB = RGB(0.03, 0.03, 0.04)
        let light: LookError? = refusal { () throws(LookError) in
            _ = try LabyrinthLook.light(keyLight: .zero, keyIntensity: 0.9, ambientSky: sky, ambientGround: ground,
                                        specularPower: 48, specularIntensity: 0.35)
        }
        #expect(isRange(light, "light.keyLight", 0), "\(String(describing: light))")
        let bright: LookError? = refusal { () throws(LookError) in
            _ = try LabyrinthLook.light(keyLight: RGB(0, 1, 0), keyIntensity: .nan, ambientSky: sky,
                                        ambientGround: ground, specularPower: 48, specularIntensity: 0.35)
        }
        #expect(isRange(bright, "light.keyIntensity", .nan), "\(String(describing: bright))")
        let glow: LookError? = refusal { () throws(LookError) in
            _ = try LabyrinthLook.glow(threshold: 0.55, knee: 0.5, intensity: 1.6, radius: 8, quality: 0)
        }
        #expect(isRange(glow, "glow.intensity", 1.6), "\(String(describing: glow))")
        let soft: LookError? = refusal { () throws(LookError) in
            _ = try LabyrinthLook.glow(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0)
        }
        #expect(isRange(soft, "glow.softStart", 0.25), "\(String(describing: soft))")
        for (p, palette) in LabyrinthPalette.allCases.enumerated() {
            let night: LookError? = refusal { () throws(LookError) in
                _ = try LabyrinthLook.backdrop(palette: palette, inner: inners[p], outer: outer, radius: 0,
                                               falloff: 1.5)
            }
            #expect(isRange(night, "backdrop.\(palette.rawValue).radius", 0), "\(String(describing: night))")
        }
    }

    /// `entry` with other variety values.
    static func altered(_ entry: Entry, _ variety: [String: Double]) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
              attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
              moves: entry.moves, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: variety)
    }

    /// The refusal of three variety values, or nil.
    static func varietyRefusal(_ glow: Double, _ trail: Double, _ pace: Double) -> LookError? {
        refusal { () throws(LookError) in
            _ = try Variety(doorGlow: glow, trailOpacity: trail, sweepPace: pace)
        }
    }

    @Test func varietyRangesHold() throws {
        let look: LabyrinthLook = try Self.look(0)
        let entries: [Entry] = Scene.entries
        try #require(entries.count == 100)
        var lengths: [Int: Int] = [:]
        var beats: Span = Span()
        for entry in entries {
            let glow: Double = try #require(entry.variety["doorGlow"])
            let trail: Double = try #require(entry.variety["trailOpacity"])
            let pace: Double = try #require(entry.variety["sweepPace"])
            #expect(Self.varietyRefusal(glow, trail, pace) == nil, "\(entry.level.id) is accepted")
            let variety: Variety = Variety(entry: entry)
            #expect(variety.doorGlow == glow && variety.trailOpacity == trail && variety.sweepPace == pace)
            let n: Int = look.transitionLength(variety: variety)
            #expect(n == Int((18 / pace).rounded()), "\(entry.level.id): \(n)")
            lengths[n, default: 0] += 1
            let period: Int = look.beatPeriod(variety: variety)
            #expect(period == Int((240 / pace).rounded()), "\(entry.level.id): \(period)")
            beats.add(Double(period))
            #expect(LabyrinthPalette(name: entry.palette).rawValue == entry.palette, "a known palette")
        }
        #expect(lengths == [16: 2, 17: 28, 18: 28, 19: 27, 20: 15], "\(lengths)")
        #expect(beats.low == 219 && beats.high == 266, "stored beat periods \(beats)")
        let slow: Variety = try Variety(doorGlow: 0.8, trailOpacity: 0.85, sweepPace: 0.9)
        let fast: Variety = try Variety(doorGlow: 1.2, trailOpacity: 1.15, sweepPace: 1.1)
        #expect(look.transitionLength(variety: slow) == 20 && look.transitionLength(variety: fast) == 16)
        #expect(look.beatPeriod(variety: slow) == 267 && look.beatPeriod(variety: fast) == 218)
        // Never 1 … 15: a shorter step is raised to 16, a cut stays a cut.
        var values: Values = Values(tier: 0)
        values.transitionFrames = 16
        let short: LabyrinthLook = try LabyrinthLook(values: values)
        #expect(short.transitionLength(variety: fast) == 16)
        values.transitionFrames = 0
        let cut: LabyrinthLook = try LabyrinthLook(values: values)
        #expect(cut.transitionLength(variety: slow) == 0)
        try Self.checkVarietyFallbacks(entries[0])
    }

    /// No entry, a missing value or a bad one gives the neutral values; an unknown name gives nocturne; the throwing
    /// initialiser names the first non-finite value, else the first out of range.
    static func checkVarietyFallbacks(_ entry: Entry) throws {
        let neutral: Variety = Variety.neutral
        #expect(neutral.doorGlow == 1 && neutral.trailOpacity == 1 && neutral.sweepPace == 1)
        #expect(Variety(entry: nil) == neutral)
        for name in ["doorGlow", "trailOpacity", "sweepPace"] {
            var stored: [String: Double] = ["doorGlow": 1.1, "trailOpacity": 0.9, "sweepPace": 0.95]
            #expect(Variety(entry: altered(entry, stored)) != neutral, "the values are read")
            stored[name] = nil
            #expect(Variety(entry: altered(entry, stored)) == neutral, "\(name) is missing")
            for bad in [2.0, 0.0, .nan] {
                stored[name] = bad
                #expect(Variety(entry: altered(entry, stored)) == neutral, "\(name) is \(bad)")
            }
        }
        for name in ["", "sepia", "Brass", "nocturne "] { #expect(LabyrinthPalette(name: name) == .nocturne) }
        let cases: [(values: [Double], field: String, value: Double)] = [
            ([0.79, 1, 1], "variety.doorGlow", 0.79), ([1.21, 1, 1], "variety.doorGlow", 1.21),
            ([1, 0.84, 1], "variety.trailOpacity", 0.84), ([1, 1.16, 1], "variety.trailOpacity", 1.16),
            ([1, 1, 0.89], "variety.sweepPace", 0.89), ([1, 1, 1.11], "variety.sweepPace", 1.11),
            ([5, 5, 5], "variety.doorGlow", 5), ([5, 1, .nan], "variety.sweepPace", .nan),
        ]
        for one in cases {
            let error: LookError? = varietyRefusal(one.values[0], one.values[1], one.values[2])
            #expect(isRange(error, one.field, one.value), "\(one.values): \(String(describing: error))")
        }
    }

    @Test func tiersEqualDetailRows() throws {
        let table: LabyrinthLookTable = LabyrinthLookTable.standard
        #expect(table.looks.count == 4 && table.looks.count == LabyrinthSceneDetail.table.count)
        let first: Values = Values(tier: 0)
        for tier in 0...3 {
            let look: LabyrinthLook = try table.look(tier: tier)
            #expect(look == table.looks[tier] && look.tier == tier && LabyrinthSceneDetail.table[tier].tier == tier)
            var values: Values = Values(tier: tier)
            let built: LabyrinthLook = try LabyrinthLook(values: values)
            #expect(built == look, "the table holds the standard values")
            #expect(values.filmShare == Self.filmShares[tier] && values.pulseAmplitude == Self.pulseAmplitudes[tier])
            if tier < 3 {
                let glow: GlowSetting = try #require(values.glow)
                #expect(glow.intensity == Self.glowIntensities[tier] && glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier] && glow.threshold == 0.55 && glow.knee == 0.5)
                #expect(glow.softStart > Self.cap, "nothing capped glows")
            } else {
                #expect(values.glow == nil && values.filmShare == 0 && values.pulseAmplitude == 0)
            }
            values.tier = 0
            values.filmShare = first.filmShare
            values.pulseAmplitude = first.pulseAmplitude
            values.glow = first.glow
            #expect(values == first, "tier \(tier) differs in film, pulse and glow only")
        }
        for tier in [-1, 4] {
            let error: LookError? = Self.refusal { () throws(LookError) in _ = try table.look(tier: tier) }
            #expect(error == .tier(tier) && error?.reasonCode == Self.reasonCode)
        }
        // The governor walks the four tiers: slow frames lead from 0 to 3 and never past it.
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level)
            #expect(governor.level == level && governor.levelCount == 4 && governor.budget == 1.0 / 60)
        }
        var governor: FrameTimeGovernor = try table.governor(level: 0)
        var seen: [Int] = [governor.level]
        for _ in 0..<400 {
            let level: Int = governor.step(delta: 0.05)
            if level != seen[seen.count - 1] { seen.append(level) }
        }
        #expect(seen == [0, 1, 2, 3], "\(seen)")
        for level in [-1, 4] {
            #expect(throws: FrameTimeGovernorError.level(level)) { _ = try table.governor(level: level) }
        }
    }
}

/// The look-digest pin (tasks.md §RECORD rule). Compared in debug only: a digest is never pinned across optimisers.
@Suite("TimeLockLabyrinthLookPinTests") struct TimeLockLabyrinthLookPinTests {
    /// Prints `PROBE tl-look-digest <hex>` and compares it with the pin; fails while the pin is "RECORD".
    @Test func lookDigestIsPinned() {
        let digest: String = LabyrinthLookTable.standard.digest
        print("PROBE tl-look-digest \(digest)")
        #if DEBUG
        #expect(digest == TimeLockLabyrinthLookTests.pinnedLookDigest, "the pinned look digest")
        #endif
    }
}
