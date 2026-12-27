// PhotonOrchardLitStillTests — feature R03-G17-05 T-R03G1705-024, 028, 031, 035 (agent E) (US1 AC1; US2 AC4; US3; US4;
// US5 AC3; FR-R03G1705-010 … 012; SC-R03G1705-002, 004 … 008; spec §Replay; plan §Simulator matrix; research D6 … D8,
// D15; contracts/look.md, contracts/translucent.md). Real GL frames of the lit orchards.
//
// A level is measured with three draws on one host at one size: (1) `PhotonOrchardLitDrawing` alone (no glow), (2) the
// same drawing with the pulse and rhythm amplitudes 0 (`steadyLook`: the beam's gain is 1 everywhere at every beat) and
// (3) the final render, the drawing inside `PhotonOrchardLitDrawing.effectScene(...)`, all at beat 0 with the entry's
// palette and variety. The masks are the shared `ProjectedCoverage` of the drawn copies (`OrchardPartCodes.coded`) of
// the compiled snapshot under the authored camera at aspect 1 (rows top down, like `StillImage`). Class masks come from
// code-split sub-meshes (`Mesh.subMesh(triangles:)`, the triangles whose three vertices share one code), each code's
// class given by the twin's `OrchardShading.partClass`. A coverage has no depth, so a class is measured where no other
// class but the ground covers it (the slab lies under every part), the ground where no class covers it, eroded by 1 px;
// the backdrop is every pixel farther than 1 px from every part.
//   - elbowsShowThroughTheGlass (T-024; US2 AC4): the five target frames of the steady drawing with and without the
//     beam class (`drawOrderForTesting`). The elbow mask is the coverage of the beam parts' elbow triangles minus every
//     opaque class but the ground and the beams; a pixel is clear when it is at least twice as luminous with the beam
//     and differs by at least 0.10 in OKLab; at least 90 % are clear (`PROBE elbow-visible <id> <pixels> <clear>
//     <minimum ratio>`; model 87, 126, 61, 131 and 89 pixels, all clear).
//   - litStillsShowTheLook (T-028, T-035; SC-002, SC-008): po-001, po-021, po-041, po-061 and po-081 at tier 0, stored
//     targets, beat 0, 256 × 256 px. On the steady frame ripe crystals, crowns and beams are each above entered prism
//     bodies, those above the ground and the foliage, every class but the ground above the backdrop (`PROBE lit-order
//     <id> <class> <mean> <pixels>` or `skipped`); ripe crystals, crowns, beams, entered bodies and the ground must
//     hold 4 px. The final render prints `PROBE lit-still <id> <runtime> sha256=<hex>` and is written as <id>.png only
//     when `VC_WRITE_STILLS` names a folder; otherwise the five digests are compared with the committed
//     docs/apps/photon-orchard/stills-lit/ios<major>/SHA256SUMS (`PROBE lit-still-sums equal`, or `absent`, which
//     claims nothing).
//   - startChecksAreDrawn (T-028; US3; SC-004): the start settings of po-047 (a bruised and a dark fruit, a broken
//     crown, a lost beam, a pinned prism no beam enters) and po-025 (a beam that turns back without a drawn bend, a
//     dark fruit, pinned prisms) at 1,024 × 1,024 px without glow: warn, crystalDark, prismDark, pointerPinned and the
//     lost beams' capped ends at or below their caps (`PROBE lit-start <id> <class> <mean> <pixels>`), never stored.
//   - refusedPartsStayDark (T-028): `useSnapshotForTesting` with a part that lost its last vertex: the fruits, the
//     flares, one prism and one beam (its knots), each alone. `codeReason` names it, `fallbackReason` stays nil, its
//     pixels stay at or below linear luminance 0.25 (`PROBE lit-code <id> <part> <pixels> <maximum>`), and every other
//     prism keeps its pointer.
//   - glowBandAndDarkBackdrop (T-031; SC-005): the 4-px band outside the ripe crystals', crowns' and beams' silhouettes
//     gains at least 0.02 from (1) to (3) (`PROBE glow-band <id> <gain>`); backdrop farther than 16 px from every part
//     stays below 0.05 (`PROBE glow-backdrop <id> <luminance> <pixels>`).
//   - beatDoesNotFlash (T-031; SC-006): one beat period (240 frames) of po-081 at 128 × 128 px: at most 3 flashes per
//     8 × 8 region in any 60-frame window (`PROBE flash <max>`).
//   - reduceFlashingHalvesTheGlowAndLimits, reduceMotionHoldsTheBeat (T-031): 0.3 … 0.7 of the band gain with the glow
//     graph's limiter once in the pass order; frames 0 and 137 byte-equal under Reduce Motion only.
//   - replayReachesTheStoredStills (T-035; spec §Replay): each still level's stored turns through
//     `PhotonOrchardReplay.actions(for:in:)` on a fresh play reach the stored target, solved, and the final render
//     drawn there has the stored-target still's PNG digest (`PROBE replay-still <id> sha256=<hex>`).
//   - tiersKeepTheOrder (T-035): po-081 at tiers 0 … 3 keeps the order; tier 3's band changes by less than 0.005.
//   - tierStepsRecodeOnlyChangedDetail, turnRecodesOnlyWhatChanged (T-035): a tier step codes each changed part once
//     and recompiles nothing; a turn codes only the turned prism, the flares and the changed beams, and every other
//     part keeps its renderer.
//   - refusedUpdatesKeepThePicture (T-034, T-035): a refused setting and a snapshot of another level set `sceneReason`
//     and keep the picture; the bodies are handed far to near.
//   - drawingLeavesThePlayUntouched (T-035; FR-012): `PhotonOrchardPlay.fingerprint` is unchanged after 10 lit frames
//     on the five levels at their targets and on both start checks.
//   - fallbackDrawsTheFlatScene, lifecycleRedrawsTheFirstFrame (T-035): a forced program failure and a build failure
//     each set `fallbackReason` and draw the flat drawing; `releaseGPU()`, a new context, a resize and back and the
//     memory warning each redraw the first frame byte for byte.
// Every host is destroyed with no leaked GPU object. No wall-clock assert, no clock, no random source. Explicit types,
// plain loops.
#if os(iOS)
import Foundation
import PhotonOrchardCore
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import XCTest
@testable import PhotonOrchardExperience
@testable import PhotonOrchardScene

@MainActor
final class PhotonOrchardLitStillTests: XCTestCase {
    /// The stored still edge in pixels (research D8).
    static let size: Int = 256
    /// The edge of the start-check frames in pixels (a pinned pointer projects to a few pixels at 256).
    static let startSize: Int = 1024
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
    /// The beat period of the flash test (one period, 240 frames).
    static let flashBeats: Int = 240
    /// The levels drawn as stills, one per band (research D8).
    static let stillIDs: [String] = ["po-001", "po-021", "po-041", "po-061", "po-081"]
    /// The levels whose start settings show the classes a target never shows (clarify Q5).
    static let startIDs: [String] = ["po-047", "po-025"]
    /// The level drawn at every tier, for flashes, Reduce Flashing and Reduce Motion.
    static let largestID: String = "po-081"
    /// The level of the refused parts and the fallback (one beam, three bends, one ripe fruit).
    static let codeID: String = "po-021"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// The least band gain from the glow at tiers with glow, and the largest band change without one.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The band width outside the glow sources' silhouettes and the distance of the far backdrop, pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16
    /// The largest mean luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// A class with fewer measured pixels is skipped (a required one fails).
    static let leastPixels: Int = 4
    /// The Reduce Flashing band gain ratio bounds.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The elbow bounds of US2 AC4: luminance ratio, OKLab distance and the clear share of the mask.
    static let elbowRatio: Double = 2
    static let elbowDistance: Double = 0.10
    static let elbowShare: Double = 0.9
    /// The lit frames of the play test.
    static let playFrames: Int = 10
    /// The tier steps of the recode test.
    static let tierSteps: [Int] = [2, 3, 0]
    /// The classes every target still must show (SC-002).
    static let requiredClasses: [OrchardPartClass] = [.crystalRipe, .crownBlaze, .beam, .prismLit, .ground]

    /// The projected coverage of one scene at one size (see the file header).
    struct OrchardMasks {
        /// One layer per `OrchardPartClass` raw value (the backdrop slot stays empty).
        let layers: [ProjectedCoverage]
        /// The glow's sources: ripe crystals, crowns and beams.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The draws of one level and tier at its stored target, with its masks.
    struct LitMeasure {
        let id: String
        let label: String
        let snapshot: PhotonSceneSnapshot
        let masks: OrchardMasks
        /// (1) the lit drawing without glow.
        let plain: StillImage
        /// (2) the lit drawing with pulse and rhythm amplitudes 0, without glow.
        let steady: StillImage
        /// (3) the final render: the effect scene with the tier's glow.
        let glowing: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: PhotonOrchardCurriculum) throws -> PhotonCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        XCTFail("no curriculum entry \(id)")
        throw MissingPhotonLevel(id: id)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> OrchardLook {
        try OrchardLookTable.standard.look(tier: tier)
    }

    /// The look of `tier` with the pulse and rhythm amplitudes 0 (SC-002 compares classes at beam gain 1).
    static func steadyLook(_ tier: Int) throws -> OrchardLook {
        let l: OrchardLook = try look(tier)
        return try OrchardLook(tier: l.tier, light: l.light, lanternTint: l.lanternTint, prismTint: l.prismTint,
                               prismAlpha: l.prismAlpha, warnTint: l.warnTint, fruitCore: l.fruitCore,
                               crownCore: l.crownCore, beamCore: l.beamCore, pointerCore: l.pointerCore,
                               badgeCore: l.badgeCore, tailLevel: l.tailLevel, filmMin: l.filmMin, filmMax: l.filmMax,
                               filmIndex: l.filmIndex, filmShare: l.filmShare, pulseLength: l.pulseLength,
                               pulseAmplitude: 0, rhythmAmplitude: 0, beatPeriod: l.beatPeriod,
                               backdrops: l.backdrops, glow: l.glow)
    }

    /// The compiled scene of `entry` at `setting` and `tier`.
    static func scene(_ entry: PhotonCurriculumEntry, setting: PhotonSetting, tier: Int) throws -> PhotonSceneSnapshot {
        try PhotonOrchardSceneCompiler.compile(entry.level, setting: setting, tier: tier)
    }

    /// The states of `snapshot` of `entry` with the entry's palette and variety.
    static func states(_ entry: PhotonCurriculumEntry, _ snapshot: PhotonSceneSnapshot) -> OrchardStateUniforms {
        OrchardStateUniforms(snapshot: snapshot, level: entry.level, palette: OrchardPalette(name: entry.palette),
                             variety: OrchardVariety(entry: entry))
    }

    /// The lit drawing of `entry` at `setting` with `look`, the entry's palette and variety, at beat 0.
    static func drawing(_ entry: PhotonCurriculumEntry, setting: PhotonSetting,
                        look: OrchardLook) throws -> PhotonOrchardLitDrawing {
        let made: PhotonOrchardLitDrawing = try PhotonOrchardLitDrawing(
            level: entry.level, setting: setting, look: look, palette: OrchardPalette(name: entry.palette),
            variety: OrchardVariety(entry: entry))
        made.setBeat(0)
        return made
    }

    /// The final render's scene of `entry` at `setting` and `tier` and its lit drawing, at beat 0.
    static func finalScene(_ entry: PhotonCurriculumEntry, setting: PhotonSetting, tier: Int,
                           reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: PhotonOrchardLitDrawing) {
        let scene: EffectScene = try PhotonOrchardLitDrawing.effectScene(
            level: entry.level, setting: setting, look: try look(tier), palette: OrchardPalette(name: entry.palette),
            variety: OrchardVariety(entry: entry), reduceFlashing: reduceFlashing)
        guard let drawing = PhotonOrchardLitDrawing.litDrawing(of: scene) else {
            XCTFail("\(entry.level.id): the effect scene holds no lit drawing")
            throw MissingPhotonLevel(id: entry.level.id)
        }
        drawing.setBeat(0)
        return (scene, drawing)
    }

    /// One offscreen frame of `host`, `edge` × `edge` pixels at time 0.
    static func still(_ host: RenderHost, edge: Int = PhotonOrchardLitStillTests.size) throws -> StillImage {
        try host.renderOffscreen(width: edge, height: edge, time: 0)
    }

    /// The final render of `entry` at `setting`, tier 0, beat 0, `size` × `size` on its own host.
    static func finalStill(_ entry: PhotonCurriculumEntry, setting: PhotonSetting) throws -> StillImage {
        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try finalScene(entry, setting: setting,
                                                                                           tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let image: StillImage = try still(host)
        XCTAssertNil(final.scene.lastError, "\(entry.level.id): \(String(describing: final.scene.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(entry.level.id): \(final.drawing.fallbackReason ?? "")")
        finish(host, "\(entry.level.id) final")
        return image
    }

    /// Destroys `host` and checks that no GPU object leaked (the shared `destroyCountingLeaks`).
    static func finish(_ host: RenderHost, _ label: String) {
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "\(label): leaked GPU objects")
    }

    /// `value` with five decimals (the probes).
    static func text(_ value: Double) -> String { String(format: "%.5f", value) }

    /// Rec. 709 luminance of the decoded pixel `p` of `frame`.
    static func luminance(_ frame: StillImage, _ p: Int) -> Double {
        FlashCounter.linearLuminance(rgba: frame.rgba, offset: p * 4)
    }

    /// Whether the linear luminance `value` is at most `cap` within one 8-bit step of the encoded grey.
    static func within(_ value: Double, cap: Double) -> Bool {
        let measured: Double = LitShading.encode(SIMD3<Double>(repeating: value)).x
        let allowed: Double = LitShading.encode(SIMD3<Double>(repeating: cap)).x
        return measured <= allowed + 1.0 / 255
    }

    /// The sRGB colour 0 … 1 of pixel `p` of `frame`.
    static func colour(_ frame: StillImage, _ p: Int) -> SIMD3<Double> {
        SIMD3<Double>(Double(frame.rgba[p * 4]), Double(frame.rgba[p * 4 + 1]), Double(frame.rgba[p * 4 + 2])) / 255
    }

    // MARK: - Masks

    /// The authored camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: PhotonSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = PhotonOrchardSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The coverage of `meshes` in `snapshot`'s authored view at `size` × `size`.
    static func coverage(_ meshes: [Mesh], _ snapshot: PhotonSceneSnapshot, size: Int) -> ProjectedCoverage {
        ProjectedCoverage.mask(meshes, viewProjection: viewProjection(snapshot), size: size)
    }

    /// The triangles of a coded mesh by code: per code the triangles whose three vertices decode to that code;
    /// triangles of mixed codes are dropped (the builders have none).
    static func codeTriangles(_ mesh: Mesh) -> [Int: [Int]] {
        var out: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3])].x, scale: OrchardPartCodes.scale)
            let b: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 1])].x, scale: OrchardPartCodes.scale)
            let c: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 2])].x, scale: OrchardPartCodes.scale)
            guard a == b, b == c else { continue }
            out[a, default: []].append(t)
        }
        return out
    }

    /// The meshes of `snapshot` by class (`OrchardPartClass` raw value): whole ground, foliage and beam parts, every
    /// other part split by code. A refused part fails the test.
    static func classMeshes(_ entry: PhotonCurriculumEntry, _ snapshot: PhotonSceneSnapshot) -> [[Mesh]] {
        let state: OrchardStateUniforms = states(entry, snapshot)
        XCTAssertNil(state.knotReason, "\(entry.level.id): every knot table is built")
        var out: [[Mesh]] = [[Mesh]](repeating: [], count: OrchardPartClass.allCases.count)
        for part in snapshot.parts {
            let copy: (mesh: Mesh, reason: OrchardLookError?) = OrchardPartCodes.coded(part, snapshot: snapshot,
                                                                                       level: entry.level)
            XCTAssertNil(copy.reason, "\(entry.level.id): \(part.kind.rawValue) \(part.index) is coded")
            switch part.kind {
            case .ground, .foliage, .beam:
                let partClass: OrchardPartClass = OrchardShading.partClass(kind: part.kind, index: part.index, code: 0,
                                                                           states: state)
                out[partClass.rawValue].append(copy.mesh)
            case .emitters, .prism, .fruits, .flares:
                let byCode: [Int: [Int]] = codeTriangles(copy.mesh)
                for code in byCode.keys.sorted() {
                    let partClass: OrchardPartClass = OrchardShading.partClass(kind: part.kind, index: part.index,
                                                                               code: code, states: state)
                    out[partClass.rawValue].append(copy.mesh.subMesh(triangles: byCode[code] ?? []))
                }
            }
        }
        return out
    }

    /// The masks of `snapshot` at `size` × `size`.
    static func masks(_ entry: PhotonCurriculumEntry, _ snapshot: PhotonSceneSnapshot, size: Int) -> OrchardMasks {
        let meshes: [[Mesh]] = classMeshes(entry, snapshot)
        var layers: [ProjectedCoverage] = []
        for list in meshes { layers.append(coverage(list, snapshot, size: size)) }
        var sources: [ProjectedCoverage] = []
        for partClass in [OrchardPartClass.crystalRipe, .crownHeld, .crownBlaze, .beam] {
            sources.append(layers[partClass.rawValue])
        }
        let parts: ProjectedCoverage = ProjectedCoverage.union(layers, size: size)
        return OrchardMasks(layers: layers, glowSource: ProjectedCoverage.union(sources, size: size), parts: parts,
                            background: parts.background(margin: 1))
    }

    /// The cells of `layer` that none of `others` covers, eroded by `erode` pixels.
    static func without(_ layer: ProjectedCoverage, _ others: [ProjectedCoverage],
                        erode: Int = 0) -> ProjectedCoverage {
        var cells: [Bool] = layer.cells
        for other in others {
            for p in 0..<cells.count where other.cells[p] { cells[p] = false }
        }
        let left: ProjectedCoverage = ProjectedCoverage(size: layer.size, cells: cells)
        return erode > 0 ? left.eroded(radius: erode) : left
    }

    /// The layers of every class but the ground and those of `kept`.
    static func otherLayers(_ masks: OrchardMasks, but kept: Set<OrchardPartClass>) -> [ProjectedCoverage] {
        var out: [ProjectedCoverage] = []
        for partClass in OrchardPartClass.allCases where partClass != .ground && !kept.contains(partClass) {
            out.append(masks.layers[partClass.rawValue])
        }
        return out
    }

    /// The measured cells of `partClass`: its layer where no other class but the ground lies; the ground where no class
    /// lies, eroded by 1 px.
    static func measured(_ masks: OrchardMasks, _ partClass: OrchardPartClass) -> ProjectedCoverage {
        without(masks.layers[partClass.rawValue], otherLayers(masks, but: [partClass]),
                erode: partClass == .ground ? 1 : 0)
    }

    /// The mean and the largest linear luminance of `frame` over the set cells of `mask`, and their count.
    static func reading(_ frame: StillImage, _ mask: ProjectedCoverage) -> (mean: Double, most: Double, pixels: Int) {
        var sum: Double = 0
        var most: Double = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            let value: Double = luminance(frame, p)
            sum += value
            most = max(most, value)
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : 0, most, pixels)
    }

    /// The elbow triangles of beam part `part`: those whose three vertices lie on the K + 1 rings of one bend. Ring r
    /// of a tube of m = 2 + bends · (K + 1) points stands at vertices r (n + 1) …; bend j owns rings 1 + j (K + 1) …
    /// +K.
    static func elbowTriangles(_ part: PhotonScenePart, _ snapshot: PhotonSceneSnapshot) -> [Int] {
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[snapshot.detailTier]
        let width: Int = detail.tubeSides + 1
        let span: Int = detail.elbowSamples + 1
        let bends: Int = snapshot.beams[part.index].bends.count
        var out: [Int] = []
        for t in 0..<part.mesh.triangleCount {
            var bend: Int?
            var inside: Bool = true
            for corner in 0..<3 {
                let ring: Int = Int(part.mesh.indices[t * 3 + corner]) / width - 1
                guard ring >= 0, ring < bends * span else {
                    inside = false
                    break
                }
                if let bend, bend != ring / span { inside = false }
                bend = ring / span
            }
            if inside { out.append(t) }
        }
        return out
    }

    /// `mesh` cut at arc fraction `s` (uv.y of the drawn tube): the part at or past `s` (`after` true) or before it, as
    /// a fan per cut triangle (positions only; the coverage reads nothing else).
    static func cut(_ mesh: Mesh, at s: Double, after: Bool) -> Mesh {
        var out: Mesh = mesh
        var positions: [Vec3] = []
        var indices: [UInt32] = []
        for t in 0..<mesh.triangleCount {
            var corners: [Vec3] = []
            for corner in 0..<3 {
                let i: Int = Int(mesh.indices[t * 3 + corner])
                let j: Int = Int(mesh.indices[t * 3 + (corner + 1) % 3])
                let from: Double = after ? mesh.uvs[i].y - s : s - mesh.uvs[i].y
                let to: Double = after ? mesh.uvs[j].y - s : s - mesh.uvs[j].y
                if from >= 0 { corners.append(mesh.positions[i]) }
                if (from > 0 && to < 0) || (from < 0 && to > 0) {
                    let along: Double = from / (from - to)
                    corners.append(mesh.positions[i] + (mesh.positions[j] - mesh.positions[i]) * along)
                }
            }
            guard corners.count >= 3 else { continue }
            let first: UInt32 = UInt32(positions.count)
            positions.append(contentsOf: corners)
            for k in 1..<(corners.count - 1) {
                indices.append(contentsOf: [first, first + UInt32(k), first + UInt32(k + 1)])
            }
        }
        out.positions = positions
        out.normals = [Vec3](repeating: Vec3(0, 1, 0), count: positions.count)
        out.uvs = []
        out.indices = indices
        return out
    }

    // MARK: - Measuring

    /// Draws `entry` at its stored target, beat 0 and `tier`: the lit drawing without glow, the steady drawing and the
    /// final render on one host at `size` × `size`, then the masks. The states must read solved with every fruit ripe.
    static func measure(_ entry: PhotonCurriculumEntry, tier: Int) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = tier == 0 ? id : "\(id)-t\(tier)"
        let snapshot: PhotonSceneSnapshot = try scene(entry, setting: entry.target, tier: tier)
        XCTAssertTrue(states(entry, snapshot).solved, "\(id): the orchard is solved at its stored target")
        for record in snapshot.fruits { XCTAssertEqual(record.state, .ripe, "\(id): fruit \(record.fruit) is ripe") }

        let plain: PhotonOrchardLitDrawing = try drawing(entry, setting: entry.target, look: try look(tier))
        let host: RenderHost = try RenderHost(scene: plain)
        let plainImage: StillImage = try still(host)
        XCTAssertNil(plain.fallbackReason, "\(label): \(plain.fallbackReason ?? "")")
        XCTAssertNil(plain.codeReason, "\(label): \(plain.codeReason ?? "")")
        XCTAssertNil(plain.sceneReason, "\(label): \(plain.sceneReason ?? "")")

        let held: PhotonOrchardLitDrawing = try drawing(entry, setting: entry.target, look: try steadyLook(tier))
        host.replaceScene(held)
        let steadyImage: StillImage = try still(host)
        XCTAssertNil(held.fallbackReason, "\(label): the steady drawing draws lit")

        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try finalScene(
            entry, setting: entry.target, tier: tier)
        host.replaceScene(final.scene)
        let glowingImage: StillImage = try still(host)
        XCTAssertNil(final.scene.lastError, "\(label): \(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(label): the final render draws lit")
        XCTAssertEqual(final.scene.bypassEffects, tier == 3, "\(label): the glow runs exactly when the tier has one")
        finish(host, label)
        return LitMeasure(id: id, label: label, snapshot: snapshot, masks: masks(entry, snapshot, size: size),
                          plain: plainImage, steady: steadyImage, glowing: glowingImage)
    }

    /// SC-002's order on the steady frame of a target still (before the glow pass); see the file header.
    static func checkOrder(_ m: LitMeasure) {
        var means: [OrchardPartClass: Double] = [:]
        for partClass in OrchardPartClass.allCases where partClass != .backdrop {
            guard m.masks.layers[partClass.rawValue].count > 0 else { continue }
            let value: (mean: Double, most: Double, pixels: Int) = reading(m.steady, measured(m.masks, partClass))
            guard value.pixels >= leastPixels else {
                print("PROBE lit-order \(m.label) \(partClass) skipped \(value.pixels)")
                continue
            }
            means[partClass] = value.mean
            print("PROBE lit-order \(m.label) \(partClass) \(text(value.mean)) \(value.pixels)")
        }
        let backdrop: (mean: Double, most: Double, pixels: Int) = reading(m.steady, m.masks.background)
        print("PROBE lit-order \(m.label) backdrop \(text(backdrop.mean)) \(backdrop.pixels)")
        XCTAssertGreaterThan(backdrop.pixels, 0, "\(m.label): no backdrop pixel")
        for partClass in requiredClasses {
            XCTAssertNotNil(means[partClass], "\(m.label): \(partClass) holds fewer than \(leastPixels) pixels")
        }
        var pairs: [(OrchardPartClass, OrchardPartClass)] = [(.prismLit, .foliage)]
        for body in [OrchardPartClass.prismLit, .prismDark] {
            pairs.append((body, .ground))
            for bright in [OrchardPartClass.crystalRipe, .crownBlaze, .beam] { pairs.append((bright, body)) }
        }
        for (brighter, darker) in pairs {
            guard let high = means[brighter], let low = means[darker] else { continue }
            XCTAssertGreaterThan(high, low, "\(m.label): \(brighter) \(high) ≤ \(darker) \(low)")
        }
        for partClass in OrchardPartClass.allCases where partClass != .ground {
            guard let mean = means[partClass], backdrop.pixels > 0 else { continue }
            XCTAssertGreaterThan(mean, backdrop.mean, "\(m.label): \(partClass) \(mean) ≤ backdrop \(backdrop.mean)")
        }
    }

    /// SC-005: the band gain of `withGlow` (the measure's final render when nil) over the frame without glow, and the
    /// far backdrop's mean luminance, with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowingFrame: StillImage = withGlow ?? m.glowing
        let plainFrame: StillImage = m.plain
        let glowing: (Int) -> Double = { (p: Int) -> Double in Self.luminance(glowingFrame, p) }
        let unlit: (Int) -> Double = { (p: Int) -> Double in Self.luminance(plainFrame, p) }
        let band: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.glowSource, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        let far: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: glowing, plain: unlit)
        return (band.gain, band.band, far.far, far.farCount)
    }

    // MARK: - Drawn parts

    /// The parts the drawing hands to the shared drawing for `snapshot`, by key: the drawn copies, each prism split
    /// into body and pointer, and the backdrop quad.
    static func litParts(_ entry: PhotonCurriculumEntry, _ snapshot: PhotonSceneSnapshot) -> [OrchardLitKey: Mesh] {
        var out: [OrchardLitKey: Mesh] = [OrchardLitKey.backdrop: PhotonOrchardShaders.backdropMesh]
        for part in snapshot.parts {
            let copy: (mesh: Mesh, reason: OrchardLookError?) = OrchardPartCodes.coded(part, snapshot: snapshot,
                                                                                       level: entry.level)
            let key: OrchardLitKey = OrchardLitKey(kind: part.kind, index: part.index, pointer: false)
            guard part.kind == .prism else {
                out[key] = copy.mesh
                continue
            }
            let split: (body: Mesh, pointer: Mesh?) = OrchardPartCodes.splitPrism(copy.mesh, coded: copy.reason == nil)
            out[key] = split.body
            if let pointer = split.pointer {
                out[OrchardLitKey(kind: .prism, index: part.index, pointer: true)] = pointer
            }
        }
        return out
    }

    /// The keys of `after` whose mesh is new or differs from `before`.
    static func changed(_ before: [OrchardLitKey: Mesh], _ after: [OrchardLitKey: Mesh]) -> [OrchardLitKey] {
        var out: [OrchardLitKey] = []
        for (key, mesh) in after where before[key] != mesh { out.append(key) }
        return out
    }

    /// The parts of `after` whose compiled mesh is new or differs from `before` (what the drawing must code again).
    static func recompiled(_ before: PhotonSceneSnapshot, _ after: PhotonSceneSnapshot) -> [PhotonScenePart] {
        var old: [OrchardLitKey: Mesh] = [:]
        for part in before.parts { old[OrchardLitKey(kind: part.kind, index: part.index, pointer: false)] = part.mesh }
        var out: [PhotonScenePart] = []
        for part in after.parts {
            let key: OrchardLitKey = OrchardLitKey(kind: part.kind, index: part.index, pointer: false)
            if old[key] != part.mesh { out.append(part) }
        }
        return out
    }

    /// The number of distinct programs that draw `parts`.
    static func programCount(_ parts: [OrchardLitKey: Mesh]) -> Int {
        var programs: Set<Int> = []
        for key in parts.keys {
            if let kind = key.kind {
                programs.insert(key.pointer ? OrchardProgram.pointers.rawValue : OrchardProgram(kind: kind).rawValue)
            } else {
                programs.insert(OrchardProgram.backdrop.rawValue)
            }
        }
        return programs.count
    }

    /// `mesh` without its last vertex and without every triangle that uses it (a doctored part).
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
            indices.append(contentsOf: [a, b, c])
        }
        copy.indices = indices
        return copy
    }

    /// `base` with part `slot` doctored by `withoutLastVertex`.
    static func doctored(_ base: PhotonSceneSnapshot, slot: Int) -> PhotonSceneSnapshot {
        var parts: [PhotonScenePart] = base.parts
        let part: PhotonScenePart = parts[slot]
        parts[slot] = PhotonScenePart(kind: part.kind, index: part.index, role: part.role,
                                      mesh: withoutLastVertex(part.mesh), records: part.records)
        return PhotonSceneSnapshot(levelFingerprint: base.levelFingerprint, setting: base.setting, tier: base.tier,
                                   detailTier: base.detailTier, parts: parts, beams: base.beams, prisms: base.prisms,
                                   fruits: base.fruits, judgement: base.judgement, vertexCount: base.vertexCount - 1,
                                   drawCalls: base.drawCalls, boundsCentre: base.boundsCentre,
                                   boundsRadius: base.boundsRadius)
    }

    /// The play of `entry` after its stored turns, which must all be accepted and solve it.
    static func replayed(_ entry: PhotonCurriculumEntry) -> PhotonOrchardPlay {
        let id: String = entry.level.id
        let witness: PhotonWitness = PhotonWitness(target: entry.target, moves: entry.turns, changedEntries: 0,
                                                   solutionCount: entry.solutionCount, work: entry.work,
                                                   contrast: entry.contrast, certificate: nil, contradictsFlag: false)
        var play: PhotonOrchardPlay = PhotonOrchardPlay(level: entry.level)
        for action in PhotonOrchardReplay.actions(for: witness, in: entry.level) {
            if case .failure(let rejected) = play.apply(action) {
                XCTFail("\(id): \(action) refused: \(rejected.reason)")
            }
        }
        XCTAssertEqual(play.setting, entry.target, "\(id): the replayed turns reach the stored target")
        XCTAssertEqual(play.outcome, .solved, "\(id): the replay ends solved")
        return play
    }

    /// The digests by still id of the committed `SHA256SUMS` of this runtime's lit stills; nil when there is none.
    static func committedSums() -> [String: String]? {
        var root: URL = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() }
        let major: String = String(UIDevice.current.systemVersion.prefix { $0 != "." })
        let file: URL = root.appendingPathComponent("docs/apps/photon-orchard/stills-lit/ios\(major)/SHA256SUMS")
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return nil }
        var out: [String: String] = [:]
        for line in text.split(separator: "\n") {
            let fields: [Substring] = line.split(separator: " ", omittingEmptySubsequences: true)
            guard fields.count == 2, fields[1].hasSuffix(".png") else { continue }
            out[String(fields[1].dropLast(4))] = String(fields[0])
        }
        return out
    }

    // MARK: - T-R03G1705-024 elbows through the glass (US2 AC4)

    func testElbowsShowThroughTheGlass() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let beamClass: Int = OrchardProgram.beam.rawValue
        let opaque: Set<OrchardPartClass> = [.beam, .prismLit, .prismDark]
        for id in Self.stillIDs {
            let entry: PhotonCurriculumEntry = try Self.entry(id, in: curriculum)
            let snapshot: PhotonSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
            let drawing: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: entry.target,
                                                                    look: try Self.steadyLook(0))
            let host: RenderHost = try RenderHost(scene: drawing)
            let withBeams: StillImage = try Self.still(host)
            drawing.drawOrderForTesting = OrchardProgram.drawOrder.filter { $0 != beamClass }
            let withoutBeams: StillImage = try Self.still(host)
            XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
            Self.finish(host, "\(id) elbows")

            var elbows: [Mesh] = []
            for part in snapshot.parts where part.kind == .beam {
                elbows.append(part.mesh.subMesh(triangles: Self.elbowTriangles(part, snapshot)))
            }
            let masks: OrchardMasks = Self.masks(entry, snapshot, size: Self.size)
            let cells: ProjectedCoverage = Self.without(Self.coverage(elbows, snapshot, size: Self.size),
                                                        Self.otherLayers(masks, but: opaque))
            var clear: Int = 0
            var least: Double = Double.infinity
            for p in 0..<cells.cells.count where cells.cells[p] {
                let ratio: Double = Self.luminance(withBeams, p) / max(Self.luminance(withoutBeams, p), 1e-6)
                let distance: Double = PerceptualColor.difference(Self.colour(withBeams, p),
                                                                  Self.colour(withoutBeams, p))
                least = min(least, ratio)
                if ratio >= Self.elbowRatio && distance >= Self.elbowDistance { clear += 1 }
            }
            let pixels: Int = cells.count
            print("PROBE elbow-visible \(id) \(pixels) \(clear) \(Self.text(pixels > 0 ? least : 0))")
            XCTAssertGreaterThanOrEqual(pixels, Self.leastPixels, "\(id): the still shows elbows")
            XCTAssertGreaterThanOrEqual(Double(clear), Self.elbowShare * Double(pixels),
                                        "\(id): \(clear) of \(pixels) elbow pixels are clear")
        }
    }

    // MARK: - T-R03G1705-028, 035 stills and class order (SC-002, SC-008)

    func testLitStillsShowTheLook() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        var digests: [String: String] = [:]
        for id in Self.stillIDs {
            let entry: PhotonCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            XCTAssertTrue(m.glowing.width == Self.size && m.glowing.height == Self.size, "\(id)")
            Self.checkOrder(m)
            let hex: String = try StillProbe.record(m.glowing, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
            digests[id] = hex
        }
        guard folder == nil else { return }
        guard let sums = Self.committedSums() else {
            print("PROBE lit-still-sums absent")
            return
        }
        XCTAssertEqual(digests, sums, "the five digests equal the committed SHA256SUMS")
        print("PROBE lit-still-sums \(digests == sums ? "equal" : "different")")
    }

    // MARK: - T-R03G1705-028 start checks (US3, SC-004)

    func testStartChecksAreDrawn() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let look: OrchardLook = try Self.look(0)
        let softStart: Double = try XCTUnwrap(look.glow, "tier 0 has a glow").softStart
        let caps: [(partClass: OrchardPartClass, cap: Double)] = [
            (partClass: .warn, cap: OrchardShading.cap), (partClass: .crystalDark, cap: OrchardShading.metalCap),
            (partClass: .prismDark, cap: OrchardShading.darkGlassCap),
            (partClass: .pointerPinned, cap: OrchardShading.metalCap),
        ]
        let size: Int = Self.startSize
        for id in Self.startIDs {
            let entry: PhotonCurriculumEntry = try Self.entry(id, in: curriculum)
            let start: PhotonSetting = entry.level.startSetting
            let snapshot: PhotonSceneSnapshot = try Self.scene(entry, setting: start, tier: 0)
            let states: OrchardStateUniforms = Self.states(entry, snapshot)
            XCTAssertFalse(states.solved, "\(id): the start setting is not solved")
            let drawing: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: start, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let frame: StillImage = try Self.still(host, edge: size)
            XCTAssertNil(drawing.fallbackReason, "\(id): \(drawing.fallbackReason ?? "")")
            XCTAssertNil(drawing.codeReason, "\(id): \(drawing.codeReason ?? "")")
            Self.finish(host, "\(id) start")
            let masks: OrchardMasks = Self.masks(entry, snapshot, size: size)

            // The lost beams' capped ends: each tube cut at (s_L + 1) ÷ 2; the rest counts as another part.
            var tails: [Mesh] = []
            var heads: [Mesh] = []
            for part in snapshot.parts where part.kind == .beam {
                let knots: OrchardBeamKnots = states.beams[part.index]
                let copy: Mesh = OrchardPartCodes.coded(part, snapshot: snapshot, level: entry.level).mesh
                if knots.beam.w < 0.5 {
                    let from: Double = (knots.beam.z + 1) / 2
                    tails.append(Self.cut(copy, at: from, after: true))
                    heads.append(Self.cut(copy, at: from, after: false))
                } else {
                    heads.append(copy)
                }
            }
            XCTAssertFalse(tails.isEmpty, "\(id): a beam is lost")
            var rows: [(name: String, cap: Double, cells: ProjectedCoverage)] = []
            for row in caps {
                if row.partClass == .warn && id != "po-047" { continue }
                XCTAssertGreaterThan(masks.layers[row.partClass.rawValue].count, 0, "\(id) shows \(row.partClass)")
                rows.append((name: "\(row.partClass)", cap: row.cap, cells: Self.measured(masks, row.partClass)))
            }
            let others: [ProjectedCoverage] = Self.otherLayers(masks, but: [.beam])
                + [Self.coverage(heads, snapshot, size: size)]
            rows.append((name: "tail", cap: OrchardShading.cap,
                         cells: Self.without(Self.coverage(tails, snapshot, size: size), others)))
            for row in rows {
                let value: (mean: Double, most: Double, pixels: Int) = Self.reading(frame, row.cells)
                print("PROBE lit-start \(id) \(row.name) \(Self.text(value.mean)) \(value.pixels)")
                XCTAssertGreaterThanOrEqual(value.pixels, Self.leastPixels, "\(id): \(row.name) is measured")
                XCTAssertTrue(Self.within(value.mean, cap: row.cap), "\(id): \(row.name) \(value.mean) > \(row.cap)")
                XCTAssertLessThan(value.mean, softStart, "\(id): \(row.name) below the glow's soft start")
                guard row.name == "\(OrchardPartClass.warn)" else { continue }
                let warn: (mean: SIMD3<Double>, pixels: Int) = row.cells.meanColour(rgba: frame.rgba,
                                                                                    decode: FlashCounter.decodeTable)
                XCTAssertTrue(warn.mean.x > warn.mean.y && warn.mean.x > warn.mean.z,
                              "\(id): the warning is not red: \(warn.mean)")
            }
        }
    }

    // MARK: - T-R03G1705-028 refused parts

    func testRefusedPartsStayDark() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.codeID, in: curriculum)
        let base: PhotonSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
        XCTAssertGreaterThan(base.prisms.count, 1, "\(Self.codeID) has more than one prism")
        for kind in [PhotonPartKind.fruits, .flares, .prism, .beam] {
            guard let slot = base.parts.firstIndex(where: { $0.kind == kind && $0.index == 0 }) else {
                XCTFail("\(Self.codeID) has no \(kind.rawValue) part")
                continue
            }
            let name: String = "\(kind.rawValue) 0"
            let snapshot: PhotonSceneSnapshot = Self.doctored(base, slot: slot)
            let drawing: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: entry.target,
                                                                    look: try Self.look(0))
            drawing.useSnapshotForTesting(snapshot)
            let host: RenderHost = try RenderHost(scene: drawing)
            let frame: StillImage = try Self.still(host)
            XCTAssertNil(drawing.fallbackReason, "\(name): \(drawing.fallbackReason ?? "")")
            XCTAssertNil(host.lastError, "\(name): the host keeps presenting")
            let reason: String = drawing.codeReason ?? ""
            XCTAssertTrue(reason.contains(kind == .beam ? "knots" : kind.rawValue), "\(name) is named: \(reason)")
            XCTAssertEqual(drawing.states.knotReason != nil, kind == .beam, "\(name): the knot reason")
            for record in base.prisms {
                let pointer: Int? = drawing.programClass(.prism, record.prism, pointer: true)
                let refused: Bool = kind == .prism && record.prism == 0
                XCTAssertEqual(pointer, refused ? nil : OrchardProgram.pointers.rawValue,
                               "\(name): the pointer of prism \(record.prism)")
                XCTAssertEqual(drawing.programClass(.prism, record.prism), OrchardProgram.prism.rawValue,
                               "\(name): the body of prism \(record.prism)")
            }
            Self.finish(host, name)

            var others: [Mesh] = []
            for (i, part) in snapshot.parts.enumerated() where i != slot && part.kind != .ground {
                others.append(part.mesh)
            }
            // A refused part is drawn as one uncoded, capped copy, so all of it is measured.
            let cells: ProjectedCoverage = Self.without(
                Self.coverage([snapshot.parts[slot].mesh], snapshot, size: Self.size),
                [Self.coverage(others, snapshot, size: Self.size)], erode: 1)
            let value: (mean: Double, most: Double, pixels: Int) = Self.reading(frame, cells)
            print("PROBE lit-code \(entry.level.id) \(kind.rawValue)-0 \(value.pixels) \(Self.text(value.most))")
            XCTAssertGreaterThan(value.pixels, 0, "\(name) has measured pixels")
            XCTAssertTrue(Self.within(value.most, cap: OrchardShading.cap), "\(name) reaches luminance \(value.most)")
        }
    }

    // MARK: - T-R03G1705-031 glow band and dark backdrop (SC-005)

    func testGlowBandAndDarkBackdrop() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        for id in Self.stillIDs {
            let m: LitMeasure = try Self.measure(try Self.entry(id, in: curriculum), tier: 0)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            print("PROBE glow-band \(id) \(Self.text(stats.gain))")
            print("PROBE glow-backdrop \(id) \(Self.text(stats.far)) \(stats.farCount)")
            XCTAssertGreaterThan(stats.band, 0, "\(id): the band holds no pixel")
            XCTAssertGreaterThanOrEqual(stats.gain, Self.bandGain, "\(id): band gain \(stats.gain)")
            XCTAssertGreaterThan(stats.farCount, 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            XCTAssertLessThan(stats.far, Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G1705-031 flashes (SC-006)

    func testBeatDoesNotFlash() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        XCTAssertEqual(try Self.look(0).beatPeriod, Self.flashBeats, "the flash test draws one beat period")
        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Self.finalScene(
            entry, setting: entry.target, tier: 0)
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

    // MARK: - T-R03G1705-031 Reduce Flashing, Reduce Motion

    func testReduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0)
        let reduced: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Self.finalScene(
            entry, setting: entry.target, tier: 0, reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced.scene)
        let image: StillImage = try Self.still(host)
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
        print("PROBE reduce-flashing \(full.id) \(Self.text(ratio))")
        XCTAssertGreaterThanOrEqual(ratio, Self.reducedLow, "band gain ratio \(ratio) with Reduce Flashing")
        XCTAssertLessThanOrEqual(ratio, Self.reducedHigh, "band gain ratio \(ratio) with Reduce Flashing")
    }

    func testReduceMotionHoldsTheBeat() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Self.finalScene(
            entry, setting: entry.target, tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let edge: Int = Self.flashSize
        let later: Double = Double(Self.heldFrame) / 60
        final.drawing.setReduceMotion(true)
        final.drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        final.drawing.setBeat(Self.heldFrame)
        let held: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        final.drawing.setReduceMotion(false)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge, time: later)
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        Self.finish(host, "reduce-motion")
        print("PROBE reduce-motion \(entry.level.id) \(first == held) \(first != moving)")
        XCTAssertEqual(first, held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        XCTAssertNotEqual(first, moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G1705-035 replay proof (spec §Replay)

    func testReplayReachesTheStoredStills() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        for id in Self.stillIDs {
            let entry: PhotonCurriculumEntry = try Self.entry(id, in: curriculum)
            let play: PhotonOrchardPlay = Self.replayed(entry)
            let stored: String = try StillProbe.record(try Self.finalStill(entry, setting: entry.target), id: id,
                                                       folder: nil)
            let drawn: String = try StillProbe.record(try Self.finalStill(entry, setting: play.setting), id: id,
                                                      folder: nil)
            print("PROBE replay-still \(id) sha256=\(drawn)")
            XCTAssertEqual(drawn, stored, "\(id): the replayed still has the stored-target still's digest")
        }
    }

    // MARK: - T-R03G1705-035 tiers and turns (US5)

    func testTiersKeepTheOrder() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier)
            Self.checkOrder(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            print("PROBE glow-band \(m.label) \(Self.text(stats.gain))")
            XCTAssertGreaterThan(stats.band, 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                XCTAssertLessThan(abs(stats.gain), Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    func testTierStepsRecodeOnlyChangedDetail() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        var snapshot: PhotonSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
        var drawn: [OrchardLitKey: Mesh] = Self.litParts(entry, snapshot)
        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Self.finalScene(
            entry, setting: entry.target, tier: 0)
        let drawing: PhotonOrchardLitDrawing = final.drawing
        let host: RenderHost = try RenderHost(scene: final.scene)
        _ = try Self.still(host)
        XCTAssertEqual(drawing.partBuilds, drawn.count, "every part, pointer and the backdrop are built once")
        XCTAssertEqual(drawing.codings, snapshot.parts.count, "every part is coded once")
        for tier in Self.tierSteps {
            let next: PhotonSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: tier)
            let nextDrawn: [OrchardLitKey: Mesh] = Self.litParts(entry, next)
            let changed: Int = Self.changed(drawn, nextDrawn).count
            let recoded: Int = Self.recompiled(snapshot, next).count
            let codings: Int = drawing.codings
            let expected: LitRebuildExpectation = LitPartDrawing<OrchardLitKey>.expectedBuilds(
                builds: drawing.partBuilds, programs: drawing.programBuilds, retired: drawing.retiredCount,
                changed: changed, parts: nextDrawn.count, classes: Self.programCount(nextDrawn))
            PhotonOrchardLitDrawing.apply(try Self.look(tier), reduceFlashing: false, to: final.scene)
            _ = try Self.still(host)
            XCTAssertEqual(drawing.codings - codings, recoded, "tier \(tier): each changed part is coded once")
            XCTAssertEqual(drawing.partBuilds, expected.partBuilds, "tier \(tier): only the \(changed) changed parts")
            XCTAssertEqual(drawing.programBuilds, expected.programBuilds, "tier \(tier): no other program build")
            XCTAssertNil(final.scene.lastError, "tier \(tier): \(String(describing: final.scene.lastError))")
            XCTAssertNil(drawing.fallbackReason, "tier \(tier): \(drawing.fallbackReason ?? "")")
            XCTAssertEqual(final.scene.bypassEffects, tier == 3, "tier \(tier): the glow runs exactly with a glow")
            print("PROBE lit-tier-steps \(entry.level.id) tier=\(tier) changed=\(changed) recoded=\(recoded) "
                  + "bounded=\(expected.bounded)")
            snapshot = next
            drawn = nextDrawn
        }
        Self.finish(host, "tier-steps")
    }

    func testTurnRecodesOnlyWhatChanged() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let start: PhotonSetting = entry.level.startSetting
        var turned: PhotonSetting = start
        var prism: Int = -1
        for k in 0..<start.directions.count where start.directions[k] != entry.target.directions[k] {
            turned.directions[k] = entry.target.directions[k]
            prism = k
            break
        }
        XCTAssertGreaterThanOrEqual(prism, 0, "the start differs from the target")
        let before: PhotonSceneSnapshot = try Self.scene(entry, setting: start, tier: 0)
        let after: PhotonSceneSnapshot = try Self.scene(entry, setting: turned, tier: 0)
        let recoded: [PhotonScenePart] = Self.recompiled(before, after)
        let drawing: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: start, look: try Self.look(0))
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try Self.still(host)
        var kept: [OrchardLitKey: ShaderMeshRenderer] = [:]
        let changed: Set<OrchardLitKey> = Set(Self.changed(Self.litParts(entry, before), Self.litParts(entry, after)))
        for key in Self.litParts(entry, after).keys where !changed.contains(key) {
            guard let kind = key.kind else { continue }
            kept[key] = drawing.renderer(kind, key.index, pointer: key.pointer)
        }
        let codings: Int = drawing.codings
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let hadFlares: Bool = before.parts.contains { $0.kind == .flares }
        drawing.update(setting: turned)
        XCTAssertNil(drawing.sceneReason, "\(drawing.sceneReason ?? "")")
        _ = try Self.still(host)
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        for part in recoded {
            let expected: Bool = part.kind == .flares || part.kind == .beam
                || (part.kind == .prism && part.index == prism)
            XCTAssertTrue(expected, "a turn of prism \(prism) recodes \(part.kind.rawValue) \(part.index)")
        }
        XCTAssertEqual(drawing.codings - codings, recoded.count, "only the changed parts are coded")
        XCTAssertEqual(drawing.partBuilds - builds, changed.count, "only the changed parts are rebuilt")
        if hadFlares { XCTAssertEqual(drawing.programBuilds, programs, "no program is recompiled") }
        for (key, renderer) in kept {
            guard let kind = key.kind else { continue }
            XCTAssertTrue(drawing.renderer(kind, key.index, pointer: key.pointer) === renderer,
                          "\(key) keeps its renderer")
        }
        print("PROBE lit-turn \(entry.level.id) prism=\(prism) recoded=\(recoded.count) rebuilt=\(changed.count) "
              + "kept=\(kept.count)")
        Self.finish(host, "turn")
    }

    func testRefusedUpdatesKeepThePicture() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let other: PhotonCurriculumEntry = try Self.entry(Self.codeID, in: curriculum)
        let drawing: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: entry.target, look: try Self.look(0))
        let eye: Vec3 = PhotonOrchardSceneCompiler.camera(drawing.snapshot).eye
        XCTAssertEqual(drawing.bodyIndices.count, drawing.snapshot.prisms.count, "every body is handed")
        var last: Double = Double.infinity
        for index in drawing.bodyIndices {
            let centre: Vec3 = PhotonOrchardSceneCompiler.cellCentre(entry.level, drawing.snapshot.prisms[index].cell)
            let distance: Double = (centre - eye).length
            XCTAssertLessThanOrEqual(distance, last, "body \(index) is nearer than the one before it")
            last = distance
        }
        let host: RenderHost = try RenderHost(scene: drawing)
        let first: StillImage = try Self.still(host)
        let builds: Int = drawing.partBuilds
        drawing.update(setting: PhotonSetting(directions: []))
        XCTAssertNotNil(drawing.sceneReason, "a refused setting is named")
        XCTAssertEqual(try Self.still(host), first, "a refused setting keeps the picture")
        drawing.update(setting: entry.target)
        XCTAssertNil(drawing.sceneReason, "an accepted setting clears the reason")
        drawing.useSnapshotForTesting(try Self.scene(other, setting: other.target, tier: 0))
        XCTAssertNotNil(drawing.sceneReason, "a snapshot of another level is named")
        XCTAssertEqual(try Self.still(host), first, "a snapshot of another level keeps the picture")
        XCTAssertEqual(drawing.partBuilds, builds, "nothing is rebuilt")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        Self.finish(host, "refused updates")
    }

    // MARK: - T-R03G1705-035 play, fallback, lifecycle

    func testDrawingLeavesThePlayUntouched() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        for id in Self.stillIDs + Self.startIDs {
            let entry: PhotonCurriculumEntry = try Self.entry(id, in: curriculum)
            let atTarget: Bool = Self.stillIDs.contains(id)
            let play: PhotonOrchardPlay = atTarget ? Self.replayed(entry) : PhotonOrchardPlay(level: entry.level)
            let before: String = play.fingerprint
            let fresh: String = PhotonOrchardPlay(level: entry.level).fingerprint
            let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Self.finalScene(
                entry, setting: play.setting, tier: 0)
            let host: RenderHost = try RenderHost(scene: final.scene)
            for frame in 0..<Self.playFrames {
                final.drawing.setBeat(frame)
                _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
            }
            XCTAssertNil(final.drawing.fallbackReason, "\(id): the lit drawing drew")
            Self.finish(host, "\(id) play")
            print("PROBE lit-play \(id) \(play.fingerprint == before)")
            XCTAssertEqual(play.fingerprint, before, "\(id): the play is unchanged after \(Self.playFrames) frames")
            XCTAssertEqual(PhotonOrchardPlay(level: entry.level).fingerprint, fresh, "\(id): a fresh play is unchanged")
        }
    }

    func testFallbackDrawsTheFlatScene() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry(Self.codeID, in: curriculum)
        let snapshot: PhotonSceneSnapshot = try Self.scene(entry, setting: entry.target, tier: 0)
        let flatHost: RenderHost = try RenderHost(scene: PhotonOrchardGeometryDrawing(snapshot: snapshot))
        let flat: StillImage = try Self.still(flatHost)
        Self.finish(flatHost, "flat")
        let setupFailure: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: entry.target,
                                                                     look: try Self.look(0))
        setupFailure.failSetupForTesting = true
        let buildFailure: PhotonOrchardLitDrawing = try Self.drawing(entry, setting: entry.target,
                                                                     look: try Self.look(0))
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, PhotonOrchardLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            let count: Int = StillProbe.litPixels(image)
            print("PROBE lit-fallback \(entry.level.id) \(name) \(count) \(drawing.fallbackReason ?? "nil")")
            XCTAssertNotNil(drawing.fallbackReason, "\(name): a forced failure reports a reason")
            XCTAssertNil(host.lastError, "\(name): the host keeps presenting")
            XCTAssertGreaterThan(count, 0, "\(name): the fallback is not an empty frame")
            XCTAssertEqual(image, flat, "\(name): the fallback is the flat drawing")
            Self.finish(host, "fallback \(name)")
        }
        let unknown: LitProgramSource = PhotonOrchardShaders.programSource(classIndex: -1)
        XCTAssertTrue(unknown.fragment.contains("#error") && unknown.fragment.contains("Photon Orchard"),
                      "an unknown class names the game")
    }

    func testLifecycleRedrawsTheFirstFrame() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry("po-001", in: curriculum)
        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Self.finalScene(
            entry, setting: entry.target, tier: 0)
        let drawing: PhotonOrchardLitDrawing = final.drawing
        let host: RenderHost = try RenderHost(scene: final.scene)
        let first: StillImage = try Self.still(host)
        XCTAssertGreaterThan(StillProbe.litPixels(first), 0, "the first frame shows the scene")
        XCTAssertGreaterThan(drawing.gpuParts, 0, "the first frame builds the parts")

        drawing.releaseGPU()
        XCTAssertEqual(drawing.gpuParts, 0, "releaseGPU holds no part")
        let afterRelease: StillImage = try Self.still(host)
        XCTAssertEqual(afterRelease, first, "the frame after releaseGPU")

        let generation: Int = host.generation
        host.recreateContext()
        XCTAssertNotEqual(host.generation, generation, "a new context generation")
        let afterRecreate: StillImage = try Self.still(host)
        XCTAssertEqual(afterRecreate, first, "the frame on the new context")

        let small: StillImage = try Self.still(host, edge: Self.flashSize)
        XCTAssertTrue(small.width == Self.flashSize && small.height == Self.flashSize, "the resized frame")
        let afterResize: StillImage = try Self.still(host)
        XCTAssertEqual(afterResize, first, "the frame after a resize to 128 px and back")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        XCTAssertEqual(drawing.gpuParts, 0, "the memory warning releases every part")
        let afterWarning: StillImage = try Self.still(host)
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
