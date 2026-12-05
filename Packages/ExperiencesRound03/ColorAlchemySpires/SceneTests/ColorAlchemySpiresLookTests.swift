// ColorAlchemySpiresLookTests — feature R03-G05-05 T-R03G0505-011, 015, 017, 019 and 022 (agent D)
// (FR-R03G0505-001 … 006, 008, 009, 012; SC-R03G0505-003, 004, 006, 007; spec US1 … US5 and edge cases;
// data-model.md; research D3 … D8, D10; contracts/look.md; analyze A1). Checked:
// - T-011, the CPU shading twin `SpireShading`: zero vectors give no NaN; over a 32 × 32 grid of normal and view angles
//   in the key light's plane (0 … π each), on every tier, specular, rim and sheen included, the linear luminance of
//   stone, glass (every hue), tip, rock and the dim beam, emitter and receiver (every hue) stays at or below its cap
//   (every cap ≤ 0.25), and every encoded output lies in 0 … 1; the held beam's sRGB-encoded peak at tier 0 reaches
//   ≥ 0.6 for every hue at a pulse crest; the glass rim (normal ⟂ view) is brighter than its face-on centre; a
//   back-facing light keeps an ambient term > 0; the twin equals the api.md formulas recomputed here from the shared
//   functions; the backdrop equals `RadialGradient.color(at:)` and stays below 0.05 luminance for every q.
// - T-015, segments and codes over the 200 curriculum scenes (100 levels × start and target stacks, tier 0, one
//   `SpireSceneCache` per level): every beam's `SpireBeamUniforms` hues equal [source] + `trace` padded with the last
//   to 7 and the R03-G05-04 beam part's `hues`, its target equals the level's and its cells the line length; every
//   beam copy keeps positions, normals, indices and the tube's uv.y, has uv.x 0 / 0.5 / 1 on tube / emitter /
//   receiver vertices, cap fans at uv.y 0 and 1; `segment(arc:cells:)` of every tube vertex equals min(ring, n);
//   every plinth, fixed and tray vertex carries its research D4 code; `codedParts` agrees with the per-part calls
//   and reports no failure; a beam mesh with a wrong vertex count and a moved disc vertex throw `.codes(part:)`.
// - T-017, states over the same 200 scenes: held[b] = `beamHolds`; allHeld at every target; some start leaves a beam
//   unheld (counted); the twin's dim beam stays ≤ 0.25 and carries no gain term (independent of arc and beat).
// - T-019: every glowing tier's graph validates at 1,290 × 2,796 and 2,048 × 2,732 within the default quota; Reduce
//   Flashing halves the intensity and appends the flash limit; tier 3 has no graph; over one beat period (480) the
//   shared gain and the twin's held beam change per frame by at most `TravellingWave.maxStep` (times the hue channel)
//   at a fixed position; at tier 3 there is no travelling pulse (the gain does not depend on the position).
// - T-022: the look digest is pinned (`PROBE look-digest <hex>`; fails while the constant is "RECORD"); the encoding's
//   header, constants line and tier lines; `look(tier: 4)` is refused; at least 6 invalid settings are refused with
//   their exact errors and "r3-g05.look"; the governor's levels are tiers and a slow trace from tier 0 reaches tier 1
//   at frame 30.
// Explicit types, plain loops, no randomness, no time assertion, no rendering.
//
// Expected disc codes are derived here, not from `SpireDiscCodes`: `Mesh.merged` concatenates in order and the
// R03-G05-04 parts merge base, discs bottom first (and the tip) or, for the tray, per slot its pad then its discs, so
// the code of every vertex follows from the vertex counts of the shared shapes (`Mesh.extrusion` of the base outline
// and of each kind's (k + 3)-gon with caps, `Mesh.revolution` of the tip profile) and the stacks: base and pads 0,
// disc of kind k → k + 1, tip 7. This checks every vertex (so the counts per code too) and agrees with the
// position rule of research D4 by the R03-G05-04 layout (base y 0 … 0.10, disc slot i within 0.08 of 0.20 + 0.20 i,
// tip ≥ 0.02 above the top disc, tray pads below y 0.06, tray discs from 0.06).
//
// Luminance conventions (as Harmonic Archipelago, R03-G04-05): caps are applied in linear light before the fit and
// encode, so they are measured on `SpireShading.linear`; the held beam peak is a target of the sRGB-encoded colour,
// measured as Rec. 709 luminance of the encoded channels of `.color`.
//
// API assumptions beyond api.md (each call of an assumed shape goes through one helper below):
// - `.codes(part:)` names the part "<kind> <index>" (as `codedParts`' failures and the scene's `.mesh(part:)`).
// - `SpireDiscCodes.coded` keeps uv.y (it writes uv.x only).
// - The pulse + rhythm sum of 0.85 cannot be built within both ranges (0.5 + 0.3 = 0.8 at most), so with 0.5 + 0.35
//   the order of research D7 (ranges before the cross-field rule) gives `.range(field: "rhythmAmplitude", value:
//   0.35)`; a sum-first implementation's `.range(field: "amplitudeSum", value: 0.85)` is accepted too.
// - A NaN key intensity is refused by the shared `LitLight` before a look exists (the look takes a built light);
//   `SpireLook.light(…)` maps it to `.range(field: "light.keyIntensity", value: NaN)`.
// - The disc-code refusals follow the stricter rules the lead accepted as I3 (agent C's `SpireDiscCodes`): base y
//   within 0 … 0.10, tip vertices 0.01 … 0.32 above the top disc's top, a tray vertex in the 0.04 … 0.06 band refused
//   (no code 0 there), a disc kind outside 0 … 5 and a uv count other than the vertex count refused;
//   `SpireBeamShading.segment` gives 0 for cells < 1 or a non-finite arc.
// - tasks.md T-019 says "at tier 3 the gain is constant over the period"; tier 3 keeps rhythm 0.08 (data-model.md), so
//   the gain still breathes with the beat. Checked instead: no travelling pulse at tier 3 (pulse amplitude 0, the gain
//   equal at every position for each beat) and its range core · (1 ± rhythm).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreTestSupport
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreParameters
import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

/// The look tests of Color Alchemy Spires (R03-G05-05): shading twin, segments and disc codes, beam states, glow and
/// pulse, digest, refusals and governor.
@Suite struct ColorAlchemySpiresLookTests {
    typealias LookError = SpireLookError
    typealias Level = ColorAlchemySpiresLevel
    typealias Snapshot = SpireSceneSnapshot
    typealias Entry = SpireCurriculumEntry
    typealias PartClass = SpirePartClass

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g05.look"
    /// The pinned digest of `SpireLookTable.standard` (T-R03G0505-023 pins it after two agreeing host runs; re-pinned
    /// with the sheen edge power, research I7).
    static let pinnedDigest: String = "6bb8f349856885ba8492c2c8f66d74297c0b0f1b7cf6814acde65aa6f4e18e31"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 32
    /// The highest non-emissive cap (clarification 3) and the glow's soft-start floor.
    static let highestCap: Double = 0.25
    /// The comparison tolerance of the twin against its formulas.
    static let twinTolerance: Double = 1e-12
    /// The hue steps of the wheel.
    static let hues: [Int] = Array(0..<12)
    /// The beam uniform array length.
    static let uniformHues: Int = 7
    /// The pulse, rhythm and film strengths of tiers 0 … 3 (data-model.md).
    static let pulseAmplitudes: [Double] = [0.20, 0.20, 0.15, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    static let filmStrengths: [Double] = [0.35, 0.35, 0.20, 0]
    /// The glow intensities, radii and qualities of tiers 0 … 2 (data-model.md).
    static let glowIntensities: [Double] = [1.0, 0.9, 0.8]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    /// The standard backdrop (data-model.md).
    static let backdropInner: SIMD3<Double> = SIMD3<Double>(0.030, 0.020, 0.045)
    static let backdropOuter: SIMD3<Double> = SIMD3<Double>(0.004, 0.003, 0.008)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The R03-G05-04 shapes the expected codes are counted from (research D2 there): the cut-square base outline,
    /// the tip profile, the disc circumradius; radii do not change vertex counts.
    static let tipProfile: [Vec2] = [Vec2(0, 0), Vec2(0.18, 0), Vec2(0, 0.30)]
    static let discRadius: Double = 0.34

    // MARK: Helpers — colour

    /// The twin's sRGB colour (the only call of `SpireShading.color`).
    static func color(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: SpireLook,
                      hue: Int = 0, arc: Double = 0, beat: Int = 0, held: Bool = false) -> SIMD3<Double> {
        SpireShading.color(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc, beat: beat,
                           held: held)
    }

    /// The twin's linear colour before the fit and encode (the only call of `SpireShading.linear`).
    static func linear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: SpireLook,
                       hue: Int = 0, arc: Double = 0, beat: Int = 0, held: Bool = false) -> SIMD3<Double> {
        SpireShading.linear(partClass, normal: normal, toViewer: toViewer, look: look, hue: hue, arc: arc, beat: beat,
                            held: held)
    }

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: SIMD3<Double>) -> Double {
        0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
    }

    /// Rec. 709 luminance of the sRGB-encoded channels themselves (the peak measure).
    static func encodedLuminance(_ encoded: SIMD3<Double>) -> Double {
        0.2126 * encoded.x + 0.7152 * encoded.y + 0.0722 * encoded.z
    }

    /// The largest channel difference of two colours.
    static func difference(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The unit vector of `v`, or the zero vector below `LitShading.zeroLengthSquared`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.normalized(v, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        LightPlane.perpendicular(to: l, zeroBelow: LitShading.zeroLengthSquared)
    }

    /// The angle of grid index `i`: π · i / 31 (front and back of the light).
    static func gridAngle(_ i: Int) -> Double {
        LightPlane.gridAngle(i, span: Double.pi, count: gridSize)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> SpireLook {
        try SpireLookTable.standard.look(tier: tier)
    }

    /// The pulse crest of `look`: arc = length ÷ 2 and beat = P ÷ 4, where both sines of the gain are 1.
    static func crest(_ look: SpireLook) -> (arc: Double, beat: Int) {
        (arc: look.pulseLength * 0.5, beat: look.beatPeriod / 4)
    }

    /// The shared travelling-wave gain of `look` at arc fraction `s` and `beat`.
    static func sharedGain(_ look: SpireLook, s: Double, beat: Int) -> Double {
        TravellingWave.gain(core: look.beamCore, wave: look.pulseAmplitude, length: look.pulseLength,
                            rhythm: look.rhythmAmplitude, position: s, beat: beat, period: look.beatPeriod)
    }

    /// The shared per-frame gain bound of `look`.
    static func sharedBound(_ look: SpireLook) -> Double {
        TravellingWave.maxStep(core: look.beamCore, wave: look.pulseAmplitude, length: look.pulseLength,
                               rhythm: look.rhythmAmplitude, period: look.beatPeriod)
    }

    /// The linear wheel colour of hue step `hue` (wrapped into 0 … 11).
    static func wheel(_ hue: Int) -> SIMD3<Double> {
        HueWheel.z12.linear(step: Double(((hue % 12) + 12) % 12))
    }

    /// The api.md formula of every class, recomputed here from the shared functions (the twin's reference).
    static func expectedLinear(_ partClass: PartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                               look: SpireLook, hue: Int, arc: Double, beat: Int, held: Bool) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        let h: SIMD3<Double> = wheel(hue)
        let cosTheta: Double = min(max((normalized(normal) * normalized(toViewer)).sum(), 0), 1)
        switch partClass {
        case .stone:
            return LitShading.capLuminance(SpireShading.stoneColor * SpireShading.stoneAlbedo * base + spec,
                                           cap: SpireShading.stoneCap)
        case .glass:
            let tint: SIMD3<Double> = SpireShading.glassWhite + (h - SpireShading.glassWhite) * look.glassTint
            let rim: Double = (try? SurfaceShading.rimEmission(normal: normal, toViewer: toViewer,
                                                               power: look.glassRimPower,
                                                               intensity: look.glassRimIntensity)) ?? 0
            var film: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
            if look.filmStrength > 0 {
                film = (try? SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: look.filmThickness,
                                                     filmIndex: look.filmIndex)) ?? SIMD3<Double>(0, 0, 0)
            }
            let sum: SIMD3<Double> = tint * SpireShading.glassAlbedo * base + spec + tint * rim
                + film * (look.filmStrength * Foundation.pow(1 - cosTheta, SpireShading.sheenEdgePower))
            return LitShading.capLuminance(sum, cap: SpireShading.glassCap)
        case .tip:
            return LitShading.capLuminance(SpireShading.tipColor * SpireShading.tipAlbedo * base + spec,
                                           cap: SpireShading.tipCap)
        case .rock:
            return LitShading.capLuminance(SpireShading.rockColor * SpireShading.rockAlbedo * base + spec,
                                           cap: SpireShading.rockCap)
        case .beam, .emitter, .receiver:
            if held {
                let position: Double = partClass == .beam ? arc : (partClass == .emitter ? 0 : 1)
                return h * SpireShading.beamAlbedo * base + h * sharedGain(look, s: position, beat: beat)
            }
            return LitShading.capLuminance(h * (SpireShading.beamAlbedo * base + SpireShading.dimLevel) + spec,
                                           cap: SpireShading.dimCap)
        }
    }

    /// The linear luminance cap of a non-emissive class (dim beams use `dimCap`).
    static func cap(of partClass: PartClass) -> Double {
        switch partClass {
        case .stone: return SpireShading.stoneCap
        case .glass: return SpireShading.glassCap
        case .tip: return SpireShading.tipCap
        case .rock: return SpireShading.rockCap
        case .beam, .emitter, .receiver: return SpireShading.dimCap
        }
    }

    // MARK: Helpers — refusals

    /// The standard light of data-model.md with an optional key intensity.
    static func light(keyIntensity: Double = 0.9) throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: keyIntensity,
                     ambientSky: SIMD3<Double>(0.10, 0.11, 0.14), ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                     specularPower: 48, specularIntensity: 0.35)
    }

    /// The standard backdrop built directly with the shared type (its own range is 0 … 1 per channel).
    static func gradient(inner: SIMD3<Double> = backdropInner) throws(RadialGradientError) -> RadialGradient {
        try RadialGradient(inner: inner, outer: backdropOuter, radius: backdropRadius, falloff: backdropFalloff)
    }

    /// The tier-0 look of data-model.md with fields changed (the only call of the look initializer).
    static func makeLook(tier: Int = 0, light: LitLight, glassRimPower: Double = 2.5, filmIndex: Double = 1.45,
                         pulseAmplitude: Double = 0.20, rhythmAmplitude: Double = 0.10, beatPeriod: Int = 480,
                         backdrop: RadialGradient, glow: GlowSetting?) throws(LookError) -> SpireLook {
        try SpireLook(tier: tier, light: light, glassRimPower: glassRimPower, glassRimIntensity: 0.35, glassTint: 0.7,
                      filmThickness: 420, filmIndex: filmIndex, filmStrength: 0.35, beamCore: 1.6, pulseLength: 0.25,
                      pulseAmplitude: pulseAmplitude, rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod,
                      backdrop: backdrop, glow: glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, light: LitLight, glassRimPower: Double = 2.5, filmIndex: Double = 1.45,
                            pulseAmplitude: Double = 0.20, rhythmAmplitude: Double = 0.10, beatPeriod: Int = 480,
                            backdrop: RadialGradient, glow: GlowSetting?) -> LookError? {
        do {
            _ = try makeLook(tier: tier, light: light, glassRimPower: glassRimPower, filmIndex: filmIndex,
                             pulseAmplitude: pulseAmplitude, rhythmAmplitude: rhythmAmplitude,
                             beatPeriod: beatPeriod, backdrop: backdrop, glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `SpireLook.glow`, or nil when it succeeds.
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                            quality: Int = 0) -> LookError? {
        do {
            _ = try SpireLook.glow(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `SpireLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try SpireLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog and shapes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<SpireCurriculum, SpireCurriculumError> {
        do {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> SpireCurriculum {
        try loaded.get()
    }

    /// The regular n-gon of circumradius `r` (any start angle: only its vertex count is used).
    static func polygon(_ n: Int, _ r: Double) -> [Vec2] {
        var points: [Vec2] = []
        for j in 0..<n {
            let angle: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / Double(n)
            points.append(Vec2(r * cos(angle), r * sin(angle)))
        }
        return points
    }

    /// The vertex count of a capped `Mesh.extrusion` of `outline` (−1 when it does not build).
    static func extrusionCount(_ outline: [Vec2]) -> Int {
        do {
            return try Mesh.extrusion(outline: outline, depth: 0.1, caps: true).positions.count
        } catch {
            return -1
        }
    }

    /// The capped extrusion vertex counts of the n-gons, index n (0 for n < 3).
    static let prismCounts: [Int] = buildPrismCounts()

    /// Builds `prismCounts` for n = 0 … 8.
    static func buildPrismCounts() -> [Int] {
        var counts: [Int] = []
        for n in 0...8 { counts.append(n < 3 ? 0 : extrusionCount(polygon(n, discRadius))) }
        return counts
    }

    /// The vertex count of the cut-square base (the R03-G05-04 outline, extruded with caps).
    static let baseCount: Int = extrusionCount(ColorAlchemySpiresSceneCompiler.baseOutline)

    /// The vertex count of the prism of tray kind `kind` (kind + 3 sides).
    static func discCount(_ kind: Int) -> Int {
        let n: Int = kind + 3
        return n >= 0 && n < prismCounts.count ? prismCounts[n] : -1
    }

    /// The detail row `row`, or row 0 when it is missing.
    static func detail(_ row: Int) -> SpireSceneDetail {
        let table: [SpireSceneDetail] = SpireSceneDetail.table
        return row >= 0 && row < table.count ? table[row] : table[0]
    }

    /// The tip revolution's vertex count of detail row `row` (−1 when it does not build).
    static func tipCount(_ row: Int) -> Int {
        do {
            return try Mesh.revolution(profile: tipProfile, segments: detail(row).revolutionSegments).positions.count
        } catch {
            return -1
        }
    }

    /// The end sphere's vertex count of detail row `row` (−1 when it does not build).
    static func sphereCount(_ row: Int) -> Int {
        do {
            return try Mesh.sphere(centre: Vec3(0, 0, 0), radius: 0.10,
                                   segments: detail(row).sphereSegments).positions.count
        } catch {
            return -1
        }
    }

    /// The cell count n of beam `beam`'s line: columns for a row beam, rows for a column beam.
    static func cells(_ level: Level, beam: Int) -> Int {
        level.beams[beam].axis == .row ? level.columns : level.rows
    }

    /// [source] + `trace` of beam `beam` as raw hue steps (n + 1 values).
    static func traceHues(_ level: Level, stacks: SpireStacks, beam: Int) -> [Int] {
        var hues: [Int] = [level.beams[beam].source.rawValue]
        for hue in ColorAlchemySpiresField.trace(level, stacks: stacks, beam: beam) { hues.append(hue.rawValue) }
        return hues
    }

    /// `hues` padded with its last value to `uniformHues` entries.
    static func padded(_ hues: [Int]) -> [Int] {
        var result: [Int] = hues
        while result.count < uniformHues, let last = result.last { result.append(last) }
        return result
    }

    /// The expected code of every vertex of a plinth, fixed or tray part, in merge order (see the file header); nil
    /// for any other kind.
    static func expectedCodes(_ part: SpireScenePart, level: Level, stacks: SpireStacks, row: Int) -> [Int]? {
        var codes: [Int] = []
        switch part.kind {
        case .plinth, .fixed:
            guard part.index >= 0, part.index < stacks.cells.count, part.index < level.cells.count else { return nil }
            let stack: [Int] = part.kind == .plinth ? stacks.cells[part.index] : level.cells[part.index].stack
            codes += [Int](repeating: 0, count: max(baseCount, 0))
            for kind in stack { codes += [Int](repeating: kind + 1, count: max(discCount(kind), 0)) }
            if part.kind == .fixed { codes += [Int](repeating: 7, count: max(tipCount(row), 0)) }
        case .tray:
            let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: stacks)
            for kind in 0..<level.tray.count {
                codes += [Int](repeating: 0, count: max(discCount(kind), 0))
                let count: Int = kind < left.count ? max(0, left[kind]) : 0
                for _ in 0..<count { codes += [Int](repeating: kind + 1, count: max(discCount(kind), 0)) }
            }
        case .rock, .beam:
            return nil
        }
        return codes
    }

    /// The disc-coded copy (the only call of `SpireDiscCodes.coded`).
    static func discCoded(_ part: SpireScenePart, _ level: Level, _ stacks: SpireStacks) throws(LookError) -> Mesh {
        try SpireDiscCodes.coded(part, level: level, stacks: stacks)
    }

    /// The beam-coded copy (the only call of `SpireBeamShading.coded`).
    static func beamCoded(_ part: SpireScenePart, cells: Int, sides: Int) throws(LookError) -> Mesh {
        try SpireBeamShading.coded(part, cells: cells, sides: sides)
    }

    /// The part of `kind` and `index` in `parts`, or nil.
    static func part(_ parts: [SpireScenePart], _ kind: SpirePartKind, _ index: Int) -> SpireScenePart? {
        for candidate in parts where candidate.kind == kind && candidate.index == index { return candidate }
        return nil
    }

    /// `snapshot` with `replacement` in place of the part of the same kind and index.
    static func replacing(_ snapshot: Snapshot, with replacement: SpireScenePart) -> Snapshot {
        var parts: [SpireScenePart] = []
        for candidate in snapshot.parts {
            if candidate.kind == replacement.kind && candidate.index == replacement.index {
                parts.append(replacement)
            } else {
                parts.append(candidate)
            }
        }
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, stacks: snapshot.stacks, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, vertexCount: snapshot.vertexCount,
                        drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre,
                        boundsRadius: snapshot.boundsRadius)
    }

    /// True when `error` is `.codes(part: name)`.
    static func isCodes(_ error: LookError?, part name: String) -> Bool {
        if case .codes(part: let found)? = error { return found == name }
        return false
    }

    // MARK: Helpers — the 200-scene sweep

    /// What one (level, stacks) of the sweep showed, without its meshes.
    struct SweepRecord: Sendable {
        /// "<id> <start|target>".
        let label: String
        let isTarget: Bool
        /// The compile error, or nil.
        let failure: String?
        /// The first segment and code problems found (at most 8), empty when the scene is correct.
        let problems: [String]
        /// The first state problems found (at most 8), empty when the states are correct.
        let stateProblems: [String]
        /// Beams, tube vertices and end-sphere vertices checked.
        let beams: Int
        let tubeVertices: Int
        let sphereVertices: Int
        /// Plinth, fixed and tray parts and their vertices checked.
        let plinths: Int
        let fixed: Int
        let trays: Int
        let discVertices: Int
        /// Unheld beams.
        let unheld: Int
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class SweepBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [SweepRecord?]
        init(count: Int) { slots = [SweepRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: SweepRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [SweepRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [SweepRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// The 200 scenes (catalog order; start then target), checked once per process in parallel.
    static let sweep: [SweepRecord] = buildSweep()

    /// Checks the 200 scenes, one job per level (one `SpireSceneCache`, one tier-0 compile per scene).
    static func buildSweep() -> [SweepRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        let entries: [Entry] = curriculum.entries
        let box: SweepBox = SweepBox(count: entries.count * 2)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            var cache: SpireSceneCache = SpireSceneCache(level: entry.level)
            let stackings: [(String, SpireStacks)] = [("start", entry.level.startStacks), ("target", entry.target)]
            for (offset, stacking) in stackings.enumerated() {
                box.set(index * 2 + offset, sweepRecord(entry.level, name: stacking.0, stacks: stacking.1,
                                                        cache: &cache))
            }
        }
        return box.all()
    }

    /// Mutable counters of one sweep record.
    struct Tally {
        var problems: [String] = []
        var stateProblems: [String] = []
        var beams: Int = 0
        var tubeVertices: Int = 0
        var sphereVertices: Int = 0
        var plinths: Int = 0
        var fixed: Int = 0
        var trays: Int = 0
        var discVertices: Int = 0

        mutating func note(_ text: String) {
            if problems.count < 8 { problems.append(text) }
        }

        mutating func noteState(_ text: String) {
            if stateProblems.count < 8 { stateProblems.append(text) }
        }
    }

    /// One (level, stacks): disc codes, beam copies and segments, `codedParts`, uniforms and states.
    static func sweepRecord(_ level: Level, name: String, stacks: SpireStacks,
                            cache: inout SpireSceneCache) -> SweepRecord {
        let label: String = "\(level.id) \(name)"
        let isTarget: Bool = name == "target"
        let snapshot: Snapshot
        do {
            snapshot = try cache.snapshot(stacks: stacks, tier: 0)
        } catch {
            return SweepRecord(label: label, isTarget: isTarget, failure: "compile: \(error)", problems: [],
                               stateProblems: [], beams: 0, tubeVertices: 0, sphereVertices: 0, plinths: 0,
                               fixed: 0, trays: 0, discVertices: 0, unheld: 0)
        }
        var tally: Tally = Tally()
        let sides: Int = detail(snapshot.detailTier).tubeSides
        for original in snapshot.parts {
            let name: String = "\(label) \(original.kind.rawValue) \(original.index)"
            switch original.kind {
            case .plinth, .fixed, .tray:
                checkDiscs(original, level: level, stacks: stacks, row: snapshot.detailTier, name: name,
                           tally: &tally)
            case .rock:
                do {
                    let copy: Mesh = try discCoded(original, level, stacks)
                    if copy != original.mesh { tally.note("\(name): rock changed by the disc codes") }
                } catch {
                    tally.note("\(name): rock refused: \(error)")
                }
            case .beam:
                checkBeam(original, level: level, stacks: stacks, row: snapshot.detailTier, sides: sides,
                          name: name, tally: &tally)
            }
        }
        checkCodedParts(snapshot, level: level, stacks: stacks, sides: sides, label: label, tally: &tally)
        let unheld: Int = checkUniforms(snapshot, level: level, stacks: stacks, isTarget: isTarget, label: label,
                                        tally: &tally)
        return SweepRecord(label: label, isTarget: isTarget, failure: nil, problems: tally.problems,
                           stateProblems: tally.stateProblems, beams: tally.beams, tubeVertices: tally.tubeVertices,
                           sphereVertices: tally.sphereVertices, plinths: tally.plinths, fixed: tally.fixed,
                           trays: tally.trays, discVertices: tally.discVertices, unheld: unheld)
    }

    /// A plinth, fixed or tray copy: unchanged geometry and uv.y, uv.x = code ÷ 8 of the expected code per vertex.
    static func checkDiscs(_ original: SpireScenePart, level: Level, stacks: SpireStacks, row: Int, name: String,
                           tally: inout Tally) {
        switch original.kind {
        case .plinth: tally.plinths += 1
        case .fixed: tally.fixed += 1
        default: tally.trays += 1
        }
        guard let expected = expectedCodes(original, level: level, stacks: stacks, row: row) else {
            tally.note("\(name): no expected codes")
            return
        }
        let a: Mesh = original.mesh
        if expected.count != a.positions.count {
            tally.note("\(name): \(a.positions.count) vertices, the shared shapes give \(expected.count)")
            return
        }
        let c: Mesh
        do {
            c = try discCoded(original, level, stacks)
        } catch {
            tally.note("\(name): refused: \(error)")
            return
        }
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return
        }
        for v in 0..<c.uvs.count {
            let code: Int = expected[v]
            if c.uvs[v].x != Double(code) / 8 {
                tally.note("\(name) vertex \(v) y \(a.positions[v].y): uv.x \(c.uvs[v].x), expected code \(code)")
            }
            if SpireDiscCodes.code(uvx: c.uvs[v].x) != code {
                tally.note("\(name) vertex \(v): code(uvx:) \(SpireDiscCodes.code(uvx: c.uvs[v].x)) ≠ \(code)")
            }
            if c.uvs[v].y != a.uvs[v].y { tally.note("\(name) vertex \(v): uv.y changed") }
        }
        tally.discVertices += c.uvs.count
    }

    /// A beam copy: tube rings (uv.x 0, uv.y kept, segment min(ring, n)), cap fans (0, 0) and (0, 1), the emitter
    /// (0.5, 0) and the receiver (1, 1) of research D5.
    static func checkBeam(_ original: SpireScenePart, level: Level, stacks: SpireStacks, row: Int, sides: Int,
                          name: String, tally: inout Tally) {
        tally.beams += 1
        let b: Int = original.index
        let n: Int = cells(level, beam: b)
        let stride: Int = sides + 1
        let sphere: Int = sphereCount(row)
        let a: Mesh = original.mesh
        let tubeEnd: Int = (n + 2) * stride
        let capsEnd: Int = (n + 4) * stride
        if a.positions.count != capsEnd + 2 * sphere {
            tally.note("\(name): \(a.positions.count) vertices, expected (n + 4)(sides + 1) + 2 · \(sphere)")
            return
        }
        if original.hues != traceHues(level, stacks: stacks, beam: b) {
            tally.note("\(name): part hues \(original.hues) differ from [source] + trace")
        }
        let c: Mesh
        do {
            c = try beamCoded(original, cells: n, sides: sides)
        } catch {
            tally.note("\(name): refused: \(error)")
            return
        }
        if c.positions != a.positions || c.normals != a.normals || c.indices != a.indices {
            tally.note("\(name): positions, normals or indices changed")
            return
        }
        if c.uvs.count != a.uvs.count {
            tally.note("\(name): \(c.uvs.count) uvs for \(a.uvs.count)")
            return
        }
        for v in 0..<c.uvs.count {
            let uv: Vec2 = c.uvs[v]
            if v < tubeEnd {
                let ring: Int = v / stride
                if uv.x != 0 { tally.note("\(name) tube vertex \(v): uv.x \(uv.x)") }
                if uv.y != a.uvs[v].y { tally.note("\(name) tube vertex \(v): uv.y changed") }
                let segment: Int = SpireBeamShading.segment(arc: a.uvs[v].y, cells: n)
                if segment != min(ring, n) {
                    tally.note("\(name) ring \(ring) arc \(a.uvs[v].y): segment \(segment), expected \(min(ring, n))")
                }
                tally.tubeVertices += 1
            } else if v < tubeEnd + stride {
                if uv != Vec2(0, 0) { tally.note("\(name) first cap vertex \(v): \(uv)") }
            } else if v < capsEnd {
                if uv != Vec2(0, 1) { tally.note("\(name) second cap vertex \(v): \(uv)") }
            } else if v < capsEnd + sphere {
                if uv != Vec2(0.5, 0) { tally.note("\(name) emitter vertex \(v): \(uv)") }
                tally.sphereVertices += 1
            } else {
                if uv != Vec2(1, 1) { tally.note("\(name) receiver vertex \(v): \(uv)") }
                tally.sphereVertices += 1
            }
        }
    }

    /// `codedParts` equals the per-part calls (plinth, fixed and tray disc-coded, beams beam-coded with the line's
    /// cells and the row's tube sides, rocks unchanged) and reports no failure.
    static func checkCodedParts(_ snapshot: Snapshot, level: Level, stacks: SpireStacks, sides: Int, label: String,
                                tally: inout Tally) {
        let result: (parts: [SpireScenePart], failures: [String]) = SpireDiscCodes.codedParts(snapshot, level: level)
        if !result.failures.isEmpty { tally.note("\(label): codedParts failures \(result.failures)") }
        if result.parts.count != snapshot.parts.count {
            tally.note("\(label): \(result.parts.count) coded parts for \(snapshot.parts.count)")
            return
        }
        for k in 0..<snapshot.parts.count {
            let original: SpireScenePart = snapshot.parts[k]
            let coded: SpireScenePart = result.parts[k]
            let name: String = "\(label) codedParts \(original.kind.rawValue) \(original.index)"
            if coded.kind != original.kind || coded.index != original.index || coded.role != original.role
                || coded.hues != original.hues {
                tally.note("\(name): kind, index, role or hues changed")
                continue
            }
            let expected: Mesh?
            switch original.kind {
            case .plinth, .fixed, .tray:
                expected = try? discCoded(original, level, stacks)
            case .beam:
                expected = try? beamCoded(original, cells: cells(level, beam: original.index), sides: sides)
            case .rock:
                expected = original.mesh
            }
            if coded.mesh != expected { tally.note("\(name): differs from the per-part copy") }
        }
    }

    /// The beam uniforms against the field: hues, target, cells, held and allHeld; returns the unheld count.
    static func checkUniforms(_ snapshot: Snapshot, level: Level, stacks: SpireStacks, isTarget: Bool, label: String,
                              tally: inout Tally) -> Int {
        let uniforms: SpireBeamUniforms = SpireBeamUniforms(level: level, stacks: stacks)
        if uniforms.beams.count != level.beams.count {
            tally.noteState("\(label): \(uniforms.beams.count) uniforms for \(level.beams.count) beams")
            return 0
        }
        var unheld: Int = 0
        var all: Bool = true
        for b in 0..<level.beams.count {
            let u: SpireBeamUniform = uniforms.beams[b]
            let trace: [Int] = traceHues(level, stacks: stacks, beam: b)
            let n: Int = cells(level, beam: b)
            if u.hues != padded(trace) || u.hues.count != uniformHues {
                tally.note("\(label) beam \(b): hues \(u.hues), expected \(padded(trace))")
            }
            if let beamPart = part(snapshot.parts, .beam, b) {
                if Array(u.hues.prefix(beamPart.hues.count)) != beamPart.hues || beamPart.hues.count != n + 1 {
                    tally.note("\(label) beam \(b): uniform hues \(u.hues) vs part hues \(beamPart.hues)")
                }
            } else {
                tally.note("\(label) beam \(b): no beam part")
            }
            if u.target != level.beams[b].target.rawValue {
                tally.note("\(label) beam \(b): target \(u.target), expected \(level.beams[b].target.rawValue)")
            }
            if u.cells != n { tally.note("\(label) beam \(b): cells \(u.cells), expected \(n)") }
            let holds: Bool = ColorAlchemySpiresField.beamHolds(level, beam: b, stacks: stacks)
            if u.held != holds { tally.noteState("\(label) beam \(b): held \(u.held), beamHolds \(holds)") }
            if !holds {
                unheld += 1
                all = false
            }
        }
        if uniforms.allHeld != all { tally.noteState("\(label): allHeld \(uniforms.allHeld), expected \(all)") }
        if isTarget && !uniforms.allHeld { tally.noteState("\(label): a beam is unheld at the target") }
        return unheld
    }

    // MARK: Classes and constants

    @Test func partClassesHaveTheirRawValuesAndCodes() {
        #expect(PartClass.stone.rawValue == 0)
        #expect(PartClass.glass.rawValue == 1)
        #expect(PartClass.tip.rawValue == 2)
        #expect(PartClass.rock.rawValue == 3)
        #expect(PartClass.beam.rawValue == 4)
        #expect(PartClass.emitter.rawValue == 5)
        #expect(PartClass.receiver.rawValue == 6)
        #expect(PartClass(code: 0) == .stone)
        for code in 1...6 { #expect(PartClass(code: code) == .glass, "code \(code) is glass") }
        #expect(PartClass(code: 7) == .tip)
        #expect(PartClass(code: -1) == .stone, "an unknown code is stone")
        #expect(PartClass(code: 8) == .stone, "an unknown code is stone")
    }

    @Test func codeReadsBackFromUVAndClamps() {
        for code in 0...7 {
            let uvx: Double = Double(code) / 8
            #expect(SpireDiscCodes.code(uvx: uvx) == code, "code \(code)")
            // The GPU reads a Float attribute: the code survives the conversion.
            #expect(SpireDiscCodes.code(uvx: Double(Float(uvx))) == code, "code \(code) through Float")
            #expect(SpireDiscCodes.code(uvx: uvx + 0.05) == code, "code \(code) + 0.4 of a step")
            #expect(SpireDiscCodes.code(uvx: uvx - 0.05) == code, "code \(code) − 0.4 of a step")
        }
        #expect(SpireDiscCodes.code(uvx: -0.5) == 0, "clamped to 0")
        #expect(SpireDiscCodes.code(uvx: 3) == 7, "clamped to 7")
    }

    @Test func shadingConstantsAreTheAgreedValues() {
        #expect(SpireShading.stoneColor == SIMD3<Double>(0.80, 0.86, 1.00))
        #expect(SpireShading.stoneAlbedo == 0.30)
        #expect(SpireShading.stoneCap == 0.18)
        #expect(SpireShading.glassWhite == SIMD3<Double>(0.90, 0.90, 0.95))
        #expect(SpireShading.glassAlbedo == 0.30)
        #expect(SpireShading.glassCap == 0.25)
        #expect(SpireShading.tipColor == SIMD3<Double>(1.00, 0.85, 0.45))
        #expect(SpireShading.tipAlbedo == 0.35)
        #expect(SpireShading.tipCap == 0.25)
        #expect(SpireShading.rockColor == SIMD3<Double>(0.45, 0.40, 0.38))
        #expect(SpireShading.rockAlbedo == 0.25)
        #expect(SpireShading.rockCap == 0.08)
        #expect(SpireShading.beamAlbedo == 0.15)
        #expect(SpireShading.dimLevel == 0.6)
        #expect(SpireShading.dimCap == 0.25)
        for partClass in PartClass.allCases {
            #expect(Self.cap(of: partClass) <= Self.highestCap, "\(partClass): cap ≤ 0.25")
        }
        #expect(SpireLook.softStartAbove == Self.highestCap, "the glow starts above the highest cap")
        #expect(SpireLook.amplitudeSumCap == 0.8)
        #expect(SpireLook.beatPeriodRange == 60...720)
    }

    // MARK: T-R03G0505-011 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let pairs: [(SIMD3<Double>, SIMD3<Double>)] = [(zero, unit), (unit, zero), (zero, zero)]
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            for partClass in PartClass.allCases {
                for (normal, viewer) in pairs {
                    for held in [false, true] {
                        let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                          hue: 5, arc: 0.4, beat: 30, held: held)
                        let l: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer, look: look,
                                                           hue: 5, arc: 0.4, beat: 30, held: held)
                        #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass) n=\(normal) v=\(viewer): \(c)")
                        #expect(LightPlane.isFinite(l),
                                "tier \(tier) \(partClass) linear n=\(normal) v=\(viewer): \(l)")
                    }
                }
            }
        }
    }

    @Test func everyOutputLiesInUnitRangeAndCappedClassesStayAtOrBelowTheirCaps() throws {
        let n: Int = Self.gridSize
        let dimClasses: [PartClass] = [.beam, .emitter, .receiver]
        let fixedClasses: [PartClass] = [.stone, .tip, .rock]
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let top: (arc: Double, beat: Int) = Self.crest(look)
            var outOfRange: Int = 0
            var highest: [Double] = [Double](repeating: 0, count: PartClass.allCases.count)
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for partClass in fixedClasses {
                        let shaded: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look)
                        if !LightPlane.inUnitRange(shaded) {
                            outOfRange += 1
                        }
                        let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                   look: look))
                        highest[partClass.rawValue] = max(highest[partClass.rawValue], y)
                    }
                    for hue in Self.hues {
                        if !LightPlane.inUnitRange(Self.color(.glass, normal: normal, toViewer: viewer, look: look,
                                                              hue: hue)) {
                            outOfRange += 1
                        }
                        let glass: Double = Self.luminance(Self.linear(.glass, normal: normal, toViewer: viewer,
                                                                       look: look, hue: hue))
                        highest[PartClass.glass.rawValue] = max(highest[PartClass.glass.rawValue], glass)
                        for partClass in dimClasses {
                            for held in [false, true] {
                                let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer,
                                                                  look: look, hue: hue, arc: top.arc,
                                                                  beat: top.beat, held: held)
                                if !LightPlane.inUnitRange(c) { outOfRange += 1 }
                            }
                            let dim: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                         look: look, hue: hue, arc: top.arc,
                                                                         beat: top.beat, held: false))
                            highest[partClass.rawValue] = max(highest[partClass.rawValue], dim)
                        }
                    }
                }
            }
            #expect(outOfRange == 0, "tier \(tier): every output lies in 0 … 1")
            for partClass in PartClass.allCases {
                let y: Double = highest[partClass.rawValue]
                #expect(y <= Self.cap(of: partClass) + 1e-9,
                        "tier \(tier) \(partClass)\(partClass.rawValue >= 4 ? " dim" : ""): linear luminance \(y)")
            }
        }
    }

    @Test func twinEqualsTheAgreedFormulas() throws {
        let angles: [Int] = [0, 5, 10, 15, 20, 25, 31]
        let arcs: [Double] = [0, 0.3, 1]
        var worst: Double = 0
        var encodeMismatches: Int = 0
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let beats: [Int] = [0, look.beatPeriod / 4, look.beatPeriod - 1]
            for i in angles {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in angles {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for partClass in PartClass.allCases {
                        for hue in [0, 4, 11, 13, -1] {
                            for arc in arcs {
                                for beat in beats {
                                    for held in [false, true] {
                                        let got: SIMD3<Double> = Self.linear(partClass, normal: normal,
                                                                             toViewer: viewer, look: look, hue: hue,
                                                                             arc: arc, beat: beat, held: held)
                                        let want: SIMD3<Double> = Self.expectedLinear(
                                            partClass, normal: normal, toViewer: viewer, look: look, hue: hue,
                                            arc: arc, beat: beat, held: held)
                                        worst = max(worst, Self.difference(got, want))
                                        let encoded: SIMD3<Double> = Self.color(partClass, normal: normal,
                                                                                toViewer: viewer, look: look,
                                                                                hue: hue, arc: arc, beat: beat,
                                                                                held: held)
                                        let fitted: SIMD3<Double> = LitShading.encode(LitShading.fitted(got))
                                        if Self.difference(encoded, fitted) > Self.twinTolerance {
                                            encodeMismatches += 1
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        print("PROBE look-twin worst=\(worst)")
        #expect(worst <= Self.twinTolerance, "the twin equals the api.md formulas (\(worst))")
        #expect(encodeMismatches == 0, "color = encode(fitted(linear))")
    }

    @Test func heldBeamPeakReachesTheGlowAtTierZeroForEveryHue() throws {
        let n: Int = Self.gridSize
        let look: SpireLook = try Self.look(0)
        let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
        let p: SIMD3<Double> = Self.perpendicular(to: l)
        let top: (arc: Double, beat: Int) = Self.crest(look)
        let crestGain: Double = Self.sharedGain(look, s: top.arc, beat: top.beat)
        #expect(abs(crestGain - look.beamCore * (1 + look.pulseAmplitude + look.rhythmAmplitude)) <= 1e-12,
                "the crest is where both sines are 1")
        var lowest: Double = Double.infinity
        for hue in Self.hues {
            var peak: Double = 0
            for i in 0..<n {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in 0..<n {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    let c: SIMD3<Double> = Self.color(.beam, normal: normal, toViewer: viewer, look: look, hue: hue,
                                                      arc: top.arc, beat: top.beat, held: true)
                    peak = max(peak, Self.encodedLuminance(c))
                }
            }
            #expect(peak >= 0.6, "hue \(hue): held beam peak \(peak) ≥ 0.6 (sRGB-encoded)")
            lowest = min(lowest, peak)
        }
        print("PROBE look-peak beam lowest-hue-peak=\(lowest)")
    }

    @Test func glassRimIsBrighterThanItsFaceOnCentre() throws {
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            // The rim normal ⟂ the view and ⟂ the light (no diffuse on either sample), facing up rather than down.
            var rimNormal: SIMD3<Double> = Self.normalized(LightPlane.cross(l, viewer))
            if rimNormal.z < 0 { rimNormal = -rimNormal }
            for hue in Self.hues {
                let rim: Double = Self.luminance(Self.linear(.glass, normal: rimNormal, toViewer: viewer, look: look,
                                                             hue: hue))
                let face: Double = Self.luminance(Self.linear(.glass, normal: viewer, toViewer: viewer, look: look,
                                                              hue: hue))
                #expect(rim > face, "tier \(tier) hue \(hue): rim \(rim) > face-on \(face)")
            }
        }
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                for held in [false, true] {
                    let c: SIMD3<Double> = Self.color(partClass, normal: normal, toViewer: viewer, look: look,
                                                      hue: 7, arc: 0.3, held: held)
                    let y: Double = Self.luminance(Self.linear(partClass, normal: normal, toViewer: viewer,
                                                               look: look, hue: 7, arc: 0.3, held: held))
                    #expect(LightPlane.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                    #expect(y > 0, "tier \(tier) \(partClass) held \(held): the ambient term remains")
                }
            }
        }
    }

    @Test func backdropIsTheSharedRadialGradientAndStaysDark() throws {
        var qs: [Double] = [-0.5, Double.nan, Double.infinity, 3]
        for k in 0...60 { qs.append(Double(k) / 40) }
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            #expect(look.backdrop.inner == Self.backdropInner, "tier \(tier): inner")
            #expect(look.backdrop.outer == Self.backdropOuter, "tier \(tier): outer")
            #expect(look.backdrop.radius == Self.backdropRadius)
            #expect(look.backdrop.falloff == Self.backdropFalloff)
            for q in qs {
                let got: SIMD3<Double> = SpireShading.backdrop(q: q, look: look)
                #expect(got == look.backdrop.color(at: q), "tier \(tier) q \(q): the shared gradient")
                #expect(Self.luminance(got) < 0.05, "tier \(tier) q \(q): backdrop luminance \(Self.luminance(got))")
                let encoded: SIMD3<Double> = SpireShading.backdropColor(q: q, look: look)
                #expect(Self.difference(encoded, LitShading.encode(got)) <= Self.twinTolerance,
                        "tier \(tier) q \(q): sRGB encode of the backdrop")
                #expect(LightPlane.inUnitRange(encoded))
                if q.isFinite {
                    // mix(inner, outer, clamp(q ÷ radius, 0, 1)^falloff), recomputed (spec §Backdrop).
                    let t: Double = pow(min(max(q / Self.backdropRadius, 0), 1), Self.backdropFalloff)
                    let want: SIMD3<Double> = Self.backdropInner + (Self.backdropOuter - Self.backdropInner) * t
                    #expect(Self.difference(got, want) <= Self.twinTolerance, "tier \(tier) q \(q): formula")
                }
            }
        }
    }

    // MARK: T-R03G0505-015 — segments, beam copies and disc codes

    @Test func segmentsAndCodesFollowTheFieldOverTheCurriculum() throws {
        _ = try Self.catalog()
        #expect(Self.baseCount == 48, "the cut-square base: 8 outline points, 6 · 8 vertices")
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200, "100 levels × start and target")
        var failed: Int = 0
        var beams: Int = 0
        var tube: Int = 0
        var spheres: Int = 0
        var plinths: Int = 0
        var fixed: Int = 0
        var trays: Int = 0
        var discs: Int = 0
        for record in records {
            if let failure = record.failure {
                failed += 1
                Issue.record("\(record.label): \(failure)")
                continue
            }
            for problem in record.problems { Issue.record("\(problem)") }
            beams += record.beams
            tube += record.tubeVertices
            spheres += record.sphereVertices
            plinths += record.plinths
            fixed += record.fixed
            trays += record.trays
            discs += record.discVertices
        }
        print("PROBE segment-sweep scenes=\(records.count) beams=\(beams) vertices=\(tube + spheres) "
              + "tube=\(tube) spheres=\(spheres) plinths=\(plinths) fixed=\(fixed) trays=\(trays) "
              + "disc-vertices=\(discs)")
        #expect(failed == 0)
        #expect(beams > 0 && tube > 0 && spheres > 0, "beams were checked")
        #expect(plinths > 0 && fixed > 0 && trays == 200 - failed, "plinths, fixed spires and every tray checked")
    }

    @Test func segmentOfTheRingArcs() {
        // Ring i of a line of n cells sits at arc (0.75 + (i − 1)) ÷ (n + 0.5) for 1 ≤ i ≤ n, 0 and 1 at the ends.
        for n in 2...6 {
            let total: Double = Double(n) + 0.5
            #expect(SpireBeamShading.segment(arc: 0, cells: n) == 0)
            #expect(SpireBeamShading.segment(arc: 1, cells: n) == n)
            for i in 1...n {
                let arc: Double = (0.75 + Double(i - 1)) / total
                #expect(SpireBeamShading.segment(arc: arc, cells: n) == i, "n \(n) ring \(i)")
                let before: Double = (0.75 + Double(i - 1) - 0.01) / total
                #expect(SpireBeamShading.segment(arc: before, cells: n) == i - 1, "n \(n) just before ring \(i)")
            }
            #expect(SpireBeamShading.segment(arc: Double.nan, cells: n) == 0, "a non-finite arc counts as 0")
            #expect(SpireBeamShading.segment(arc: Double.infinity, cells: n) == 0, "a non-finite arc counts as 0")
        }
        #expect(SpireBeamShading.segment(arc: 0.5, cells: 0) == 0, "cells below 1 give 0")
        #expect(SpireBeamShading.segment(arc: 0.5, cells: -3) == 0, "cells below 1 give 0")
    }

    @Test func beamTurnsAreTheTrayTransfers() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        for entry in curriculum.entries {
            let level: Level = entry.level
            var expected: [Int] = []
            for kind in 0..<6 {
                expected.append(kind < level.tray.count ? ((level.tray[kind].transfer % 12) + 12) % 12 : 0)
            }
            #expect(SpireBeamUniforms.turns(level) == expected, "\(level.id): turns")
        }
    }

    @Test func wrongBeamVertexCountIsRefused() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        let entry: Entry = curriculum.entries[80]
        let level: Level = entry.level
        let snapshot: Snapshot = try ColorAlchemySpiresSceneCompiler.compile(level, stacks: entry.target, tier: 0)
        let beam: SpireScenePart = try #require(Self.part(snapshot.parts, .beam, 0))
        let n: Int = Self.cells(level, beam: 0)
        let sides: Int = Self.detail(snapshot.detailTier).tubeSides
        let good: Mesh = try Self.beamCoded(beam, cells: n, sides: sides)
        #expect(good.positions == beam.mesh.positions, "the right count codes")
        // One vertex short: an odd remainder after the tube.
        var short: Mesh = beam.mesh
        short.positions.removeLast()
        short.normals.removeLast()
        short.uvs.removeLast()
        var shortIndices: [UInt32] = []
        let limit: UInt32 = UInt32(short.positions.count)
        var t: Int = 0
        while t + 2 < beam.mesh.indices.count {
            let a: UInt32 = beam.mesh.indices[t], b: UInt32 = beam.mesh.indices[t + 1]
            let c: UInt32 = beam.mesh.indices[t + 2]
            if a < limit && b < limit && c < limit { shortIndices += [a, b, c] }
            t += 3
        }
        short.indices = shortIndices
        // The tube alone: no sphere vertices (a zero remainder).
        let tubeCount: Int = (n + 4) * (sides + 1)
        var tubeOnly: Mesh = beam.mesh
        tubeOnly.positions = Array(beam.mesh.positions.prefix(tubeCount))
        tubeOnly.normals = Array(beam.mesh.normals.prefix(tubeCount))
        tubeOnly.uvs = Array(beam.mesh.uvs.prefix(tubeCount))
        var tubeIndices: [UInt32] = []
        let tubeLimit: UInt32 = UInt32(tubeCount)
        t = 0
        while t + 2 < beam.mesh.indices.count {
            let a: UInt32 = beam.mesh.indices[t], b: UInt32 = beam.mesh.indices[t + 1]
            let c: UInt32 = beam.mesh.indices[t + 2]
            if a < tubeLimit && b < tubeLimit && c < tubeLimit { tubeIndices += [a, b, c] }
            t += 3
        }
        tubeOnly.indices = tubeIndices
        // A uv array one short of the vertices.
        var fewUVs: Mesh = beam.mesh
        fewUVs.uvs.removeLast()
        var refusals: [LookError] = []
        for mesh in [short, tubeOnly, fewUVs] {
            let broken: SpireScenePart = SpireScenePart(kind: .beam, index: 0, role: beam.role, mesh: mesh,
                                                        hues: beam.hues)
            do throws(LookError) {
                _ = try Self.beamCoded(broken, cells: n, sides: sides)
                Issue.record("a beam of \(mesh.positions.count) vertices was coded")
            } catch {
                refusals.append(error)
            }
        }
        #expect(refusals.count == 3)
        for refusal in refusals {
            #expect(Self.isCodes(refusal, part: "beam 0"), "refused with .codes(part: \"beam 0\"): got \(refusal)")
            #expect(refusal.reasonCode == Self.reasonCode)
        }
    }

    @Test func movedDiscVertexIsRefused() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        // The first plinth holding a disc and the first fixed spire of the curriculum at the target stacks.
        var checked: [SpirePartKind] = []
        for wanted in [SpirePartKind.plinth, .fixed] {
            var found: (Entry, Snapshot, SpireScenePart)? = nil
            for entry in curriculum.entries where found == nil {
                for cell in 0..<entry.level.cells.count where found == nil {
                    let shape: SpireCell = entry.level.cells[cell]
                    let holdsDisc: Bool = shape.kind == .plinth ? !entry.target.cells[cell].isEmpty
                        : !shape.stack.isEmpty
                    guard holdsDisc, (shape.kind == .plinth && wanted == .plinth)
                            || (shape.kind == .fixed && wanted == .fixed) else { continue }
                    let snapshot: Snapshot = try ColorAlchemySpiresSceneCompiler.compile(entry.level,
                                                                                        stacks: entry.target, tier: 0)
                    if let part = Self.part(snapshot.parts, wanted, cell) { found = (entry, snapshot, part) }
                }
            }
            let (entry, snapshot, original): (Entry, Snapshot, SpireScenePart) = try #require(found,
                                                                                            "a \(wanted) part")
            let name: String = "\(wanted.rawValue) \(original.index)"
            _ = try Self.discCoded(original, entry.level, entry.target)
            // A vertex at y 0.11: above the base (≤ 0.10), 0.09 from the first slot centre, never the tip.
            var moved: Mesh = original.mesh
            moved.positions[0] = Vec3(moved.positions[0].x, 0.11, moved.positions[0].z)
            let bad: SpireScenePart = SpireScenePart(kind: wanted, index: original.index, role: original.role,
                                                     mesh: moved)
            var refusal: LookError? = nil
            do throws(LookError) {
                _ = try Self.discCoded(bad, entry.level, entry.target)
                Issue.record("\(name): a moved vertex was coded")
            } catch {
                refusal = error
            }
            #expect(Self.isCodes(refusal, part: name), "\(name): got \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode)
            // The whole part shifted up 0.01: `codedParts` reports that part only and keeps it with code 0.
            let shifted: SpireScenePart = SpireScenePart(kind: wanted, index: original.index, role: original.role,
                                                         mesh: original.mesh.translated(by: Vec3(0, 0.01, 0)))
            let result: (parts: [SpireScenePart], failures: [String]) = SpireDiscCodes.codedParts(
                Self.replacing(snapshot, with: shifted), level: entry.level)
            #expect(result.failures == [name], "\(name): failures \(result.failures)")
            #expect(result.parts.count == snapshot.parts.count, "every part is still present")
            if let kept = Self.part(result.parts, wanted, original.index) {
                #expect(kept.mesh.positions == shifted.mesh.positions, "\(name): the mesh is kept")
                var nonZero: Int = 0
                for uv in kept.mesh.uvs where uv.x != 0 { nonZero += 1 }
                #expect(nonZero == 0, "\(name): uv.x 0 on every vertex of a failing part")
            } else {
                Issue.record("\(name): missing from codedParts")
            }
            checked.append(wanted)
        }
        #expect(checked == [.plinth, .fixed])
        #expect(LookError.codes(part: "plinth 0").reasonCode == Self.reasonCode)
    }

    /// The first part of `kind` in catalog order at the target stacks that holds a disc (any tray part), with its
    /// level, stacks and snapshot; nil when the curriculum has none.
    static func firstPart(_ kind: SpirePartKind,
                          _ curriculum: SpireCurriculum) throws -> (Entry, Snapshot, SpireScenePart)? {
        for entry in curriculum.entries {
            var wanted: Int? = kind == .tray ? 0 : nil
            for cell in 0..<entry.level.cells.count where wanted == nil {
                let shape: SpireCell = entry.level.cells[cell]
                if kind == .plinth && shape.kind == .plinth && !entry.target.cells[cell].isEmpty { wanted = cell }
                if kind == .fixed && shape.kind == .fixed && !shape.stack.isEmpty { wanted = cell }
            }
            guard let index = wanted else { continue }
            let snapshot: Snapshot = try ColorAlchemySpiresSceneCompiler.compile(entry.level, stacks: entry.target,
                                                                                tier: 0)
            if let found = part(snapshot.parts, kind, index) { return (entry, snapshot, found) }
        }
        return nil
    }

    /// The refusal of `SpireDiscCodes.coded` for `mesh` in place of `original`'s, or nil when it codes.
    static func discRefusal(_ original: SpireScenePart, mesh: Mesh, level: Level, stacks: SpireStacks) -> LookError? {
        let changed: SpireScenePart = SpireScenePart(kind: original.kind, index: original.index, role: original.role,
                                                     mesh: mesh)
        do {
            _ = try discCoded(changed, level, stacks)
            return nil
        } catch {
            return error
        }
    }

    @Test func strictDiscCodeRulesRefuseStrayVertices() throws {
        let curriculum: SpireCurriculum = try Self.catalog()
        // Plinth: a uv array one short, and a disc kind outside 0 … 5 in the stacks.
        let (plinthEntry, _, plinth): (Entry, Snapshot, SpireScenePart) = try #require(
            try Self.firstPart(.plinth, curriculum), "a plinth holding a disc")
        let plinthName: String = "plinth \(plinth.index)"
        var fewUVs: Mesh = plinth.mesh
        fewUVs.uvs.removeLast()
        let uvRefusal: LookError? = Self.discRefusal(plinth, mesh: fewUVs, level: plinthEntry.level,
                                                     stacks: plinthEntry.target)
        #expect(Self.isCodes(uvRefusal, part: plinthName), "uv count: got \(String(describing: uvRefusal))")
        var badStacks: SpireStacks = plinthEntry.target
        badStacks.cells[plinth.index][0] = 6
        let kindRefusal: LookError? = Self.discRefusal(plinth, mesh: plinth.mesh, level: plinthEntry.level,
                                                       stacks: badStacks)
        #expect(Self.isCodes(kindRefusal, part: plinthName), "disc kind 6: got \(String(describing: kindRefusal))")
        // A base vertex below y 0.
        var low: Mesh = plinth.mesh
        low.positions[0] = Vec3(low.positions[0].x, -0.01, low.positions[0].z)
        let lowRefusal: LookError? = Self.discRefusal(plinth, mesh: low, level: plinthEntry.level,
                                                      stacks: plinthEntry.target)
        #expect(Self.isCodes(lowRefusal, part: plinthName), "base below 0: got \(String(describing: lowRefusal))")
        // Fixed spire: a vertex 0.005 above the top disc's top (below the tip's 0.01 clearance) and one 0.33 above
        // it (past the tip's apex at 0.32).
        let (fixedEntry, _, fixed): (Entry, Snapshot, SpireScenePart) = try #require(
            try Self.firstPart(.fixed, curriculum), "a fixed spire")
        let fixedName: String = "fixed \(fixed.index)"
        let stack: [Int] = fixedEntry.level.cells[fixed.index].stack
        let top: Double = ColorAlchemySpiresSceneCompiler.slotCentre(stack.count - 1) + 0.08
        for offset in [0.005, 0.33] {
            var moved: Mesh = fixed.mesh
            let last: Int = moved.positions.count - 1
            moved.positions[last] = Vec3(moved.positions[last].x, top + offset, moved.positions[last].z)
            let refusal: LookError? = Self.discRefusal(fixed, mesh: moved, level: fixedEntry.level,
                                                       stacks: fixedEntry.target)
            #expect(Self.isCodes(refusal, part: fixedName), "tip offset \(offset): got \(String(describing: refusal))")
        }
        // Tray: a vertex in the 0.04 … 0.06 band between pad and discs is refused, not coded 0.
        let (trayEntry, _, tray): (Entry, Snapshot, SpireScenePart) = try #require(
            try Self.firstPart(.tray, curriculum), "a tray")
        var band: Mesh = tray.mesh
        band.positions[0] = Vec3(band.positions[0].x, 0.05, band.positions[0].z)
        let bandRefusal: LookError? = Self.discRefusal(tray, mesh: band, level: trayEntry.level,
                                                       stacks: trayEntry.target)
        #expect(Self.isCodes(bandRefusal, part: "tray 0"), "tray band: got \(String(describing: bandRefusal))")
        #expect(bandRefusal?.reasonCode == Self.reasonCode)
    }

    // MARK: T-R03G0505-017 — beam states

    @Test func beamStatesFollowTheFieldOverTheCurriculum() throws {
        _ = try Self.catalog()
        let records: [SweepRecord] = Self.sweep
        #expect(records.count == 200)
        var unheld: Int = 0
        var startsWithUnheld: Int = 0
        var targets: Int = 0
        for record in records where record.failure == nil {
            for problem in record.stateProblems { Issue.record("\(problem)") }
            unheld += record.unheld
            if !record.isTarget && record.unheld > 0 { startsWithUnheld += 1 }
            if record.isTarget {
                targets += 1
                #expect(record.unheld == 0, "\(record.label): every beam is held at the target")
            }
        }
        print("PROBE states scenes=\(records.count) unheld=\(unheld) starts-with-unheld=\(startsWithUnheld)")
        #expect(targets == 100)
        #expect(startsWithUnheld > 0, "some start stacks leave a beam unheld")
    }

    @Test func dimBeamStaysCappedAndCarriesNoGain() throws {
        let n: Int = Self.gridSize
        let arcs: [Double] = [0, 0.37, 1]
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let beats: [Int] = [0, 120, 333]
            var highest: Double = 0
            var varying: Int = 0
            for i in stride(from: 0, to: n, by: 3) {
                let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(i))
                for j in stride(from: 0, to: n, by: 3) {
                    let viewer: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(j))
                    for hue in Self.hues {
                        for partClass in [PartClass.beam, .emitter, .receiver] {
                            let reference: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                       look: look, hue: hue, arc: 0, beat: 0,
                                                                       held: false)
                            highest = max(highest, Self.luminance(reference))
                            for arc in arcs {
                                for beat in beats {
                                    let c: SIMD3<Double> = Self.linear(partClass, normal: normal, toViewer: viewer,
                                                                       look: look, hue: hue, arc: arc, beat: beat,
                                                                       held: false)
                                    if c != reference { varying += 1 }
                                }
                            }
                        }
                    }
                }
            }
            #expect(highest <= Self.highestCap + 1e-9, "tier \(tier): dim beam luminance \(highest) ≤ 0.25")
            #expect(varying == 0, "tier \(tier): a dim beam does not change with arc or beat (no gain term)")
        }
    }

    // MARK: T-R03G0505-019 — glow and pulse

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let sizes: [(width: Int, height: Int)] = [(width: 1_290, height: 2_796), (width: 2_048, height: 2_732)]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                SpireLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                SpireLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            for size in sizes {
                _ = try EffectGraphValidator.validate(graph, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
                _ = try EffectGraphValidator.validate(reduced, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
            }
            let look: SpireLook = try Self.look(tier)
            #expect(look.glowGraph(reduceFlashing: false) == graph, "tier \(tier): the look's graph is the table's")
            #expect(graph.passes.count == 1, "tier \(tier): one pass")
            let pass: EffectPassDescription = try #require(graph.passes.first)
            #expect(pass.type == "emissive")
            #expect(pass.id == GlowSetting.passID)
            #expect(Array(pass.inputs.values) == [effectSceneSource], "tier \(tier): the pass reads the scene")
            #expect(pass.output == GlowSetting.output)
            #expect(graph.output == pass.output)
            #expect(pass.params["threshold"] == [0.55])
            #expect(pass.params["knee"] == [0.5])
            #expect(pass.params["intensity"] == [Self.glowIntensities[tier]])
            #expect(pass.params["radius"] == [Double(Self.glowRadii[tier])])
            #expect((pass.params["quality"] ?? [0]) == [Double(Self.glowQualities[tier])])
            #expect((pass.params["exposure"] ?? [0]) == [0], "tier \(tier): exposure 0")
            #expect((pass.params["tonemap"] ?? [0]) == [0], "tier \(tier): tone map 0")
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                SpireLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                SpireLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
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
            #expect(reduced.output == limit.output, "tier \(tier): the limit's output is the graph's")
            #expect(reduced.output == GlowSetting.flashLimitOutput)
        }
    }

    @Test func tierThreeHasNoGlowNoPulseAndNoSheen() throws {
        let look: SpireLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.pulseAmplitude == 0, "tier 3: no travelling pulse")
        #expect(look.filmStrength == 0, "tier 3: no thin-film sheen")
        #expect(look.glowGraph(reduceFlashing: false) == nil)
        #expect(SpireLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(SpireLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
        // No travelling pulse: at every beat the gain is equal along the whole beam, within core · (1 ± rhythm).
        var alongBeam: Double = 0
        var outside: Int = 0
        for beat in 0..<look.beatPeriod {
            let first: Double = Self.sharedGain(look, s: 0, beat: beat)
            for k in 1...16 {
                alongBeam = max(alongBeam, abs(Self.sharedGain(look, s: Double(k) / 16, beat: beat) - first))
            }
            if abs(first - look.beamCore) > look.beamCore * look.rhythmAmplitude + 1e-12 { outside += 1 }
        }
        #expect(alongBeam <= 1e-12, "tier 3: the gain does not depend on the position (\(alongBeam))")
        #expect(outside == 0, "tier 3: the gain stays within core · (1 ± rhythm)")
    }

    @Test func heldBeamChangesPerFrameByAtMostTheSharedStep() throws {
        let positions: [Double] = [0, 0.1, 0.45, 0.9, 1]
        var checked: Int = 0
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            #expect(look.beatPeriod == 480)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            let normal: SIMD3<Double> = LightPlane.inPlane(l, p, angle: Self.gridAngle(6))
            let bound: Double = Self.sharedBound(look)
            for s in positions {
                var worstGain: Double = 0
                for beat in 0..<look.beatPeriod {
                    let a: Double = Self.sharedGain(look, s: s, beat: beat)
                    let b: Double = Self.sharedGain(look, s: s, beat: (beat + 1) % look.beatPeriod)
                    worstGain = max(worstGain, abs(b - a))
                }
                #expect(worstGain <= bound + 1e-12, "tier \(tier) s \(s): gain step \(worstGain) ≤ \(bound)")
                for hue in [0, 3, 6, 9] {
                    let h: SIMD3<Double> = Self.wheel(hue)
                    var worst: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
                    var previous: SIMD3<Double> = Self.linear(.beam, normal: normal, toViewer: p, look: look,
                                                              hue: hue, arc: s, beat: 0, held: true)
                    for beat in 1...look.beatPeriod {
                        let next: SIMD3<Double> = Self.linear(.beam, normal: normal, toViewer: p, look: look,
                                                              hue: hue, arc: s, beat: beat % look.beatPeriod,
                                                              held: true)
                        for channel in 0..<3 {
                            worst[channel] = max(worst[channel], abs(next[channel] - previous[channel]))
                        }
                        previous = next
                    }
                    for channel in 0..<3 {
                        checked += 1
                        #expect(worst[channel] <= h[channel] * bound + 1e-12,
                                "tier \(tier) s \(s) hue \(hue) ch \(channel): per-frame change \(worst[channel])")
                    }
                }
            }
        }
        let tierZero: SpireLook = try Self.look(0)
        let step: Double = Self.sharedBound(tierZero)
        print("PROBE pulse-bound tier0-max-step=\(step) frames-per-0.1-swing=\(0.1 / step) channels=\(checked)")
        #expect(step <= 0.0064, "research D8: 1.6 · 2π · 0.30 ÷ 480 ≈ 0.0063 per frame")
    }

    // MARK: T-R03G0505-022 — digest, table, refusals and governor

    /// The hue angle of a linear colour in degrees (0 … 360; 0 for a grey).
    static func hueAngle(_ c: SIMD3<Double>) -> Double {
        let hi: Double = max(c.x, c.y, c.z)
        let lo: Double = min(c.x, c.y, c.z)
        guard hi - lo > 1e-12 else { return 0 }
        let d: Double = hi - lo
        var h: Double
        if hi == c.x {
            h = (c.y - c.z) / d
        } else if hi == c.y {
            h = 2 + (c.z - c.x) / d
        } else {
            h = 4 + (c.x - c.y) / d
        }
        h *= 60
        return h < 0 ? h + 360 : h
    }

    /// The smallest angle between two hues in degrees.
    static func hueDistance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    /// The role colour a highlight adds to a class (research D5 of R03-G05-06).
    static func role(_ partClass: PartClass, hue: Int, look: SpireLook) -> SIMD3<Double> {
        switch partClass {
        case .stone: return SpireShading.stoneColor
        case .glass: return SpireShading.glassTint(hue: hue, look: look)
        case .tip: return SpireShading.tipColor
        case .rock: return SpireShading.rockColor
        case .beam, .emitter, .receiver: return SpireShading.hueColor(hue)
        }
    }

    @Test func highlightZeroIsBitEqualToTheUnhighlightedPath() throws {
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                for held in [false, true] {
                    for normal in [l, viewer, -l, Self.normalized(l + viewer)] {
                        for gain in [0.0, -1.0, Double.nan, -Double.infinity] {
                            let plain: SIMD3<Double> = SpireShading.linear(partClass, normal: normal,
                                                                           toViewer: viewer, look: look, hue: 5,
                                                                           arc: 0.4, beat: 2, held: held)
                            let zero: SIMD3<Double> = SpireShading.linear(partClass, normal: normal,
                                                                          toViewer: viewer, look: look, hue: 5,
                                                                          arc: 0.4, beat: 2, held: held,
                                                                          highlight: gain)
                            #expect(plain == zero, "tier \(tier) \(partClass) held \(held) gain \(gain)")
                        }
                    }
                }
            }
        }
    }

    @Test func highlightBrightensEveryClassTowardsItsRoleUnderTheSelectionCap() throws {
        let cap: Double = SelectionHighlight<Int>.cap
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in PartClass.allCases {
                for held in [false, true] {
                    for hue in [0, 3, 7] {
                        let plain: SIMD3<Double> = SpireShading.linear(partClass, normal: -l, toViewer: viewer,
                                                                       look: look, hue: hue, held: held)
                        let lit: SIMD3<Double> = SpireShading.linear(partClass, normal: -l, toViewer: viewer,
                                                                     look: look, hue: hue, held: held,
                                                                     highlight: 0.5)
                        let label: String = "tier \(tier) \(partClass) held \(held) hue \(hue)"
                        #expect(Self.luminance(lit) > Self.luminance(plain), "\(label): brighter")
                        let added: SIMD3<Double> = lit - plain
                        let roleHue: Double = Self.hueAngle(Self.role(partClass, hue: hue, look: look))
                        #expect(Self.hueDistance(Self.hueAngle(added), roleHue) <= 15,
                                "\(label): the added light keeps the role's hue")
                        let emissive: Bool = held && [PartClass.beam, .emitter, .receiver].contains(partClass)
                        if !emissive {
                            #expect(Self.luminance(lit) <= cap + 1e-12, "\(label): within the selection cap")
                        }
                        let encoded: SIMD3<Double> = SpireShading.color(partClass, normal: -l, toViewer: viewer,
                                                                        look: look, hue: hue, held: held,
                                                                        highlight: 0.5)
                        #expect(LightPlane.inUnitRange(encoded), "\(label): \(encoded)")
                    }
                }
            }
        }
    }

    @Test func lookDigestIsPinned() {
        let digest: String = SpireLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == SpireLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        #expect(digest.allSatisfy { (c: Character) -> Bool in hex.contains(c) }, "lowercase hex")
        if Self.pinnedDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func encodingHasItsHeaderConstantsAndOneLinePerTier() throws {
        let table: SpireLookTable = SpireLookTable.standard
        let lines: [String] = table.lines()
        #expect(lines.count == 6, "header, shading constants and four tiers")
        #expect(table.encoded() == lines.joined())
        #expect(table.encoded().hasPrefix("cas-look 1\n"))
        #expect(!table.encoded().contains("\r"), "LF only")
        #expect(LookEncoding.digest(lines) == table.digest, "the digest is the shared encoding's digest of the lines")
        guard lines.count == 6 else { return }
        #expect(lines[0] == LookEncoding.line(["cas-look", "1"]))
        let constants: String = LookEncoding.line([
            "constants",
            LookEncoding.vector(SpireShading.stoneColor), LookEncoding.number(SpireShading.stoneAlbedo),
            LookEncoding.number(SpireShading.stoneCap),
            LookEncoding.vector(SpireShading.glassWhite), LookEncoding.number(SpireShading.glassAlbedo),
            LookEncoding.number(SpireShading.glassCap), LookEncoding.number(SpireShading.sheenEdgePower),
            LookEncoding.vector(SpireShading.tipColor), LookEncoding.number(SpireShading.tipAlbedo),
            LookEncoding.number(SpireShading.tipCap),
            LookEncoding.vector(SpireShading.rockColor), LookEncoding.number(SpireShading.rockAlbedo),
            LookEncoding.number(SpireShading.rockCap),
            LookEncoding.number(SpireShading.beamAlbedo), LookEncoding.number(SpireShading.dimLevel),
            LookEncoding.number(SpireShading.dimCap),
        ])
        #expect(lines[1] == constants, "the constants line: \(lines[1])")
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            var fields: [String] = [
                String(tier),
                LookEncoding.vector(look.light.keyLight), LookEncoding.number(look.light.keyIntensity),
                LookEncoding.vector(look.light.ambientSky), LookEncoding.vector(look.light.ambientGround),
                LookEncoding.number(look.light.specularPower), LookEncoding.number(look.light.specularIntensity),
                LookEncoding.number(look.glassRimPower), LookEncoding.number(look.glassRimIntensity),
                LookEncoding.number(look.glassTint), LookEncoding.number(look.filmThickness),
                LookEncoding.number(look.filmIndex), LookEncoding.number(look.filmStrength),
                LookEncoding.number(look.beamCore), LookEncoding.number(look.pulseLength),
                LookEncoding.number(look.pulseAmplitude), LookEncoding.number(look.rhythmAmplitude),
                String(look.beatPeriod),
                LookEncoding.vector(look.backdrop.inner), LookEncoding.vector(look.backdrop.outer),
                LookEncoding.number(look.backdrop.radius), LookEncoding.number(look.backdrop.falloff),
            ]
            if let glow = look.glow {
                fields += [LookEncoding.number(glow.threshold), LookEncoding.number(glow.knee),
                           LookEncoding.number(glow.intensity), String(glow.radius), String(glow.quality)]
            } else {
                fields.append("none")
            }
            #expect(lines[tier + 2] == LookEncoding.line(fields), "tier \(tier) line: \(lines[tier + 2])")
        }
    }

    @Test func standardTableHoldsTheDataModelValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(0.35, -0.45, 0.82))
        #expect(SpireLookTable.standard.tiers.count == 4)
        for tier in 0...3 {
            let look: SpireLook = try Self.look(tier)
            #expect(SpireLookTable.standard.tiers[tier] == look)
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.light.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.9)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.11, 0.14))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.04))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.glassRimPower == 2.5)
            #expect(look.glassRimIntensity == 0.35)
            #expect(look.glassTint == 0.7)
            #expect(look.filmThickness == 420)
            #expect(look.filmIndex == 1.45)
            #expect(look.filmStrength == Self.filmStrengths[tier])
            #expect(look.beamCore == 1.6)
            #expect(look.pulseLength == 0.25)
            #expect(look.pulseAmplitude == Self.pulseAmplitudes[tier])
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier])
            #expect(look.pulseAmplitude + look.rhythmAmplitude <= SpireLook.amplitudeSumCap)
            #expect(look.beatPeriod == 480)
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == 0.55)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == Self.glowIntensities[tier])
                #expect(glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(glow.softStart > Self.highestCap, "tier \(tier): soft start above every non-emissive cap")
            } else {
                #expect(look.glow == nil)
            }
        }
        let standardLight: LitLight = try Self.light()
        let backdrop: RadialGradient = try Self.gradient()
        let glow: GlowSetting = try SpireLook.glow(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 8, quality: 0)
        #expect(Self.lookRefusal(light: standardLight, backdrop: backdrop, glow: glow) == nil,
                "the helper's tier-0 values are valid")
        let built: RadialGradient = try SpireLook.backdrop(inner: Self.backdropInner, outer: Self.backdropOuter,
                                                           radius: Self.backdropRadius, falloff: Self.backdropFalloff)
        #expect(built == backdrop, "SpireLook.backdrop builds the shared gradient")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() throws {
        let light: LitLight = try Self.light()
        let backdrop: RadialGradient = try Self.gradient()
        let glow: GlowSetting = try SpireLook.glow(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 8, quality: 0)
        var refused: Int = 0
        // 0. Tier 4 (and −1) from the table and from the initializer.
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "look(tier: 4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "look(tier: -1) is refused")
        #expect(Self.lookRefusal(tier: 4, light: light, backdrop: backdrop, glow: glow) == .tier(4), "SpireLook tier 4")
        // 1. NaN key intensity: the shared light's refusal, mapped by `SpireLook.light` to "light.keyIntensity".
        var sharedNaN: Bool = false
        do {
            _ = try Self.light(keyIntensity: .nan)
        } catch {
            if case .keyIntensity(let value) = error { sharedNaN = value.isNaN }
        }
        #expect(sharedNaN, "the shared light refuses NaN with .keyIntensity(NaN)")
        var lookNaN: LookError? = nil
        do {
            _ = try SpireLook.light(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: .nan,
                                    ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                    ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                    specularIntensity: 0.35)
        } catch {
            lookNaN = error
        }
        var nanKey: Bool = false
        if case .range(field: "light.keyIntensity", value: let value)? = lookNaN { nanKey = value.isNaN }
        #expect(nanKey, "NaN key intensity: got \(String(describing: lookNaN))")
        #expect(lookNaN?.reasonCode == Self.reasonCode)
        if nanKey { refused += 1 }
        // A NaN in the look's own fields is refused as a range of that field.
        let nanRim: LookError? = Self.lookRefusal(light: light, glassRimPower: .nan, backdrop: backdrop, glow: glow)
        var isNaNRim: Bool = false
        if case .range(field: "glassRimPower", value: let value)? = nanRim { isNaNRim = value.isNaN }
        #expect(isNaNRim, "NaN glass rim power: got \(String(describing: nanRim))")
        // 2. Glass rim power 17.
        let rim: LookError? = Self.lookRefusal(light: light, glassRimPower: 17, backdrop: backdrop, glow: glow)
        #expect(rim == .range(field: "glassRimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)
        if rim == .range(field: "glassRimPower", value: 17) { refused += 1 }
        // 3. Glow intensity 1.6, above `GlowSetting.intensityCap`: the shared refusal mapped by the look.
        let intensity: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(intensity == .range(field: "glow.intensity", value: 1.6))
        #expect(intensity?.reasonCode == Self.reasonCode)
        if intensity == .range(field: "glow.intensity", value: 1.6) { refused += 1 }
        // 4. Glow soft start 0.5 · (1 − 0.5) = 0.25, not above the highest cap 0.25.
        let softStart: LookError? = Self.glowRefusal(threshold: 0.5, knee: 0.5)
        #expect(softStart == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (SpireLook.glow)")
        #expect(softStart?.reasonCode == Self.reasonCode)
        if softStart == .range(field: "glow.softStart", value: 0.25) { refused += 1 }
        let lowGlow: GlowSetting = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1.0, radius: 8, quality: 0,
                                                   softStartAbove: 0)
        #expect(Self.lookRefusal(light: light, backdrop: backdrop, glow: lowGlow)
                    == .range(field: "glow.softStart", value: 0.25), "soft start at the cap (SpireLook init)")
        // 5. Beat period 721 (and 59).
        let beat: LookError? = Self.lookRefusal(light: light, beatPeriod: 721, backdrop: backdrop, glow: glow)
        #expect(beat == .range(field: "beatPeriod", value: 721))
        #expect(beat?.reasonCode == Self.reasonCode)
        if beat == .range(field: "beatPeriod", value: 721) { refused += 1 }
        #expect(Self.lookRefusal(light: light, beatPeriod: 59, backdrop: backdrop, glow: glow)
                    == .range(field: "beatPeriod", value: 59))
        // 6. Pulse + rhythm 0.85: ranges come first, so rhythm 0.35 (> 0.3) is the error (or the sum rule).
        let sum: LookError? = Self.lookRefusal(light: light, pulseAmplitude: 0.5, rhythmAmplitude: 0.35,
                                               backdrop: backdrop, glow: glow)
        #expect(sum == .range(field: "rhythmAmplitude", value: 0.35)
                    || sum == .range(field: "amplitudeSum", value: 0.85),
                "pulse + rhythm 0.85: got \(String(describing: sum))")
        #expect(sum?.reasonCode == Self.reasonCode)
        if sum != nil { refused += 1 }
        #expect(Self.lookRefusal(light: light, pulseAmplitude: 0.5, rhythmAmplitude: 0.3, backdrop: backdrop,
                                 glow: glow) == nil, "a sum of exactly 0.8 is allowed")
        // 7. Film index 2.1.
        let film: LookError? = Self.lookRefusal(light: light, filmIndex: 2.1, backdrop: backdrop, glow: glow)
        #expect(film == .range(field: "filmIndex", value: 2.1))
        #expect(film?.reasonCode == Self.reasonCode)
        if film == .range(field: "filmIndex", value: 2.1) { refused += 1 }
        // 8. Backdrop channel 0.06 (the shared gradient takes it; the look's ≤ 0.05 rule refuses it).
        let bright: RadialGradient = try Self.gradient(inner: SIMD3<Double>(0.06, 0.020, 0.045))
        let channel: LookError? = Self.lookRefusal(light: light, backdrop: bright, glow: glow)
        #expect(channel == .range(field: "backdrop.inner.r", value: 0.06))
        #expect(channel?.reasonCode == Self.reasonCode)
        if channel == .range(field: "backdrop.inner.r", value: 0.06) { refused += 1 }
        // The shared gradient's own refusal mapped by `SpireLook.backdrop`.
        var radius: LookError? = nil
        do {
            _ = try SpireLook.backdrop(inner: Self.backdropInner, outer: Self.backdropOuter, radius: -1,
                                       falloff: Self.backdropFalloff)
        } catch {
            radius = error
        }
        #expect(radius == .range(field: "backdrop.radius", value: -1), "got \(String(describing: radius))")
        #expect(refused >= 6, "at least six invalid settings refused exactly (\(refused))")
    }

    @Test func governorLevelsAreTableTiers() throws {
        let table: SpireLookTable = SpireLookTable.standard
        var governor: FrameTimeGovernor = try table.governor(level: 0, budget: 1.0 / 60.0)
        #expect(governor.levelCount == 4)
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
        for _ in 0..<200 { slow.step(delta: 0.02) }
        #expect(slow.level == 3, "tier 3 is the floor")
        var refusedLevel: Bool = false
        do {
            _ = try table.governor(level: 4, budget: 1.0 / 60.0)
        } catch {
            refusedLevel = true
        }
        #expect(refusedLevel, "governor level 4 is refused")
    }
}
