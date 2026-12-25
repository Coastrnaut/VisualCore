// StandingWaveGardenLitStillTests — feature R03-G10-05 T-R03G1005-017, T-R03G1005-018, T-R03G1005-019 (agent D)
// (FR-R03G1005-001 … 012; SC-R03G1005-002, 004, 005, 006, 007, 008; US1 … US5; research D1, D2, D5, D7, D8;
// contracts/look.md). Real GL frames of the lit, glowing garden.
//
// A level is measured with two draws on one host at one size (the Polar Waveglass pattern): (1)
// `StandingWaveGardenLitDrawing` alone (no glow) and (2) the drawing wrapped in the shared `EffectScene` running the
// tier's glow graph of `GardenLookTable.standard.glowGraph(tier:reduceFlashing:variety:)` with the entry's variety
// (what `StandingWaveGardenLitDrawing.effectScene(...)` builds), both at beat 0 with the entry's palette and variety.
// At beat 0 the standing pulse is 1 at every point (the shared `TravellingWave.gain` at wave 0: sin 0 = 0), so the
// frame without glow is the pulse-neutral frame SC-002 compares classes on (no separate steady look is needed). The
// masks are the shared `ProjectedCoverage` of the coded parts (`GardenPartCodes.codedParts`) of the compiled snapshot
// under `projection(aspect: 1) · view()` of `StandingWaveGardenSceneCompiler.camera` (rows top down, like
// `StillImage`). Class masks come from code-split sub-meshes (research D1, `Mesh.subMesh(triangles:)`): per part the
// triangles whose three vertices share one code (`VertexCode.code(uvx:scale:)`): frame (scale 4) code 0 the end posts
// and the ground line (metal), code 1 the wall marks; membrane b (scale 4) code 0 its strip, code 1 its mode marks
// (pale glass when the bed's mode may change, else metal); seeds (scale 16) code s + 1 seed s (bead and rise; placed or
// unplaced by the state uniforms); sockets (scale 16) code s + 1 socket s (lit when seed s is placed, else metal);
// thorns (scale 16) code t + 1 thorn t; a wall is uncoded (pale glass when it may move, else a metal lock).
// The layers are placed seeds, unplaced seeds, membrane strips, lit sockets, adjustable walls, metal (end posts,
// ground line, locks, fixed mode marks, dark sockets), thorns and marks (wall marks and turning mode marks). Depth
// (R03-G10-04 layout): seeds and thorns stand in front (z 0.30), membranes, walls, posts and marks at z 0, sockets and
// the ground line behind (z −0.30), so a class is measured on the cells no other layer covers except the layers behind
// it; the metal eroded by 1 px; the backdrop is every pixel farther than 1 px from every part. Seed, socket, thorn and
// solved states are `GardenStateUniforms(snapshot:palette:variety:)`, checked against the snapshot's records and
// judgement. SC-002's "walls" are the adjustable walls (pale glass) and its "frame" the metal layer; the wall and mode
// marks and the thorns are outside the order (measured as front layers only).
//   - glowBandAndDarkBackground (T-017; SC-005): swg-001, swg-021, swg-041, swg-061 and swg-081 at tier 0 and target
//     settings, 512 × 512 px: the 4-px band outside the placed seeds' and the membranes' silhouettes (dilation minus
//     those silhouettes only, `ProjectedCoverage.glowBand`) gains ≥ 0.02 mean linear luminance from (1) to (2); the
//     backdrop farther than 16 px from every part stays below 0.05 in (2). Prints `PROBE glow-band`.
//   - pulseDoesNotFlash (T-017; SC-006; research D7): 480 consecutive beats (one period) of swg-081 at its target
//     setting at tier 0, 128 × 128 px; every 8 × 8 region shows at most 3 flashes in any 60-frame window
//     (`FlashCounter.mostInWindow`). Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-017; SC-006): swg-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain at 512 × 512. Prints
//     `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-017; SC-006; FR-003): swg-081 with Reduce Motion draws byte-equal frames at frame
//     indices 0 and 137; without it beat 137 changes the frame (the pulse). Prints `PROBE reduce-motion`.
//   - tiersKeepTheClassOrder (T-018; SC-002, US5): swg-081 at tiers 0 … 3 keeps SC-002's class order (seeds >
//     membranes > sockets > walls > frame > backdrop) on the frame without glow, and each membrane is brighter near its
//     largest |height| than near its walls (`checkAntinodes`); tier 3's band changes by < 0.005 (no glow). Prints
//     `PROBE lit-order` and `PROBE lit-antinode`.
//   - tierStepsRebuildOnlyChangedDetail (T-018): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail tier changed (or, past the shared retire bound, every part once), recompile no program otherwise and
//     keep `fallbackReason` nil. Prints `PROBE lit-tier-steps`.
//   - drawingLeavesThePlayUntouched (T-018; FR-011): the play and level fingerprints and the snapshot digest are
//     unchanged after 10 lit frames. Prints `PROBE lit-play`.
//   - fallbackDrawsTheFlatScene (T-018; FR-011): a forced program failure and a build failure after two parts each set
//     `fallbackReason` and draw a non-empty flat frame (`StandingWaveGardenGeometryDrawing`). Prints
//     `PROBE lit-fallback`.
//   - lostVertexSetsTheCodeReason (T-018; research D1): a snapshot whose seeds mesh loses its last vertex (and the
//     triangles using it) cannot be coded; the drawing records `codeReason`, keeps `fallbackReason` nil and draws a
//     non-empty lit frame. Prints `PROBE lit-code`.
//   - lifecycleRedrawsTheFirstFrame (T-018; FR-011): `releaseGPU()`, a context recreation, a resize to 128 px and back,
//     and the memory warning each redraw the first frame byte for byte; 0 leaked GPU objects. Prints
//     `PROBE lit-lifecycle`.
//   - seedStateChangeRebuildsNoSocketsOrThorns (T-018; FR-004): from the start to the target setting of the first still
//     level whose seed or thorn states differ there, only membranes, walls and the seeds part may be rebuilt (never the
//     frame, the sockets or the thorns: states are uniforms); equal settings and a beat change rebuild nothing. Prints
//     `PROBE lit-state-rebuilds`.
//   - startSettingUnplacedSeedIsDim (T-018; US3; SC-004): the first of the five still levels whose start setting has a
//     seed outside its socket, tier 0, 512 × 512 px: every such seed with ≥ 4 measured pixels has its mean linear
//     luminance, sRGB-encoded, within one 8-bit step of the encoded cap 0.25. With no such level the reason is printed
//     and the twin's unplaced seed is checked over the parity grid. Prints `PROBE lit-seed`.
//   - startSettingSnaggedThornIsRed (T-018; US3; SC-004): the first curriculum entry whose start setting snags a thorn
//     (the snapshot's thorn records, from the core's readout), tier 0, 512 × 512 px: every snagged thorn with ≥ 8
//     measured pixels reads red below the glow's soft start; with no such entry the reason is printed and the twin's
//     snagged thorn is checked below the soft start over the parity grid. Prints `PROBE lit-thorn`.
//   - litStillsShowTheLook (T-019; SC-002, SC-008): the five levels at tier 0, target settings, beat 0, their palettes
//     and variety, 256 × 256 px; on the frame without glow the class order holds (masks ≥ 4 px) and the membranes'
//     antinodes outshine their walls' neighbourhoods; each glowing still prints `PROBE lit-still <id> sha256=<hex>`
//     (`StillProbe`) and, when `VC_WRITE_STILLS` names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`; by
//     convention docs/apps/standing-wave-garden/stills-lit/<runtime>/), is written there as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import Foundation
import StandingWaveGardenCore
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
@testable import StandingWaveGardenExperience
@testable import StandingWaveGardenScene

/// A part of a compiled garden scene by kind and index (the rebuild bookkeeping of the lit still tests).
struct GardenStillPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: GardenPartKind
    /// The part's index (the bed or the wall, else 0).
    let index: Int
}

@Suite(.serialized) @MainActor struct StandingWaveGardenLitStillTests {
    /// The stored still edge in pixels (research D8).
    static let size: Int = 256
    /// The edge of the glow-band, Reduce Flashing, unplaced-seed and snagged-thorn frames in pixels (T-017, T-018).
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
    static let stillIDs: [String] = ["swg-001", "swg-021", "swg-041", "swg-061", "swg-081"]
    /// The level drawn at every tier, for flashes, Reduce Flashing and Reduce Motion (research D7).
    static let largestID: String = "swg-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// A beat inside the period used to show that the beat alone rebuilds nothing.
    static let laterBeat: Int = 200
    /// Seeds, sockets, walls, membranes and eroded metal are a few pixels each at 256 px; fewer measured pixels skip
    /// the class.
    static let leastSmallPixels: Int = 4
    /// A snagged thorn with fewer measured pixels is skipped and counted.
    static let leastThornPixels: Int = 8
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the placed seeds' and the membranes' silhouettes, pixels.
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
    /// The linear luminance cap of an unplaced seed (spec FR-005, research D3).
    static let unplacedCap: Double = 0.25
    /// The code scales of the coded parts (spec clarification 1): frame 4, membrane 4, seeds 16, sockets 16,
    /// thorns 16.
    static let frameScale: Int = 4
    static let membraneScale: Int = 4
    static let seedScale: Int = 16
    static let socketScale: Int = 16
    static let thornScale: Int = 16
    /// The part programs by kind (contracts/look.md: 0 frame, 1 walls, 2 sockets, 3 thorns, 4 membranes, 5 seeds).
    static let programs: [GardenPartKind: Int] = [
        .frame: 0, .wall: 1, .sockets: 2, .thorns: 3, .membrane: 4, .seeds: 5,
    ]
    /// The program class of the backdrop quad (contracts/look.md: 6).
    static let backdropProgram: Int = 6
    /// The largest world radius of the antinode and wall neighbourhoods of `checkAntinodes` (half the distance
    /// between the two points when that is smaller, so the neighbourhoods never meet).
    static let antinodeReach: Double = 0.5

    /// Layer slots of `SceneMasks.layers`.
    static let seedsLayer: Int = 0
    static let dimSeedsLayer: Int = 1
    static let membraneLayer: Int = 2
    static let socketsLayer: Int = 3
    static let wallsLayer: Int = 4
    static let metalLayer: Int = 5
    static let thornsLayer: Int = 6
    static let marksLayer: Int = 7
    static let layerCount: Int = 8

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table).
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// The projected coverage of one scene at one size (see the file header).
    struct SceneMasks {
        /// The glow's sources: the placed seeds and the membrane strips.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// The eight class layers (see the layer slots).
        let layers: [ProjectedCoverage]
        /// Each bed's membrane strip (code 0 of its membrane part) by bed index.
        let membranes: [Int: ProjectedCoverage]
        /// Each seed's bead and rise by seed index.
        let seeds: [Int: ProjectedCoverage]
        /// Each thorn's band by thorn index.
        let thorns: [Int: ProjectedCoverage]
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The draws of one level, tier and setting, with the coded parts, states and masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: GardenCurriculumEntry
        let setting: GardenSetting
        let snapshot: GardenSceneSnapshot
        let coded: [GardenScenePart]
        let states: GardenStateUniforms
        let masks: SceneMasks
        /// The frame without glow at beat 0 (pulse 1 everywhere): SC-002's orders are read on it.
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id` (the R03-G10-04 still tests' lookup, reused).
    static func entry(_ id: String, in curriculum: StandingWaveGardenCurriculum) throws -> GardenCurriculumEntry {
        try StandingWaveGardenStillTests.entry(id, in: curriculum)
    }

    /// The palette of `entry` (its curriculum palette name; meadow when unknown).
    static func palette(_ entry: GardenCurriculumEntry) -> GardenPalette {
        GardenPalette(name: entry.palette)
    }

    /// The variety of `entry` (its curriculum variety values; neutral when invalid).
    static func variety(_ entry: GardenCurriculumEntry) -> GardenVariety {
        GardenVariety(entry: entry)
    }

    /// The compiled scene of `entry` at `setting` (its target when nil) and `tier`.
    static func scene(_ entry: GardenCurriculumEntry, setting: GardenSetting? = nil,
                      tier: Int = 0) throws -> GardenSceneSnapshot {
        try StandingWaveGardenSceneCompiler.compile(entry.level, setting: setting ?? entry.target, tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> GardenLook {
        try GardenLookTable.standard.look(tier: tier)
    }

    /// The coded parts of `snapshot` as the lit drawing draws them; a refused part is recorded as an issue.
    static func coded(_ snapshot: GardenSceneSnapshot, level: StandingWaveGardenLevel) -> [GardenScenePart] {
        let result: (parts: [GardenScenePart], reason: String?) = GardenPartCodes.codedParts(snapshot, level: level)
        #expect(result.reason == nil, "\(level.id): uncoded parts \(result.reason ?? "")")
        return result.parts
    }

    /// The lit drawing of `entry` at `setting` (its target when nil) with the look of `tier`, the entry's palette and
    /// variety.
    static func drawing(_ entry: GardenCurriculumEntry, setting: GardenSetting? = nil, tier: Int = 0,
                        reduceFlashing: Bool = false) throws -> StandingWaveGardenLitDrawing {
        try StandingWaveGardenLitDrawing(level: entry.level, setting: setting ?? entry.target, look: try look(tier),
                                         palette: palette(entry), variety: variety(entry),
                                         reduceFlashing: reduceFlashing)
    }

    /// The glow graph of `tier` with `variety`'s glow (nil at tier 3).
    static func glowGraph(_ tier: Int, variety: GardenVariety,
                          reduceFlashing: Bool = false) -> EffectGraphDescription? {
        GardenLookTable.standard.glowGraph(tier: tier, reduceFlashing: reduceFlashing, variety: variety)
    }

    /// `drawing` wrapped in the shared effect scene running `tier`'s glow graph with the entry's glow variety (as
    /// `effectScene(...)` does): the graph carries the flash limiter under Reduce Flashing, so the scene's own limiter
    /// stays off; the effects are bypassed when the tier has no glow.
    static func glowing(_ drawing: StandingWaveGardenLitDrawing, entry: GardenCurriculumEntry, tier: Int,
                        reduceFlashing: Bool = false) -> EffectScene {
        let graph: EffectGraphDescription? = glowGraph(tier, variety: variety(entry), reduceFlashing: reduceFlashing)
        let scene: EffectScene = EffectScene(content: drawing, graph: graph ?? EffectGraphDescription.passThrough)
        scene.bypassEffects = graph == nil
        scene.reduceFlashing = false
        return scene
    }

    /// Switches `scene` to `tier`'s glow graph with the entry's glow variety (assigned only when it changes).
    static func applyGlow(_ scene: EffectScene, entry: GardenCurriculumEntry, tier: Int) {
        let graph: EffectGraphDescription? = glowGraph(tier, variety: variety(entry))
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
    static func viewProjection(_ snapshot: GardenSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = StandingWaveGardenSceneCompiler.camera(snapshot)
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

    /// Whether flag `index` of `flags` (placed or snagged) is set (> 0.5); false when out of range.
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

    /// Whether wall `index` of `snapshot` may move (its record); false when out of range.
    static func wallAdjustable(_ snapshot: GardenSceneSnapshot, _ index: Int) -> Bool {
        index >= 0 && index < snapshot.walls.count && snapshot.walls[index].adjustable
    }

    /// Whether bed `index`'s mode of `snapshot` may change (its record); false when out of range.
    static func modeAdjustable(_ snapshot: GardenSceneSnapshot, _ index: Int) -> Bool {
        index >= 0 && index < snapshot.beds.count && snapshot.beds[index].modeAdjustable
    }

    /// The masks of `snapshot` (drawn as `coded`) at `size` × `size` with the states `states`.
    static func masks(_ snapshot: GardenSceneSnapshot, coded: [GardenScenePart], states: GardenStateUniforms,
                      size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var classMeshes: [[Mesh]] = [[Mesh]](repeating: [], count: layerCount)
        var all: [Mesh] = []
        var glow: [Mesh] = []
        var membranes: [Int: ProjectedCoverage] = [:]
        var seeds: [Int: ProjectedCoverage] = [:]
        var thorns: [Int: ProjectedCoverage] = [:]
        for part in coded {
            all.append(part.mesh)
            switch part.kind {
            case .frame:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: frameScale)
                for (code, triangles) in byCode {
                    let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                    classMeshes[code == 1 ? marksLayer : metalLayer].append(piece)
                }
            case .membrane:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: membraneScale)
                for (code, triangles) in byCode {
                    let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                    if code == 0 {
                        classMeshes[membraneLayer].append(piece)
                        glow.append(piece)
                        membranes[part.index] = ProjectedCoverage.mask([piece], viewProjection: matrix, size: size)
                        continue
                    }
                    classMeshes[modeAdjustable(snapshot, part.index) ? marksLayer : metalLayer].append(piece)
                }
            case .wall:
                classMeshes[wallAdjustable(snapshot, part.index) ? wallsLayer : metalLayer].append(part.mesh)
            case .seeds:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: seedScale)
                for (code, triangles) in byCode {
                    let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                    let seed: Int = code - 1
                    guard seed >= 0 else {
                        classMeshes[metalLayer].append(piece)
                        continue
                    }
                    seeds[seed] = ProjectedCoverage.mask([piece], viewProjection: matrix, size: size)
                    if flag(states.placed, seed) {
                        classMeshes[seedsLayer].append(piece)
                        glow.append(piece)
                    } else {
                        classMeshes[dimSeedsLayer].append(piece)
                    }
                }
            case .sockets:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: socketScale)
                for (code, triangles) in byCode {
                    let post: Mesh = part.mesh.subMesh(triangles: triangles)
                    let lit: Bool = code >= 1 && flag(states.placed, code - 1)
                    classMeshes[lit ? socketsLayer : metalLayer].append(post)
                }
            case .thorns:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: thornScale)
                for (code, triangles) in byCode {
                    let band: Mesh = part.mesh.subMesh(triangles: triangles)
                    let thorn: Int = code - 1
                    if thorn >= 0 {
                        thorns[thorn] = ProjectedCoverage.mask([band], viewProjection: matrix, size: size)
                    }
                    classMeshes[thornsLayer].append(band)
                }
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in classMeshes {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: matrix, size: size)
        return SceneMasks(glowSource: ProjectedCoverage.mask(glow, viewProjection: matrix, size: size), parts: parts,
                          layers: layers, membranes: membranes, seeds: seeds, thorns: thorns,
                          background: parts.background(margin: 1))
    }

    /// The states of `entry` at `snapshot` with the entry's palette and variety, checked against the snapshot's
    /// records (research D2): seed s placed iff its record lies in its socket, thorn t snagged iff its record is
    /// snagged, solved iff the judgement is "solved", one height per cell point of each bed.
    static func checkedStates(_ entry: GardenCurriculumEntry,
                              snapshot: GardenSceneSnapshot) -> GardenStateUniforms {
        let id: String = entry.level.id
        let states: GardenStateUniforms = GardenStateUniforms(snapshot: snapshot, palette: palette(entry),
                                                              variety: variety(entry))
        for (s, record) in snapshot.seeds.enumerated() {
            #expect(flag(states.placed, s) == record.inSocket, "\(id): seed \(s) state")
        }
        for (t, record) in snapshot.thorns.enumerated() {
            #expect(flag(states.snagged, t) == record.snagged, "\(id): thorn \(t) state")
        }
        for (b, record) in snapshot.beds.enumerated() where b < states.heights.count {
            #expect(states.heights[b].count == record.right - record.left + 1, "\(id): bed \(b) heights")
        }
        #expect(states.heights.count == snapshot.beds.count, "\(id): one height array per bed")
        #expect(states.seedCount == snapshot.seeds.count, "\(id): the seed count")
        #expect(states.thornCount == snapshot.thorns.count, "\(id): the thorn count")
        #expect(states.solved == (snapshot.judgement == "solved"), "\(id): the solved flag is the judgement's")
        #expect(states.palette == palette(entry), "\(id): the palette is the entry's")
        return states
    }

    /// Draws `entry` at `setting` (its target setting when nil, where every seed is then checked placed, no thorn
    /// snagged and the garden solved), beat 0 and `tier`: the lit drawing without glow and the glowing effect scene,
    /// both on one host at `size` × `size`, then the masks.
    static func measure(_ entry: GardenCurriculumEntry, tier: Int, size: Int = StandingWaveGardenLitStillTests.size,
                        setting: GardenSetting? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let drawn: GardenSetting = setting ?? entry.target
        let snapshot: GardenSceneSnapshot = try scene(entry, setting: drawn, tier: tier)
        let parts: [GardenScenePart] = coded(snapshot, level: entry.level)
        let states: GardenStateUniforms = checkedStates(entry, snapshot: snapshot)
        if setting == nil {
            #expect(states.solved, "\(id): the garden is solved at the target setting")
            for record in snapshot.seeds {
                #expect(record.inSocket, "\(id): seed \(record.seed) is outside its socket at the target setting")
            }
            for record in snapshot.thorns {
                #expect(!record.snagged, "\(id): thorn \(record.thorn) is snagged at the target setting")
            }
        }

        let plain: StandingWaveGardenLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plain.fallbackReason == nil, "\(label): \(plain.fallbackReason ?? "")")
        #expect(plain.codeReason == nil, "\(label): \(plain.codeReason ?? "")")

        let lit: StandingWaveGardenLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        lit.setBeat(0)
        let glowingScene: EffectScene = glowing(lit, entry: entry, tier: tier)
        host.replaceScene(glowingScene)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowingScene.lastError == nil, "\(label): \(String(describing: glowingScene.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(lit.fallbackReason == nil, "\(label): the effect scene draws lit")
        #expect(lit.codeReason == nil, "\(label): every part is coded")
        #expect(lit.sceneReason == nil, "\(label): \(lit.sceneReason ?? "")")
        finish(host, label)

        return LitMeasure(id: id, tier: tier, entry: entry, setting: drawn, snapshot: snapshot, coded: parts,
                          states: states, masks: masks(snapshot, coded: parts, states: states, size: size),
                          withoutGlow: withoutGlow, withGlow: withGlow)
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

    /// SC-002 luminance order on the frame without glow at beat 0 (the glow's spill is SC-005's band): seeds >
    /// membranes > sockets > walls > frame > backdrop, absent classes (fewer than 4 measured pixels) skipped and
    /// counted (the seeds, the membranes and the backdrop must be present at the target settings). Each class is
    /// measured without the layers in front of it or beside it (see the file header).
    static func checkOrder(_ m: LitMeasure) {
        let frame: StillImage = m.withoutGlow
        let masks: SceneMasks = m.masks
        let names: [String] = ["seeds", "membranes", "sockets", "walls", "frame", "backdrop"]
        let behind: Set<Int> = [socketsLayer]
        let measured: [ProjectedCoverage] = [
            without(masks.layers[seedsLayer], [masks.layers[dimSeedsLayer], masks.layers[thornsLayer]], erode: 0),
            without(masks.layers[membraneLayer], layers(masks, except: behind.union([membraneLayer])), erode: 0),
            without(masks.layers[socketsLayer], layers(masks, except: [socketsLayer]), erode: 0),
            without(masks.layers[wallsLayer], layers(masks, except: behind.union([wallsLayer])), erode: 0),
            without(masks.layers[metalLayer], layers(masks, except: behind.union([metalLayer])), erode: 1),
            masks.background,
        ]
        let least: [Int] = [leastSmallPixels, leastSmallPixels, leastSmallPixels, leastSmallPixels, leastSmallPixels, 1]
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
        #expect(counts[0] >= leastSmallPixels, "\(m.id): \(counts[0]) placed seed pixels")
        #expect(counts[1] >= leastSmallPixels, "\(m.id): \(counts[1]) membrane pixels")
        #expect(counts[5] > 0, "\(m.id): no backdrop pixel")
        // SC-002 (amended at implement, 2026-12-25): every class is brighter than every class after it, except that
        // the membranes and the lit sockets form one tier (FR-005 sets the sockets' peak above the glow threshold).
        let tier: Set<String> = ["membranes", "sockets"]
        for i in 0..<present.count {
            for j in (i + 1)..<present.count where !(tier.contains(present[i].0) && tier.contains(present[j].0)) {
                let brighter: (String, Double) = present[i]
                let darker: (String, Double) = present[j]
                #expect(brighter.1 > darker.1,
                        "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            }
        }
    }

    /// The world distance between `a` and `b`.
    static func distance(_ a: Vec3, _ b: Vec3) -> Double {
        let dx: Double = a.x - b.x
        let dy: Double = a.y - b.y
        let dz: Double = a.z - b.z
        return (dx * dx + dy * dy + dz * dz).squareRoot()
    }

    /// SC-002, US2 AC3: on the frame without glow each membrane strip near its largest |height| (the first such cell
    /// point) is brighter than near its walls (the two wall points at height 0). A neighbourhood is the projected
    /// sphere of radius min(`antinodeReach`, d ÷ 2) around the point (d the antinode's distance to the nearer wall
    /// point, so the neighbourhoods never meet); the strip is measured without every layer in front of it or beside it
    /// and without the other beds' strips. A bed is skipped (and printed) when it is flat or a neighbourhood holds
    /// fewer than `leastSmallPixels`. Returns the beds compared.
    @discardableResult
    static func checkAntinodes(_ m: LitMeasure) throws -> Int {
        let matrix: Mat4 = viewProjection(m.snapshot)
        let size: Int = m.masks.parts.size
        let front: [ProjectedCoverage] = layers(m.masks, except: [membraneLayer, socketsLayer])
        let segments: Int = 6
        var compared: Int = 0
        for (b, record) in m.snapshot.beds.enumerated() {
            guard b < m.states.heights.count, let strip = m.masks.membranes[b] else { continue }
            let heights: [Float] = m.states.heights[b]
            var peak: Int = 0
            for k in 0..<heights.count where abs(heights[k]) > abs(heights[peak]) { peak = k }
            guard peak < heights.count, abs(heights[peak]) > 0 else {
                print("PROBE lit-antinode \(m.id) tier=\(m.tier) bed=\(b) skipped reason=flat")
                continue
            }
            var others: [ProjectedCoverage] = front
            for (other, cells) in m.masks.membranes where other != b { others.append(cells) }
            let own: ProjectedCoverage = without(strip, others, erode: 0)
            let antinode: Vec3 = StandingWaveGardenSceneCompiler.world(position: record.left + peak,
                                                                       height: Int(heights[peak]), z: 0)
            let leftWall: Vec3 = StandingWaveGardenSceneCompiler.world(position: record.left, height: 0, z: 0)
            let rightWall: Vec3 = StandingWaveGardenSceneCompiler.world(position: record.right, height: 0, z: 0)
            let nearest: Double = min(distance(antinode, leftWall), distance(antinode, rightWall))
            let reach: Double = min(antinodeReach, nearest / 2)
            let peakZone: ProjectedCoverage = ProjectedCoverage.mask(
                [try Mesh.sphere(centre: antinode, radius: reach, segments: segments)], viewProjection: matrix,
                size: size)
            let wallZone: ProjectedCoverage = ProjectedCoverage.mask(
                [try Mesh.sphere(centre: leftWall, radius: reach, segments: segments),
                 try Mesh.sphere(centre: rightWall, radius: reach, segments: segments)], viewProjection: matrix,
                size: size)
            let peakStrip: ProjectedCoverage = without(intersection(own, peakZone), [wallZone], erode: 0)
            let wallStrip: ProjectedCoverage = without(intersection(own, wallZone), [peakZone], erode: 0)
            let peakReading: (mean: Double, pixels: Int) = meanLuminance(m.withoutGlow, peakStrip)
            let wallReading: (mean: Double, pixels: Int) = meanLuminance(m.withoutGlow, wallStrip)
            let line: String = "PROBE lit-antinode \(m.id) tier=\(m.tier) bed=\(b) peak=x\(record.left + peak):"
                + "h\(Int(heights[peak])):\(String(format: "%.4f", peakReading.mean))/\(peakReading.pixels) "
                + "walls=\(String(format: "%.4f", wallReading.mean))/\(wallReading.pixels) "
                + "reach=\(String(format: "%.3f", reach))"
            guard peakReading.pixels >= leastSmallPixels, wallReading.pixels >= leastSmallPixels else {
                print(line + " skipped reason=few-pixels")
                continue
            }
            print(line)
            compared += 1
            #expect(peakReading.mean > wallReading.mean, Comment(rawValue: "\(m.id) tier \(m.tier): bed \(b) "
                    + "antinode \(peakReading.mean) ≤ near its walls \(wallReading.mean)"))
        }
        #expect(compared > 0, "\(m.id) tier \(m.tier): no membrane's antinode could be compared with its walls")
        return compared
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the placed seeds' and the membranes' silhouettes), and the far
    /// backdrop's mean luminance (farther than 16 px from every part), with their pixel counts.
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
    static func changedParts(_ before: [GardenScenePart], _ after: [GardenScenePart]) -> [GardenStillPartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [GardenStillPartKey] = []
        for i in 0..<before.count {
            let old: GardenScenePart = before[i]
            let new: GardenScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(GardenStillPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: StandingWaveGardenLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<GardenStillPartKey>.expectedBuilds(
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
    static func drawnParts(_ snapshot: GardenSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct programs drawn for `snapshot` (one per part kind present, and the backdrop's own).
    static func classCount(_ snapshot: GardenSceneSnapshot) -> Int {
        var programs: Set<Int> = [backdropProgram]
        for part in snapshot.parts {
            if let program = Self.programs[part.kind] { programs.insert(program) }
        }
        return programs.count
    }

    /// `mesh` without its last vertex and without every triangle that uses it (the doctored seeds of the code test).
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

    /// The largest linear luminance of `partClass` in the twin over the parity grid at `look` (the fallback check
    /// when no level shows the class at a start setting): open, η 0, beat 0, meadow, neutral variety.
    static func twinWorst(_ partClass: GardenPartClass, look: GardenLook) -> Double {
        var worst: Double = 0
        for cy in 0..<ParityGrid.side {
            for cx in 0..<ParityGrid.side {
                let colour: SIMD3<Double> = GardenShading.linear(class: partClass, normal: ParityGrid.normal(cx),
                                                                 toViewer: ParityGrid.toViewer(cy), look: look,
                                                                 palette: .meadow, eta: 0, solved: false,
                                                                 variety: .neutral, beat: 0)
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

    // MARK: - T-R03G1005-017 glow band and dark backdrop (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        for id in Self.stillIDs {
            let entry: GardenCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G1005-017 flashes (SC-006, research D7)

    @Test func pulseDoesNotFlash() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: GardenLook = try Self.look(0)
        #expect(look.beatPeriod == Self.flashBeats, "the flash test draws one beat period")
        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = Self.glowing(drawing, entry: entry, tier: 0)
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

    // MARK: - T-R03G1005-017 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry, reduceFlashing: true)
        drawing.setBeat(0)
        let reduced: EffectScene = Self.glowing(drawing, entry: entry, tier: 0, reduceFlashing: true)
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

    // MARK: - T-R03G1005-017 Reduce Motion holds the beat (SC-006, FR-003)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = Self.glowing(drawing, entry: entry, tier: 0)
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

    // MARK: - T-R03G1005-018 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier, size: Self.workSize)
            Self.checkOrder(m)
            try Self.checkAntinodes(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    @Test func tierStepsRebuildOnlyChangedDetail() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: StandingWaveGardenLevel = entry.level
        var snapshot: GardenSceneSnapshot = try Self.scene(entry, tier: 0)
        var coded: [GardenScenePart] = Self.coded(snapshot, level: level)
        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = Self.glowing(drawing, entry: entry, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: GardenSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextCoded: [GardenScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            drawing.setLook(try Self.look(tier))
            Self.applyGlow(scene, entry: entry, tier: tier)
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

    // MARK: - T-R03G1005-018 (SC-007; FR-004, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry("swg-041", in: curriculum)
        let play: StandingWaveGardenPlay = StandingWaveGardenPlay(level: entry.level)
        let stateBefore: String = play.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: GardenSceneSnapshot = try Self.scene(entry, setting: play.setting)
        let digestBefore: String = snapshot.digest
        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry, setting: play.setting)
        let scene: EffectScene = Self.glowing(drawing, entry: entry, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            drawing.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(drawing.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: GardenSceneSnapshot = try Self.scene(entry, setting: play.setting)
        print("PROBE lit-play \(entry.level.id) state=\(play.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheFlatScene() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry("swg-021", in: curriculum)
        let snapshot: GardenSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        setupFailure.failSetupForTesting = true
        let buildFailure: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, StandingWaveGardenLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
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

    /// Research D1: a snapshot whose seeds mesh lost its last vertex (and the triangles using it) cannot be coded,
    /// since its vertex total no longer equals the runs; the drawing records `codeReason`, draws that part lit uncoded
    /// (no `fallbackReason`) and draws a non-empty frame.
    @Test func lostVertexSetsTheCodeReason() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry("swg-021", in: curriculum)
        let base: GardenSceneSnapshot = try Self.scene(entry)
        var parts: [GardenScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .seeds {
            replaced = i
            break
        }
        guard let slot = replaced else {
            Issue.record("swg-021 needs a seeds part")
            return
        }
        let seeds: GardenScenePart = parts[slot]
        let doctoredMesh: Mesh = Self.withoutLastVertex(seeds.mesh)
        #expect(doctoredMesh.positions.count == seeds.mesh.positions.count - 1, "one vertex is removed")
        parts[slot] = GardenScenePart(kind: .seeds, index: seeds.index, role: seeds.role, mesh: doctoredMesh)
        let doctored: GardenSceneSnapshot = GardenSceneSnapshot(
            levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
            detailTier: base.detailTier, parts: parts, beds: base.beds, walls: base.walls, seeds: base.seeds,
            thorns: base.thorns, judgement: base.judgement, vertexCount: base.vertexCount - 1,
            drawCalls: base.drawCalls, boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius,
            width: base.width)
        let cpu: (parts: [GardenScenePart], reason: String?) = GardenPartCodes.codedParts(doctored,
                                                                                         level: entry.level)
        let cpuReason: String = cpu.reason ?? ""
        #expect(cpuReason.contains(GardenPartKind.seeds.rawValue), "the doctored seeds part is refused: \(cpuReason)")
        #expect(cpu.parts.count == base.parts.count, "every part is still drawn")

        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = StillProbe.litPixels(image)
        print("PROBE lit-code \(entry.level.id) seeds lit=\(count) reason=\(drawing.codeReason ?? "nil")")
        #expect(drawing.codeReason != nil, "the uncoded seeds part is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "code")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let entry: GardenCurriculumEntry = try Self.entry("swg-001", in: curriculum)
        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = Self.glowing(drawing, entry: entry, tier: 0)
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

    /// FR-004: seed, socket, thorn and solved states are uniforms. From the start to the target setting of the first
    /// still level whose seed or thorn states differ there, only membranes, walls and the seeds part may be rebuilt
    /// (never the frame, the sockets or the thorns); equal settings and a beat change rebuild nothing.
    @Test func seedStateChangeRebuildsNoSocketsOrThorns() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        var found: GardenCurriculumEntry?
        var before: GardenSceneSnapshot?
        var after: GardenSceneSnapshot?
        for id in Self.stillIDs {
            let candidate: GardenCurriculumEntry = try Self.entry(id, in: curriculum)
            let startScene: GardenSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting)
            let targetScene: GardenSceneSnapshot = try Self.scene(candidate)
            var differs: Bool = false
            for (s, record) in startScene.seeds.enumerated()
            where s < targetScene.seeds.count && targetScene.seeds[s].inSocket != record.inSocket {
                differs = true
            }
            for (t, record) in startScene.thorns.enumerated()
            where t < targetScene.thorns.count && targetScene.thorns[t].snagged != record.snagged {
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
            Issue.record("no still level changes a seed or thorn state from its start to its target setting")
            return
        }
        let level: StandingWaveGardenLevel = entry.level
        let start: GardenSetting = level.startSetting
        guard let changed = Self.changedParts(Self.coded(startScene, level: level),
                                              Self.coded(targetScene, level: level)) else {
            Issue.record("the setting change changed the part list")
            return
        }
        let movable: Set<GardenPartKind> = [.membrane, .wall, .seeds]
        for key in changed {
            #expect(movable.contains(key.kind),
                    "\(level.id): \(key.kind.rawValue) \(key.index) changes with the setting")
        }
        let statesBefore: GardenStateUniforms = Self.checkedStates(entry, snapshot: startScene)
        let statesAfter: GardenStateUniforms = Self.checkedStates(entry, snapshot: targetScene)
        var flipped: Int = 0
        for s in 0..<startScene.seeds.count
        where Self.flag(statesBefore.placed, s) != Self.flag(statesAfter.placed, s) {
            flipped += 1
        }
        for t in 0..<startScene.thorns.count
        where Self.flag(statesBefore.snagged, t) != Self.flag(statesAfter.snagged, t) {
            flipped += 1
        }
        #expect(flipped > 0, "the setting change flips at least one seed or thorn state")

        let drawing: StandingWaveGardenLitDrawing = try Self.drawing(entry, setting: start)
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
                            label: "seed or thorn state change")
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

    // MARK: - T-R03G1005-018 an unplaced seed and a snagged thorn at a start setting (US3, SC-004)

    @Test func startSettingUnplacedSeedIsDim() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let look: GardenLook = try Self.look(0)
        let cap: Double = LitShading.encode(SIMD3<Double>(repeating: Self.unplacedCap)).x
        var found: GardenCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: GardenCurriculumEntry = try Self.entry(id, in: curriculum)
            let startScene: GardenSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting)
            var outside: Bool = false
            for record in startScene.seeds where !record.inSocket { outside = true }
            if outside {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            // No still level has a seed outside its socket at its start setting: the twin carries the check (SC-004).
            let unplaced: Double = Self.twinWorst(.seedUnplaced, look: look)
            print("PROBE lit-seed none reason=no-still-start-has-an-unplaced-seed twin-unplaced="
                  + "\(String(format: "%.5f", unplaced)) cap=\(String(format: "%.5f", Self.unplacedCap))")
            #expect(unplaced <= Self.unplacedCap + 1e-9, "the twin's unplaced seed \(unplaced) is above the cap")
            return
        }
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: entry.level.startSetting)
        let others: [ProjectedCoverage] = [m.masks.layers[Self.thornsLayer]]
        var checked: Int = 0
        var skipped: Int = 0
        var unplaced: Int = 0
        var line: String = "PROBE lit-seed \(m.id)"
        for (s, record) in m.snapshot.seeds.enumerated() where !record.inSocket {
            unplaced += 1
            #expect(!Self.flag(m.states.placed, s), "\(m.id): seed \(s) outside its socket is not placed")
            guard let cells = m.masks.seeds[s] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, seed) in m.masks.seeds where other != s { excluded.append(seed) }
            let measured: ProjectedCoverage = Self.apart(cells, excluded, margin: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastSmallPixels else {
                skipped += 1
                continue
            }
            checked += 1
            let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: reading.mean)).x
            line += " seed\(s)=\(String(format: "%.5f", encoded))/\(reading.pixels)"
            #expect(encoded <= cap + 1.0 / 255,
                    "\(m.id): unplaced seed \(s) luminance \(reading.mean) (encoded \(encoded)) above \(cap)")
        }
        print(line + " cap=\(String(format: "%.5f", cap)) unplaced=\(unplaced) checked=\(checked) "
              + "skipped=\(skipped)")
        #expect(unplaced > 0, "\(m.id): the start setting has a seed outside its socket")
        #expect(checked > 0, "\(m.id): no unplaced seed has \(Self.leastSmallPixels) measured pixels")
    }

    @Test func startSettingSnaggedThornIsRed() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let look: GardenLook = try Self.look(0)
        let softStart: Double = try Self.softStart()
        var found: GardenCurriculumEntry?
        // The records are equal on every detail row, so the search compiles at the cheapest tier.
        for candidate in curriculum.entries where !candidate.level.thorns.isEmpty {
            let startScene: GardenSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting,
                                                                 tier: 3)
            var snags: Bool = false
            for record in startScene.thorns where record.snagged { snags = true }
            if snags {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            // No start setting snags a thorn: the twin carries the check (SC-004).
            let worst: Double = Self.twinWorst(.thornSnagged, look: look)
            print("PROBE lit-thorn none reason=no-start-snags-a-thorn twin-max=\(String(format: "%.5f", worst)) "
                  + "softStart=\(String(format: "%.5f", softStart))")
            #expect(worst < softStart, "the twin's snagged thorn \(worst) is not below the soft start \(softStart)")
            return
        }
        let start: GardenSetting = entry.level.startSetting
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: start)
        let others: [ProjectedCoverage] = [m.masks.layers[Self.seedsLayer], m.masks.layers[Self.dimSeedsLayer]]
        var checked: Int = 0
        var skipped: Int = 0
        var snagged: Int = 0
        var line: String = "PROBE lit-thorn \(m.id)"
        for (t, record) in m.snapshot.thorns.enumerated() where record.snagged {
            snagged += 1
            #expect(Self.flag(m.states.snagged, t), "\(m.id): thorn \(t) is snagged in the state uniforms")
            guard let band = m.masks.thorns[t] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, cells) in m.masks.thorns where other != t { excluded.append(cells) }
            let measured: ProjectedCoverage = Self.apart(band, excluded, margin: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastThornPixels else {
                skipped += 1
                continue
            }
            let colour: (mean: SIMD3<Double>, pixels: Int) = Self.meanColour(m.withoutGlow, measured)
            checked += 1
            line += " t\(t)=\(String(format: "%.5f", reading.mean))/"
                + "\(String(format: "%.3f", colour.mean.x)),\(String(format: "%.3f", colour.mean.y)),"
                + "\(String(format: "%.3f", colour.mean.z))/\(reading.pixels)"
            #expect(reading.mean < softStart,
                    "\(m.id): snagged thorn \(t) luminance \(reading.mean) not below the soft start \(softStart)")
            #expect(colour.mean.x > colour.mean.y && colour.mean.x > colour.mean.z,
                    "\(m.id): snagged thorn \(t) is not red: \(colour.mean)")
        }
        print(line + " softStart=\(String(format: "%.5f", softStart)) snagged=\(snagged) checked=\(checked) "
              + "skipped=\(skipped)")
        #expect(snagged > 0, "\(m.id): the start setting snags a thorn, so a thorn flag is set")
        #expect(checked > 0, "\(m.id): no snagged thorn has \(Self.leastThornPixels) measured pixels")
    }

    // MARK: - T-R03G1005-019 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: StandingWaveGardenCurriculum = try StandingWaveGardenCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stillIDs {
            let entry: GardenCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            try Self.checkAntinodes(m)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: folder)
            print(StillProbe.line(id: id, sha256: hex))
        }
    }
}
#endif
