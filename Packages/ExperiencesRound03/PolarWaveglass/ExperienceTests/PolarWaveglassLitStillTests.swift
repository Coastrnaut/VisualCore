// PolarWaveglassLitStillTests — feature R03-G09-05 T-R03G0905-014, T-R03G0905-015, T-R03G0905-016 (agent D)
// (FR-R03G0905-001 … 012; SC-R03G0905-002, 004, 005, 006, 007, 008; US1 … US5; research D1, D2, D5, D7, D8;
// contracts/look.md). Real GL frames of the lit, glowing iris.
//
// A level is measured with three draws on one host at one size (the Phase Prism pattern): (1)
// `PolarWaveglassLitDrawing` alone (no glow), (2) the same drawing with the shimmer and rhythm amplitudes 0
// (`steadyLook`, so the shimmer gain is 1 everywhere at every beat) and (3) the drawing wrapped in the shared
// `EffectScene` running the tier's glow graph of `WaveglassLookTable.standard.glowGraph(tier:reduceFlashing:variety:)`
// with the entry's variety (what `PolarWaveglassLitDrawing.effectScene(...)` builds), all at beat 0 with the entry's
// palette and variety. The masks are the shared `ProjectedCoverage` of the coded parts
// (`WaveglassPartCodes.codedParts`) of the compiled snapshot under `projection(aspect: 1) · view()` of
// `PolarWaveglassSceneCompiler.camera` (rows top down, like `StillImage`). Class masks come from code-split sub-meshes
// (research D1, `Mesh.subMesh(triangles:)`): per part the triangles whose three vertices share one code
// (`VertexCode.code(uvx:scale:)`): rim (scale 16) code 0 the tube, c + 1 the bead of the c-th crest (held, misplaced or
// stray by the state uniforms); gates (scale 16) code g + 1 gate g (holding, else metal); shards (scale 32) code s + 1
// shard s; a lens (scale 8) code 0 its centre (lens glass) or lock (metal), 1 its pointer (lens), 2 its petal marks and
// 3 its amplitude marks (lens glass when that dial turns, else metal); the frame is metal and the disk its own class.
// The layers are held beads, warning beads (misplaced or stray), rim tube, holding gates, disk, lenses (glass and
// pointer), metal (idle gates, locks, fixed marks), shards and the frame. The disk is the iris's back plane: beads lie
// in front of the disk and the tube, the tube and the gate posts in front of the disk, so a class is measured on the
// cells no other layer covers except the layers behind it; the disk on its own cells eroded by 1 px; the metal (the
// frame included) minus every non-metal layer but the disk, eroded by 1 px; the backdrop is every pixel farther than 1
// px from every part. Bead, gate and shard states are `WaveglassStateUniforms(snapshot:level:palette:variety:)`,
// checked against the snapshot's records and judgement.
//   - glowBandAndDarkBackground (T-014; SC-005): pw-001, pw-021, pw-041, pw-061 and pw-081 at tier 0 and target
//     settings, 512 × 512 px: the 4-px band outside the held beads' and the rim's silhouettes (dilation minus those
//     silhouettes only, `ProjectedCoverage.glowBand`) gains ≥ 0.02 mean linear luminance from (1) to (3); the backdrop
//     farther than 16 px from every part stays below 0.05 in (3). Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-014; SC-006; research D7): 480 consecutive beats (one period) of pw-081 at its target setting
//     at tier 0, 128 × 128 px; every 8 × 8 region shows at most 3 flashes in any 60-frame window
//     (`FlashCounter.mostInWindow`). Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-014; SC-006): pw-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain at 512 × 512. Prints
//     `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-014; SC-006; FR-003): pw-081 with Reduce Motion draws byte-equal frames at frame
//     indices 0 and 137; without it beat 137 changes the frame (the shimmer). Prints `PROBE reduce-motion`.
//   - tiersKeepTheClassOrder (T-015; SC-002, US2 AC3): pw-081 at tiers 0 … 3 keeps SC-002's class order (crest beads >
//     rim > gates > disk > lenses > metal (frame) > backdrop) on the steady frame, and its rim near the largest-radius
//     spoke is brighter than near the smallest-radius spoke (`checkRimSpokes`); tier 3's band changes by < 0.005 (no
//     glow). Prints `PROBE lit-order` and `PROBE lit-rim-spokes`.
//   - tierStepsRebuildOnlyChangedDetail (T-015): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail tier changed (or, past the shared retire bound, every part once), recompile no program otherwise and
//     keep `fallbackReason` nil. Prints `PROBE lit-tier-steps`.
//   - drawingLeavesThePlayUntouched (T-015; FR-011): the play and level fingerprints and the snapshot digest are
//     unchanged after 10 lit frames. Prints `PROBE lit-play`.
//   - fallbackDrawsTheFlatScene (T-015; FR-011): a forced program failure and a build failure after two parts each set
//     `fallbackReason` and draw a non-empty flat frame (`PolarWaveglassGeometryDrawing`). Prints `PROBE lit-fallback`.
//   - lostVertexSetsTheCodeReason (T-015; research D1): a snapshot whose rim mesh loses its last vertex (and the
//     triangles using it) cannot be coded; the drawing records `codeReason`, keeps `fallbackReason` nil and draws a
//     non-empty lit frame. Prints `PROBE lit-code`.
//   - lifecycleRedrawsTheFirstFrame (T-015; FR-011): `releaseGPU()`, a context recreation, a resize to 128 px and back,
//     and the memory warning each redraw the first frame byte for byte; 0 leaked GPU objects. Prints
//     `PROBE lit-lifecycle`.
//   - stateChangeRebuildsNoGatesOrShards (T-015; FR-004): from the start to the target setting of the first still level
//     whose gate or shard states differ there, only the disk, the rim and lenses may be rebuilt (never the frame, the
//     gates or the shards: states are uniforms); equal settings and a beat change rebuild nothing. Prints
//     `PROBE lit-state-rebuilds`.
//   - startSettingWarningBeadsAreDrawn (T-015; US3; SC-004): the first of the five still levels whose start setting has
//     a misplaced or stray bead, tier 0, 512 × 512 px: every misplaced bead with ≥ 4 measured pixels has its mean
//     linear luminance, sRGB-encoded, within one 8-bit step of the encoded cap 0.25; every stray bead with ≥ 4 measured
//     pixels reads red (red above green and blue) below the glow's soft start. With no such level the reason is printed
//     and the twin's misplaced and stray beads are checked over the parity grid. Prints `PROBE lit-bead`.
//   - startSettingCrossedShardIsRed (T-015; US3; SC-004): the first curriculum entry whose start setting crosses a
//     shard (the core's readout), tier 0, 512 × 512 px: every crossed shard with ≥ 8 measured pixels reads red below
//     the soft start; with no such entry the reason is printed and the twin's crossed shard is checked below the soft
//     start over the parity grid. Prints `PROBE lit-shard`.
//   - litStillsShowTheLook (T-016; SC-002, SC-008): the five levels at tier 0, target settings, beat 0, their palettes
//     and variety, 256 × 256 px; on the steady frame the class order holds and the rim near the largest-radius spoke
//     is brighter than near the smallest (`checkRimSpokes`, T-028); each glowing still prints
//     `PROBE lit-still <id> sha256=<hex>` (`StillProbe`) and, when `VC_WRITE_STILLS` names a folder (the runner passes
//     `TEST_RUNNER_VC_WRITE_STILLS`; by convention docs/apps/polar-waveglass/stills-lit/<runtime>/), is written there
//     as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

/// A part of a compiled scene by kind and index (the rebuild bookkeeping of the lit still tests).
struct PolarStillPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: PolarPartKind
    /// The part's index (the lens, else 0).
    let index: Int
}

@Suite(.serialized) @MainActor struct PolarWaveglassLitStillTests {
    /// The stored still edge in pixels (research D8).
    static let size: Int = 256
    /// The edge of the glow-band, Reduce Flashing, warning-bead and crossed-shard frames in pixels (T-014, T-015).
    static let bandSize: Int = 512
    /// The edge of the tier, lifecycle and rebuild frames in pixels.
    static let workSize: Int = 256
    /// The flash-test view edge in pixels (also the resize target of the lifecycle test).
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The beats of the flash test: one full beat period (480 frames, 8 s at 60 frames per second).
    static let flashBeats: Int = 480
    /// The flash-count window: 60 frames (1 s).
    static let flashWindow: Int = 60
    /// The levels drawn as stills, one per band (research D8).
    static let stillIDs: [String] = ["pw-001", "pw-021", "pw-041", "pw-061", "pw-081"]
    /// The level drawn at every tier, for flashes, Reduce Flashing and Reduce Motion (research D7).
    static let largestID: String = "pw-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// A beat inside the period used to show that the beat alone rebuilds nothing.
    static let laterBeat: Int = 200
    /// The disk with fewer measured pixels is skipped and counted.
    static let leastPixels: Int = 30
    /// Beads, gates, lenses and eroded metal are a few pixels each at 256 px; fewer measured pixels skip the class.
    static let leastSmallPixels: Int = 4
    /// A crossed shard with fewer measured pixels is skipped and counted.
    static let leastShardPixels: Int = 8
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the held beads' and the rim's silhouettes, pixels.
    static let bandRadius: Int = 4
    /// The distance beyond which a pixel counts as far backdrop, pixels.
    static let farRadius: Int = 16
    /// The largest mean luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// A flash swing's least size and the darker state's upper bound (WCAG 2.x general flash).
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    /// The most flashes allowed per region in any 60-frame window.
    static let flashLimit: Int = 3
    /// The linear luminance cap of a misplaced bead (spec FR-005, research D3).
    static let misplacedCap: Double = 0.25
    /// The code scales of the coded parts (spec clarification 1): rim 16, gates 16, shards 32, lens 8.
    static let rimScale: Int = 16
    static let gateScale: Int = 16
    static let shardScale: Int = 32
    static let lensScale: Int = 8
    /// The bead states of `WaveglassStateUniforms.beads` (research D2).
    static let beadHeld: Int = 0
    static let beadMisplaced: Int = 1
    static let beadStray: Int = 2
    /// The part programs by kind (contracts/look.md: 0 frame, 1 shards, 2 disk, 3 lenses, 4 gates, 5 rim).
    static let programs: [PolarPartKind: Int] = [
        .frame: 0, .shards: 1, .disk: 2, .lens: 3, .gates: 4, .rim: 5,
    ]
    /// The program class of the backdrop quad (contracts/look.md: 6).
    static let backdropProgram: Int = 6
    /// The world radius around a spoke's rim point inside which the rim is measured (`checkRimSpokes`).
    static let spokeReach: Double = 0.35

    /// Layer slots of `SceneMasks.layers`.
    static let beadsLayer: Int = 0
    static let warnBeadsLayer: Int = 1
    static let rimLayer: Int = 2
    static let gatesLayer: Int = 3
    static let diskLayer: Int = 4
    static let lensLayer: Int = 5
    static let metalLayer: Int = 6
    static let shardsLayer: Int = 7
    static let frameLayer: Int = 8
    static let layerCount: Int = 9

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table).
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// The projected coverage of one scene at one size (see the file header).
    struct SceneMasks {
        /// The glow's sources: the held beads and the rim tube.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// The nine class layers (see the layer slots).
        let layers: [ProjectedCoverage]
        /// The rim tube's sub-mesh (code 0), for the spoke neighbourhoods.
        let tube: ProjectedCoverage
        /// Each crest's bead by crest index (ascending spoke order).
        let beads: [Int: ProjectedCoverage]
        /// Each gate's post by gate index.
        let gates: [Int: ProjectedCoverage]
        /// Each shard's band by shard index.
        let shards: [Int: ProjectedCoverage]
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The draws of one level, tier and setting, with the coded parts, states and masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: PolarCurriculumEntry
        let setting: PolarSetting
        let snapshot: PolarSceneSnapshot
        let coded: [PolarScenePart]
        let states: WaveglassStateUniforms
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
        /// The frame without glow drawn with the shimmer and rhythm held at gain 1 (`steadyLook`), for the orders.
        let steady: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id` (the R03-G09-04 still tests' lookup, reused).
    static func entry(_ id: String, in curriculum: PolarCurriculum) throws -> PolarCurriculumEntry {
        try PolarWaveglassStillTests.entry(id, in: curriculum)
    }

    /// The palette of `entry` (its curriculum palette name; moonglass when unknown).
    static func palette(_ entry: PolarCurriculumEntry) -> WaveglassPalette {
        WaveglassPalette(name: entry.palette)
    }

    /// The variety of `entry` (its curriculum variety values).
    static func variety(_ entry: PolarCurriculumEntry) throws -> WaveglassVariety {
        try WaveglassVariety(entry: entry)
    }

    /// The compiled scene of `entry` at `setting` (its target when nil) and `tier`.
    static func scene(_ entry: PolarCurriculumEntry, setting: PolarSetting? = nil,
                      tier: Int = 0) throws -> PolarSceneSnapshot {
        try PolarWaveglassSceneCompiler.compile(entry.level, setting: setting ?? entry.target, tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> WaveglassLook {
        try WaveglassLookTable.standard.look(tier: tier)
    }

    /// The coded parts of `snapshot` as the lit drawing draws them; a refused part is recorded as an issue.
    static func coded(_ snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [PolarScenePart] {
        let result: (parts: [PolarScenePart], reason: String?) = WaveglassPartCodes.codedParts(snapshot, level: level)
        #expect(result.reason == nil, "\(level.id): uncoded parts \(result.reason ?? "")")
        return result.parts
    }

    /// The lit drawing of `entry` at `setting` (its target when nil) with the look of `tier` (or `chosen`), the
    /// entry's palette and variety.
    static func drawing(_ entry: PolarCurriculumEntry, setting: PolarSetting? = nil, tier: Int = 0,
                        reduceFlashing: Bool = false,
                        look chosen: WaveglassLook? = nil) throws -> PolarWaveglassLitDrawing {
        try PolarWaveglassLitDrawing(level: entry.level, setting: setting ?? entry.target,
                                     look: try chosen ?? look(tier), palette: palette(entry),
                                     variety: try variety(entry), reduceFlashing: reduceFlashing)
    }

    /// The look of `tier` with the shimmer and rhythm amplitudes 0, so the shimmer gain is 1 everywhere at every beat
    /// (SC-002 compares classes at one shimmer gain).
    static func steadyLook(_ tier: Int) throws -> WaveglassLook {
        let l: WaveglassLook = try look(tier)
        return try WaveglassLook(tier: l.tier, light: l.light, rimColours: l.rimColours, rimBase: l.rimBase,
                                 rimSpan: l.rimSpan, solvedGain: l.solvedGain, beadCore: l.beadCore,
                                 gateCore: l.gateCore, warnTint: l.warnTint, filmMin: l.filmMin, filmMax: l.filmMax,
                                 filmIndex: l.filmIndex, filmShare: l.filmShare, pointerCore: l.pointerCore,
                                 shimmerLength: l.shimmerLength, shimmerAmplitude: 0, rhythmAmplitude: 0,
                                 beatPeriod: l.beatPeriod, backdrops: l.backdrops, glow: l.glow)
    }

    /// The glow graph of `tier` with `variety`'s bloom (nil at tier 3).
    static func glowGraph(_ tier: Int, variety: WaveglassVariety,
                          reduceFlashing: Bool = false) -> EffectGraphDescription? {
        WaveglassLookTable.standard.glowGraph(tier: tier, reduceFlashing: reduceFlashing, variety: variety)
    }

    /// `drawing` wrapped in the shared effect scene running `tier`'s glow graph with the entry's bloom (as
    /// `effectScene(...)` does): the graph carries the flash limiter under Reduce Flashing, so the scene's own limiter
    /// stays off; the effects are bypassed when the tier has no glow.
    static func glowing(_ drawing: PolarWaveglassLitDrawing, entry: PolarCurriculumEntry, tier: Int,
                        reduceFlashing: Bool = false) throws -> EffectScene {
        let graph: EffectGraphDescription? = glowGraph(tier, variety: try variety(entry),
                                                       reduceFlashing: reduceFlashing)
        let scene: EffectScene = EffectScene(content: drawing, graph: graph ?? EffectGraphDescription.passThrough)
        scene.bypassEffects = graph == nil
        scene.reduceFlashing = false
        return scene
    }

    /// Switches `scene` to `tier`'s glow graph with the entry's bloom (assigned only when it changes).
    static func applyGlow(_ scene: EffectScene, entry: PolarCurriculumEntry, tier: Int) throws {
        let graph: EffectGraphDescription? = glowGraph(tier, variety: try variety(entry))
        let next: EffectGraphDescription = graph ?? EffectGraphDescription.passThrough
        if scene.graph != next { scene.graph = next }
        scene.bypassEffects = graph == nil
        scene.reduceFlashing = false
    }

    /// Destroys `host` and checks that no GPU object leaked (the shared `destroyCountingLeaks`).
    static func finish(_ host: RenderHost, _ label: String) {
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
    }

    /// Rec. 709 luminance of the decoded pixel at byte offset `offset` (the shared `FlashCounter.linearLuminance`).
    static func luminance(_ rgba: [UInt8], _ offset: Int) -> Double {
        FlashCounter.linearLuminance(rgba: rgba, offset: offset)
    }

    /// The framing camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: PolarSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = PolarWaveglassSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The triangles of a coded mesh by code (research D1): per code the triangles whose three vertices decode
    /// (`VertexCode.code(uvx:scale:)`) to that code; triangles of mixed codes are dropped.
    static func codeTriangles(_ mesh: Mesh, scale: Int) -> [Int: [Int]] {
        var out: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3])].x, scale: scale)
            let b: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 1])].x, scale: scale)
            let c: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 2])].x, scale: scale)
            guard a == b, b == c else { continue }
            out[a, default: []].append(t)
        }
        return out
    }

    /// The cells of `layer` that none of `others` covers, eroded by `erode` pixels.
    static func without(_ layer: ProjectedCoverage, _ others: [ProjectedCoverage], erode: Int) -> ProjectedCoverage {
        var cells: [Bool] = layer.cells
        for other in others {
            for p in 0..<cells.count where other.cells[p] { cells[p] = false }
        }
        return ProjectedCoverage(size: layer.size, cells: cells).eroded(radius: erode)
    }

    /// The cells of `layer` farther than `margin` pixels from every cell of `others` (no neighbour leaks in).
    static func apart(_ layer: ProjectedCoverage, _ others: [ProjectedCoverage], margin: Int) -> ProjectedCoverage {
        var cells: [Bool] = layer.cells
        for other in others {
            let near: [Bool] = other.dilated(radius: margin).cells
            for p in 0..<cells.count where near[p] { cells[p] = false }
        }
        return ProjectedCoverage(size: layer.size, cells: cells)
    }

    /// The cells set in both `a` and `b`.
    static func intersection(_ a: ProjectedCoverage, _ b: ProjectedCoverage) -> ProjectedCoverage {
        var cells: [Bool] = a.cells
        for p in 0..<cells.count where !b.cells[p] { cells[p] = false }
        return ProjectedCoverage(size: a.size, cells: cells)
    }

    /// The layers of `masks` except the slots in `keep`.
    static func layers(_ masks: SceneMasks, except keep: Set<Int>) -> [ProjectedCoverage] {
        var out: [ProjectedCoverage] = []
        for slot in 0..<masks.layers.count where !keep.contains(slot) { out.append(masks.layers[slot]) }
        return out
    }

    /// The state of crest `crest`'s bead in `states` (0 held, 1 misplaced, 2 stray; research D2); stray when out of
    /// range.
    static func beadState(_ states: WaveglassStateUniforms, _ crest: Int) -> Int {
        guard crest >= 0, crest < states.beads.count else { return beadStray }
        return Int(Double(states.beads[crest]).rounded())
    }

    /// Whether flag `index` of `flags` (gates or shards) is set (> 0.5); false when out of range.
    static func flag<T: BinaryFloatingPoint>(_ flags: [T], _ index: Int) -> Bool {
        index >= 0 && index < flags.count && Double(flags[index]) > 0.5
    }

    /// Whether flag `index` of integer `flags` is set (> 0); false when out of range.
    static func flag<T: BinaryInteger>(_ flags: [T], _ index: Int) -> Bool {
        index >= 0 && index < flags.count && flags[index] > 0
    }

    /// Whether flag `index` of Boolean `flags` is set; false when out of range.
    static func flag(_ flags: [Bool], _ index: Int) -> Bool {
        index >= 0 && index < flags.count && flags[index]
    }

    /// The masks of `snapshot` (drawn as `coded`) of `level` at `size` × `size` with the states `states`.
    static func masks(_ snapshot: PolarSceneSnapshot, coded: [PolarScenePart], states: WaveglassStateUniforms,
                      level: PolarWaveglassLevel, size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var classMeshes: [[Mesh]] = [[Mesh]](repeating: [], count: layerCount)
        var all: [Mesh] = []
        var glow: [Mesh] = []
        var tube: [Mesh] = []
        var beads: [Int: ProjectedCoverage] = [:]
        var gates: [Int: ProjectedCoverage] = [:]
        var shards: [Int: ProjectedCoverage] = [:]
        for part in coded {
            all.append(part.mesh)
            switch part.kind {
            case .frame:
                classMeshes[frameLayer].append(part.mesh)
            case .disk:
                classMeshes[diskLayer].append(part.mesh)
            case .rim:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: rimScale)
                for code in byCode.keys.sorted() {
                    let piece: Mesh = part.mesh.subMesh(triangles: byCode[code] ?? [])
                    if code == 0 {
                        classMeshes[rimLayer].append(piece)
                        tube.append(piece)
                        glow.append(piece)
                        continue
                    }
                    let crest: Int = code - 1
                    beads[crest] = ProjectedCoverage.mask([piece], viewProjection: matrix, size: size)
                    if beadState(states, crest) == beadHeld {
                        classMeshes[beadsLayer].append(piece)
                        glow.append(piece)
                    } else {
                        classMeshes[warnBeadsLayer].append(piece)
                    }
                }
            case .gates:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: gateScale)
                for (code, triangles) in byCode {
                    let post: Mesh = part.mesh.subMesh(triangles: triangles)
                    let gate: Int = code - 1
                    if gate >= 0 { gates[gate] = ProjectedCoverage.mask([post], viewProjection: matrix, size: size) }
                    classMeshes[flag(states.gates, gate) ? gatesLayer : metalLayer].append(post)
                }
            case .shards:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: shardScale)
                for (code, triangles) in byCode {
                    let band: Mesh = part.mesh.subMesh(triangles: triangles)
                    let shard: Int = code - 1
                    if shard >= 0 {
                        shards[shard] = ProjectedCoverage.mask([band], viewProjection: matrix, size: size)
                    }
                    classMeshes[shardsLayer].append(band)
                }
            case .lens:
                let lens: PolarWaveglassLevel.Lens = level.lenses[part.index]
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: lensScale)
                for (code, triangles) in byCode {
                    let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                    let glass: Bool
                    switch code {
                    case 0: glass = lens.twistAdjustable
                    case 1: glass = true
                    case 2: glass = lens.petalsAdjustable
                    case 3: glass = lens.amplitudeAdjustable
                    default: glass = false
                    }
                    classMeshes[glass ? lensLayer : metalLayer].append(piece)
                }
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in classMeshes {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: matrix, size: size)
        return SceneMasks(glowSource: ProjectedCoverage.mask(glow, viewProjection: matrix, size: size), parts: parts,
                          layers: layers, tube: ProjectedCoverage.mask(tube, viewProjection: matrix, size: size),
                          beads: beads, gates: gates, shards: shards, background: parts.background(margin: 1))
    }

    /// The states of `entry` at `snapshot` with the entry's palette and variety, checked against the snapshot's
    /// records: a crest's bead is held when the gate on its spoke holds, misplaced when that gate does not hold, stray
    /// when no gate has its spoke (research D2).
    static func checkedStates(_ entry: PolarCurriculumEntry,
                              snapshot: PolarSceneSnapshot) throws -> WaveglassStateUniforms {
        let id: String = entry.level.id
        let states: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: snapshot, level: entry.level,
                                                                    palette: palette(entry),
                                                                    variety: try variety(entry))
        for (c, spoke) in snapshot.rim.crests.enumerated() {
            var expected: Int = beadStray
            for record in snapshot.gates where record.spoke == spoke {
                expected = record.holds ? beadHeld : beadMisplaced
            }
            #expect(beadState(states, c) == expected, "\(id): bead \(c) state")
        }
        for (g, record) in snapshot.gates.enumerated() {
            #expect(flag(states.gates, g) == record.holds, "\(id): gate \(g) state")
        }
        for (s, record) in snapshot.shards.enumerated() {
            #expect(flag(states.shards, s) == record.crossed, "\(id): shard \(s) state")
        }
        #expect(states.solved == (snapshot.judgement == "solved"), "\(id): the solved flag is the judgement's")
        #expect(states.palette == palette(entry), "\(id): the palette is the entry's")
        return states
    }

    /// Draws `entry` at `setting` (its target setting when nil, where every gate is then checked holding, no shard
    /// crossed, no bead misplaced or stray and the iris solved), beat 0 and `tier`: the lit drawing without glow, the
    /// steady drawing and the glowing effect scene, all on one host at `size` × `size`, then the masks.
    static func measure(_ entry: PolarCurriculumEntry, tier: Int, size: Int = PolarWaveglassLitStillTests.size,
                        setting: PolarSetting? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let drawn: PolarSetting = setting ?? entry.target
        let snapshot: PolarSceneSnapshot = try scene(entry, setting: drawn, tier: tier)
        let parts: [PolarScenePart] = coded(snapshot, level: entry.level)
        let states: WaveglassStateUniforms = try checkedStates(entry, snapshot: snapshot)
        if setting == nil {
            #expect(states.solved, "\(id): the iris is solved at the target setting")
            for record in snapshot.gates {
                #expect(record.holds, "\(id): gate \(record.gate) does not hold at the target setting")
            }
            for record in snapshot.shards {
                #expect(!record.crossed, "\(id): shard \(record.shard) is crossed at the target setting")
            }
            for c in 0..<snapshot.rim.crests.count {
                #expect(beadState(states, c) == beadHeld, "\(id): bead \(c) is not held at the target setting")
            }
        }

        let plain: PolarWaveglassLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plain.fallbackReason == nil, "\(label): \(plain.fallbackReason ?? "")")
        #expect(plain.codeReason == nil, "\(label): \(plain.codeReason ?? "")")

        let held: PolarWaveglassLitDrawing = try drawing(entry, setting: drawn, tier: tier, look: try steadyLook(tier))
        held.setBeat(0)
        host.replaceScene(held)
        let steady: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(held.fallbackReason == nil, "\(label): the steady drawing draws lit")

        let lit: PolarWaveglassLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        lit.setBeat(0)
        let glowingScene: EffectScene = try glowing(lit, entry: entry, tier: tier)
        host.replaceScene(glowingScene)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowingScene.lastError == nil, "\(label): \(String(describing: glowingScene.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(lit.fallbackReason == nil, "\(label): the effect scene draws lit")
        #expect(lit.codeReason == nil, "\(label): every part is coded")
        #expect(lit.sceneReason == nil, "\(label): \(lit.sceneReason ?? "")")
        finish(host, label)

        return LitMeasure(id: id, tier: tier, entry: entry, setting: drawn, snapshot: snapshot, coded: parts,
                          states: states,
                          masks: masks(snapshot, coded: parts, states: states, level: entry.level, size: size),
                          withoutGlow: withoutGlow, withGlow: withGlow, steady: steady)
    }

    /// The mean linear luminance of `frame` over the set cells of `mask`, and their count.
    static func meanLuminance(_ frame: StillImage, _ mask: ProjectedCoverage) -> (mean: Double, pixels: Int) {
        var sum: Double = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            sum += luminance(frame.rgba, p * 4)
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : 0, pixels)
    }

    /// The mean linear colour of `frame` over the set cells of `mask`, and their count.
    static func meanColour(_ frame: StillImage, _ mask: ProjectedCoverage) -> (mean: SIMD3<Double>, pixels: Int) {
        mask.meanColour(rgba: frame.rgba, decode: decodeTable)
    }

    /// SC-002 luminance order on the steady frame before the glow pass (the glow's spill is SC-005's band): crest beads
    /// > rim > gates > disk > lenses > metal (the frame) > backdrop, absent classes skipped and counted (the beads, the
    /// rim and the backdrop must be present at the target settings). Each class is measured without the layers in
    /// front of it (see the file header).
    static func checkOrder(_ m: LitMeasure) {
        let frame: StillImage = m.steady
        let masks: SceneMasks = m.masks
        let names: [String] = ["beads", "rim", "gates", "disk", "lenses", "metal", "backdrop"]
        let metal: ProjectedCoverage = ProjectedCoverage.union([masks.layers[metalLayer], masks.layers[frameLayer]],
                                                               size: masks.parts.size)
        let measured: [ProjectedCoverage] = [
            without(masks.layers[beadsLayer], layers(masks, except: [beadsLayer, diskLayer, rimLayer]), erode: 0),
            without(masks.layers[rimLayer], layers(masks, except: [rimLayer, diskLayer]), erode: 0),
            without(masks.layers[gatesLayer], layers(masks, except: [gatesLayer, diskLayer, rimLayer]), erode: 0),
            without(masks.layers[diskLayer], layers(masks, except: [diskLayer]), erode: 1),
            without(masks.layers[lensLayer], layers(masks, except: [lensLayer]), erode: 0),
            without(metal, layers(masks, except: [metalLayer, frameLayer, diskLayer]), erode: 1),
            masks.background,
        ]
        let least: [Int] = [leastSmallPixels, 1, leastSmallPixels, leastPixels, leastSmallPixels, leastSmallPixels, 1]
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier)"
        var present: [(String, Double)] = []
        var counts: [Int] = []
        for slot in 0..<measured.count {
            let reading: (mean: Double, pixels: Int) = meanLuminance(frame, measured[slot])
            counts.append(reading.pixels)
            guard reading.pixels >= least[slot] else { continue }
            present.append((names[slot], reading.mean))
            line += " \(names[slot])=\(String(format: "%.4f", reading.mean))/\(reading.pixels)"
        }
        line += " skipped=\(measured.count - present.count)"
        print(line)
        #expect(counts[0] > 0, "\(m.id): no held bead pixel")
        #expect(counts[1] > 0, "\(m.id): no rim pixel")
        #expect(counts[6] > 0, "\(m.id): no backdrop pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// SC-002, US2 AC3: on the steady frame the rim tube near the largest-radius spoke is brighter than near the
    /// smallest-radius spoke (first such spokes in spoke order). The neighbourhood of a spoke is the projected sphere
    /// of radius `spokeReach` around its rim point (`PolarWaveglassSceneCompiler.spokePoint`); the rim is measured
    /// without every layer in front of it and without the other neighbourhood. Skipped (and printed) when the radii
    /// are all equal or a neighbourhood holds fewer than `leastSmallPixels`. Returns whether it compared.
    @discardableResult
    static func checkRimSpokes(_ m: LitMeasure) throws -> Bool {
        let radii: [Int] = m.snapshot.rim.radii
        var far: Int = 0
        var near: Int = 0
        for j in 0..<radii.count {
            if radii[j] > radii[far] { far = j }
            if radii[j] < radii[near] { near = j }
        }
        guard !radii.isEmpty, radii[far] != radii[near] else {
            print("PROBE lit-rim-spokes \(m.id) tier=\(m.tier) skipped reason=equal-radii")
            return false
        }
        let matrix: Mat4 = viewProjection(m.snapshot)
        let size: Int = m.masks.parts.size
        let rim: ProjectedCoverage = without(m.masks.layers[rimLayer],
                                             layers(m.masks, except: [rimLayer, diskLayer]), erode: 0)
        let tubeZ: Double = PolarWaveglassSceneCompiler.rimTubeZ
        let farBall: Mesh = try Mesh.sphere(centre: PolarWaveglassSceneCompiler.spokePoint(far, radius: radii[far],
                                                                                           z: tubeZ),
                                            radius: spokeReach, segments: 6)
        let nearBall: Mesh = try Mesh.sphere(centre: PolarWaveglassSceneCompiler.spokePoint(near, radius: radii[near],
                                                                                            z: tubeZ),
                                             radius: spokeReach, segments: 6)
        let farZone: ProjectedCoverage = ProjectedCoverage.mask([farBall], viewProjection: matrix, size: size)
        let nearZone: ProjectedCoverage = ProjectedCoverage.mask([nearBall], viewProjection: matrix, size: size)
        let farRim: ProjectedCoverage = without(intersection(rim, farZone), [nearZone], erode: 0)
        let nearRim: ProjectedCoverage = without(intersection(rim, nearZone), [farZone], erode: 0)
        let farReading: (mean: Double, pixels: Int) = meanLuminance(m.steady, farRim)
        let nearReading: (mean: Double, pixels: Int) = meanLuminance(m.steady, nearRim)
        let line: String = "PROBE lit-rim-spokes \(m.id) tier=\(m.tier) far=s\(far):r\(radii[far]):"
            + "\(String(format: "%.4f", farReading.mean))/\(farReading.pixels) near=s\(near):r\(radii[near]):"
            + "\(String(format: "%.4f", nearReading.mean))/\(nearReading.pixels)"
        guard farReading.pixels >= leastSmallPixels, nearReading.pixels >= leastSmallPixels else {
            print(line + " skipped reason=few-pixels")
            return false
        }
        print(line)
        #expect(farReading.mean > nearReading.mean, Comment(rawValue: "\(m.id) tier \(m.tier): rim near spoke \(far) "
                + "(radius \(radii[far])) \(farReading.mean) ≤ near spoke \(near) (radius \(radii[near])) "
                + "\(nearReading.mean)"))
        return true
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the held beads' and the rim's silhouettes), and the far backdrop's
    /// mean luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowingFrame: StillImage = withGlow ?? m.withGlow
        let plain: StillImage = m.withoutGlow
        let glowing: (Int) -> Double = { (p: Int) -> Double in Self.luminance(glowingFrame.rgba, p * 4) }
        let unlit: (Int) -> Double = { (p: Int) -> Double in Self.luminance(plain.rgba, p * 4) }
        // The band is outside the sources' silhouettes only (SC-005): the parts around them count.
        let band: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.glowSource, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        let far: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        print("PROBE glow-band \(m.id) tier=\(m.tier) size=\(glowingFrame.width) "
              + "gain=\(String(format: "%.5f", band.gain)) band=\(band.band) "
              + "backdrop=\(String(format: "%.5f", far.far)) far=\(far.farCount)")
        return (band.gain, band.band, far.far, far.farCount)
    }

    /// The keys of the parts of two coded part lists of one level whose meshes differ; nil if the lists disagree.
    static func changedParts(_ before: [PolarScenePart], _ after: [PolarScenePart]) -> [PolarStillPartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [PolarStillPartKey] = []
        for i in 0..<before.count {
            let old: PolarScenePart = before[i]
            let new: PolarScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(PolarStillPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: PolarWaveglassLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<PolarStillPartKey>.expectedBuilds(
            builds: builds, programs: programs, retired: retired, changed: changed, parts: parts, classes: classes)
        if expected.bounded {
            #expect(drawing.partBuilds == expected.partBuilds,
                    "\(label): the \(changed) changed parts, then all \(parts) parts once after the bound")
            #expect(drawing.retiredCount == 0, "\(label): the bound released every retired renderer")
            #expect(drawing.programBuilds == expected.programBuilds,
                    "\(label): the retire bound rebuilds each class's program once")
        } else {
            #expect(drawing.partBuilds == expected.partBuilds,
                    "\(label): only the \(changed) changed parts are rebuilt")
            #expect(drawing.programBuilds == expected.programBuilds, "\(label): no program is recompiled")
        }
        return expected.bounded
    }

    /// The renderers the drawing keeps for `snapshot`: one per part and the backdrop quad.
    static func drawnParts(_ snapshot: PolarSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct programs drawn for `snapshot` (one per part kind present, and the backdrop's own).
    static func classCount(_ snapshot: PolarSceneSnapshot) -> Int {
        var programs: Set<Int> = [backdropProgram]
        for part in snapshot.parts {
            if let program = Self.programs[part.kind] { programs.insert(program) }
        }
        return programs.count
    }

    /// `mesh` without its last vertex and without every triangle that uses it (the doctored rim of the code test).
    static func withoutLastVertex(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        let last: UInt32 = UInt32(mesh.positions.count - 1)
        copy.positions.removeLast()
        if copy.normals.count > Int(last) { copy.normals.removeLast() }
        if copy.uvs.count > Int(last) { copy.uvs.removeLast() }
        var indices: [UInt32] = []
        indices.reserveCapacity(mesh.indices.count)
        for t in 0..<mesh.triangleCount {
            let a: UInt32 = mesh.indices[t * 3]
            let b: UInt32 = mesh.indices[t * 3 + 1]
            let c: UInt32 = mesh.indices[t * 3 + 2]
            if a == last || b == last || c == last { continue }
            indices.append(a)
            indices.append(b)
            indices.append(c)
        }
        copy.indices = indices
        return copy
    }

    /// Whether `setting` crosses a shard of `level`: some shard's swept interval of the core's readout meets its band
    /// (the core's own rule for a crossed shard).
    static func crossesAShard(_ level: PolarWaveglassLevel, setting: PolarSetting) -> Bool {
        guard !level.shards.isEmpty else { return false }
        let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
        for (s, shard) in level.shards.enumerated() where s < readout.sweeps.count {
            let sweep: ClosedRange<Int> = readout.sweeps[s]
            if sweep.lowerBound <= shard.hi && shard.lo <= sweep.upperBound { return true }
        }
        return false
    }

    /// The largest linear luminance of `partClass` in the twin over the parity grid at `look` (the fallback check
    /// when no level shows the class at a start setting).
    static func twinWorst(_ partClass: WaveglassPartClass, look: WaveglassLook) -> Double {
        var worst: Double = 0
        for cy in 0..<ParityGrid.side {
            for cx in 0..<ParityGrid.side {
                let colour: SIMD3<Double> = WaveglassShading.linear(class: partClass, normal: ParityGrid.normal(cx),
                                                                    toViewer: ParityGrid.toViewer(cy), look: look)
                worst = max(worst, LitShading.luminance(colour))
            }
        }
        return worst
    }

    /// The glow's soft start of the tier-0 look (recorded as an issue and 0 when tier 0 has no glow).
    static func softStart() throws -> Double {
        guard let glow = try look(0).glow else {
            Issue.record("tier 0 has a glow")
            return 0
        }
        return glow.softStart
    }

    // MARK: - T-R03G0905-014 glow band and dark backdrop (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        for id in Self.stillIDs {
            let entry: PolarCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0905-014 flashes (SC-006, research D7)

    @Test func beatDoesNotFlash() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: WaveglassLook = try Self.look(0)
        #expect(look.beatPeriod == Self.flashBeats, "the flash test draws one beat period")
        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, entry: entry, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        let perSide: Int = Self.flashSize / Self.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        for beat in 0..<Self.flashBeats {
            drawing.setBeat(beat)
            let image: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                             time: Double(beat) / 60)
            let means: [Double] = FlashCounter.regionMeans(rgba: image.rgba, width: image.width,
                                                           height: image.height, region: Self.regionSize)
            for region in 0..<min(means.count, series.count) { series[region].append(means[region]) }
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        Self.finish(host, "flashes")

        var worst: Int = 0
        var worstRegion: Int = 0
        for (region, values) in series.enumerated() {
            #expect(values.count == Self.flashBeats, "region \(region): \(values.count) samples")
            let flashes: Int = FlashCounter.mostInWindow(values, window: Self.flashWindow, swing: Self.flashSwing,
                                                         darker: Self.flashDarker)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE flashes \(entry.level.id) max=\(worst) region=\(worstRegion) regions=\(series.count) "
              + "beats=\(Self.flashBeats) window=\(Self.flashWindow)")
        #expect(worst <= Self.flashLimit, "region \(worstRegion) flashes \(worst) times in one window")
    }

    // MARK: - T-R03G0905-014 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry, reduceFlashing: true)
        drawing.setBeat(0)
        let reduced: EffectScene = try Self.glowing(drawing, entry: entry, tier: 0, reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced)
        let image: StillImage = try host.renderOffscreen(width: Self.bandSize, height: Self.bandSize, time: 0)
        #expect(reduced.lastError == nil, "\(String(describing: reduced.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        let order: [String] = reduced.renderer?.lastOrder ?? []
        #expect(order.contains(GlowSetting.flashLimitPassID), "the glow graph's limiter runs: \(order)")
        #expect(!order.contains(EffectScene.flashLimitPassID), "the limiter runs once: \(order)")
        Self.finish(host, "reduce-flashing")
        let base: Double = Self.glowStatistics(full).gain
        let gain: Double = Self.glowStatistics(full, withGlow: image).gain
        let ratio: Double = base > 0 ? gain / base : 0
        print("PROBE reduce-flashing \(full.id) gain=\(String(format: "%.5f", gain)) "
              + "full=\(String(format: "%.5f", base)) ratio=\(String(format: "%.3f", ratio)) "
              + "passes=\(order.joined(separator: ","))")
        #expect(ratio >= 0.3 && ratio <= 0.7, "band gain ratio \(ratio) with Reduce Flashing")
    }

    // MARK: - T-R03G0905-014 Reduce Motion holds the beat (SC-006, FR-003)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, entry: entry, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = Self.flashSize
        let later: Double = Double(Self.heldFrame) / 60
        drawing.setReduceMotion(true)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.setBeat(Self.heldFrame)
        let held: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        drawing.setReduceMotion(false)
        drawing.setBeat(Self.heldFrame)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Self.finish(host, "reduce-motion")
        print("PROBE reduce-motion \(entry.level.id) equal=\(first == held) animated=\(first != moving) "
              + "frame=\(Self.heldFrame)")
        #expect(first == held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        #expect(first != moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G0905-015 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier, size: Self.workSize)
            Self.checkOrder(m)
            try Self.checkRimSpokes(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    @Test func tierStepsRebuildOnlyChangedDetail() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: PolarWaveglassLevel = entry.level
        var snapshot: PolarSceneSnapshot = try Self.scene(entry, tier: 0)
        var coded: [PolarScenePart] = Self.coded(snapshot, level: level)
        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, entry: entry, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: PolarSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextCoded: [PolarScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            drawing.setLook(try Self.look(tier))
            try Self.applyGlow(scene, entry: entry, tier: tier)
            _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            let bounded: Bool = Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired,
                                                    changed: changed.count, parts: Self.drawnParts(next),
                                                    classes: Self.classCount(next), label: "tier \(tier)")
            if bounded { releases += 1 }
            #expect(scene.lastError == nil, "tier \(tier): \(String(describing: scene.lastError))")
            #expect(drawing.fallbackReason == nil, "tier \(tier): \(drawing.fallbackReason ?? "")")
            #expect(scene.bypassEffects == (tier == 3), "tier \(tier): the glow runs exactly when the tier has one")
            snapshot = next
            coded = nextCoded
        }
        print("PROBE lit-tier-steps \(level.id) parts=\(snapshot.parts.count) builds=\(drawing.partBuilds) "
              + "programs=\(drawing.programBuilds) bounded-releases=\(releases)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G0905-015 (SC-007; FR-004, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry("pw-041", in: curriculum)
        let play: PolarWaveglassPlay = PolarWaveglassPlay(level: entry.level)
        let stateBefore: String = play.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: PolarSceneSnapshot = try Self.scene(entry, setting: play.setting)
        let digestBefore: String = snapshot.digest
        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry, setting: play.setting)
        let scene: EffectScene = try Self.glowing(drawing, entry: entry, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            drawing.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(drawing.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: PolarSceneSnapshot = try Self.scene(entry, setting: play.setting)
        print("PROBE lit-play \(entry.level.id) state=\(play.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheFlatScene() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry("pw-021", in: curriculum)
        let snapshot: PolarSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: PolarWaveglassLitDrawing = try Self.drawing(entry)
        setupFailure.failSetupForTesting = true
        let buildFailure: PolarWaveglassLitDrawing = try Self.drawing(entry)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, PolarWaveglassLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            let count: Int = StillProbe.litPixels(image)
            print("PROBE lit-fallback \(entry.level.id) \(name) lit=\(count) reason=\(drawing.fallbackReason ?? "nil")")
            #expect(drawing.fallbackReason != nil, "\(name): a forced failure reports a reason")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            #expect(count > 0, "\(name): the flat fallback draws the scene, not an empty frame")
            Self.finish(host, "fallback \(name)")
        }
    }

    /// Research D1: a snapshot whose rim mesh lost its last vertex (and the triangles using it) cannot be coded, since
    /// its vertex total no longer equals the runs; the drawing records `codeReason`, draws that part lit uncoded (no
    /// `fallbackReason`) and draws a non-empty frame.
    @Test func lostVertexSetsTheCodeReason() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry("pw-021", in: curriculum)
        let base: PolarSceneSnapshot = try Self.scene(entry)
        var parts: [PolarScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .rim {
            replaced = i
            break
        }
        guard let slot = replaced else {
            Issue.record("pw-021 needs a rim part")
            return
        }
        let rim: PolarScenePart = parts[slot]
        let doctoredMesh: Mesh = Self.withoutLastVertex(rim.mesh)
        #expect(doctoredMesh.positions.count == rim.mesh.positions.count - 1, "one vertex is removed")
        parts[slot] = PolarScenePart(kind: .rim, index: rim.index, role: rim.role, mesh: doctoredMesh)
        let doctored: PolarSceneSnapshot = PolarSceneSnapshot(
            levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
            detailTier: base.detailTier, parts: parts, rim: base.rim, lenses: base.lenses, gates: base.gates,
            shards: base.shards, judgement: base.judgement, vertexCount: base.vertexCount - 1,
            drawCalls: base.drawCalls, boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius)
        let cpu: (parts: [PolarScenePart], reason: String?) = WaveglassPartCodes.codedParts(doctored,
                                                                                           level: entry.level)
        let cpuReason: String = cpu.reason ?? ""
        #expect(cpuReason.contains(PolarPartKind.rim.rawValue), "the doctored rim part is refused: \(cpuReason)")
        #expect(cpu.parts.count == base.parts.count, "every part is still drawn")

        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = StillProbe.litPixels(image)
        print("PROBE lit-code \(entry.level.id) rim lit=\(count) reason=\(drawing.codeReason ?? "nil")")
        #expect(drawing.codeReason != nil, "the uncoded rim part is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "code")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try Self.entry("pw-001", in: curriculum)
        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, entry: entry, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.workSize
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(StillProbe.litPixels(first) > 0, "the first frame shows the scene")
        #expect(drawing.gpuParts > 0, "the first frame builds the parts")

        drawing.releaseGPU()
        #expect(drawing.gpuParts == 0, "releaseGPU holds no part")
        let afterRelease: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterRelease == first, "the frame after releaseGPU")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context generation")
        let afterRecreate: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterRecreate == first, "the frame on the new context")

        let small: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: 0)
        #expect(small.width == Self.flashSize && small.height == Self.flashSize, "the resized frame")
        let afterResize: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterResize == first, "the frame after a resize to 128 px and back")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(drawing.gpuParts == 0, "the memory warning releases every part")
        let afterWarning: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterWarning == first, "the frame after the memory warning")

        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-lifecycle release=\(afterRelease == first) context=\(afterRecreate == first) "
              + "resize=\(afterResize == first) warning=\(afterWarning == first)")
        Self.finish(host, "lifecycle")
    }

    /// FR-004: bead, gate, shard and solved states are uniforms. From the start to the target setting of the first
    /// still level whose gate or shard states differ there, only the disk, the rim and lenses may be rebuilt (never the
    /// frame, the gates or the shards); equal settings and a beat change rebuild nothing.
    @Test func stateChangeRebuildsNoGatesOrShards() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        var found: PolarCurriculumEntry?
        var before: PolarSceneSnapshot?
        var after: PolarSceneSnapshot?
        for id in Self.stillIDs {
            let candidate: PolarCurriculumEntry = try Self.entry(id, in: curriculum)
            let startScene: PolarSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting)
            let targetScene: PolarSceneSnapshot = try Self.scene(candidate)
            var differs: Bool = false
            for (g, record) in startScene.gates.enumerated()
            where g < targetScene.gates.count && targetScene.gates[g].holds != record.holds {
                differs = true
            }
            for (s, record) in startScene.shards.enumerated()
            where s < targetScene.shards.count && targetScene.shards[s].crossed != record.crossed {
                differs = true
            }
            if differs {
                found = candidate
                before = startScene
                after = targetScene
                break
            }
        }
        guard let entry = found, let startScene = before, let targetScene = after else {
            Issue.record("no still level changes a gate or shard state from its start to its target setting")
            return
        }
        let level: PolarWaveglassLevel = entry.level
        let start: PolarSetting = level.startSetting
        guard let changed = Self.changedParts(Self.coded(startScene, level: level),
                                              Self.coded(targetScene, level: level)) else {
            Issue.record("the setting change changed the part list")
            return
        }
        let movable: Set<PolarPartKind> = [.disk, .rim, .lens]
        for key in changed {
            #expect(movable.contains(key.kind),
                    "\(level.id): \(key.kind.rawValue) \(key.index) changes with the setting")
        }
        let statesBefore: WaveglassStateUniforms = try Self.checkedStates(entry, snapshot: startScene)
        let statesAfter: WaveglassStateUniforms = try Self.checkedStates(entry, snapshot: targetScene)
        var flipped: Int = 0
        for g in 0..<startScene.gates.count
        where Self.flag(statesBefore.gates, g) != Self.flag(statesAfter.gates, g) {
            flipped += 1
        }
        for s in 0..<startScene.shards.count
        where Self.flag(statesBefore.shards, s) != Self.flag(statesAfter.shards, s) {
            flipped += 1
        }
        #expect(flipped > 0, "the setting change flips at least one gate or shard state")

        let drawing: PolarWaveglassLitDrawing = try Self.drawing(entry, setting: start)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(startScene), "every part and the backdrop are built once")
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let retired: Int = drawing.retiredCount

        drawing.update(setting: entry.target)
        let updated: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired, changed: changed.count,
                            parts: Self.drawnParts(targetScene), classes: Self.classCount(targetScene),
                            label: "gate or shard state change")
        let afterUpdate: Int = drawing.partBuilds
        drawing.update(setting: entry.target)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "an equal setting rebuilds nothing")
        drawing.setBeat(Self.laterBeat)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "a beat change rebuilds nothing")
        drawing.setBeat(0)

        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(drawing.codeReason ?? "")")
        #expect(drawing.sceneReason == nil, "\(drawing.sceneReason ?? "")")
        print("PROBE lit-state-rebuilds \(level.id) parts=\(startScene.parts.count) changed=\(changed.count) "
              + "flipped=\(flipped)")
        Self.finish(host, "state-rebuilds")
    }

    // MARK: - T-R03G0905-015 warning beads and a crossed shard at a start setting (US3, SC-004)

    @Test func startSettingWarningBeadsAreDrawn() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let look: WaveglassLook = try Self.look(0)
        let softStart: Double = try Self.softStart()
        let cap: Double = LitShading.encode(SIMD3<Double>(repeating: Self.misplacedCap)).x
        var found: PolarCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: PolarCurriculumEntry = try Self.entry(id, in: curriculum)
            let startScene: PolarSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting)
            let states: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: startScene, level: candidate.level,
                                                                        palette: Self.palette(candidate),
                                                                        variety: try Self.variety(candidate))
            var warns: Bool = false
            for c in 0..<startScene.rim.crests.count where Self.beadState(states, c) != Self.beadHeld { warns = true }
            if warns {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            // No still level has a misplaced or stray bead at its start setting: the twin carries the check (SC-004).
            let misplaced: Double = Self.twinWorst(.beadMisplaced, look: look)
            let stray: Double = Self.twinWorst(.beadStray, look: look)
            print("PROBE lit-bead none reason=no-still-start-has-a-warning-bead twin-misplaced="
                  + "\(String(format: "%.5f", misplaced)) twin-stray=\(String(format: "%.5f", stray)) "
                  + "softStart=\(String(format: "%.5f", softStart))")
            #expect(misplaced <= Self.misplacedCap + 1e-9, "the twin's misplaced bead \(misplaced) is above the cap")
            #expect(stray < softStart, "the twin's stray bead \(stray) is not below the soft start \(softStart)")
            return
        }
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: entry.level.startSetting)
        let others: [ProjectedCoverage] = [
            m.masks.layers[Self.gatesLayer], m.masks.layers[Self.lensLayer], m.masks.layers[Self.metalLayer],
            m.masks.layers[Self.shardsLayer], m.masks.layers[Self.frameLayer],
        ]
        var checked: Int = 0
        var skipped: Int = 0
        var warned: Int = 0
        var line: String = "PROBE lit-bead \(m.id)"
        for c in 0..<m.snapshot.rim.crests.count {
            let state: Int = Self.beadState(m.states, c)
            guard state != Self.beadHeld else { continue }
            warned += 1
            guard let cells = m.masks.beads[c] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, bead) in m.masks.beads where other != c { excluded.append(bead) }
            let measured: ProjectedCoverage = Self.apart(cells, excluded, margin: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastSmallPixels else {
                skipped += 1
                continue
            }
            checked += 1
            if state == Self.beadMisplaced {
                let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: reading.mean)).x
                line += " misplaced\(c)=\(String(format: "%.5f", encoded))/\(reading.pixels)"
                #expect(encoded <= cap + 1.0 / 255,
                        "\(m.id): misplaced bead \(c) luminance \(reading.mean) (encoded \(encoded)) above \(cap)")
            } else {
                let colour: (mean: SIMD3<Double>, pixels: Int) = Self.meanColour(m.withoutGlow, measured)
                line += " stray\(c)=\(String(format: "%.5f", reading.mean))/"
                    + "\(String(format: "%.3f", colour.mean.x)),\(String(format: "%.3f", colour.mean.y)),"
                    + "\(String(format: "%.3f", colour.mean.z))/\(reading.pixels)"
                #expect(reading.mean < softStart,
                        "\(m.id): stray bead \(c) luminance \(reading.mean) not below the soft start \(softStart)")
                #expect(colour.mean.x > colour.mean.y && colour.mean.x > colour.mean.z,
                        "\(m.id): stray bead \(c) is not red: \(colour.mean)")
            }
        }
        print(line + " cap=\(String(format: "%.5f", cap)) softStart=\(String(format: "%.5f", softStart)) "
              + "warned=\(warned) checked=\(checked) skipped=\(skipped)")
        #expect(warned > 0, "\(m.id): the start setting has a misplaced or stray bead, so a bead state is set")
        #expect(checked > 0, "\(m.id): no warning bead has \(Self.leastSmallPixels) measured pixels")
    }

    @Test func startSettingCrossedShardIsRed() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let look: WaveglassLook = try Self.look(0)
        let softStart: Double = try Self.softStart()
        var found: PolarCurriculumEntry?
        for candidate in curriculum.entries
        where Self.crossesAShard(candidate.level, setting: candidate.level.startSetting) {
            found = candidate
            break
        }
        guard let entry = found else {
            // No start setting crosses a shard: the twin carries the check (SC-004).
            let worst: Double = Self.twinWorst(.shardCrossed, look: look)
            print("PROBE lit-shard none reason=no-start-crosses-a-shard twin-max=\(String(format: "%.5f", worst)) "
                  + "softStart=\(String(format: "%.5f", softStart))")
            #expect(worst < softStart, "the twin's crossed shard \(worst) is not below the soft start \(softStart)")
            return
        }
        let start: PolarSetting = entry.level.startSetting
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: start)
        let others: [ProjectedCoverage] = Self.layers(m.masks, except: [Self.shardsLayer, Self.diskLayer])
        var checked: Int = 0
        var skipped: Int = 0
        var crossed: Int = 0
        var line: String = "PROBE lit-shard \(m.id)"
        for s in 0..<m.snapshot.shards.count where Self.flag(m.states.shards, s) {
            crossed += 1
            guard let band = m.masks.shards[s] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, cells) in m.masks.shards where other != s { excluded.append(cells) }
            let measured: ProjectedCoverage = Self.apart(band, excluded, margin: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastShardPixels else {
                skipped += 1
                continue
            }
            let colour: (mean: SIMD3<Double>, pixels: Int) = Self.meanColour(m.withoutGlow, measured)
            checked += 1
            line += " s\(s)=\(String(format: "%.5f", reading.mean))/"
                + "\(String(format: "%.3f", colour.mean.x)),\(String(format: "%.3f", colour.mean.y)),"
                + "\(String(format: "%.3f", colour.mean.z))/\(reading.pixels)"
            #expect(reading.mean < softStart,
                    "\(m.id): crossed shard \(s) luminance \(reading.mean) not below the soft start \(softStart)")
            #expect(colour.mean.x > colour.mean.y && colour.mean.x > colour.mean.z,
                    "\(m.id): crossed shard \(s) is not red: \(colour.mean)")
        }
        print(line + " softStart=\(String(format: "%.5f", softStart)) crossed=\(crossed) checked=\(checked) "
              + "skipped=\(skipped)")
        #expect(crossed > 0, "\(m.id): the start setting crosses a shard, so a shard flag is set")
        #expect(checked > 0, "\(m.id): no crossed shard has \(Self.leastShardPixels) measured pixels")
    }

    // MARK: - T-R03G0905-016 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stillIDs {
            let entry: PolarCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            try Self.checkRimSpokes(m)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: folder)
            print(StillProbe.line(id: id, sha256: hex))
        }
    }
}
#endif
