// PhasePrismLitStillTests — feature R03-G08-05 T-R03G0805-014, T-R03G0805-015, T-R03G0805-016 (agent D)
// (FR-R03G0805-001 … 012; SC-R03G0805-002, 004, 005, 006, 007, 008; US1 … US5; research D1, D2, D4, D7, D8;
// contracts/look.md). Real GL frames of the lit, glowing crystal.
//
// A level is measured with three draws on one host at one size (the pattern of Bessel Fountain): (1)
// `PhasePrismLitDrawing` alone (no glow), (2) the same drawing with the shimmer and rhythm amplitudes 0 (`steadyLook`,
// so every bead's shimmer gain is 1 at every layer and beat) and (3) the drawing wrapped by the shared
// `EffectScene.glowWrapped` with the tier's glow (what `PhasePrismLitDrawing.effectScene(...)` builds), all at beat 0.
// The masks are the shared `ProjectedCoverage` of the coded parts (`PrismPartCodes.codedParts`) of the compiled
// snapshot under `projection(aspect: 1) · view()` of `PhasePrismSceneCompiler.camera` (rows top down, like
// `StillImage`). Class masks come from code-split sub-meshes (research D1, `Mesh.subMesh(triangles:)`): per part the
// triangles whose three vertices share one code (`VertexCode.code(uvx:scale:)`): of a light part code f + 1 is the bead
// of facet f (scale `lightScale`; intensity numerators[f] ÷ 4^layer of the snapshot's light record, full when equal to
// 4^layer); of the rings part code r + 1 is ring r (scale `ringScale`; full or dim by the state uniforms); of the cages
// part code t + 1 is cage t (scale `cageScale`; lit, else metal); of a chamber code 0 its glass body, 1 and 2 metal
// (arm marks, hub or lock), 3 its pointer (scale `chamberScale`); of a source code 0 its emitter, 1 and 2 metal
// (harmonic marks, collar; scale `sourceScale`); the frame is metal on the back plane. The layers are full rings, dim
// rings, beads, sources, chamber glass, pointers, metal, lit cages and the frame. Every class is measured on the cells
// no other layer covers except the frame (the back plane, behind every other part); the metal (the frame included)
// minus every non-metal layer, eroded by 1 px; the chamber glass eroded by 1 px; the backdrop is every pixel farther
// than 1 px from every part. A dim ring and a lit cage are measured on their own sub-mesh minus every pixel within
// 1 px of any other layer or ring (cage), so no brighter neighbour leaks into the mean. Ring, cage and solved states
// are `PrismStateUniforms(snapshot:level:palette:)`, checked against the snapshot's records and judgement.
//   - glowBandAndDarkBackground (T-014; SC-005): pp-001, pp-021, pp-041, pp-061 and pp-081 at tier 0 and target
//     settings, 512 × 512 px: the 4-px band outside the full rings' and full beads' silhouettes (dilation minus the
//     sources, `ProjectedCoverage.glowBand`) gains ≥ 0.02 mean linear luminance from (1) to (3); the backdrop farther
//     than 16 px from every part stays below 0.05 in (3). Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-014; SC-006; research D7): 480 consecutive beats (one period) of pp-081 at its target
//     setting at tier 0, 128 × 128 px; every 8 × 8 region shows at most 3 flashes in any 60-frame window
//     (`FlashCounter.mostInWindow`). Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-014; SC-006): pp-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain at 512 × 512. Prints
//     `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-014; SC-006; FR-003): pp-081 with Reduce Motion draws byte-equal frames at frame
//     indices 0 and 137; without it beat 137 changes the frame (the shimmer). Prints `PROBE reduce-motion`.
//   - tiersKeepTheClassOrder (T-015): pp-081 at tiers 0 … 3 keeps SC-002's class order (full ring > beads > sources >
//     chamber glass > metal > backdrop) on the steady frame and each packet's full beads brighter than its dimmest
//     lit bead (beads with ≥ 4 measured pixels); tier 3's band changes by < 0.005 (no glow).
//   - tierStepsRebuildOnlyChangedDetail (T-015): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail tier changed (or, past the shared retire bound, every part once), recompile no program otherwise and
//     keep `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched (T-015; FR-011): the play and level fingerprints and the snapshot digest are
//     unchanged after 10 lit frames.
//   - fallbackDrawsTheFlatScene (T-015; FR-011): a forced program failure and a build failure after two parts each
//     set `fallbackReason` and draw a non-empty flat frame (`PhasePrismGeometryDrawing`).
//   - lostVertexSetsTheCodeReason (T-015; research D1): a snapshot whose light mesh of packet 0 loses its last vertex
//     (and the triangles using it) cannot be coded; the drawing records `codeReason`, keeps `fallbackReason` nil and
//     draws a non-empty lit frame.
//   - lifecycleRedrawsTheFirstFrame (T-015; FR-011): `releaseGPU()`, a context recreation, a resize to 128 px and
//     back, and the memory warning each redraw the first frame byte for byte; 0 leaked GPU objects.
//   - stateChangeRebuildsNoRingsOrCages (T-015; FR-004): from the start to the target setting of the first still
//     level whose ring or cage states differ there, only chambers, sources and lights may be rebuilt (never the
//     frame, the rings or the cages: states are uniforms); equal settings and a beat change rebuild nothing.
//   - startSettingDimRingStaysCapped (T-015; US3; SC-004): the first still level whose start setting leaves a ring
//     dim, tier 0, 512 × 512 px: every dim ring with ≥ 20 measured pixels has its mean linear luminance,
//     sRGB-encoded, within one 8-bit step of the encoded cap 0.25. With no such level the reason is printed and the
//     twin's ringDim is checked over the parity grid. Prints `PROBE lit-dim-ring`.
//   - startSettingLitCageIsRed (T-015; US3; SC-004): the first curriculum entry whose start setting lights a trap
//     (the core's readout), tier 0, 512 × 512 px: every lit cage with ≥ 8 measured pixels reads red (red above green
//     and blue) with mean linear luminance below the glow's soft start; with no such entry the reason is printed and
//     the twin's cageLit is checked below the soft start over the parity grid. Prints `PROBE lit-cage`.
//   - litStillsShowTheLook (T-016; SC-002, SC-008): the five levels at tier 0, target settings, beat 0, 256 × 256 px;
//     on the steady frame the class order and the bead order hold; each glowing still prints
//     `PROBE lit-still <id> sha256=<hex>` (`StillProbe`) and, when `VC_WRITE_STILLS` names a folder (the runner
//     passes `TEST_RUNNER_VC_WRITE_STILLS`; by convention docs/apps/phase-prism/stills-lit/<runtime>/), is written
//     there as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhasePrismCore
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
@testable import PhasePrismExperience
@testable import PhasePrismScene

/// A part of a compiled scene by kind and index (the rebuild bookkeeping of the lit still tests).
struct PrismStillPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: PrismPartKind
    /// The part's index (the chamber or packet, else 0).
    let index: Int
}

@Suite(.serialized) @MainActor struct PhasePrismLitStillTests {
    /// The stored still edge in pixels (research D8).
    static let size: Int = 256
    /// The edge of the glow-band, Reduce Flashing, dim-ring and lit-cage frames in pixels (T-014).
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
    static let stillIDs: [String] = ["pp-001", "pp-021", "pp-041", "pp-061", "pp-081"]
    /// The level drawn at every tier, for flashes, Reduce Flashing and Reduce Motion (research D7).
    static let largestID: String = "pp-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// A beat inside the period used to show that the beat alone rebuilds nothing.
    static let laterBeat: Int = 200
    /// The metal class with fewer measured pixels is skipped and counted.
    static let leastPixels: Int = 30
    /// Beads, sources and chamber glass are a few pixels each at 256 px; fewer measured pixels skip the class.
    static let leastBeadPixels: Int = 4
    /// A dim ring with fewer measured pixels is skipped and counted.
    static let leastRingPixels: Int = 20
    /// A lit cage with fewer measured pixels is skipped and counted (four thin bars).
    static let leastCagePixels: Int = 8
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the full rings and full beads, pixels.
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
    /// The linear luminance cap of a dim ring (`PrismShading.cap`, research D3).
    static let dimCap: Double = PrismShading.cap
    /// The part programs by kind (contracts/look.md: 0 frame, 1 cages, 2 chambers, 3 sources, 4 rings, 5 lights).
    static let programs: [PrismPartKind: Int] = [
        .frame: 0, .cages: 1, .chamber: 2, .source: 3, .rings: 4, .light: 5,
    ]
    /// The program class of the backdrop quad.
    static let backdropProgram: Int = PhasePrismShaders.backdropProgram

    /// Layer slots of `SceneMasks.layers`.
    static let ringFullLayer: Int = 0
    static let ringDimLayer: Int = 1
    static let beadsLayer: Int = 2
    static let sourcesLayer: Int = 3
    static let chambersLayer: Int = 4
    static let pointersLayer: Int = 5
    static let metalLayer: Int = 6
    static let cagesLitLayer: Int = 7
    static let frameLayer: Int = 8
    static let layerCount: Int = 9

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table).
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// One bead's mask with its packet, facet and intensity.
    struct BeadMask {
        let packet: Int
        let facet: Int
        /// The intensity numerator ÷ 4^layer, 0 … 1.
        let intensity: Double
        /// Whether the numerator equals 4^layer.
        let full: Bool
        let cells: ProjectedCoverage
    }

    /// The projected coverage of one scene at one size (see the file header).
    struct SceneMasks {
        /// The glow's sources: the full rings and the full beads.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// The nine class layers (see the layer slots).
        let layers: [ProjectedCoverage]
        /// Each ring's band by ring index (records order).
        let rings: [Int: ProjectedCoverage]
        /// Each trap's four bars by trap index.
        let cages: [Int: ProjectedCoverage]
        /// Every bead, packet then facet order.
        let beads: [BeadMask]
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The draws of one level, tier and setting, with the coded parts, states and masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: PrismCurriculumEntry
        let setting: PrismSetting
        let snapshot: PrismSceneSnapshot
        let coded: [PrismScenePart]
        let states: PrismStateUniforms
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
        /// The frame without glow drawn with the shimmer and rhythm held at gain 1 (`steadyLook`), for the orders.
        let steady: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: PrismCurriculum) throws -> PrismCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingPrismLevel(id: id)
    }

    /// The palette of `entry` (its curriculum palette name; quartz when unknown).
    static func palette(_ entry: PrismCurriculumEntry) -> PrismPalette {
        PrismPalette(name: entry.palette)
    }

    /// The compiled scene of `entry` at `setting` (its target when nil) and `tier`.
    static func scene(_ entry: PrismCurriculumEntry, setting: PrismSetting? = nil,
                      tier: Int = 0) throws -> PrismSceneSnapshot {
        try PhasePrismSceneCompiler.compile(entry.level, setting: setting ?? entry.target, tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> PrismLook {
        try PrismLookTable.standard.look(tier: tier)
    }

    /// The coded parts of `snapshot` as the lit drawing draws them; a refused part is recorded as an issue.
    static func coded(_ snapshot: PrismSceneSnapshot, level: PhasePrismLevel) -> [PrismScenePart] {
        let result: (parts: [PrismScenePart], reason: String?) = PrismPartCodes.codedParts(snapshot, level: level)
        #expect(result.reason == nil, "\(level.id): uncoded parts \(result.reason ?? "")")
        return result.parts
    }

    /// The lit drawing of `entry` at `setting` (its target when nil) with the look of `tier` and the entry's palette.
    static func drawing(_ entry: PrismCurriculumEntry, setting: PrismSetting? = nil, tier: Int = 0,
                        reduceFlashing: Bool = false, look chosen: PrismLook? = nil) throws -> PhasePrismLitDrawing {
        try PhasePrismLitDrawing(level: entry.level, setting: setting ?? entry.target, look: try chosen ?? look(tier),
                                 palette: palette(entry), reduceFlashing: reduceFlashing)
    }

    /// The look of `tier` with the shimmer and rhythm amplitudes 0, so the shimmer gain is 1 at every layer and beat
    /// (SC-002 compares classes and beads at one shimmer gain; tier 3's own look keeps its rhythm amplitude).
    static func steadyLook(_ tier: Int) throws -> PrismLook {
        let l: PrismLook = try look(tier)
        return try PrismLook(tier: l.tier, light: l.light, packetColours: l.packetColours, beadBase: l.beadBase,
                             beadSpan: l.beadSpan, solvedGain: l.solvedGain, ringCore: l.ringCore,
                             cageTint: l.cageTint, filmThickness: l.filmThickness, filmIndex: l.filmIndex,
                             filmShare: l.filmShare, sourceCore: l.sourceCore, pointerCore: l.pointerCore,
                             shimmerLength: l.shimmerLength, shimmerAmplitude: 0, rhythmAmplitude: 0,
                             beatPeriod: l.beatPeriod, backdrops: l.backdrops, glow: l.glow)
    }

    /// `drawing` wrapped in the shared effect scene with the glow of `tier`'s look (as `effectScene(...)` does).
    static func glowing(_ drawing: PhasePrismLitDrawing, tier: Int,
                        reduceFlashing: Bool = false) throws -> EffectScene {
        EffectScene.glowWrapped(content: drawing, glow: try look(tier).glow, reduceFlashing: reduceFlashing)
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
    static func viewProjection(_ snapshot: PrismSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = PhasePrismSceneCompiler.camera(snapshot)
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

    /// The layers of `masks` except the slots in `keep`.
    static func layers(_ masks: SceneMasks, except keep: Set<Int>) -> [ProjectedCoverage] {
        var out: [ProjectedCoverage] = []
        for slot in 0..<masks.layers.count where !keep.contains(slot) { out.append(masks.layers[slot]) }
        return out
    }

    /// 4^`layer` (the denominator of a facet of that layer).
    static func power(_ layer: Int) -> Int {
        1 << (2 * layer)
    }

    /// The masks of `snapshot` (drawn as `coded`) of `level` at `size` × `size` with the states `states`.
    static func masks(_ snapshot: PrismSceneSnapshot, coded: [PrismScenePart], states: PrismStateUniforms,
                      level: PhasePrismLevel, size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var classMeshes: [[Mesh]] = [[Mesh]](repeating: [], count: layerCount)
        var all: [Mesh] = []
        var glow: [Mesh] = []
        var rings: [Int: ProjectedCoverage] = [:]
        var cages: [Int: ProjectedCoverage] = [:]
        var beads: [BeadMask] = []
        let lanes: Int = max(level.lanes, 1)
        for part in coded {
            all.append(part.mesh)
            switch part.kind {
            case .frame:
                classMeshes[frameLayer].append(part.mesh)
            case .light:
                var numerators: [Int] = []
                for record in snapshot.lights where record.packet == part.index { numerators = record.numerators }
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: PrismPartCodes.lightScale)
                for code in byCode.keys.sorted() where code >= 1 {
                    let facet: Int = code - 1
                    let bead: Mesh = part.mesh.subMesh(triangles: byCode[code] ?? [])
                    classMeshes[beadsLayer].append(bead)
                    let layer: Int = facet / lanes + 1
                    let numerator: Int = facet < numerators.count ? numerators[facet] : 0
                    let full: Bool = numerator == power(layer)
                    if full { glow.append(bead) }
                    beads.append(BeadMask(packet: part.index, facet: facet,
                                          intensity: Double(numerator) / Double(power(layer)), full: full,
                                          cells: ProjectedCoverage.mask([bead], viewProjection: matrix, size: size)))
                }
            case .rings:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: PrismPartCodes.ringScale)
                for (code, triangles) in byCode where code >= 1 {
                    let ring: Int = code - 1
                    let band: Mesh = part.mesh.subMesh(triangles: triangles)
                    rings[ring] = ProjectedCoverage.mask([band], viewProjection: matrix, size: size)
                    if ring < states.rings.count && states.rings[ring] > 0.5 {
                        classMeshes[ringFullLayer].append(band)
                        glow.append(band)
                    } else {
                        classMeshes[ringDimLayer].append(band)
                    }
                }
            case .cages:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: PrismPartCodes.cageScale)
                for (code, triangles) in byCode where code >= 1 {
                    let trap: Int = code - 1
                    let bars: Mesh = part.mesh.subMesh(triangles: triangles)
                    cages[trap] = ProjectedCoverage.mask([bars], viewProjection: matrix, size: size)
                    let lit: Bool = trap < states.cages.count && states.cages[trap] > 0.5
                    classMeshes[lit ? cagesLitLayer : metalLayer].append(bars)
                }
            case .chamber:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: PrismPartCodes.chamberScale)
                for (code, triangles) in byCode {
                    let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                    switch code {
                    case 0: classMeshes[chambersLayer].append(piece)
                    case 3: classMeshes[pointersLayer].append(piece)
                    default: classMeshes[metalLayer].append(piece)
                    }
                }
            case .source:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: PrismPartCodes.sourceScale)
                for (code, triangles) in byCode {
                    let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                    classMeshes[code == 0 ? sourcesLayer : metalLayer].append(piece)
                }
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in classMeshes {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: matrix, size: size)
        return SceneMasks(glowSource: ProjectedCoverage.mask(glow, viewProjection: matrix, size: size), parts: parts,
                          layers: layers, rings: rings, cages: cages, beads: beads,
                          background: parts.background(margin: 1))
    }

    /// The states of `entry` at `snapshot` with the entry's palette, checked against the snapshot's records.
    static func checkedStates(_ entry: PrismCurriculumEntry, snapshot: PrismSceneSnapshot) -> PrismStateUniforms {
        let id: String = entry.level.id
        let states: PrismStateUniforms = PrismStateUniforms(snapshot: snapshot, level: entry.level,
                                                            palette: palette(entry))
        for (r, record) in snapshot.rings.enumerated() {
            let flag: Bool = r < states.rings.count && states.rings[r] > 0.5
            #expect(flag == record.full, "\(id): ring \(r) state")
        }
        for (t, record) in snapshot.cages.enumerated() {
            let flag: Bool = t < states.cages.count && states.cages[t] > 0.5
            #expect(flag == record.lit, "\(id): cage \(t) state")
        }
        #expect(states.solved == (snapshot.judgement == "solved"), "\(id): the solved flag is the judgement's")
        #expect(states.palette == palette(entry), "\(id): the palette is the entry's")
        return states
    }

    /// Draws `entry` at `setting` (its target setting when nil, where every ring is then checked full, no cage lit and
    /// the crystal solved), beat 0 and `tier`: the lit drawing without glow, the steady drawing and the glowing effect
    /// scene, all on one host at `size` × `size`, then the masks.
    static func measure(_ entry: PrismCurriculumEntry, tier: Int, size: Int = PhasePrismLitStillTests.size,
                        setting: PrismSetting? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let drawn: PrismSetting = setting ?? entry.target
        let snapshot: PrismSceneSnapshot = try scene(entry, setting: drawn, tier: tier)
        let parts: [PrismScenePart] = coded(snapshot, level: entry.level)
        let states: PrismStateUniforms = checkedStates(entry, snapshot: snapshot)
        if setting == nil {
            #expect(states.solved, "\(id): the crystal is solved at the target setting")
            for record in snapshot.rings {
                #expect(record.full, "\(id): a ring of packet \(record.packet) is not full at the target setting")
            }
            for record in snapshot.cages {
                #expect(!record.lit, "\(id): trap \(record.trap) is lit at the target setting")
            }
        }

        let plain: PhasePrismLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plain.fallbackReason == nil, "\(label): \(plain.fallbackReason ?? "")")
        #expect(plain.codeReason == nil, "\(label): \(plain.codeReason ?? "")")

        let held: PhasePrismLitDrawing = try drawing(entry, setting: drawn, tier: tier, look: try steadyLook(tier))
        held.setBeat(0)
        host.replaceScene(held)
        let steady: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(held.fallbackReason == nil, "\(label): the steady drawing draws lit")

        let lit: PhasePrismLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        lit.setBeat(0)
        let glowingScene: EffectScene = try glowing(lit, tier: tier)
        host.replaceScene(glowingScene)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowingScene.lastError == nil, "\(label): \(String(describing: glowingScene.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(lit.fallbackReason == nil, "\(label): the effect scene draws lit")
        #expect(lit.codeReason == nil, "\(label): every part is coded")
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

    /// SC-002 luminance order on the steady frame before the glow pass (the glow's spill is SC-005's band): full ring
    /// > beads > sources > chamber glass > metal > backdrop, absent classes skipped and counted (the full rings, the
    /// beads and the backdrop must be present at the target settings).
    static func checkOrder(_ m: LitMeasure) {
        let frame: StillImage = m.steady
        let masks: SceneMasks = m.masks
        let names: [String] = ["ring", "beads", "sources", "chambers", "metal", "backdrop"]
        let metal: ProjectedCoverage = ProjectedCoverage.union([masks.layers[metalLayer], masks.layers[frameLayer]],
                                                               size: masks.parts.size)
        let measured: [ProjectedCoverage] = [
            without(masks.layers[ringFullLayer], layers(masks, except: [ringFullLayer, frameLayer]), erode: 0),
            without(masks.layers[beadsLayer], layers(masks, except: [beadsLayer, frameLayer]), erode: 0),
            without(masks.layers[sourcesLayer], layers(masks, except: [sourcesLayer, frameLayer]), erode: 0),
            without(masks.layers[chambersLayer], layers(masks, except: [chambersLayer, frameLayer]), erode: 1),
            without(metal, layers(masks, except: [metalLayer, frameLayer]), erode: 1),
            masks.background,
        ]
        let least: [Int] = [1, leastBeadPixels, leastBeadPixels, leastBeadPixels, leastPixels, 1]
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
        #expect(counts[0] > 0, "\(m.id): no full ring pixel")
        #expect(counts[1] > 0, "\(m.id): no bead pixel")
        #expect(counts[5] > 0, "\(m.id): no backdrop pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// SC-002: per packet, on the steady frame (shimmer gain 1, US1 AC3), the mean luminance of its full beads (with
    /// at least `leastBeadPixels` measured pixels each, measured without every other layer and every other bead) is
    /// above that of its dimmest lit bead below full intensity (the beads of the smallest such intensity together);
    /// a packet without both is skipped and counted. Returns the packets compared.
    @discardableResult
    static func checkBeads(_ m: LitMeasure) -> Int {
        let masks: SceneMasks = m.masks
        let others: [ProjectedCoverage] = layers(masks, except: [beadsLayer, frameLayer])
        var compared: Int = 0
        var skipped: Int = 0
        var line: String = "PROBE lit-beads \(m.id) tier=\(m.tier)"
        var packets: Set<Int> = []
        for bead in masks.beads { packets.insert(bead.packet) }
        for packet in packets.sorted() {
            var fullSum: Double = 0
            var fullPixels: Int = 0
            var dimmest: Double = 2
            var dimSum: Double = 0
            var dimPixels: Int = 0
            for (i, bead) in masks.beads.enumerated() where bead.packet == packet && bead.intensity > 0 {
                var excluded: [ProjectedCoverage] = others
                for (j, other) in masks.beads.enumerated() where j != i { excluded.append(other.cells) }
                let reading: (mean: Double, pixels: Int) = meanLuminance(m.steady,
                                                                         without(bead.cells, excluded, erode: 0))
                guard reading.pixels >= leastBeadPixels else { continue }
                if bead.full {
                    fullSum += reading.mean * Double(reading.pixels)
                    fullPixels += reading.pixels
                } else if bead.intensity < dimmest - 1e-12 {
                    dimmest = bead.intensity
                    dimSum = reading.mean * Double(reading.pixels)
                    dimPixels = reading.pixels
                } else if abs(bead.intensity - dimmest) <= 1e-12 {
                    dimSum += reading.mean * Double(reading.pixels)
                    dimPixels += reading.pixels
                }
            }
            guard fullPixels > 0, dimPixels > 0 else {
                skipped += 1
                continue
            }
            let fullMean: Double = fullSum / Double(fullPixels)
            let dimMean: Double = dimSum / Double(dimPixels)
            compared += 1
            line += " p\(packet)=\(String(format: "%.4f", fullMean))/\(fullPixels)"
                + ">t\(String(format: "%.4f", dimmest)):\(String(format: "%.4f", dimMean))/\(dimPixels)"
            #expect(fullMean > dimMean, Comment(rawValue: "\(m.id) tier \(m.tier): packet \(packet) full beads "
                    + "\(fullMean) ≤ dimmest bead (t \(dimmest)) \(dimMean)"))
        }
        print(line + " compared=\(compared) skipped=\(skipped)")
        return compared
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the full rings' and full beads' silhouettes), and the far backdrop's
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
    static func changedParts(_ before: [PrismScenePart], _ after: [PrismScenePart]) -> [PrismStillPartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [PrismStillPartKey] = []
        for i in 0..<before.count {
            let old: PrismScenePart = before[i]
            let new: PrismScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(PrismStillPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: PhasePrismLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<PrismStillPartKey>.expectedBuilds(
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
    static func drawnParts(_ snapshot: PrismSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct programs drawn for `snapshot` (one per part kind present, and the backdrop's own).
    static func classCount(_ snapshot: PrismSceneSnapshot) -> Int {
        var programs: Set<Int> = [backdropProgram]
        for part in snapshot.parts {
            if let program = Self.programs[part.kind] { programs.insert(program) }
        }
        return programs.count
    }

    /// `mesh` without its last vertex and without every triangle that uses it (the doctored light of the code test).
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

    /// Whether `setting` lights a trap of `level`: some packet's readout numerator on a trap's facet is above 0 (the
    /// core's own rule for a lit cage).
    static func lightsATrap(_ level: PhasePrismLevel, setting: PrismSetting) -> Bool {
        guard !level.traps.isEmpty else { return false }
        for packet in 0..<level.packets.count {
            let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
            for trap in level.traps where readout.numerator(layer: trap.layer, lane: trap.lane) > 0 {
                return true
            }
        }
        return false
    }

    /// The largest linear luminance of `partClass` in the twin over the parity grid at `look` (the fallback check
    /// when no level shows the class at a start setting).
    static func twinWorst(_ partClass: PrismPartClass, look: PrismLook) -> Double {
        var worst: Double = 0
        for cy in 0..<ParityGrid.side {
            for cx in 0..<ParityGrid.side {
                let colour: SIMD3<Double> = PrismShading.linear(class: partClass, normal: ParityGrid.normal(cx),
                                                                toViewer: ParityGrid.toViewer(cy), look: look)
                worst = max(worst, LitShading.luminance(colour))
            }
        }
        return worst
    }

    // MARK: - T-R03G0805-014 glow band and dark backdrop (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        for id in Self.stillIDs {
            let entry: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0805-014 flashes (SC-006, research D7)

    @Test func beatDoesNotFlash() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: PrismLook = try Self.look(0)
        #expect(look.beatPeriod == Self.flashBeats, "the flash test draws one beat period")
        let drawing: PhasePrismLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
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

    // MARK: - T-R03G0805-014 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let drawing: PhasePrismLitDrawing = try Self.drawing(entry, reduceFlashing: true)
        drawing.setBeat(0)
        let reduced: EffectScene = try Self.glowing(drawing, tier: 0, reduceFlashing: true)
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

    // MARK: - T-R03G0805-014 Reduce Motion holds the beat (SC-006, FR-003)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let drawing: PhasePrismLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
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

    // MARK: - T-R03G0805-015 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier, size: Self.workSize)
            Self.checkOrder(m)
            Self.checkBeads(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    @Test func tierStepsRebuildOnlyChangedDetail() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: PhasePrismLevel = entry.level
        var snapshot: PrismSceneSnapshot = try Self.scene(entry, tier: 0)
        var coded: [PrismScenePart] = Self.coded(snapshot, level: level)
        let drawing: PhasePrismLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: PrismSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextCoded: [PrismScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            let look: PrismLook = try Self.look(tier)
            drawing.setLook(look)
            scene.applyGlow(look.glow, reduceFlashing: false)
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

    // MARK: - T-R03G0805-015 (SC-007; FR-004, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("pp-041", in: curriculum)
        let play: PhasePrismPlay = PhasePrismPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: PrismSceneSnapshot = try Self.scene(entry, setting: play.state.setting)
        let digestBefore: String = snapshot.digest
        let drawing: PhasePrismLitDrawing = try Self.drawing(entry, setting: play.state.setting)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            drawing.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(drawing.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: PrismSceneSnapshot = try Self.scene(entry, setting: play.state.setting)
        print("PROBE lit-play \(entry.level.id) state=\(play.state.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheFlatScene() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("pp-021", in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: PhasePrismLitDrawing = try Self.drawing(entry)
        setupFailure.failSetupForTesting = true
        let buildFailure: PhasePrismLitDrawing = try Self.drawing(entry)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, PhasePrismLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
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

    /// Research D1: a snapshot whose light mesh of packet 0 lost its last vertex (and the triangles using it) cannot
    /// be coded, since its vertex total no longer equals the runs; the drawing records `codeReason`, draws that part
    /// lit uncoded (no `fallbackReason`) and draws a non-empty frame.
    @Test func lostVertexSetsTheCodeReason() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("pp-021", in: curriculum)
        let base: PrismSceneSnapshot = try Self.scene(entry)
        var parts: [PrismScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .light {
            replaced = i
            break
        }
        guard let slot = replaced else {
            Issue.record("pp-021 needs a light part")
            return
        }
        let light: PrismScenePart = parts[slot]
        let doctoredMesh: Mesh = Self.withoutLastVertex(light.mesh)
        #expect(doctoredMesh.positions.count == light.mesh.positions.count - 1, "one vertex is removed")
        parts[slot] = PrismScenePart(kind: .light, index: light.index, role: light.role, mesh: doctoredMesh)
        let doctored: PrismSceneSnapshot = PrismSceneSnapshot(
            levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
            detailTier: base.detailTier, parts: parts, chambers: base.chambers, lights: base.lights,
            rings: base.rings, cages: base.cages, judgement: base.judgement, vertexCount: base.vertexCount - 1,
            drawCalls: base.drawCalls, boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius)
        let cpu: (parts: [PrismScenePart], reason: String?) = PrismPartCodes.codedParts(doctored, level: entry.level)
        let cpuReason: String = cpu.reason ?? ""
        #expect(cpuReason.contains(PrismPartKind.light.rawValue), "the doctored light part is refused: \(cpuReason)")
        #expect(cpu.parts.count == base.parts.count, "every part is still drawn")

        let drawing: PhasePrismLitDrawing = try Self.drawing(entry)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = StillProbe.litPixels(image)
        print("PROBE lit-code \(entry.level.id) light lit=\(count) reason=\(drawing.codeReason ?? "nil")")
        #expect(drawing.codeReason != nil, "the uncoded light part is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "code")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("pp-001", in: curriculum)
        let drawing: PhasePrismLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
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

    /// FR-004: ring, cage and solved states are uniforms. From the start to the target setting of the first still
    /// level whose ring or cage states differ there, only chambers, sources and lights may be rebuilt (never the frame,
    /// the rings or the cages); equal settings and a beat change rebuild nothing.
    @Test func stateChangeRebuildsNoRingsOrCages() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        var found: PrismCurriculumEntry?
        var before: PrismSceneSnapshot?
        var after: PrismSceneSnapshot?
        for id in Self.stillIDs {
            let candidate: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let startScene: PrismSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting)
            let targetScene: PrismSceneSnapshot = try Self.scene(candidate)
            let start: PrismStateUniforms = PrismStateUniforms(snapshot: startScene, level: candidate.level,
                                                               palette: Self.palette(candidate))
            let target: PrismStateUniforms = PrismStateUniforms(snapshot: targetScene, level: candidate.level,
                                                                palette: Self.palette(candidate))
            if start.rings != target.rings || start.cages != target.cages {
                found = candidate
                before = startScene
                after = targetScene
                break
            }
        }
        guard let entry = found, let startScene = before, let targetScene = after else {
            Issue.record("no still level changes a ring or cage state from its start to its target setting")
            return
        }
        let level: PhasePrismLevel = entry.level
        let start: PrismSetting = level.startSetting
        guard let changed = Self.changedParts(Self.coded(startScene, level: level),
                                              Self.coded(targetScene, level: level)) else {
            Issue.record("the setting change changed the part list")
            return
        }
        let movable: Set<PrismPartKind> = [.chamber, .source, .light]
        for key in changed {
            #expect(movable.contains(key.kind),
                    "\(level.id): \(key.kind.rawValue) \(key.index) changes with the setting")
        }
        let statesBefore: PrismStateUniforms = PrismStateUniforms(snapshot: startScene, level: level,
                                                                  palette: Self.palette(entry))
        let statesAfter: PrismStateUniforms = PrismStateUniforms(snapshot: targetScene, level: level,
                                                                 palette: Self.palette(entry))
        var flipped: Int = 0
        for i in 0..<min(statesBefore.rings.count, statesAfter.rings.count)
        where statesBefore.rings[i] != statesAfter.rings[i] {
            flipped += 1
        }
        for i in 0..<min(statesBefore.cages.count, statesAfter.cages.count)
        where statesBefore.cages[i] != statesAfter.cages[i] {
            flipped += 1
        }
        #expect(flipped > 0, "the setting change flips at least one ring or cage state")

        let drawing: PhasePrismLitDrawing = try Self.drawing(entry, setting: start)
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
                            label: "ring or cage state change")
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
        print("PROBE lit-state-rebuilds \(level.id) parts=\(startScene.parts.count) changed=\(changed.count) "
              + "flipped=\(flipped)")
        Self.finish(host, "state-rebuilds")
    }

    // MARK: - T-R03G0805-015 a dim ring and a lit cage at a start setting (US3, SC-004)

    @Test func startSettingDimRingStaysCapped() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let cap: Double = LitShading.encode(SIMD3<Double>(repeating: Self.dimCap)).x
        var found: PrismCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let startScene: PrismSceneSnapshot = try Self.scene(candidate, setting: candidate.level.startSetting)
            var dim: Bool = false
            for record in startScene.rings where !record.full { dim = true }
            if dim {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            // No still level leaves a ring dim at its start setting: the twin carries the check (SC-004).
            let worst: Double = Self.twinWorst(.ringDim, look: try Self.look(0))
            print("PROBE lit-dim-ring none reason=no-still-start-has-a-dim-ring twin-max="
                  + "\(String(format: "%.5f", worst)) cap=\(String(format: "%.5f", Self.dimCap))")
            #expect(worst <= Self.dimCap + 1e-9, "the twin's dim ring \(worst) is above the cap \(Self.dimCap)")
            return
        }
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: entry.level.startSetting)
        let others: [ProjectedCoverage] = Self.layers(m.masks, except: [Self.ringDimLayer, Self.frameLayer])
        var checked: Int = 0
        var skipped: Int = 0
        var line: String = "PROBE lit-dim-ring \(m.id)"
        for r in 0..<m.snapshot.rings.count where !m.snapshot.rings[r].full {
            guard let band = m.masks.rings[r] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, cells) in m.masks.rings where other != r { excluded.append(cells) }
            let measured: ProjectedCoverage = Self.apart(band, excluded, margin: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastRingPixels else {
                skipped += 1
                continue
            }
            let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: reading.mean)).x
            checked += 1
            line += " r\(r)=\(String(format: "%.5f", encoded))/\(reading.pixels)"
            #expect(encoded <= cap + 1.0 / 255,
                    "\(m.id): dim ring \(r) luminance \(reading.mean) (encoded \(encoded)) above \(cap)")
        }
        print(line + " cap=\(String(format: "%.5f", cap)) checked=\(checked) skipped=\(skipped)")
        #expect(checked > 0, "\(m.id): no dim ring has \(Self.leastRingPixels) measured pixels")
    }

    @Test func startSettingLitCageIsRed() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let look: PrismLook = try Self.look(0)
        guard let glow = look.glow else {
            Issue.record("tier 0 has a glow")
            return
        }
        let softStart: Double = glow.softStart
        var found: PrismCurriculumEntry?
        for candidate in curriculum.entries
        where Self.lightsATrap(candidate.level, setting: candidate.level.startSetting) {
            found = candidate
            break
        }
        guard let entry = found else {
            // No start setting lights a trap: the twin carries the check (SC-004).
            let worst: Double = Self.twinWorst(.cageLit, look: look)
            print("PROBE lit-cage none reason=no-start-lights-a-trap twin-max=\(String(format: "%.5f", worst)) "
                  + "softStart=\(String(format: "%.5f", softStart))")
            #expect(worst < softStart, "the twin's lit cage \(worst) is not below the soft start \(softStart)")
            return
        }
        let start: PrismSetting = entry.level.startSetting
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: start)
        let others: [ProjectedCoverage] = Self.layers(m.masks, except: [Self.cagesLitLayer, Self.frameLayer])
        var checked: Int = 0
        var skipped: Int = 0
        var lit: Int = 0
        var line: String = "PROBE lit-cage \(m.id)"
        for t in 0..<m.states.cages.count where m.states.cages[t] > 0.5 {
            lit += 1
            guard let bars = m.masks.cages[t] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, cells) in m.masks.cages where other != t { excluded.append(cells) }
            let measured: ProjectedCoverage = Self.apart(bars, excluded, margin: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastCagePixels else {
                skipped += 1
                continue
            }
            let colour: (mean: SIMD3<Double>, pixels: Int) = Self.meanColour(m.withoutGlow, measured)
            checked += 1
            line += " t\(t)=\(String(format: "%.5f", reading.mean))/"
                + "\(String(format: "%.3f", colour.mean.x)),\(String(format: "%.3f", colour.mean.y)),"
                + "\(String(format: "%.3f", colour.mean.z))/\(reading.pixels)"
            #expect(reading.mean < softStart,
                    "\(m.id): lit cage \(t) luminance \(reading.mean) not below the soft start \(softStart)")
            #expect(colour.mean.x > colour.mean.y && colour.mean.x > colour.mean.z,
                    "\(m.id): lit cage \(t) is not red: \(colour.mean)")
        }
        print(line + " softStart=\(String(format: "%.5f", softStart)) lit=\(lit) checked=\(checked) "
              + "skipped=\(skipped)")
        #expect(lit > 0, "\(m.id): the start setting lights a trap, so a cage flag is set")
        #expect(checked > 0, "\(m.id): no lit cage has \(Self.leastCagePixels) measured pixels")
    }

    // MARK: - T-R03G0805-016 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stillIDs {
            let entry: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkBeads(m)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: folder)
            print(StillProbe.line(id: id, sha256: hex))
        }
    }
}
#endif
