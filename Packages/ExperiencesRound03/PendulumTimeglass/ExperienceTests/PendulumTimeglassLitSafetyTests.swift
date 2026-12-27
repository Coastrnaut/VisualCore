// PendulumTimeglassLitSafetyTests — feature R03-G19-05 T-R03G1905-026, T-R03G1905-030 (agent A) (US4; US5;
// FR-R03G1905-006, 009 … 011; SC-R03G1905-006, 007; plan row 27). The lit Pendulum Timeglass in motion and in trouble,
// on real GL frames at 128 × 128 px unless a test says otherwise. Runs without the stills' write switch.
//   - beatDoesNotFlash: pt-033's target over 240 frames of the beat; stepsDoNotFlash: 60 frames alternating between its
//     ticks 2 and 3 at N = 16. No 8 × 8 region of the final render shows more than 3 flashes in any 60-frame window by
//     the shared `FlashCounter` (`PROBE flash <test> <most> change <largest region change>`); the steps' largest region
//     change is at least 0.1, so the counter had something to count. Within one step no renderer is built.
//   - reduceFlashingHalvesTheGlowAndLimits: the graph's intensity is half, the glow graph's limiter runs once, the band
//     gain is 0.3 … 0.7 of the full one and the beat runs on (`PROBE reduce-flashing <id> <ratio>`).
//   - reduceMotionHoldsTheBeatAndCuts: two beats draw equal bytes, and any frame of a step draws the end tick.
//   - refusedUpdateKeepsThePicture (T-R03G1905-047): a tick beyond the horizon sets `sceneReason` and keeps the picture
//     byte for byte; a good request clears the reason and moves the picture. badStepsDrawTheEndTick: a jump of two
//     ticks, frame -1, frame N + 1 and length 0 each draw the end tick. nilLengthIsTheLooks: `length` nil draws the
//     step of the look's transition length.
//   - oneRequestRecodesOnlyWhatChanged (T-R03G1905-048): one toggle codes at most the toggled pendulum's dial, echoes
//     and pendulum parts and the verdict (an echo stack has no codes; its pass through the cache is counted), one tick
//     the cursor and the pendulums that moved, a frame within a step nothing; every other part keeps its renderer
//     (`PROBE recode <request> <codings> <builds>`).
//   - brokenProgramsDrawTheFlatScene: a refused setup and a refused build after two parts set `fallbackReason` and draw
//     the flat scene of R03-G19-04.
//   - overQuotaGlowPassesTheSceneThrough: with a graph made heavier than the memory quota at 2,048 px the effect scene
//     records `EffectGraphError.overQuota` and presents the lit scene without a glow (`PROBE over-quota <edge>
//     <passes>`).
//   - uncodedMarksDoNotGlow: a marks part that lost its last vertex is drawn uncoded: `codeReason` names it, its badges
//     stay at or below the cap, every other glowing class still glows and nothing falls back.
//   - lifecycleRedrawsTheFirstFrame: `releaseGPU()`, the memory warning, a context recreation and a resize to 256 px
//     and back each redraw the first frame byte for byte; tierChangeDrawsTheTier: `apply` of tier 3 draws what a fresh
//     tier-3 scene draws, without a glow.
//   - drawingLeavesThePlayUntouched: `PendulumTimeglassPlay.fingerprint` is unchanged after frames of beats and steps.
// Every host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assert.
#if os(iOS)
import Foundation
import PendulumTimeglassCore
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import XCTest
@testable import PendulumTimeglassExperience
@testable import PendulumTimeglassScene

/// The motion, fallback and lifecycle tests of the lit drawing (see the file header).
@MainActor
final class PendulumTimeglassLitSafetyTests: XCTestCase {
    /// The frame edge and the flash region's edge in pixels.
    static let size: Int = 128
    static let regionSize: Int = 8
    /// The flash rule: at most 3 flashes in 60 frames, swings of at least 0.1 with a darker state below 0.8.
    static let flashWindow: Int = 60
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    static let flashLimit: Int = 3
    /// The least largest region change of the alternating steps.
    static let leastChange: Double = 0.1
    /// The level, ticks, length and frames of the motion tests.
    static let movingID: String = "pt-033"
    static let lowTick: Int = 2
    static let highTick: Int = 3
    static let stepLength: Int = 16
    static let stepFrames: Int = 60
    static let beatFrames: Int = 240
    /// A beat far from 0 in every variety's period.
    static let laterBeat: Int = 60
    /// The bounds of the reduced glow's band gain ratio.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7

    /// The most flashes of any region and the largest region change of a series of frames.
    struct FlashReading {
        let most: Int
        let change: Double
    }

    /// Reads the region means of `frames` (one array per frame) as time series.
    static func flashes(_ frames: [[Double]]) -> FlashReading {
        guard let first = frames.first else { return FlashReading(most: 0, change: 0) }
        var most: Int = 0
        var change: Double = 0
        for region in 0..<first.count {
            var series: [Double] = []
            series.reserveCapacity(frames.count)
            for frame in frames where region < frame.count { series.append(frame[region]) }
            most = max(most, FlashCounter.mostInWindow(series, window: flashWindow, swing: flashSwing,
                                                       darker: flashDarker))
            change = max(change, (series.max() ?? 0) - (series.min() ?? 0))
        }
        return FlashReading(most: most, change: change)
    }

    /// The region means of one frame.
    static func regions(_ image: StillImage) -> [Double] {
        FlashCounter.regionMeans(rgba: image.rgba, width: image.width, height: image.height, region: regionSize)
    }

    /// The motion level's target at tick 2 or 3, at rest.
    static func moving(_ tick: Int = 2) throws -> TimeglassLitShot { try TimeglassLitShot.target(movingID, tick: tick) }

    /// `mesh` without its last vertex and the triangles that use it.
    static func withoutLastVertex(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        let last: UInt32 = UInt32(mesh.positions.count - 1)
        copy.positions.removeLast()
        if copy.normals.count > Int(last) { copy.normals.removeLast() }
        if copy.uvs.count > Int(last) { copy.uvs.removeLast() }
        var indices: [UInt32] = []
        indices.reserveCapacity(mesh.indices.count)
        for t in 0..<mesh.triangleCount {
            let corners: [UInt32] = Array(mesh.indices[(t * 3)..<(t * 3 + 3)])
            if !corners.contains(last) { indices.append(contentsOf: corners) }
        }
        copy.indices = indices
        return copy
    }

    /// `snapshot` whose marks part lost its last vertex.
    static func damaged(_ snapshot: TimeglassSceneSnapshot) -> TimeglassSceneSnapshot {
        var parts: [TimeglassScenePart] = []
        for part in snapshot.parts {
            guard part.kind == .marks else {
                parts.append(part)
                continue
            }
            parts.append(TimeglassScenePart(kind: part.kind, index: part.index, role: part.role,
                                            mesh: withoutLastVertex(part.mesh), records: part.records))
        }
        return TimeglassSceneSnapshot(
            levelFingerprint: snapshot.levelFingerprint, schedule: snapshot.schedule, tick: snapshot.tick,
            tier: snapshot.tier, detailTier: snapshot.detailTier, parts: parts, echoes: snapshot.echoes,
            pendulums: snapshot.pendulums, verdict: snapshot.verdict, readout: snapshot.readout,
            judgement: snapshot.judgement, vertexCount: snapshot.vertexCount - 1, drawCalls: snapshot.drawCalls,
            boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    // MARK: - T-R03G1905-026 flashes

    func testBeatDoesNotFlash() throws {
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            try Self.moving(), look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        var frames: [[Double]] = []
        for beat in 0..<Self.beatFrames {
            made.drawing.setBeat(beat)
            frames.append(Self.regions(try TimeglassLitFixture.frame(host, size: Self.size, time: Double(beat) / 60)))
        }
        TimeglassLitFixture.expectLit(made.drawing, "beat")
        XCTAssertNil(made.scene.lastError, "\(String(describing: made.scene.lastError))")
        TimeglassLitFixture.finish(host, "beat")
        XCTAssertEqual(frames.first?.count, (Self.size / Self.regionSize) * (Self.size / Self.regionSize))
        let reading: FlashReading = Self.flashes(frames)
        print("PROBE flash beat \(reading.most) change \(String(format: "%.4f", reading.change))")
        XCTAssertLessThanOrEqual(reading.most, Self.flashLimit, "flashes in one 60-frame window")
        XCTAssertGreaterThan(reading.change, 0, "the beat moves the picture")
    }

    func testStepsDoNotFlash() throws {
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            try Self.moving(), look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        var frames: [[Double]] = []
        var buildsInStep: Int = 0
        for number in 0..<Self.stepFrames {
            let forward: Bool = (number / Self.stepLength) % 2 == 0
            let frame: Int = number % Self.stepLength
            made.drawing.setTransition(from: forward ? Self.lowTick : Self.highTick,
                                       to: forward ? Self.highTick : Self.lowTick, frame: frame,
                                       length: Self.stepLength)
            made.drawing.setBeat(number)
            let builds: Int = made.drawing.partBuilds
            let bounded: Bool = made.drawing.retiredCount > LitPartDrawing<Int>.retiredLimit
            frames.append(Self.regions(try TimeglassLitFixture.frame(host, size: Self.size,
                                                                     time: Double(number) / 60)))
            // Frame 0 rests on the start tick; from frame 2 on the snapshot of the lower tick is already drawn. Past
            // the shared bound on superseded renderers one frame rebuilds every part, whatever it draws.
            if frame >= 2, !bounded { buildsInStep += made.drawing.partBuilds - builds }
        }
        TimeglassLitFixture.expectLit(made.drawing, "steps")
        XCTAssertNil(made.scene.lastError, "\(String(describing: made.scene.lastError))")
        TimeglassLitFixture.finish(host, "steps")
        XCTAssertEqual(buildsInStep, 0, "a step changes uniforms only")
        let reading: FlashReading = Self.flashes(frames)
        print("PROBE flash steps \(reading.most) change \(String(format: "%.4f", reading.change))")
        XCTAssertLessThanOrEqual(reading.most, Self.flashLimit, "flashes in one 60-frame window")
        XCTAssertGreaterThanOrEqual(reading.change, Self.leastChange, "the largest region change")
    }

    // MARK: - T-R03G1905-026 Reduce Flashing and Reduce Motion

    func testReduceFlashingHalvesTheGlowAndLimits() throws {
        let shot: TimeglassLitShot = try Self.moving()
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let full: Double = try XCTUnwrap(look.glow, "tier 0 has a glow").intensity
        let size: Int = TimeglassLitFixture.measureSize
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            shot, look: look, reduceFlashing: true)
        let glow: EffectPassDescription? = made.scene.graph.passes.first { $0.id == GlowSetting.passID }
        XCTAssertEqual(glow?.params["intensity"] ?? [], [full * 0.5], "half the glow's intensity")
        let host: RenderHost = try RenderHost(scene: made.scene)
        let reduced: StillImage = try TimeglassLitFixture.frame(host, size: size)
        TimeglassLitFixture.expectLit(made.drawing, "reduce flashing")
        XCTAssertNil(made.scene.lastError, "\(String(describing: made.scene.lastError))")
        let order: [String] = made.scene.renderer?.lastOrder ?? []
        XCTAssertEqual(order.filter { $0 == GlowSetting.flashLimitPassID }.count, 1, "one limiter: \(order)")
        XCTAssertFalse(order.contains(EffectScene.flashLimitPassID), "no second limiter: \(order)")
        TimeglassLitFixture.finish(host, "reduce flashing")

        let glowing: StillImage = try TimeglassLitFixture.final(shot, look: look, size: size)
        let plain: StillImage = try TimeglassLitFixture.plain(shot, look: look, size: size)
        let source: ProjectedCoverage = try shot.footprint(look: look, size: plain.width).silhouette {
            TimeglassFootprint.glowing.contains($0.partClass)
        }
        var gains: [Double] = []
        for image in [glowing, reduced] {
            let band: GlowBandStatistic = ProjectedCoverage.glowBand(
                source: source, parts: source, bandRadius: 4, farRadius: 16,
                glowing: { (p: Int) in FlashCounter.linearLuminance(rgba: image.rgba, offset: p * 4) },
                plain: { (p: Int) in FlashCounter.linearLuminance(rgba: plain.rgba, offset: p * 4) })
            gains.append(band.gain)
        }
        let ratio: Double = gains[0] > 0 ? gains[1] / gains[0] : 0
        print("PROBE reduce-flashing \(Self.movingID) \(String(format: "%.3f", ratio))")
        XCTAssertGreaterThanOrEqual(ratio, Self.reducedLow, "band gains \(gains)")
        XCTAssertLessThanOrEqual(ratio, Self.reducedHigh, "band gains \(gains)")

        let running: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(shot, look: look)
        running.setReduceFlashing(true)
        let beatHost: RenderHost = try RenderHost(scene: running)
        let first: StillImage = try TimeglassLitFixture.frame(beatHost, size: Self.size)
        running.setBeat(Self.laterBeat)
        let later: StillImage = try TimeglassLitFixture.frame(beatHost, size: Self.size)
        TimeglassLitFixture.finish(beatHost, "reduce flashing beat")
        XCTAssertNotEqual(first, later, "the beat runs on under Reduce Flashing")
    }

    func testReduceMotionHoldsTheBeatAndCuts() throws {
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            try Self.moving(), look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        made.drawing.setReduceMotion(true)
        let first: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        made.drawing.setBeat(Self.laterBeat)
        let held: StillImage = try TimeglassLitFixture.frame(host, size: Self.size, time: 1)
        made.drawing.setTransition(from: Self.lowTick, to: Self.highTick, frame: 4, length: Self.stepLength)
        let cut: StillImage = try TimeglassLitFixture.frame(host, size: Self.size, time: 2)
        made.drawing.setReduceMotion(false)
        made.drawing.setTransition(from: Self.lowTick, to: Self.highTick, frame: 4, length: Self.stepLength)
        let step: StillImage = try TimeglassLitFixture.frame(host, size: Self.size, time: 3)
        // Turned on in the middle of a step, the next frame is the step's end tick.
        made.drawing.setReduceMotion(true)
        let late: StillImage = try TimeglassLitFixture.frame(host, size: Self.size, time: 4)
        TimeglassLitFixture.expectLit(made.drawing, "reduce motion")
        TimeglassLitFixture.finish(host, "reduce motion")
        let end: StillImage = try TimeglassLitFixture.final(try Self.moving(Self.highTick), look: look, size: Self.size)
        print("PROBE reduce-motion \(Self.movingID) \(first == held) \(cut == end)")
        XCTAssertEqual(first, held, "two beats draw the same frame")
        XCTAssertEqual(cut, end, "a step is cut to its end tick")
        XCTAssertEqual(late, end, "a running step is cut to its end tick")
        XCTAssertNotEqual(step, end, "without Reduce Motion the step is drawn")
    }

    // MARK: - T-R03G1905-047 refused and cut requests

    func testRefusedUpdateKeepsThePicture() throws {
        let shot: TimeglassLitShot = try Self.moving(Self.lowTick)
        let drawing: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(
            shot, look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        let before: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        XCTAssertNil(drawing.sceneReason, drawing.sceneReason ?? "")
        drawing.update(schedule: shot.schedule, tick: shot.entry.level.horizon + 1)
        XCTAssertNotNil(drawing.sceneReason, "a tick beyond the horizon is refused")
        let kept: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        XCTAssertEqual(kept, before, "the previous picture stays")
        XCTAssertNotNil(drawing.sceneReason, "a frame does not clear the reason")
        XCTAssertNil(drawing.fallbackReason, drawing.fallbackReason ?? "")
        drawing.update(schedule: shot.schedule, tick: Self.highTick)
        XCTAssertNil(drawing.sceneReason, "an accepted request clears the reason")
        let moved: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        XCTAssertNotEqual(moved, before, "an accepted request changes the picture")
        TimeglassLitFixture.expectLit(drawing, "refused update")
        TimeglassLitFixture.finish(host, "refused update")
    }

    func testBadStepsDrawTheEndTick() throws {
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let shot: TimeglassLitShot = try Self.moving(Self.lowTick)
        let end: StillImage = try TimeglassLitFixture.plain(try Self.moving(Self.highTick), look: look,
                                                            size: Self.size)
        let drawing: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let cases: [(name: String, from: Int, frame: Int, length: Int)] = [
            (name: "jump", from: Self.highTick - 2, frame: 4, length: Self.stepLength),
            (name: "frame -1", from: Self.lowTick, frame: -1, length: Self.stepLength),
            (name: "frame N + 1", from: Self.lowTick, frame: Self.stepLength + 1, length: Self.stepLength),
            (name: "length 0", from: Self.lowTick, frame: 0, length: 0),
        ]
        for item in cases {
            drawing.update(schedule: shot.schedule, tick: item.from)
            let start: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
            XCTAssertNotEqual(start, end, "\(item.name): the start tick is another picture")
            drawing.setTransition(from: item.from, to: Self.highTick, frame: item.frame, length: item.length)
            let cut: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
            XCTAssertEqual(cut, end, "\(item.name): the end tick is drawn")
        }
        TimeglassLitFixture.expectLit(drawing, "bad steps")
        TimeglassLitFixture.finish(host, "bad steps")
    }

    func testNilLengthIsTheLooks() throws {
        // pt-058 swings at 1.05: its length is 17, neither the table's 18 nor the least length 16.
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let shot: TimeglassLitShot = try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: 0)
        let length: Int = look.transitionLength(variety: shot.variety)
        XCTAssertNotEqual(length, look.transitionFrames, "the variety changes the length")
        let drawing: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.setTransition(from: 0, to: 1, frame: 6)
        let present: TimeglassPresent = drawing.present
        let implied: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        drawing.setTransition(from: 0, to: 1, frame: 6, length: look.transitionFrames)
        XCTAssertNotEqual(drawing.present, present, "another length is another present")
        drawing.setTransition(from: 0, to: 1, frame: 6, length: length)
        XCTAssertEqual(drawing.present, present, "nil takes the look's length")
        let named: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        XCTAssertEqual(implied, named, "the same frame of the step")
        TimeglassLitFixture.expectLit(drawing, "nil length")
        TimeglassLitFixture.finish(host, "nil length")
    }

    // MARK: - T-R03G1905-048 recode bounds

    /// The meshes of `snapshot` by part key.
    static func meshes(_ snapshot: TimeglassSceneSnapshot) -> [TimeglassLitKey: Mesh] {
        var out: [TimeglassLitKey: Mesh] = [:]
        for part in snapshot.parts { out[TimeglassLitKey(kind: part.kind, index: part.index)] = part.mesh }
        return out
    }

    /// Runs `request` on `drawing`, which shows `old`, draws one frame and checks that only the parts of `new` with
    /// another mesh were coded and built, that all of them are in `allowed` and that the others keep their renderer.
    func checkRecodes(_ name: String, _ drawing: PendulumTimeglassLitDrawing, _ host: RenderHost,
                      from old: TimeglassSceneSnapshot, to new: TimeglassSceneSnapshot,
                      allowed: Set<TimeglassLitKey>, request: () -> Void) throws {
        let before: [TimeglassLitKey: Mesh] = Self.meshes(old)
        // The renderers are held here, so an address cannot be used again by a new one.
        var renderers: [TimeglassLitKey: ShaderMeshRenderer] = [:]
        for part in old.parts {
            renderers[TimeglassLitKey(kind: part.kind, index: part.index)] = drawing.renderer(part.kind, part.index)
        }
        XCTAssertEqual(renderers.count, before.count, "\(name): every part is built before")
        let codings: Int = drawing.codings
        let builds: Int = drawing.partBuilds
        request()
        _ = try TimeglassLitFixture.frame(host, size: Self.size)
        TimeglassLitFixture.expectLit(drawing, name)
        var changed: Int = 0
        for part in new.parts {
            let key: TimeglassLitKey = TimeglassLitKey(kind: part.kind, index: part.index)
            let label: String = "\(name): \(part.kind.rawValue) \(part.index)"
            if let kept = before[key], kept == part.mesh {
                XCTAssertTrue(drawing.renderer(part.kind, part.index) === renderers[key], "\(label) was rebuilt")
            } else {
                changed += 1
                XCTAssertTrue(allowed.contains(key), "\(label) may not change")
            }
        }
        print("PROBE recode \(name) \(drawing.codings - codings) \(drawing.partBuilds - builds)")
        XCTAssertLessThanOrEqual(drawing.codings - codings, allowed.count, "\(name): the allowed parts only")
        XCTAssertEqual(drawing.codings - codings, changed, "\(name): the changed parts are coded once")
        XCTAssertEqual(drawing.partBuilds - builds, changed, "\(name): the changed parts are built once")
    }

    func testOneRequestRecodesOnlyWhatChanged() throws {
        let entry: TimeglassCurriculumEntry = try TimeglassLitShot.entry("pt-058")
        let level: PendulumTimeglassLevel = entry.level
        let start: TimeglassSchedule = level.startSchedule
        let toggle: TimeglassToggle = try XCTUnwrap(PendulumTimeglassRun.moves(level, start).first)
        let next: TimeglassSchedule = try XCTUnwrap(PendulumTimeglassRun.applied(level, start, toggle))
        let tick: Int = Self.lowTick
        let shot: TimeglassLitShot = TimeglassLitShot(entry: entry, schedule: start, tick: tick, step: nil)
        let toggled: TimeglassLitShot = TimeglassLitShot(entry: entry, schedule: next, tick: tick, step: nil)
        let later: TimeglassLitShot = TimeglassLitShot(entry: entry, schedule: next, tick: tick + 1, step: nil)
        let old: TimeglassSceneSnapshot = try shot.snapshot()
        let changed: TimeglassSceneSnapshot = try toggled.snapshot()
        let moved: TimeglassSceneSnapshot = try later.snapshot()
        let drawing: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(
            shot, look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try TimeglassLitFixture.frame(host, size: Self.size)

        let own: Set<TimeglassLitKey> = [
            TimeglassLitKey(kind: .dial, index: toggle.pendulum),
            TimeglassLitKey(kind: .echoes, index: toggle.pendulum),
            TimeglassLitKey(kind: .pendulum, index: toggle.pendulum), TimeglassLitKey(kind: .verdict, index: 0),
        ]
        let codings: Int = drawing.codings
        try checkRecodes("toggle", drawing, host, from: old, to: changed, allowed: own) {
            drawing.update(schedule: next, tick: tick)
        }
        XCTAssertGreaterThan(drawing.codings, codings, "the toggled dial is coded again")

        var stepped: Set<TimeglassLitKey> = [TimeglassLitKey(kind: .cursor, index: 0)]
        for (index, record) in moved.pendulums.enumerated() where record.position != changed.pendulums[index].position {
            stepped.insert(TimeglassLitKey(kind: .pendulum, index: index))
        }
        let rested: Int = drawing.codings
        try checkRecodes("tick", drawing, host, from: changed, to: moved, allowed: stepped) {
            drawing.update(schedule: next, tick: tick + 1)
        }
        XCTAssertGreaterThan(drawing.codings, rested, "the cursor is coded again")

        // Forward and back over the step above the drawn tick: uniforms only.
        for frame in [1, 9, 17] {
            try checkRecodes("forward \(frame)", drawing, host, from: moved, to: moved, allowed: []) {
                drawing.setTransition(from: tick + 1, to: tick + 2, frame: frame, length: 18)
            }
            XCTAssertGreaterThan(drawing.present.share, 0, "frame \(frame) lies within the step")
            try checkRecodes("back \(frame)", drawing, host, from: moved, to: moved, allowed: []) {
                drawing.setTransition(from: tick + 2, to: tick + 1, frame: frame, length: 18)
            }
        }
        TimeglassLitFixture.finish(host, "recode bounds")
    }

    // MARK: - T-R03G1905-030 fail-closed paths

    func testBrokenProgramsDrawTheFlatScene() throws {
        let shot: TimeglassLitShot = try TimeglassLitShot.target("pt-021")
        let look: TimeglassLook = try TimeglassLitFixture.look()
        let flat: PendulumTimeglassGeometryDrawing = PendulumTimeglassGeometryDrawing(snapshot: try shot.snapshot())
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let expected: StillImage = try TimeglassLitFixture.frame(flatHost, size: Self.size)
        XCTAssertNil(flat.failureReason, flat.failureReason ?? "")
        TimeglassLitFixture.finish(flatHost, "flat")
        XCTAssertGreaterThan(StillProbe.litPixels(expected), 0, "the flat scene is not empty")
        for name in ["setup", "build"] {
            let drawing: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(shot, look: look)
            if name == "setup" {
                drawing.failSetupForTesting = true
            } else {
                drawing.failAfterBuildsForTesting = 2
            }
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
            print("PROBE lit-fallback \(name) \(image == expected) \(drawing.fallbackReason ?? "none")")
            XCTAssertNotNil(drawing.fallbackReason, "\(name): the reason is reported")
            XCTAssertEqual(drawing.gpuParts, 0, "\(name): no lit renderer is kept")
            XCTAssertEqual(image, expected, "\(name): the flat scene is drawn")
            TimeglassLitFixture.finish(host, name)
        }
    }

    func testOverQuotaGlowPassesTheSceneThrough() throws {
        // A view whose glow graph alone exceeds the quota is too large for the lit targets themselves (the fallback
        // test covers that), so the graph is made heavier instead: full-size limiter passes at a view that draws lit.
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            try Self.moving(), look: try TimeglassLitFixture.look(), reduceFlashing: true)
        let edge: Int = 2_048
        var graph: EffectGraphDescription = made.scene.graph
        let limiter: EffectPassDescription = try XCTUnwrap(graph.passes.last)
        while (try? EffectGraphValidator.validate(graph, width: edge, height: edge)) != nil {
            var pass: EffectPassDescription = limiter
            let source: String = graph.output
            pass.id = "heavy-\(graph.passes.count)"
            pass.output = pass.id
            pass.inputs = limiter.inputs.mapValues { (_: String) -> String in source }
            graph.passes.append(pass)
            graph.output = pass.output
        }
        made.scene.graph = graph
        let host: RenderHost = try RenderHost(scene: made.scene)
        XCTAssertLessThanOrEqual(edge, host.maxRenderSize, "the refused view can be drawn")
        XCTAssertLessThanOrEqual(edge * edge, RenderHost.maxOffscreenPixels, "the refused view can be drawn")
        let refused: StillImage = try TimeglassLitFixture.frame(host, size: edge)
        let error: Error? = made.scene.lastError
        made.scene.bypassEffects = true
        let plain: StillImage = try TimeglassLitFixture.frame(host, size: edge)
        TimeglassLitFixture.expectLit(made.drawing, "over quota")
        TimeglassLitFixture.finish(host, "over quota")
        if case EffectGraphError.overQuota? = error as? EffectGraphError {
            print("PROBE over-quota \(edge) \(graph.passes.count)")
        } else {
            XCTFail("expected an over-quota error at \(edge) px, got \(String(describing: error))")
        }
        XCTAssertEqual(refused.rgba.count, plain.rgba.count)
        // One pixel in 101 is read: the frame has more than 4 million.
        var different: Int = 0
        var lit: Int = 0
        var p: Int = 0
        while p < plain.width * plain.height {
            for c in 0..<3 where refused.rgba[p * 4 + c] != plain.rgba[p * 4 + c] { different += 1 }
            if StillProbe.isLit(plain.rgba, offset: p * 4) { lit += 1 }
            p += 101
        }
        XCTAssertEqual(different, 0, "the lit scene is presented without a glow")
        XCTAssertGreaterThan(lit, 0, "the scene is not empty")
    }

    func testUncodedMarksDoNotGlow() throws {
        let shot: TimeglassLitShot = try TimeglassLitShot.target("pt-061")
        let look: TimeglassLook = try TimeglassLitFixture.steadyLook()
        let snapshot: TimeglassSceneSnapshot = try shot.snapshot()
        let size: Int = TimeglassLitFixture.measureSize
        let footprint: TimeglassFootprint = try shot.footprint(look: look, size: size)
        let drawing: PendulumTimeglassLitDrawing = try TimeglassLitFixture.drawing(shot, look: look)
        drawing.useSnapshotForTesting(Self.damaged(snapshot))
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try TimeglassLitFixture.frame(host, size: size)
        XCTAssertEqual(drawing.gpuParts, snapshot.parts.count + 1, "every part and the backdrop")
        XCTAssertNil(drawing.fallbackReason, drawing.fallbackReason ?? "")
        let reason: String = drawing.codeReason ?? ""
        XCTAssertTrue(reason.contains("marks"), "the reason names the part: \(reason)")
        // A sound request codes every part again.
        drawing.update(schedule: shot.schedule, tick: shot.tick)
        let sound: StillImage = try TimeglassLitFixture.frame(host, size: size)
        TimeglassLitFixture.expectLit(drawing, "sound again")
        TimeglassLitFixture.finish(host, "uncoded marks")
        for partClass in [TimeglassPartClass.markLit, .echoPresent, .ringSynced] {
            let mask: ProjectedCoverage = footprint.visible(least: TimeglassLitFixture.leastPixels) {
                $0.partClass == partClass
            }.mask
            let reading: (mean: Double, pixels: Int) = TimeglassLitFixture.mean(image, mask)
            let again: Double = TimeglassLitFixture.mean(sound, mask).mean
            print("PROBE uncoded \(partClass) \(String(format: "%.5f %.5f", reading.mean, again)) \(reading.pixels)")
            XCTAssertGreaterThanOrEqual(reading.pixels, TimeglassLitFixture.leastPixels, "\(partClass)")
            XCTAssertGreaterThan(again, TimeglassShading.cap, "\(partClass): glows when coded")
            if partClass == .markLit {
                XCTAssertLessThanOrEqual(TimeglassLitFixture.encoded(reading.mean),
                                         TimeglassLitFixture.encoded(TimeglassShading.cap) + 1.0 / 255,
                                         "uncoded badges do not emit")
            } else {
                XCTAssertEqual(reading.mean, again, accuracy: 0.05, "\(partClass): the other parts stay lit")
            }
        }
    }

    // MARK: - T-R03G1905-030 lifecycle

    func testLifecycleRedrawsTheFirstFrame() throws {
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            try TimeglassLitShot.start("pt-058", from: 0, to: 1, frame: 9), look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        XCTAssertEqual(made.drawing.gpuParts, 0, "nothing is built before the first frame")
        let first: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        let parts: Int = made.drawing.gpuParts
        XCTAssertGreaterThan(parts, 0)

        made.drawing.releaseGPU()
        XCTAssertEqual(made.drawing.gpuParts, 0, "releaseGPU")
        XCTAssertEqual(try TimeglassLitFixture.frame(host, size: Self.size), first, "after releaseGPU")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        XCTAssertEqual(made.drawing.gpuParts, 0, "memory warning")
        XCTAssertEqual(try TimeglassLitFixture.frame(host, size: Self.size), first, "after the memory warning")

        let generation: Int = host.generation
        host.recreateContext()
        XCTAssertNotEqual(host.generation, generation, "a new context")
        XCTAssertEqual(try TimeglassLitFixture.frame(host, size: Self.size), first, "on the new context")

        let large: StillImage = try TimeglassLitFixture.frame(host, size: Self.size * 2)
        XCTAssertNotEqual(large.rgba.count, first.rgba.count)
        XCTAssertEqual(try TimeglassLitFixture.frame(host, size: Self.size), first, "after a resize and back")

        XCTAssertEqual(made.drawing.gpuParts, parts, "the same parts are held")
        TimeglassLitFixture.expectLit(made.drawing, "lifecycle")
        XCTAssertNil(made.scene.lastError, "\(String(describing: made.scene.lastError))")
        TimeglassLitFixture.finish(host, "lifecycle")
        XCTAssertEqual(made.drawing.gpuParts, 0, "nothing is held after the host")
    }

    func testTierChangeDrawsTheTier() throws {
        let shot: TimeglassLitShot = try TimeglassLitShot.target("pt-041")
        let low: TimeglassLook = try TimeglassLitFixture.look(3)
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            shot, look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        let full: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        PendulumTimeglassLitDrawing.apply(low, reduceFlashing: false, to: made.scene)
        let changed: StillImage = try TimeglassLitFixture.frame(host, size: Self.size)
        XCTAssertTrue(made.scene.bypassEffects, "tier 3 has no glow")
        TimeglassLitFixture.expectLit(made.drawing, "tier change")
        TimeglassLitFixture.finish(host, "tier change")
        let fresh: StillImage = try TimeglassLitFixture.final(shot, look: low, size: Self.size)
        XCTAssertEqual(changed, fresh, "the changed scene is the tier's")
        XCTAssertNotEqual(changed, full, "tier 3 differs from tier 0")
    }

    func testDrawingLeavesThePlayUntouched() throws {
        let entry: TimeglassCurriculumEntry = try TimeglassLitShot.entry("pt-058")
        let play: PendulumTimeglassPlay = PendulumTimeglassPlay(level: entry.level)
        let fingerprint: String = play.fingerprint
        let shot: TimeglassLitShot = TimeglassLitShot(entry: entry, schedule: play.schedule, tick: 0, step: nil)
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try TimeglassLitFixture.finalScene(
            shot, look: try TimeglassLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        for frame in 0..<10 {
            made.drawing.setBeat(frame * 7)
            made.drawing.setTransition(from: 0, to: 1, frame: frame * 2, length: 18)
            _ = try TimeglassLitFixture.frame(host, size: Self.size)
        }
        TimeglassLitFixture.expectLit(made.drawing, "play")
        TimeglassLitFixture.finish(host, "play")
        XCTAssertEqual(play.fingerprint, fingerprint, "the play is unchanged")
        XCTAssertEqual(PendulumTimeglassPlay(level: entry.level).fingerprint, fingerprint, "a fresh play is unchanged")
        XCTAssertEqual(play.schedule, entry.level.startSchedule, "the schedule is unchanged")
    }
}
#endif
