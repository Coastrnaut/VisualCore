// WavefrontWeaverLookTests — feature R03-G18-05 T-R03G1805-007, 011, 015, 019 and 023 (agent B) (FR-R03G1805-001 …
// 007, 009 … 011; SC-R03G1805-003, 004, 006, 007; spec US1 … US5, edge cases, counterexamples 1 … 3; research
// D1 … D15; data-model.md; contracts/look.md). The host tests of the look of Wavefront Weaver:
// - T-007, the CPU twin: every surface class against its formula of spec §Classes, written out here from the shared
//   terms; the caps and the model's luminance ranges; the class and program of every part; the class order; zero
//   vectors; the five backdrops.
// - T-011, the field: values, cell lookup, monotone shells, vertex codes, shell order, state changes, fractional
//   shells, and counterexamples 2 and 3.
// - T-015, the verdict: marks, beads and the woven flag against the readout; ring and bead levels; counterexample 1;
//   four sources; certified-impossible levels; parts whose codes cannot be built.
// - T-019, motion and glow: chase, outward pulse, beat, Reduce Flashing, effect quota.
// - T-023, the table: tiers, canonical encoding, digest pin, refusals, unreachable guards, variety, governor, replay.
//
// Expected values are the spec's literals and the g1805 model's figures (prediction digest c050673b…97ba5), never the
// Swift output. Geometry is decoded independently of the code runs: a source vertex by its height and its distance from
// the axis, a shell vertex by its taxicab distance from the source. States are read again from `WavefrontWeaverField`.
//
// Pinning (tasks.md §RECORD rule): `pinnedLookDigest` stays the placeholder word until two agreeing host runs exist;
// `lookDigestIsPinned` prints `PROBE ww-look-digest <hex>` and compares only when the pin holds a digest. Digests are
// compared inside `#if DEBUG`. The 200 scenes (100 levels × start and target, detail row 0) are compiled once per
// process. Plain loops, no random source, no clock, no time assertion, no rendering.
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreSimulation
import VisualCoreTestSupport
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

/// One of the 200 swept scenes: a curriculum entry at its start or target, with the snapshot of detail row 0 and the
/// state uniforms under test.
struct WavefrontLookScene: Sendable {
    /// The curriculum entry.
    let entry: WeaveCurriculumEntry
    /// Whether the scene shows the stored target (else the start).
    let isTarget: Bool
    /// The state shown.
    let state: WeaveState
    /// The compiled scene at tier 0.
    let snapshot: WavefrontSceneSnapshot
    /// The state uniforms derived from the snapshot and the level.
    let states: WeaveStateUniforms
    /// "ww-001 start" …, for messages.
    var name: String { entry.level.id + (isTarget ? " target" : " start") }
}

/// The look tests of Wavefront Weaver (see the file header). Every member is deterministic.
@Suite("WavefrontWeaverLook") struct WavefrontWeaverLookTests {
    typealias Entry = WeaveCurriculumEntry
    typealias Level = WavefrontWeaverLevel
    typealias Snapshot = WavefrontSceneSnapshot
    typealias Part = WavefrontScenePart
    typealias Field = WavefrontWeaverField
    typealias Compiler = WavefrontWeaverSceneCompiler
    typealias Fixtures = WavefrontSceneFixtures
    typealias RGB = SIMD3<Double>

    /// The pinned digest of `WeaveLookTable.standard`, or the placeholder word (tasks.md §RECORD rule).
    static let pinnedLookDigest: String = "c5a4dbeff2524a5c48023a650a46797dfd294ba579ca20bf2b0f7dfeb37674c4"
    /// The model's look digest with `blockTint` encoded (research D7).
    static let modelLookDigest: String = "c5a4dbeff2524a5c48023a650a46797dfd294ba579ca20bf2b0f7dfeb37674c4"
    /// The model's digest of the same table without `blockTint` on the constants line (research D7).
    static let modelDigestWithoutBlockTint: String = "98d7b8da0d0d0e67eb8f7533625093a0aebaf26a292c57820e5199a2217faf17"
    /// The reason code of every refusal.
    static let reasonCode: String = "r3-g18.look"

    // MARK: Spec values (§Input schema, §Classes)

    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    static let red: RGB = RGB(1.0, 0.20, 0.15)
    static let pearl: RGB = RGB(0.98, 0.94, 0.82)
    static let seabed: RGB = RGB(0.06, 0.08, 0.10)
    static let stone: RGB = RGB(0.30, 0.29, 0.28)
    static let trough: RGB = RGB(0.10, 0.12, 0.35)
    static let still: RGB = RGB(0.30, 0.62, 0.72)
    static let crest: RGB = RGB(0.70, 0.92, 0.98)
    static let hueSteps: [Int] = [6, 9, 3, 1]
    static let albedo: Double = 0.30
    static let lampAlbedo: Double = 0.15
    static let cap: Double = 0.25
    static let metalCap: Double = 0.07
    static let glassCap: Double = 0.20
    static let blockTint: Double = 0.2
    static let rimPower: Double = 2.5
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    static let shellAlpha: Double = 0.30
    static let alphaFloor: Double = 0.35
    static let shellHueShare: Double = 0.30
    static let shellGlow: Double = 0.15
    static let shellRim: Double = 0.35
    static let nodeCore: Double = 0.75
    static let ringCore: Double = 0.65
    static let ringDim: Double = 0.30
    static let oscCore: Double = 0.20
    static let handCore: Double = 0.50
    static let bodyTint: Double = 0.5
    static let warnTint: Double = 0.8
    static let pulseLength: Double = 0.5
    static let beatPeriod: Int = 240
    static let pulseAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    static let chaseAmplitudes: [Double] = [0.30, 0.30, 0.20, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    static let paletteNames: [String] = ["shallows", "lagoon", "twilight", "abyss", "aurora"]
    static let backdropInners: [RGB] = [
        RGB(0.010, 0.030, 0.034), RGB(0.006, 0.026, 0.030), RGB(0.020, 0.012, 0.034), RGB(0.004, 0.008, 0.024),
        RGB(0.008, 0.030, 0.022),
    ]
    static let backdropOuter: RGB = RGB(0.002, 0.003, 0.006)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The scalar look fields in encoding order; `beatPeriod` follows them.
    static let scalarNames: [String] = [
        "shellAlpha", "alphaFloor", "shellHueShare", "shellGlow", "shellRim", "nodeCore", "ringCore", "ringDim",
        "oscCore", "handCore", "bodyTint", "warnTint", "pulseLength", "pulseAmplitude", "chaseAmplitude",
        "rhythmAmplitude",
    ]
    /// The catalog indices of the still levels ww-001, ww-021, ww-041, ww-061 and ww-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The comparison tolerance of the twin against its formulas.
    static let tolerance: Double = 1e-12
    /// The tolerance of a figure the model prints with six decimals.
    static let printed: Double = 1.1e-6

    /// The spec's light, built from its literals.
    static func specLight() throws -> LitLight {
        try LitLight(keyLight: RGB(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: RGB(0.10, 0.11, 0.14),
                     ambientGround: RGB(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
    }

    /// The spec's backdrop of palette `index`.
    static func specBackdrop(_ index: Int) throws -> RadialGradient {
        try RadialGradient(inner: backdropInners[index], outer: backdropOuter, radius: backdropRadius,
                           falloff: backdropFalloff)
    }

    /// The spec's glow of `tier`; nil at tier 3.
    static func specGlow(_ tier: Int) throws -> GlowSetting? {
        guard tier < 3 else { return nil }
        return try GlowSetting(threshold: 0.55, knee: 0.5, intensity: glowIntensities[tier], radius: glowRadii[tier],
                               quality: glowQualities[tier], softStartAbove: cap)
    }

    // MARK: Helpers: colour

    /// The linear luminance after the shared fit (what the model's class figures are).
    static func fittedLuminance(_ c: RGB) -> Double {
        LitShading.luminance(LitShading.fitted(c))
    }

    /// The largest channel difference.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// Whether every channel is finite.
    static func isFinite(_ c: RGB) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite
    }

    /// The model's 66 normals: 8 × 8 over the sphere with both poles, the key direction and −z.
    static func gridNormals() -> [RGB] {
        var normals: [RGB] = []
        for i in 0..<8 {
            let t: Double = Double.pi * Double(i) / 7
            for j in 0..<8 {
                let f: Double = 2 * Double.pi * Double(j) / 8
                normals.append(RGB(sin(t) * cos(f), cos(t), sin(t) * sin(f)))
            }
        }
        normals.append(keyDirection())
        normals.append(RGB(0, 0, -1))
        return normals
    }

    /// The unit direction of the spec's key light.
    static func keyDirection() -> RGB {
        let raw: RGB = RGB(0.35, -0.45, 0.82)
        return raw / (raw * raw).sum().squareRoot()
    }

    /// The model's four view directions (yaw, pitch).
    static func gridViews() -> [RGB] {
        let yaws: [Double] = [0.6, 0.0, 2.5, 4.0]
        let pitches: [Double] = [0.35, 0.0, 1.0, -0.6]
        var views: [RGB] = []
        for i in 0..<4 {
            views.append(RGB(cos(pitches[i]) * sin(yaws[i]), sin(pitches[i]), cos(pitches[i]) * cos(yaws[i])))
        }
        return views
    }

    /// The spec's ramp trough → still → crest at v.
    static func specRamp(_ v: Double) -> RGB {
        v < 0 ? trough + (still - trough) * (v + 1) : still + (crest - still) * v
    }

    /// The spec's hue of source `k`.
    static func specHue(_ k: Int) -> RGB {
        HueWheel.z12.linear(wrapping: hueSteps[k])
    }

    /// The colour of `part` by spec §Classes, written out from the shared terms.
    static func wanted(_ part: WeavePartClass, normal n: RGB, toViewer e: RGB, light: LitLight, source: Int = 0,
                       v: Double = 0, gain: Double = 1, nodeGlow: Double = 1) -> RGB {
        let base: RGB = LitShading.base(normal: n, toViewer: e, light: light)
        let grey: RGB = RGB(repeating: LitShading.specular(normal: n, toViewer: e, light: light))
        let hue: RGB = specHue(source)
        func matte(_ colour: RGB) -> RGB {
            let lit: RGB = colour * albedo * base + grey
            return LitShading.capLuminance(lit, cap: metalCap)
        }
        func lamp(_ colour: RGB, _ share: Double, _ core: Double) -> RGB {
            LitShading.lamp(colour: colour, albedo: share, base: base, specular: grey, core: core)
        }
        func glass(_ tint: RGB) -> RGB {
            GlassShading.colour(tint: tint, albedo: albedo, lit: base, specular: grey, normal: n, toViewer: e,
                                rimPower: rimPower, rimIntensity: shellRim, thicknessNm: 300, filmIndex: 1.45,
                                filmStrength: 0, edgePower: 1)
        }
        let warn: RGB = GlassShading.tint(white: steel, colour: red, share: warnTint)
        switch part {
        case .bed: return matte(seabed)
        case .rock: return matte(stone)
        case .ringLit: return LitShading.capLuminance(lamp(pearl, albedo, ringDim), cap: cap)
        case .ringBlaze: return lamp(pearl, albedo, ringCore)
        case .ringDark: return LitShading.capLuminance(lamp(pearl, albedo, ringDim), cap: metalCap)
        case .frameQuiet, .handLocked: return matte(steel)
        case .frameBurning, .nodeFault: return LitShading.capLuminance(lamp(warn, albedo, ringDim), cap: cap)
        case .bodyBall:
            let tint: RGB = GlassShading.tint(white: frosted, colour: hue, share: bodyTint)
            return LitShading.capLuminance(glass(tint), cap: glassCap)
        case .bodyBlock: return matte(GlassShading.tint(white: steel, colour: hue, share: blockTint))
        case .oscillator: return LitShading.capLuminance(lamp(hue, lampAlbedo, oscCore * gain), cap: cap)
        case .handTurn: return LitShading.capLuminance(lamp(frosted, albedo, handCore), cap: cap)
        case .shell:
            let water: RGB = specRamp(v)
            let tint: RGB = GlassShading.tint(white: water, colour: hue, share: shellHueShare)
            let weight: Double = (v + 1) / 2
            let glow: RGB = water * (shellGlow * weight * gain)
            return LitShading.capLuminance(glass(tint) + glow, cap: cap)
        case .nodeBead: return lamp(pearl, lampAlbedo, nodeCore * nodeGlow * gain)
        case .backdrop: return RGB.zero
        }
    }

    /// The twin's colour under `look` (the only call of `WeaveShading.colour`).
    static func colour(_ part: WeavePartClass, normal: RGB, toViewer: RGB, look: WeaveLook,
                       variety: WeaveVariety = .neutral, source: Int = 0, v: Double = 0, gain: Double = 1) -> RGB {
        WeaveShading.colour(part, normal: normal, toViewer: toViewer, look: look, variety: variety, source: source,
                            v: v, gain: gain)
    }

    /// The gains a class is swept over in the model.
    static func gridGains(_ part: WeavePartClass) -> [Double] {
        switch part {
        case .oscillator: return [0.7, 1.3]
        case .shell: return [0.75, 1.25]
        default: return [1]
        }
    }

    /// The interference values a class is swept over in the model.
    static func gridValues(_ part: WeavePartClass) -> [Double] {
        guard part == .shell else { return [0] }
        var values: [Double] = []
        for step in 0...8 { values.append(Double(step) / 4 - 1) }
        return values
    }

    /// The 15 surface classes.
    static func surfaceClasses() -> [WeavePartClass] {
        var result: [WeavePartClass] = []
        for part in WeavePartClass.allCases where part != .backdrop { result.append(part) }
        return result
    }

    // MARK: Helpers: looks and refusals

    /// The standard look of `tier`.
    static func look(_ tier: Int) throws -> WeaveLook {
        try WeaveLookTable.standard.look(tier: tier)
    }

    /// Every field of a look, to change one before building it.
    struct LookFields {
        var tier: Int
        var light: LitLight
        var scalars: [String: Double]
        var beatPeriod: Int
        var backdrops: [RadialGradient]
        var glow: GlowSetting?
    }

    /// The fields of `look`.
    static func fields(of look: WeaveLook) -> LookFields {
        var scalars: [String: Double] = [:]
        scalars["shellAlpha"] = look.shellAlpha
        scalars["alphaFloor"] = look.alphaFloor
        scalars["shellHueShare"] = look.shellHueShare
        scalars["shellGlow"] = look.shellGlow
        scalars["shellRim"] = look.shellRim
        scalars["nodeCore"] = look.nodeCore
        scalars["ringCore"] = look.ringCore
        scalars["ringDim"] = look.ringDim
        scalars["oscCore"] = look.oscCore
        scalars["handCore"] = look.handCore
        scalars["bodyTint"] = look.bodyTint
        scalars["warnTint"] = look.warnTint
        scalars["pulseLength"] = look.pulseLength
        scalars["pulseAmplitude"] = look.pulseAmplitude
        scalars["chaseAmplitude"] = look.chaseAmplitude
        scalars["rhythmAmplitude"] = look.rhythmAmplitude
        return LookFields(tier: look.tier, light: look.light, scalars: scalars, beatPeriod: look.beatPeriod,
                          backdrops: look.backdrops, glow: look.glow)
    }

    /// The look of `f` (the only call of the look initialiser). A missing scalar is NaN and refused.
    static func makeLook(_ f: LookFields) throws(WeaveLookError) -> WeaveLook {
        func s(_ name: String) -> Double { f.scalars[name] ?? Double.nan }
        return try WeaveLook(tier: f.tier, light: f.light, shellAlpha: s("shellAlpha"), alphaFloor: s("alphaFloor"),
                             shellHueShare: s("shellHueShare"), shellGlow: s("shellGlow"), shellRim: s("shellRim"),
                             nodeCore: s("nodeCore"), ringCore: s("ringCore"), ringDim: s("ringDim"),
                             oscCore: s("oscCore"), handCore: s("handCore"), bodyTint: s("bodyTint"),
                             warnTint: s("warnTint"), pulseLength: s("pulseLength"),
                             pulseAmplitude: s("pulseAmplitude"), chaseAmplitude: s("chaseAmplitude"),
                             rhythmAmplitude: s("rhythmAmplitude"), beatPeriod: f.beatPeriod, backdrops: f.backdrops,
                             glow: f.glow)
    }

    /// The refusal of `makeLook(f)`, or nil when the look is accepted.
    static func refusal(_ f: LookFields) -> WeaveLookError? {
        do {
            _ = try makeLook(f)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a variety, or nil when it is accepted.
    static func varietyRefusal(_ nodeGlow: Double, _ shellOpacity: Double, _ wavePace: Double) -> WeaveLookError? {
        do {
            _ = try WeaveVariety(nodeGlow: nodeGlow, shellOpacity: shellOpacity, wavePace: wavePace)
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is `.range` of `field` with `value` (NaN matches NaN) and carries the reason code.
    static func isRange(_ error: WeaveLookError?, _ field: String, _ value: Double) -> Bool {
        guard let error, error.reasonCode == reasonCode, case .range(let found, let got) = error else { return false }
        return found == field && (value.isNaN ? got.isNaN : got == value)
    }

    /// Whether `text` holds 64 lowercase hexadecimal digits.
    static func holdsDigest(_ text: String) -> Bool {
        guard text.count == 64 else { return false }
        for character in text where !"0123456789abcdef".contains(character) { return false }
        return true
    }

    // MARK: Helpers: catalog and sweep

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<WavefrontWeaverCurriculum, any Error> = Result { try WavefrontWeaverCurriculum.load() }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] {
        try loaded.get().entries
    }

    /// The state uniforms of a snapshot with its entry's palette and variety.
    static func uniforms(_ snapshot: Snapshot, _ entry: Entry) -> WeaveStateUniforms {
        WeaveStateUniforms(snapshot: snapshot, level: entry.level, palette: WeavePalette(name: entry.palette),
                           variety: WeaveVariety(entry: entry))
    }

    /// The 200 scenes in catalog order, start then target; empty when the catalog does not load. A refused scene is
    /// left out, and `scenes()` then throws.
    static let sweep: [WavefrontLookScene] = buildSweep()

    /// The sweep's slots, written by index from the worker threads under a lock.
    final class SceneBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [WavefrontLookScene?]
        init(count: Int) { slots = [WavefrontLookScene?](repeating: nil, count: count) }
        func set(_ index: Int, _ scene: WavefrontLookScene) {
            lock.lock()
            slots[index] = scene
            lock.unlock()
        }
        func all() -> [WavefrontLookScene] {
            lock.lock()
            defer { lock.unlock() }
            var result: [WavefrontLookScene] = []
            for slot in slots { if let scene = slot { result.append(scene) } }
            return result
        }
    }

    /// Compiles the 200 scenes at tier 0, one job per level.
    static func buildSweep() -> [WavefrontLookScene] {
        guard let all = try? entries() else { return [] }
        let box: SceneBox = SceneBox(count: all.count * 2)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let cache: WavefrontSceneCache = WavefrontSceneCache(level: entry.level)
            for which in 0..<2 {
                let state: WeaveState = which == 0 ? entry.level.startState : entry.target
                guard let snapshot = try? cache.snapshot(state: state, tier: 0) else { continue }
                box.set(index * 2 + which, WavefrontLookScene(entry: entry, isTarget: which == 1, state: state,
                                                              snapshot: snapshot, states: uniforms(snapshot, entry)))
            }
        }
        return box.all()
    }

    /// The complete sweep of 200 scenes; a missing scene ends the test.
    static func scenes() throws -> [WavefrontLookScene] {
        try #require(sweep.count == 200, "200 scenes compile at detail row 0")
        return sweep
    }

    /// The scene of catalog entry `index` at its start or target.
    static func scene(_ index: Int, target: Bool) throws -> WavefrontLookScene {
        try scenes()[index * 2 + (target ? 1 : 0)]
    }

    /// The uniforms of `level` at `state` outside the curriculum: no entry, an unknown palette name.
    static func fixtureUniforms(_ level: Level, _ state: WeaveState) throws -> WeaveStateUniforms {
        let snapshot: Snapshot = try Compiler.compile(level, state: state, tier: 0)
        return WeaveStateUniforms(snapshot: snapshot, level: level, palette: WeavePalette(name: level.id),
                                  variety: WeaveVariety(entry: nil))
    }

    /// The point of a stored cell.
    static func point(_ cell: [Int]) -> GridPoint {
        GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    /// The mark codes of every cell, read again from the rules (0 none, 1 lit, 2 dark, 3 quiet, 4 burning).
    static func wantedMarks(_ level: Level, _ state: WeaveState) -> [Int] {
        var marks: [Int] = [Int](repeating: 0, count: level.cells.count)
        for cell in level.targetCells {
            let place: GridPoint = point(cell)
            guard let index = level.cellIndex(place) else { continue }
            marks[index] = Field.cell(level, state, at: place).isNode ? 1 : 2
        }
        for cell in level.forbiddenCells {
            let place: GridPoint = point(cell)
            guard let index = level.cellIndex(place) else { continue }
            marks[index] = Field.cell(level, state, at: place).isNode ? 4 : 3
        }
        return marks
    }

    /// The field values of every cell, read again from the rules: intensity ÷ 8n.
    static func wantedField(_ level: Level, _ state: WeaveState) -> [Double] {
        let scale: Double = Double(8 * state.positions.count)
        var values: [Double] = []
        for cell in Field.readout(level, state).cells { values.append(Double(cell.intensity) / scale) }
        return values
    }

    /// The parts of `kind` of a snapshot.
    static func parts(_ snapshot: Snapshot, _ kind: WavefrontPartKind) -> [Part] {
        var result: [Part] = []
        for part in snapshot.parts where part.kind == kind { result.append(part) }
        return result
    }

    // MARK: T-R03G1805-007 — classes, caps, programs, order, backdrops

    /// Every one of the 15 classes equals its formula of spec §Classes over 66 normals, 4 views and 4 sources, and a
    /// bead over three glow factors and two gains. A swapped colour, core, cap, rim or tint share fails here.
    @Test func classesMatchTheSharedTerms() throws {
        let look: WeaveLook = try Self.look(0)
        let light: LitLight = try Self.specLight()
        let bright: WeaveVariety = try WeaveVariety(nodeGlow: 1.2, shellOpacity: 1, wavePace: 1)
        let faint: WeaveVariety = try WeaveVariety(nodeGlow: 0.8, shellOpacity: 1, wavePace: 1)
        let normals: [RGB] = Self.gridNormals()
        #expect(normals.count == 66)
        #expect(Self.surfaceClasses().count == 15)
        for part in Self.surfaceClasses() {
            var worst: Double = 0
            for n in normals {
                for e in Self.gridViews() {
                    for source in 0..<4 {
                        for v in Self.gridValues(part) {
                            for gain in Self.gridGains(part) {
                                let got: RGB = Self.colour(part, normal: n, toViewer: e, look: look, source: source,
                                                           v: v, gain: gain)
                                let want: RGB = Self.wanted(part, normal: n, toViewer: e, light: light,
                                                            source: source, v: v, gain: gain)
                                worst = max(worst, Self.difference(got, want))
                            }
                        }
                    }
                }
            }
            #expect(worst <= Self.tolerance, "\(part) differs by \(worst)")
        }
        var beadWorst: Double = 0
        for n in normals {
            for variety in [WeaveVariety.neutral, bright, faint] {
                for gain in [0.9, 1.1] {
                    let got: RGB = Self.colour(.nodeBead, normal: n, toViewer: n, look: look, variety: variety,
                                               gain: gain)
                    let want: RGB = Self.wanted(.nodeBead, normal: n, toViewer: n, light: light, gain: gain,
                                                nodeGlow: variety.nodeGlow)
                    beadWorst = max(beadWorst, Self.difference(got, want))
                }
            }
        }
        #expect(beadWorst <= Self.tolerance, "bead with variety and breathing differs by \(beadWorst)")
        for source in 0..<4 {
            #expect(WeaveShading.hue(source: source) == Self.specHue(source), "hue of source \(source)")
        }
        for (v, stop) in [(-1.0, Self.trough), (0.0, Self.still), (1.0, Self.crest)] {
            #expect(Self.difference(WeaveShading.ramp(v), stop) <= Self.tolerance, "ramp stop at \(v)")
        }
        #expect(WeaveShading.ramp(-3) == WeaveShading.ramp(-1), "clamped below")
        #expect(WeaveShading.ramp(3) == WeaveShading.ramp(1), "clamped above")
        #expect(Self.difference(WeaveShading.warnColour(look: look), RGB(0.956, 0.320, 0.290)) <= Self.tolerance)
        #expect(Self.colour(.backdrop, normal: normals[9], toViewer: normals[9], look: look) == RGB.zero,
                "the backdrop is no surface")
    }

    /// The least and largest fitted luminance of every class over the model's grid (research D4), and the caps 0.07,
    /// 0.20 and 0.25. An uncapped class exceeds its cap on this grid, because the specular alone reaches 0.35.
    @Test func cappedClassesStayCapped() throws {
        let look: WeaveLook = try Self.look(0)
        let dark: [WeavePartClass] = [.bed, .rock, .ringDark, .frameQuiet, .bodyBlock, .handLocked]
        let lamps: [WeavePartClass] = [.ringLit, .frameBurning, .oscillator, .handTurn, .shell, .nodeFault]
        var caps: [WeavePartClass: Double] = [.bodyBall: 0.20]
        for part in dark { caps[part] = 0.07 }
        for part in lamps { caps[part] = 0.25 }
        #expect(caps.count == 13, "every class but the woven ring and the bead is capped")
        // The model's figures in `WeavePartClass` order (output.txt "class … luminance").
        let least: [Double] = [0.000716, 0.002683, 0.250000, 0.619532, 0.070000, 0.007378, 0.140055, 0.008500, 0.006552,
                               0.051420, 0.250000, 0.007378, 0.002694, 0.709198, 0.140055]
        let most: [Double] = [0.07, 0.07, 0.25, 1, 0.07, 0.07, 0.25, 0.20, 0.07, 0.25, 0.25, 0.07, 0.25, 1, 0.25]
        for (index, part) in Self.surfaceClasses().enumerated() {
            var low: Double = Double.infinity
            var high: Double = -Double.infinity
            for n in Self.gridNormals() {
                for e in Self.gridViews() {
                    for source in 0..<4 {
                        for v in Self.gridValues(part) {
                            for gain in Self.gridGains(part) {
                                let c: RGB = Self.colour(part, normal: n, toViewer: e, look: look, source: source,
                                                         v: v, gain: gain)
                                let y: Double = Self.fittedLuminance(c)
                                low = min(low, y)
                                high = max(high, y)
                            }
                        }
                    }
                }
            }
            #expect(abs(low - least[index]) <= Self.printed, "\(part) least \(low)")
            #expect(abs(high - most[index]) <= Self.printed, "\(part) largest \(high)")
            if let limit = caps[part] {
                #expect(high <= limit + Self.tolerance, "\(part) stays at or below \(limit)")
                #expect(high < Self.glowSoftStart, "\(part) never glows")
            }
        }
    }

    /// The class table of data-model.md for every kind, code, flag and mark, the programs and the draw order.
    @Test func everyPartKindHasAClassAndAProgram() throws {
        func cell(_ x: Int, _ y: Int, _ z: Int = 0) -> GridPoint { GridPoint(x: x, y: y, z: z) }
        let burning: WeaveStateUniforms = try Self.scene(57, target: false).states
        let mixed: WeaveStateUniforms = try Self.scene(1, target: false).states
        let woven: WeaveStateUniforms = try Self.scene(0, target: true).states
        let ball: WeaveStateUniforms = try Self.scene(20, target: true).states
        func mark(_ states: WeaveStateUniforms, _ at: GridPoint) -> WeavePartClass {
            WeaveShading.partClass(kind: .marks, index: 0, code: 0, cell: at, states: states)
        }
        func node(_ states: WeaveStateUniforms, _ at: GridPoint) -> WeavePartClass {
            WeaveShading.partClass(kind: .nodes, index: 0, code: 0, cell: at, states: states)
        }
        func source(_ states: WeaveStateUniforms, _ code: Int, coded: Bool = true) -> WeavePartClass {
            WeaveShading.partClass(kind: .source, index: 0, code: code, cell: cell(0, 0), states: states, coded: coded)
        }
        // ww-058 start: burning (0,0,0), lit (3,1,0), quiet (3,3,0), unmarked (1,0,0), node off the marks none marked.
        #expect(mark(burning, cell(0, 0)) == .frameBurning)
        #expect(mark(burning, cell(3, 1)) == .ringLit, "lit but not woven")
        #expect(mark(burning, cell(3, 3)) == .frameQuiet)
        #expect(mark(burning, cell(1, 0)) == .ringDark, "a mark on a cell of code 0 never glows")
        #expect(mark(woven, cell(1, 0)) == .ringDark, "also when the level is woven")
        // ww-002 start: dark (0,1,0), lit (2,1,0).
        #expect(mark(mixed, cell(0, 1)) == .ringDark)
        #expect(mark(mixed, cell(2, 1)) == .ringLit)
        // ww-001 target, woven: both rings ignite.
        #expect(mark(woven, cell(2, 0)) == .ringBlaze)
        #expect(mark(woven, cell(1, 1)) == .ringBlaze)
        // Beads: only a burning cell gives the fault.
        #expect(node(burning, cell(0, 0)) == .nodeFault)
        #expect(node(burning, cell(3, 1)) == .nodeBead, "a lit target")
        #expect(node(burning, cell(2, 0)) == .nodeBead, "an unmarked cell")
        #expect(node(burning, cell(3, 3)) == .nodeBead, "a quiet cell")
        #expect(node(mixed, cell(0, 1)) == .nodeBead, "a dark target")
        // Sources: ww-001 is an anchored block with a turning hand, ww-021 a ball with a locked hand.
        #expect(source(woven, 0) == .bodyBlock)
        #expect(source(woven, 1) == .oscillator)
        #expect(source(woven, 2) == .handTurn)
        #expect(source(ball, 0) == .bodyBall)
        #expect(source(ball, 1) == .oscillator)
        #expect(source(ball, 2) == .handLocked)
        for code in [3, 5, 15] { #expect(source(ball, code) == .bodyBall, "code \(code) past the pieces is the body") }
        for code in 0...2 {
            #expect(source(ball, code, coded: false) == .bodyBall, "uncoded, code \(code)")
            #expect(source(woven, code, coded: false) == .bodyBlock, "uncoded, code \(code)")
        }
        for code in 0...5 {
            let shell: WeavePartClass = WeaveShading.partClass(kind: .shells, index: 0, code: code, cell: cell(1, 1),
                                                              states: woven)
            #expect(shell == .shell, "radius code \(code)")
        }
        #expect(WeaveShading.partClass(kind: .ground, index: 0, code: 0, cell: cell(0, 0), states: burning) == .bed)
        #expect(WeaveShading.partClass(kind: .rocks, index: 0, code: 0, cell: cell(0, 0), states: burning) == .rock)
        // Programs and order.
        let kinds: [WavefrontPartKind] = [.ground, .rocks, .marks, .source, .shells, .nodes]
        let programs: [WeaveProgram] = [.ground, .ground, .marks, .source, .shells, .nodes]
        #expect(WavefrontPartKind.allCases == kinds)
        for (index, kind) in kinds.enumerated() { #expect(WeaveProgram(kind: kind) == programs[index], "\(kind)") }
        #expect(WeaveProgram.allCases.map(\.rawValue) == [0, 1, 2, 3, 4, 5])
        #expect(WeaveProgram.drawOrder == [5, 0, 2, 3, 1, 4], "backdrop, ground, source, shells, marks, nodes")
        #expect(WeaveProgram.translucent == [3], "only the shells are translucent")
    }

    /// At equal normal and view a bead (at the least glow factor) and a woven ring outshine every shell, and
    /// every shell the bed. Model: the least gap above the shells is 0.318222, the least shell-to-bed ratio 1.350838.
    @Test func classOrderOverFixedNormals() throws {
        let look: WeaveLook = try Self.look(0)
        let faint: WeaveVariety = try WeaveVariety(nodeGlow: 0.8, shellOpacity: 1, wavePace: 1)
        var gap: Double = Double.infinity
        var ratio: Double = Double.infinity
        for n in Self.gridNormals() {
            for e in Self.gridViews() {
                let bed: Double = Self.fittedLuminance(Self.colour(.bed, normal: n, toViewer: e, look: look))
                let bead: Double = Self.fittedLuminance(Self.colour(.nodeBead, normal: n, toViewer: e, look: look,
                                                                    variety: faint))
                let ring: Double = Self.fittedLuminance(Self.colour(.ringBlaze, normal: n, toViewer: e, look: look))
                #expect(bed > 0, "no part is pure black")
                for source in 0..<4 {
                    for v in Self.gridValues(.shell) {
                        let c: RGB = Self.colour(.shell, normal: n, toViewer: e, look: look, source: source, v: v)
                        let shell: Double = Self.fittedLuminance(c)
                        gap = min(gap, min(bead, ring) - shell)
                        ratio = min(ratio, shell / bed)
                    }
                }
            }
        }
        #expect(abs(gap - 0.318222) <= Self.printed, "bead and woven ring above the shells by \(gap)")
        #expect(abs(ratio - 1.350838) <= Self.printed, "shells above the bed by the factor \(ratio)")
    }

    /// A zero normal, a zero view and both: finite colours equal to the guarded formula. θ is 0 at a source's centre,
    /// where the chase is 1 + 0.30 · cos(2π φ ÷ 12).
    @Test func zeroVectorsGiveNoNaN() throws {
        let look: WeaveLook = try Self.look(0)
        let light: LitLight = try Self.specLight()
        let up: RGB = RGB(0, 1, 0)
        let pairs: [(n: RGB, e: RGB)] = [(RGB.zero, up), (up, RGB.zero), (RGB.zero, RGB.zero)]
        for part in Self.surfaceClasses() {
            for pair in pairs {
                let got: RGB = Self.colour(part, normal: pair.n, toViewer: pair.e, look: look, source: 2, v: 0.5)
                let want: RGB = Self.wanted(part, normal: pair.n, toViewer: pair.e, light: light, source: 2, v: 0.5)
                #expect(Self.isFinite(got), "\(part) is finite")
                #expect(Self.difference(got, want) <= Self.tolerance, "\(part) at a zero vector")
                #expect(LitShading.luminance(got) > 0, "\(part) keeps its ambient light")
            }
        }
        for phase in 0..<12 {
            let gain: Double = WeaveShading.chaseGain(theta: 0, phase: phase, look: look, beat: 0)
            let want: Double = 1 + 0.30 * cos(2 * Double.pi * Double(phase) / 12)
            #expect(abs(gain - want) <= Self.tolerance, "phase \(phase) at θ = 0")
        }
    }

    /// The five palettes: every channel ≤ 0.05, luminance below 5 % at 65 radii, brightest in the centre, the shared
    /// gradient; an unknown name is shallows.
    @Test func backdropsStayDark() throws {
        let look: WeaveLook = try Self.look(0)
        let centres: [Double] = [0.026037, 0.022037, 0.015289, 0.008305, 0.024745]
        #expect(WeavePalette.allCases.count == 5)
        for (index, palette) in WeavePalette.allCases.enumerated() {
            #expect(palette.rawValue == Self.paletteNames[index])
            #expect(palette.index == index)
            #expect(WeavePalette(name: Self.paletteNames[index]) == palette)
            let gradient: RadialGradient = try Self.specBackdrop(index)
            #expect(look.backdrop(palette) == gradient, "\(palette) values")
            var last: Double = Double.infinity
            for step in 0...64 {
                let q: Double = Double(step) / 32
                let c: RGB = WeaveShading.backdrop(q: q, palette: palette, look: look)
                let y: Double = LitShading.luminance(c)
                #expect(Self.difference(c, gradient.color(at: q)) <= Self.tolerance, "\(palette) at \(q)")
                #expect(max(c.x, c.y, c.z) <= 0.05, "\(palette) at \(q)")
                #expect(y < 0.05, "\(palette) at \(q)")
                #expect(q <= 1 && step > 0 ? y < last : y <= last, "\(palette) falls outwards at \(q)")
                last = y
            }
            let centre: Double = LitShading.luminance(WeaveShading.backdrop(q: 0, palette: palette, look: look))
            #expect(abs(centre - centres[index]) <= Self.printed, "\(palette) centre \(centre)")
        }
        #expect(WeavePalette(name: "nebula") == .shallows)
        #expect(WeavePalette(name: "") == .shallows)
        #expect(WeavePalette(name: "Aurora") == .shallows, "names are matched exactly")
    }

    // MARK: T-R03G1805-011 — field, lookup, ramp and codes

    /// The value of cell c is its intensity ÷ 8n (US2 AC1): −1 … 1, and 1 exactly on the nodes of the records.
    @Test func fieldEqualsTheRecords() throws {
        var cells: [Int] = [0, 0]
        var troughs: [Int] = [0, 0]
        var nodes: [Int] = [0, 0]
        var mismatches: Int = 0
        for scene in try Self.scenes() {
            let level: Level = scene.entry.level
            let which: Int = scene.isTarget ? 1 : 0
            let want: [Double] = Self.wantedField(level, scene.state)
            let field: [Double] = scene.states.field
            try #require(field.count == want.count, "\(scene.name) one value per cell")
            try #require(scene.snapshot.intensities.count == field.count)
            let recorded: Set<GridPoint> = Set(scene.snapshot.nodes)
            let scale: Double = Double(8 * scene.state.positions.count)
            for (index, cell) in level.cells.enumerated() {
                let v: Double = field[index]
                let fromRecords: Double = Double(scene.snapshot.intensities[index]) / scale
                if v != want[index] || v != fromRecords || v < -1 || v > 1 { mismatches += 1 }
                if (v == 1) != recorded.contains(cell) { mismatches += 1 }
                if v == -1 { troughs[which] += 1 }
                if v == 1 { nodes[which] += 1 }
            }
            cells[which] += field.count
            let size: GridPoint = level.latticeSize
            let lattice: SIMD4<Double> = SIMD4<Double>(Double(size.x), Double(size.y), Double(size.z),
                                                      Double(scene.state.positions.count))
            #expect(scene.states.lattice == lattice, "\(scene.name) lattice")
            let upload: [Float] = scene.states.uploads["u_field"] ?? []
            #expect(upload == UniformArrayPadding.padded(want.map { Float($0) }, count: 64), "\(scene.name) u_field")
        }
        print("PROBE field 200 \(cells[0] + cells[1]) \(mismatches)")
        #expect(mismatches == 0)
        #expect(cells == [2_092, 2_092])
        #expect(troughs == [5, 33], "cells at −1")
        #expect(nodes == [129, 316], "cells at 1")
    }

    /// The offsets of the model's 111 sample points about a cell centre: the centre, ring and frame circles, rock
    /// corners and bead ends.
    static func sampleOffsets() -> [Vec3] {
        var offsets: [Vec3] = [Vec3(0, 0, 0)]
        for r in [0.30, 0.40] {
            for y in [-0.46, -0.42] {
                for j in 0..<24 {
                    let t: Double = 2 * Double.pi * Double(j) / 24
                    offsets.append(Vec3(r * sin(t), y, r * cos(t)))
                }
            }
        }
        for x in [0.20, -0.20] {
            for y in [0.20, -0.20] {
                for z in [0.20, -0.20] { offsets.append(Vec3(x, y, z)) }
            }
        }
        for d in [0.08, -0.08] {
            offsets.append(Vec3(d, 0.38, 0))
            offsets.append(Vec3(0, 0.38 + d, 0))
            offsets.append(Vec3(0, 0.38, d))
        }
        return offsets
    }

    /// The nine lattice sizes of the curriculum.
    static func latticeSizes() throws -> [GridPoint] {
        var sizes: [GridPoint] = []
        for entry in try entries() where !sizes.contains(entry.level.latticeSize) {
            sizes.append(entry.level.latticeSize)
        }
        return sizes
    }

    /// Every sampled point and every mesh vertex of a mark, rock, bead or source finds its own cell; a point 0.0087
    /// past a wall takes the wall cell; a point on a boundary the half-up cell.
    @Test func cellLookupFindsEveryShape() throws {
        let sizes: [GridPoint] = try Self.latticeSizes()
        #expect(sizes.count == 9)
        var points: Int = 0
        var mismatches: Int = 0
        let offsets: [Vec3] = Self.sampleOffsets()
        for size in sizes {
            for z in 0..<size.z {
                for y in 0..<size.y {
                    for x in 0..<size.x {
                        let cell: GridPoint = GridPoint(x: x, y: y, z: z)
                        let centre: Vec3 = LatticeLayout.cellCentre(cell, size: size, lift: 0.70)
                        for offset in offsets {
                            points += 1
                            if WeaveShading.cell(at: centre + offset, size: size) != cell { mismatches += 1 }
                        }
                    }
                }
            }
            Self.checkWallsAndBoundaries(size)
        }
        print("PROBE lookup \(points) \(mismatches)")
        #expect(points == 24_642)
        #expect(mismatches == 0)
        var vertexMismatches: Int = 0
        for scene in try Self.scenes() { vertexMismatches += try Self.shapeLookupMismatches(scene) }
        #expect(vertexMismatches == 0, "vertices of marks, rocks, beads and sources in another cell")
    }

    /// The clamped walls and the half-up boundaries of a lattice of `size`.
    static func checkWallsAndBoundaries(_ size: GridPoint) {
        let past: Double = 0.0087
        let halfX: Double = Double(size.x) / 2
        let halfZ: Double = Double(size.y) / 2
        let top: Double = 0.20 + Double(size.z)
        let inner: Vec3 = LatticeLayout.cellCentre(GridPoint(x: 1, y: 1, z: 0), size: size, lift: 0.70)
        func at(_ p: Vec3) -> GridPoint { WeaveShading.cell(at: p, size: size) }
        #expect(at(Vec3(-halfX - past, inner.y, inner.z)) == GridPoint(x: 0, y: 1, z: 0), "\(size) wall −x")
        #expect(at(Vec3(halfX + past, inner.y, inner.z)) == GridPoint(x: size.x - 1, y: 1, z: 0), "\(size) wall +x")
        #expect(at(Vec3(inner.x, inner.y, halfZ + past)) == GridPoint(x: 1, y: 0, z: 0), "\(size) wall −y")
        #expect(at(Vec3(inner.x, inner.y, -halfZ - past)) == GridPoint(x: 1, y: size.y - 1, z: 0), "\(size) wall +y")
        #expect(at(Vec3(inner.x, 0.20 - past, inner.z)) == GridPoint(x: 1, y: 1, z: 0), "\(size) floor")
        #expect(at(Vec3(inner.x, top + past, inner.z)) == GridPoint(x: 1, y: 1, z: size.z - 1), "\(size) ceiling")
        for i in 0..<(size.x - 1) {
            let x: Double = Double(i) + 0.5 - Double(size.x - 1) / 2
            #expect(at(Vec3(x, inner.y, inner.z)).x == i + 1, "\(size) x boundary \(i) rounds half up")
        }
        for i in 0..<(size.y - 1) {
            let z: Double = Double(size.y - 1) / 2 - (Double(i) + 0.5)
            #expect(at(Vec3(inner.x, inner.y, z)).y == i + 1, "\(size) y boundary \(i) rounds half up")
        }
        for i in 0..<(size.z - 1) {
            #expect(at(Vec3(inner.x, 0.70 + (Double(i) + 0.5), inner.z)).z == i + 1, "\(size) z boundary \(i)")
        }
    }

    /// The vertices of `scene`'s marks, rocks, beads and sources whose lookup is not the cell of their shape. The
    /// shapes follow the merge order with row-0 counts: target ring 125, frame 25, rock 380, bead 145 vertices.
    static func shapeLookupMismatches(_ scene: WavefrontLookScene) throws -> Int {
        let level: Level = scene.entry.level
        let size: GridPoint = level.latticeSize
        var wrong: Int = 0
        func check(_ mesh: Mesh, _ shapes: [(cell: GridPoint, count: Int)]) throws {
            var vertex: Int = 0
            for shape in shapes {
                try #require(vertex + shape.count <= mesh.positions.count, "\(scene.name) vertex counts")
                for index in vertex..<(vertex + shape.count)
                where WeaveShading.cell(at: mesh.positions[index], size: size) != shape.cell { wrong += 1 }
                vertex += shape.count
            }
            try #require(vertex == mesh.positions.count, "\(scene.name) vertex counts")
        }
        for part in scene.snapshot.parts {
            var shapes: [(cell: GridPoint, count: Int)] = []
            switch part.kind {
            case .marks where !scene.isTarget:
                for cell in level.targetCells { shapes.append((cell: point(cell), count: 125)) }
                for cell in level.forbiddenCells { shapes.append((cell: point(cell), count: 25)) }
            case .rocks where !scene.isTarget:
                for cell in level.rockCells { shapes.append((cell: point(cell), count: 380)) }
            case .nodes:
                for cell in scene.snapshot.nodes { shapes.append((cell: cell, count: 145)) }
            case .source:
                shapes.append((cell: scene.state.positions[part.index], count: part.mesh.positions.count))
            default:
                continue
            }
            try check(part.mesh, shapes)
        }
        return wrong
    }

    /// US2 AC2: at equal source, normal, view and gain, luminance and opacity never fall over 65 values of v, and both
    /// rise from trough to crest. The opacity over the stored varieties is 0.090658 … 0.344085.
    @Test func shadeNeverFallsWithV() throws {
        let look: WeaveLook = try Self.look(0)
        var falls: Int = 0
        var brighter: Int = 0
        for n in Self.gridNormals() {
            for e in Self.gridViews() {
                for source in 0..<4 {
                    for gain in [0.75, 1.0, 1.25] {
                        var first: Double = 0
                        var last: Double = 0
                        for step in 0...64 {
                            let v: Double = Double(step) / 32 - 1
                            let c: RGB = Self.colour(.shell, normal: n, toViewer: e, look: look, source: source, v: v,
                                                     gain: gain)
                            let y: Double = Self.fittedLuminance(c)
                            if step == 0 { first = y } else if y < last - Self.tolerance { falls += 1 }
                            last = y
                        }
                        if gain == 1, last > first + 1e-6 { brighter += 1 }
                    }
                }
            }
        }
        #expect(falls == 0, "luminance falls with v")
        #expect(brighter == 1_052, "the crest outshines the trough where the cap leaves room (1,052 of 1,056)")
        var lowest: Double = Double.infinity
        var highest: Double = -Double.infinity
        for entry in try Self.entries() {
            let variety: WeaveVariety = WeaveVariety(entry: entry)
            var last: Double = -1
            for step in 0...64 {
                let v: Double = Double(step) / 32 - 1
                let a: Double = WeaveShading.opacity(.shell, v: v, look: look, variety: variety)
                let want: Double = 0.30 * variety.shellOpacity * (0.35 + 0.65 * (v + 1) / 2)
                if abs(a - want) > Self.tolerance || a <= last { falls += 1 }
                last = a
                lowest = min(lowest, a)
                highest = max(highest, a)
            }
        }
        #expect(falls == 0, "opacity follows its formula and rises with v")
        #expect(abs(lowest - 0.090658) <= Self.printed, "clearest shell \(lowest)")
        #expect(abs(highest - 0.344085) <= Self.printed, "densest shell \(highest)")
        for part in Self.surfaceClasses() where part != .shell {
            #expect(WeaveShading.opacity(part, v: -1, look: look, variety: .neutral) == 1, "\(part) is opaque")
        }
    }

    /// The piece of a source vertex from its place alone: the hand sits 0.24 above the centre, the oscillator 0.30 from
    /// the axis, the body within 0.227 of it.
    static func sourcePiece(_ p: Vec3, centre: Vec3) -> Int {
        let d: Vec3 = p - centre
        if d.y > 0.185 { return 2 }
        return (d.x * d.x + d.z * d.z).squareRoot() > 0.25 ? 1 : 0
    }

    /// The radius index of a shell vertex from its taxicab distance to the source: the nearest recorded radius
    /// (radii lie at least 2 apart, a slab vertex at most 0.03 off).
    static func shellRadius(_ p: Vec3, centre: Vec3, record: WavefrontShellRecord) -> Int {
        let d: Vec3 = p - centre
        let distance: Double = abs(d.x) + abs(d.y) + abs(d.z)
        var best: Int = -1
        var least: Double = 0.03
        for (index, numerator) in record.radii.enumerated() {
            let off: Double = abs(distance - Double(numerator) / Double(record.waveNumber))
            if off < least { (best, least) = (index, off) }
        }
        return best
    }

    /// 326,144 vertices of source and shells parts decode to the piece or radius their place shows; the drawn copy
    /// keeps the geometry; the other kinds are drawn as compiled; levels without shells or nodes give no error.
    @Test func codesCoverEveryVertex() throws {
        #expect(WeavePartCodes.scale == 16)
        #expect(WeavePartCodes.maxRadii == 6)
        var vertices: Int = 0
        var mismatches: Int = 0
        var largest: Int = 0
        var withoutShells: [Int] = [0, 0]
        var withoutNodes: [Int] = [0, 0]
        var radii: [Int] = [Int](repeating: 0, count: 7)
        for scene in try Self.scenes() {
            let level: Level = scene.entry.level
            let which: Int = scene.isTarget ? 1 : 0
            if Self.parts(scene.snapshot, .shells).isEmpty { withoutShells[which] += 1 }
            if Self.parts(scene.snapshot, .nodes).isEmpty { withoutNodes[which] += 1 }
            var recorded: [Int: WavefrontShellRecord] = [:]
            for record in scene.snapshot.shells { recorded[record.source] = record }
            for (source, count) in scene.states.radii.enumerated() {
                try #require(count >= 0 && count <= 6, "\(scene.name) source \(source)")
                radii[count] += 1
                #expect(count == recorded[source]?.radii.count ?? 0, "\(scene.name) radii of source \(source)")
            }
            for part in scene.snapshot.parts {
                let runs: [VertexCodeRun]? = try WeavePartCodes.runs(part, snapshot: scene.snapshot, level: level)
                let drawn: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(part, snapshot: scene.snapshot,
                                                                                      level: level)
                #expect(drawn.reason == nil, "\(scene.name) \(part.kind) \(part.index)")
                guard part.kind == .source || part.kind == .shells else {
                    #expect(runs == nil && drawn.mesh == part.mesh, "\(scene.name) \(part.kind) is drawn as compiled")
                    continue
                }
                let codes: [Int] = try #require(runs).map(\.code)
                let wantedRuns: Int = part.kind == .source ? 3 : scene.states.radii[part.index]
                #expect(codes == Array(0..<wantedRuns), "\(scene.name) \(part.kind) \(part.index) runs")
                try #require(drawn.mesh.uvs.count == part.mesh.positions.count)
                #expect(drawn.mesh.positions == part.mesh.positions && drawn.mesh.normals == part.mesh.normals
                    && drawn.mesh.indices == part.mesh.indices, "\(scene.name) geometry kept")
                let centre: Vec3 = Compiler.cellCentre(level, scene.state.positions[part.index])
                for (index, p) in part.mesh.positions.enumerated() {
                    let code: Int = VertexCode.code(uvx: drawn.mesh.uvs[index].x, scale: 16)
                    var want: Int = -1
                    if part.kind == .source {
                        want = Self.sourcePiece(p, centre: centre)
                    } else if let record = recorded[part.index] {
                        want = Self.shellRadius(p, centre: centre, record: record)
                    }
                    if code != want || drawn.mesh.uvs[index].y != part.mesh.uvs[index].y { mismatches += 1 }
                    largest = max(largest, code)
                }
                vertices += part.mesh.positions.count
            }
        }
        print("PROBE codes 200 \(vertices) \(mismatches)")
        #expect(vertices == 326_144)
        #expect(mismatches == 0)
        #expect(largest == 2, "the curriculum's largest code; the rules allow 5")
        #expect(withoutShells == [8, 2])
        #expect(withoutNodes == [53, 0])
        #expect(radii == [23, 263, 48, 4, 0, 0, 0], "drawn radius counts of the 338 source readings")
    }

    /// Shells far to near from two eyes, ties by source index, sources without a shells part left out.
    @Test func shellOrderIsFarToNear() throws {
        // ww-081's target: sources at (3, 3, 1), (3, 0, 1) and (3, 1, 1), that is world z −1.5, 1.5 and 0.5.
        let three: WeaveStateUniforms = try Self.scene(80, target: true).states
        #expect(three.radii == [1, 1, 1])
        #expect(three.centres == [RGB(1.5, 1.7, -1.5), RGB(1.5, 1.7, 1.5), RGB(1.5, 1.7, 0.5)])
        #expect(three.shellOrder(eye: Vec3(0, 2, 8)) == [0, 2, 1])
        #expect(three.shellOrder(eye: Vec3(0, 2, -8)) == [1, 2, 0], "the order turns with the eye")
        let start: WeaveStateUniforms = try Self.scene(80, target: false).states
        #expect(start.radii == [0, 1, 1])
        #expect(!start.shellOrder(eye: Vec3(0, 2, 8)).contains(0), "no shells part, no place in the order")
        #expect(start.shellOrder(eye: Vec3(0, 2, 8)).count == 2)
        // The cube: source 0 has no shell; sources 1 and 3 mirror each other in z, so an eye on the axis ties them.
        let level: Level = try Fixtures.cube()
        let cube: WeaveStateUniforms = try Self.fixtureUniforms(level, level.startState)
        #expect(cube.radii == [0, 1, 1, 1])
        #expect(cube.shellOrder(eye: Vec3(0, 10, 0)) == [2, 1, 3], "a tie keeps the source order")
        #expect(cube.shellOrder(eye: Vec3(0, -10, 0)) == [1, 3, 2])
    }

    /// Checks `states` of `level` at `state` against the rules read again.
    static func expectStates(_ states: WeaveStateUniforms, _ level: Level, _ state: WeaveState, _ name: String) {
        #expect(states.field == wantedField(level, state), "\(name) field")
        #expect(states.marks == wantedMarks(level, state), "\(name) marks")
        #expect(states.woven == (Field.judge(level, state) == .woven), "\(name) woven")
        let count: Int = state.positions.count
        guard states.sources.count == count, states.centres.count == count, states.radii.count == count else {
            Issue.record("\(name): one source value, centre and radius count per source")
            return
        }
        for source in 0..<count {
            let anchored: Double = level.anchored.contains(source) ? 1 : 0
            let locked: Double = level.locked.contains(source) ? 1 : 0
            let want: SIMD4<Double> = SIMD4<Double>(Double(hueSteps[source]), Double(state.phases[source]), anchored,
                                                   locked)
            #expect(states.sources[source] == want, "\(name) source \(source)")
            let centre: Vec3 = LatticeLayout.cellCentre(state.positions[source], size: level.latticeSize, lift: 0.70)
            #expect(states.centres[source] == RGB(centre.x, centre.y, centre.z), "\(name) centre \(source)")
        }
    }

    /// US2 AC3: one move and one turn rebuild at most the stepped source's part and its shells part; field, marks,
    /// sources and woven follow the new records, up to the step that weaves the contour.
    @Test func stateChangesKeepTheMeshes() throws {
        let entry: Entry = try Self.entries()[80]
        let level: Level = entry.level
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
        var kinds: Set<String> = []
        var state: WeaveState = level.startState
        var before: Snapshot = try cache.snapshot(state: state, tier: 0)
        for (step, move) in entry.moves.enumerated() {
            let stepped: Int
            switch move {
            case .move(let source, _): (stepped, _) = (source, kinds.insert("move"))
            case .turn(let turn): (stepped, _) = (turn.control, kinds.insert("turn"))
            }
            let next: WeaveState = try #require(Field.applied(level, state, move), "stored move \(step)")
            let builds: Int = cache.partBuilds
            let after: Snapshot = try cache.snapshot(state: next, tier: 0)
            #expect(cache.partBuilds - builds <= 2, "step \(step) builds")
            for part in after.parts where part.kind != .nodes {
                if part.index == stepped, part.kind == .source || part.kind == .shells { continue }
                var old: Mesh?
                for other in before.parts where other.kind == part.kind && other.index == part.index {
                    old = other.mesh
                }
                #expect(old == part.mesh, "step \(step) keeps \(part.kind) \(part.index)")
            }
            let states: WeaveStateUniforms = Self.uniforms(after, entry)
            Self.expectStates(states, level, next, "ww-081 step \(step)")
            #expect(states.field != Self.uniforms(before, entry).field, "step \(step) changes the field")
            #expect(states.woven == (step == entry.moves.count - 1), "only the last step weaves")
            state = next
            before = after
        }
        #expect(kinds == ["move", "turn"], "both kinds of step")
        #expect(cache.levelBuilds == 1, "ground, rocks and marks are built once")
        #expect(state == entry.target)
    }

    /// Points spread over every triangle of `mesh` (10 interior points each).
    static func interiorPoints(_ mesh: Mesh) -> [Vec3] {
        var points: [Vec3] = []
        for triangle in 0..<mesh.triangleCount {
            let a: Vec3 = mesh.positions[Int(mesh.indices[3 * triangle])]
            let b: Vec3 = mesh.positions[Int(mesh.indices[3 * triangle + 1])]
            let c: Vec3 = mesh.positions[Int(mesh.indices[3 * triangle + 2])]
            for i in 0..<4 {
                for j in 0..<(4 - i) {
                    let u: Double = (Double(i) + 1.0 / 3) / 4
                    let w: Double = (Double(j) + 1.0 / 3) / 4
                    points.append(a + (b - a) * u + (c - a) * w)
                }
            }
        }
        return points
    }

    /// A shell whose radius passes between cell centres shows no value 1; in a single-source level every crest cell is
    /// 1 and the shell also cuts cells of lower value beside it.
    @Test func aFractionalShellShowsItsCells() throws {
        var fractional: [Int] = [0, 0]
        var bad: Int = 0
        var singles: Int = 0
        for scene in try Self.scenes() {
            let level: Level = scene.entry.level
            for record in scene.snapshot.shells where (record.radii.first ?? 0) % record.waveNumber != 0 {
                fractional[scene.isTarget ? 1 : 0] += 1
                for part in Self.parts(scene.snapshot, .shells) where part.index == record.source {
                    for p in part.mesh.positions {
                        let cell: GridPoint = WeaveShading.cell(at: p, size: level.latticeSize)
                        let index: Int = try #require(level.cellIndex(cell))
                        if scene.states.field[index] >= 1 { bad += 1 }
                    }
                }
            }
            guard scene.state.positions.count == 1 else { continue }
            singles += 1
            var lower: Int = 0
            for (index, shown) in Field.readout(level, scene.state).cells.enumerated() {
                let v: Double = scene.states.field[index]
                if (shown.arrivals[0] == 0) != (v == 1) { bad += 1 }
                if v < 1 { lower += 1 }
            }
            #expect(lower > 0, "\(scene.name) shows more than crests")
        }
        #expect(bad == 0)
        #expect(fractional == [9, 0], "fractional shells at the starts and targets")
        #expect(singles == 102, "51 single-source levels, start and target")
        let first: WavefrontLookScene = try Self.scene(0, target: true)
        var crests: Int = 0
        var beside: Int = 0
        for part in Self.parts(first.snapshot, .shells) {
            for p in Self.interiorPoints(part.mesh) {
                let cell: GridPoint = WeaveShading.cell(at: p, size: first.entry.level.latticeSize)
                let index: Int = try #require(first.entry.level.cellIndex(cell))
                if first.states.field[index] == 1 { crests += 1 } else { beside += 1 }
            }
        }
        #expect(crests > 0 && beside > 0, "ww-001's shell is a mosaic: \(crests) crest points, \(beside) beside")
    }

    /// Counterexample 2: of 1,001 multi-source cells on a crest 857 are no node; at ww-081's target 20 readings hold 2
    /// nodes. Only nodes reach the crest colour, so a uniform crest colour would fail here.
    @Test func crestCellsAreNotAllNodes() throws {
        var crossings: Int = 0
        var notNodes: Int = 0
        var wrong: Int = 0
        for scene in try Self.scenes() where scene.state.positions.count > 1 {
            for (index, shown) in Field.readout(scene.entry.level, scene.state).cells.enumerated()
            where shown.arrivals.contains(0) {
                crossings += 1
                if !shown.isNode { notNodes += 1 }
                let shade: RGB = WeaveShading.ramp(scene.states.field[index])
                if (Self.difference(shade, Self.crest) <= Self.tolerance) != shown.isNode { wrong += 1 }
            }
        }
        #expect(crossings == 1_001)
        #expect(notNodes == 857)
        #expect(wrong == 0, "exactly the nodes take the crest colour")
        let scene: WavefrontLookScene = try Self.scene(80, target: true)
        var readings: [Int] = [0, 0, 0]
        for shown in Field.readout(scene.entry.level, scene.state).cells {
            for source in 0..<3 where shown.arrivals[source] == 0 { readings[source] += 1 }
        }
        #expect(readings == [5, 7, 8], "20 crest-cell readings")
        #expect(scene.states.field.filter { $0 == 1 }.count == 2)
    }

    /// Counterexample 3: after the sixth of ww-082's eight moves cell (2, 3, 0) has intensity −24. It is the darkest
    /// and clearest shade of the scene and holds no bead; a look by |intensity| would light it like a node.
    @Test func aTroughIsDarkestAndClearest() throws {
        let entry: Entry = try Self.entries()[81]
        let level: Level = entry.level
        #expect(entry.moves.count == 8)
        var state: WeaveState = level.startState
        for move in entry.moves.prefix(6) { state = try #require(Field.applied(level, state, move)) }
        #expect(state.line == "1,1,1p10;3,3,2p0;0,3,0p2")
        let snapshot: Snapshot = try Compiler.compile(level, state: state, tier: 0)
        let states: WeaveStateUniforms = Self.uniforms(snapshot, entry)
        let look: WeaveLook = try Self.look(0)
        let trough: GridPoint = GridPoint(x: 2, y: 3, z: 0)
        let at: Int = try #require(level.cellIndex(trough))
        #expect(snapshot.intensities[at] == -24)
        #expect(states.field[at] == -1)
        #expect(!snapshot.nodes.contains(trough), "no bead in a trough")
        let n: RGB = RGB(1, 1, 1) / 3.0.squareRoot()
        func shade(_ v: Double) -> (luminance: Double, opacity: Double) {
            let c: RGB = Self.colour(.shell, normal: n, toViewer: RGB(0, 0.6, 0.8), look: look, source: 1, v: v)
            return (LitShading.luminance(c), WeaveShading.opacity(.shell, v: v, look: look, variety: states.variety))
        }
        let least: (luminance: Double, opacity: Double) = shade(states.field[at])
        var others: Int = 0
        for v in states.field where v > -1 {
            others += 1
            let other: (luminance: Double, opacity: Double) = shade(v)
            #expect(other.luminance > least.luminance && other.opacity > least.opacity, "v = \(v)")
        }
        #expect(others == states.field.count - 3, "three cells lie in the trough")
        #expect(shade(1).luminance > least.luminance, "the sign counts, not |intensity|")
    }

    // MARK: T-R03G1805-015 — nodes, marks and the verdict

    /// US3 AC1: marks, beads and the woven flag equal the records, the readout and the judgement in all 200 scenes.
    @Test func statesEqualTheRecords() throws {
        var codes: [[Int]] = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
        var woven: [Int] = [0, 0]
        var offMarks: [Int] = [0, 0]
        var beadMismatches: Int = 0
        for scene in try Self.scenes() {
            let level: Level = scene.entry.level
            let which: Int = scene.isTarget ? 1 : 0
            Self.expectStates(scene.states, level, scene.state, scene.name)
            #expect(scene.states.woven == (scene.snapshot.judgement == "woven"), "\(scene.name) judgement text")
            #expect(scene.states.palette.rawValue == scene.entry.palette, "\(scene.name) palette")
            let marks: [Int] = scene.states.marks
            try #require(marks.count == level.cells.count, "\(scene.name) one mark code per cell")
            for code in marks {
                try #require(code >= 0 && code <= 4)
                codes[which][code] += 1
            }
            for (index, cell) in level.targetCells.enumerated() {
                let at: Int = try #require(level.cellIndex(Self.point(cell)))
                #expect((marks[at] == 1) == (scene.snapshot.targets[index].text == "l"), "\(scene.name) \(index)")
            }
            for (index, cell) in level.forbiddenCells.enumerated() {
                let at: Int = try #require(level.cellIndex(Self.point(cell)))
                #expect((marks[at] == 4) == (scene.snapshot.forbidden[index].text == "b"), "\(scene.name) \(index)")
            }
            let upload: [Float] = scene.states.uploads["u_marks"] ?? []
            #expect(upload == UniformArrayPadding.padded(marks.map { Float($0) }, count: 64), "\(scene.name) u_marks")
            if scene.states.woven { woven[which] += 1 }
            for cell in scene.snapshot.nodes {
                let at: Int = try #require(level.cellIndex(cell))
                if marks[at] == 0 { offMarks[which] += 1 }
                let bead: WeavePartClass = WeaveShading.partClass(kind: .nodes, index: 0, code: 0, cell: cell,
                                                                  states: scene.states)
                if (bead == .nodeFault) != level.forbiddenCells.contains([cell.x, cell.y, cell.z]) {
                    beadMismatches += 1
                }
            }
        }
        #expect(Array(codes[0][1...]) == [21, 228, 76, 1], "starts: lit, dark, quiet, burning")
        #expect(Array(codes[1][1...]) == [249, 0, 77, 0], "targets: lit, dark, quiet, burning")
        #expect(woven == [0, 100])
        #expect(offMarks == [107, 67], "nodes off every mark")
        #expect(beadMismatches == 0, "a bead is the fault exactly on a forbidden cell")
    }

    /// The least and largest luminance of `part` over the grid without specular (a zero view direction).
    static func plainRange(_ part: WeavePartClass, look: WeaveLook, variety: WeaveVariety = .neutral)
        -> (low: Double, high: Double) {
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        for n in gridNormals() {
            let y: Double = LitShading.luminance(colour(part, normal: n, toViewer: RGB.zero, look: look,
                                                        variety: variety))
            low = min(low, y)
            high = max(high, y)
        }
        return (low, high)
    }

    /// US3 AC2: without "woven" every ring stays at or below 0.25, below the soft start; with it every ring reaches
    /// 0.55. A ring that ignites by its own state alone fails at ww-058's start.
    @Test func onlyWovenRingsBlaze() throws {
        let look: WeaveLook = try Self.look(0)
        var ranges: [WeavePartClass: (low: Double, high: Double)] = [:]
        for part in [WeavePartClass.ringLit, .ringDark, .ringBlaze] {
            var low: Double = Double.infinity
            var high: Double = -Double.infinity
            for n in Self.gridNormals() {
                for e in Self.gridViews() + [n, RGB.zero] {
                    let y: Double = LitShading.luminance(Self.colour(part, normal: n, toViewer: e, look: look))
                    low = min(low, y)
                    high = max(high, y)
                }
            }
            ranges[part] = (low, high)
        }
        var rings: [Int] = [0, 0]
        for scene in try Self.scenes() {
            for cell in scene.entry.level.targetCells {
                let part: WeavePartClass = WeaveShading.partClass(kind: .marks, index: 0, code: 0,
                                                                  cell: Self.point(cell), states: scene.states)
                let range: (low: Double, high: Double) = try #require(ranges[part], "\(scene.name) \(part)")
                if scene.snapshot.judgement == "woven" {
                    rings[1] += 1
                    #expect(range.low >= Self.glowThreshold, "\(scene.name) ring ignites")
                } else {
                    rings[0] += 1
                    #expect(range.high <= Self.cap + Self.tolerance, "\(scene.name) ring stays capped")
                    #expect(range.high < Self.glowSoftStart, "\(scene.name) ring does not glow")
                }
            }
        }
        #expect(rings == [249, 249])
    }

    /// US3 AC3: face-on and over the grid without specular a bead lies at 0.568222 (nodeGlow 0.8) … 0.987050 (the
    /// curriculum's largest factor) and a woven ring at 0.619532 … 0.893581: above 0.55 and never fitted to white.
    @Test func glowingClassesReachTheThreshold() throws {
        let look: WeaveLook = try Self.look(0)
        var least: Double = 1.2
        var most: Double = 0.8
        for entry in try Self.entries() {
            let glow: Double = try #require(entry.variety["nodeGlow"])
            least = min(least, glow)
            most = max(most, glow)
        }
        #expect(abs(least - 0.805015) <= Self.printed && abs(most - 1.199789) <= Self.printed)
        var levels: [(low: Double, high: Double)] = []
        for glow in [0.8, least, most] {
            let variety: WeaveVariety = try WeaveVariety(nodeGlow: glow, shellOpacity: 1, wavePace: 1)
            #expect(abs(look.nodeLevel(variety: variety) - 0.75 * glow) <= Self.tolerance)
            let range: (low: Double, high: Double) = Self.plainRange(.nodeBead, look: look, variety: variety)
            levels.append(range)
            print("PROBE bead-level \(glow) \(range.low)")
            for n in Self.gridNormals() {
                let face: Double = LitShading.luminance(Self.colour(.nodeBead, normal: n, toViewer: n, look: look,
                                                                    variety: variety))
                #expect(face >= Self.glowThreshold, "a bead at \(glow) glows face-on")
            }
        }
        #expect(abs(levels[0].low - 0.568222) <= Self.printed, "faintest bead \(levels[0].low)")
        #expect(abs(levels[1].low - 0.571757) <= Self.printed, "faintest stored bead \(levels[1].low)")
        #expect(abs(levels[2].high - 0.987050) <= Self.printed, "brightest stored bead \(levels[2].high)")
        let ring: (low: Double, high: Double) = Self.plainRange(.ringBlaze, look: look)
        #expect(abs(ring.low - 0.619532) <= Self.printed, "faintest woven ring \(ring.low)")
        #expect(abs(ring.high - 0.893581) <= Self.printed, "brightest woven ring \(ring.high)")
        for range in levels + [ring] {
            #expect(range.low >= Self.glowThreshold)
            #expect(range.high < 1, "not fitted to white without specular")
        }
        #expect(WeaveShading.glowThreshold == Self.glowThreshold)
    }

    /// Counterexample 1: ww-058's start has all three targets lit and burns forbidden cell 1, so no ring ignites and
    /// the bead and frame at (0, 0, 0) warn without glow. Beads on rock and source cells are ordinary beads.
    @Test func aFaultBeadNeverGlows() throws {
        let look: WeaveLook = try Self.look(0)
        let scene: WavefrontLookScene = try Self.scene(57, target: false)
        let level: Level = scene.entry.level
        #expect(level.id == "ww-058")
        #expect(scene.snapshot.judgement == "unwoven::1")
        #expect(!scene.states.woven)
        #expect(scene.snapshot.nodes.count == 6)
        for cell in level.targetCells {
            let at: Int = try #require(level.cellIndex(Self.point(cell)))
            #expect(scene.states.marks[at] == 1, "every target is lit")
            let ring: WeavePartClass = WeaveShading.partClass(kind: .marks, index: 0, code: 0, cell: Self.point(cell),
                                                              states: scene.states)
            #expect(ring == .ringLit, "and still no ring ignites")
        }
        let corner: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        #expect(Self.point(level.forbiddenCells[1]) == corner)
        let bead: WeavePartClass = WeaveShading.partClass(kind: .nodes, index: 0, code: 0, cell: corner,
                                                          states: scene.states)
        let frame: WeavePartClass = WeaveShading.partClass(kind: .marks, index: 0, code: 0, cell: corner,
                                                           states: scene.states)
        #expect(bead == .nodeFault)
        #expect(frame == .frameBurning)
        for n in Self.gridNormals() {
            for e in Self.gridViews() + [n] {
                for part in [bead, frame] {
                    let c: RGB = Self.colour(part, normal: n, toViewer: e, look: look, variety: scene.states.variety,
                                             gain: 1.1)
                    #expect(LitShading.luminance(c) <= Self.cap + Self.tolerance, "\(part) never glows")
                }
            }
        }
        let warn: RGB = Self.colour(bead, normal: RGB(0, 0, 1), toViewer: RGB.zero, look: look)
        #expect(warn.x > 2 * warn.y && warn.x > 2 * warn.z, "the fault bead is red")
        var onRock: Int = 0
        var onSource: Int = 0
        for other in try Self.scenes() {
            for cell in other.snapshot.nodes {
                let rock: Bool = other.entry.level.isRock(cell)
                let source: Bool = other.state.positions.contains(cell)
                guard rock || source else { continue }
                if rock { onRock += 1 }
                if source { onSource += 1 }
                let part: WeavePartClass = WeaveShading.partClass(kind: .nodes, index: 0, code: 0, cell: cell,
                                                                  states: other.states)
                #expect(part == .nodeBead, "\(other.name) \(cell)")
            }
        }
        #expect(onRock == 16 && onSource == 12, "nodes on rocks \(onRock) and sources \(onSource)")
    }

    /// The rules maximum: hue steps 6, 9, 3 and 1, 64 field values, and outside the curriculum the neutral variety on
    /// the shallows palette.
    @Test func theFourthSourceTakesHueStepOne() throws {
        let level: Level = try Fixtures.cube()
        let states: WeaveStateUniforms = try Self.fixtureUniforms(level, level.startState)
        #expect(states.sources == [SIMD4<Double>(6, 0, 1, 0), SIMD4<Double>(9, 3, 0, 1), SIMD4<Double>(3, 6, 1, 0),
                                   SIMD4<Double>(1, 9, 0, 1)])
        #expect(states.lattice == SIMD4<Double>(4, 4, 4, 4))
        #expect(states.field.count == 64 && states.marks.count == 64)
        #expect(states.uploads["u_field"]?.count == 64 && states.uploads["u_marks"]?.count == 64)
        #expect(states.variety == WeaveVariety.neutral)
        #expect(states.palette == .shallows)
        #expect(WeaveVariety.neutral.nodeGlow == 1 && WeaveVariety.neutral.shellOpacity == 1
            && WeaveVariety.neutral.wavePace == 1)
        let luminances: [Double] = [0.392589, 0.355232, 0.385089, 0.359231]
        for source in 0..<4 {
            let y: Double = LitShading.luminance(WeaveShading.hue(source: source))
            #expect(abs(y - luminances[source]) <= Self.printed, "hue of source \(source): \(y)")
        }
    }

    /// A certified-impossible level never ignites, not even at the state that weaves it physically.
    @Test func anImpossibleLevelNeverIgnites() throws {
        func ringClasses(_ level: Level, _ states: WeaveStateUniforms) -> Set<WeavePartClass> {
            var found: Set<WeavePartClass> = []
            for cell in level.targetCells {
                found.insert(WeaveShading.partClass(kind: .marks, index: 0, code: 0, cell: Self.point(cell),
                                                    states: states))
            }
            return found
        }
        let cube: Level = try Fixtures.cube()
        let cubeStates: WeaveStateUniforms = try Self.fixtureUniforms(cube, cube.startState)
        #expect(Field.judge(cube, cube.startState) == .impossible)
        #expect(!cubeStates.woven)
        #expect(!ringClasses(cube, cubeStates).contains(.ringBlaze))
        let open: Level = try Fixtures.fxSmall()
        let certified: Level = try Level(id: open.id, size: open.size, wavelength: open.wavelength,
                                         sourceCells: open.sourceCells, sourcePhases: open.sourcePhases,
                                         anchored: open.anchored, locked: open.locked, rockCells: open.rockCells,
                                         targetCells: open.targetCells, forbiddenCells: open.forbiddenCells,
                                         budget: open.budget, certifiedImpossible: true)
        let solved: WeaveState = Fixtures.fxSmallSolution
        #expect(Field.physicalJudge(certified, solved) == .woven)
        #expect(Field.judge(certified, solved) == .impossible)
        let refused: WeaveStateUniforms = try Self.fixtureUniforms(certified, solved)
        #expect(!refused.woven)
        #expect(ringClasses(certified, refused) == [.ringLit], "lit, capped, never ignited")
        #expect(refused.marks == Self.wantedMarks(certified, solved), "every other state is the physical one")
        let accepted: WeaveStateUniforms = try Self.fixtureUniforms(open, solved)
        #expect(accepted.woven)
        #expect(ringClasses(open, accepted) == [.ringBlaze], "the same state without the certificate ignites")
    }

    /// `part` without its last vertex and the triangles that used it (the mesh stays valid).
    static func shortened(_ part: Part) -> Part {
        var mesh: Mesh = part.mesh
        let lost: UInt32 = UInt32(mesh.positions.count - 1)
        mesh.positions.removeLast()
        mesh.normals.removeLast()
        mesh.uvs.removeLast()
        var kept: [UInt32] = []
        for triangle in 0..<(mesh.indices.count / 3) {
            let corners: ArraySlice<UInt32> = mesh.indices[(3 * triangle)..<(3 * triangle + 3)]
            if !corners.contains(lost) { kept.append(contentsOf: corners) }
        }
        mesh.indices = kept
        return Part(kind: part.kind, index: part.index, role: part.role, mesh: mesh, records: part.records)
    }

    /// `snapshot` with other parts.
    static func snapshot(_ snapshot: Snapshot, parts: [Part]) -> Snapshot {
        Snapshot(levelFingerprint: snapshot.levelFingerprint, state: snapshot.state, tier: snapshot.tier,
                 detailTier: snapshot.detailTier, parts: parts, sources: snapshot.sources, shells: snapshot.shells,
                 targets: snapshot.targets, forbidden: snapshot.forbidden, nodes: snapshot.nodes,
                 intensities: snapshot.intensities, judgement: snapshot.judgement, vertexCount: snapshot.vertexCount,
                 drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre,
                 boundsRadius: snapshot.boundsRadius)
    }

    /// A source and a shells part that lost a vertex are refused by name, drawn uncoded without any glow, and every
    /// other part stays coded.
    @Test func brokenCodesFallBackSafely() throws {
        let look: WeaveLook = try Self.look(0)
        let scene: WavefrontLookScene = try Self.scene(80, target: true)
        let level: Level = scene.entry.level
        for kind in [WavefrontPartKind.source, .shells] {
            let name: String = kind.rawValue + " 1"
            var parts: [Part] = []
            for part in scene.snapshot.parts {
                parts.append(part.kind == kind && part.index == 1 ? Self.shortened(part) : part)
            }
            let broken: Snapshot = Self.snapshot(scene.snapshot, parts: parts)
            var refused: Int = 0
            for part in broken.parts {
                let drawn: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(part, snapshot: broken,
                                                                                      level: level)
                guard part.kind == kind && part.index == 1 else {
                    #expect(drawn.reason == nil, "\(part.kind) \(part.index) stays coded beside \(name)")
                    let whole: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(
                        part, snapshot: scene.snapshot, level: level)
                    #expect(drawn.mesh == whole.mesh, "\(part.kind) \(part.index) is unchanged beside \(name)")
                    continue
                }
                refused += 1
                #expect(part.mesh.validate().isValid, "the shortened \(name) is a valid mesh")
                #expect(drawn.reason == WeaveLookError.codes(part: name))
                #expect(drawn.reason?.reasonCode == Self.reasonCode)
                #expect(drawn.mesh == VertexCode.uncoded(part.mesh), "\(name) is drawn uncoded")
                var thrown: WeaveLookError?
                do {
                    _ = try WeavePartCodes.runs(part, snapshot: broken, level: level)
                } catch {
                    thrown = error
                }
                #expect(thrown == WeaveLookError.codes(part: name))
            }
            #expect(refused == 1)
        }
        let cell: GridPoint = scene.state.positions[1]
        for code in 0...2 {
            let part: WeavePartClass = WeaveShading.partClass(kind: .source, index: 1, code: code, cell: cell,
                                                              states: scene.states, coded: false)
            #expect(part == .bodyBall, "an uncoded source is all body")
        }
        for beat in [0, 60, 137] {
            let gain: Double = WeaveShading.pulseGain(code: 0, count: 0, look: look, variety: scene.states.variety,
                                                      beat: beat)
            #expect(gain == 1, "an uncoded shell does not pulse at beat \(beat)")
        }
        for n in Self.gridNormals() {
            for part in [WeavePartClass.bodyBall, .shell] {
                let c: RGB = Self.colour(part, normal: n, toViewer: n, look: look, source: 1, v: 1)
                #expect(LitShading.luminance(c) < Self.glowSoftStart, "no false glow on \(part)")
            }
        }
    }

    // MARK: T-R03G1805-019 — motion and glow

    /// The angle in degrees, in steps of 0.1, where `gain` is largest on a full turn.
    static func peakAngle(_ gain: (Double) -> Double) -> Double {
        var best: Int = 0
        var most: Double = -Double.infinity
        for step in 0..<3_600 {
            let g: Double = gain(2 * Double.pi * Double(step) / 3_600)
            if g > most { (best, most) = (step, g) }
        }
        return Double(best) / 10
    }

    /// The difference of two angles in degrees, 0 … 180.
    static func angleBetween(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    /// US4 AC2: at beat 0 the bright spot of phase φ stands at θ = 30° · φ and moves towards rising phase. The
    /// mutation without the quarter turn (the first clarified position) stands 90° off.
    @Test func chasePeaksOnThePhase() throws {
        let look: WeaveLook = try Self.look(0)
        for phase in 0..<12 {
            let wanted: Double = 30 * Double(phase)
            let peak: Double = Self.peakAngle { theta in
                WeaveShading.chaseGain(theta: theta, phase: phase, look: look, beat: 0)
            }
            #expect(Self.angleBetween(peak, wanted) < 0.15, "phase \(phase) peaks at \(peak)")
            let later: Double = Self.peakAngle { theta in
                WeaveShading.chaseGain(theta: theta, phase: phase, look: look, beat: 60)
            }
            #expect(Self.angleBetween(later, wanted + 90) < 0.15, "a quarter period later: \(later)")
            let mutant: Double = Self.peakAngle { theta in
                TravellingWave.gain(core: 1, wave: 0.30, length: 1, rhythm: 0,
                                    position: theta / (2 * Double.pi) - Double(phase) / 12, beat: 0, period: 240)
            }
            #expect(abs(Self.angleBetween(mutant, wanted) - 90) < 0.15, "without + 1/4 the spot is a quarter turn off")
        }
        var worst: Double = 0
        var apart: Double = 0
        for step in 0..<36 {
            let theta: Double = 2 * Double.pi * Double(step) / 36
            for beat in [0, 17, 100, 239] {
                for phase in 0..<12 {
                    let got: Double = WeaveShading.chaseGain(theta: theta, phase: phase, look: look, beat: beat)
                    let angle: Double = theta - 2 * Double.pi * (Double(phase) / 12 + Double(beat) / 240)
                    worst = max(worst, abs(got - (1 + 0.30 * cos(angle))))
                    // Equal phases have equal gains whatever the source: a ring turned by φ shows phase 0's gain.
                    let turned: Double = theta + 2 * Double.pi * Double(phase) / 12
                    let own: Double = WeaveShading.chaseGain(theta: turned, phase: phase, look: look, beat: beat)
                    let zero: Double = WeaveShading.chaseGain(theta: theta, phase: 0, look: look, beat: beat)
                    apart = max(apart, abs(own - zero))
                }
            }
        }
        #expect(worst <= 1e-11, "chase formula differs by \(worst)")
        #expect(apart <= 1e-11, "sources of equal phase stay in step")
        let still: WaveSceneSources = try Self.sources(80)
        for (source, phase) in still.phases.enumerated() {
            let peak: Double = Self.peakAngle { theta in
                WeaveShading.chaseGain(theta: theta, phase: phase, look: look, beat: 0)
            }
            print("PROBE chase \(source) \(peak)")
            #expect(Self.angleBetween(peak, 30 * Double(phase)) < 0.15, "ww-081 source \(source)")
        }
        let quiet: WeaveLook = try Self.look(3)
        #expect(WeaveShading.chaseGain(theta: 1, phase: 5, look: quiet, beat: 77) == 1, "no chase at tier 3")
    }

    /// The phases a target scene hands to the shader.
    struct WaveSceneSources {
        /// The phase of every source, read from the state uniforms.
        let phases: [Int]
    }

    /// The source phases of entry `index` at its target.
    static func sources(_ index: Int) throws -> WaveSceneSources {
        var phases: [Int] = []
        for source in try scene(index, target: true).states.sources { phases.append(Int(source.y)) }
        return WaveSceneSources(phases: phases)
    }

    /// A lag folded into −0.5 ..< 0.5 turns: positive runs outward.
    static func folded(_ turns: Double) -> Double {
        let part: Double = turns - turns.rounded(.down)
        return part < 0.5 ? part : part - 1
    }

    /// The pulse reaches shell i + 1 a fixed 0.304 … 0.370 turns after shell i, for R = 2 … 6 and every stored
    /// wavePace. The mutation (i + 0.5) ÷ R runs inward at R = 3.
    @Test func pulseRunsOutward() throws {
        let look: WeaveLook = try Self.look(0)
        var least: Double = Double.infinity
        var most: Double = -Double.infinity
        var worst: Double = 0
        for entry in try Self.entries() {
            let variety: WeaveVariety = WeaveVariety(entry: entry)
            let length: Double = 0.5 * variety.wavePace
            #expect(abs(look.pulseLength(variety: variety) - length) <= Self.tolerance)
            for count in 2...6 {
                var crests: [Int] = []
                for code in 0..<count {
                    var best: Int = 0
                    var top: Double = -Double.infinity
                    for beat in 0..<240 {
                        let gain: Double = WeaveShading.pulseGain(code: code, count: count, look: look,
                                                                  variety: variety, beat: beat)
                        if gain > top { (best, top) = (beat, gain) }
                    }
                    crests.append(best)
                    let beat: Int = 31
                    let want: Double = TravellingWave.gain(core: 1, wave: 0.25, length: length, rhythm: 0,
                                                           position: (Double(code) + 0.5) / 6, beat: beat, period: 240)
                    let got: Double = WeaveShading.pulseGain(code: code, count: count, look: look, variety: variety,
                                                             beat: beat)
                    worst = max(worst, abs(got - want))
                }
                for code in 1..<count {
                    let lag: Double = Self.folded(Double(crests[code] - crests[code - 1]) / 240)
                    #expect(lag > 0, "\(entry.level.id) R \(count): shell \(code) follows shell \(code - 1)")
                    #expect(abs(lag - 1 / (6 * length)) <= 1.01 / 240, "\(entry.level.id) R \(count) lag \(lag)")
                }
            }
            least = min(least, 1 / (6 * length))
            most = max(most, 1 / (6 * length))
        }
        #expect(worst <= Self.tolerance, "position (i + 0.5) ÷ 6: differs by \(worst)")
        #expect(abs(least - 0.304) < 0.001 && abs(most - 0.370) < 0.001, "lags \(least) … \(most)")
        var mutant: [Int] = []
        for code in 0..<3 {
            var best: Int = 0
            var top: Double = -Double.infinity
            for beat in 0..<240 {
                let gain: Double = TravellingWave.gain(core: 1, wave: 0.25, length: 0.5, rhythm: 0,
                                                       position: (Double(code) + 0.5) / 3, beat: beat, period: 240)
                if gain > top { (best, top) = (beat, gain) }
            }
            mutant.append(best)
        }
        #expect(Self.folded(Double(mutant[1] - mutant[0]) / 240) < 0, "divided by R = 3 the pulse seems to run inward")
        #expect(WeaveShading.pulseGain(code: 0, count: 0, look: look, variety: .neutral, beat: 60) == 1)
        let quiet: WeaveLook = try Self.look(3)
        #expect(WeaveShading.pulseGain(code: 1, count: 3, look: quiet, variety: .neutral, beat: 60) == 1)
    }

    /// The number of direction changes of a periodic series (the end joins the start).
    static func turns(_ series: [Double]) -> Int {
        var signs: [Int] = []
        for index in 0..<series.count {
            let step: Double = series[(index + 1) % series.count] - series[index]
            if step != 0 { signs.append(step > 0 ? 1 : -1) }
        }
        var changes: Int = 0
        for index in 0..<signs.count where signs[index] != signs[(index + 1) % signs.count] { changes += 1 }
        return changes
    }

    /// Every gain repeats with the reduced beat and is one sine of the period: two opposing changes per 240 frames, and
    /// at the shortest period, 60, at most one flash in any 60-frame window. Only beads carry the rhythm.
    @Test func beatIsReducedAndPeriodic() throws {
        let look: WeaveLook = try Self.look(0)
        func gains(_ look: WeaveLook, _ beat: Int) -> [Double] {
            [WeaveShading.pulseGain(code: 1, count: 3, look: look, variety: .neutral, beat: beat),
             WeaveShading.chaseGain(theta: 0.7, phase: 4, look: look, beat: beat),
             WeaveShading.beadGain(look: look, beat: beat)]
        }
        #expect(gains(look, -1) == gains(look, 239))
        #expect(gains(look, 240) == gains(look, 0))
        #expect(gains(look, 240 * 1_000_003 + 137) == gains(look, 137))
        #expect(gains(look, 0) != gains(look, 137), "the beat moves every term")
        #expect(WeaveShading.beadGain(look: look, beat: 0) == 1, "Reduce Motion's beat 0 is the neutral bead")
        #expect(abs(WeaveShading.beadGain(look: look, beat: 60) - 1.10) <= Self.tolerance)
        #expect(abs(WeaveShading.beadGain(look: look, beat: 180) - 0.90) <= Self.tolerance)
        for term in 0..<3 {
            var series: [Double] = []
            for beat in 0..<240 { series.append(gains(look, beat)[term]) }
            #expect(Self.turns(series) == 2, "term \(term) turns twice per period")
            var worst: Double = 0
            for beat in 0..<120 { worst = max(worst, abs(series[beat] + series[beat + 120] - 2)) }
            #expect(worst <= 1e-11, "term \(term) is one sine about 1")
        }
        var quick: LookFields = Self.fields(of: look)
        quick.beatPeriod = 60
        let shortest: WeaveLook = try Self.makeLook(quick)
        let n: RGB = RGB(0, 0, -1)
        let faint: WeaveVariety = try WeaveVariety(nodeGlow: 0.8, shellOpacity: 1, wavePace: 1)
        var series: [Double] = []
        for beat in 0..<240 {
            let gain: Double = WeaveShading.beadGain(look: shortest, beat: beat)
            series.append(LitShading.luminance(Self.colour(.nodeBead, normal: n, toViewer: RGB.zero, look: shortest,
                                                           variety: faint, gain: gain)))
        }
        var mostInWindow: Int = 0
        for start in 0...180 {
            mostInWindow = max(mostInWindow, FlashCounter.flashes(series[start..<(start + 60)], swing: 0.01))
        }
        #expect(mostInWindow == 1, "one flash per period, even with a swing limit of 0.01")
        #expect(FlashCounter.flashes(series, swing: 0.01) == 4, "the counter sees all four periods")
        var restless: LookFields = Self.fields(of: look)
        restless.scalars["rhythmAmplitude"] = 0.3
        let breathing: WeaveLook = try Self.makeLook(restless)
        var stillWave: LookFields = Self.fields(of: look)
        stillWave.scalars["pulseAmplitude"] = 0
        stillWave.scalars["chaseAmplitude"] = 0
        let calm: WeaveLook = try Self.makeLook(stillWave)
        for beat in [30, 60, 137] {
            #expect(gains(breathing, beat)[0] == gains(look, beat)[0], "the pulse has no rhythm")
            #expect(gains(breathing, beat)[1] == gains(look, beat)[1], "the chase has no rhythm")
            #expect(gains(breathing, beat)[2] != gains(look, beat)[2], "the bead has")
            #expect(gains(calm, beat) == [1, 1, gains(look, beat)[2]], "the bead has no wave")
        }
    }

    /// Reduce Flashing halves the glow intensity and appends the shared flash-limit pass; tier 3 has no graph.
    @Test func reducedFlashingHalvesTheGlow() throws {
        for tier in 0...2 {
            let look: WeaveLook = try Self.look(tier)
            let full: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
            #expect(full.passes.count == 1)
            #expect(full.passes[0].type == "emissive")
            #expect(full.passes[0].params["intensity"] == [Self.glowIntensities[tier]])
            #expect(full.passes[0].params["threshold"] == [0.55])
            #expect(full.passes[0].params["radius"] == [Double(Self.glowRadii[tier])])
            #expect(full.passes[0].params["quality"] == [Double(Self.glowQualities[tier])])
            #expect(full.output == GlowSetting.output)
            try #require(reduced.passes.count == 2, "tier \(tier) adds the limiter")
            #expect(reduced.passes[0].params["intensity"] == [Self.glowIntensities[tier] / 2])
            #expect(reduced.passes[1].type == "flashLimit")
            #expect(reduced.passes[1].id == GlowSetting.flashLimitPassID)
            #expect(reduced.output == GlowSetting.flashLimitOutput, "the limited picture is shown")
        }
        let last: WeaveLook = try Self.look(3)
        #expect(last.glowGraph(reduceFlashing: false) == nil)
        #expect(last.glowGraph(reduceFlashing: true) == nil)
    }

    /// Every glow graph fits the default effect quota at the phone and the largest tablet size; a quota too small for
    /// the graph is refused.
    @Test func glowGraphsFitTheQuota() throws {
        let sizes: [(width: Int, height: Int)] = [(1_290, 2_796), (2_048, 2_732)]
        for tier in 0...2 {
            let look: WeaveLook = try Self.look(tier)
            for reduce in [false, true] {
                let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: reduce))
                for size in sizes {
                    #expect(throws: Never.self, "tier \(tier) at \(size.width) × \(size.height)") {
                        _ = try EffectGraphValidator.validate(graph, width: size.width, height: size.height,
                                                              quotaBytes: EffectGraphValidator.defaultQuota)
                    }
                    var overQuota: Bool = false
                    do {
                        _ = try EffectGraphValidator.validate(graph, width: size.width, height: size.height,
                                                              quotaBytes: 1 << 20)
                    } catch {
                        if case .overQuota = error { overQuota = true }
                    }
                    #expect(overQuota, "1 MiB is refused at \(size.width) × \(size.height)")
                }
            }
        }
    }

    // MARK: T-R03G1805-023 — table, encoding, digest, refusals, variety, governor and replay

    /// US5 AC1: the tier table of the spec, one look per scene detail row.
    @Test func standardTableHasFourTiers() throws {
        let table: WeaveLookTable = WeaveLookTable.standard
        #expect(table.looks.count == 4)
        #expect(table.looks.count == WavefrontSceneDetail.table.count)
        let light: LitLight = try Self.specLight()
        let shared: [Double] = [0.30, 0.35, 0.30, 0.15, 0.35, 0.75, 0.65, 0.30, 0.20, 0.50, 0.5, 0.8, 0.5]
        for (tier, look) in table.looks.enumerated() {
            #expect(look.tier == tier)
            #expect(try table.look(tier: tier) == look)
            #expect(look.light == light, "tier \(tier) light")
            let scalars: [String: Double] = Self.fields(of: look).scalars
            for (index, value) in shared.enumerated() {
                #expect(scalars[Self.scalarNames[index]] == value, "tier \(tier) \(Self.scalarNames[index])")
            }
            #expect(look.pulseAmplitude == Self.pulseAmplitudes[tier], "tier \(tier) pulse")
            #expect(look.chaseAmplitude == Self.chaseAmplitudes[tier], "tier \(tier) chase")
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier], "tier \(tier) rhythm")
            #expect(look.beatPeriod == Self.beatPeriod)
            #expect(look.glow == (try Self.specGlow(tier)), "tier \(tier) glow")
            try #require(look.backdrops.count == 5)
            for index in 0..<5 { #expect(look.backdrops[index] == (try Self.specBackdrop(index)), "tier \(tier)") }
            if let glow = look.glow {
                #expect(abs(glow.softStart - Self.glowSoftStart) <= Self.tolerance)
                #expect(glow.softStart > WeaveShading.cap, "no capped class glows")
            }
        }
        #expect(table.looks[3].pulseAmplitude == 0 && table.looks[3].chaseAmplitude == 0 && table.looks[3].glow == nil)
        #expect(table.looks[3].rhythmAmplitude == 0.08, "the beads still breathe")
        for index in Self.stillIndices {
            let entry: Entry = try Self.entries()[index]
            for look in table.looks {
                let snapshot: Snapshot = try Compiler.compile(entry.level, state: entry.target, tier: look.tier)
                #expect(snapshot.detailTier == WavefrontSceneDetail.table[look.tier].tier, "\(entry.level.id)")
            }
        }
    }

    /// The constants of the spec in encoding order.
    static func specConstants() -> [LookConstant] {
        var constants: [LookConstant] = []
        for colour in [steel, frosted, red, pearl, seabed, stone, trough, still, crest] {
            constants.append(.color(colour))
        }
        for step in hueSteps { constants.append(.scalar(Double(step))) }
        for value in [albedo, lampAlbedo, cap, metalCap, glassCap, blockTint, rimPower, glowThreshold] {
            constants.append(.scalar(value))
        }
        return constants
    }

    /// The six encoding lines, written from the spec's literals.
    static func specLines() throws -> [String] {
        var lines: [String] = [LookEncoding.line(["ww-look", "1"]), LookEncoding.constantsLine(specConstants())]
        let shared: [Double] = [shellAlpha, alphaFloor, shellHueShare, shellGlow, shellRim, nodeCore, ringCore, ringDim,
                                oscCore, handCore, bodyTint, warnTint, pulseLength]
        let light: LitLight = try specLight()
        for tier in 0...3 {
            var fields: [String] = [String(tier)]
            fields += light.encodingFields
            for value in shared { fields.append(LookEncoding.number(value)) }
            for value in [pulseAmplitudes[tier], chaseAmplitudes[tier], rhythmAmplitudes[tier]] {
                fields.append(LookEncoding.number(value))
            }
            fields.append(String(beatPeriod))
            for index in 0..<5 {
                fields.append(LookEncoding.vector(backdropInners[index]))
                fields.append(LookEncoding.vector(backdropOuter))
                fields.append(LookEncoding.number(backdropRadius))
                fields.append(LookEncoding.number(backdropFalloff))
            }
            if tier < 3 {
                for value in [0.55, 0.5, glowIntensities[tier]] { fields.append(LookEncoding.number(value)) }
                fields.append(String(glowRadii[tier]))
                fields.append(String(glowQualities[tier]))
            } else {
                fields.append("none")
            }
            lines.append(LookEncoding.line(fields))
        }
        return lines
    }

    /// The space-separated fields of a line without its line feed.
    static func split(_ line: String) -> [String] {
        var text: String = line
        if text.hasSuffix("\n") { text.removeLast() }
        return text.components(separatedBy: " ")
    }

    /// Six lines of 2, 40, 75, 75, 75 and 71 fields, each ended by LF, equal to the spec written out; every look field
    /// moves its own place of the line and with it the digest, the place of `blockTint` included.
    @Test func encodingHasSixLines() throws {
        let table: WeaveLookTable = WeaveLookTable.standard
        let encoding: String = table.encoding
        #expect(encoding.hasSuffix("\n"))
        var lines: [String] = []
        for piece in encoding.components(separatedBy: "\n").dropLast() { lines.append(piece + "\n") }
        try #require(lines.count == 6)
        #expect(lines.map { Self.split($0).count } == [2, 40, 75, 75, 75, 71])
        let wanted: [String] = try Self.specLines()
        for index in 0..<6 { #expect(lines[index] == wanted[index], "line \(index)") }
        for tier in 0...3 { #expect(table.looks[tier].encodingLine == lines[tier + 2], "tier \(tier) line") }
        #expect(WeaveShading.constants == Self.specConstants())
        #expect(table.digest == LookEncoding.digest(lines), "the digest covers exactly the encoding")
        try Self.checkFieldPlaces(lines)
        // The constants line: blockTint is field 37, between the glass cap and the rim power.
        var constants: [String] = Self.split(lines[1])
        #expect(constants[36] == LookEncoding.number(0.20) && constants[38] == LookEncoding.number(2.5))
        #expect(constants[37] == LookEncoding.number(0.2))
        #expect(WeaveShading.blockTint == 0.2)
        for place in 1..<constants.count {
            var changed: [String] = constants
            changed[place] = LookEncoding.number(0.123)
            var other: [String] = lines
            other[1] = LookEncoding.line(changed)
            #expect(LookEncoding.digest(other) != table.digest, "constant at place \(place)")
        }
        constants.remove(at: 37)
        #if DEBUG
        var without: [String] = wanted
        without[1] = LookEncoding.line(constants)
        #expect(LookEncoding.digest(wanted) == Self.modelLookDigest, "the spec written out is the model's table")
        #expect(LookEncoding.digest(without) == Self.modelDigestWithoutBlockTint, "without blockTint it is another")
        #endif
    }

    /// Changes every field of the tier-0 look, one at a time, and checks that exactly its place of the line moves.
    static func checkFieldPlaces(_ lines: [String]) throws {
        let base: LookFields = fields(of: try look(0))
        let before: [String] = split(lines[2])
        var changes: [(name: String, places: Set<Int>, fields: LookFields)] = []
        for (index, name) in scalarNames.enumerated() {
            var changed: LookFields = base
            changed.scalars[name] = (base.scalars[name] ?? 0) + 0.01
            changes.append((name: name, places: [13 + index], fields: changed))
        }
        var period: LookFields = base
        period.beatPeriod = 241
        changes.append((name: "beatPeriod", places: [29], fields: period))
        var tier: LookFields = base
        tier.tier = 1
        changes.append((name: "tier", places: [0], fields: tier))
        var light: LookFields = base
        light.light = try LitLight(keyLight: RGB(0.35, -0.45, 0.82), keyIntensity: 0.8,
                                   ambientSky: RGB(0.10, 0.11, 0.14), ambientGround: RGB(0.03, 0.03, 0.04),
                                   specularPower: 48, specularIntensity: 0.35)
        changes.append((name: "light", places: [4], fields: light))
        for index in 0..<5 {
            var backdrop: LookFields = base
            backdrop.backdrops[index] = try RadialGradient(inner: backdropInners[index], outer: backdropOuter,
                                                           radius: 1.25, falloff: backdropFalloff)
            changes.append((name: "backdrop \(index)", places: [30 + 8 * index + 6], fields: backdrop))
        }
        var glow: LookFields = base
        glow.glow = try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 0.95, radius: 8, quality: 0,
                                    softStartAbove: cap)
        changes.append((name: "glow", places: [72], fields: glow))
        for change in changes {
            let line: String = try makeLook(change.fields).encodingLine
            let after: [String] = split(line)
            try #require(after.count == before.count, "\(change.name)")
            var moved: Set<Int> = []
            for place in 0..<before.count where after[place] != before[place] { moved.insert(place) }
            #expect(moved == change.places, "\(change.name) moves places \(moved.sorted())")
            var other: [String] = lines
            other[2] = line
            #expect(LookEncoding.digest(other) != LookEncoding.digest(lines), "\(change.name) changes the digest")
        }
    }

    /// tasks.md §RECORD rule: prints the digest; while the pin is the placeholder word only the form is checked, then
    /// the pinned value is asserted. A partial or misspelt pin fails.
    @Test func lookDigestIsPinned() {
        let digest: String = WeaveLookTable.standard.digest
        print("PROBE ww-look-digest \(digest)")
        #expect(Self.holdsDigest(digest), "64 lowercase hexadecimal digits")
        #if DEBUG
        let pinned: String = Self.pinnedLookDigest
        if Self.holdsDigest(pinned) {
            #expect(digest == pinned, "pinned look digest")
        } else {
            var isWord: Bool = !pinned.isEmpty
            for character in pinned where !"ABCDEFGHIJKLMNOPQRSTUVWXYZ".contains(character) { isWord = false }
            #expect(isWord, "the pin is a digest or the placeholder word")
        }
        #endif
    }

    /// Every bad look is refused with "r3-g18.look" and its field, the first of research D14's order when two are bad.
    @Test func invalidLooksAreRefused() throws {
        let base: LookFields = Self.fields(of: try Self.look(0))
        #expect(Self.refusal(base) == nil, "the unchanged look is accepted")
        func changed(_ values: [String: Double]) -> LookFields {
            var result: LookFields = base
            for (name, value) in values { result.scalars[name] = value }
            return result
        }
        // The model's 18 bad values.
        let bad: [(String, Double)] = [
            ("shellAlpha", 0.61), ("alphaFloor", 1.01), ("shellHueShare", -0.01), ("shellGlow", 1.1), ("shellRim", 2.1),
            ("nodeCore", Double.nan), ("ringCore", 2.1), ("ringDim", 1.1), ("oscCore", 1.1), ("handCore", -0.1),
            ("bodyTint", 1.1), ("warnTint", 1.1), ("pulseLength", 0.04), ("pulseAmplitude", 0.51),
            ("chaseAmplitude", 0.6), ("rhythmAmplitude", 0.31),
        ]
        for (name, value) in bad {
            let error: WeaveLookError? = Self.refusal(changed([name: value]))
            #expect(Self.isRange(error, name, value), "\(name) \(value): \(String(describing: error))")
        }
        #expect(Set(bad.map { $0.0 }) == Set(Self.scalarNames), "every scalar field has a bad value")
        for period in [59, 721] {
            var slow: LookFields = base
            slow.beatPeriod = period
            #expect(Self.isRange(Self.refusal(slow), "beatPeriod", Double(period)), "beat period \(period)")
        }
        for tier in [-1, 4] {
            var other: LookFields = base
            other.tier = tier
            #expect(Self.refusal(other) == WeaveLookError.tier(tier))
            var thrown: WeaveLookError?
            do { _ = try WeaveLookTable.standard.look(tier: tier) } catch { thrown = error }
            #expect(thrown == WeaveLookError.tier(tier), "the table refuses tier \(tier)")
            #expect(thrown?.reasonCode == Self.reasonCode)
        }
        // The three cases of the shared types that can reach the look (analyze A36).
        var four: LookFields = base
        four.backdrops.removeLast()
        #expect(Self.field(of: Self.refusal(four)) == "backdrops", "four backdrops")
        var bright: LookFields = base
        bright.backdrops[3] = try RadialGradient(inner: RGB(0.004, 0.06, 0.024), outer: Self.backdropOuter, radius: 1,
                                                 falloff: 1.5)
        let brightError: WeaveLookError? = Self.refusal(bright)
        #expect(Self.field(of: brightError)?.hasPrefix("backdrop.") == true, "a channel of 0.06")
        #expect(Self.field(of: brightError)?.hasSuffix(".inner.g") == true, "the channel is named")
        #expect(Self.isRange(brightError, Self.field(of: brightError) ?? "", 0.06), "names the channel's value")
        var early: LookFields = base
        early.glow = try GlowSetting(threshold: 0.4, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0)
        #expect(Self.isRange(Self.refusal(early), "glow.softStart", 0.2), "a soft start of 0.2")
        // Two bad fields: research D14's order.
        #expect(Self.isRange(Self.refusal(changed(["alphaFloor": 2, "shellAlpha": 0.7])), "shellAlpha", 0.7))
        #expect(Self.isRange(Self.refusal(changed(["shellAlpha": 0.7, "rhythmAmplitude": Double.nan])),
                             "rhythmAmplitude", Double.nan), "a late NaN before an early range")
        #expect(Self.isRange(Self.refusal(changed(["warnTint": Double.infinity, "alphaFloor": -Double.infinity])),
                             "alphaFloor", -Double.infinity), "the first non-finite value")
        var tierFirst: LookFields = changed(["shellAlpha": Double.nan])
        tierFirst.tier = 7
        #expect(Self.refusal(tierFirst) == WeaveLookError.tier(7), "the tier before every field")
        var fieldFirst: LookFields = four
        fieldFirst.beatPeriod = 59
        #expect(Self.isRange(Self.refusal(fieldFirst), "beatPeriod", 59), "fields before backdrops")
        var backdropFirst: LookFields = four
        backdropFirst.glow = early.glow
        #expect(Self.field(of: Self.refusal(backdropFirst)) == "backdrops", "backdrops before the glow")
        // The variety values.
        #expect(Self.varietyRefusal(0.8, 0.85, 0.9) == nil && Self.varietyRefusal(1.2, 1.15, 1.1) == nil, "the limits")
        for value in [0.79, 1.21, Double.nan] {
            #expect(Self.isRange(Self.varietyRefusal(value, 1, 1), "variety.nodeGlow", value))
        }
        for value in [0.84, 1.16, Double.nan] {
            #expect(Self.isRange(Self.varietyRefusal(1, value, 1), "variety.shellOpacity", value))
        }
        for value in [0.89, 1.11, Double.infinity] {
            #expect(Self.isRange(Self.varietyRefusal(1, 1, value), "variety.wavePace", value))
        }
        #expect(Self.isRange(Self.varietyRefusal(1, 2, 2), "variety.shellOpacity", 2), "the first bad value")
        #expect(WeaveLookError.codes(part: "source 1").reasonCode == Self.reasonCode)
    }

    /// The field of a range refusal, nil for another one.
    static func field(of error: WeaveLookError?) -> String? {
        guard case .range(let field, _)? = error else { return nil }
        return field
    }

    /// The guards that no accepted value can trip, each shown unreachable: amplitude sums, shell opacity, light, the
    /// shared vertex-code reasons, and the standard table's own glow, light and gradients.
    @Test func guardsThatCannotFire() throws {
        // Amplitude sums and shell opacity: the corner of every range is accepted.
        var corner: LookFields = Self.fields(of: try Self.look(0))
        corner.scalars["pulseAmplitude"] = 0.5
        corner.scalars["chaseAmplitude"] = 0.5
        corner.scalars["rhythmAmplitude"] = 0.3
        corner.scalars["shellAlpha"] = 0.6
        let widest: WeaveLook = try Self.makeLook(corner)
        #expect(widest.pulseAmplitude + widest.rhythmAmplitude <= 0.8)
        #expect(widest.chaseAmplitude + widest.rhythmAmplitude <= 0.8)
        let densest: WeaveVariety = try WeaveVariety(nodeGlow: 1, shellOpacity: 1.15, wavePace: 1)
        #expect(abs(widest.crestOpacity(variety: densest) - 0.69) <= Self.tolerance, "0.6 · 1.15 is below 1")
        #expect(WeaveShading.opacity(.shell, v: 1, look: widest, variety: densest) < 1)
        // The light refuses itself before a look can.
        #expect(throws: LitShadingError.self) {
            _ = try LitLight(keyLight: RGB(0, 0, 1), keyIntensity: 4.1, ambientSky: RGB.zero, ambientGround: RGB.zero,
                             specularPower: 48, specularIntensity: 0.35)
        }
        // So do a gradient channel above 1 and a glow above the intensity cap.
        #expect(throws: RadialGradientError.self) {
            _ = try RadialGradient(inner: RGB(1.1, 0, 0), outer: RGB.zero, radius: 1, falloff: 1)
        }
        #expect(throws: GlowSettingError.self) {
            _ = try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.6, radius: 8, quality: 0, softStartAbove: 0)
        }
        // Vertex codes: scale 16 is a legal scale above the largest code 5, and no run is empty; the totals are
        // `codesCoverEveryVertex`'s.
        #expect(WeavePartCodes.scale >= 2 && WeavePartCodes.scale <= VertexCode.maxScale)
        #expect(WeavePartCodes.maxRadii - 1 < WeavePartCodes.scale)
        for scene in try Self.scenes() {
            for part in scene.snapshot.parts {
                let runs: [VertexCodeRun] = try WeavePartCodes.runs(part, snapshot: scene.snapshot,
                                                                    level: scene.entry.level) ?? []
                for run in runs where run.count < 1 || run.code < 0 || run.code > 5 {
                    Issue.record("\(scene.name) \(part.kind) \(part.index): run \(run)")
                }
            }
        }
        // The standard table lies inside every limit.
        for look in WeaveLookTable.standard.looks {
            #expect(Self.refusal(Self.fields(of: look)) == nil, "tier \(look.tier) passes its own checks")
            #expect(look.shellAlpha * 1.15 <= 1)
            for backdrop in look.backdrops { #expect(backdrop.firstChannel(above: 0.05) == nil) }
            if let glow = look.glow { #expect(glow.softStart > 0.25 && glow.intensity <= GlowSetting.intensityCap) }
        }
    }

    /// `entry` with other variety values (the unchecked entry initialiser).
    static func entry(_ entry: Entry, variety: [String: Double]) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
              attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
              moves: entry.moves, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: variety)
    }

    /// All 100 stored varieties are accepted as stored; no entry, a missing value or a value out of range gives
    /// neutral.
    @Test func varietySweep() throws {
        let entries: [Entry] = try Self.entries()
        #expect(entries.count == 100)
        var palettes: [Int] = [0, 0, 0, 0, 0]
        for entry in entries {
            let nodeGlow: Double = try #require(entry.variety["nodeGlow"])
            let shellOpacity: Double = try #require(entry.variety["shellOpacity"])
            let wavePace: Double = try #require(entry.variety["wavePace"])
            #expect(Self.varietyRefusal(nodeGlow, shellOpacity, wavePace) == nil, "\(entry.level.id)")
            let variety: WeaveVariety = WeaveVariety(entry: entry)
            #expect(variety.nodeGlow == nodeGlow && variety.shellOpacity == shellOpacity
                && variety.wavePace == wavePace, "\(entry.level.id) keeps its stored values")
            let palette: WeavePalette = WeavePalette(name: entry.palette)
            #expect(palette.rawValue == entry.palette, "\(entry.level.id) palette")
            palettes[palette.index] += 1
        }
        #expect(palettes == [26, 18, 17, 17, 22])
        let first: Entry = entries[0]
        #expect(WeaveVariety(entry: first) != .neutral)
        #expect(WeaveVariety(entry: nil) == .neutral)
        #expect(WeaveVariety(entry: Self.entry(first, variety: [:])) == .neutral)
        for name in ["nodeGlow", "shellOpacity", "wavePace"] {
            var missing: [String: Double] = first.variety
            missing[name] = nil
            #expect(WeaveVariety(entry: Self.entry(first, variety: missing)) == .neutral, "without \(name)")
            for value in [0.5, 1.5, Double.nan] {
                var wrong: [String: Double] = first.variety
                wrong[name] = value
                #expect(WeaveVariety(entry: Self.entry(first, variety: wrong)) == .neutral, "\(name) \(value)")
            }
        }
    }

    /// US5 AC2: the shared governor over four levels at 1/60 s; its level is the look's tier; level 4 is refused.
    @Test func governorFollowsTheSharedRule() throws {
        let table: WeaveLookTable = WeaveLookTable.standard
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level)
            #expect(governor.budget == 1.0 / 60.0)
            #expect(governor.levelCount == 4)
            #expect(governor.level == level)
            #expect(try table.look(tier: governor.level).tier == level)
        }
        var governor: FrameTimeGovernor = try table.governor(level: 0, budget: 1.0 / 60.0)
        for _ in 0..<29 { governor.step(delta: 1.0 / 30.0) }
        #expect(governor.level == 0)
        governor.step(delta: 1.0 / 30.0)
        #expect(governor.level == 1, "30 slow frames lower the quality")
        #expect(try table.look(tier: governor.level) == table.looks[1])
        for _ in 0..<120 { governor.step(delta: 1.0 / 120.0) }
        #expect(governor.level == 0, "120 fast frames raise it again")
        #expect(throws: FrameTimeGovernorError.level(4)) { _ = try table.governor(level: 4) }
        #expect(throws: FrameTimeGovernorError.level(-1)) { _ = try table.governor(level: -1) }
        #expect(throws: FrameTimeGovernorError.budget(0)) { _ = try table.governor(level: 0, budget: 0) }
    }

    /// The stored moves of the five still levels, played on a play, are accepted, reach the stored target and give its
    /// uniforms; a refused action changes nothing.
    @Test func witnessesReachTheStoredStates() throws {
        for index in Self.stillIndices {
            let target: WavefrontLookScene = try Self.scene(index, target: true)
            let entry: Entry = target.entry
            let level: Level = entry.level
            let witness: WeaveWitness = WeaveWitness(target: entry.target, moves: entry.moves, solutionCount: 1,
                                                     searchWork: 0, states: 0, contrast: nil, certificate: nil,
                                                     contradictsFlag: false)
            let actions: [WavefrontWeaverAction] = WavefrontWeaverReplay.actions(for: witness, in: level)
            try #require(actions.count == entry.moves.count + 1, "\(level.id): the moves and the commit")
            let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
            var play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: level)
            var shown: WeaveStateUniforms = Self.uniforms(try cache.snapshot(state: play.state, tier: 0), entry)
            #expect(shown == (try Self.scene(index, target: false).states), "\(level.id) starts at the stored start")
            #expect(shown != target.states, "\(level.id) start and target differ")
            for (step, action) in actions.enumerated() {
                // An unknown source is refused at every step; the picture keeps its uniforms.
                let refused: Result<WavefrontWeaverPlay.Outcome, ActionRejected> = play.apply(
                    .move(source: "s9", axis: 0, tick: action.tick))
                guard case .failure(let rejection) = refused else {
                    Issue.record("\(level.id) step \(step): an unknown source was accepted")
                    return
                }
                #expect(rejection.reason == .unknownSource)
                let kept: WeaveStateUniforms = Self.uniforms(try cache.snapshot(state: play.state, tier: 0), entry)
                #expect(kept == shown, "\(level.id) step \(step): a refusal changes no uniform")
                guard case .success = play.apply(action) else {
                    Issue.record("\(level.id) step \(step) was refused")
                    return
                }
                shown = Self.uniforms(try cache.snapshot(state: play.state, tier: 0), entry)
                Self.expectStates(shown, level, play.state, "\(level.id) step \(step)")
            }
            #expect(play.state == entry.target, "\(level.id) reaches its stored target")
            #expect(play.outcome == .solved)
            #expect(shown == target.states, "\(level.id) shows the stored target's uniforms")
            #expect(shown.woven)
        }
    }
}
