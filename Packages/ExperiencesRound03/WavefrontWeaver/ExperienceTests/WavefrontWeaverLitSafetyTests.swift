// WavefrontWeaverLitSafetyTests — feature R03-G18-05 T-R03G1805-016, 020, 024 (agent D) (US3, US4, US5;
// FR-R03G1805-009 … 012; SC-R03G1805-006, SC-R03G1805-007; plan.md §Fail-closed; analyze A18, A25, A32). Motion,
// fail-closed drawing and lifecycle of `WavefrontWeaverLitDrawing` on real GL frames.
//   - beatDoesNotFlash: ww-001's target, 240 frames at 128 × 128; at most 3 flashes per 8 × 8 region and 60 frames.
//     A bead covers about 9 pixels here, so this run can hardly fail; the bound that can is the host look suite's
//     `beatIsReducedAndPeriodic` (analyze A32).
//   - reduceMotionHoldsTheBeat; lostVertexSetsTheCodeReason; fallbackDrawsTheFlatScene; foreignSnapshotIsRefused;
//     refusedUpdateKeepsThePicture; lifecycleRedrawsTheFirstFrame; aStepRecodesAtMostTwoParts;
//     playFingerprintIsUnchanged; largestViewKeepsItsGlow.
// The unknown program class cannot reach `WavefrontWeaverLitDrawing` (`WeaveProgram(kind:)` is total), so that case
// runs the game's program table in the shared lifecycle with a part of class 99 and the game's own flat fallback.
// A broken snapshot is built through `@testable import WavefrontWeaverScene` (analyze A25). Shared helpers are those of
// `WavefrontWeaverLitStillTests`. Runs only on the iOS simulators. No clock, no random source.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import WavefrontWeaverCore
import XCTest
@testable import WavefrontWeaverExperience
@testable import WavefrontWeaverScene

/// The shared lit lifecycle with the game's program table and one part of a class no program has.
@MainActor
final class WeaveUnknownClassScene: LitPartRenderScene {
    /// The class index without a program.
    nonisolated static let unknownClass: Int = 99
    private let snapshot: WavefrontSceneSnapshot
    private let parts: LitPartDrawing<Int>
    private let life: LitDrawingLifecycle<Int, WavefrontWeaverGeometryDrawing>

    /// A scene of `snapshot` whose lit part cannot be built.
    init(_ snapshot: WavefrontSceneSnapshot) {
        self.snapshot = snapshot
        let made: LitPartDrawing<Int> = LitPartDrawing<Int>(
            label: "ww-unknown-class", programs: { WavefrontWeaverShaders.programSource(classIndex: $0) })
        parts = made
        life = LitDrawingLifecycle<Int, WavefrontWeaverGeometryDrawing>(parts: made)
        made.update([LitPart<Int>(key: 0, mesh: Mesh.plane(), programClass: Self.unknownClass)])
    }

    var litLifecycle: any LitLifecycleControl<WavefrontWeaverGeometryDrawing> { life }
    var litContent: WavefrontSceneSnapshot? { snapshot }
    func unlitDrawing() -> WavefrontWeaverGeometryDrawing? { WavefrontWeaverGeometryDrawing(snapshot: snapshot) }
    func drawLit(_ context: RenderContext, content: WavefrontSceneSnapshot) throws {
        try parts.draw(context: context, order: [Self.unknownClass], syncFirst: false) { (_, _, _) in }
    }
    func releaseGPU() { parts.release() }
}

@MainActor
final class WavefrontWeaverLitSafetyTests: XCTestCase {
    /// The shared helpers.
    typealias Lit = WavefrontWeaverLitStillTests
    /// The flash-test view edge and region edge in pixels.
    static let flashSize: Int = 128
    static let regionSize: Int = 8
    /// The frames of the flash test (one beat period) and the flash-count window.
    static let flashBeats: Int = 240
    static let flashWindow: Int = 60
    /// The most flashes allowed per region in any window.
    static let flashLimit: Int = 3
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// The largest view (an iPad's portrait pixels).
    static let largestWidth: Int = 2_048
    static let largestHeight: Int = 2_732

    /// One offscreen frame of `host`, `size` × `size`.
    static func still(_ host: RenderHost, size: Int, time: Double = 0) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: time)
    }

    // MARK: - T-R03G1805-020 motion

    func testBeatDoesNotFlash() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-001")
        XCTAssertEqual(try Lit.look(0).beatPeriod, Self.flashBeats, "the flash test draws one beat period")
        let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
            entry, state: entry.target, tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let perSide: Int = Self.flashSize / Self.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        for beat in 0..<Self.flashBeats {
            final.drawing.setBeat(beat)
            let image: StillImage = try Self.still(host, size: Self.flashSize, time: Double(beat) / 60)
            let means: [Double] = FlashCounter.regionMeans(rgba: image.rgba, width: image.width, height: image.height,
                                                           region: Self.regionSize)
            XCTAssertEqual(means.count, series.count, "beat \(beat): \(means.count) regions")
            for region in 0..<min(means.count, series.count) { series[region].append(means[region]) }
        }
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        Lit.finish(host, "flashes")
        var worst: Int = 0
        var change: Double = 0
        for values in series {
            worst = max(worst, FlashCounter.mostInWindow(values, window: Self.flashWindow))
            guard let low = values.min(), let high = values.max() else { continue }
            change = max(change, high - low)
        }
        print("PROBE flash \(worst)")
        print("PROBE flash-change \(String(format: "%.6f", change))")
        XCTAssertGreaterThan(change, 0, "the beat moves the picture, so the count measured something")
        XCTAssertLessThanOrEqual(worst, Self.flashLimit, "\(worst) flashes in one region and window")
    }

    func testReduceMotionHoldsTheBeat() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-001")
        let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
            entry, state: entry.target, tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let later: Double = Double(Self.heldFrame) / 60
        final.drawing.setReduceMotion(true)
        final.drawing.setBeat(0)
        let first: StillImage = try Self.still(host, size: Lit.size)
        final.drawing.setBeat(Self.heldFrame)
        let held: StillImage = try Self.still(host, size: Lit.size, time: later)
        final.drawing.setReduceMotion(false)
        final.drawing.setBeat(Self.heldFrame)
        let moving: StillImage = try Self.still(host, size: Lit.size, time: later)
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        Lit.finish(host, "reduce-motion")
        print("PROBE reduce-motion \(entry.level.id) \(first == held) \(first != moving)")
        XCTAssertEqual(first, held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        XCTAssertNotEqual(first, moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G1805-016 lost vertex

    /// `mesh` without its last vertex and without every triangle that uses it.
    static func withoutLastVertex(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        let last: UInt32 = UInt32(mesh.positions.count - 1)
        copy.positions.removeLast()
        if copy.normals.count > Int(last) { copy.normals.removeLast() }
        if copy.uvs.count > Int(last) { copy.uvs.removeLast() }
        var kept: [UInt32] = []
        kept.reserveCapacity(mesh.indices.count)
        for t in 0..<mesh.triangleCount {
            let a: UInt32 = mesh.indices[t * 3]
            let b: UInt32 = mesh.indices[t * 3 + 1]
            let c: UInt32 = mesh.indices[t * 3 + 2]
            if a == last || b == last || c == last { continue }
            kept.append(a)
            kept.append(b)
            kept.append(c)
        }
        copy.indices = kept
        return copy
    }

    /// `base` with the parts `parts` and `lost` vertices fewer.
    static func snapshot(_ base: WavefrontSceneSnapshot, parts: [WavefrontScenePart],
                         lost: Int) -> WavefrontSceneSnapshot {
        WavefrontSceneSnapshot(levelFingerprint: base.levelFingerprint, state: base.state, tier: base.tier,
                               detailTier: base.detailTier, parts: parts, sources: base.sources, shells: base.shells,
                               targets: base.targets, forbidden: base.forbidden, nodes: base.nodes,
                               intensities: base.intensities, judgement: base.judgement,
                               vertexCount: base.vertexCount - lost, drawCalls: base.drawCalls,
                               boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius)
    }

    func testLostVertexSetsTheCodeReason() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry(Lit.largestID)
        let base: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(entry.level, state: entry.target,
                                                                                    tier: 0)
        var parts: [WavefrontScenePart] = base.parts
        guard let slot = parts.firstIndex(where: { $0.kind == .source }) else {
            XCTFail("\(entry.level.id) needs a source part")
            return
        }
        let whole: WavefrontScenePart = parts[slot]
        parts[slot] = WavefrontScenePart(kind: whole.kind, index: whole.index, role: whole.role,
                                         mesh: Self.withoutLastVertex(whole.mesh), records: whole.records)
        let doctored: WavefrontSceneSnapshot = Self.snapshot(base, parts: parts, lost: 1)
        XCTAssertNotNil(WeavePartCodes.coded(parts[slot], snapshot: doctored, level: entry.level).reason,
                        "the doctored part is refused")

        let healthy: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target, look: try Lit.look(0))
        let sound: Lit.SceneFrames = try Lit.frames(healthy, size: Lit.measureSize, label: "sound")
        let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target, look: try Lit.look(0))
        drawing.useSnapshotForTesting(doctored)
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.drawOrderForTesting = Lit.order(without: [.shells])
        let image: StillImage = try Self.still(host, size: Lit.measureSize)
        let reason: String = drawing.codeReason ?? "nil"
        XCTAssertNotNil(drawing.codeReason, "the uncoded source is recorded")
        XCTAssertTrue(reason.contains("source \(whole.index)"), "the reason names the part: \(reason)")
        XCTAssertNil(drawing.sceneReason, "\(drawing.sceneReason ?? "")")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Lit.finish(host, "lost-vertex")

        let matrix: Mat4 = Lit.viewProjection(doctored)
        let map: WeaveSceneMap = WeaveSceneMap(doctored, level: entry.level, states: Lit.states(entry, doctored),
                                               viewProjection: matrix, size: Lit.measureSize)
        let near: [Bool] = ProjectedCoverage.mask([whole.mesh], viewProjection: matrix, size: Lit.measureSize)
            .dilated(radius: 1).cells
        let withoutSource: StillImage? = sound.without[WeaveProgram.source.rawValue]
        var broken: [Int] = []
        var othersChanged: Int = 0
        var othersLit: Set<Int> = []
        for p in 0..<near.count {
            if map.slots[p] == slot {
                if let withoutSource, !Lit.same(image, withoutSource, p) { broken.append(p) }
            } else if !near[p] {
                if !Lit.same(image, sound.bare, p) { othersChanged += 1 }
                if map.slots[p] >= 0 && StillProbe.isLit(image.rgba, offset: p * 4) { othersLit.insert(map.slots[p]) }
            }
        }
        let most: Double = Lit.brightest(image, broken)
        print("PROBE lit-code \(entry.level.id) \(broken.count) \(String(format: "%.6f", most)) \(reason)")
        XCTAssertGreaterThanOrEqual(broken.count, Lit.leastPixels, "the uncoded part has measured pixels")
        XCTAssertLessThanOrEqual(Lit.encoded(most), Lit.encoded(WeaveShading.glassCap) + Lit.byteStep,
                                 "the uncoded part reaches \(most)")
        XCTAssertEqual(othersChanged, 0, "every other part keeps its lit pixels")
        for (other, part) in parts.enumerated() where other != slot && part.kind != .shells {
            var shows: Bool = false
            for p in 0..<near.count where map.slots[p] == other && !near[p] {
                shows = true
                break
            }
            if shows { XCTAssertTrue(othersLit.contains(other), "\(part.kind) \(part.index) is lit") }
        }
    }

    // MARK: - T-R03G1805-024 fail closed

    func testFallbackDrawsTheFlatScene() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-021")
        let snapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(
            entry.level, state: entry.target, tier: 0)
        XCTAssertGreaterThan(snapshot.parts.count, 2, "the build failure needs more than two parts")
        let flat: WavefrontWeaverGeometryDrawing = WavefrontWeaverGeometryDrawing(snapshot: snapshot)
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let flatImage: StillImage = try Self.still(flatHost, size: Lit.size)
        Lit.finish(flatHost, "flat")

        let setupFailure: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target,
                                                                      look: try Lit.look(0))
        setupFailure.failSetupForTesting = true
        let buildFailure: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target,
                                                                      look: try Lit.look(0))
        buildFailure.failAfterBuildsForTesting = 2
        let source: LitProgramSource = WavefrontWeaverShaders.programSource(
            classIndex: WeaveUnknownClassScene.unknownClass)
        XCTAssertTrue(source.fragment.contains("#error"), "an unknown class has no program")
        let unknown: WeaveUnknownClassScene = WeaveUnknownClassScene(snapshot)
        let cases: [(name: String, scene: any RenderScene, reason: @MainActor () -> String?)] = [
            (name: "setup", scene: setupFailure, reason: { setupFailure.fallbackReason }),
            (name: "build", scene: buildFailure, reason: { buildFailure.fallbackReason }),
            (name: "unknown-class", scene: unknown, reason: { unknown.fallbackReason }),
        ]
        for item in cases {
            let host: RenderHost = try RenderHost(scene: item.scene)
            let image: StillImage = try Self.still(host, size: Lit.size)
            let count: Int = StillProbe.litPixels(image)
            print("PROBE lit-fallback \(item.name) \(count)")
            XCTAssertNotNil(item.reason(), "\(item.name): the failure has a reason")
            XCTAssertNil(host.lastError, "\(item.name): the host keeps presenting")
            XCTAssertGreaterThan(count, 0, "\(item.name): the frame is not empty")
            XCTAssertEqual(image, flatImage, "\(item.name): the frame is the flat scene's")
            Lit.finish(host, "fallback \(item.name)")
        }
    }

    func testForeignSnapshotIsRefused() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-001", in: curriculum)
        let other: WeaveCurriculumEntry = try Lit.entry("ww-021", in: curriculum)
        let foreign: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(
            other.level, state: other.target, tier: 0)
        XCTAssertNotEqual(foreign.levelFingerprint, entry.level.fingerprint, "two levels")
        let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target, look: try Lit.look(0))
        let host: RenderHost = try RenderHost(scene: drawing)
        let before: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertNil(drawing.sceneReason, "\(drawing.sceneReason ?? "")")
        drawing.useSnapshotForTesting(foreign)
        XCTAssertNotNil(drawing.sceneReason, "a snapshot of another level is refused")
        let after: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertEqual(after, before, "the previous picture stays")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        Lit.finish(host, "foreign")
    }

    func testRefusedUpdateKeepsThePicture() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-001")
        let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target, look: try Lit.look(0))
        let host: RenderHost = try RenderHost(scene: drawing)
        let before: StillImage = try Self.still(host, size: Lit.size)
        drawing.update(state: WeaveState(positions: [], phases: []))
        XCTAssertNotNil(drawing.sceneReason, "a state without sources is refused")
        let kept: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertEqual(kept, before, "the previous picture stays")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        drawing.update(state: entry.level.startState)
        XCTAssertNil(drawing.sceneReason, "an accepted state clears the reason")
        let moved: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertNotEqual(moved, before, "an accepted state changes the picture")
        Lit.finish(host, "refused-update")
    }

    // MARK: - T-R03G1805-024 lifecycle

    func testLifecycleRedrawsTheFirstFrame() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-001")
        let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
            entry, state: entry.target, tier: 0)
        let drawing: WavefrontWeaverLitDrawing = final.drawing
        let host: RenderHost = try RenderHost(scene: final.scene)
        let first: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertGreaterThan(StillProbe.litPixels(first), 0, "the first frame shows the scene")
        XCTAssertGreaterThan(drawing.gpuParts, 0, "the first frame builds the parts")

        drawing.releaseGPU()
        XCTAssertEqual(drawing.gpuParts, 0, "releaseGPU holds no part")
        let afterRelease: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertEqual(afterRelease, first, "the frame after releaseGPU")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        XCTAssertEqual(drawing.gpuParts, 0, "the memory warning releases every part")
        let afterWarning: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertEqual(afterWarning, first, "the frame after the memory warning")

        let generation: Int = host.generation
        host.recreateContext()
        XCTAssertNotEqual(host.generation, generation, "a new context generation")
        let afterRecreate: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertEqual(afterRecreate, first, "the frame on the new context")

        let small: StillImage = try Self.still(host, size: Self.flashSize)
        XCTAssertEqual(small.width, Self.flashSize, "the resized frame")
        let afterResize: StillImage = try Self.still(host, size: Lit.size)
        XCTAssertEqual(afterResize, first, "the frame after a resize and back")

        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-lifecycle \(afterRelease == first) \(afterWarning == first) \(afterRecreate == first) "
              + "\(afterResize == first)")
        Lit.finish(host, "lifecycle")
    }

    /// The source a move steps or turns.
    static func source(of move: WeaveMove) -> Int {
        switch move {
        case .move(let source, _): return source
        case .turn(let turn): return turn.control
        }
    }

    func testAStepRecodesAtMostTwoParts() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry(Lit.largestID)
        let level: WavefrontWeaverLevel = entry.level
        let start: WeaveState = level.startState
        var step: WeaveMove?
        var turn: WeaveMove?
        for move in WavefrontWeaverField.moves(level, start) {
            switch move {
            case .move: if step == nil { step = move }
            case .turn: if turn == nil { turn = move }
            }
        }
        var chosen: [WeaveMove] = []
        if let step { chosen.append(step) }
        if let turn { chosen.append(turn) }
        XCTAssertFalse(chosen.isEmpty, "\(level.id) has a move at its start")
        for move in chosen {
            guard let next = WavefrontWeaverField.applied(level, start, move) else {
                XCTFail("\(move) is not applied")
                continue
            }
            let moved: Int = Self.source(of: move)
            let drawing: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: start, look: try Lit.look(0))
            let host: RenderHost = try RenderHost(scene: drawing)
            _ = try Self.still(host, size: Self.flashSize)
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            // The renderers are held here, so an address cannot be used again by a new one.
            var before: [String: ShaderMeshRenderer] = [:]
            for part in try WavefrontWeaverSceneCompiler.compile(level, state: start, tier: 0).parts {
                before["\(part.kind.rawValue) \(part.index)"] = drawing.renderer(part.kind, part.index)
            }
            drawing.update(state: next)
            XCTAssertNil(drawing.sceneReason, "\(drawing.sceneReason ?? "")")
            _ = try Self.still(host, size: Self.flashSize)
            var recoded: Int = 0
            for part in try WavefrontWeaverSceneCompiler.compile(level, state: next, tier: 0).parts {
                let name: String = "\(part.kind.rawValue) \(part.index)"
                guard let now = drawing.renderer(part.kind, part.index) else {
                    XCTFail("\(name) has no renderer")
                    continue
                }
                if let old = before[name], old === now { continue }
                switch part.kind {
                case .source, .shells:
                    recoded += 1
                    XCTAssertEqual(part.index, moved, "\(move): \(name) of another source was rebuilt")
                case .nodes:
                    break
                case .ground, .rocks, .marks:
                    XCTFail("\(move): \(name) was rebuilt")
                }
            }
            print("PROBE lit-step \(level.id) recoded \(recoded) builds \(drawing.partBuilds - builds)")
            XCTAssertGreaterThan(recoded, 0, "\(move): the stepped source is coded again")
            XCTAssertLessThanOrEqual(recoded, 2, "\(move): the source and its shells only")
            XCTAssertLessThanOrEqual(drawing.partBuilds - builds, 3, "\(move): those two and the nodes")
            XCTAssertEqual(drawing.programBuilds, programs, "\(move): no program is built again")
            XCTAssertNil(drawing.fallbackReason, "\(drawing.fallbackReason ?? "")")
            Lit.finish(host, "step")
        }
    }

    func testPlayFingerprintIsUnchanged() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry("ww-041")
        let play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: entry.level)
        let before: String = play.fingerprint
        let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
            entry, state: play.state, tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        for frame in 0..<10 {
            final.drawing.setBeat(frame)
            _ = try Self.still(host, size: Self.flashSize, time: Double(frame) / 60)
        }
        XCTAssertNil(final.drawing.fallbackReason, "the lit drawing drew")
        Lit.finish(host, "play")
        print("PROBE lit-play \(entry.level.id) \(play.fingerprint == before)")
        XCTAssertEqual(play.fingerprint, before, "the play fingerprint is unchanged after 10 frames")
        XCTAssertEqual(WavefrontWeaverPlay(level: entry.level).fingerprint, before, "a fresh play is unchanged")
    }

    func testLargestViewKeepsItsGlow() throws {
        let entry: WeaveCurriculumEntry = try Lit.entry(Lit.largestID)
        let width: Int = Self.largestWidth
        let height: Int = Self.largestHeight
        let plain: WavefrontWeaverLitDrawing = try Lit.drawing(entry, state: entry.target, look: try Lit.look(0))
        let host: RenderHost = try RenderHost(scene: plain)
        let unlit: StillImage = try host.renderOffscreen(width: width, height: height, time: 0)
        let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try Lit.finalScene(
            entry, state: entry.target, tier: 0)
        host.replaceScene(final.scene)
        let image: StillImage = try host.renderOffscreen(width: width, height: height, time: 0)
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        XCTAssertFalse(final.scene.bypassEffects, "the glow is not bypassed")
        let order: [String] = final.scene.renderer?.lastOrder ?? []
        XCTAssertFalse(order.isEmpty, "the glow's passes run")
        XCTAssertTrue(image.width == width && image.height == height, "the full view is drawn")
        XCTAssertNotEqual(image, unlit, "the glow changes the picture")
        print("PROBE lit-largest \(width)x\(height) passes \(order.count)")
        Lit.finish(host, "largest")
    }
}
#endif
