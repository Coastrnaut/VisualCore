// BesselFountainLitStillTests — feature R03-G07-05 T-R03G0705-018, T-R03G0705-021, T-R03G0705-022 (agent F)
// (FR-R03G0705-001 … 012; SC-R03G0705-002, 004, 005, 006, 007, 008; US1 … US5; research D2, D3, D4, D6, D7, D9,
// D10; contracts/look.md). Real GL frames of the lit, glowing fountain.
//
// A level is measured with two draws on one host at one size (the pattern of Gradient Locksmith): (1)
// `BesselFountainLitDrawing` alone (no glow) and (2) the same drawing wrapped by the shared `EffectScene.glowWrapped`
// with the tier's glow (what `BesselFountainLitDrawing.effectScene(...)` builds), both at beat 0. The masks are the
// shared `ProjectedCoverage` of the coded parts (`FountainPartCodes.codedParts`) of the compiled snapshot under
// `projection(aspect: 1) · view()` of `BesselFountainSceneCompiler.camera` (rows top down, like `StillImage`). Class
// masks come from code-split sub-meshes (research D7, `Mesh.subMesh(triangles:)`): of the crowns part the triangles
// whose three vertices share one code (`VertexCode.code(uvx:scale: FountainPartCodes.crownScale)`: crown code − 1);
// of the lids part likewise (scale `pieceScale`: slab code − 1); of an emitter code 0 (its stand: metal) and codes
// ≥ 1 (mode and level beads); of the pump code j + 1 (tile j, amber when j < pumpUsed, else metal); the basin is
// metal and the fountain the sheet. The layers are sheet, crowns, lids, beads, metal and used tiles. A passed crown
// is measured on its sleeve's top face (the triangles at the sleeve's highest y, which stand above the sheet that
// runs through the sleeve), minus every layer but the sheet and the crowns; the sheet by the cells no other layer
// covers, eroded by 1 px; the beads minus every layer but the metal they stand on; the metal minus every other
// layer, eroded by 1 px; the backdrop is every pixel farther than 1 px from every part. Ring k of the sheet is the
// top-surface triangles of the sheet with two vertices on ring k (any vertex on ring 0 for the centre fan), minus
// every other layer. Crown, slab, rising and pump states are `FountainStateUniforms(level:setting:)` (the core's
// `judge`), checked against the snapshot's records.
//   - glowBandAndDarkBackground (T-018; SC-005): bf-001, bf-021, bf-041, bf-061 and bf-081 at tier 0 and target
//     settings, 256 × 256 px: the 4-px band outside the sheet's and the passed crowns' silhouettes (dilation minus
//     the sources, `ProjectedCoverage.glowBand`; the basin rim around the sheet counts) gains ≥ 0.02 mean linear
//     luminance from (1) to (2); the backdrop farther than 16 px from every part stays below 0.05 in (2).
//     Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-018; SC-006; research D6, D7): 480 consecutive beats (one period) of bf-081 at its target
//     setting at tier 0, 128 × 128 px; every 8 × 8 region shows at most 3 flashes in any 60-frame window
//     (`FlashCounter.mostInWindow`). Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-018; SC-006): bf-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain at 256 × 256. Prints
//     `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-018; SC-006; FR-003): bf-081 with Reduce Motion draws byte-equal frames at frame
//     indices 0 and 137; without it beat 137 changes the frame (the ripple). Prints `PROBE held-beat`.
//   - tiersKeepTheClassOrder (T-021): bf-081 at tiers 0 … 3 keeps SC-002's class order (passed crown > sheet >
//     beads > metal > backdrop) and, on the ripple-held frame (`steadyLook`, rings with ≥ 4 pixels), the sheet's
//     highest ring brighter than its lowest; tier 3's band changes by
//     < 0.005 (no glow).
//   - tierStepsRebuildOnlyChangedDetail (T-021): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail tier changed (or, past the shared retire bound, every part once), recompile no program otherwise and
//     keep `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched (T-021; FR-011): the play and level fingerprints and the snapshot digest are
//     unchanged after 10 lit frames.
//   - fallbackDrawsTheFlatScene (T-021; FR-011): a forced program failure and a build failure after two parts each
//     set `fallbackReason` and draw a non-empty flat frame (`BesselFountainGeometryDrawing`).
//   - lostVertexSetsTheCodeReason (T-021; research D3): a snapshot whose crowns mesh loses its last vertex (and the
//     triangles using it) cannot be coded; the drawing records `codeReason`, keeps `fallbackReason` nil and draws a
//     non-empty lit frame.
//   - lifecycleRedrawsTheFirstFrame (T-021; FR-011): `releaseGPU()`, a context recreation, a resize to 128 px and
//     back, and the memory warning each redraw the first frame byte for byte; 0 leaked GPU objects.
//   - crownStateChangeRebuildsNoCrownsOrLids (T-021; FR-004): from the start to the target setting of the first still
//     level whose crown states differ there, only the sheet, emitters and pump may be rebuilt (never the crowns, the
//     lids or the basin: states are uniforms); equal settings and a beat change rebuild nothing.
//   - startSettingDimCrownStaysCapped (T-021; US3; SC-004): the first still level whose start setting leaves a crown
//     unpassed, tier 0, 512 × 512 px, drawn and not stored: every unpassed crown with ≥ 30 measured top-face pixels
//     (eroded by 1 px) has its mean linear luminance, sRGB-encoded, within one 8-bit step of the encoded dim cap
//     0.25. Prints `PROBE lit-dim-crown`.
//   - startSettingTouchedLidIsAmber (T-021; US3; SC-004; clarification 4): the first curriculum entry whose start
//     setting touches a lid while the sheet stays below every touched slab's top face (water above a pierced slab
//     hides the amber), tier 0, 512 × 512 px, drawn and not stored: every touched slab with ≥ 30 measured
//     top-face pixels reads amber (red above blue) with mean linear luminance below the glow's soft start; if no
//     entry's start touches a lid, the twin's lidTouched stays below the soft start on the parity grid and the test
//     records "twin-only". Prints `PROBE lit-touched-lid`.
//   - litStillsShowTheLook (T-022; SC-002, SC-008): the five levels at tier 0, target settings, beat 0, 256 × 256 px;
//     on the frame before the glow pass the class order holds, and the ring order holds on the ripple-held frame;
//     each glowing still prints `PROBE lit-still <id> sha256=<hex>` (`StillProbe`) and, when `VC_WRITE_STILLS`
//     names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import BesselFountainCore
import Foundation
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
@testable import BesselFountainExperience
@testable import BesselFountainScene

/// A part of a compiled scene by kind and index (the rebuild bookkeeping of the lit still tests).
struct LitStillPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: FountainPartKind
    /// The part's index (the slot of an emitter, else 0).
    let index: Int
}

@Suite(.serialized) @MainActor struct BesselFountainLitStillTests {
    /// The stored still edge in pixels (research D7).
    static let size: Int = 256
    /// The edge of the dim-crown and touched-lid frames in pixels.
    static let bandSize: Int = 512
    /// The edge of the glow-band and Reduce Flashing frames in pixels: the stills' size (SC-005 measures the band in
    /// the tier-0 stills). The band is outside the glow sources' silhouettes only: around the sheet it lies almost
    /// wholly on the basin's rim (plan §Implementation decisions).
    static let glowSize: Int = 256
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
    /// The levels drawn as stills, one per band (clarification 4).
    static let stillIDs: [String] = ["bf-001", "bf-021", "bf-041", "bf-061", "bf-081"]
    /// The level drawn at every tier, for flashes, Reduce Flashing and Reduce Motion (research D7).
    static let largestID: String = "bf-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// A beat inside the period used to show that the beat alone rebuilds nothing.
    static let laterBeat: Int = 200
    /// Crowns, slabs and the metal class with fewer measured pixels are skipped and counted.
    static let leastPixels: Int = 30
    /// The beads are a few pixels each at 256 px; fewer measured bead pixels than this skip the class.
    static let leastBeadPixels: Int = 4
    /// A sheet ring with fewer measured pixels than this is not compared.
    static let leastRingPixels: Int = 4
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the sheet and the passed crowns, pixels.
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
    /// The linear luminance cap of an unpassed crown (research D2, clarification 3).
    static let dimCap: Double = 0.25
    /// Two vertex coordinates closer than this are equal (ring radii, ring heights, a face's height).
    static let positionTolerance: Double = 1e-6
    /// The part programs by kind (contracts/look.md: 0 rim, 1 emitter, 2 pump, 3 crowns, 4 lids, 5 sheet).
    static let programs: [FountainPartKind: Int] = [
        .basin: 0, .emitter: 1, .pump: 2, .crowns: 3, .lids: 4, .fountain: 5,
    ]
    /// The program class of the backdrop quad.
    static let backdropProgram: Int = BesselFountainShaders.backdropProgram

    /// Layer slots of `SceneMasks.layers`.
    static let sheetLayer: Int = 0
    static let crownsLayer: Int = 1
    static let lidsLayer: Int = 2
    static let beadsLayer: Int = 3
    static let metalLayer: Int = 4
    static let tilesLayer: Int = 5

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table).
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// The projected coverage of one scene at one size (see the file header).
    struct SceneMasks {
        /// The glow's sources: the sheet and the passed crowns' whole sleeves.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// The six class layers: sheet, crowns, lids, beads, metal, used tiles.
        let layers: [ProjectedCoverage]
        /// The number of class layers covering each pixel, rows top down.
        let depth: [Int]
        /// Each crown's whole sleeve and its top face, by crown index.
        let crownWhole: [Int: ProjectedCoverage]
        let crownTops: [Int: ProjectedCoverage]
        /// Each lid slab's whole slab and its top face, by slab index (`lidSlabs` order).
        let slabWhole: [Int: ProjectedCoverage]
        let slabTops: [Int: ProjectedCoverage]
        /// Each ring's sheet triangles, by ring 0 … R.
        let rings: [Int: ProjectedCoverage]
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The two draws of one level, tier and setting, with the coded parts, states and masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: FountainCurriculumEntry
        let setting: FountainSetting
        let snapshot: FountainSceneSnapshot
        let coded: [FountainScenePart]
        let states: FountainStateUniforms
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
        /// The frame without glow drawn with the ripple and rhythm held at gain 1 (`steadyLook`), for the ring order.
        let steady: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: FountainCurriculum) throws -> FountainCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingFountainLevel(id: id)
    }

    /// The compiled scene of `entry` at `setting` (its target when nil) and `tier`.
    static func scene(_ entry: FountainCurriculumEntry, setting: FountainSetting? = nil,
                      tier: Int = 0) throws -> FountainSceneSnapshot {
        try BesselFountainSceneCompiler.compile(entry.level, setting: setting ?? entry.target, tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> FountainLook {
        try FountainLookTable.standard.look(tier: tier)
    }

    /// The coded parts of `snapshot` as the lit drawing draws them; a refused part is recorded as an issue.
    static func coded(_ snapshot: FountainSceneSnapshot, level: BesselFountainLevel) -> [FountainScenePart] {
        let result: (parts: [FountainScenePart], reason: String?) = FountainPartCodes.codedParts(snapshot,
                                                                                                level: level)
        #expect(result.reason == nil, "\(level.id): uncoded parts \(result.reason ?? "")")
        return result.parts
    }

    /// The lit drawing of `entry` at `setting` (its target when nil) with the look of `tier`.
    static func drawing(_ entry: FountainCurriculumEntry, setting: FountainSetting? = nil, tier: Int = 0,
                        reduceFlashing: Bool = false, look chosen: FountainLook? = nil) throws
        -> BesselFountainLitDrawing {
        BesselFountainLitDrawing(level: entry.level, setting: setting ?? entry.target, look: try chosen ?? look(tier),
                                 reduceFlashing: reduceFlashing)
    }

    /// The look of `tier` with the ripple and rhythm amplitudes 0, so the ripple gain is 1 at every place and beat
    /// (US1 AC3 compares heights at one ripple gain; tier 3's own look has both amplitudes 0).
    static func steadyLook(_ tier: Int) throws -> FountainLook {
        let l: FountainLook = try look(tier)
        return try FountainLook(tier: l.tier, light: l.light, waterTint: l.waterTint, waterRimPower: l.waterRimPower,
                                waterRimIntensity: l.waterRimIntensity, glowBase: l.glowBase, glowSpan: l.glowSpan,
                                risingGain: l.risingGain, crownCore: l.crownCore, lidTint: l.lidTint,
                                lidSheen: l.lidSheen, beadCore: l.beadCore, pumpCore: l.pumpCore,
                                rippleLength: l.rippleLength, rippleAmplitude: 0, rhythmAmplitude: 0,
                                beatPeriod: l.beatPeriod, backdrop: l.backdrop, glow: l.glow)
    }

    /// `drawing` wrapped in the shared effect scene with the glow of `tier`'s look (as `effectScene(...)` does).
    static func glowing(_ drawing: BesselFountainLitDrawing, tier: Int,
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
    static func viewProjection(_ snapshot: FountainSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = BesselFountainSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The triangles of a coded mesh by code (research D7): per code the triangles whose three vertices decode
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

    /// The triangles of `triangles` whose three vertices lie at the highest y of those triangles: the top face of a
    /// sleeve or a slab (a band's top annulus, a column's top disc).
    static func topTriangles(_ mesh: Mesh, _ triangles: [Int]) -> [Int] {
        var top: Double = -Double.infinity
        for t in triangles {
            for corner in 0..<3 { top = max(top, mesh.positions[Int(mesh.indices[t * 3 + corner])].y) }
        }
        var out: [Int] = []
        for t in triangles {
            var at: Int = 0
            for corner in 0..<3 where mesh.positions[Int(mesh.indices[t * 3 + corner])].y >= top - positionTolerance {
                at += 1
            }
            if at == 3 { out.append(t) }
        }
        return out
    }

    /// The ring 0 … R of a sheet vertex on its top surface, or nil (an underside vertex or off every ring).
    static func topRing(_ p: Vec3, heights: [Int]) -> Int? {
        let radius: Double = (p.x * p.x + p.z * p.z).squareRoot()
        let pitch: Double = BesselFountainSceneCompiler.ringRadius(1)
        let ring: Int = Int((radius / pitch).rounded())
        guard ring >= 0, ring < heights.count else { return nil }
        guard abs(radius - BesselFountainSceneCompiler.ringRadius(ring)) <= positionTolerance * 100 else { return nil }
        let height: Double = BesselFountainSceneCompiler.worldHeight(heights[ring])
        guard abs(p.y - height) <= positionTolerance else { return nil }
        return ring
    }

    /// The sheet's top-surface triangles by ring (see the file header): a triangle with a vertex on ring 0 belongs to
    /// ring 0 (the centre fan), else to the ring holding two of its vertices; triangles with an underside or off-ring
    /// vertex are dropped.
    static func ringTriangles(_ mesh: Mesh, heights: [Int]) -> [Int: [Int]] {
        var out: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            var rings: [Int] = []
            for corner in 0..<3 {
                guard let ring = topRing(mesh.positions[Int(mesh.indices[t * 3 + corner])], heights: heights) else {
                    break
                }
                rings.append(ring)
            }
            guard rings.count == 3 else { continue }
            if rings.contains(0) {
                out[0, default: []].append(t)
                continue
            }
            var owner: Int?
            for ring in rings {
                var count: Int = 0
                for other in rings where other == ring { count += 1 }
                if count >= 2 { owner = ring }
            }
            if let owner { out[owner, default: []].append(t) }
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

    /// The layers of `masks` except the slots in `keep`.
    static func layers(_ masks: SceneMasks, except keep: Set<Int>) -> [ProjectedCoverage] {
        var out: [ProjectedCoverage] = []
        for slot in 0..<masks.layers.count where !keep.contains(slot) { out.append(masks.layers[slot]) }
        return out
    }

    /// The masks of `snapshot` (drawn as `coded`) at `size` × `size` with the states `states` (see the header).
    static func masks(_ snapshot: FountainSceneSnapshot, coded: [FountainScenePart], states: FountainStateUniforms,
                      size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var sheet: [Mesh] = []
        var crowns: [Mesh] = []
        var lids: [Mesh] = []
        var beads: [Mesh] = []
        var metal: [Mesh] = []
        var tiles: [Mesh] = []
        var all: [Mesh] = []
        var glow: [Mesh] = []
        var crownWhole: [Int: ProjectedCoverage] = [:]
        var crownTops: [Int: ProjectedCoverage] = [:]
        var slabWhole: [Int: ProjectedCoverage] = [:]
        var slabTops: [Int: ProjectedCoverage] = [:]
        var rings: [Int: ProjectedCoverage] = [:]
        for part in coded {
            all.append(part.mesh)
            switch part.kind {
            case .basin:
                metal.append(part.mesh)
            case .fountain:
                sheet.append(part.mesh)
                glow.append(part.mesh)
                let byRing: [Int: [Int]] = ringTriangles(part.mesh, heights: snapshot.heights)
                for (ring, triangles) in byRing {
                    rings[ring] = ProjectedCoverage.mask([part.mesh.subMesh(triangles: triangles)],
                                                         viewProjection: matrix, size: size)
                }
            case .crowns:
                crowns.append(part.mesh)
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: FountainPartCodes.crownScale)
                for (code, triangles) in byCode where code >= 1 {
                    let crown: Int = code - 1
                    let sleeve: Mesh = part.mesh.subMesh(triangles: triangles)
                    crownWhole[crown] = ProjectedCoverage.mask([sleeve], viewProjection: matrix, size: size)
                    let top: Mesh = part.mesh.subMesh(triangles: topTriangles(part.mesh, triangles))
                    crownTops[crown] = ProjectedCoverage.mask([top], viewProjection: matrix, size: size)
                    if crown < states.crowns.count && states.crowns[crown] == 1 { glow.append(sleeve) }
                }
            case .lids:
                lids.append(part.mesh)
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: FountainPartCodes.pieceScale)
                for (code, triangles) in byCode where code >= 1 {
                    let slab: Int = code - 1
                    slabWhole[slab] = ProjectedCoverage.mask([part.mesh.subMesh(triangles: triangles)],
                                                             viewProjection: matrix, size: size)
                    let top: Mesh = part.mesh.subMesh(triangles: topTriangles(part.mesh, triangles))
                    slabTops[slab] = ProjectedCoverage.mask([top], viewProjection: matrix, size: size)
                }
            case .emitter:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: FountainPartCodes.pieceScale)
                for (code, triangles) in byCode {
                    if code == 0 {
                        metal.append(part.mesh.subMesh(triangles: triangles))
                    } else {
                        beads.append(part.mesh.subMesh(triangles: triangles))
                    }
                }
            case .pump:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: FountainPartCodes.pieceScale)
                for (code, triangles) in byCode where code >= 1 {
                    if code - 1 < snapshot.pumpUsed {
                        tiles.append(part.mesh.subMesh(triangles: triangles))
                    } else {
                        metal.append(part.mesh.subMesh(triangles: triangles))
                    }
                }
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in [sheet, crowns, lids, beads, metal, tiles] {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: matrix, size: size)
        return SceneMasks(glowSource: ProjectedCoverage.mask(glow, viewProjection: matrix, size: size), parts: parts,
                          layers: layers, depth: ProjectedCoverage.depth(layers), crownWhole: crownWhole,
                          crownTops: crownTops, slabWhole: slabWhole, slabTops: slabTops, rings: rings,
                          background: parts.background(margin: 1))
    }

    /// The states of `entry` at `setting`, checked against the snapshot's records and the core's `judge`.
    static func checkedStates(_ entry: FountainCurriculumEntry, setting: FountainSetting,
                              snapshot: FountainSceneSnapshot) -> FountainStateUniforms {
        let id: String = entry.level.id
        let states: FountainStateUniforms = FountainStateUniforms(level: entry.level, setting: setting)
        for record in snapshot.crowns {
            let flag: Bool = record.crown < states.crowns.count && states.crowns[record.crown] == 1
            #expect(flag == record.passed, "\(id): crown \(record.crown) state")
        }
        let judgement: FountainJudgement = BesselFountainBasin.judge(entry.level, setting: setting)
        #expect(states.rises == judgement.rises, "\(id): the rising flag is the core's")
        #expect(states.pumpUsed == snapshot.pumpUsed, "\(id): the pump use is the snapshot's")
        return states
    }

    /// Draws `entry` at `setting` (its target setting when nil, where every crown is then checked passed, no slab
    /// touched and the fountain rising), beat 0 and `tier`: the lit drawing without glow and the glowing effect scene,
    /// both on one host at `size` × `size`, then the masks.
    static func measure(_ entry: FountainCurriculumEntry, tier: Int, size: Int = BesselFountainLitStillTests.size,
                        setting: FountainSetting? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let drawn: FountainSetting = setting ?? entry.target
        let snapshot: FountainSceneSnapshot = try scene(entry, setting: drawn, tier: tier)
        let parts: [FountainScenePart] = coded(snapshot, level: entry.level)
        let states: FountainStateUniforms = checkedStates(entry, setting: drawn, snapshot: snapshot)
        if setting == nil {
            #expect(states.rises, "\(id): the fountain rises at the target setting")
            for record in snapshot.crowns {
                #expect(record.passed, "\(id): crown \(record.crown) is not passed at the target setting")
            }
            for flag in states.lids {
                #expect(flag == 0, "\(id): a slab is touched at the target setting")
            }
        }

        let plain: BesselFountainLitDrawing = try drawing(entry, setting: drawn, tier: tier)
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plain.fallbackReason == nil, "\(label): \(plain.fallbackReason ?? "")")
        #expect(plain.codeReason == nil, "\(label): \(plain.codeReason ?? "")")

        let held: BesselFountainLitDrawing = try drawing(entry, setting: drawn, tier: tier, look: try steadyLook(tier))
        held.setBeat(0)
        host.replaceScene(held)
        let steady: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(held.fallbackReason == nil, "\(label): the steady drawing draws lit")

        let lit: BesselFountainLitDrawing = try drawing(entry, setting: drawn, tier: tier)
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
                          states: states, masks: masks(snapshot, coded: parts, states: states, size: size),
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

    /// The measured cells of the passed crowns: their top faces minus every layer but the sheet and the crowns.
    static func passedCrowns(_ m: LitMeasure) -> ProjectedCoverage {
        let size: Int = m.masks.parts.size
        var tops: [ProjectedCoverage] = []
        for (crown, top) in m.masks.crownTops where crown < m.states.crowns.count && m.states.crowns[crown] == 1 {
            tops.append(top)
        }
        let union: ProjectedCoverage = ProjectedCoverage.union(tops, size: size)
        return without(union, layers(m.masks, except: [sheetLayer, crownsLayer]), erode: 0)
    }

    /// SC-002 luminance order on the lit frame before the glow pass (the glow's spill is SC-005's band): passed crown
    /// > sheet > beads > metal > backdrop, absent classes skipped and counted (the crowns, the sheet and the backdrop
    /// must be present at the target settings).
    static func checkOrder(_ m: LitMeasure) {
        let frame: StillImage = m.withoutGlow
        let names: [String] = ["crown", "sheet", "beads", "metal", "backdrop"]
        let measured: [ProjectedCoverage] = [
            passedCrowns(m),
            m.masks.layers[sheetLayer].exclusive(depth: m.masks.depth, erode: 1),
            without(m.masks.layers[beadsLayer], layers(m.masks, except: [beadsLayer, metalLayer]), erode: 0),
            without(m.masks.layers[metalLayer], layers(m.masks, except: [metalLayer]), erode: 1),
            m.masks.background,
        ]
        let least: [Int] = [1, 1, leastBeadPixels, leastPixels, 1]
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
        #expect(counts[0] > 0, "\(m.id): no passed crown pixel")
        #expect(counts[1] > 0, "\(m.id): no sheet pixel")
        #expect(counts[4] > 0, "\(m.id): no backdrop pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// SC-002: among the sheet rings with at least `leastRingPixels` measured pixels on the steady frame (before the
    /// glow pass, ripple and rhythm gain held at 1 as US1 AC3 states), the one of the largest height (the first such)
    /// is brighter than the one of the smallest height; equal heights are skipped. Rings with fewer pixels (the
    /// centre fan of ring 0 covers about one pixel) are not compared, so the reading is a mean over a
    /// region, not one edge pixel.
    static func checkRings(_ m: LitMeasure) {
        let heights: [Int] = m.snapshot.heights
        let others: [ProjectedCoverage] = layers(m.masks, except: [sheetLayer])
        var readings: [Int: (mean: Double, pixels: Int)] = [:]
        for ring in 0..<heights.count {
            guard let cells = m.masks.rings[ring] else { continue }
            let reading: (mean: Double, pixels: Int) = meanLuminance(m.steady, without(cells, others, erode: 0))
            if reading.pixels >= leastRingPixels { readings[ring] = reading }
        }
        var high: Int = -1
        var low: Int = -1
        for ring in readings.keys.sorted() {
            if high < 0 || heights[ring] > heights[high] { high = ring }
            if low < 0 || heights[ring] < heights[low] { low = ring }
        }
        guard high >= 0, low >= 0, let highReading = readings[high], let lowReading = readings[low] else {
            Issue.record("\(m.id): no sheet ring has \(leastRingPixels) measured pixels")
            return
        }
        guard heights[high] > heights[low] else {
            print("PROBE lit-rings \(m.id) tier=\(m.tier) flat=\(heights[high]) rings=\(readings.count)")
            return
        }
        print("PROBE lit-rings \(m.id) tier=\(m.tier) high=\(high):\(heights[high]):"
              + "\(String(format: "%.4f", highReading.mean))/\(highReading.pixels) low=\(low):\(heights[low]):"
              + "\(String(format: "%.4f", lowReading.mean))/\(lowReading.pixels) rings=\(readings.count)")
        #expect(highReading.mean > lowReading.mean,
                "\(m.id) tier \(m.tier): ring \(high) \(highReading.mean) ≤ ring \(low) \(lowReading.mean)")
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the sheet's and the passed crowns' silhouettes), and the far
    /// backdrop's mean luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowingFrame: StillImage = withGlow ?? m.withGlow
        let plain: StillImage = m.withoutGlow
        let glowing: (Int) -> Double = { (p: Int) -> Double in Self.luminance(glowingFrame.rgba, p * 4) }
        let unlit: (Int) -> Double = { (p: Int) -> Double in Self.luminance(plain.rgba, p * 4) }
        // The band is outside the sources' silhouettes only (SC-005): the basin rim around the sheet counts.
        let band: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.glowSource, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        let far: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        let stats: GlowBandStatistic = GlowBandStatistic(gain: band.gain, band: band.band, far: far.far,
                                                         farCount: far.farCount)
        print("PROBE glow-band \(m.id) tier=\(m.tier) size=\(glowingFrame.width) "
              + "gain=\(String(format: "%.5f", stats.gain)) band=\(stats.band) "
              + "backdrop=\(String(format: "%.5f", stats.far)) far=\(stats.farCount)")
        return (stats.gain, stats.band, stats.far, stats.farCount)
    }

    /// The keys of the parts of two coded part lists of one level whose meshes differ; nil if the lists disagree.
    static func changedParts(_ before: [FountainScenePart], _ after: [FountainScenePart]) -> [LitStillPartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [LitStillPartKey] = []
        for i in 0..<before.count {
            let old: FountainScenePart = before[i]
            let new: FountainScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(LitStillPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: BesselFountainLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<LitStillPartKey>.expectedBuilds(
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
    static func drawnParts(_ snapshot: FountainSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct programs drawn for `snapshot` (one per part kind present, and the backdrop's own).
    static func classCount(_ snapshot: FountainSceneSnapshot) -> Int {
        var programs: Set<Int> = [backdropProgram]
        for part in snapshot.parts {
            if let program = Self.programs[part.kind] { programs.insert(program) }
        }
        return programs.count
    }

    /// `mesh` without its last vertex and without every triangle that uses it (the doctored crowns of the code test).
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

    /// Whether the sheet stays below the top face of every lid it touches in `judgement`: at each touching ring the
    /// sheet's world height is below the lid's ceiling plus the slab thickness. Where the sheet rises through a slab,
    /// the water drawn above the slab's top hides the amber (plan §Implementation decisions), so the touched-lid
    /// check takes the first start setting whose touches leave the slab tops visible.
    static func sheetStaysUnderTouchedSlabs(_ level: BesselFountainLevel, _ judgement: FountainJudgement) -> Bool {
        for contact in judgement.lidContacts {
            guard case let .lidContact(lid, ring) = contact, lid < level.lids.count, ring < judgement.heights.count
            else { return false }
            let top: Double = BesselFountainSceneCompiler.worldHeight(level.lids[lid].ceiling)
                + BesselFountainSceneCompiler.slabThickness
            if BesselFountainSceneCompiler.worldHeight(judgement.heights[ring]) >= top { return false }
        }
        return true
    }

    /// Whether `setting` leaves a crown of `level` unpassed (the state uniforms' crown flags).
    static func leavesCrownUnpassed(_ level: BesselFountainLevel, setting: FountainSetting) -> Bool {
        let states: FountainStateUniforms = FountainStateUniforms(level: level, setting: setting)
        for crown in 0..<min(level.crowns.count, states.crowns.count) where states.crowns[crown] == 0 {
            return true
        }
        return false
    }

    // MARK: - T-R03G0705-018 glow band and dark backdrop (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        for id in Self.stillIDs {
            let entry: FountainCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.glowSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0705-018 flashes (SC-006, research D6, D7)

    @Test func beatDoesNotFlash() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: FountainLook = try Self.look(0)
        #expect(look.beatPeriod == Self.flashBeats, "the flash test draws one beat period")
        let drawing: BesselFountainLitDrawing = try Self.drawing(entry)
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

    // MARK: - T-R03G0705-018 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.glowSize)
        let drawing: BesselFountainLitDrawing = try Self.drawing(entry, reduceFlashing: true)
        drawing.setBeat(0)
        let reduced: EffectScene = try Self.glowing(drawing, tier: 0, reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced)
        let image: StillImage = try host.renderOffscreen(width: Self.glowSize, height: Self.glowSize, time: 0)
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

    // MARK: - T-R03G0705-018 Reduce Motion holds the beat (SC-006, FR-003)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let drawing: BesselFountainLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = Self.flashSize
        drawing.setReduceMotion(true)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.setBeat(Self.heldFrame)
        let held: StillImage = try host.renderOffscreen(width: edge, height: edge,
                                                        time: Double(Self.heldFrame) / 60)
        drawing.setReduceMotion(false)
        drawing.setBeat(Self.heldFrame)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge,
                                                          time: Double(Self.heldFrame) / 60)
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Self.finish(host, "held-beat")
        print("PROBE held-beat \(entry.level.id) equal=\(first == held) animated=\(first != moving) "
              + "frame=\(Self.heldFrame)")
        #expect(first == held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        #expect(first != moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G0705-021 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier, size: Self.workSize)
            Self.checkOrder(m)
            Self.checkRings(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    @Test func tierStepsRebuildOnlyChangedDetail() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: BesselFountainLevel = entry.level
        var snapshot: FountainSceneSnapshot = try Self.scene(entry, tier: 0)
        var coded: [FountainScenePart] = Self.coded(snapshot, level: level)
        let drawing: BesselFountainLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: FountainSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextCoded: [FountainScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            let look: FountainLook = try Self.look(tier)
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

    // MARK: - T-R03G0705-021 (SC-007; FR-004, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry("bf-041", in: curriculum)
        let play: BesselFountainPlay = BesselFountainPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: FountainSceneSnapshot = try Self.scene(entry, setting: play.state.setting)
        let digestBefore: String = snapshot.digest
        let drawing: BesselFountainLitDrawing = try Self.drawing(entry, setting: play.state.setting)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            drawing.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(drawing.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: FountainSceneSnapshot = try Self.scene(entry, setting: play.state.setting)
        print("PROBE lit-play \(entry.level.id) state=\(play.state.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheFlatScene() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry("bf-021", in: curriculum)
        let snapshot: FountainSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: BesselFountainLitDrawing = try Self.drawing(entry)
        setupFailure.failSetupForTesting = true
        let buildFailure: BesselFountainLitDrawing = try Self.drawing(entry)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, BesselFountainLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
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

    /// Research D3: a snapshot whose crowns mesh lost its last vertex (and the triangles using it) cannot be coded,
    /// since its vertex total no longer equals the runs; the drawing records `codeReason`, draws that part lit
    /// uncoded (no `fallbackReason`) and draws a non-empty frame.
    @Test func lostVertexSetsTheCodeReason() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry("bf-021", in: curriculum)
        let base: FountainSceneSnapshot = try Self.scene(entry)
        var parts: [FountainScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .crowns {
            replaced = i
            break
        }
        guard let slot = replaced else {
            Issue.record("bf-021 needs a crowns part")
            return
        }
        let crowns: FountainScenePart = parts[slot]
        let doctoredMesh: Mesh = Self.withoutLastVertex(crowns.mesh)
        #expect(doctoredMesh.positions.count == crowns.mesh.positions.count - 1, "one vertex is removed")
        parts[slot] = FountainScenePart(kind: .crowns, index: crowns.index, role: crowns.role, mesh: doctoredMesh)
        let doctored: FountainSceneSnapshot = FountainSceneSnapshot(
            levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
            detailTier: base.detailTier, parts: parts, heights: base.heights, crowns: base.crowns, lids: base.lids,
            pump: base.pump, pumpUsed: base.pumpUsed, vertexCount: base.vertexCount - 1, drawCalls: base.drawCalls,
            boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius, slotKinds: base.slotKinds)
        let cpu: (parts: [FountainScenePart], reason: String?) = FountainPartCodes.codedParts(doctored,
                                                                                             level: entry.level)
        let cpuReason: String = cpu.reason ?? ""
        #expect(cpuReason.contains(FountainPartKind.crowns.rawValue),
                "the doctored crowns part alone is refused: \(cpuReason)")
        #expect(cpu.parts.count == base.parts.count, "every part is still drawn")

        let drawing: BesselFountainLitDrawing = try Self.drawing(entry)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = StillProbe.litPixels(image)
        print("PROBE lit-code \(entry.level.id) crowns lit=\(count) reason=\(drawing.codeReason ?? "nil")")
        #expect(drawing.codeReason != nil, "the uncoded crowns part is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "code")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try Self.entry("bf-001", in: curriculum)
        let drawing: BesselFountainLitDrawing = try Self.drawing(entry)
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

    /// FR-004: crown, slab and rising states are uniforms. From the start to the target setting of the first still
    /// level whose crown states differ there, only the sheet, the emitters and the pump may be rebuilt (never the
    /// crowns, the lids or the basin); equal settings and a beat change rebuild nothing.
    @Test func crownStateChangeRebuildsNoCrownsOrLids() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        var found: FountainCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: FountainCurriculumEntry = try Self.entry(id, in: curriculum)
            let start: FountainStateUniforms = FountainStateUniforms(level: candidate.level,
                                                                     setting: candidate.level.startSetting)
            let target: FountainStateUniforms = FountainStateUniforms(level: candidate.level,
                                                                      setting: candidate.target)
            if start.crowns != target.crowns {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            Issue.record("no still level changes a crown state from its start to its target setting")
            return
        }
        let level: BesselFountainLevel = entry.level
        let start: FountainSetting = level.startSetting
        let before: FountainSceneSnapshot = try Self.scene(entry, setting: start)
        let after: FountainSceneSnapshot = try Self.scene(entry)
        guard let changed = Self.changedParts(Self.coded(before, level: level), Self.coded(after, level: level)) else {
            Issue.record("the setting change changed the part list")
            return
        }
        let movable: Set<FountainPartKind> = [.fountain, .emitter, .pump]
        for key in changed {
            #expect(movable.contains(key.kind),
                    "\(level.id): \(key.kind.rawValue) \(key.index) changes with the setting")
        }
        let crownsBefore: [Float] = FountainStateUniforms(level: level, setting: start).crowns
        let crownsAfter: [Float] = FountainStateUniforms(level: level, setting: entry.target).crowns
        var flipped: Int = 0
        for i in 0..<min(crownsBefore.count, crownsAfter.count) where crownsBefore[i] != crownsAfter[i] { flipped += 1 }
        #expect(flipped > 0, "the setting change flips at least one crown state")

        let drawing: BesselFountainLitDrawing = try Self.drawing(entry, setting: start)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(before), "every part and the backdrop are built once")
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let retired: Int = drawing.retiredCount

        drawing.update(setting: entry.target)
        let updated: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired, changed: changed.count,
                            parts: Self.drawnParts(after), classes: Self.classCount(after), label: "crown state change")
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
        print("PROBE lit-state-rebuilds \(level.id) parts=\(before.parts.count) changed=\(changed.count) "
              + "flipped=\(flipped)")
        Self.finish(host, "state-rebuilds")
    }

    // MARK: - T-R03G0705-021 a dim crown and a touched lid at a start setting (US3, SC-004)

    @Test func startSettingDimCrownStaysCapped() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        var found: FountainCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: FountainCurriculumEntry = try Self.entry(id, in: curriculum)
            if Self.leavesCrownUnpassed(candidate.level, setting: candidate.level.startSetting) {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            Issue.record("no still level leaves a crown unpassed at its start setting")
            return
        }
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: entry.level.startSetting)
        let cap: Double = LitShading.encode(SIMD3<Double>(repeating: Self.dimCap)).x
        let others: [ProjectedCoverage] = Self.layers(m.masks, except: [Self.sheetLayer, Self.crownsLayer])
        var checked: Int = 0
        var skipped: Int = 0
        var line: String = "PROBE lit-dim-crown \(m.id)"
        for record in m.snapshot.crowns where !record.passed {
            guard let top = m.masks.crownTops[record.crown] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (crown, sleeve) in m.masks.crownWhole where crown != record.crown { excluded.append(sleeve) }
            let measured: ProjectedCoverage = Self.without(top, excluded, erode: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastPixels else {
                skipped += 1
                continue
            }
            let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: reading.mean)).x
            checked += 1
            line += " c\(record.crown)=\(String(format: "%.5f", encoded))/\(reading.pixels)"
            #expect(encoded <= cap + 1.0 / 255,
                    "\(m.id): dim crown \(record.crown) luminance \(reading.mean) (encoded \(encoded)) above \(cap)")
        }
        print(line + " cap=\(String(format: "%.5f", cap)) checked=\(checked) skipped=\(skipped)")
        #expect(checked > 0, "\(m.id): no unpassed crown has \(Self.leastPixels) measured pixels")
    }

    @Test func startSettingTouchedLidIsAmber() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let look: FountainLook = try Self.look(0)
        guard let glow = look.glow else {
            Issue.record("tier 0 has a glow")
            return
        }
        let softStart: Double = glow.softStart
        var found: FountainCurriculumEntry?
        for candidate in curriculum.entries {
            let judgement: FountainJudgement = BesselFountainBasin.judge(candidate.level,
                                                                         setting: candidate.level.startSetting)
            if !judgement.lidContacts.isEmpty && Self.sheetStaysUnderTouchedSlabs(candidate.level, judgement) {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            // Clarification 4: no start setting touches a lid, so the check runs in the CPU twin only.
            var worst: Double = 0
            for cy in 0..<ParityGrid.side {
                for cx in 0..<ParityGrid.side {
                    let colour: SIMD3<Double> = FountainShading.linear(
                        class: .lidTouched, normal: ParityGrid.normal(cx), toViewer: ParityGrid.toViewer(cy),
                        ramp: 0.5, ripple: 1, look: look)
                    worst = max(worst, LitShading.luminance(colour))
                }
            }
            print("PROBE lit-touched-lid none twin-only max=\(String(format: "%.5f", worst)) "
                  + "softStart=\(String(format: "%.5f", softStart))")
            #expect(worst < softStart, "the twin's touched lid \(worst) is not below the soft start \(softStart)")
            return
        }
        let start: FountainSetting = entry.level.startSetting
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, setting: start)
        let others: [ProjectedCoverage] = Self.layers(m.masks, except: [Self.sheetLayer, Self.lidsLayer])
        var checked: Int = 0
        var skipped: Int = 0
        var touched: Int = 0
        var line: String = "PROBE lit-touched-lid \(m.id)"
        for slab in 0..<m.states.lids.count where m.states.lids[slab] == 1 {
            touched += 1
            guard let top = m.masks.slabTops[slab] else {
                skipped += 1
                continue
            }
            var excluded: [ProjectedCoverage] = others
            for (other, whole) in m.masks.slabWhole where other != slab { excluded.append(whole) }
            let measured: ProjectedCoverage = Self.without(top, excluded, erode: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastPixels else {
                skipped += 1
                continue
            }
            let colour: (mean: SIMD3<Double>, pixels: Int) = Self.meanColour(m.withoutGlow, measured)
            checked += 1
            line += " s\(slab)=\(String(format: "%.5f", reading.mean))/"
                + "\(String(format: "%.3f", colour.mean.x)),\(String(format: "%.3f", colour.mean.y)),"
                + "\(String(format: "%.3f", colour.mean.z))/\(reading.pixels)"
            #expect(reading.mean < softStart,
                    "\(m.id): touched slab \(slab) luminance \(reading.mean) not below the soft start \(softStart)")
            #expect(colour.mean.x > colour.mean.z, "\(m.id): touched slab \(slab) is not amber: \(colour.mean)")
        }
        print(line + " softStart=\(String(format: "%.5f", softStart)) touched=\(touched) checked=\(checked) "
              + "skipped=\(skipped)")
        #expect(touched > 0, "\(m.id): the start setting touches a lid, so a slab flag is set")
        #expect(checked > 0, "\(m.id): no touched slab has \(Self.leastPixels) measured pixels")
    }

    // MARK: - T-R03G0705-022 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stillIDs {
            let entry: FountainCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkRings(m)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: folder)
            print(StillProbe.line(id: id, sha256: hex))
        }
    }
}
#endif
