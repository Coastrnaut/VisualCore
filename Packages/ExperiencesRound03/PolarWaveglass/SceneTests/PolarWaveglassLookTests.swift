// PolarWaveglassLookTests — feature R03-G09-05 T-R03G0905-004, 008, 010, 012 and 017 (agent B)
// (FR-R03G0905-001 … 006, 009, 010, 012; SC-R03G0905-003, 004, 006, 007; spec US1 … US5 and edge cases;
// data-model.md; research D1 … D6, D9; contracts/look.md; plan §Implementation decisions). Checked:
// - T-004, the CPU shading twin `WaveglassShading`: zero vectors give no NaN and encoded outputs in 0 … 1; over a
//   64 × 64 grid of normal and view angles in the key light's plane (0 … π each), with ρ, the shimmer position, the
//   beat and the palette varying per cell, and every tier, the linear luminance of metal (frame, locks, fixed marks,
//   idle gates) and uncrossed shards stays at or below 0.07, of the disk glass at or below 0.12, of the lens glass
//   (centres, adjustable marks) and the pointer at or below 0.10, of misplaced beads at or below 0.25, and of stray
//   beads and crossed shards at or below 0.25, below the glow's soft start 0.275; sampled encoded outputs of every
//   class lie in 0 … 1; the unsolved rim's whole face-on colour (fixed view, lit + specular + emission) stays below
//   the glow threshold 0.55 for every palette, ρ in 0 … 1, the whole beat period and the strongest shimmer variety,
//   while the solved rim at ρ ≥ 0.5, a held bead and a holding gate exceed it face-on at beat 0; stray beads and
//   crossed shards are red-dominant; a part facing away from the key light keeps its ambient term (> 0); the rim is
//   the formula of research D3 ((rimColour · (albedo · lit + rimGain(ρ, solved) · shimmer) + spec) and monotone in ρ
//   at a fixed normal, view and shimmer gain (US1 AC3); `rimGain` and `filmThickness` are the contract's formulas; at
//   filmShare 0 the disk equals the shared glass formula without the film (and so the same for every ρ); the films at
//   ρ = 0, 0.5 and 1 differ pairwise by ≥ 0.05 (SC-007); the backdrop of every palette is the shared gradient,
//   brightest at the centre and below 0.05 linear luminance everywhere.
// - T-008, radii, ρ and part codes over the 200 curriculum scenes (100 levels × start and target settings; detail row
//   0 for all and rows 0 … 3 for pw-001, pw-021, pw-041, pw-061 and pw-081; one `PolarSceneCache` per level):
//   `WaveglassStateUniforms.radii[j]` equals `PolarWaveglassRim.readout(level, setting)` radius j and `reach` equals
//   base + 16 · Σ largest allowed amplitude; `WaveglassPartCodes.rho` at every spoke angle equals clamp(r(j) ÷ reach,
//   0, 1) within 1e-12, at t = 0.25, 0.5, 0.75 between spokes the linear rule of research D4, at the axis spoke 0's
//   ρ; the rim gain and film thickness of every spoke's ρ are `rimGain` and `filmThickness` (SC-003); `codedParts`
//   reports no reason and keeps positions, normals, indices and uv.y, the frame and disk unchanged; rim vertices
//   decode (scale 16) to 0 for the tube and c + 1 for the bead of the c-th crest, gates (scale 16) to g + 1, shards
//   (scale 32) to s + 1 and lens pieces (scale 8) to centre or lock 0, pointer 1, petal marks 2, amplitude marks 3,
//   with run lengths rebuilt here from the shared shape builders at the snapshot's detail row; a bead vertex lies
//   within the bead radius of its crest's spoke point, a tube vertex no higher than the tube, a gate vertex within the
//   post radius of its spoke line, a shard vertex inside its band's depth (cross-check); on the still levels `coded`
//   agrees with `codedParts`; a rim, lens, gates or shards mesh with one vertex removed throws `.codes(part:)` and
//   `codedParts` names it and keeps its uv.x 0; the shimmer is the shared travelling wave at position θ ÷ 2π with the
//   variety's amplitude and length, and its crest moves counter-clockwise between beats b and b + 1 (US2 AC2)
//   (`PROBE codes`, `PROBE shimmer-crest`).
// - T-010, states over the same 200 scenes: `beads[c]` is 0 (held) when the gate record on crest spoke c holds, 1
//   (misplaced) when it exists and does not hold, 2 (stray) without one; `gates` the records' `holds`, `shards` their
//   `crossed`, `solved` the judgement "solved", the palette `WaveglassPalette(name: entry.palette)`, the variety the
//   entry's values, padding 0 up to 12, 12 and 24; every target holds every gate, has no misplaced or stray bead and
//   no crossed shard and is solved; the starts with a misplaced bead, a stray bead and a crossed shard are counted
//   (`PROBE states`); the part classes follow the states (`WaveglassShading.partClass`).
// - T-012: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota at
//   variety bloom 0.8 and 1.2 (intensity × bloom); Reduce Flashing halves the intensity and appends the flash limit;
//   tier 3 has no graph, no film and no travelling shimmer; over one beat period (480) the shimmer changes per frame
//   by at most `TravellingWave.maxStep` at a fixed angle and the rim by at most its emission times that step; at every
//   target setting the order of rim brightness between each crest and its two neighbours survives every beat wherever
//   the rim gains differ by more than the shimmer's own swing between the two positions (`PROBE crest-order`; the
//   unguarded pairs are printed, never asserted); the shimmer closes on itself at the spoke-0 seam (jump < 1e-6 for
//   every curriculum variety, the length rounded to whole waves per turn).
// - T-017: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); the encoding's
//   header and tier lines; the standard table holds the spec's input-schema values and the probe's tuned constants;
//   `look(tier: 4)` is refused; invalid settings are refused with their exact errors and "r3-g09.look"; the governor's
//   levels 0 … 3 are tiers and a slow trace from tier 0 reaches tier 1 at frame 30.
// Explicit types, plain loops, no closure literals in arrays, no randomness, no seed, no time assertion, no rendering.
//
// API assumed of agent A's look (contracts/look.md; where it leaves a parameter list open, the Phase Prism precedent):
// `WaveglassShading.linear(class:normal:toViewer:look:palette:rho:solved:position:variety:beat:)` and `.color(…)`
// with the same labels (position = θ ÷ 2π, the shimmer position of rim and beads); `WaveglassShading.shimmer(position:
// look:variety:beat:)`; `WaveglassLook.light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:
// specularIntensity:)` and `WaveglassLook.glow(threshold:knee:intensity:radius:quality:)` map the shared refusals to
// "light.<field>" and "glow.<field>"; the backdrop channel refusal names the palette ("backdrop.moonglass.inner.r");
// a rim colour channel is refused as "rimColours"; `WaveglassPartCodes.rho(x:y:radii:reach:)` takes the state
// uniforms' `radii` and `reach` as they are typed there. Each of these is called from one helper only.
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PolarWaveglassScene

/// The look tests of Polar Waveglass (R03-G09-05): shading twin, radii, ρ and part codes, states, glow and shimmer,
/// digest, refusals and governor.
@Suite("PolarWaveglassLook")
struct PolarWaveglassLookTests {
    typealias LookError = WaveglassLookError
    typealias Level = PolarWaveglassLevel
    typealias Snapshot = PolarSceneSnapshot
    typealias Part = PolarScenePart
    typealias PartClass = WaveglassPartClass
    typealias Palette = WaveglassPalette
    typealias Variety = WaveglassVariety
    typealias States = WaveglassStateUniforms
    typealias Entry = PolarCurriculumEntry
    typealias SceneCompiler = PolarWaveglassSceneCompiler

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g09.look"
    /// The pinned digest of `WaveglassLookTable.standard` (T-R03G0905-018 pins it after two agreeing host runs).
    static let pinnedDigest: String = "3a74d7d8f0ba2525e2692b5af06d4deea7b0c6f270415e397ae61be93ec40b1d"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 64
    /// The class caps of the probe (plan §Implementation decisions): metal and frost 0.07, disk glass 0.12, lens glass
    /// and pointer 0.10, warnings 0.25.
    static let metalCap: Double = 0.07
    static let glassCap: Double = 0.12
    static let lensCap: Double = 0.10
    static let warnCap: Double = 0.25
    /// The glow threshold and the glow's soft start (0.55 · (1 − 0.5)).
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// The albedo of every lit class and the glass constants of research D3.
    static let albedo: Double = 0.30
    static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    static let glassRimPower: Double = 2.5
    static let glassRimIntensity: Double = 0.35
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// Positions: 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The lit classes of the twin (every class but the backdrop).
    static let litClasses: [PartClass] = [.metal, .disk, .lensGlass, .pointer, .rim, .beadHeld, .beadMisplaced,
                                          .beadStray, .gateHeld, .shardFrost, .shardCrossed]
    /// The catalog indices of the still levels pw-001, pw-021, pw-041, pw-061 and pw-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The film share, shimmer amplitude and rhythm of tiers 0 … 3 (spec input schema).
    static let filmShares: [Double] = [0.60, 0.60, 0.40, 0]
    static let shimmerAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    /// The glow intensities, radii and qualities (0 half, 1 quarter) of tiers 0 … 2.
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    /// The palette names in `WaveglassPalette` order, their rim colours and backdrop inner colours (research D6; the
    /// ember rim as tuned by the probe).
    static let paletteNames: [String] = ["moonglass", "tidepool", "nacre", "aurora", "ember"]
    static let rimColours: [SIMD3<Double>] = [
        SIMD3<Double>(0.75, 0.85, 1.00), SIMD3<Double>(0.35, 0.95, 0.85), SIMD3<Double>(1.00, 0.85, 0.92),
        SIMD3<Double>(0.45, 1.00, 0.55), SIMD3<Double>(1.00, 0.70, 0.45),
    ]
    static let backdropInners: [SIMD3<Double>] = [
        SIMD3<Double>(0.016, 0.020, 0.034), SIMD3<Double>(0.006, 0.024, 0.026), SIMD3<Double>(0.026, 0.020, 0.024),
        SIMD3<Double>(0.010, 0.026, 0.018), SIMD3<Double>(0.032, 0.014, 0.008),
    ]
    static let backdropOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The probe's fixed view (from above and in front), unit length.
    static let probeView: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)
    /// The code scales of research D1: rim 16, gates 16, shards 32, lens 8.
    static let rimScale: Int = 16
    static let gateScale: Int = 16
    static let shardScale: Int = 32
    static let lensScale: Int = 8
    /// The measured vertex counts per detail row 0 … 3 (probe T-002, plan §Implementation decisions).
    static let measuredTubes: [Int] = [2_509, 1_595, 873, 343]
    static let measuredSpheres: [Int] = [145, 101, 65, 37]
    static let measuredCapsules: [Int] = [74, 44, 44, 22]
    static let measuredBoxes: [Int] = [380, 212, 212, 92]
    static let measuredBands: [Int] = [108, 84, 60, 36]

    // MARK: Helpers — colour

    /// The twin's linear colour before the fit and encode (the only call of `WaveglassShading.linear`); a nil
    /// `highlight` calls it without the argument (the R03-G09-05 signature).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WaveglassLook,
                       palette: Palette = .moonglass, rho: Double = 0, solved: Bool = false, position: Double = 0,
                       variety: Variety = .neutral, beat: Int = 0, highlight: Double? = nil) -> SIMD3<Double> {
        guard let highlight else {
            return WaveglassShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                           palette: palette, rho: rho, solved: solved, position: position,
                                           variety: variety, beat: beat)
        }
        return WaveglassShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                       palette: palette, rho: rho, solved: solved, position: position,
                                       variety: variety, beat: beat, highlight: highlight)
    }

    /// The twin's sRGB colour (the only call of `WaveglassShading.color`); a nil `highlight` calls it without the
    /// argument.
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WaveglassLook,
                      palette: Palette = .moonglass, rho: Double = 0, solved: Bool = false, position: Double = 0,
                      variety: Variety = .neutral, beat: Int = 0, highlight: Double? = nil) -> SIMD3<Double> {
        guard let highlight else {
            return WaveglassShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                          palette: palette, rho: rho, solved: solved, position: position,
                                          variety: variety, beat: beat)
        }
        return WaveglassShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      palette: palette, rho: rho, solved: solved, position: position,
                                      variety: variety, beat: beat, highlight: highlight)
    }

    /// The twin's shimmer gain (the only call of `WaveglassShading.shimmer`).
    static func shimmer(position: Double, look: WaveglassLook, variety: Variety, beat: Int) -> Double {
        WaveglassShading.shimmer(position: position, look: look, variety: variety, beat: beat)
    }

    /// The shimmer's amplitude after the variety: shimmerAmplitude · variety.shimmer (research D5).
    static func waveAmplitude(_ look: WaveglassLook, _ variety: Variety) -> Double {
        look.shimmerAmplitude * variety.shimmer
    }

    /// The shimmer's wavelength after the variety: shimmerLength · variety.ripple rounded to whole waves per turn
    /// (research D5; implement round 1).
    static func waveLength(_ look: WaveglassLook, _ variety: Variety) -> Double {
        1 / max(1, (1 / (look.shimmerLength * variety.ripple)).rounded())
    }

    /// The shared travelling-wave gain the shimmer must equal (core 1, position θ ÷ 2π, research D5).
    static func sharedShimmer(position: Double, look: WaveglassLook, variety: Variety, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: waveAmplitude(look, variety), length: waveLength(look, variety),
                            rhythm: look.rhythmAmplitude, position: position, beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame bound of the shimmer gain (core 1).
    static func sharedBound(_ look: WaveglassLook, _ variety: Variety) -> Double {
        TravellingWave.maxStep(core: 1, wave: waveAmplitude(look, variety), length: waveLength(look, variety),
                               rhythm: look.rhythmAmplitude, period: look.beatPeriod)
    }

    /// The rim of research D3 from the shared terms: rimColour · (albedo · lit + rimGain · shimmer) + spec.
    static func rimFormula(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WaveglassLook, palette: Palette,
                           rho: Double, solved: Bool, position: Double, variety: Variety, beat: Int) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        let gain: Double = look.rimGain(rho: rho, solved: solved)
            * sharedShimmer(position: position, look: look, variety: variety, beat: beat)
        let inner: SIMD3<Double> = albedo * lit + SIMD3<Double>(repeating: gain)
        return look.rimColour(palette) * inner + SIMD3<Double>(repeating: spec)
    }

    /// The disk formula of research D3 without the film term, from the shared functions.
    static func diskWithoutFilm(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WaveglassLook,
                                rho: Double) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let glass: SIMD3<Double> = GlassShading.colour(tint: frosted, albedo: albedo, lit: lit, specular: spec,
                                                       normal: normal, toViewer: toViewer, rimPower: glassRimPower,
                                                       rimIntensity: glassRimIntensity,
                                                       thicknessNm: look.filmThickness(rho: rho),
                                                       filmIndex: look.filmIndex, filmStrength: 0, edgePower: 0)
        return LitShading.capLuminance(glass, cap: glassCap)
    }

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        LitShading.luminance(c)
    }

    /// The largest channel difference of two colours.
    static func difference(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The Euclidean distance of two colours.
    static func distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let d: SIMD3<Double> = a - b
        return (d * d).sum().squareRoot()
    }

    /// The unit vector of `v`, or the zero vector below `LitShading.zeroLengthSquared`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.normalized(v, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.perpendicular(to: l, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// The angle of grid index `i`: π · i / 63.
    static func gridAngle(_ i: Int) -> Double {
        LightPlane.gridAngle(i, span: Double.pi, count: gridSize)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> WaveglassLook {
        try WaveglassLookTable.standard.look(tier: tier)
    }

    /// The variety with the given values (the only call of the variety initialiser).
    static func makeVariety(shimmer: Double, bloom: Double, ripple: Double) throws(LookError) -> Variety {
        try Variety(shimmer: shimmer, bloom: bloom, ripple: ripple)
    }

    /// The refusal of `makeVariety`, or nil when it succeeds.
    static func varietyRefusal(shimmer: Double, bloom: Double, ripple: Double) -> LookError? {
        do throws(LookError) {
            _ = try makeVariety(shimmer: shimmer, bloom: bloom, ripple: ripple)
            return nil
        } catch {
            return error
        }
    }

    /// The variety of a curriculum entry, from its values by name.
    static func variety(of entry: Entry) throws(LookError) -> Variety {
        try makeVariety(shimmer: entry.variety["shimmer"] ?? 1, bloom: entry.variety["bloom"] ?? 1,
                        ripple: entry.variety["ripple"] ?? 1)
    }

    /// The varieties at the curriculum ranges' corners: the weakest and the strongest shimmer, bloom and ripple.
    static func cornerVarieties() throws(LookError) -> [Variety] {
        var result: [Variety] = [Variety.neutral]
        result.append(try makeVariety(shimmer: 0.6, bloom: 0.8, ripple: 0.85))
        result.append(try makeVariety(shimmer: 1.0, bloom: 1.2, ripple: 1.15))
        result.append(try makeVariety(shimmer: 1.0, bloom: 1.2, ripple: 0.85))
        return result
    }

    /// One capped sample of the grid sweep: a class and its cap (every cap lies below the glow's soft start).
    struct CappedSample: Sendable {
        let label: String
        let partClass: PartClass
        let cap: Double
    }

    /// The capped samples: metal (frame, locks, fixed marks, idle gates), disk, lens glass, pointer, the warnings and
    /// the frost of uncrossed shards.
    static let cappedSamples: [CappedSample] = [
        CappedSample(label: "metal", partClass: .metal, cap: metalCap),
        CappedSample(label: "disk", partClass: .disk, cap: glassCap),
        CappedSample(label: "lensGlass", partClass: .lensGlass, cap: lensCap),
        CappedSample(label: "pointer", partClass: .pointer, cap: lensCap),
        CappedSample(label: "beadMisplaced", partClass: .beadMisplaced, cap: warnCap),
        CappedSample(label: "beadStray", partClass: .beadStray, cap: warnCap),
        CappedSample(label: "shardFrost", partClass: .shardFrost, cap: metalCap),
        CappedSample(label: "shardCrossed", partClass: .shardCrossed, cap: warnCap),
    ]

    // MARK: Helpers — looks and refusals

    /// The standard light with an optional key intensity, built directly with the shared type.
    static func light(keyIntensity: Double = 0.9) throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                     ambientSky: SIMD3<Double>(0.10, 0.11, 0.14), ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                     specularPower: 48, specularIntensity: 0.35)
    }

    /// The standard backdrop of one palette built directly with the shared type (its own range is 0 … 1).
    static func gradient(inner: SIMD3<Double>) throws(RadialGradientError) -> RadialGradient {
        try RadialGradient(inner: inner, outer: backdropOuter, radius: backdropRadius, falloff: backdropFalloff)
    }

    /// The tier-0 glow built directly with the shared type, soft start above the warning cap 0.25.
    static func standardGlow() throws(GlowSettingError) -> GlowSetting {
        try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 8, quality: 0, softStartAbove: warnCap)
    }

    /// Every field of a look, to change one before building it.
    struct LookFields: Sendable {
        var tier: Int
        var light: LitLight
        var rimColours: [SIMD3<Double>]
        var rimBase: Double
        var rimSpan: Double
        var solvedGain: Double
        var beadCore: Double
        var gateCore: Double
        var warnTint: Double
        var filmMin: Double
        var filmMax: Double
        var filmIndex: Double
        var filmShare: Double
        var pointerCore: Double
        var shimmerLength: Double
        var shimmerAmplitude: Double
        var rhythmAmplitude: Double
        var beatPeriod: Int
        var backdrops: [RadialGradient]
        var glow: GlowSetting?
    }

    /// The tier-0 fields of the spec's input schema with the probe's tuned constants.
    static func standardFields() throws -> LookFields {
        var backdrops: [RadialGradient] = []
        for inner in backdropInners {
            backdrops.append(try gradient(inner: inner))
        }
        return LookFields(tier: 0, light: try light(), rimColours: rimColours, rimBase: 0.12, rimSpan: 0.20,
                          solvedGain: 3.5, beadCore: 1.05, gateCore: 0.55, warnTint: 0.8, filmMin: 250,
                          filmMax: 520, filmIndex: 1.45, filmShare: 0.60, pointerCore: 0.05, shimmerLength: 0.30,
                          shimmerAmplitude: 0.25, rhythmAmplitude: 0.10, beatPeriod: 480, backdrops: backdrops,
                          glow: try standardGlow())
    }

    /// The look of `fields` (the only call of the look initialiser).
    static func makeLook(_ f: LookFields) throws(LookError) -> WaveglassLook {
        try WaveglassLook(tier: f.tier, light: f.light, rimColours: f.rimColours, rimBase: f.rimBase,
                          rimSpan: f.rimSpan, solvedGain: f.solvedGain, beadCore: f.beadCore, gateCore: f.gateCore,
                          warnTint: f.warnTint, filmMin: f.filmMin, filmMax: f.filmMax, filmIndex: f.filmIndex,
                          filmShare: f.filmShare, pointerCore: f.pointerCore, shimmerLength: f.shimmerLength,
                          shimmerAmplitude: f.shimmerAmplitude, rhythmAmplitude: f.rhythmAmplitude,
                          beatPeriod: f.beatPeriod, backdrops: f.backdrops, glow: f.glow)
    }

    /// The refusal of `makeLook(fields)`, or nil when it succeeds.
    static func lookRefusal(_ fields: LookFields) -> LookError? {
        do throws(LookError) {
            _ = try makeLook(fields)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `WaveglassLook.glow`, or nil when it succeeds (the only call of `WaveglassLook.glow`).
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                            quality: Int = 0) -> LookError? {
        do throws(LookError) {
            _ = try WaveglassLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                       quality: quality)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `WaveglassLook.light` with `keyIntensity`, or nil (the only call of `WaveglassLook.light`).
    static func lightRefusal(keyIntensity: Double) -> LookError? {
        do throws(LookError) {
            _ = try WaveglassLook.light(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                                        ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                        ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                        specularIntensity: 0.35)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `WaveglassLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do throws(LookError) {
            _ = try WaveglassLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is `.range` with a field that contains `fieldPart` and the value `value`.
    static func isRange(_ error: LookError?, containing fieldPart: String, value: Double) -> Bool {
        guard case .range(let field, let found)? = error else { return false }
        return field.contains(fieldPart) && found == value
    }

    // MARK: Helpers — catalog, shapes and codes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PolarCurriculum, PolarCurriculumError> {
        do throws(PolarCurriculumError) {
            return .success(try PolarCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> PolarCurriculum {
        try loaded.get()
    }

    /// The reach in radius units: base + 16 · Σ largest allowed amplitude (research D2).
    static func reachUnits(_ level: Level) -> Int {
        var sum: Int = 0
        for lens in level.lenses {
            sum += lens.largestAmplitude
        }
        return level.base + Level.tableScale * sum
    }

    /// The vertex counts of one detail row's shapes, built here with the compiler's shared calls and arguments.
    struct ShapeCounts: Sendable {
        let tube: Int
        let sphere: Int
        let capsule: Int
        let box: Int
        let cube: Int
    }

    /// The counts per detail row 0 … 3 (empty when a reference shape does not build).
    static let shapeCounts: [ShapeCounts] = buildShapeCounts()

    /// Builds `shapeCounts` with the shared builders and the compiler's sizes (spec clarification 1, research D1).
    static func buildShapeCounts() -> [ShapeCounts] {
        var result: [ShapeCounts] = []
        for detail in PolarSceneDetail.table {
            let radii: [Double] = Array(repeating: 2, count: Level.spokes)
            guard let outline = try? MeshOutline.polar(radii: radii, samples: detail.samples) else { return [] }
            var path: [Vec3] = []
            for point in outline {
                path.append(Vec3(point.x, point.y, SceneCompiler.rimTubeZ))
            }
            let size: Double = SceneCompiler.lockSize
            let mark: Double = SceneCompiler.markSize
            guard let tube = try? Mesh.tube(path: path, radius: SceneCompiler.rimTubeRadius, sides: detail.tubeSides,
                                            caps: false, closed: true),
                  let sphere = try? Mesh.sphere(centre: Vec3(0, 0, 0), radius: SceneCompiler.beadRadius,
                                                segments: detail.sphereSegments),
                  let capsule = try? Mesh.capsule(from: Vec3(0, 0, 0), to: Vec3(SceneCompiler.pointerLength, 0, 0),
                                                  radius: SceneCompiler.pointerRadius,
                                                  segments: detail.capsuleSegments),
                  let box = try? Mesh.bevelledBox(size: Vec3(size, size, size), radius: SceneCompiler.lockBevel,
                                                  segments: detail.bevelSegments),
                  let cube = try? Mesh.bevelledBox(size: Vec3(mark, mark, mark), radius: SceneCompiler.markBevel,
                                                   segments: detail.bevelSegments) else { return [] }
            result.append(ShapeCounts(tube: tube.positions.count, sphere: sphere.positions.count,
                                      capsule: capsule.positions.count, box: box.positions.count,
                                      cube: cube.positions.count))
        }
        return result
    }

    /// The vertex count of shard `shard`'s band at `detail`, built with the compiler's own call and arguments (nil
    /// when it does not build).
    static func bandCount(_ shard: Level.Shard, detail: PolarSceneDetail) -> Int? {
        let units: Double = SceneCompiler.unitsPerWorld
        let centre: Double = Double(shard.lo + shard.hi) / (2 * units)
        let half: Double = max(Double(shard.hi - shard.lo) / (2 * units), SceneCompiler.bandMinimumHalf)
        let spokes: Double = Double(Level.spokes)
        let from: Double = 2 * Double.pi * Double(shard.sector) / spokes
        let to: Double = 2 * Double.pi * Double(shard.sector + 1) / spokes
        guard let points = try? MeshOutline.annularSector(inner: max(centre - half, 0), outer: centre + half,
                                                          from: from, to: to, steps: detail.samples),
              let band = try? Mesh.extrusion(outline: points, depth: SceneCompiler.bandDepth, caps: true) else {
            return nil
        }
        return band.positions.count
    }

    /// The code scale of a part kind (0 for the uncoded frame and disk).
    static func scale(of kind: PolarPartKind) -> Int {
        switch kind {
        case .frame, .disk: return 0
        case .rim: return rimScale
        case .gates: return gateScale
        case .shards: return shardScale
        case .lens: return lensScale
        }
    }

    /// The runs a part's codes must follow (research D1), rebuilt from the level, the snapshot's records and the
    /// shape counts; empty for the frame and the disk; nil when a shard band does not build.
    static func expectedRuns(_ part: Part, snapshot: Snapshot, level: Level, counts: ShapeCounts) -> [VertexCodeRun]? {
        var runs: [VertexCodeRun] = []
        let detail: PolarSceneDetail = PolarSceneDetail.table[min(max(snapshot.detailTier, 0), 3)]
        switch part.kind {
        case .frame, .disk:
            break
        case .rim:
            runs.append(VertexCodeRun(count: counts.tube, code: 0))
            for c in 0..<snapshot.rim.crests.count {
                runs.append(VertexCodeRun(count: counts.sphere, code: c + 1))
            }
        case .gates:
            for g in 0..<level.gates.count {
                runs.append(VertexCodeRun(count: counts.capsule, code: g + 1))
            }
        case .shards:
            for s in 0..<level.shards.count {
                guard let count = bandCount(level.shards[s], detail: detail) else { return nil }
                runs.append(VertexCodeRun(count: count, code: s + 1))
            }
        case .lens:
            guard part.index >= 0, part.index < snapshot.lenses.count else { return nil }
            let record: PolarLensRecord = snapshot.lenses[part.index]
            runs.append(VertexCodeRun(count: record.twistAdjustable ? counts.sphere : counts.box, code: 0))
            runs.append(VertexCodeRun(count: counts.capsule, code: 1))
            if record.petals > 0 {
                let each: Int = record.petalsAdjustable ? counts.sphere : counts.cube
                runs.append(VertexCodeRun(count: record.petals * each, code: 2))
            }
            if record.amplitude > 0 {
                let each: Int = record.amplitudeAdjustable ? counts.sphere : counts.cube
                runs.append(VertexCodeRun(count: record.amplitude * each, code: 3))
            }
        }
        return runs
    }

    /// The decoded code of every vertex of `mesh` at `scale` (the only call of `VertexCode.code`).
    static func decoded(_ mesh: Mesh, scale: Int) -> [Int] {
        var codes: [Int] = []
        codes.reserveCapacity(mesh.uvs.count)
        for uv in mesh.uvs {
            codes.append(VertexCode.code(uvx: uv.x, scale: scale))
        }
        return codes
    }

    /// The first difference between `codes` and the expanded `runs`, or nil when they agree exactly.
    static func firstMismatch(_ codes: [Int], runs: [VertexCodeRun]) -> String? {
        var index: Int = 0
        for run in runs {
            for _ in 0..<run.count {
                guard index < codes.count else { return "\(codes.count) vertices, runs need more" }
                if codes[index] != run.code { return "vertex \(index): code \(codes[index]) ≠ \(run.code)" }
                index += 1
            }
        }
        if index != codes.count { return "\(codes.count) vertices, runs cover \(index)" }
        return nil
    }

    /// Whether `coded` keeps `original`'s positions, normals, indices and uv.y.
    static func sameGeometry(_ original: Mesh, _ coded: Mesh) -> Bool {
        guard original.positions == coded.positions, original.normals == coded.normals,
              original.indices == coded.indices, original.uvs.count == coded.uvs.count else { return false }
        for v in 0..<original.uvs.count where original.uvs[v].y != coded.uvs[v].y {
            return false
        }
        return true
    }

    /// `mesh` with its last vertex removed (and every triangle that used it).
    static func droppingLastVertex(_ mesh: Mesh) -> Mesh {
        var result: Mesh = mesh
        guard !mesh.positions.isEmpty else { return result }
        let kept: UInt32 = UInt32(mesh.positions.count - 1)
        result.positions.removeLast()
        if !result.normals.isEmpty { result.normals.removeLast() }
        if !result.uvs.isEmpty { result.uvs.removeLast() }
        var indices: [UInt32] = []
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            let a: UInt32 = mesh.indices[t]
            let b: UInt32 = mesh.indices[t + 1]
            let c: UInt32 = mesh.indices[t + 2]
            if a < kept, b < kept, c < kept { indices += [a, b, c] }
            t += 3
        }
        result.indices = indices
        return result
    }

    /// `snapshot` with part `index` replaced by `part` (records unchanged).
    static func replacing(_ snapshot: Snapshot, part index: Int, with part: Part) -> Snapshot {
        var parts: [Part] = snapshot.parts
        parts[index] = part
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, setting: snapshot.setting, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, rim: snapshot.rim, lenses: snapshot.lenses,
                        gates: snapshot.gates, shards: snapshot.shards, judgement: snapshot.judgement,
                        vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                        boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    // MARK: Helpers — the 200-scene sweep

    /// What the sweep found: counts, the first problems of each kind and the start-state tallies.
    struct SceneSweep: Sendable {
        var loadError: String?
        /// Row-0 scenes checked (start and target of every level).
        var scenes: Int = 0
        /// Further rows checked on the still levels.
        var extraRows: Int = 0
        /// Coded vertices checked.
        var vertices: Int = 0
        /// Spoke and between-spoke ρ values checked.
        var spokes: Int = 0
        var between: Int = 0
        /// Radius, ρ and code problems (T-008): total and the first 40.
        var codeProblemCount: Int = 0
        var codeProblems: [String] = []
        /// State problems (T-010): total and the first 40.
        var stateProblemCount: Int = 0
        var stateProblems: [String] = []
        /// Starts with a misplaced bead, with a stray bead, with a crossed shard, and starts not solved.
        var misplacedStarts: Int = 0
        var strayStarts: Int = 0
        var crossedStarts: Int = 0
        var unsolvedStarts: Int = 0

        mutating func code(_ text: String) {
            codeProblemCount += 1
            if codeProblems.count < 40 { codeProblems.append(text) }
        }

        mutating func state(_ text: String) {
            stateProblemCount += 1
            if stateProblems.count < 40 { stateProblems.append(text) }
        }
    }

    /// The sweep over the curriculum, run once per process.
    static let sweep: SceneSweep = runSweep()

    /// Compiles every curriculum scene (row 0; rows 0 … 3 on the still levels) and checks radii, codes and states.
    static func runSweep() -> SceneSweep {
        var result: SceneSweep = SceneSweep()
        let curriculum: PolarCurriculum
        switch loaded {
        case .success(let value): curriculum = value
        case .failure(let error):
            result.loadError = "\(error)"
            return result
        }
        guard let tierZero = try? look(0) else {
            result.loadError = "the standard look of tier 0 is refused"
            return result
        }
        for entry in curriculum.entries {
            let level: Level = entry.level
            var cache: PolarSceneCache = PolarSceneCache(level: level)
            let rows: [Int] = stillIndices.contains(entry.index) ? [0, 1, 2, 3] : [0]
            let settings: [PolarSetting] = [level.startSetting, entry.target]
            for k in 0..<settings.count {
                for row in rows {
                    let snapshot: Snapshot
                    do throws(PolarWaveglassSceneError) {
                        snapshot = try cache.snapshot(setting: settings[k], tier: row)
                    } catch {
                        result.code("\(level.id) row \(row): compile refused \(error)")
                        continue
                    }
                    checkRadii(snapshot, level: level, look: tierZero, into: &result)
                    checkCodes(snapshot, level: level, direct: rows.count > 1, into: &result)
                    if row == 0 {
                        result.scenes += 1
                        checkStates(snapshot, entry: entry, isTarget: k == 1, into: &result)
                    } else {
                        result.extraRows += 1
                    }
                }
            }
        }
        return result
    }

    /// T-008: the radii and reach uniforms against the core's readout, ρ at and between the spokes (research D4), the
    /// rim gain and film thickness of every spoke's ρ (SC-003).
    static func checkRadii(_ snapshot: Snapshot, level: Level, look: WaveglassLook, into r: inout SceneSweep) {
        let tag: String = "\(level.id) row \(snapshot.detailTier) [\(snapshot.setting.line)]"
        let readout: PolarReadout = PolarWaveglassRim.readout(level, snapshot.setting)
        let states: States = States(snapshot: snapshot, level: level, palette: .moonglass, variety: .neutral)
        let spokes: Int = Level.spokes
        guard readout.radii.count == spokes, states.radii.count == spokes, snapshot.rim.radii == readout.radii else {
            let same: Bool = snapshot.rim.radii == readout.radii
            r.code("\(tag): \(states.radii.count) radius uniforms, records equal the readout: \(same)")
            return
        }
        let reach: Int = reachUnits(level)
        if Double(states.reach) != Double(reach) { r.code("\(tag): reach \(states.reach) ≠ \(reach)") }
        if abs(SceneCompiler.reach(level) * SceneCompiler.unitsPerWorld - Double(reach)) > tolerance {
            r.code("\(tag): the compiler's reach differs from \(reach) units")
        }
        let solved: Bool = snapshot.judgement == "solved"
        var rhos: [Double] = []
        for j in 0..<spokes {
            if Double(states.radii[j]) != Double(readout.radii[j]) {
                r.code("\(tag): radius \(j) \(states.radii[j]) ≠ \(readout.radii[j])")
            }
            let want: Double = min(max(Double(readout.radii[j]) / Double(reach), 0), 1)
            rhos.append(want)
            let angle: Double = 2 * Double.pi * Double(j) / Double(spokes)
            let got: Double = WaveglassPartCodes.rho(x: cos(angle), y: sin(angle), radii: states.radii,
                                                     reach: states.reach)
            if abs(got - want) > twinTolerance { r.code("\(tag): ρ at spoke \(j) \(got) ≠ \(want)") }
            let world: Double = Double(readout.radii[j]) / SceneCompiler.unitsPerWorld
            let far: Double = WaveglassPartCodes.rho(x: world * cos(angle), y: world * sin(angle),
                                                     radii: states.radii, reach: states.reach)
            if abs(far - want) > twinTolerance { r.code("\(tag): ρ at spoke \(j) depends on the distance (\(far))") }
            let factor: Double = solved ? look.solvedGain : 1
            let gain: Double = (look.rimBase + look.rimSpan * want) * factor
            if abs(look.rimGain(rho: want, solved: solved) - gain) > twinTolerance {
                r.code("\(tag): rim gain at spoke \(j) \(look.rimGain(rho: want, solved: solved)) ≠ \(gain)")
            }
            let film: Double = look.filmMin + (look.filmMax - look.filmMin) * want
            if abs(look.filmThickness(rho: want) - film) > tolerance {
                r.code("\(tag): film at spoke \(j) \(look.filmThickness(rho: want)) ≠ \(film)")
            }
            r.spokes += 1
        }
        let fractions: [Double] = [0.25, 0.5, 0.75]
        for j in 0..<spokes {
            let next: Int = (j + 1) % spokes
            for t in fractions {
                let radius: Double = (1 - t) * Double(readout.radii[j]) + t * Double(readout.radii[next])
                let want: Double = min(max(radius / Double(reach), 0), 1)
                let angle: Double = 2 * Double.pi * (Double(j) + t) / Double(spokes)
                let got: Double = WaveglassPartCodes.rho(x: cos(angle), y: sin(angle), radii: states.radii,
                                                         reach: states.reach)
                if abs(got - want) > twinTolerance { r.code("\(tag): ρ at \(Double(j) + t) \(got) ≠ \(want)") }
                r.between += 1
            }
        }
        let axis: Double = WaveglassPartCodes.rho(x: 0, y: 0, radii: states.radii, reach: states.reach)
        if abs(axis - rhos[0]) > twinTolerance { r.code("\(tag): ρ at the axis \(axis) ≠ spoke 0's \(rhos[0])") }
    }

    /// T-008: the coded parts of `snapshot` against the expected runs, geometry kept, cross-checked positions.
    static func checkCodes(_ snapshot: Snapshot, level: Level, direct: Bool, into r: inout SceneSweep) {
        let tag: String = "\(level.id) row \(snapshot.detailTier) [\(snapshot.setting.line)]"
        guard snapshot.detailTier >= 0, snapshot.detailTier < shapeCounts.count else {
            r.code("\(tag): no shape counts")
            return
        }
        let counts: ShapeCounts = shapeCounts[snapshot.detailTier]
        let coded: (parts: [Part], reason: String?) = WaveglassPartCodes.codedParts(snapshot, level: level)
        if let reason = coded.reason { r.code("\(tag): reason \(reason)") }
        guard coded.parts.count == snapshot.parts.count else {
            r.code("\(tag): \(coded.parts.count) coded parts for \(snapshot.parts.count)")
            return
        }
        for i in 0..<snapshot.parts.count {
            let part: Part = snapshot.parts[i]
            let got: Part = coded.parts[i]
            let name: String = "\(tag) \(part.kind.rawValue) \(part.index)"
            if got.kind != part.kind || got.index != part.index || got.role != part.role {
                r.code("\(name): part order changed")
                continue
            }
            if part.kind == .frame || part.kind == .disk {
                if got.mesh != part.mesh { r.code("\(name): an uncoded part changed") }
                continue
            }
            if !sameGeometry(part.mesh, got.mesh) { r.code("\(name): geometry or uv.y changed") }
            let codes: [Int] = decoded(got.mesh, scale: scale(of: part.kind))
            guard let runs = expectedRuns(part, snapshot: snapshot, level: level, counts: counts) else {
                r.code("\(name): no reference runs")
                continue
            }
            if let mismatch = firstMismatch(codes, runs: runs) { r.code("\(name): \(mismatch)") }
            r.vertices += codes.count
            crossCheck(got.mesh, codes: codes, part: part, snapshot: snapshot, level: level, name: name, into: &r)
            if direct {
                do throws(LookError) {
                    let mesh: Mesh? = try WaveglassPartCodes.coded(part, snapshot: snapshot, level: level)
                    if mesh != got.mesh { r.code("\(name): coded differs from codedParts") }
                } catch {
                    r.code("\(name): coded refused \(error)")
                }
            }
        }
    }

    /// The positional cross-check: a bead vertex within the bead radius of its crest's spoke point, a tube vertex no
    /// higher than the tube, a gate vertex within the post radius of its spoke's line, a shard vertex inside its band's
    /// depth.
    static func crossCheck(_ mesh: Mesh, codes: [Int], part: Part, snapshot: Snapshot, level: Level, name: String,
                           into r: inout SceneSweep) {
        let spokes: Double = Double(Level.spokes)
        let tubeTop: Double = SceneCompiler.rimTubeZ + SceneCompiler.rimTubeRadius
        var bad: Int = 0
        var first: String = ""
        for v in 0..<min(codes.count, mesh.positions.count) {
            let position: Vec3 = mesh.positions[v]
            let code: Int = codes[v]
            var inside: Bool = true
            switch part.kind {
            case .rim:
                if code == 0 {
                    inside = position.z <= tubeTop + tolerance
                    break
                }
                let crest: Int = code - 1
                guard crest >= 0, crest < snapshot.rim.crests.count else {
                    inside = false
                    break
                }
                let spoke: Int = snapshot.rim.crests[crest]
                let centre: Vec3 = SceneCompiler.spokePoint(spoke, radius: snapshot.rim.radii[spoke],
                                                            z: SceneCompiler.beadZ)
                inside = (position - centre).length <= SceneCompiler.beadRadius + tolerance
            case .gates:
                let gate: Int = code - 1
                guard gate >= 0, gate < level.gates.count else {
                    inside = false
                    break
                }
                let angle: Double = 2 * Double.pi * Double(level.gates[gate].spoke) / spokes
                let across: Double = -sin(angle) * position.x + cos(angle) * position.y
                inside = abs(across) <= SceneCompiler.postRadius + tolerance
                    && abs(position.z - SceneCompiler.postZ) <= SceneCompiler.postRadius + tolerance
            case .shards:
                let shard: Int = code - 1
                guard shard >= 0, shard < level.shards.count else {
                    inside = false
                    break
                }
                let middle: Double = SceneCompiler.bandZ + SceneCompiler.bandZStep * Double(shard)
                inside = abs(position.z - middle) <= SceneCompiler.bandDepth / 2 + tolerance
            case .frame, .disk, .lens:
                break
            }
            if !inside {
                if bad == 0 { first = "vertex \(v) code \(code) at (\(position.x), \(position.y), \(position.z))" }
                bad += 1
            }
        }
        if bad > 0 { r.code("\(name): \(bad) vertices outside their shape, first \(first)") }
    }

    /// T-010: the state uniforms of `snapshot` against its records, judgement, palette and variety.
    static func checkStates(_ snapshot: Snapshot, entry: Entry, isTarget: Bool, into r: inout SceneSweep) {
        let level: Level = entry.level
        let tag: String = "\(level.id) [\(snapshot.setting.line)]"
        let palette: Palette = Palette(name: entry.palette)
        let variety: Variety
        do throws(LookError) {
            variety = try Self.variety(of: entry)
        } catch {
            r.state("\(tag): variety refused \(error)")
            return
        }
        let states: States = States(snapshot: snapshot, level: level, palette: palette, variety: variety)
        if states.beads.count != States.maxBeads || states.gates.count != States.maxGates
            || states.shards.count != States.maxShards {
            r.state("\(tag): sizes \(states.beads.count), \(states.gates.count), \(states.shards.count)")
            return
        }
        let crests: [Int] = snapshot.rim.crests
        if crests.count > States.maxBeads { r.state("\(tag): \(crests.count) crests above \(States.maxBeads)") }
        var misplaced: Bool = false
        var stray: Bool = false
        for c in 0..<states.beads.count {
            var want: Double = 0
            if c < crests.count {
                var record: PolarGateRecord? = nil
                for gate in snapshot.gates where gate.spoke == crests[c] {
                    record = gate
                    break
                }
                if let record {
                    want = record.holds ? 0 : 1
                    if !record.holds { misplaced = true }
                } else {
                    want = 2
                    stray = true
                }
            }
            if Double(states.beads[c]) != want { r.state("\(tag): bead \(c) \(states.beads[c]) ≠ \(want)") }
        }
        var idleGate: Bool = false
        for g in 0..<states.gates.count {
            let holds: Bool = g < snapshot.gates.count && snapshot.gates[g].holds
            if g < snapshot.gates.count && !snapshot.gates[g].holds { idleGate = true }
            let want: Double = holds ? 1 : 0
            if Double(states.gates[g]) != want { r.state("\(tag): gate \(g) \(states.gates[g]) ≠ \(want)") }
        }
        var crossed: Bool = false
        for s in 0..<states.shards.count {
            let isCrossed: Bool = s < snapshot.shards.count && snapshot.shards[s].crossed
            if isCrossed { crossed = true }
            let want: Double = isCrossed ? 1 : 0
            if Double(states.shards[s]) != want { r.state("\(tag): shard \(s) \(states.shards[s]) ≠ \(want)") }
        }
        let solved: Bool = snapshot.judgement == "solved"
        if states.solved != solved { r.state("\(tag): solved \(states.solved), judgement \(snapshot.judgement)") }
        if states.palette != palette || states.palette.name != entry.palette {
            r.state("\(tag): palette \(states.palette.name) for \(entry.palette)")
        }
        if states.variety.shimmer != variety.shimmer || states.variety.bloom != variety.bloom
            || states.variety.ripple != variety.ripple {
            r.state("\(tag): the variety is not the entry's")
        }
        if isTarget {
            if idleGate || misplaced || stray || crossed || !solved || !states.solved {
                r.state("\(tag): the target is not shown solved (idle \(idleGate), misplaced \(misplaced), "
                        + "stray \(stray), crossed \(crossed))")
            }
        } else {
            if misplaced { r.misplacedStarts += 1 }
            if stray { r.strayStarts += 1 }
            if crossed { r.crossedStarts += 1 }
            if !solved { r.unsolvedStarts += 1 }
        }
    }

    // MARK: Constants

    @Test func codeScalesLimitsAndShapeCountsAreTheAgreedValues() {
        #expect(States.maxBeads == 12)
        #expect(States.maxGates == 12)
        #expect(States.maxShards == 24)
        #expect(States.maxBeads < Self.rimScale, "every bead code c + 1 fits scale 16")
        #expect(States.maxGates < Self.gateScale, "every gate code g + 1 fits scale 16")
        #expect(States.maxShards < Self.shardScale, "every shard code s + 1 fits scale 32")
        #expect(Level.gateRange.upperBound == States.maxGates)
        #expect(Level.maxShards == States.maxShards)
        for scale in [8, 16, 32] {
            for code in 0..<scale {
                #expect(VertexCode.code(uvx: VertexCode.value(code: code, scale: scale), scale: scale) == code)
            }
        }
        #expect(PartClass.allCases.count == 12)
        #expect(Self.shapeCounts.count == 4, "every reference shape builds")
        for row in 0..<Self.shapeCounts.count {
            let counts: ShapeCounts = Self.shapeCounts[row]
            #expect(counts.tube == Self.measuredTubes[row], "row \(row): tube")
            #expect(counts.sphere == Self.measuredSpheres[row], "row \(row): sphere")
            #expect(counts.capsule == Self.measuredCapsules[row], "row \(row): capsule")
            #expect(counts.box == Self.measuredBoxes[row], "row \(row): lock box")
            #expect(counts.cube == Self.measuredBoxes[row], "row \(row): mark cube")
        }
        let detail: PolarSceneDetail = PolarSceneDetail.table[0]
        let shard: Level.Shard = Level.Shard(sector: 0, lo: 64, hi: 70)
        #expect(Self.bandCount(shard, detail: detail) == Self.measuredBands[0], "row 0: shard band")
    }

    @Test func palettesHaveTheirNamesAndMoonglassIsTheDefault() {
        #expect(Palette.allCases.count == Self.paletteNames.count)
        for palette in Palette.allCases {
            #expect(palette.name == Self.paletteNames[palette.rawValue])
            #expect(Palette(name: palette.name) == palette)
        }
        #expect(Palette(name: "unknown") == .moonglass)
        #expect(Palette(name: "") == .moonglass)
    }

    @Test func varietyRangesAreTheCurriculumRanges() throws {
        let neutral: Variety = Variety.neutral
        #expect(neutral.shimmer == 1 && neutral.bloom == 1 && neutral.ripple == 1)
        #expect(Self.varietyRefusal(shimmer: 0.6, bloom: 0.8, ripple: 0.85) == nil, "the lower corner is accepted")
        #expect(Self.varietyRefusal(shimmer: 1.0, bloom: 1.2, ripple: 1.15) == nil, "the upper corner is accepted")
        let low: LookError? = Self.varietyRefusal(shimmer: 0.5, bloom: 1, ripple: 1)
        #expect(Self.isRange(low, containing: "shimmer", value: 0.5), "shimmer 0.5: \(String(describing: low))")
        let ripple: LookError? = Self.varietyRefusal(shimmer: 1, bloom: 1, ripple: 1.2)
        #expect(Self.isRange(ripple, containing: "ripple", value: 1.2), "ripple 1.2: \(String(describing: ripple))")
        let nan: LookError? = Self.varietyRefusal(shimmer: 1, bloom: .nan, ripple: 1)
        var nanBloom: Bool = false
        if case .range(let field, let value)? = nan { nanBloom = field.contains("bloom") && value.isNaN }
        #expect(nanBloom, "NaN bloom: \(String(describing: nan))")
        #expect(low?.reasonCode == Self.reasonCode)
        let curriculum: PolarCurriculum = try Self.catalog()
        var refused: [String] = []
        for entry in curriculum.entries {
            do throws(LookError) {
                _ = try Self.variety(of: entry)
            } catch {
                refused.append(entry.level.id)
            }
        }
        #expect(refused.isEmpty, "every curriculum variety is accepted: \(refused)")
    }

    // MARK: T-R03G0905-004 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let normals: [SIMD3<Double>] = [zero, unit, zero]
        let viewers: [SIMD3<Double>] = [unit, zero, zero]
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            for partClass in Self.litClasses {
                for k in 0..<normals.count {
                    let c: SIMD3<Double> = Self.color(partClass, normal: normals[k], toViewer: viewers[k], look: look,
                                                      palette: .ember, rho: 0.7, solved: true, position: 0.3,
                                                      variety: .neutral, beat: 77)
                    let l: SIMD3<Double> = Self.linear(partClass, normal: normals[k], toViewer: viewers[k],
                                                       look: look, palette: .ember, rho: 0.7, solved: true,
                                                       position: 0.3, variety: .neutral, beat: 77)
                    #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass) case \(k): \(c)")
                    #expect(LightPlane.isFinite(l), "tier \(tier) \(partClass) linear case \(k): \(l)")
                }
            }
        }
    }

    @Test func cappedClassesStayAtOrBelowTheirCapsOverTheGrid() throws {
        let n: Int = Self.gridSize
        let samples: [CappedSample] = Self.cappedSamples
        let palettes: [Palette] = Palette.allCases
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var highest: [Double] = Array(repeating: -1, count: samples.count)
            var outOfRange: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let rho: Double = Double((i * 7 + j * 13) % n) / Double(n - 1)
                    let beat: Int = (i * 31 + j * 17) % look.beatPeriod
                    let position: Double = Double((i * 5 + j * 11) % n) / Double(n)
                    let palette: Palette = palettes[(i + j) % palettes.count]
                    for s in 0..<samples.count {
                        let sample: CappedSample = samples[s]
                        let c: SIMD3<Double> = Self.linear(sample.partClass, normal: normal, toViewer: viewer,
                                                           look: look, palette: palette, rho: rho, solved: false,
                                                           position: position, variety: .neutral, beat: beat)
                        highest[s] = max(highest[s], Self.luminance(c))
                    }
                    guard (i + j) % 4 == 0 else { continue }
                    for partClass in Self.litClasses {
                        for solved in [false, true] {
                            let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                              palette: palette, rho: rho, solved: solved,
                                                              position: position, variety: .neutral, beat: beat)
                            if !LightPlane.inUnitRange(c) { outOfRange += 1 }
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every sampled encoded output lies in 0 … 1")
            for s in 0..<samples.count {
                let sample: CappedSample = samples[s]
                #expect(highest[s] >= 0, "tier \(tier) \(sample.label): measured")
                #expect(highest[s] <= sample.cap + 1e-9,
                        "tier \(tier) \(sample.label): linear luminance \(highest[s]) ≤ cap \(sample.cap)")
                #expect(highest[s] < Self.glowSoftStart, "tier \(tier) \(sample.label): below the glow's soft start")
            }
            if let glow = look.glow {
                #expect(glow.softStart > Self.warnCap, "tier \(tier): soft start above every non-emissive cap")
            }
        }
    }

    @Test func solvedRimBeadsAndGatesCrossTheThresholdAndTheOpenRimStaysBelow() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        let strongest: Variety = try Self.makeVariety(shimmer: 1.0, bloom: 1.2, ripple: 0.85)
        var lowestSolved: Double = Double.infinity
        var lowestHeld: Double = Double.infinity
        var lowestGate: Double = Double.infinity
        var highestOpen: Double = 0
        var highestGain: Double = 0
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            let one: Double = Self.shimmer(position: 0, look: look, variety: .neutral, beat: 0)
            #expect(one == 1, "tier \(tier): shimmer 1 at position 0, beat 0")
            let held: Double = Self.luminance(Self.linear(.beadHeld, normal: viewer, toViewer: viewer, look: look))
            let gate: Double = Self.luminance(Self.linear(.gateHeld, normal: viewer, toViewer: viewer, look: look))
            #expect(held > Self.glowThreshold, "tier \(tier): held bead \(held) > 0.55 face-on")
            #expect(gate > Self.glowThreshold, "tier \(tier): holding gate \(gate) > 0.55 face-on")
            lowestHeld = min(lowestHeld, held)
            lowestGate = min(lowestGate, gate)
            for warn in [PartClass.beadStray, PartClass.shardCrossed] {
                let c: SIMD3<Double> = Self.linear(warn, normal: viewer, toViewer: viewer, look: look)
                #expect(c.x > c.y && c.x > c.z, "tier \(tier) \(warn): red-dominant \(c)")
            }
            let top: Double = 1 + Self.waveAmplitude(look, strongest) + look.rhythmAmplitude
            for palette in Palette.allCases {
                for rho in [0.5, 0.75, 1.0] {
                    let y: Double = Self.luminance(Self.linear(.rim, normal: viewer, toViewer: viewer, look: look,
                                                               palette: palette, rho: rho, solved: true))
                    #expect(y > Self.glowThreshold, "tier \(tier) \(palette) ρ \(rho): solved rim \(y) > 0.55")
                    lowestSolved = min(lowestSolved, y)
                }
                var open: Double = 0
                for k in 0..<Self.gridSize {
                    let rho: Double = Double(k) / Double(Self.gridSize - 1)
                    for beat in stride(from: 0, to: look.beatPeriod, by: 12) {
                        for q in 0..<16 {
                            let position: Double = Double(q) / 16
                            let c: SIMD3<Double> = Self.linear(.rim, normal: viewer, toViewer: viewer, look: look,
                                                               palette: palette, rho: rho, solved: false,
                                                               position: position, variety: strongest, beat: beat)
                            open = max(open, Self.luminance(c))
                            if k == 0 {
                                let g: Double = Self.shimmer(position: position, look: look, variety: strongest,
                                                             beat: beat)
                                highestGain = max(highestGain, g)
                                #expect(g <= top + 1e-12, "tier \(tier): shimmer \(g) ≤ \(top)")
                            }
                        }
                    }
                }
                #expect(open < Self.glowThreshold, "tier \(tier) \(palette): unsolved rim peak \(open) < 0.55")
                highestOpen = max(highestOpen, open)
            }
        }
        print("PROBE glow-floor solved-rim=\(lowestSolved) held=\(lowestHeld) gate=\(lowestGate) "
              + "open-peak=\(highestOpen) shimmer-peak=\(highestGain)")
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.litClasses {
                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                  palette: .nacre, rho: 0.3)
                let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           palette: .nacre, rho: 0.3))
                #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                #expect(y > 0, "tier \(tier) \(partClass): the ambient term remains (\(y))")
            }
        }
    }

    @Test func rimIsTheFormulaAndMonotoneInRho() throws {
        var worst: Double = 0
        var checked: Int = 0
        var falling: [String] = []
        let varieties: [Variety] = try Self.cornerVarieties()
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            for k in 0...64 {
                let rho: Double = Double(k) / 64
                for solved in [false, true] {
                    let want: Double = (look.rimBase + look.rimSpan * rho) * (solved ? look.solvedGain : 1)
                    #expect(abs(look.rimGain(rho: rho, solved: solved) - want) <= Self.twinTolerance)
                }
                let film: Double = look.filmMin + (look.filmMax - look.filmMin) * rho
                #expect(abs(look.filmThickness(rho: rho) - film) <= Self.tolerance)
            }
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
            for i in stride(from: 0, to: Self.gridSize, by: 9) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for palette in Palette.allCases {
                    for solved in [false, true] {
                        for beat in [0, 120, 300] {
                            let variety: Variety = varieties[(i + beat) % varieties.count]
                            let position: Double = Double(i) / Double(Self.gridSize)
                            var previous: Double = -Double.infinity
                            var first: Double = 0
                            var last: Double = 0
                            for k in 0...64 {
                                let rho: Double = Double(k) / 64
                                let got: SIMD3<Double> = Self.linear(.rim, normal: normal, toViewer: viewer,
                                                                     look: look, palette: palette, rho: rho,
                                                                     solved: solved, position: position,
                                                                     variety: variety, beat: beat)
                                let want: SIMD3<Double> = Self.rimFormula(normal: normal, toViewer: viewer,
                                                                          look: look, palette: palette, rho: rho,
                                                                          solved: solved, position: position,
                                                                          variety: variety, beat: beat)
                                worst = max(worst, Self.difference(got, want))
                                let y: Double = Self.luminance(got)
                                if y < previous - 1e-15 { falling.append("tier \(tier) i \(i) beat \(beat) ρ \(rho)") }
                                if k == 0 { first = y }
                                last = y
                                previous = y
                                checked += 1
                            }
                            #expect(last > first, "tier \(tier) i \(i) \(palette): the far rim outshines the near")
                        }
                    }
                }
            }
        }
        print("PROBE rim-formula worst=\(worst) checked=\(checked)")
        #expect(checked > 0)
        #expect(worst <= Self.twinTolerance, "the rim is rimColour · (albedo · lit + rimGain · shimmer) + spec")
        #expect(falling.isEmpty, "the rim is monotone in ρ: \(falling)")
    }

    @Test func diskWithoutFilmIsTheGlassFormulaWithoutTheFilm() throws {
        let tierThree: WaveglassLook = try Self.look(3)
        #expect(tierThree.filmShare == 0, "tier 3 has no film")
        var fields: LookFields = try Self.standardFields()
        fields.filmShare = 0
        let noFilm: WaveglassLook = try Self.makeLook(fields)
        var worst: Double = 0
        var rhoSpread: Double = 0
        for look in [tierThree, noFilm] {
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for i in stride(from: 0, to: Self.gridSize, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: Self.gridSize, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let rhoZero: SIMD3<Double> = Self.linear(.disk, normal: normal, toViewer: viewer, look: look)
                    for k in 0...4 {
                        let rho: Double = Double(k) / 4
                        let got: SIMD3<Double> = Self.linear(.disk, normal: normal, toViewer: viewer, look: look,
                                                             rho: rho)
                        let want: SIMD3<Double> = Self.diskWithoutFilm(normal: normal, toViewer: viewer, look: look,
                                                                       rho: rho)
                        worst = max(worst, Self.difference(got, want))
                        rhoSpread = max(rhoSpread, Self.difference(got, rhoZero))
                    }
                }
            }
        }
        print("PROBE disk-no-film worst=\(worst) rho-spread=\(rhoSpread)")
        #expect(worst <= Self.twinTolerance, "at filmShare 0 the disk is the formula without the film (\(worst))")
        #expect(rhoSpread <= Self.twinTolerance, "without the film every ρ looks the same (\(rhoSpread))")
    }

    @Test func theFilmsAtThreeRadiiDifferPairwise() throws {
        let rhos: [Double] = [0, 0.5, 1]
        for tier in 0...2 {
            let look: WaveglassLook = try Self.look(tier)
            #expect(look.filmShare > 0)
            var films: [SIMD3<Double>] = []
            for rho in rhos {
                films.append(GlassShading.film(cosTheta: 0.8, thicknessNm: look.filmThickness(rho: rho),
                                               filmIndex: look.filmIndex, strength: 1) * look.filmShare)
            }
            let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
            var disks: [SIMD3<Double>] = []
            for rho in rhos {
                disks.append(Self.linear(.disk, normal: viewer, toViewer: viewer, look: look, rho: rho))
            }
            var leastFilm: Double = Double.infinity
            var leastDisk: Double = Double.infinity
            for a in 0..<rhos.count {
                for b in (a + 1)..<rhos.count {
                    leastFilm = min(leastFilm, Self.distance(films[a], films[b]))
                    leastDisk = min(leastDisk, Self.distance(disks[a], disks[b]))
                }
            }
            print("PROBE disk-films tier=\(tier) film-least=\(leastFilm) disk-least=\(leastDisk)")
            #expect(leastFilm >= 0.05, "tier \(tier): the films differ pairwise by ≥ 0.05 (\(leastFilm))")
            #expect(leastDisk > 1e-6, "tier \(tier): the disk shows ρ face-on (\(leastDisk))")
        }
    }

    @Test func backdropIsTheSharedGradientBrightestAtTheCentre() throws {
        var qs: [Double] = [-0.5, Double.nan, Double.infinity, 3]
        for k in 0...60 { qs.append(Double(k) / 40) }
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            #expect(look.backdrops.count == Palette.allCases.count)
            for palette in Palette.allCases {
                let gradient: RadialGradient = look.backdrop(palette)
                #expect(gradient == look.backdrops[palette.rawValue])
                #expect(gradient.inner == Self.backdropInners[palette.rawValue], "tier \(tier) \(palette): inner")
                #expect(gradient.outer == Self.backdropOuter, "tier \(tier) \(palette): outer")
                #expect(gradient.radius == Self.backdropRadius)
                #expect(gradient.falloff == Self.backdropFalloff)
                let centre: Double = Self.luminance(gradient.color(at: 0))
                for q in qs {
                    let linear: SIMD3<Double> = gradient.color(at: q)
                    let y: Double = Self.luminance(linear)
                    #expect(y < 0.05, "tier \(tier) \(palette) q \(q): luminance \(y)")
                    #expect(max(linear.x, linear.y, linear.z) <= 0.05, "tier \(tier) \(palette) q \(q): channels")
                    #expect(y <= centre + 1e-15, "tier \(tier) \(palette) q \(q): brightest at the centre")
                    let got: SIMD3<Double> = WaveglassShading.backdrop(q: q, look: look, palette: palette)
                    #expect(got == LitShading.encode(linear), "tier \(tier) \(palette) q \(q): the shared gradient")
                    #expect(WaveglassShading.backdropLinear(q: q, look: look, palette: palette) == linear)
                }
                #expect(Self.luminance(gradient.color(at: 1)) < centre, "tier \(tier) \(palette): darker outside")
            }
        }
    }

    // MARK: T-R03G0905-008 — radii, ρ and part codes

    @Test func radiiRhoAndCodesFollowTheCoreOverTheCurriculum() {
        let s: SceneSweep = Self.sweep
        print("PROBE codes scenes=\(s.scenes) vertices=\(s.vertices)")
        print("PROBE rho spokes=\(s.spokes) between=\(s.between) extra-rows=\(s.extraRows)")
        #expect(s.loadError == nil, "curriculum: \(s.loadError ?? "")")
        #expect(s.scenes == 200, "100 levels × start and target")
        #expect(s.extraRows == 30, "5 still levels × 2 settings × rows 1 … 3")
        #expect(s.vertices > 0)
        #expect(s.spokes == 230 * 24, "24 spokes of every checked scene")
        #expect(s.between == 230 * 72, "three fractions between every pair of spokes")
        #expect(s.codeProblemCount == 0, "\(s.codeProblemCount) problems: \(s.codeProblems)")
    }

    @Test func partsWithAVertexRemovedAreRefused() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
        var chosen: Entry? = nil
        for entry in curriculum.entries where entry.index >= 80 && !entry.level.shards.isEmpty {
            chosen = entry
            break
        }
        if chosen == nil {
            for entry in curriculum.entries where !entry.level.shards.isEmpty {
                chosen = entry
                break
            }
        }
        let entry: Entry = try #require(chosen, "a level with a shard")
        let level: Level = entry.level
        let snapshot: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: 0)
        var tested: [PolarPartKind] = []
        for i in 0..<snapshot.parts.count {
            let part: Part = snapshot.parts[i]
            guard part.kind != .frame, part.kind != .disk, !tested.contains(part.kind) else { continue }
            tested.append(part.kind)
            let broken: Part = Part(kind: part.kind, index: part.index, role: part.role,
                                    mesh: Self.droppingLastVertex(part.mesh))
            var refusedName: String? = nil
            do throws(LookError) {
                _ = try WaveglassPartCodes.coded(broken, snapshot: snapshot, level: level)
            } catch {
                if case .codes(let name) = error { refusedName = name }
                #expect(error.reasonCode == Self.reasonCode)
            }
            let name: String = try #require(refusedName, "\(part.kind.rawValue) \(part.index): refused as .codes")
            #expect(name.contains(part.kind.rawValue), "the refusal names the part: \(name)")
            let changed: Snapshot = Self.replacing(snapshot, part: i, with: broken)
            let coded: (parts: [Part], reason: String?) = WaveglassPartCodes.codedParts(changed, level: level)
            let reason: String = try #require(coded.reason, "\(part.kind.rawValue): codedParts reports a reason")
            #expect(reason.contains(part.kind.rawValue), "the reason names the part: \(reason)")
            try #require(coded.parts.count == snapshot.parts.count)
            let kept: Mesh = coded.parts[i].mesh
            #expect(kept.positions == broken.mesh.positions, "\(part.kind.rawValue): the mesh is kept")
            var nonZero: Int = 0
            for uv in kept.uvs where uv.x != 0 { nonZero += 1 }
            #expect(nonZero == 0, "\(part.kind.rawValue): an uncoded part keeps uv.x 0")
            for k in 0..<snapshot.parts.count where k != i {
                let other: Part = snapshot.parts[k]
                guard other.kind != .frame, other.kind != .disk else {
                    #expect(coded.parts[k].mesh == other.mesh, "part \(k) is unchanged")
                    continue
                }
                let mesh: Mesh? = try WaveglassPartCodes.coded(other, snapshot: snapshot, level: level)
                #expect(mesh == coded.parts[k].mesh, "part \(k) is coded as before")
            }
        }
        #expect(tested.count == 4, "rim, lens, gates and shards were refused: \(tested)")
    }

    @Test func shimmerIsTheSharedTravellingWave() throws {
        var worst: Double = 0
        let varieties: [Variety] = try Self.cornerVarieties()
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            for variety in varieties {
                for beat in stride(from: -7, to: look.beatPeriod + 7, by: 7) {
                    for k in 0...24 {
                        let position: Double = Double(k) / 24
                        let got: Double = Self.shimmer(position: position, look: look, variety: variety, beat: beat)
                        let want: Double = Self.sharedShimmer(position: position, look: look, variety: variety,
                                                              beat: beat)
                        worst = max(worst, abs(got - want))
                    }
                }
            }
        }
        #expect(worst <= Self.twinTolerance, "the twin's shimmer is the shared travelling wave (\(worst))")
    }

    @Test func shimmerCrestMovesCounterClockwise() throws {
        let look: WaveglassLook = try Self.look(0)
        var varieties: [Variety] = [Variety.neutral]
        varieties.append(try Self.makeVariety(shimmer: 0.6, bloom: 1, ripple: 1.15))
        // A fine grid of positions θ ÷ 2π: 40,000 per turn sample one wavelength window [L, 2 · L).
        let rows: Int = 40_000
        let step: Double = 1 / Double(rows)
        var shifts: [Double] = []
        for variety in varieties {
            let length: Double = Self.waveLength(look, variety)
            let start: Int = Int((length * Double(rows)).rounded(.up))
            let end: Int = Int((2 * length * Double(rows)).rounded(.down))
            for beat in [0, 1, 100, 239, 478] {
                var crests: [Double] = []
                for b in [beat, beat + 1] {
                    var best: Double = -Double.infinity
                    var at: Double = 0
                    for k in start..<end {
                        let position: Double = Double(k) * step
                        let g: Double = Self.shimmer(position: position, look: look, variety: variety, beat: b)
                        if g > best {
                            best = g
                            at = position
                        }
                    }
                    crests.append(at)
                }
                var shift: Double = crests[1] - crests[0]
                if shift < -length / 2 { shift += length }
                if shift > length / 2 { shift -= length }
                shifts.append(shift)
                let expected: Double = length / Double(look.beatPeriod)
                #expect(shift > 0, "beat \(beat) → \(beat + 1): the crest moves counter-clockwise (\(shift))")
                #expect(abs(shift - expected) <= 3 * step, "beat \(beat): crest step \(shift) ≈ L ÷ P \(expected)")
            }
        }
        print("PROBE shimmer-crest shifts=\(shifts) expected=\(look.shimmerLength / Double(look.beatPeriod))")
    }

    // MARK: T-R03G0905-010 — states

    @Test func statesFollowTheRecordsOverTheCurriculum() {
        let s: SceneSweep = Self.sweep
        print("PROBE states scenes=\(s.scenes) misplaced=\(s.misplacedStarts) stray=\(s.strayStarts) "
              + "crossed=\(s.crossedStarts)")
        #expect(s.loadError == nil, "curriculum: \(s.loadError ?? "")")
        #expect(s.scenes == 200)
        #expect(s.stateProblemCount == 0, "\(s.stateProblemCount) problems: \(s.stateProblems)")
        #expect(s.unsolvedStarts > 0, "the starts are not solved")
    }

    @Test func partClassesFollowTheStates() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
        var checked: Int = 0
        for index in Self.stillIndices where index < curriculum.entries.count {
            let entry: Entry = curriculum.entries[index]
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let snapshot: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
                let states: States = States(snapshot: snapshot, level: level, palette: Palette(name: entry.palette),
                                            variety: try Self.variety(of: entry))
                #expect(WaveglassShading.partClass(kind: .frame, code: 0, states: states) == .metal)
                #expect(WaveglassShading.partClass(kind: .disk, code: 0, states: states) == .disk)
                #expect(WaveglassShading.partClass(kind: .rim, code: 0, states: states) == .rim, "code 0: the tube")
                #expect(WaveglassShading.partClass(kind: .lens, code: 1, states: states) == .pointer)
                let pastBeads: Int = States.maxBeads + 1
                #expect(WaveglassShading.partClass(kind: .rim, code: pastBeads, states: states) == .metal)
                #expect(WaveglassShading.partClass(kind: .gates, code: 0, states: states) == .metal)
                #expect(WaveglassShading.partClass(kind: .gates, code: States.maxGates + 1, states: states) == .metal)
                #expect(WaveglassShading.partClass(kind: .shards, code: 0, states: states) == .metal)
                let pastShards: Int = States.maxShards + 1
                #expect(WaveglassShading.partClass(kind: .shards, code: pastShards, states: states) == .metal)
                for c in 0..<min(snapshot.rim.crests.count, States.maxBeads) {
                    let state: Double = Double(states.beads[c])
                    let want: PartClass = state == 0 ? .beadHeld : (state == 1 ? .beadMisplaced : .beadStray)
                    #expect(WaveglassShading.partClass(kind: .rim, code: c + 1, states: states) == want, "bead \(c)")
                }
                for g in 0..<snapshot.gates.count {
                    let want: PartClass = snapshot.gates[g].holds ? .gateHeld : .metal
                    #expect(WaveglassShading.partClass(kind: .gates, code: g + 1, states: states) == want, "gate \(g)")
                }
                for s in 0..<snapshot.shards.count {
                    let want: PartClass = snapshot.shards[s].crossed ? .shardCrossed : .shardFrost
                    #expect(WaveglassShading.partClass(kind: .shards, code: s + 1, states: states) == want,
                            "shard \(s)")
                }
                checked += 1
            }
        }
        #expect(checked == 10, "five still levels at start and target")
    }

    // MARK: T-R03G0905-012 — glow and shimmer

    @Test func glowGraphsValidateOnEveryGlowingTierAndBloom() throws {
        let widths: [Int] = [1_290, 2_048]
        let heights: [Int] = [2_796, 2_732]
        let blooms: [Double] = [0.8, 1.0, 1.2]
        for tier in 0...2 {
            for bloom in blooms {
                let variety: Variety = try Self.makeVariety(shimmer: 1, bloom: bloom, ripple: 1)
                let graph: EffectGraphDescription = try #require(
                    WaveglassLookTable.standard.glowGraph(tier: tier, reduceFlashing: false, variety: variety))
                let reduced: EffectGraphDescription = try #require(
                    WaveglassLookTable.standard.glowGraph(tier: tier, reduceFlashing: true, variety: variety))
                for k in 0..<widths.count {
                    _ = try EffectGraphValidator.validate(graph, width: widths[k], height: heights[k],
                                                          quotaBytes: EffectGraphValidator.defaultQuota)
                    _ = try EffectGraphValidator.validate(reduced, width: widths[k], height: heights[k],
                                                          quotaBytes: EffectGraphValidator.defaultQuota)
                }
                #expect(graph.passes.count == 1, "tier \(tier): one pass")
                let pass: EffectPassDescription = try #require(graph.passes.first)
                #expect(pass.type == "emissive")
                #expect(pass.id == GlowSetting.passID)
                #expect(pass.output == GlowSetting.output)
                #expect(graph.output == pass.output)
                #expect(pass.params["threshold"] == [Self.glowThreshold])
                #expect(pass.params["knee"] == [0.5])
                let intensity: Double = try #require(pass.params["intensity"]?.first)
                let want: Double = min(Self.glowIntensities[tier] * bloom, GlowSetting.intensityCap)
                #expect(abs(intensity - want) <= Self.twinTolerance, "tier \(tier) bloom \(bloom): \(intensity)")
                #expect(intensity <= GlowSetting.intensityCap)
                #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
                #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
            }
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            for bloom in [0.8, 1.2] {
                let variety: Variety = try Self.makeVariety(shimmer: 1, bloom: bloom, ripple: 1)
                let graph: EffectGraphDescription = try #require(
                    WaveglassLookTable.standard.glowGraph(tier: tier, reduceFlashing: false, variety: variety))
                let reduced: EffectGraphDescription = try #require(
                    WaveglassLookTable.standard.glowGraph(tier: tier, reduceFlashing: true, variety: variety))
                let glow: EffectPassDescription = try #require(reduced.passes.first)
                #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
                let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
                let half: Double = try #require(glow.params["intensity"]?.first)
                #expect(half == full * 0.5, "tier \(tier) bloom \(bloom): Reduce Flashing halves the intensity")
                let limit: EffectPassDescription = try #require(reduced.passes.last)
                #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
                #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
                #expect(limit.id == GlowSetting.flashLimitPassID)
                #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
                #expect(reduced.output == GlowSetting.flashLimitOutput)
            }
        }
    }

    @Test func tierThreeHasNoGlowNoFilmAndNoTravellingShimmer() throws {
        let look: WaveglassLook = try Self.look(3)
        let strongest: Variety = try Self.makeVariety(shimmer: 1.0, bloom: 1.2, ripple: 1.15)
        #expect(look.glow == nil)
        #expect(look.filmShare == 0, "tier 3: no film")
        #expect(look.shimmerAmplitude == 0, "tier 3: no travelling shimmer")
        #expect(WaveglassLookTable.standard.glowGraph(tier: 3, reduceFlashing: false, variety: strongest) == nil)
        #expect(WaveglassLookTable.standard.glowGraph(tier: 3, reduceFlashing: true, variety: strongest) == nil)
        var alongRim: Double = 0
        var outside: Int = 0
        for beat in 0..<look.beatPeriod {
            let first: Double = Self.shimmer(position: 0, look: look, variety: strongest, beat: beat)
            for k in 1...24 {
                let g: Double = Self.shimmer(position: Double(k) / 24, look: look, variety: strongest, beat: beat)
                alongRim = max(alongRim, abs(g - first))
            }
            if abs(first - 1) > look.rhythmAmplitude + 1e-12 { outside += 1 }
        }
        #expect(alongRim <= 1e-12, "tier 3: the gain does not depend on the angle (\(alongRim))")
        #expect(outside == 0, "tier 3: the gain stays within 1 ± rhythm")
    }

    @Test func shimmerAndRimChangePerFrameByAtMostTheSharedStep() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        let varieties: [Variety] = try Self.cornerVarieties()
        var worstTwin: Double = 0
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            #expect(look.beatPeriod == 480)
            for variety in varieties {
                let bound: Double = Self.sharedBound(look, variety)
                let emission: Double = Self.luminance(look.rimColour(.nacre)) * look.rimGain(rho: 1, solved: true)
                for spoke in 0..<Level.spokes {
                    let position: Double = Double(spoke) / Double(Level.spokes)
                    var worstGain: Double = 0
                    var worst: Double = 0
                    var previous: Double = Self.luminance(Self.linear(.rim, normal: viewer, toViewer: viewer,
                                                                      look: look, palette: .nacre, rho: 1,
                                                                      solved: true, position: position,
                                                                      variety: variety, beat: 0))
                    for beat in 0..<look.beatPeriod {
                        let nextBeat: Int = (beat + 1) % look.beatPeriod
                        let a: Double = Self.shimmer(position: position, look: look, variety: variety, beat: beat)
                        let b: Double = Self.shimmer(position: position, look: look, variety: variety, beat: nextBeat)
                        worstGain = max(worstGain, abs(b - a))
                        let next: Double = Self.luminance(Self.linear(.rim, normal: viewer, toViewer: viewer,
                                                                      look: look, palette: .nacre, rho: 1,
                                                                      solved: true, position: position,
                                                                      variety: variety, beat: nextBeat))
                        worst = max(worst, abs(next - previous))
                        previous = next
                    }
                    worstTwin = max(worstTwin, worst)
                    #expect(worstGain <= bound + 1e-12, "tier \(tier) spoke \(spoke): step \(worstGain) ≤ \(bound)")
                    #expect(worst <= emission * bound + 1e-12,
                            "tier \(tier) spoke \(spoke): solved rim step \(worst) ≤ \(emission * bound)")
                }
            }
        }
        let tierZero: WaveglassLook = try Self.look(0)
        let step: Double = Self.sharedBound(tierZero, .neutral)
        print("PROBE shimmer-bound tier0-max-step=\(step) twin-worst=\(worstTwin)")
        #expect(step <= 0.0046, "2π · 0.35 ÷ 480 ≈ 0.0046 per frame")
    }

    @Test func crestOrderSurvivesEveryBeat() throws {
        let curriculum: PolarCurriculum = try Self.catalog()
        let look: WaveglassLook = try Self.look(0)
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        let spokes: Int = Level.spokes
        var pairs: Int = 0
        var reversed: Int = 0
        var unguarded: Int = 0
        var unguardedReversed: Int = 0
        var scenes: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let setting: PolarSetting = entry.target
            let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
            let solved: Bool = PolarWaveglassRim.judge(level, setting).canonicalText == "solved"
            let palette: Palette = Palette(name: entry.palette)
            let variety: Variety = try Self.variety(of: entry)
            let reach: Double = Double(Self.reachUnits(level))
            let a: Double = Self.waveAmplitude(look, variety)
            let length: Double = Self.waveLength(look, variety)
            // At one beat the rhythm is equal everywhere, so between positions Δ apart the shimmer changes the ratio
            // of two rim gains by at most 1 + 2a · sin(min(π Δ ÷ L, π ÷ 2)) ÷ (1 − a − r): two rim points whose
            // gains differ by more keep their order at every beat (Δ is the plain difference of θ ÷ 2π, so the
            // spoke-0 seam, where the wave's phase jumps unless L divides the turn, counts as almost a whole turn).
            for crest in readout.crests {
                let rhoCrest: Double = min(max(Double(readout.radii[crest]) / reach, 0), 1)
                let gainCrest: Double = look.rimGain(rho: rhoCrest, solved: solved)
                for neighbour in [(crest + spokes - 1) % spokes, (crest + 1) % spokes] {
                    let rhoNeighbour: Double = min(max(Double(readout.radii[neighbour]) / reach, 0), 1)
                    let gainNeighbour: Double = look.rimGain(rho: rhoNeighbour, solved: solved)
                    let delta: Double = abs(Double(crest - neighbour)) / Double(spokes)
                    let sine: Double = sin(min(Double.pi * delta / length, Double.pi / 2))
                    let swing: Double = 1 + 2 * a * sine / (1 - a - look.rhythmAmplitude)
                    let guarded: Bool = gainCrest > gainNeighbour * swing * (1 + 1e-9)
                    var flipped: Bool = false
                    for beat in 0..<look.beatPeriod {
                        let top: Double = Self.luminance(Self.linear(.rim, normal: viewer, toViewer: viewer,
                                                                     look: look, palette: palette, rho: rhoCrest,
                                                                     solved: solved,
                                                                     position: Double(crest) / Double(spokes),
                                                                     variety: variety, beat: beat))
                        let side: Double = Self.luminance(Self.linear(.rim, normal: viewer, toViewer: viewer,
                                                                      look: look, palette: palette,
                                                                      rho: rhoNeighbour, solved: solved,
                                                                      position: Double(neighbour) / Double(spokes),
                                                                      variety: variety, beat: beat))
                        if top <= side {
                            flipped = true
                            break
                        }
                    }
                    if guarded {
                        pairs += 1
                        if flipped {
                            reversed += 1
                            if reversed <= 10 {
                                Issue.record("\(level.id): crest \(crest) not above spoke \(neighbour) at some beat")
                            }
                        }
                    } else {
                        unguarded += 1
                        if flipped { unguardedReversed += 1 }
                    }
                }
            }
            scenes += 1
        }
        let seam: Double = Self.shimmer(position: 1 - 1e-12, look: look, variety: .neutral, beat: 0)
            - Self.shimmer(position: 0, look: look, variety: .neutral, beat: 0)
        print("PROBE crest-order scenes=\(scenes) pairs=\(pairs) reversed=\(reversed)")
        print("PROBE crest-order-unguarded pairs=\(unguarded) reversed=\(unguardedReversed) seam-jump=\(seam)")
        #expect(scenes == 100)
        #expect(pairs > 0)
        var worstSeam: Double = abs(seam)
        for variety in try Self.cornerVarieties() {
            for beat in [0, 7, 120, 333] {
                let jump: Double = Self.shimmer(position: 1 - 1e-12, look: look, variety: variety, beat: beat)
                    - Self.shimmer(position: 0, look: look, variety: variety, beat: beat)
                worstSeam = max(worstSeam, abs(jump))
            }
        }
        print("PROBE shimmer-seam worst=\(worstSeam)")
        #expect(worstSeam < 1e-6, "the shimmer closes on itself where θ wraps at spoke 0")
        #expect(reversed == 0, "no crest whose rim gain lies beyond the shimmer's swing loses to a neighbour")
    }

    // MARK: T-R03G0905-017 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = WaveglassLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == WaveglassLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        var allHex: Bool = true
        for character in digest where !hex.contains(character) { allHex = false }
        #expect(allHex, "lowercase hex")
        if Self.pinnedDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func encodingHasItsHeaderConstantsAndOneLinePerTier() {
        let table: WaveglassLookTable = WaveglassLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, shading constants and four tiers")
        #expect(table.encoded() == lines.joined())
        #expect(table.encoded().hasPrefix("pw-look 1\n"))
        #expect(!table.encoded().contains("\r"), "LF only")
        #expect(LookEncoding.digest(lines) == table.digest, "the digest is the shared encoding's digest of the lines")
        guard lines.count == 6 else { return }
        #expect(lines[0] == LookEncoding.line(["pw-look", "1"]))
        #expect(lines[1].hasSuffix("\n"))
        for tier in 0...3 {
            #expect(lines[tier + 2].hasPrefix("\(tier) "), "tier \(tier) line: \(lines[tier + 2])")
            #expect(lines[tier + 2].hasSuffix("\n"))
        }
    }

    @Test func standardTableHoldsTheSpecValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        #expect(WaveglassLookTable.standard.looks.count == 4)
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            #expect(look.tier == tier)
            #expect(Self.difference(look.light.keyLight, key) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.rimColours == Self.rimColours)
            for palette in Palette.allCases {
                #expect(look.rimColour(palette) == Self.rimColours[palette.rawValue], "tier \(tier) \(palette)")
            }
            #expect(look.rimBase == 0.12)
            #expect(look.rimSpan == 0.20)
            #expect(look.solvedGain == 3.5)
            #expect(look.beadCore == 1.05)
            #expect(look.gateCore == 0.55)
            #expect(look.warnTint == 0.8)
            #expect(look.filmMin == 250)
            #expect(look.filmMax == 520)
            #expect(look.filmIndex == 1.45)
            #expect(look.filmShare == Self.filmShares[tier])
            #expect(look.pointerCore == 0.05)
            #expect(look.shimmerLength == 0.30)
            #expect(look.shimmerAmplitude == Self.shimmerAmplitudes[tier])
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier])
            #expect(look.shimmerAmplitude + look.rhythmAmplitude <= 0.8)
            #expect(look.beatPeriod == 480)
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == Self.glowThreshold)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(glow.softStart > Self.warnCap)
                #expect(glow.intensity * 1.2 <= GlowSetting.intensityCap, "tier \(tier): bloom 1.2 stays ≤ 1.5")
            } else {
                #expect(look.glow == nil)
            }
        }
        let fields: LookFields = try Self.standardFields()
        #expect(Self.lookRefusal(fields) == nil, "the helper's tier-0 values are valid")
        let built: WaveglassLook = try Self.makeLook(fields)
        let tierZero: WaveglassLook = try Self.look(0)
        #expect(built == tierZero, "the helper's tier-0 values are the table's tier 0")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() throws {
        let standard: LookFields = try Self.standardFields()
        var refused: Int = 0
        // 0. Tier 4 (and −1) from the table and from the initialiser.
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "look(tier: 4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "look(tier: -1) is refused")
        var fields: LookFields = standard
        fields.tier = 4
        #expect(Self.lookRefusal(fields) == .tier(4))
        if tierFour == .tier(4) { refused += 1 }
        // 1. NaN key intensity: refused by the shared light, mapped by `WaveglassLook.light` to "light.keyIntensity".
        var sharedNaN: Bool = false
        do throws(LitShadingError) {
            _ = try Self.light(keyIntensity: .nan)
        } catch {
            if case .keyIntensity(let value) = error { sharedNaN = value.isNaN }
        }
        #expect(sharedNaN, "the shared light refuses NaN with .keyIntensity(NaN)")
        let lookNaN: LookError? = Self.lightRefusal(keyIntensity: .nan)
        var nanKey: Bool = false
        if case .range(field: "light.keyIntensity", value: let value)? = lookNaN { nanKey = value.isNaN }
        #expect(nanKey, "NaN key intensity: got \(String(describing: lookNaN))")
        #expect(lookNaN?.reasonCode == Self.reasonCode)
        if nanKey { refused += 1 }
        // 2. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared refusal mapped by `WaveglassLook.glow`.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6))
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 3. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the warning cap 0.25.
        fields = standard
        fields.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                      softStartAbove: 0)
        let softStart: LookError? = Self.lookRefusal(fields)
        #expect(softStart == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (init)")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.25) { refused += 1 }
        #expect(Self.glowRefusal(threshold: 0.5, knee: 0.5) == .range(field: "glow.softStart", value: 0.25),
                "soft start at the cap (WaveglassLook.glow)")
        // 4. Beat period 721 (and 59).
        fields = standard
        fields.beatPeriod = 721
        let beat: LookError? = Self.lookRefusal(fields)
        #expect(beat == .range(field: "beatPeriod", value: 721))
        #expect(beat?.reasonCode == Self.reasonCode)
        if beat == .range(field: "beatPeriod", value: 721) { refused += 1 }
        fields.beatPeriod = 59
        #expect(Self.lookRefusal(fields) == .range(field: "beatPeriod", value: 59))
        // 5. Solved gain 4.5.
        fields = standard
        fields.solvedGain = 4.5
        let solved: LookError? = Self.lookRefusal(fields)
        #expect(solved == .range(field: "solvedGain", value: 4.5))
        #expect(solved?.reasonCode == Self.reasonCode)
        if solved == .range(field: "solvedGain", value: 4.5) { refused += 1 }
        // 6. Pointer core 1.1.
        fields = standard
        fields.pointerCore = 1.1
        let pointer: LookError? = Self.lookRefusal(fields)
        #expect(pointer == .range(field: "pointerCore", value: 1.1))
        #expect(pointer?.reasonCode == Self.reasonCode)
        if pointer == .range(field: "pointerCore", value: 1.1) { refused += 1 }
        // 7. Shimmer 0.5 with rhythm 0.31: the rhythm's own range (0 … 0.3) is checked before the sum (research D9),
        // and within the ranges the sum reaches 0.8 at most, so the field refused is the rhythm.
        fields = standard
        fields.shimmerAmplitude = 0.5
        fields.rhythmAmplitude = 0.31
        let rhythm: LookError? = Self.lookRefusal(fields)
        #expect(rhythm == .range(field: "rhythmAmplitude", value: 0.31))
        #expect(rhythm?.reasonCode == Self.reasonCode)
        if rhythm == .range(field: "rhythmAmplitude", value: 0.31) { refused += 1 }
        fields.rhythmAmplitude = 0.3
        #expect(Self.lookRefusal(fields) == nil, "shimmer 0.5 with rhythm 0.3 sums to the limit 0.8")
        // 8. Backdrop channel 0.06 on moonglass (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        fields = standard
        fields.backdrops[0] = try Self.gradient(inner: SIMD3<Double>(0.06, 0.020, 0.034))
        let channel: LookError? = Self.lookRefusal(fields)
        #expect(channel == .range(field: "backdrop.moonglass.inner.r", value: 0.06))
        #expect(channel?.reasonCode == Self.reasonCode)
        if channel == .range(field: "backdrop.moonglass.inner.r", value: 0.06) { refused += 1 }
        // 9. Rim colour channel 1.2 (nacre's red).
        fields = standard
        fields.rimColours[2] = SIMD3<Double>(1.2, 0.85, 0.92)
        let colour: LookError? = Self.lookRefusal(fields)
        #expect(colour == .range(field: "rimColours", value: 1.2))
        #expect(colour?.reasonCode == Self.reasonCode)
        if colour == .range(field: "rimColours", value: 1.2) { refused += 1 }
        // 10. Film minimum 600 with maximum 500: both in 100 … 800, refused by the order min < max (the field named is
        // the look's choice, "filmMin" or "filmMax", with the value it found).
        fields = standard
        fields.filmMin = 600
        fields.filmMax = 500
        let film: LookError? = Self.lookRefusal(fields)
        let filmMinRefused: Bool = film == .range(field: "filmMin", value: 600)
        let filmExact: Bool = filmMinRefused || film == .range(field: "filmMax", value: 500)
        #expect(filmExact, "filmMin 600 with filmMax 500: got \(String(describing: film))")
        #expect(film?.reasonCode == Self.reasonCode)
        if filmExact { refused += 1 }
        // 11. Variety bloom 1.3, above the curriculum range 0.8 … 1.2.
        let bloom: LookError? = Self.varietyRefusal(shimmer: 1, bloom: 1.3, ripple: 1)
        let bloomExact: Bool = Self.isRange(bloom, containing: "bloom", value: 1.3)
        #expect(bloomExact, "variety bloom 1.3: got \(String(describing: bloom))")
        #expect(bloom?.reasonCode == Self.reasonCode)
        if bloomExact { refused += 1 }
        // A NaN in the look's own fields is refused as a range of that field.
        fields = standard
        fields.rimBase = .nan
        let nanBase: LookError? = Self.lookRefusal(fields)
        var isNaNBase: Bool = false
        if case .range(field: "rimBase", value: let value)? = nanBase { isNaNBase = value.isNaN }
        #expect(isNaNBase, "NaN rim base: got \(String(describing: nanBase))")
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: WaveglassLookTable = WaveglassLookTable.standard
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level, budget: 1.0 / 60.0)
            #expect(governor.levelCount == 4)
            #expect(governor.level == level)
            #expect(Self.tierRefusal(governor.level) == nil, "level \(level) is a tier")
        }
        var governor: FrameTimeGovernor = try table.governor(level: 0, budget: 1.0 / 60.0)
        var changedAt: [Int] = []
        for frame in 1...40 {
            let before: Int = governor.level
            let after: Int = governor.step(delta: 0.02)
            if after != before { changedAt.append(frame) }
            #expect(Self.tierRefusal(after) == nil, "level \(after) is a tier")
        }
        #expect(changedAt == [30], "a slow trace from tier 0 steps down once, at frame 30")
        #expect(governor.level == 1)
        var slow: FrameTimeGovernor = try table.governor(level: 3, budget: 1.0 / 60.0)
        for _ in 0..<200 { _ = slow.step(delta: 0.02) }
        #expect(slow.level == 3, "tier 3 is the floor")
        var refusedLevel: Bool = false
        do {
            _ = try table.governor(level: 4, budget: 1.0 / 60.0)
        } catch {
            refusedLevel = true
        }
        #expect(refusedLevel, "governor level 4 is refused")
    }

    // MARK: R03-G09-06 T-R03G0906-008 — the selection highlight

    /// Below this HSV saturation a role counts as grey (frosted, steel and frost lie below; gold, amber, cyan, the
    /// warning tint and every rim colour far above).
    static let greyRoleSaturation: Double = 0.10
    /// The largest HSV saturation of the light a grey role adds.
    static let greyAddedSaturation: Double = 0.25
    /// The smallest visible change of a highlighted class: luminance, or saturation for a white-fitted class.
    static let visibleRise: Double = 0.05
    /// The classes the highlighted parts draw (data-model.md §Highlight coverage: lens, rim, gates, shards); the disk
    /// is never highlighted (it is no control), so its raised cap would only uncover its film, never a role
    /// (implement amendment I1).
    static let highlightClasses: [PartClass] = [.metal, .lensGlass, .pointer, .rim, .beadHeld, .beadMisplaced,
                                                .beadStray, .gateHeld, .shardFrost, .shardCrossed]

    /// The HSV saturation (max − min) ÷ max of a colour, 0 for black.
    static func saturation(_ c: SIMD3<Double>) -> Double {
        let high: Double = max(c.x, c.y, c.z)
        guard high > 0 else { return 0 }
        return (high - min(c.x, c.y, c.z)) / high
    }

    /// The cap of a capped class, nil for the uncapped rim, held bead and holding gate (and the backdrop).
    static func cap(of partClass: PartClass) -> Double? {
        switch partClass {
        case .metal, .shardFrost: return WaveglassShading.metalCap
        case .disk: return WaveglassShading.glassCap
        case .lensGlass, .pointer: return WaveglassShading.lensCap
        case .beadMisplaced, .beadStray, .shardCrossed: return WaveglassShading.cap
        case .rim, .beadHeld, .gateHeld, .backdrop: return nil
        }
    }

    @Test func highlightZeroIsBitEqualToTheUnhighlightedPath() throws {
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.litClasses {
                for normal in [l, viewer, -l, Self.normalized(l + viewer)] {
                    for (rho, solved) in [(0.0, false), (0.7, true)] {
                        let plain: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                               look: look, rho: rho, solved: solved,
                                                               position: 0.3, beat: 7)
                        let encoded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                look: look, rho: rho, solved: solved,
                                                                position: 0.3, beat: 7)
                        for gain in [0.0, -1.0, Double.nan, -Double.infinity] {
                            let zero: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                  look: look, rho: rho, solved: solved,
                                                                  position: 0.3, beat: 7, highlight: gain)
                            #expect(plain == zero, "tier \(tier) \(partClass) gain \(gain)")
                            let zeroEncoded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                        look: look, rho: rho, solved: solved,
                                                                        position: 0.3, beat: 7, highlight: gain)
                            #expect(encoded == zeroEncoded, "tier \(tier) \(partClass) gain \(gain)")
                        }
                    }
                }
            }
        }
    }

    @Test func highlightBrightensEveryClassTowardsItsRoleUnderTheRaisedCap() throws {
        var minimumAdded: Double = Double.infinity
        var minimumSaturationRise: Double = Double.infinity
        var saturated: [String] = []
        for tier in 0...3 {
            let look: WaveglassLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.highlightClasses {
                for solved in [false, true] {
                    let plain: SIMD3<Double> = Self.linear(partClass, normal: -l, toViewer: viewer, look: look,
                                                           rho: 1, solved: solved)
                    let lit: SIMD3<Double> = Self.linear(partClass, normal: -l, toViewer: viewer, look: look,
                                                         rho: 1, solved: solved, highlight: 0.5)
                    let label: String = "tier \(tier) \(partClass) solved \(solved)"
                    let role: SIMD3<Double> = WaveglassShading.highlightRole(partClass, look: look)
                    if Self.cap(of: partClass) == nil && Self.luminance(plain + role * 0.5) >= 1 {
                        // White-fitted: the role at full saturation, visibly more saturated once encoded.
                        let peak: Double = max(role.x, role.y, role.z)
                        #expect(lit == role / peak, "\(label): the saturated role")
                        let plainEncoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer,
                                                                     look: look, rho: 1, solved: solved)
                        let litEncoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer,
                                                                   look: look, rho: 1, solved: solved,
                                                                   highlight: 0.5)
                        let rise: Double = Self.saturation(litEncoded) - Self.saturation(plainEncoded)
                        #expect(rise >= Self.visibleRise, "\(label): saturation rise \(rise)")
                        minimumSaturationRise = min(minimumSaturationRise, rise)
                        saturated.append("\(tier):\(partClass):\(solved)")
                        continue
                    }
                    #expect(Self.luminance(lit) > Self.luminance(plain), "\(label): brighter")
                    if Self.saturation(role) >= Self.greyRoleSaturation {
                        let addedHue: Double = HueReading.hue(lit - plain) ?? 0
                        let roleHue: Double = HueReading.hue(role) ?? 0
                        #expect(HueReading.distance(addedHue, roleHue) <= 15,
                                "\(label): the added light keeps the hue")
                    } else {
                        // A near-grey role (frosted, steel, frost) has no stable hue: the added light stays near grey.
                        #expect(Self.saturation(lit - plain) <= Self.greyAddedSaturation,
                                "\(label): the added light stays near grey (\(Self.saturation(lit - plain)))")
                    }
                    let addedLuminance: Double = Self.luminance(lit) - Self.luminance(plain)
                    if Self.luminance(role) >= 0.10 {
                        #expect(addedLuminance >= Self.visibleRise, "\(label): adds \(addedLuminance) ≥ 0.05")
                        minimumAdded = min(minimumAdded, addedLuminance)
                    }
                    if let classCap = Self.cap(of: partClass) {
                        let raised: Double = SelectionHighlight<Int>.raisedCap(classCap)
                        #expect(raised == max(classCap, SelectionHighlight<Int>.cap))
                        #expect(Self.luminance(lit) <= raised + 1e-12, "\(label): within the raised cap")
                    }
                    let encoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer, look: look,
                                                            rho: 1, solved: solved, highlight: 0.5)
                    #expect(LightPlane.inUnitRange(encoded), "\(label): \(encoded)")
                }
            }
        }
        print("PROBE waveglass-highlight-min-added \(minimumAdded) min-saturation-rise \(minimumSaturationRise) "
              + "saturated \(saturated)")
    }
}
