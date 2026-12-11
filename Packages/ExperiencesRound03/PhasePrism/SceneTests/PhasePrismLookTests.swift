// PhasePrismLookTests — feature R03-G08-05 T-R03G0805-004, 008, 010, 012 and 017 (agent B)
// (FR-R03G0805-001 … 006, 009, 010, 012; SC-R03G0805-003, 004, 006, 007; spec US1 … US5 and edge cases;
// data-model.md; research D1 … D6, D9; contracts/look.md; plan §Implementation decisions). Checked:
// - T-004, the CPU shading twin `PrismShading`: zero vectors give no NaN and encoded outputs in 0 … 1; over a 64 × 64
//   grid of normal and view angles in the key light's plane (0 … π each) and every tier, the linear luminance of metal
//   (frame, marks, hub, lock, dark cages) stays at or below `metalCap`, of the chamber glass (every dial) at or below
//   `glassCap`, and of the pointer, every source (beats 0, 120, 360), ringDim and cageLit at or below `cap` (0.25),
//   below the glow's soft start 0.275; sampled encoded outputs of every class lie in 0 … 1; a full ring and a solved
//   bead at t = 1 (shimmer gain 1) exceed the glow threshold 0.55 at a face-on normal while an unsolved bead at t = 1
//   stays below it at every beat and layer (the largest shimmer gain included); a part facing away from the key light
//   keeps its ambient term (> 0); the bead is monotone in t at a fixed normal, view and shimmer (US1 AC3) and
//   `beadGain` is (beadBase + beadSpan · √t) · (solved ? solvedGain : 1); at filmShare 0 the chamber equals the shared
//   glass formula without the film (and so the same for every dial); the four dial films differ pairwise by ≥ 0.05
//   (SC-007); the backdrop of every palette is the shared gradient encoded, brightest at the centre and below 0.05
//   linear luminance everywhere.
// - T-008, intensities and part codes over the 200 curriculum scenes (100 levels × start and target settings; detail
//   row 0 for all and rows 0 … 3 for pp-001, pp-021, pp-041, pp-061 and pp-081; one `PrismSceneCache` per level):
//   `PrismStateUniforms.intensities[p][f]` equals `PhasePrismCrystal.readout(level, setting, packet: p)
//   .numerator(layer:lane:) ÷ 4^layer` for every facet f = (layer − 1) · lanes + lane, 0 for dark facets, padding and
//   absent packets; `codedParts` reports no reason and keeps positions, normals, indices and uv.y; the frame is
//   unchanged; every light vertex decodes (scale 64) to f + 1 of a lit facet in R03-G08-04 order, one sphere run per
//   lit facet, and lies within the bead's radius of that facet's centre (cross-check); rings decode (scale 32) to
//   r + 1 per band, cages (scale 16) to t + 1 per four bars, chambers (scale 8) to body 0, arm marks 1, hub or lock 2,
//   pointer 3 and sources (scale 8) to emitter 0, harmonic marks 1, collar 2, with run lengths rebuilt here from the
//   shared shape builders at the snapshot's detail row; on the still levels `coded` agrees with `codedParts`; a light,
//   rings, cages, chamber or source mesh with one vertex removed throws `.codes(part:)` and `codedParts` then names it
//   and keeps its uv.x 0; the shimmer is the shared travelling wave at position layer ÷ layers and its crest moves from
//   row 1 towards row L between beats b and b + 1 (US2 AC2) (`PROBE codes`, `PROBE shimmer-crest`).
// - T-010, states over the same 200 scenes: rings equal the records' `full`, cages their `lit`, dials the setting's
//   phases, `solved` the judgement "solved", the palette `PrismPalette(name: entry.palette)`, padding 0 up to 24, 12
//   and 24; every target fills every ring, lights no cage and is solved; every unsolved start shows a dim ring or a lit
//   cage; the starts with a dim ring and with a lit cage are counted (`PROBE states`); the part classes follow the
//   states (`PrismShading.partClass`).
// - T-012: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce
//   Flashing halves the intensity and appends the flash limit; tier 3 has no graph, no film and no travelling shimmer;
//   over one beat period (480) the shimmer changes per frame by at most `TravellingWave.maxStep` at a fixed layer and a
//   solved full bead by at most its emission times that step; the intensity order of a packet's beads survives every
//   beat wherever two beads share a row or their gains differ by more than the shimmer's own swing
//   (`PROBE bead-order`).
// - R03-G08-06 T-R03G0806-010 (lead): `highlight:` 0 (and every non-positive or non-finite gain) is bit-equal to the
//   path without the argument for every class, tier, packet and dial; a highlight of 0.5 at a normal facing away from
//   the key light makes every lit class brighter by ≥ 0.05 linear luminance in the hue of its role
//   (`PrismShading.highlightRole`, `HueReading` within 15°; a near-grey role's added light stays at saturation
//   ≤ 0.25) and keeps a capped class within
//   `SelectionHighlight.raisedCap` of its cap; an uncapped class whose sum would reach white shows its role at full
//   saturation (`LitShading.saturatedIfWhite`), visibly different once encoded (`PROBE prism-highlight-min-added`).
// - T-017: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); the encoding's
//   header, constants line and tier lines; the standard table holds the spec's input-schema values; `look(tier: 4)` is
//   refused; invalid settings are refused with their exact errors and "r3-g08.look"; the governor's levels 0 … 3 are
//   tiers and a slow trace from tier 0 reaches tier 1 at frame 30.
// Explicit types, plain loops, no closure literals in arrays, no randomness, no time assertion, no rendering.
//
// API used beyond the shared sheet (present in agent A's draft of PhasePrismLook.swift, as Bessel Fountain's look):
// `PrismLook.light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)` and
// `PrismLook.glow(threshold:knee:intensity:radius:quality:)` map the shared refusals to "light.<field>" and
// "glow.<field>"; the backdrop channel refusal names the palette ("backdrop.quartz.inner.r");
// `PrismShading.backdropLinear(q:look:palette:)` is the linear backdrop (`backdrop` is its sRGB encoding).
import Foundation
import PhasePrismCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhasePrismScene

/// The look tests of Phase Prism (R03-G08-05): shading twin, intensities and part codes, states, glow and shimmer,
/// digest, refusals and governor.
@Suite("PhasePrismLook")
struct PhasePrismLookTests {
    typealias LookError = PrismLookError
    typealias Level = PhasePrismLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias Part = PrismScenePart
    typealias PartClass = PrismPartClass
    typealias SceneCompiler = PhasePrismSceneCompiler

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g08.look"
    /// The pinned digest of `PrismLookTable.standard` (T-R03G0805-018 pins it after two agreeing host runs).
    static let pinnedDigest: String = "3c5f391816f2efe662a876463f5c3a08e480750d65cb433d6e581e191118c24a"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 64
    /// The highest non-emissive cap, the glow threshold and the glow's soft start (0.55 · (1 − 0.5)).
    static let highestCap: Double = 0.25
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// Positions: 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The lit classes of the twin (every class but the backdrop).
    static let litClasses: [PartClass] = [.metal, .chamber, .pointer, .source, .bead, .ringFull, .ringDim, .cageLit]
    /// The catalog indices of the still levels pp-001, pp-021, pp-041, pp-061 and pp-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The film share, shimmer amplitude and rhythm of tiers 0 … 3 (spec input schema).
    static let filmShares: [Double] = [0.60, 0.60, 0.40, 0]
    static let shimmerAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    /// The glow intensities, radii and qualities (0 half, 1 quarter) of tiers 0 … 2.
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    /// The packet colours cyan, magenta and amber.
    static let packetColours: [SIMD3<Double>] = [SIMD3<Double>(0.25, 0.85, 1.0), SIMD3<Double>(1.0, 0.35, 0.85),
                                                 SIMD3<Double>(1.0, 0.70, 0.25)]
    /// The dial film thicknesses in nm.
    static let filmThicknesses: [Double] = [250, 330, 410, 490]
    /// The palette names in `PrismPalette` order and their backdrop inner colours (research D6).
    static let paletteNames: [String] = ["quartz", "citrine", "amethyst", "sapphire", "opal"]
    static let backdropInners: [SIMD3<Double>] = [
        SIMD3<Double>(0.020, 0.018, 0.030), SIMD3<Double>(0.030, 0.022, 0.008), SIMD3<Double>(0.022, 0.010, 0.035),
        SIMD3<Double>(0.008, 0.016, 0.040), SIMD3<Double>(0.018, 0.026, 0.030),
    ]
    static let backdropOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The probe's fixed view (from above and in front), unnormalised.
    static let probeView: SIMD3<Double> = SIMD3<Double>(0, 0.6, 0.8)
    /// The measured vertex counts per detail row 0 … 3 (plan §Implementation decisions).
    static let measuredBoxes: [Int] = [380, 212, 212, 92]
    static let measuredCapsules: [Int] = [74, 44, 44, 22]
    static let measuredSpheres: [Int] = [145, 101, 65, 37]
    static let measuredBands: [Int] = [245, 185, 125, 85]

    // MARK: Helpers — colour

    /// The twin's linear colour before the fit and encode (the only call of `PrismShading.linear`); a nil
    /// `highlight` calls it without the argument (the R03-G08-05 signature).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook,
                       packet: Int = 0, intensity: Double = 0, solved: Bool = false, dial: Int = 0, layer: Int = 0,
                       layers: Int = 1, beat: Int = 0, highlight: Double? = nil) -> SIMD3<Double> {
        guard let highlight else {
            return PrismShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                       packet: packet, intensity: intensity, solved: solved, dial: dial,
                                       layer: layer, layers: layers, beat: beat)
        }
        return PrismShading.linear(class: partClass, normal: normal, toViewer: toViewer, look: look, packet: packet,
                                   intensity: intensity, solved: solved, dial: dial, layer: layer, layers: layers,
                                   beat: beat, highlight: highlight)
    }

    /// The twin's sRGB colour (the only call of `PrismShading.color`); a nil `highlight` calls it without the
    /// argument.
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook,
                      packet: Int = 0, intensity: Double = 0, solved: Bool = false, dial: Int = 0, layer: Int = 0,
                      layers: Int = 1, beat: Int = 0, highlight: Double? = nil) -> SIMD3<Double> {
        guard let highlight else {
            return PrismShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      packet: packet, intensity: intensity, solved: solved, dial: dial,
                                      layer: layer, layers: layers, beat: beat)
        }
        return PrismShading.color(class: partClass, normal: normal, toViewer: toViewer, look: look, packet: packet,
                                  intensity: intensity, solved: solved, dial: dial, layer: layer, layers: layers,
                                  beat: beat, highlight: highlight)
    }

    /// The twin's shimmer gain (the only call of `PrismShading.shimmer`).
    static func shimmer(layer: Int, layers: Int, look: PrismLook, beat: Int) -> Double {
        PrismShading.shimmer(layer: layer, layers: layers, look: look, beat: beat)
    }

    /// The shared travelling-wave gain the shimmer must equal (core 1, position layer ÷ layers).
    static func sharedShimmer(layer: Int, layers: Int, look: PrismLook, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.shimmerAmplitude, length: look.shimmerLength,
                            rhythm: look.rhythmAmplitude, position: Double(layer) / Double(max(layers, 1)),
                            beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame bound of the shimmer gain (core 1).
    static func sharedBound(_ look: PrismLook) -> Double {
        TravellingWave.maxStep(core: 1, wave: look.shimmerAmplitude, length: look.shimmerLength,
                               rhythm: look.rhythmAmplitude, period: look.beatPeriod)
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
    static func look(_ tier: Int) throws(LookError) -> PrismLook {
        try PrismLookTable.standard.look(tier: tier)
    }

    /// One capped sample of the grid sweep: a class with its packet, dial and beat, and its cap.
    struct CappedSample: Sendable {
        let label: String
        let partClass: PartClass
        let packet: Int
        let dial: Int
        let beat: Int
        let cap: Double
    }

    /// The capped samples: metal, the chamber per dial, the pointer, every source at three beats, ringDim, cageLit.
    static let cappedSamples: [CappedSample] = buildCappedSamples()

    /// Builds `cappedSamples`.
    static func buildCappedSamples() -> [CappedSample] {
        var result: [CappedSample] = []
        result.append(CappedSample(label: "metal", partClass: .metal, packet: 0, dial: 0, beat: 0,
                                   cap: PrismShading.metalCap))
        for dial in 0..<4 {
            result.append(CappedSample(label: "chamber-dial\(dial)", partClass: .chamber, packet: 0, dial: dial,
                                       beat: 0, cap: PrismShading.glassCap))
        }
        result.append(CappedSample(label: "pointer", partClass: .pointer, packet: 0, dial: 0, beat: 0,
                                   cap: PrismShading.cap))
        for packet in 0..<3 {
            for beat in [0, 120, 360] {
                result.append(CappedSample(label: "source-\(packet)-beat\(beat)", partClass: .source, packet: packet,
                                           dial: 0, beat: beat, cap: PrismShading.cap))
            }
        }
        result.append(CappedSample(label: "ringDim", partClass: .ringDim, packet: 0, dial: 0, beat: 0,
                                   cap: PrismShading.cap))
        result.append(CappedSample(label: "cageLit", partClass: .cageLit, packet: 0, dial: 0, beat: 0,
                                   cap: PrismShading.cap))
        return result
    }

    /// The chamber formula of research D3 without the film term, from the shared functions.
    static func chamberWithoutFilm(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: PrismLook,
                                   dial: Int) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let glass: SIMD3<Double> = GlassShading.colour(tint: PrismShading.frosted, albedo: PrismShading.albedo,
                                                       lit: base, specular: spec, normal: normal,
                                                       toViewer: toViewer, rimPower: PrismShading.rimPower,
                                                       rimIntensity: PrismShading.rimIntensity,
                                                       thicknessNm: look.filmThickness[dial],
                                                       filmIndex: look.filmIndex, filmStrength: 0, edgePower: 0)
        return LitShading.capLuminance(glass, cap: PrismShading.glassCap)
    }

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

    /// The tier-0 glow built directly with the shared type, soft start above the highest cap.
    static func standardGlow() throws(GlowSettingError) -> GlowSetting {
        try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 8, quality: 0, softStartAbove: highestCap)
    }

    /// Every field of a look, to change one before building it.
    struct LookFields: Sendable {
        var tier: Int
        var light: LitLight
        var packetColours: [SIMD3<Double>]
        var beadBase: Double
        var beadSpan: Double
        var solvedGain: Double
        var ringCore: Double
        var cageTint: Double
        var filmThickness: [Double]
        var filmIndex: Double
        var filmShare: Double
        var sourceCore: Double
        var pointerCore: Double
        var shimmerLength: Double
        var shimmerAmplitude: Double
        var rhythmAmplitude: Double
        var beatPeriod: Int
        var backdrops: [RadialGradient]
        var glow: GlowSetting?
    }

    /// The tier-0 fields of the spec's input schema.
    static func standardFields() throws -> LookFields {
        var backdrops: [RadialGradient] = []
        for inner in backdropInners {
            backdrops.append(try gradient(inner: inner))
        }
        return LookFields(tier: 0, light: try light(), packetColours: packetColours, beadBase: 0.15, beadSpan: 0.28,
                          solvedGain: 2.5, ringCore: 1.05, cageTint: 0.8, filmThickness: filmThicknesses,
                          filmIndex: 1.45, filmShare: 0.60, sourceCore: 0.15, pointerCore: 0.20, shimmerLength: 0.35,
                          shimmerAmplitude: 0.25, rhythmAmplitude: 0.10, beatPeriod: 480, backdrops: backdrops,
                          glow: try standardGlow())
    }

    /// The look of `fields` (the only call of the look initialiser).
    static func makeLook(_ f: LookFields) throws(LookError) -> PrismLook {
        try PrismLook(tier: f.tier, light: f.light, packetColours: f.packetColours, beadBase: f.beadBase,
                      beadSpan: f.beadSpan, solvedGain: f.solvedGain, ringCore: f.ringCore, cageTint: f.cageTint,
                      filmThickness: f.filmThickness, filmIndex: f.filmIndex, filmShare: f.filmShare,
                      sourceCore: f.sourceCore, pointerCore: f.pointerCore, shimmerLength: f.shimmerLength,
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

    /// The refusal of `PrismLook.glow`, or nil when it succeeds (the only call of `PrismLook.glow`).
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                            quality: Int = 0) -> LookError? {
        do throws(LookError) {
            _ = try PrismLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `PrismLook.light` with `keyIntensity`, or nil (the only call of `PrismLook.light`).
    static func lightRefusal(keyIntensity: Double) -> LookError? {
        do throws(LookError) {
            _ = try PrismLook.light(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                                    ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                    ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                    specularIntensity: 0.35)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `PrismLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do throws(LookError) {
            _ = try PrismLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog, shapes and codes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do throws(PrismCurriculumError) {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> PrismCurriculum {
        try loaded.get()
    }

    /// The vertex counts of one detail row's shapes, built here with the compiler's shared calls.
    struct ShapeCounts: Sendable {
        let sphere: Int
        let ring: Int
        let collar: Int
        let box: Int
        let lock: Int
        let pointer: Int
        let bar: Int
    }

    /// The counts per detail row 0 … 3 (empty when a reference shape does not build).
    static let shapeCounts: [ShapeCounts] = buildShapeCounts()

    /// Builds `shapeCounts` with the shared builders and the compiler's sizes (spec clarification 2).
    static func buildShapeCounts() -> [ShapeCounts] {
        var result: [ShapeCounts] = []
        for detail in PrismSceneDetail.table {
            guard let sphere = try? Mesh.sphere(centre: Vec3.zero, radius: 0.05, segments: detail.sphereSegments),
                  let ring = try? Mesh.band(inner: 0.17, outer: 0.20, bottom: -0.03, top: 0.03,
                                            segments: detail.bandSegments),
                  let collar = try? Mesh.band(inner: 0.12, outer: 0.15, bottom: -0.02, top: 0.02,
                                              segments: detail.bandSegments),
                  let box = try? Mesh.bevelledBox(size: Vec3(0.70, 0.16, 0.16), radius: 0.04,
                                                  segments: detail.bevelSegments),
                  let lock = try? Mesh.bevelledBox(size: Vec3(0.12, 0.12, 0.12), radius: 0.03,
                                                   segments: detail.bevelSegments),
                  let pointer = try? Mesh.capsule(from: Vec3.zero, to: Vec3(0, 0.16, 0), radius: 0.035,
                                                  segments: detail.capsuleSegments),
                  let bar = try? Mesh.capsule(from: Vec3(0, -0.22, 0), to: Vec3(0, 0.22, 0), radius: 0.025,
                                              segments: detail.capsuleSegments) else { return [] }
            result.append(ShapeCounts(sphere: sphere.positions.count, ring: ring.positions.count,
                                      collar: collar.positions.count, box: box.positions.count,
                                      lock: lock.positions.count, pointer: pointer.positions.count,
                                      bar: bar.positions.count))
        }
        return result
    }

    /// The code scale of a part kind (0 for the frame).
    static func scale(of kind: PrismPartKind) -> Int {
        switch kind {
        case .frame: return 0
        case .light: return PrismPartCodes.lightScale
        case .rings: return PrismPartCodes.ringScale
        case .cages: return PrismPartCodes.cageScale
        case .chamber: return PrismPartCodes.chamberScale
        case .source: return PrismPartCodes.sourceScale
        }
    }

    /// The runs a part's codes must follow (research D1), rebuilt from the level, the snapshot's records and the
    /// shape counts; empty for the frame.
    static func expectedRuns(_ part: Part, snapshot: Snapshot, level: Level, counts: ShapeCounts) -> [VertexCodeRun] {
        var runs: [VertexCodeRun] = []
        switch part.kind {
        case .frame:
            break
        case .light:
            guard part.index >= 0, part.index < snapshot.lights.count else { break }
            let numerators: [Int] = snapshot.lights[part.index].numerators
            for f in 0..<numerators.count where numerators[f] > 0 {
                runs.append(VertexCodeRun(count: counts.sphere, code: f + 1))
            }
        case .rings:
            var ring: Int = 0
            for packet in level.packets {
                for _ in packet.beads {
                    runs.append(VertexCodeRun(count: counts.ring, code: ring + 1))
                    ring += 1
                }
            }
        case .cages:
            for trap in 0..<level.traps.count {
                runs.append(VertexCodeRun(count: 4 * counts.bar, code: trap + 1))
            }
        case .chamber:
            guard part.index >= 0, part.index < level.chambers.count else { break }
            let chamber: PrismChamber = level.chambers[part.index]
            runs.append(VertexCodeRun(count: counts.box, code: 0))
            if chamber.arm > 0 { runs.append(VertexCodeRun(count: chamber.arm * counts.sphere, code: 1)) }
            runs.append(VertexCodeRun(count: chamber.adjustable ? counts.sphere : counts.lock, code: 2))
            runs.append(VertexCodeRun(count: counts.pointer, code: 3))
        case .source:
            guard part.index >= 0, part.index < snapshot.lights.count,
                  part.index < level.packets.count else { break }
            let harmonic: Int = snapshot.lights[part.index].harmonic
            runs.append(VertexCodeRun(count: counts.sphere, code: 0))
            if harmonic > 0 { runs.append(VertexCodeRun(count: harmonic * counts.sphere, code: 1)) }
            if level.packets[part.index].isAdjustable { runs.append(VertexCodeRun(count: counts.collar, code: 2)) }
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
                        detailTier: snapshot.detailTier, parts: parts, chambers: snapshot.chambers,
                        lights: snapshot.lights, rings: snapshot.rings, cages: snapshot.cages,
                        judgement: snapshot.judgement, vertexCount: snapshot.vertexCount,
                        drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre,
                        boundsRadius: snapshot.boundsRadius)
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
        /// Lit facets whose intensity was checked.
        var litFacets: Int = 0
        /// Code and intensity problems (T-008): total and the first 40.
        var codeProblemCount: Int = 0
        var codeProblems: [String] = []
        /// State problems (T-010): total and the first 40.
        var stateProblemCount: Int = 0
        var stateProblems: [String] = []
        /// Starts with a ring not full, with a lit cage, and starts not solved.
        var dimStarts: Int = 0
        var litStarts: Int = 0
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

    /// Compiles every curriculum scene (row 0; rows 0 … 3 on the still levels) and checks codes and states.
    static func runSweep() -> SceneSweep {
        var result: SceneSweep = SceneSweep()
        let curriculum: PrismCurriculum
        switch loaded {
        case .success(let value): curriculum = value
        case .failure(let error):
            result.loadError = "\(error)"
            return result
        }
        for entry in curriculum.entries {
            let level: Level = entry.level
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            let rows: [Int] = stillIndices.contains(entry.index) ? [0, 1, 2, 3] : [0]
            let settings: [PrismSetting] = [level.startSetting, entry.target]
            for k in 0..<settings.count {
                for row in rows {
                    let snapshot: Snapshot
                    do throws(PhasePrismSceneError) {
                        snapshot = try cache.snapshot(setting: settings[k], tier: row)
                    } catch {
                        result.code("\(level.id) row \(row): compile refused \(error)")
                        continue
                    }
                    checkCodes(snapshot, level: level, direct: rows.count > 1, into: &result)
                    if row == 0 {
                        result.scenes += 1
                        checkIntensities(snapshot, level: level, into: &result)
                        checkStates(snapshot, entry: entry, isTarget: k == 1, into: &result)
                    } else {
                        result.extraRows += 1
                    }
                }
            }
        }
        return result
    }

    /// T-008: the coded parts of `snapshot` against the expected runs, geometry kept, cross-checked positions.
    static func checkCodes(_ snapshot: Snapshot, level: Level, direct: Bool, into r: inout SceneSweep) {
        let tag: String = "\(level.id) row \(snapshot.detailTier) [\(snapshot.setting.canonicalLine)]"
        guard snapshot.detailTier >= 0, snapshot.detailTier < shapeCounts.count else {
            r.code("\(tag): no shape counts")
            return
        }
        let counts: ShapeCounts = shapeCounts[snapshot.detailTier]
        let coded: (parts: [Part], reason: String?) = PrismPartCodes.codedParts(snapshot, level: level)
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
            if part.kind == .frame {
                if got.mesh != part.mesh { r.code("\(name): the frame changed") }
                continue
            }
            if !sameGeometry(part.mesh, got.mesh) { r.code("\(name): geometry or uv.y changed") }
            let codes: [Int] = decoded(got.mesh, scale: scale(of: part.kind))
            let runs: [VertexCodeRun] = expectedRuns(part, snapshot: snapshot, level: level, counts: counts)
            if let mismatch = firstMismatch(codes, runs: runs) { r.code("\(name): \(mismatch)") }
            r.vertices += codes.count
            crossCheck(got.mesh, codes: codes, part: part, snapshot: snapshot, level: level, name: name, into: &r)
            if direct {
                do throws(LookError) {
                    let mesh: Mesh? = try PrismPartCodes.coded(part, snapshot: snapshot, level: level)
                    if mesh != got.mesh { r.code("\(name): coded differs from codedParts") }
                } catch {
                    r.code("\(name): coded refused \(error)")
                }
            }
        }
    }

    /// The positional cross-check: a light vertex within its bead's radius of its facet's centre, a ring vertex inside
    /// its band around its bead's facet, a cage vertex inside its trap's four bars.
    static func crossCheck(_ mesh: Mesh, codes: [Int], part: Part, snapshot: Snapshot, level: Level, name: String,
                           into r: inout SceneSweep) {
        let lanes: Int = level.lanes
        let packets: Int = level.packets.count
        var bad: Int = 0
        var first: String = ""
        for v in 0..<min(codes.count, mesh.positions.count) {
            let position: Vec3 = mesh.positions[v]
            let code: Int = codes[v]
            var inside: Bool = true
            switch part.kind {
            case .light:
                let facet: Int = code - 1
                guard part.index < snapshot.lights.count, facet >= 0,
                      facet < snapshot.lights[part.index].numerators.count else {
                    inside = false
                    break
                }
                let numerator: Int = snapshot.lights[part.index].numerators[facet]
                guard numerator > 0 else {
                    inside = false
                    break
                }
                let layer: Int = facet / lanes + 1
                let centre: Vec3 = Vec3(SceneCompiler.laneX(facet % lanes, lanes: lanes),
                                        SceneCompiler.rowY(layer, layers: level.layers),
                                        SceneCompiler.packetZ(part.index, packets: packets))
                let radius: Double = SceneCompiler.lightRadius(numerator: numerator, layer: layer)
                inside = (position - centre).length <= radius + tolerance
            case .rings:
                let ring: Int = code - 1
                guard ring >= 0, ring < snapshot.rings.count else {
                    inside = false
                    break
                }
                let record: PrismRingRecord = snapshot.rings[ring]
                let dx: Double = position.x - SceneCompiler.laneX(record.lane, lanes: lanes)
                let dy: Double = position.y - SceneCompiler.rowY(record.layer, layers: level.layers)
                let dz: Double = position.z - SceneCompiler.packetZ(record.packet, packets: packets)
                inside = abs(dy) <= 0.03 + tolerance && (dx * dx + dz * dz).squareRoot() <= 0.20 + tolerance
            case .cages:
                let trap: Int = code - 1
                guard trap >= 0, trap < level.traps.count else {
                    inside = false
                    break
                }
                let facet: PrismFacet = level.traps[trap]
                let depth: Double = 0.44 * Double(packets - 1) / 2 + 0.22
                let dx: Double = position.x - SceneCompiler.laneX(facet.lane, lanes: lanes)
                let dy: Double = position.y - SceneCompiler.rowY(facet.layer, layers: level.layers)
                inside = abs(dx) <= 0.22 + 0.025 + tolerance && abs(dy) <= 0.22 + 0.025 + tolerance
                    && abs(position.z) <= depth + 0.025 + tolerance
            case .frame, .chamber, .source:
                break
            }
            if !inside {
                if bad == 0 { first = "vertex \(v) code \(code) at (\(position.x), \(position.y), \(position.z))" }
                bad += 1
            }
        }
        if bad > 0 { r.code("\(name): \(bad) vertices outside their shape, first \(first)") }
    }

    /// T-008: the intensity uniforms of `snapshot` against the core's readouts.
    static func checkIntensities(_ snapshot: Snapshot, level: Level, into r: inout SceneSweep) {
        let tag: String = "\(level.id) [\(snapshot.setting.canonicalLine)]"
        let states: PrismStateUniforms = PrismStateUniforms(snapshot: snapshot, level: level, palette: .quartz)
        guard states.intensities.count == PrismStateUniforms.maxPackets, PrismStateUniforms.maxPackets == 3 else {
            r.code("\(tag): \(states.intensities.count) intensity rows")
            return
        }
        let facets: Int = level.layers * level.lanes
        for p in 0..<states.intensities.count {
            let row: [Float] = states.intensities[p]
            guard row.count == PrismStateUniforms.maxFacets else {
                r.code("\(tag) packet \(p): \(row.count) intensities")
                continue
            }
            let readout: OpticsReadout? = p < level.packets.count
                ? PhasePrismCrystal.readout(level, snapshot.setting, packet: p) : nil
            for f in 0..<row.count {
                var want: Float = 0
                if let readout, f < facets {
                    let layer: Int = f / level.lanes + 1
                    let numerator: Int = readout.numerator(layer: layer, lane: f % level.lanes)
                    want = Float(Double(numerator) / Double(readout.denominator(layer: layer)))
                    if numerator > 0 { r.litFacets += 1 }
                }
                if row[f] != want { r.code("\(tag) packet \(p) facet \(f): intensity \(row[f]) ≠ \(want)") }
            }
        }
    }

    /// T-010: the state uniforms of `snapshot` against its records, judgement, setting and palette.
    static func checkStates(_ snapshot: Snapshot, entry: PrismCurriculumEntry, isTarget: Bool,
                            into r: inout SceneSweep) {
        let level: Level = entry.level
        let tag: String = "\(level.id) [\(snapshot.setting.canonicalLine)]"
        let palette: PrismPalette = PrismPalette(name: entry.palette)
        let states: PrismStateUniforms = PrismStateUniforms(snapshot: snapshot, level: level, palette: palette)
        if states.rings.count != PrismStateUniforms.maxRings || states.cages.count != PrismStateUniforms.maxCages
            || states.dials.count != PrismStateUniforms.maxChambers {
            r.state("\(tag): sizes \(states.rings.count), \(states.cages.count), \(states.dials.count)")
            return
        }
        var dimRing: Bool = false
        for i in 0..<states.rings.count {
            let want: Float = i < snapshot.rings.count && snapshot.rings[i].full ? 1 : 0
            if i < snapshot.rings.count && !snapshot.rings[i].full { dimRing = true }
            if states.rings[i] != want { r.state("\(tag): ring \(i) \(states.rings[i]) ≠ \(want)") }
        }
        var litCage: Bool = false
        for i in 0..<states.cages.count {
            let want: Float = i < snapshot.cages.count && snapshot.cages[i].lit ? 1 : 0
            if i < snapshot.cages.count && snapshot.cages[i].lit { litCage = true }
            if states.cages[i] != want { r.state("\(tag): cage \(i) \(states.cages[i]) ≠ \(want)") }
        }
        let phases: [Int] = snapshot.setting.phases
        for i in 0..<states.dials.count {
            let want: Float = i < phases.count ? Float(phases[i]) : 0
            if states.dials[i] != want { r.state("\(tag): dial \(i) \(states.dials[i]) ≠ \(want)") }
        }
        let solved: Bool = snapshot.judgement == "solved"
        if states.solved != solved { r.state("\(tag): solved \(states.solved), judgement \(snapshot.judgement)") }
        if states.palette != palette || states.palette.name != entry.palette {
            r.state("\(tag): palette \(states.palette.name) for \(entry.palette)")
        }
        if isTarget {
            if dimRing || litCage || !solved || !states.solved {
                r.state("\(tag): the target is not shown solved (dim \(dimRing), lit \(litCage))")
            }
        } else {
            if dimRing { r.dimStarts += 1 }
            if litCage { r.litStarts += 1 }
            if !solved {
                r.unsolvedStarts += 1
                if !dimRing && !litCage && snapshot.judgement != "impossible" {
                    r.state("\(tag): unsolved start (\(snapshot.judgement)) shows no dim ring and no lit cage")
                }
            }
        }
    }

    // MARK: Constants

    @Test func shadingAndCodeConstantsAreTheAgreedValues() {
        #expect(PrismShading.albedo == 0.30)
        #expect(PrismShading.dimLevel == 0.10)
        #expect(PrismShading.cap == Self.highestCap)
        #expect(PrismShading.metalCap == 0.07)
        #expect(PrismShading.glassCap == 0.12)
        #expect(PrismShading.rimPower == 2.5)
        #expect(PrismShading.rimIntensity == 0.35)
        #expect(PrismShading.glowThreshold == Self.glowThreshold)
        #expect(PrismPartCodes.lightScale == 64)
        #expect(PrismPartCodes.ringScale == 32)
        #expect(PrismPartCodes.cageScale == 16)
        #expect(PrismPartCodes.chamberScale == 8)
        #expect(PrismPartCodes.sourceScale == 8)
        #expect(PrismStateUniforms.maxFacets == 48)
        #expect(PrismStateUniforms.maxRings == 24)
        #expect(PrismStateUniforms.maxCages == 12)
        #expect(PrismStateUniforms.maxChambers == 24)
        #expect(PrismStateUniforms.maxFacets < PrismPartCodes.lightScale, "every facet code f + 1 fits scale 64")
        #expect(PrismStateUniforms.maxRings < PrismPartCodes.ringScale)
        #expect(PrismStateUniforms.maxCages < PrismPartCodes.cageScale)
        #expect(PrismPartCodes.facetIndex(layer: 1, lane: 0, lanes: 6) == 0)
        #expect(PrismPartCodes.facetIndex(layer: 2, lane: 3, lanes: 6) == 9)
        #expect(PrismPartCodes.facetIndex(layer: 8, lane: 5, lanes: 6) == 47)
        for scale in [8, 16, 32, 64] {
            for code in 0..<scale {
                #expect(VertexCode.code(uvx: VertexCode.value(code: code, scale: scale), scale: scale) == code)
            }
        }
        #expect(PrismPartClass.allCases.count == 9)
        #expect(Self.shapeCounts.count == 4, "every reference shape builds")
        for row in 0..<Self.shapeCounts.count {
            let counts: ShapeCounts = Self.shapeCounts[row]
            #expect(counts.box == Self.measuredBoxes[row], "row \(row): box")
            #expect(counts.lock == Self.measuredBoxes[row], "row \(row): lock")
            #expect(counts.pointer == Self.measuredCapsules[row], "row \(row): pointer")
            #expect(counts.bar == Self.measuredCapsules[row], "row \(row): bar")
            #expect(counts.sphere == Self.measuredSpheres[row], "row \(row): sphere")
            #expect(counts.ring == Self.measuredBands[row], "row \(row): ring")
            #expect(counts.collar == Self.measuredBands[row], "row \(row): collar")
        }
    }

    @Test func palettesHaveTheirNamesAndQuartzIsTheDefault() {
        #expect(PrismPalette.allCases.count == Self.paletteNames.count)
        for palette in PrismPalette.allCases {
            #expect(palette.name == Self.paletteNames[palette.rawValue])
            #expect(PrismPalette(name: palette.name) == palette)
        }
        #expect(PrismPalette(name: "unknown") == .quartz)
        #expect(PrismPalette(name: "") == .quartz)
    }

    // MARK: T-R03G0805-004 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let normals: [SIMD3<Double>] = [zero, unit, zero]
        let viewers: [SIMD3<Double>] = [unit, zero, zero]
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            for partClass in Self.litClasses {
                for k in 0..<normals.count {
                    let c: SIMD3<Double> = Self.color(partClass, normal: normals[k], toViewer: viewers[k], look: look,
                                                      packet: 1, intensity: 0.7, solved: true, dial: 2, layer: 2,
                                                      layers: 4, beat: 77)
                    let l: SIMD3<Double> = Self.linear(partClass, normal: normals[k], toViewer: viewers[k],
                                                       look: look, packet: 1, intensity: 0.7, solved: true, dial: 2,
                                                       layer: 2, layers: 4, beat: 77)
                    #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass) case \(k): \(c)")
                    #expect(LightPlane.isFinite(l), "tier \(tier) \(partClass) linear case \(k): \(l)")
                }
            }
        }
    }

    @Test func cappedClassesStayAtOrBelowTheirCapsOverTheGrid() throws {
        let n: Int = Self.gridSize
        let samples: [CappedSample] = Self.cappedSamples
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var highest: [Double] = Array(repeating: -1, count: samples.count)
            var outOfRange: Int = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for s in 0..<samples.count {
                        let sample: CappedSample = samples[s]
                        let y: Double = Self.luminance(Self.linear(sample.partClass, normal: normal, toViewer: viewer,
                                                                   look: look, packet: sample.packet,
                                                                   dial: sample.dial, beat: sample.beat))
                        highest[s] = max(highest[s], y)
                    }
                    guard (i + j) % 4 == 0 else { continue }
                    for partClass in Self.litClasses {
                        for solved in [false, true] {
                            let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                              packet: 2, intensity: 1, solved: solved, dial: 3,
                                                              layer: 1, layers: 3, beat: 120)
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
                #expect(glow.softStart > Self.highestCap, "tier \(tier): soft start above every non-emissive cap")
            }
        }
    }

    @Test func fullRingsAndSolvedBeadsCrossTheThresholdAndUnsolvedBeadsStayBelow() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        var lowestRing: Double = Double.infinity
        var lowestSolved: Double = Double.infinity
        var highestOpen: Double = 0
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            #expect(Self.shimmer(layer: 0, layers: 1, look: look, beat: 0) == 1, "tier \(tier): shimmer 1 at beat 0")
            let ring: Double = Self.luminance(Self.linear(.ringFull, normal: viewer, toViewer: viewer, look: look))
            #expect(ring > Self.glowThreshold, "tier \(tier): full ring \(ring) > 0.55 face-on")
            lowestRing = min(lowestRing, ring)
            for packet in 0..<3 {
                let solved: Double = Self.luminance(Self.linear(.bead, normal: viewer, toViewer: viewer, look: look,
                                                                packet: packet, intensity: 1, solved: true))
                #expect(solved > Self.glowThreshold, "tier \(tier) packet \(packet): solved bead \(solved) > 0.55")
                lowestSolved = min(lowestSolved, solved)
                var open: Double = 0
                for beat in 0..<look.beatPeriod {
                    for layer in 0...8 {
                        let y: Double = Self.luminance(Self.linear(.bead, normal: viewer, toViewer: viewer,
                                                                   look: look, packet: packet, intensity: 1,
                                                                   solved: false, layer: layer, layers: 8,
                                                                   beat: beat))
                        open = max(open, y)
                    }
                }
                #expect(open < Self.glowThreshold, "tier \(tier) packet \(packet): unsolved bead peak \(open) < 0.55")
                highestOpen = max(highestOpen, open)
            }
        }
        print("PROBE glow-floor ring=\(lowestRing) solved=\(lowestSolved) open-peak=\(highestOpen)")
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.litClasses {
                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                  intensity: 0.3)
                let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           intensity: 0.3))
                #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                #expect(y > 0, "tier \(tier) \(partClass): the ambient term remains (\(y))")
            }
        }
    }

    @Test func beadIsMonotoneInIntensityAndItsGainIsTheFormula() throws {
        var checked: Int = 0
        var falling: [String] = []
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for k in 0...64 {
                let t: Double = Double(k) / 64
                for solved in [false, true] {
                    let want: Double = (look.beadBase + look.beadSpan * t.squareRoot()) * (solved ? look.solvedGain : 1)
                    #expect(abs(look.beadGain(intensity: t, solved: solved) - want) <= Self.twinTolerance)
                }
            }
            #expect(look.beadGain(intensity: -1, solved: false) == look.beadBase, "t below 0 counts as 0")
            #expect(look.beadGain(intensity: 2, solved: false) == look.beadBase + look.beadSpan, "t above 1 is 1")
            for i in stride(from: 0, to: Self.gridSize, by: 9) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
                for solved in [false, true] {
                    for beat in [0, 120, 300] {
                        var previous: Double = -Double.infinity
                        var first: Double = 0
                        var last: Double = 0
                        for k in 0...64 {
                            let t: Double = Double(k) / 64
                            let y: Double = Self.luminance(Self.linear(.bead, normal: normal, toViewer: viewer,
                                                                       look: look, packet: 0,
                                                                       intensity: t, solved: solved, layer: 3,
                                                                       layers: 8, beat: beat))
                            if y < previous - 1e-15 { falling.append("tier \(tier) i \(i) beat \(beat) t \(t)") }
                            if k == 0 { first = y }
                            last = y
                            previous = y
                            checked += 1
                        }
                        #expect(last > first, "tier \(tier) i \(i): a full bead is brighter than a dark one")
                    }
                }
            }
        }
        #expect(checked > 0)
        #expect(falling.isEmpty, "the bead is monotone in t: \(falling)")
    }

    @Test func chamberWithoutFilmIsTheGlassFormulaWithoutTheFilm() throws {
        let tierThree: PrismLook = try Self.look(3)
        #expect(tierThree.filmShare == 0, "tier 3 has no film")
        var fields: LookFields = try Self.standardFields()
        fields.filmShare = 0
        let noFilm: PrismLook = try Self.makeLook(fields)
        var worst: Double = 0
        var dialSpread: Double = 0
        for look in [tierThree, noFilm] {
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for i in stride(from: 0, to: Self.gridSize, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: Self.gridSize, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let dialZero: SIMD3<Double> = Self.linear(.chamber, normal: normal, toViewer: viewer, look: look)
                    for dial in 0..<4 {
                        let got: SIMD3<Double> = Self.linear(.chamber, normal: normal, toViewer: viewer, look: look,
                                                             dial: dial)
                        let want: SIMD3<Double> = Self.chamberWithoutFilm(normal: normal, toViewer: viewer,
                                                                          look: look, dial: dial)
                        worst = max(worst, Self.difference(got, want))
                        dialSpread = max(dialSpread, Self.difference(got, dialZero))
                    }
                }
            }
        }
        print("PROBE chamber-no-film worst=\(worst) dial-spread=\(dialSpread)")
        #expect(worst <= Self.twinTolerance, "at filmShare 0 the chamber is the formula without the film (\(worst))")
        #expect(dialSpread <= Self.twinTolerance, "without the film every dial looks the same (\(dialSpread))")
    }

    @Test func theFourDialFilmsDifferPairwise() throws {
        for tier in 0...2 {
            let look: PrismLook = try Self.look(tier)
            #expect(look.filmShare > 0)
            var films: [SIMD3<Double>] = []
            for dial in 0..<4 {
                films.append(GlassShading.film(cosTheta: 0.8, thicknessNm: look.filmThickness[dial],
                                               filmIndex: look.filmIndex, strength: 1) * look.filmShare)
            }
            let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
            var chambers: [SIMD3<Double>] = []
            for dial in 0..<4 {
                chambers.append(Self.linear(.chamber, normal: viewer, toViewer: viewer, look: look, dial: dial))
            }
            var leastFilm: Double = Double.infinity
            var leastChamber: Double = Double.infinity
            for a in 0..<4 {
                for b in (a + 1)..<4 {
                    leastFilm = min(leastFilm, Self.distance(films[a], films[b]))
                    leastChamber = min(leastChamber, Self.distance(chambers[a], chambers[b]))
                }
            }
            print("PROBE dial-films tier=\(tier) film-least=\(leastFilm) chamber-least=\(leastChamber)")
            #expect(leastFilm >= 0.05, "tier \(tier): the dial films differ pairwise by ≥ 0.05 (\(leastFilm))")
            #expect(leastChamber > 1e-6, "tier \(tier): the chamber shows its dial face-on (\(leastChamber))")
        }
    }

    @Test func backdropIsTheSharedGradientBrightestAtTheCentre() throws {
        var qs: [Double] = [-0.5, Double.nan, Double.infinity, 3]
        for k in 0...60 { qs.append(Double(k) / 40) }
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            #expect(look.backdrops.count == PrismPalette.allCases.count)
            for palette in PrismPalette.allCases {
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
                    let got: SIMD3<Double> = PrismShading.backdrop(q: q, look: look, palette: palette)
                    #expect(got == LitShading.encode(linear), "tier \(tier) \(palette) q \(q): the shared gradient")
                    #expect(PrismShading.backdropLinear(q: q, look: look, palette: palette) == linear)
                }
                #expect(Self.luminance(gradient.color(at: 1)) < centre, "tier \(tier) \(palette): darker outside")
            }
        }
    }

    // MARK: T-R03G0805-008 — intensities and part codes

    @Test func intensitiesAndCodesFollowTheCoreOverTheCurriculum() {
        let s: SceneSweep = Self.sweep
        print("PROBE codes scenes=\(s.scenes) vertices=\(s.vertices)")
        #expect(s.loadError == nil, "curriculum: \(s.loadError ?? "")")
        #expect(s.scenes == 200, "100 levels × start and target")
        #expect(s.extraRows == 30, "5 still levels × 2 settings × rows 1 … 3")
        #expect(s.vertices > 0)
        #expect(s.litFacets > 0)
        #expect(s.codeProblemCount == 0, "\(s.codeProblemCount) problems: \(s.codeProblems)")
    }

    @Test func partsWithAVertexRemovedAreRefused() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        var chosen: PrismCurriculumEntry? = nil
        for entry in curriculum.entries where entry.index >= 80 && !entry.level.traps.isEmpty {
            chosen = entry
            break
        }
        if chosen == nil {
            for entry in curriculum.entries where !entry.level.traps.isEmpty {
                chosen = entry
                break
            }
        }
        let entry: PrismCurriculumEntry = try #require(chosen, "a level with a trap")
        let level: Level = entry.level
        let snapshot: Snapshot = try SceneCompiler.compile(level, setting: entry.target, tier: 0)
        var tested: [PrismPartKind] = []
        for i in 0..<snapshot.parts.count {
            let part: Part = snapshot.parts[i]
            guard part.kind != .frame, !tested.contains(part.kind) else { continue }
            tested.append(part.kind)
            let broken: Part = Part(kind: part.kind, index: part.index, role: part.role,
                                    mesh: Self.droppingLastVertex(part.mesh))
            var refusedName: String? = nil
            do throws(LookError) {
                _ = try PrismPartCodes.coded(broken, snapshot: snapshot, level: level)
            } catch {
                if case .codes(let name) = error { refusedName = name }
                #expect(error.reasonCode == Self.reasonCode)
            }
            let name: String = try #require(refusedName, "\(part.kind.rawValue) \(part.index): refused as .codes")
            #expect(name.contains(part.kind.rawValue), "the refusal names the part: \(name)")
            let changed: Snapshot = Self.replacing(snapshot, part: i, with: broken)
            let coded: (parts: [Part], reason: String?) = PrismPartCodes.codedParts(changed, level: level)
            let reason: String = try #require(coded.reason, "\(part.kind.rawValue): codedParts reports a reason")
            #expect(reason.contains(part.kind.rawValue), "the reason names the part: \(reason)")
            try #require(coded.parts.count == snapshot.parts.count)
            let kept: Mesh = coded.parts[i].mesh
            #expect(kept.positions == broken.mesh.positions, "\(part.kind.rawValue): the mesh is kept")
            var nonZero: Int = 0
            for uv in kept.uvs where uv.x != 0 { nonZero += 1 }
            #expect(nonZero == 0, "\(part.kind.rawValue): an uncoded part keeps uv.x 0")
            for k in 0..<snapshot.parts.count where k != i && snapshot.parts[k].kind != .frame {
                let other: Mesh? = try PrismPartCodes.coded(snapshot.parts[k], snapshot: snapshot, level: level)
                #expect(other == coded.parts[k].mesh, "part \(k) is coded as before")
            }
        }
        #expect(tested.count == 5, "light, rings, cages, chamber and source were refused: \(tested)")
    }

    @Test func shimmerIsTheSharedTravellingWave() throws {
        var worst: Double = 0
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            for beat in stride(from: -7, to: look.beatPeriod + 7, by: 7) {
                for layers in [1, 5, 8] {
                    for layer in 0...layers {
                        let got: Double = Self.shimmer(layer: layer, layers: layers, look: look, beat: beat)
                        let want: Double = Self.sharedShimmer(layer: layer, layers: layers, look: look, beat: beat)
                        worst = max(worst, abs(got - want))
                    }
                }
            }
        }
        #expect(worst <= Self.twinTolerance, "the twin's shimmer is the shared travelling wave (\(worst))")
    }

    @Test func shimmerCrestMovesFromTheSourceRowDownward() throws {
        let look: PrismLook = try Self.look(0)
        // A fine grid of positions layer ÷ layers: 40,000 rows sample one wavelength window [length, 2 · length).
        let rows: Int = 40_000
        let length: Double = look.shimmerLength
        let start: Int = Int((length * Double(rows)).rounded(.up))
        let end: Int = Int((2 * length * Double(rows)).rounded(.down))
        let step: Double = 1 / Double(rows)
        var shifts: [Double] = []
        for beat in [0, 1, 100, 239, 478] {
            var crests: [Double] = []
            for b in [beat, beat + 1] {
                var best: Double = -Double.infinity
                var at: Double = 0
                for layer in start..<end {
                    let g: Double = Self.shimmer(layer: layer, layers: rows, look: look, beat: b)
                    if g > best {
                        best = g
                        at = Double(layer) * step
                    }
                }
                crests.append(at)
            }
            var shift: Double = crests[1] - crests[0]
            if shift < -length / 2 { shift += length }
            if shift > length / 2 { shift -= length }
            shifts.append(shift)
            let expected: Double = length / Double(look.beatPeriod)
            #expect(shift > 0, "beat \(beat) → \(beat + 1): the crest moves towards row L (\(shift))")
            #expect(abs(shift - expected) <= 3 * step, "beat \(beat): crest step \(shift) ≈ length ÷ P \(expected)")
        }
        print("PROBE shimmer-crest shifts=\(shifts) expected=\(look.shimmerLength / Double(look.beatPeriod))")
    }

    // MARK: T-R03G0805-010 — states

    @Test func statesFollowTheRecordsOverTheCurriculum() {
        let s: SceneSweep = Self.sweep
        print("PROBE states scenes=\(s.scenes) dim=\(s.dimStarts) lit=\(s.litStarts)")
        #expect(s.loadError == nil, "curriculum: \(s.loadError ?? "")")
        #expect(s.scenes == 200)
        #expect(s.stateProblemCount == 0, "\(s.stateProblemCount) problems: \(s.stateProblems)")
        #expect(s.unsolvedStarts > 0, "the starts are not solved")
        #expect(s.dimStarts > 0, "some start leaves a ring dim")
        #expect(s.dimStarts + s.litStarts >= s.unsolvedStarts, "every unsolved start shows why")
    }

    @Test func partClassesFollowTheStates() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        try #require(curriculum.entries.count > 80)
        let entry: PrismCurriculumEntry = curriculum.entries[80]
        let level: Level = entry.level
        for setting in [level.startSetting, entry.target] {
            let snapshot: Snapshot = try SceneCompiler.compile(level, setting: setting, tier: 0)
            let states: PrismStateUniforms = PrismStateUniforms(snapshot: snapshot, level: level,
                                                                palette: PrismPalette(name: entry.palette))
            #expect(PrismShading.partClass(kind: .frame, code: 0, states: states) == .metal)
            #expect(PrismShading.partClass(kind: .light, code: 1, states: states) == .bead)
            #expect(PrismShading.partClass(kind: .light, code: 0, states: states) == .metal, "uncoded: untinted")
            #expect(PrismShading.partClass(kind: .rings, code: 0, states: states) == .ringDim)
            #expect(PrismShading.partClass(kind: .cages, code: 0, states: states) == .metal)
            #expect(PrismShading.partClass(kind: .chamber, code: 0, states: states) == .chamber)
            #expect(PrismShading.partClass(kind: .chamber, code: 1, states: states) == .metal)
            #expect(PrismShading.partClass(kind: .chamber, code: 2, states: states) == .metal)
            #expect(PrismShading.partClass(kind: .chamber, code: 3, states: states) == .pointer)
            #expect(PrismShading.partClass(kind: .source, code: 0, states: states) == .source)
            #expect(PrismShading.partClass(kind: .source, code: 1, states: states) == .metal)
            #expect(PrismShading.partClass(kind: .source, code: 2, states: states) == .metal)
            for r in 0..<snapshot.rings.count {
                let want: PartClass = snapshot.rings[r].full ? .ringFull : .ringDim
                #expect(PrismShading.partClass(kind: .rings, code: r + 1, states: states) == want, "ring \(r)")
            }
            for t in 0..<snapshot.cages.count {
                let want: PartClass = snapshot.cages[t].lit ? .cageLit : .metal
                #expect(PrismShading.partClass(kind: .cages, code: t + 1, states: states) == want, "cage \(t)")
            }
        }
    }

    // MARK: T-R03G0805-012 — glow and shimmer

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let widths: [Int] = [1_290, 2_048]
        let heights: [Int] = [2_796, 2_732]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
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
            #expect(pass.params["intensity"] == [Self.glowIntensities[tier]])
            #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
            #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                PrismLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            let glow: EffectPassDescription = try #require(reduced.passes.first)
            #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(glow.params["intensity"]?.first)
            #expect(half == full * 0.5, "tier \(tier): Reduce Flashing halves the intensity")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
            #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
            #expect(limit.id == GlowSetting.flashLimitPassID)
            #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
            #expect(reduced.output == GlowSetting.flashLimitOutput)
        }
    }

    @Test func tierThreeHasNoGlowNoFilmAndNoTravellingShimmer() throws {
        let look: PrismLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.filmShare == 0, "tier 3: no film")
        #expect(look.shimmerAmplitude == 0, "tier 3: no travelling shimmer")
        #expect(PrismLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(PrismLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
        var alongRows: Double = 0
        var outside: Int = 0
        for beat in 0..<look.beatPeriod {
            let first: Double = Self.shimmer(layer: 0, layers: 8, look: look, beat: beat)
            for layer in 1...8 {
                alongRows = max(alongRows, abs(Self.shimmer(layer: layer, layers: 8, look: look, beat: beat) - first))
            }
            if abs(first - 1) > look.rhythmAmplitude + 1e-12 { outside += 1 }
        }
        #expect(alongRows <= 1e-12, "tier 3: the gain does not depend on the row (\(alongRows))")
        #expect(outside == 0, "tier 3: the gain stays within 1 ± rhythm")
    }

    @Test func shimmerChangesPerFrameByAtMostTheSharedStep() throws {
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        var worstTwin: Double = 0
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            #expect(look.beatPeriod == 480)
            let bound: Double = Self.sharedBound(look)
            let emission: Double = Self.luminance(look.packetColours[0]) * look.beadGain(intensity: 1, solved: true)
            for layer in 0...8 {
                var worstGain: Double = 0
                var worst: Double = 0
                var previous: Double = Self.luminance(Self.linear(.bead, normal: viewer, toViewer: viewer, look: look,
                                                                  intensity: 1, solved: true, layer: layer,
                                                                  layers: 8, beat: 0))
                for beat in 0..<look.beatPeriod {
                    let nextBeat: Int = (beat + 1) % look.beatPeriod
                    let a: Double = Self.shimmer(layer: layer, layers: 8, look: look, beat: beat)
                    let b: Double = Self.shimmer(layer: layer, layers: 8, look: look, beat: nextBeat)
                    worstGain = max(worstGain, abs(b - a))
                    let next: Double = Self.luminance(Self.linear(.bead, normal: viewer, toViewer: viewer, look: look,
                                                                  intensity: 1, solved: true, layer: layer,
                                                                  layers: 8, beat: nextBeat))
                    worst = max(worst, abs(next - previous))
                    previous = next
                }
                worstTwin = max(worstTwin, worst)
                #expect(worstGain <= bound + 1e-12, "tier \(tier) layer \(layer): step \(worstGain) ≤ \(bound)")
                #expect(worst <= emission * bound + 1e-12,
                        "tier \(tier) layer \(layer): solved bead step \(worst) ≤ \(emission * bound)")
            }
        }
        let tierZero: PrismLook = try Self.look(0)
        let step: Double = Self.sharedBound(tierZero)
        print("PROBE shimmer-bound tier0-max-step=\(step) twin-worst=\(worstTwin)")
        #expect(step <= 0.0046, "2π · 0.35 ÷ 480 ≈ 0.0046 per frame")
    }

    @Test func beadIntensityOrderSurvivesEveryBeat() throws {
        let curriculum: PrismCurriculum = try Self.catalog()
        let look: PrismLook = try Self.look(0)
        let viewer: SIMD3<Double> = Self.normalized(Self.probeView)
        let a: Double = look.shimmerAmplitude
        let r: Double = look.rhythmAmplitude
        // At one beat the rhythm is equal on every row, so the shimmer changes the ratio of two beads' gains by at most
        // (1 − r + a) ÷ (1 − r − a): two beads whose facet glows differ by more keep their order; on one row always.
        let swing: Double = (1 - r + a) / (1 - r - a)
        var pairs: Int = 0
        var reversed: Int = 0
        var scenes: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let solved: Bool = PhasePrismCrystal.judge(level, setting).canonicalText == "solved"
                for packet in 0..<level.packets.count {
                    let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
                    var rows: [Int] = []
                    var intensities: [Double] = []
                    var gains: [Double] = []
                    for layer in 1...level.layers {
                        for lane in 0..<level.lanes {
                            let n: Int = readout.numerator(layer: layer, lane: lane)
                            guard n > 0 else { continue }
                            let t: Double = Double(n) / Double(readout.denominator(layer: layer))
                            rows.append(layer)
                            intensities.append(t)
                            gains.append(look.beadGain(intensity: t, solved: solved))
                        }
                    }
                    for beat in stride(from: 0, to: look.beatPeriod, by: 8) {
                        var shade: [Double] = []
                        for k in 0..<rows.count {
                            shade.append(Self.luminance(Self.linear(.bead, normal: viewer, toViewer: viewer,
                                                                    look: look, packet: packet,
                                                                    intensity: intensities[k], solved: solved,
                                                                    layer: rows[k], layers: level.layers,
                                                                    beat: beat)))
                        }
                        for i in 0..<rows.count {
                            for j in 0..<rows.count where i != j {
                                let beyond: Bool = gains[i] > gains[j] * swing * (1 + 1e-9)
                                let sameRow: Bool = rows[i] == rows[j] && gains[i] > gains[j]
                                guard beyond || sameRow else { continue }
                                pairs += 1
                                if shade[i] <= shade[j] {
                                    reversed += 1
                                    if reversed <= 10 {
                                        let note: String = "\(level.id) packet \(packet) beat \(beat): "
                                            + "bead \(i) not above bead \(j)"
                                        Issue.record("\(note)")
                                    }
                                }
                            }
                        }
                    }
                }
                scenes += 1
            }
        }
        print("PROBE bead-order scenes=\(scenes) pairs=\(pairs) reversed=\(reversed)")
        #expect(scenes == 200)
        #expect(pairs > 0)
        #expect(reversed == 0, "no pair of beads beyond the shimmer's swing changes order at any beat")
    }

    // MARK: T-R03G0805-017 — digest, table, refusals and governor

    @Test func lookDigestIsPinned() {
        let digest: String = PrismLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == PrismLookTable.standard.digest, "two reads agree")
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
        let table: PrismLookTable = PrismLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, shading constants and four tiers")
        #expect(table.encoded() == lines.joined())
        #expect(table.encoded().hasPrefix("pp-look 1\n"))
        #expect(!table.encoded().contains("\r"), "LF only")
        #expect(LookEncoding.digest(lines) == table.digest, "the digest is the shared encoding's digest of the lines")
        guard lines.count == 6 else { return }
        #expect(lines[0] == LookEncoding.line(["pp-look", "1"]))
        #expect(lines[1] == LookEncoding.constantsLine(PrismShading.canonicalConstants))
        for tier in 0...3 {
            #expect(lines[tier + 2].hasPrefix("\(tier) "), "tier \(tier) line: \(lines[tier + 2])")
            #expect(lines[tier + 2].hasSuffix("\n"))
        }
    }

    @Test func standardTableHoldsTheSpecValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        #expect(PrismLookTable.standard.looks.count == 4)
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            #expect(look.tier == tier)
            #expect(Self.difference(look.light.keyLight, key) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.packetColours == Self.packetColours)
            #expect(look.beadBase == 0.15)
            #expect(look.beadSpan == 0.28)
            #expect(look.solvedGain == 2.5)
            #expect(look.ringCore == 1.05)
            #expect(look.cageTint == 0.8)
            #expect(look.filmThickness == Self.filmThicknesses)
            #expect(look.filmIndex == 1.45)
            #expect(look.filmShare == Self.filmShares[tier])
            #expect(look.sourceCore == 0.15)
            #expect(look.pointerCore == 0.20)
            #expect(look.shimmerLength == 0.35)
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
                #expect(glow.softStart > Self.highestCap)
            } else {
                #expect(look.glow == nil)
            }
        }
        let fields: LookFields = try Self.standardFields()
        #expect(Self.lookRefusal(fields) == nil, "the helper's tier-0 values are valid")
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
        // 1. NaN key intensity: refused by the shared light, mapped by `PrismLook.light` to "light.keyIntensity".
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
        // 2. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared refusal mapped by `PrismLook.glow`.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6))
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 3. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the highest cap 0.25.
        fields = standard
        fields.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                      softStartAbove: 0)
        let softStart: LookError? = Self.lookRefusal(fields)
        #expect(softStart == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (PrismLook init)")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.25) { refused += 1 }
        #expect(Self.glowRefusal(threshold: 0.5, knee: 0.5) == .range(field: "glow.softStart", value: 0.25),
                "soft start at the cap (PrismLook.glow)")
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
        // 6. Source core 1.1.
        fields = standard
        fields.sourceCore = 1.1
        let source: LookError? = Self.lookRefusal(fields)
        #expect(source == .range(field: "sourceCore", value: 1.1))
        #expect(source?.reasonCode == Self.reasonCode)
        if source == .range(field: "sourceCore", value: 1.1) { refused += 1 }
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
        // 8. Backdrop channel 0.06 on quartz (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        fields = standard
        fields.backdrops[0] = try Self.gradient(inner: SIMD3<Double>(0.06, 0.018, 0.030))
        let channel: LookError? = Self.lookRefusal(fields)
        #expect(channel == .range(field: "backdrop.quartz.inner.r", value: 0.06))
        #expect(channel?.reasonCode == Self.reasonCode)
        if channel == .range(field: "backdrop.quartz.inner.r", value: 0.06) { refused += 1 }
        // 9. Packet colour channel 1.2 (magenta's red).
        fields = standard
        fields.packetColours[1] = SIMD3<Double>(1.2, 0.35, 0.85)
        let colour: LookError? = Self.lookRefusal(fields)
        #expect(colour == .range(field: "packetColours", value: 1.2))
        #expect(colour?.reasonCode == Self.reasonCode)
        if colour == .range(field: "packetColours", value: 1.2) { refused += 1 }
        // 10. Film thickness 90 nm.
        fields = standard
        fields.filmThickness[0] = 90
        let film: LookError? = Self.lookRefusal(fields)
        #expect(film == .range(field: "filmThickness", value: 90))
        #expect(film?.reasonCode == Self.reasonCode)
        if film == .range(field: "filmThickness", value: 90) { refused += 1 }
        // A NaN in the look's own fields is refused as a range of that field.
        fields = standard
        fields.beadBase = .nan
        let nanBase: LookError? = Self.lookRefusal(fields)
        var isNaNBase: Bool = false
        if case .range(field: "beadBase", value: let value)? = nanBase { isNaNBase = value.isNaN }
        #expect(isNaNBase, "NaN bead base: got \(String(describing: nanBase))")
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: PrismLookTable = PrismLookTable.standard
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

    // MARK: R03-G08-06 T-R03G0806-010 — the selection highlight

    /// Below this HSV saturation a role counts as grey (frosted 0.053, steel 0.082; every packet colour, gold and the
    /// cage tint lie far above).
    static let greyRoleSaturation: Double = 0.10
    /// The largest HSV saturation of the light a grey role adds.
    static let greyAddedSaturation: Double = 0.25

    /// The HSV saturation (max − min) ÷ max of a colour, 0 for black.
    static func saturation(_ c: SIMD3<Double>) -> Double {
        let high: Double = max(c.x, c.y, c.z)
        guard high > 0 else { return 0 }
        return (high - min(c.x, c.y, c.z)) / high
    }

    /// The cap of a capped class, nil for the uncapped bead and full ring (and the backdrop).
    static func cap(of partClass: PartClass) -> Double? {
        switch partClass {
        case .metal: return PrismShading.metalCap
        case .chamber: return PrismShading.glassCap
        case .pointer, .source, .ringDim, .cageLit: return PrismShading.cap
        case .bead, .ringFull, .backdrop: return nil
        }
    }

    @Test func highlightZeroIsBitEqualToTheUnhighlightedPath() throws {
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.litClasses {
                for normal in [l, viewer, -l, Self.normalized(l + viewer)] {
                    for (packet, dial) in [(0, 0), (2, 3)] {
                        let plain: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                               look: look, packet: packet, intensity: 0.5,
                                                               dial: dial, layers: 3, beat: 7)
                        let encoded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                look: look, packet: packet, intensity: 0.5,
                                                                dial: dial, layers: 3, beat: 7)
                        for gain in [0.0, -1.0, Double.nan, -Double.infinity] {
                            let zero: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                  look: look, packet: packet, intensity: 0.5,
                                                                  dial: dial, layers: 3, beat: 7, highlight: gain)
                            #expect(plain == zero, "tier \(tier) \(partClass) gain \(gain)")
                            let zeroEncoded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                        look: look, packet: packet, intensity: 0.5,
                                                                        dial: dial, layers: 3, beat: 7,
                                                                        highlight: gain)
                            #expect(encoded == zeroEncoded, "tier \(tier) \(partClass) gain \(gain)")
                        }
                    }
                }
            }
        }
    }

    @Test func highlightBrightensEveryClassTowardsItsRoleUnderTheRaisedCap() throws {
        var minimumAdded: Double = Double.infinity
        var saturated: [String] = []
        for tier in 0...3 {
            let look: PrismLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.litClasses {
                for packet in 0...2 {
                    let plain: SIMD3<Double> = Self.linear(partClass, normal: -l, toViewer: viewer, look: look,
                                                           packet: packet, intensity: 1, solved: true)
                    let lit: SIMD3<Double> = Self.linear(partClass, normal: -l, toViewer: viewer, look: look,
                                                         packet: packet, intensity: 1, solved: true, highlight: 0.5)
                    let label: String = "tier \(tier) \(partClass) packet \(packet)"
                    let role: SIMD3<Double> = PrismShading.highlightRole(partClass, look: look, packet: packet)
                    if Self.cap(of: partClass) == nil && Self.luminance(plain + role * 0.5) >= 1 {
                        let peak: Double = max(role.x, role.y, role.z)
                        #expect(lit == role / peak, "\(label): the saturated role")
                        let plainEncoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer,
                                                                     look: look, packet: packet, intensity: 1,
                                                                     solved: true)
                        let litEncoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer,
                                                                   look: look, packet: packet, intensity: 1,
                                                                   solved: true, highlight: 0.5)
                        #expect(Self.difference(litEncoded, plainEncoded) >= 0.05, "\(label): visibly different")
                        saturated.append("\(tier):\(partClass):\(packet)")
                        continue
                    }
                    #expect(Self.luminance(lit) > Self.luminance(plain), "\(label): brighter")
                    if Self.saturation(role) >= Self.greyRoleSaturation {
                        let addedHue: Double = HueReading.hue(lit - plain) ?? 0
                        let roleHue: Double = HueReading.hue(role) ?? 0
                        #expect(HueReading.distance(addedHue, roleHue) <= 15,
                                "\(label): the added light keeps the hue")
                    } else {
                        // A near-grey role (frosted, steel) has no stable hue: the added light stays near grey.
                        #expect(Self.saturation(lit - plain) <= Self.greyAddedSaturation,
                                "\(label): the added light stays near grey (\(Self.saturation(lit - plain)))")
                    }
                    let addedLuminance: Double = Self.luminance(lit) - Self.luminance(plain)
                    if Self.luminance(role) >= 0.10 {
                        #expect(addedLuminance >= 0.05, "\(label): adds \(addedLuminance) ≥ 0.05")
                        minimumAdded = min(minimumAdded, addedLuminance)
                    }
                    if let classCap = Self.cap(of: partClass) {
                        let raised: Double = SelectionHighlight<Int>.raisedCap(classCap)
                        #expect(raised == max(classCap, SelectionHighlight<Int>.cap))
                        #expect(Self.luminance(lit) <= raised + 1e-12, "\(label): within the raised cap")
                    }
                    let encoded: SIMD3<Double> = Self.color(partClass, normal: -l, toViewer: viewer, look: look,
                                                            packet: packet, intensity: 1, solved: true,
                                                            highlight: 0.5)
                    #expect(LightPlane.inUnitRange(encoded), "\(label): \(encoded)")
                }
            }
        }
        print("PROBE prism-highlight-min-added \(minimumAdded) saturated \(saturated)")
    }
}
