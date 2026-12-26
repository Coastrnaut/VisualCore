// ColorVaultsLitStillTests — feature R03-G16-05 T-R03G1605-028, T-R03G1605-031 (agent E) (US1 AC1; US3; US4; US5 AC3;
// FR-R03G1605-010, 012, 014; SC-R03G1605-002, 005, 006, 007, 008; spec §Replay; research D7, D8; contracts/look.md;
// checklist CHK023 … CHK026, CHK036 … CHK040, CHK047, CHK048, F4, F14, F17). Real GL frames of the lit vaults.
//
// A level is measured with three draws on one host at one size (the Polar Waveglass pattern): (1)
// `ColorVaultsLitDrawing` alone (no glow), (2) the same drawing with the pulse and rhythm amplitudes 0 (`steadyLook`,
// the pre-glow second draw of SC-002: the tube gain is 1 everywhere at every beat) and (3) the final render, the
// drawing inside `ColorVaultsLitDrawing.effectScene(...)` (backdrop, parts, the tier's glow), all at beat 0 with the
// entry's palette and variety. The masks are the shared `ProjectedCoverage` of the coded parts
// (`VaultPartCodes.codedParts`) of the compiled snapshot under `projection(aspect: 1) · view()` of
// `ColorVaultsSceneCompiler.camera` (rows top down, like `StillImage`). Class masks come from code-split sub-meshes
// (`Mesh.subMesh(triangles:)`): per coded part the triangles whose three vertices share one code
// (`VertexCode.code(uvx:scale: 16)`), each code's class given by the twin's `VaultShading.partClass(kind:code:states:
// gate:)` under `VaultStateUniforms(snapshot:level:palette:variety:)`; the clashes part is uncoded and warn. Floors lie
// behind every other part, so a non-floor class is measured without the other non-floor classes, a floor class
// without every other class and eroded by 1 px; the backdrop is every pixel farther than 1 px from every part.
//   - glowBandAndDarkBackdrop (T-028; SC-005): cv-001, cv-021, cv-041, cv-061 and cv-081 at tier 0 and their stored
//     targets, 256 × 256 px: the 4-px band outside the held targets' (beaconHeld, starHeld) and tubes' silhouettes
//     (`ProjectedCoverage.glowBand`) gains ≥ 0.02 mean linear luminance from (1) to (3) (`PROBE glow-band <id>
//     <gain>`); the backdrop farther than 16 px from every part stays < 0.05 in (3) (`PROBE glow-backdrop <id>
//     <luminance> <pixels>`).
//   - beatDoesNotFlash (T-028; SC-006): one beat period (240 frames) of cv-081 at its target, tier 0, 128 × 128 px;
//     every 8 × 8 region shows ≤ 3 flashes in any 60-frame window (`FlashCounter.mostInWindow`; `PROBE flash <max>`).
//   - reduceFlashingHalvesTheGlowAndLimits (T-028): cv-081 with Reduce Flashing has no `lastError`, runs the glow
//     graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain (`PROBE reduce-flashing <id> <ratio>`).
//   - reduceMotionHoldsTheBeat (T-028): with Reduce Motion frames 0 and 137 are byte-equal; without it beat 137
//     changes the frame (the pulse) (`PROBE reduce-motion <id> <equal> <animated>`).
//   - litStillsShowTheLook (T-031; SC-002, SC-008): the five levels at tier 0, stored targets, beat 0, their palettes
//     and variety, 256 × 256 px; on the steady frame SC-002's order holds (held targets and tubes each above lit
//     floors, lit floors above dark floors, every measured part above the backdrop; `PROBE lit-order <id> <class>
//     <mean> <pixels>` or `skipped`); the final render prints `PROBE lit-still <id> <runtime> sha256=<hex>`
//     (`StillProbe`) and, when `VC_WRITE_STILLS` names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`; by
//     convention the absolute docs/apps/color-vaults/stills-lit/<runtime>/), is written there as <id>.png.
//   - startChecksAreDrawn (T-031; US3; SC-004): cv-001's start (a dim target and a clash, both ≤ 0.25 and below the
//     glow's soft start) and cv-081's start (a failing dark target in red ≤ 0.25, a dark floor and a closed pointer,
//     both ≤ 0.07), drawn without glow at 512 × 512 px (cv-001) and 2,048 × 2,048 px (cv-081, whose closed pointer
//     projects to 1 px at 512) and measured, never stored (`PROBE lit-start <id> <class> <mean> <pixels>`). Floors
//     are measured per chamber where no higher (nested) floor covers them, so a dark inner floor is not hidden by
//     its lit parent's floor, which lies behind it.
//   - replayReachesTheStoredStills (T-031; spec §Replay; checklist F17): each still level's stored witness turns,
//     replayed from its start through `ColorVaultsReplay.actions(for:in:)` on a fresh `ColorVaultsPlay`, are all
//     accepted and reach the stored target, solved; the final render drawn there has the stored-target still's PNG
//     digest (`PROBE replay-still <id> sha256=<hex>`).
//   - tiersKeepTheOrder (T-031; US5): cv-081 at tiers 0 … 3 keeps SC-002's order; tier 3's band changes by < 0.005
//     (no glow; checklist F14).
//   - tierStepsRecodeOnlyChangedDetail (T-031): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail row changed (or, past the shared retire bound, every part once; `LitPartDrawing.expectedBuilds`),
//     recompile no program otherwise and keep `fallbackReason` nil (`PROBE lit-tier-steps`).
//   - drawingLeavesThePlayUntouched (T-031; FR-012): `ColorVaultsPlay.fingerprint` is unchanged after 10 lit frames.
//   - fallbackDrawsTheFlatScene (T-031): a forced program failure and a build failure after two parts each set
//     `fallbackReason` and draw a non-empty flat frame (`PROBE lit-fallback`).
//   - lostVertexSetsTheCodeReason (T-031): `useSnapshotForTesting` with a lights part that lost its last vertex sets
//     `codeReason`, keeps `fallbackReason` nil, draws the rest lit and keeps that part's pixels at or below linear
//     luminance 0.25 (`PROBE lit-code`).
//   - lifecycleRedrawsTheFirstFrame (T-031): `releaseGPU()`, a context recreation, a resize to 128 px and back and the
//     memory warning each redraw the first frame byte for byte (`PROBE lit-lifecycle`).
// Every host is destroyed with no leaked GPU object. No wall-clock assert, no clock, no random source. Explicit types,
// plain loops.
#if os(iOS)
import ColorVaultsCore
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

@MainActor
final class ColorVaultsLitStillTests: XCTestCase {
    /// The stored still edge in pixels (research D8).
    static let size: Int = 256
    /// The edge of the start-check frames in pixels (small classes need pixels).
    static let startSize: Int = 512
    /// The edge of cv-081's start-check frame in pixels: its one closed pointer stands on a depth-3 chamber (radius
    /// 0.219, pointer sphere radius 0.013) and projects to 1 px at 512, 4 at 1,024 and 16 at 2,048 (host count of
    /// its `ProjectedCoverage`), so it is measured at 2,048.
    static let pointerStartSize: Int = 2048
    /// The least height by which one chamber floor stands above another (nested floors step by 0.14).
    static let floorGap: Double = 0.01
    /// The flash-test view edge in pixels (also the resize target of the lifecycle test).
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The flash-count window: 60 frames (1 s).
    static let flashWindow: Int = 60
    /// A flash swing's least size and the darker state's upper bound (WCAG 2.x general flash).
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    /// The most flashes allowed per region in any 60-frame window.
    static let flashLimit: Int = 3
    /// The beat period of the flash test (research D7: one period, 240 frames).
    static let flashBeats: Int = 240
    /// The levels drawn as stills, one per band (research D8).
    static let stillIDs: [String] = ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"]
    /// The level drawn at every tier, for flashes, Reduce Flashing and Reduce Motion (research D7).
    static let largestID: String = "cv-081"
    /// The level of the lost-vertex and fallback tests (it has tubes).
    static let codeID: String = "cv-021"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the glow sources' silhouettes, pixels.
    static let bandRadius: Int = 4
    /// The distance beyond which a pixel counts as far backdrop, pixels.
    static let farRadius: Int = 16
    /// The largest mean luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// A class with fewer measured pixels is skipped.
    static let leastPixels: Int = 4
    /// The Reduce Flashing band gain ratio bounds.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The caps of research D3: lamps capped at 0.25, metal and dark floors at 0.07.
    static let lampCap: Double = 0.25
    static let metalCap: Double = 0.07
    /// The lit frames of the play test.
    static let playFrames: Int = 10
    /// The tier steps of the recode test.
    static let tierSteps: [Int] = [2, 3, 0]

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table).
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// The projected coverage of one scene at one size (see the file header).
    struct VaultMasks {
        /// One layer per `VaultPartClass` raw value (the backdrop slot stays empty).
        let layers: [ProjectedCoverage]
        /// The glow's sources: held targets (beaconHeld, starHeld) and tubes.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
        /// One coverage per vault chamber floor with its class and its top height (nested chambers stand higher).
        let floors: [FloorPiece]
    }

    /// One chamber floor of the vault part: its class, the highest y of its vertices and its coverage.
    struct FloorPiece {
        let partClass: VaultPartClass
        let top: Double
        let mask: ProjectedCoverage
    }

    /// The draws of one level, tier and setting, with the coded parts, states and masks.
    struct LitMeasure {
        let id: String
        let label: String
        let tier: Int
        let entry: VaultCurriculumEntry
        let snapshot: VaultSceneSnapshot
        let coded: [VaultScenePart]
        let states: VaultStateUniforms
        let masks: VaultMasks
        /// (1) the lit drawing without glow.
        let plain: StillImage
        /// (2) the lit drawing with pulse and rhythm amplitudes 0, without glow.
        let steady: StillImage
        /// (3) the final render: the effect scene with the tier's glow.
        let glowing: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ColorVaultsCurriculum) throws -> VaultCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        XCTFail("no curriculum entry \(id)")
        throw MissingVaultLevel(id: id)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> VaultLook {
        try VaultLookTable.standard.look(tier: tier)
    }

    /// The look of `tier` with the pulse and rhythm amplitudes 0 (SC-002 compares classes at tube gain 1).
    static func steadyLook(_ tier: Int) throws -> VaultLook {
        let l: VaultLook = try look(tier)
        return try VaultLook(tier: l.tier, light: l.light, floorTint: l.floorTint, tileTint: l.tileTint,
                             filterAlbedo: l.filterAlbedo, warnTint: l.warnTint, poolLevel: l.poolLevel,
                             poolRadius: l.poolRadius, poolFalloff: l.poolFalloff, solvedGain: l.solvedGain,
                             tubeCore: l.tubeCore, beaconCore: l.beaconCore, starCore: l.starCore,
                             pointerCore: l.pointerCore, dimLevel: l.dimLevel, filmMin: l.filmMin, filmMax: l.filmMax,
                             filmIndex: l.filmIndex, filmShare: l.filmShare, pulseLength: l.pulseLength,
                             pulseAmplitude: 0, rhythmAmplitude: 0, beatPeriod: l.beatPeriod, backdrops: l.backdrops,
                             glow: l.glow)
    }

    /// The palette of `entry` (its curriculum palette name; prism when unknown).
    static func palette(_ entry: VaultCurriculumEntry) -> VaultPalette {
        VaultPalette(name: entry.palette)
    }

    /// The variety of `entry` (`.neutral` for a missing or refused value).
    static func variety(_ entry: VaultCurriculumEntry) -> VaultVariety {
        VaultVariety(entry: entry)
    }

    /// The compiled scene of `entry` at `setting` and `tier`.
    static func scene(_ entry: VaultCurriculumEntry, setting: VaultSetting, tier: Int) throws -> VaultSceneSnapshot {
        try ColorVaultsSceneCompiler.compile(entry.level, setting: setting, tier: tier)
    }

    /// The coded parts of `snapshot` as the lit drawing draws them; a refused part fails the test.
    static func coded(_ snapshot: VaultSceneSnapshot, level: ColorVaultsLevel) -> [VaultScenePart] {
        let result: (parts: [VaultScenePart], reason: String?) = VaultPartCodes.codedParts(snapshot, level: level)
        XCTAssertNil(result.reason, "\(level.id): uncoded parts \(result.reason ?? "")")
        return result.parts
    }

    /// The lit drawing of `entry` at `setting` with `look`, the entry's palette and variety.
    static func drawing(_ entry: VaultCurriculumEntry, setting: VaultSetting, look: VaultLook,
                        reduceFlashing: Bool = false) throws -> ColorVaultsLitDrawing {
        try ColorVaultsLitDrawing(level: entry.level, setting: setting, look: look, palette: palette(entry),
                                  variety: variety(entry), reduceFlashing: reduceFlashing)
    }

    /// The final render's scene of `entry` at `setting` and `tier` (`ColorVaultsLitDrawing.effectScene`) and its lit
    /// drawing, at beat 0.
    static func finalScene(_ entry: VaultCurriculumEntry, setting: VaultSetting, tier: Int,
                           reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: ColorVaultsLitDrawing) {
        let scene: EffectScene = try ColorVaultsLitDrawing.effectScene(
            level: entry.level, setting: setting, look: try look(tier), palette: palette(entry),
            variety: variety(entry), reduceFlashing: reduceFlashing)
        guard let drawing = ColorVaultsLitDrawing.litDrawing(of: scene) else {
            XCTFail("\(entry.level.id): the effect scene holds no lit drawing")
            throw MissingVaultLevel(id: entry.level.id)
        }
        drawing.setBeat(0)
        return (scene, drawing)
    }

    /// The final render of `entry` at `setting`, tier 0, beat 0, `size` × `size` on its own host.
    static func finalStill(_ entry: VaultCurriculumEntry, setting: VaultSetting) throws -> StillImage {
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try finalScene(entry, setting: setting,
                                                                                          tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(final.scene.lastError, "\(entry.level.id): \(String(describing: final.scene.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(entry.level.id): \(final.drawing.fallbackReason ?? "")")
        finish(host, "\(entry.level.id) final")
        return image
    }

    /// Destroys `host` and checks that no GPU object leaked (the shared `destroyCountingLeaks`).
    static func finish(_ host: RenderHost, _ label: String) {
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "\(label): leaked GPU objects")
    }

    /// Rec. 709 luminance of the decoded pixel at byte offset `offset` (the shared `FlashCounter.linearLuminance`).
    static func luminance(_ rgba: [UInt8], _ offset: Int) -> Double {
        FlashCounter.linearLuminance(rgba: rgba, offset: offset)
    }

    /// The sRGB encoding of a grey linear luminance (a cap compared within one 8-bit step).
    static func encoded(_ value: Double) -> Double {
        LitShading.encode(SIMD3<Double>(repeating: value)).x
    }

    /// The framing camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: VaultSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = ColorVaultsSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The triangles of a coded mesh by code: per code the triangles whose three vertices decode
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

    /// The highest y of the vertices of `triangles` of `mesh` (−∞ for none).
    static func highest(_ mesh: Mesh, triangles: [Int]) -> Double {
        var top: Double = -Double.infinity
        for t in triangles {
            for corner in 0..<3 {
                top = max(top, mesh.positions[Int(mesh.indices[t * 3 + corner])].y)
            }
        }
        return top
    }

    /// The floor classes (behind every other part).
    static func isFloor(_ partClass: VaultPartClass) -> Bool {
        partClass == .floorLit || partClass == .floorDark
    }

    /// The layers of `masks` that can lie in front of `classes`: every other non-floor layer (floors lie behind every
    /// other part; a floor hidden by a higher floor is removed per chamber by `measured(_:_:)`).
    static func occluders(_ masks: VaultMasks, of classes: Set<VaultPartClass>) -> [ProjectedCoverage] {
        var out: [ProjectedCoverage] = []
        for partClass in VaultPartClass.allCases where partClass != .backdrop && !classes.contains(partClass) {
            if isFloor(partClass) { continue }
            out.append(masks.layers[partClass.rawValue])
        }
        return out
    }

    /// The measured cells of `classes`: their union without the layers that can lie in front (floors eroded by 1 px).
    /// Floors are measured per chamber: a chamber floor counts only where no higher floor covers it (a nested chamber
    /// stands on its parent's floor, so the parent's coverage, which contains it, lies behind and never hides it),
    /// then every non-floor layer is removed.
    static func measured(_ masks: VaultMasks, _ classes: Set<VaultPartClass>) -> ProjectedCoverage {
        var floorsOnly: Bool = true
        var union: [ProjectedCoverage] = []
        for partClass in VaultPartClass.allCases where classes.contains(partClass) {
            union.append(masks.layers[partClass.rawValue])
            if !isFloor(partClass) { floorsOnly = false }
        }
        guard floorsOnly else {
            let layer: ProjectedCoverage = ProjectedCoverage.union(union, size: masks.parts.size)
            return without(layer, occluders(masks, of: classes), erode: 0)
        }
        var visible: [ProjectedCoverage] = []
        for piece in masks.floors where classes.contains(piece.partClass) {
            var higher: [ProjectedCoverage] = []
            for other in masks.floors where other.top > piece.top + floorGap {
                higher.append(other.mask)
            }
            visible.append(without(piece.mask, higher, erode: 0))
        }
        let layer: ProjectedCoverage = ProjectedCoverage.union(visible, size: masks.parts.size)
        return without(layer, occluders(masks, of: classes), erode: 1)
    }

    /// The masks of `coded` (the coded parts of `snapshot`) at `size` × `size` with the states `states`.
    static func masks(_ snapshot: VaultSceneSnapshot, coded: [VaultScenePart], states: VaultStateUniforms,
                      size: Int) -> VaultMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        let classCount: Int = VaultPartClass.allCases.count
        var classMeshes: [[Mesh]] = [[Mesh]](repeating: [], count: classCount)
        var all: [Mesh] = []
        var floors: [FloorPiece] = []
        for part in coded {
            all.append(part.mesh)
            if part.kind == .clashes {
                classMeshes[VaultPartClass.warn.rawValue].append(part.mesh)
                continue
            }
            let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: VaultPartCodes.scale)
            for code in byCode.keys.sorted() {
                let triangles: [Int] = byCode[code] ?? []
                let piece: Mesh = part.mesh.subMesh(triangles: triangles)
                let partClass: VaultPartClass = VaultShading.partClass(kind: part.kind, code: code, states: states,
                                                                       gate: part.index)
                classMeshes[partClass.rawValue].append(piece)
                if part.kind == .vault {
                    floors.append(FloorPiece(partClass: partClass, top: highest(part.mesh, triangles: triangles),
                                             mask: ProjectedCoverage.mask([piece], viewProjection: matrix,
                                                                          size: size)))
                }
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in classMeshes {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        var glow: [Mesh] = []
        for partClass in [VaultPartClass.beaconHeld, VaultPartClass.starHeld, VaultPartClass.tube] {
            glow.append(contentsOf: classMeshes[partClass.rawValue])
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: matrix, size: size)
        return VaultMasks(layers: layers, glowSource: ProjectedCoverage.mask(glow, viewProjection: matrix, size: size),
                          parts: parts, background: parts.background(margin: 1), floors: floors)
    }

    /// The states of `entry` at `snapshot`, checked against its records: the solved flag is the judgement's, the
    /// counts are the records', the palette and variety the entry's.
    static func checkedStates(_ entry: VaultCurriculumEntry, snapshot: VaultSceneSnapshot) -> VaultStateUniforms {
        let id: String = entry.level.id
        let states: VaultStateUniforms = VaultStateUniforms(snapshot: snapshot, level: entry.level,
                                                            palette: palette(entry), variety: variety(entry))
        XCTAssertEqual(states.solved, snapshot.judgement == "solved", "\(id): the solved flag is the judgement's")
        XCTAssertEqual(states.roomCount, snapshot.chambers.count, "\(id): one room per chamber")
        XCTAssertEqual(states.tubeCount, snapshot.lights.count, "\(id): one tube per lit inner chamber")
        XCTAssertEqual(states.targetCount, snapshot.targets.count, "\(id): one target per targeted chamber")
        XCTAssertEqual(states.palette, palette(entry), "\(id): the palette is the entry's")
        XCTAssertEqual(states.variety, variety(entry), "\(id): the variety is the entry's")
        return states
    }

    /// Draws `entry` at `setting` (its stored target when nil, then checked solved with every target holding), beat 0
    /// and `tier`: the lit drawing without glow, the steady drawing and the final render, all on one host at `size` ×
    /// `size`, then the masks.
    static func measure(_ entry: VaultCurriculumEntry, tier: Int, size: Int = ColorVaultsLitStillTests.size,
                        setting chosen: VaultSetting? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = tier == 0 ? id : "\(id)-t\(tier)"
        let setting: VaultSetting = chosen ?? entry.target
        let snapshot: VaultSceneSnapshot = try scene(entry, setting: setting, tier: tier)
        let parts: [VaultScenePart] = coded(snapshot, level: entry.level)
        let states: VaultStateUniforms = checkedStates(entry, snapshot: snapshot)
        if chosen == nil {
            XCTAssertTrue(states.solved, "\(id): the vault is solved at its stored target")
            for record in snapshot.targets {
                XCTAssertTrue(record.holds, "\(id): target of chamber \(record.chamber) holds at the stored target")
            }
        }

        let plain: ColorVaultsLitDrawing = try drawing(entry, setting: setting, look: try look(tier))
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let plainImage: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(plain.fallbackReason, "\(label): \(plain.fallbackReason ?? "")")
        XCTAssertNil(plain.codeReason, "\(label): \(plain.codeReason ?? "")")
        XCTAssertNil(plain.sceneReason, "\(label): \(plain.sceneReason ?? "")")

        let held: ColorVaultsLitDrawing = try drawing(entry, setting: setting, look: try steadyLook(tier))
        held.setBeat(0)
        host.replaceScene(held)
        let steadyImage: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(held.fallbackReason, "\(label): the steady drawing draws lit")

        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try finalScene(entry, setting: setting,
                                                                                          tier: tier)
        host.replaceScene(final.scene)
        let glowingImage: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(final.scene.lastError, "\(label): \(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(label): the final render draws lit")
        XCTAssertNil(final.drawing.codeReason, "\(label): every part is coded")
        XCTAssertEqual(final.scene.bypassEffects, tier == 3, "\(label): the glow runs exactly when the tier has one")
        finish(host, label)

        return LitMeasure(id: id, label: label, tier: tier, entry: entry, snapshot: snapshot, coded: parts,
                          states: states, masks: masks(snapshot, coded: parts, states: states, size: size),
                          plain: plainImage, steady: steadyImage, glowing: glowingImage)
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

    /// The largest linear luminance of `frame` over the set cells of `mask` (0 for an empty mask).
    static func maxLuminance(_ frame: StillImage, _ mask: ProjectedCoverage) -> Double {
        var worst: Double = 0
        for p in 0..<mask.cells.count where mask.cells[p] { worst = max(worst, luminance(frame.rgba, p * 4)) }
        return worst
    }

    /// SC-002's order on the steady frame (before the glow pass): held targets and tubes each above lit floors, lit
    /// floors above dark floors, every measured class above the backdrop; a class with fewer than `leastPixels`
    /// measured pixels is printed as skipped and not compared. Held targets, tubes, lit floors and the backdrop must
    /// be present at a stored target.
    static func checkOrder(_ m: LitMeasure) {
        let rows: [(name: String, classes: Set<VaultPartClass>)] = [
            (name: "held", classes: [.beaconHeld, .starHeld]), (name: "tube", classes: [.tube]),
            (name: "floorLit", classes: [.floorLit]), (name: "floorDark", classes: [.floorDark]),
        ]
        var means: [String: Double] = [:]
        for row in rows {
            let reading: (mean: Double, pixels: Int) = meanLuminance(m.steady, measured(m.masks, row.classes))
            guard reading.pixels >= leastPixels else {
                print("PROBE lit-order \(m.label) \(row.name) skipped \(reading.pixels)")
                continue
            }
            means[row.name] = reading.mean
            print("PROBE lit-order \(m.label) \(row.name) \(String(format: "%.5f", reading.mean)) \(reading.pixels)")
        }
        let backdrop: (mean: Double, pixels: Int) = meanLuminance(m.steady, m.masks.background)
        print("PROBE lit-order \(m.label) backdrop \(String(format: "%.5f", backdrop.mean)) \(backdrop.pixels)")
        if m.snapshot.judgement == "solved" {
            XCTAssertNotNil(means["held"], "\(m.label): no measured held target")
            XCTAssertNotNil(means["tube"], "\(m.label): no measured tube")
        }
        XCTAssertNotNil(means["floorLit"], "\(m.label): no measured lit floor")
        XCTAssertGreaterThan(backdrop.pixels, 0, "\(m.label): no backdrop pixel")
        let pairs: [(String, String)] = [("held", "floorLit"), ("tube", "floorLit"), ("floorLit", "floorDark")]
        for (brighter, darker) in pairs {
            guard let high = means[brighter], let low = means[darker] else { continue }
            XCTAssertGreaterThan(high, low, "\(m.label): \(brighter) \(high) ≤ \(darker) \(low)")
        }
        for (name, mean) in means.sorted(by: { $0.key < $1.key }) where backdrop.pixels > 0 {
            XCTAssertGreaterThan(mean, backdrop.mean, "\(m.label): \(name) \(mean) ≤ backdrop \(backdrop.mean)")
        }
    }

    /// SC-005: the band gain of `withGlow` (the measure's final render when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the glow sources' silhouettes), and the far backdrop's mean
    /// luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowingFrame: StillImage = withGlow ?? m.glowing
        let plainFrame: StillImage = m.plain
        let glowing: (Int) -> Double = { (p: Int) -> Double in Self.luminance(glowingFrame.rgba, p * 4) }
        let unlit: (Int) -> Double = { (p: Int) -> Double in Self.luminance(plainFrame.rgba, p * 4) }
        let band: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.glowSource, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        let far: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        return (band.gain, band.band, far.far, far.farCount)
    }

    /// The part keys ("<kind> <index>") of two coded part lists of one level whose meshes differ; nil if the lists
    /// disagree in kinds or indices.
    static func changedParts(_ before: [VaultScenePart], _ after: [VaultScenePart]) -> [String]? {
        guard before.count == after.count else { return nil }
        var changed: [String] = []
        for i in 0..<before.count {
            let old: VaultScenePart = before[i]
            let new: VaultScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append("\(new.kind.rawValue) \(new.index)") }
        }
        return changed
    }

    /// The renderers the drawing keeps for `snapshot`: one per part and the backdrop quad.
    static func drawnParts(_ snapshot: VaultSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct programs drawn for `snapshot` (one per part kind present, and the backdrop's own).
    static func classCount(_ snapshot: VaultSceneSnapshot) -> Int {
        var programs: Set<Int> = [VaultProgram.backdrop.rawValue]
        for part in snapshot.parts { programs.insert(VaultProgram(kind: part.kind).rawValue) }
        return programs.count
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it (the shared
    /// `LitPartDrawing.expectedBuilds`). Returns whether the retire bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: ColorVaultsLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<VaultLitKey>.expectedBuilds(
            builds: builds, programs: programs, retired: retired, changed: changed, parts: parts, classes: classes)
        if expected.bounded {
            XCTAssertEqual(drawing.partBuilds, expected.partBuilds,
                           "\(label): the \(changed) changed parts, then all \(parts) parts once after the bound")
            XCTAssertEqual(drawing.retiredCount, 0, "\(label): the bound released every retired renderer")
            XCTAssertEqual(drawing.programBuilds, expected.programBuilds,
                           "\(label): the retire bound rebuilds each class's program once")
        } else {
            XCTAssertEqual(drawing.partBuilds, expected.partBuilds, "\(label): only the \(changed) changed parts")
            XCTAssertEqual(drawing.programBuilds, expected.programBuilds, "\(label): no program is recompiled")
        }
        return expected.bounded
    }

    /// `mesh` without its last vertex and without every triangle that uses it (the doctored part of the code test).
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

    /// The glow's soft start of the tier-0 look (a failure and 0 when tier 0 has no glow).
    static func softStart() throws -> Double {
        guard let glow = try look(0).glow else {
            XCTFail("tier 0 has a glow")
            return 0
        }
        return glow.softStart
    }

    // MARK: - T-R03G1605-028 glow band and dark backdrop (SC-005)

    func testGlowBandAndDarkBackdrop() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        for id in Self.stillIDs {
            let entry: VaultCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            print("PROBE glow-band \(id) \(String(format: "%.5f", stats.gain))")
            print("PROBE glow-backdrop \(id) \(String(format: "%.5f", stats.far)) \(stats.farCount)")
            XCTAssertGreaterThan(stats.band, 0, "\(id): the band holds no pixel")
            XCTAssertGreaterThanOrEqual(stats.gain, Self.bandGain, "\(id): band gain \(stats.gain)")
            XCTAssertGreaterThan(stats.farCount, 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            XCTAssertLessThan(stats.far, Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G1605-028 flashes (SC-006, research D7)

    func testBeatDoesNotFlash() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: VaultLook = try Self.look(0)
        XCTAssertEqual(look.beatPeriod, Self.flashBeats, "the flash test draws one beat period")
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Self.finalScene(entry,
                                                                                               setting: entry.target,
                                                                                               tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let perSide: Int = Self.flashSize / Self.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        for beat in 0..<Self.flashBeats {
            final.drawing.setBeat(beat)
            let image: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                             time: Double(beat) / 60)
            let means: [Double] = FlashCounter.regionMeans(rgba: image.rgba, width: image.width,
                                                           height: image.height, region: Self.regionSize)
            for region in 0..<min(means.count, series.count) { series[region].append(means[region]) }
        }
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        Self.finish(host, "flashes")
        var worst: Int = 0
        var worstRegion: Int = 0
        for (region, values) in series.enumerated() {
            XCTAssertEqual(values.count, Self.flashBeats, "region \(region): \(values.count) samples")
            let flashes: Int = FlashCounter.mostInWindow(values, window: Self.flashWindow, swing: Self.flashSwing,
                                                         darker: Self.flashDarker)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE flash \(worst)")
        XCTAssertLessThanOrEqual(worst, Self.flashLimit, "region \(worstRegion) flashes \(worst) times in one window")
    }

    // MARK: - T-R03G1605-028 Reduce Flashing

    func testReduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0)
        let reduced: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Self.finalScene(
            entry, setting: entry.target, tier: 0, reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced.scene)
        let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        XCTAssertNil(reduced.scene.lastError, "\(String(describing: reduced.scene.lastError))")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertNil(reduced.drawing.fallbackReason, "\(reduced.drawing.fallbackReason ?? "")")
        let order: [String] = reduced.scene.renderer?.lastOrder ?? []
        XCTAssertTrue(order.contains(GlowSetting.flashLimitPassID), "the glow graph's limiter runs: \(order)")
        XCTAssertFalse(order.contains(EffectScene.flashLimitPassID), "the limiter runs once: \(order)")
        Self.finish(host, "reduce-flashing")
        let base: Double = Self.glowStatistics(full).gain
        let gain: Double = Self.glowStatistics(full, withGlow: image).gain
        let ratio: Double = base > 0 ? gain / base : 0
        print("PROBE reduce-flashing \(full.id) \(String(format: "%.3f", ratio))")
        XCTAssertGreaterThanOrEqual(ratio, Self.reducedLow, "band gain ratio \(ratio) with Reduce Flashing")
        XCTAssertLessThanOrEqual(ratio, Self.reducedHigh, "band gain ratio \(ratio) with Reduce Flashing")
    }

    // MARK: - T-R03G1605-028 Reduce Motion holds the beat

    func testReduceMotionHoldsTheBeat() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Self.finalScene(entry,
                                                                                               setting: entry.target,
                                                                                               tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let edge: Int = Self.flashSize
        let later: Double = Double(Self.heldFrame) / 60
        final.drawing.setReduceMotion(true)
        final.drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        final.drawing.setBeat(Self.heldFrame)
        let held: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        final.drawing.setReduceMotion(false)
        final.drawing.setBeat(Self.heldFrame)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        Self.finish(host, "reduce-motion")
        print("PROBE reduce-motion \(entry.level.id) \(first == held) \(first != moving)")
        XCTAssertEqual(first, held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        XCTAssertNotEqual(first, moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G1605-031 stills (SC-002, SC-008)

    func testLitStillsShowTheLook() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        for id in Self.stillIDs {
            let entry: VaultCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            XCTAssertEqual(m.glowing.width, Self.size, "\(id)")
            XCTAssertEqual(m.glowing.height, Self.size, "\(id)")
            Self.checkOrder(m)
            let hex: String = try StillProbe.record(m.glowing, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
        }
    }

    // MARK: - T-R03G1605-031 start checks (US3, SC-004)

    func testStartChecksAreDrawn() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let softStart: Double = try Self.softStart()
        let checks: [(id: String, size: Int, classes: [VaultPartClass])] = [
            (id: "cv-001", size: Self.startSize, classes: [.beaconDim, .warn]),
            (id: "cv-081", size: Self.pointerStartSize, classes: [.warn, .floorDark, .pointerClosed]),
        ]
        for check in checks {
            let entry: VaultCurriculumEntry = try Self.entry(check.id, in: curriculum)
            let start: VaultSetting = entry.level.startSetting
            let m: LitMeasure = try Self.measure(entry, tier: 0, size: check.size, setting: start)
            XCTAssertFalse(m.states.solved, "\(check.id): the start setting is not solved")
            for partClass in check.classes {
                XCTAssertGreaterThan(m.masks.layers[partClass.rawValue].count, 0,
                                     "\(check.id): the start setting shows \(partClass)")
                let cells: ProjectedCoverage = Self.measured(m.masks, [partClass])
                let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.plain, cells)
                guard reading.pixels >= Self.leastPixels else {
                    print("PROBE lit-start \(check.id) \(partClass) skipped \(reading.pixels)")
                    XCTFail("\(check.id): \(partClass) has \(reading.pixels) measured pixels")
                    continue
                }
                print("PROBE lit-start \(check.id) \(partClass) \(String(format: "%.5f", reading.mean)) "
                      + "\(reading.pixels)")
                let cap: Double = Self.isFloor(partClass) || partClass == .pointerClosed ? Self.metalCap : Self.lampCap
                XCTAssertLessThanOrEqual(Self.encoded(reading.mean), Self.encoded(cap) + 1.0 / 255,
                                         "\(check.id): \(partClass) luminance \(reading.mean) above its cap \(cap)")
                XCTAssertLessThan(reading.mean, softStart, "\(check.id): \(partClass) not below the soft start")
                if partClass == .warn {
                    let colour: (mean: SIMD3<Double>, pixels: Int) = cells.meanColour(rgba: m.plain.rgba,
                                                                                      decode: Self.decodeTable)
                    XCTAssertTrue(colour.mean.x > colour.mean.y && colour.mean.x > colour.mean.z,
                                  "\(check.id): the warning is not red: \(colour.mean)")
                }
            }
        }
    }

    // MARK: - T-R03G1605-031 replay proof (spec §Replay, checklist F17)

    func testReplayReachesTheStoredStills() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        for id in Self.stillIDs {
            let entry: VaultCurriculumEntry = try Self.entry(id, in: curriculum)
            let witness: VaultWitness = VaultWitness(target: entry.target, moves: entry.turns, changedEntries: 0,
                                                     solutionCount: entry.solutionCount, work: entry.work,
                                                     contrast: entry.contrast, certificate: nil,
                                                     contradictsFlag: false)
            var play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
            for action in ColorVaultsReplay.actions(for: witness, in: entry.level) {
                if case .failure(let rejected) = play.apply(action) {
                    XCTFail("\(id): \(action) refused: \(rejected.reason)")
                }
            }
            XCTAssertEqual(play.setting, entry.target, "\(id): the replayed turns reach the stored target")
            XCTAssertEqual(play.outcome, .solved, "\(id): the replay ends solved")
            let stored: String = try StillProbe.record(try Self.finalStill(entry, setting: entry.target), id: id,
                                                       folder: nil)
            let replayed: String = try StillProbe.record(try Self.finalStill(entry, setting: play.setting), id: id,
                                                         folder: nil)
            print("PROBE replay-still \(id) sha256=\(replayed)")
            XCTAssertEqual(replayed, stored, "\(id): the replayed still has the stored-target still's digest")
        }
    }

    // MARK: - T-R03G1605-031 tiers (US5)

    func testTiersKeepTheOrder() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier)
            Self.checkOrder(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            print("PROBE glow-band \(m.label) \(String(format: "%.5f", stats.gain))")
            XCTAssertGreaterThan(stats.band, 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                XCTAssertLessThan(abs(stats.gain), Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    func testTierStepsRecodeOnlyChangedDetail() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: ColorVaultsLevel = entry.level
        var snapshot: VaultSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
        var coded: [VaultScenePart] = Self.coded(snapshot, level: level)
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Self.finalScene(entry,
                                                                                               setting: entry.target,
                                                                                               tier: 0)
        let drawing: ColorVaultsLitDrawing = final.drawing
        let host: RenderHost = try RenderHost(scene: final.scene)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        XCTAssertEqual(drawing.partBuilds, Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in Self.tierSteps {
            let next: VaultSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: tier)
            let nextCoded: [VaultScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                XCTFail("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            ColorVaultsLitDrawing.apply(try Self.look(tier), reduceFlashing: false, to: final.scene)
            _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            let bounded: Bool = Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired,
                                                    changed: changed.count, parts: Self.drawnParts(next),
                                                    classes: Self.classCount(next), label: "tier \(tier)")
            if bounded { releases += 1 }
            XCTAssertNil(final.scene.lastError, "tier \(tier): \(String(describing: final.scene.lastError))")
            XCTAssertNil(drawing.fallbackReason, "tier \(tier): \(drawing.fallbackReason ?? "")")
            XCTAssertEqual(final.scene.bypassEffects, tier == 3, "tier \(tier): the glow runs exactly with a glow")
            print("PROBE lit-tier-steps \(level.id) tier=\(tier) changed=\(changed.count) builds=\(drawing.partBuilds) "
                  + "programs=\(drawing.programBuilds)")
            snapshot = next
            coded = nextCoded
        }
        print("PROBE lit-tier-steps \(level.id) parts=\(snapshot.parts.count) bounded-releases=\(releases)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G1605-031 play, fallback, codes, lifecycle

    func testDrawingLeavesThePlayUntouched() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry("cv-041", in: curriculum)
        let play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
        let before: String = play.fingerprint
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Self.finalScene(entry,
                                                                                               setting: play.setting,
                                                                                               tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        for frame in 0..<Self.playFrames {
            final.drawing.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        XCTAssertNil(final.drawing.fallbackReason, "the lit drawing drew")
        Self.finish(host, "play")
        print("PROBE lit-play \(entry.level.id) \(play.fingerprint == before)")
        XCTAssertEqual(play.fingerprint, before, "the play fingerprint is unchanged after \(Self.playFrames) frames")
        XCTAssertEqual(ColorVaultsPlay(level: entry.level).fingerprint, before, "a fresh play is unchanged")
    }

    func testFallbackDrawsTheFlatScene() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.codeID, in: curriculum)
        let snapshot: VaultSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
        XCTAssertGreaterThan(snapshot.parts.count, 2, "the build failure needs more than two parts")
        let setupFailure: ColorVaultsLitDrawing = try Self.drawing(entry, setting: entry.target, look: try Self.look(0))
        setupFailure.failSetupForTesting = true
        let buildFailure: ColorVaultsLitDrawing = try Self.drawing(entry, setting: entry.target, look: try Self.look(0))
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, ColorVaultsLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            let count: Int = StillProbe.litPixels(image)
            print("PROBE lit-fallback \(entry.level.id) \(name) \(count) \(drawing.fallbackReason ?? "nil")")
            XCTAssertNotNil(drawing.fallbackReason, "\(name): a forced failure reports a reason")
            XCTAssertNil(host.lastError, "\(name): the host keeps presenting")
            XCTAssertGreaterThan(count, 0, "\(name): the flat fallback draws the scene, not an empty frame")
            Self.finish(host, "fallback \(name)")
        }
    }

    func testLostVertexSetsTheCodeReason() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry(Self.codeID, in: curriculum)
        let base: VaultSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
        var parts: [VaultScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .lights {
            replaced = i
            break
        }
        guard let slot = replaced else {
            XCTFail("\(Self.codeID) needs a lights part")
            return
        }
        let lights: VaultScenePart = parts[slot]
        let doctoredMesh: Mesh = Self.withoutLastVertex(lights.mesh)
        XCTAssertEqual(doctoredMesh.positions.count, lights.mesh.positions.count - 1, "one vertex is removed")
        parts[slot] = VaultScenePart(kind: .lights, index: lights.index, role: lights.role, mesh: doctoredMesh,
                                     records: lights.records)
        let doctored: VaultSceneSnapshot = VaultSceneSnapshot(
            levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
            detailTier: base.detailTier, parts: parts, chambers: base.chambers, gates: base.gates,
            lights: base.lights, targets: base.targets, clashes: base.clashes, judgement: base.judgement,
            vertexCount: base.vertexCount - 1, drawCalls: base.drawCalls, boundsCentre: base.boundsCentre,
            boundsRadius: base.boundsRadius)
        let cpu: (parts: [VaultScenePart], reason: String?) = VaultPartCodes.codedParts(doctored, level: entry.level)
        let cpuReason: String = cpu.reason ?? ""
        XCTAssertTrue(cpuReason.contains(VaultPartKind.lights.rawValue),
                      "the doctored lights are refused: \(cpuReason)")
        XCTAssertEqual(cpu.parts.count, base.parts.count, "every part is still drawn")

        let drawing: ColorVaultsLitDrawing = try Self.drawing(entry, setting: entry.target, look: try Self.look(0))
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let count: Int = StillProbe.litPixels(image)
        let matrix: Mat4 = Self.viewProjection(doctored)
        var others: [Mesh] = []
        for (i, part) in parts.enumerated() where i != slot && part.kind != .vault { others.append(part.mesh) }
        let lightsCells: ProjectedCoverage = Self.without(
            ProjectedCoverage.mask([doctoredMesh], viewProjection: matrix, size: Self.size),
            [ProjectedCoverage.mask(others, viewProjection: matrix, size: Self.size)], erode: 1)
        let brightest: Double = Self.maxLuminance(image, lightsCells)
        print("PROBE lit-code \(entry.level.id) lights \(count) \(lightsCells.count) "
              + "\(String(format: "%.5f", brightest)) \(drawing.codeReason ?? "nil")")
        XCTAssertNotNil(drawing.codeReason, "the uncoded lights part is recorded")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "the host keeps presenting")
        XCTAssertGreaterThan(count, 0, "the rest is still drawn lit")
        XCTAssertGreaterThan(lightsCells.count, 0, "the uncoded lights part has measured pixels")
        XCTAssertLessThanOrEqual(Self.encoded(brightest), Self.encoded(Self.lampCap) + 1.0 / 255,
                                 "the uncoded lights part reaches luminance \(brightest)")
        Self.finish(host, "code")
    }

    func testLifecycleRedrawsTheFirstFrame() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try Self.entry("cv-001", in: curriculum)
        let final: (scene: EffectScene, drawing: ColorVaultsLitDrawing) = try Self.finalScene(entry,
                                                                                               setting: entry.target,
                                                                                               tier: 0)
        let drawing: ColorVaultsLitDrawing = final.drawing
        let host: RenderHost = try RenderHost(scene: final.scene)
        let size: Int = Self.size
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertGreaterThan(StillProbe.litPixels(first), 0, "the first frame shows the scene")
        XCTAssertGreaterThan(drawing.gpuParts, 0, "the first frame builds the parts")

        drawing.releaseGPU()
        XCTAssertEqual(drawing.gpuParts, 0, "releaseGPU holds no part")
        let afterRelease: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(afterRelease, first, "the frame after releaseGPU")

        let generation: Int = host.generation
        host.recreateContext()
        XCTAssertNotEqual(host.generation, generation, "a new context generation")
        let afterRecreate: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(afterRecreate, first, "the frame on the new context")

        let small: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: 0)
        XCTAssertTrue(small.width == Self.flashSize && small.height == Self.flashSize, "the resized frame")
        let afterResize: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(afterResize, first, "the frame after a resize to 128 px and back")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        XCTAssertEqual(drawing.gpuParts, 0, "the memory warning releases every part")
        let afterWarning: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertEqual(afterWarning, first, "the frame after the memory warning")

        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-lifecycle \(afterRelease == first) \(afterRecreate == first) \(afterResize == first) "
              + "\(afterWarning == first)")
        Self.finish(host, "lifecycle")
    }
}
#endif
