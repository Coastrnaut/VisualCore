// TimeLockLabyrinthLitSafetyTests — feature R03-G20-05 T-R03G2005-025, -029, -033 (agent A) (US3; US4; US5;
// FR-R03G2005-006, 007, 010, 011; SC-R03G2005-005 … 008; plan §Tests by name, row 33). The lit Time-Lock Labyrinth in
// motion and in trouble, on real GL frames at 128 × 128 px unless a test says otherwise.
//   - oneBeatDoesNotFlash: tl-015's target at tick 2 over one beat period, 263 frames at its pace.
//     opposingStepsDoNotFlash: tl-015 between ticks 2 and 3 and tl-019 between 1 and 2 at N = 16 with 6 resting frames,
//     180 frames each, the beat running. No 8 × 8 region of the final render shows more than 3 flashes in any 60-frame
//     window by the shared `FlashCounter` (`PROBE flash <sequence> <max> <largest change>`); each step series changes a
//     region by at least 0.1, so the counter had something to count. The same series without a rest is a control,
//     printed as `<sequence>-control` and not judged. From frame 2 to N − 1 of a step no renderer is built.
//   - reduceFlashingHalvesTheGlow: half the graph's intensity, one limiter pass, a band gain of 0.3 … 0.7 of the full
//     one at 512 px, and the beat runs on (`PROBE reduce-flashing <id> <ratio>`).
//   - reduceMotionHoldsTheBeatAndCuts: two beats draw equal bytes and any frame of a step draws the end tick, also when
//     the switch comes in its middle; ticks that are not adjacent and given lengths of 1 … 15 cut to the end tick. Two
//     snapshots that disagree cannot reach a step here, because the step replaces the seam's snapshot: the test shows
//     that such a snapshot leaves no trace in the next step.
//   - badCodesKeepThePartDark: tl-041's target with both doors and a sentinel damaged, at rest only: the seam's
//     snapshot is replaced by the next step, so the step case of a refused part (coded: false, at rest while others
//     move) is covered through the writers in `TimeLockLabyrinthLookParityTests`. The parts are drawn whole, opaque and
//     dark, `codeReason` names them, every other part stays lit; a tick outside 0 … H sets `sceneReason` and keeps the
//     bytes.
//   - aFailedShaderFallsBack: a failed setup and a failed build draw the flat scene of R03-G20-04 byte for byte.
//   - releaseResizeAndMemoryWarningRedrawTheSameFrame, nothingLeaks, drawingLeavesThePlayUnchanged, tierThreeHasNoGlow:
//     the lifecycle, the tiers and the untouched play.
//   - everyTierFitsTheQuota: the glow graph of every tier at 2,048 × 2,732 px stays within the shared quota, by the
//     validator's arithmetic; nothing is drawn (`PROBE glow-bytes <tier> <reduced> <bytes>`).
// Every host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assertion.
#if os(iOS)
import Foundation
import Testing
import TimeLockLabyrinthCore
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import TimeLockLabyrinthExperience
@testable import TimeLockLabyrinthScene

/// The motion, fallback and lifecycle tests of the lit drawing (see the file header).
@Suite(.serialized) @MainActor struct TimeLockLabyrinthLitSafetyTests {
    /// The frame edge and the flash region's edge in pixels.
    static let size: Int = 128
    static let regionSize: Int = 8
    /// The flash rule: at most 3 flashes in 60 frames, swings of at least 0.1 with a darker state below 0.8.
    static let flashWindow: Int = 60
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    static let flashLimit: Int = 3
    /// The least largest region change of a step series.
    static let leastChange: Double = 0.1
    /// The step length, the resting frames after a step and the frames of a series.
    static let stepLength: Int = 16
    static let restFrames: Int = 6
    static let stepFrames: Int = 180
    /// tl-015's beat period at its own pace.
    static let beatPeriod: Int = 263
    /// A beat far from 0 in every variety's period.
    static let laterBeat: Int = 60
    /// The bounds of the reduced glow's band gain ratio.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The largest view, pixels.
    static let largeWidth: Int = 2_048
    static let largeHeight: Int = 2_732

    /// The most flashes of any region and the largest region change of a series of frames.
    struct FlashReading {
        let most: Int
        let change: Double
    }

    /// The scene and drawing of a final render.
    typealias Made = (scene: EffectScene, drawing: TimeLockLabyrinthLitDrawing)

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

    /// Checks a finished effect scene and destroys its host.
    static func close(_ made: Made, _ host: RenderHost, _ label: String) {
        LabyrinthLitFixture.expectLit(made.drawing, label)
        #expect(made.scene.lastError == nil, "\(label): \(String(describing: made.scene.lastError))")
        LabyrinthLitFixture.finish(host, label)
    }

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

    /// `snapshot` whose parts accepted by `isHit` each lost their last vertex, and the number of them.
    static func damaged(_ snapshot: LabyrinthSceneSnapshot,
                        _ isHit: (LabyrinthScenePart) -> Bool) -> (snapshot: LabyrinthSceneSnapshot, hit: Int) {
        var parts: [LabyrinthScenePart] = []
        var hit: Int = 0
        for part in snapshot.parts {
            guard isHit(part) else {
                parts.append(part)
                continue
            }
            hit += 1
            parts.append(LabyrinthScenePart(kind: part.kind, index: part.index, role: part.role,
                                            mesh: withoutLastVertex(part.mesh), records: part.records))
        }
        let copy: LabyrinthSceneSnapshot = LabyrinthSceneSnapshot(
            levelFingerprint: snapshot.levelFingerprint, patterns: snapshot.patterns, tick: snapshot.tick,
            tier: snapshot.tier, detailTier: snapshot.detailTier, parts: parts, path: snapshot.path,
            sentinels: snapshot.sentinels, verdict: snapshot.verdict, readout: snapshot.readout,
            judgement: snapshot.judgement, vertexCount: snapshot.vertexCount - hit, drawCalls: snapshot.drawCalls,
            boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
        return (copy, hit)
    }

    // MARK: - T-R03G2005-029 flashes

    /// One whole beat of tl-015 at rest.
    @Test func oneBeatDoesNotFlash() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-015", tick: 2)
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        #expect(look.beatPeriod(variety: shot.variety) == Self.beatPeriod, "the frames cover one beat")
        let made: Made = try LabyrinthLitFixture.finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var frames: [[Double]] = []
        for beat in 0..<Self.beatPeriod {
            made.drawing.setBeat(beat)
            frames.append(Self.regions(try LabyrinthLitFixture.frame(host, size: Self.size, time: Double(beat) / 60)))
        }
        Self.close(made, host, "beat")
        #expect(frames.first?.count == (Self.size / Self.regionSize) * (Self.size / Self.regionSize))
        let reading: FlashReading = Self.flashes(frames)
        print("PROBE flash beat \(reading.most) \(String(format: "%.4f", reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one 60-frame window")
        #expect(reading.change > 0, "the beat moves the picture")
    }

    /// The series between ticks `a` and `b` with `rest` resting frames after each step, and the renderers built from
    /// frame 2 to frame N − 1 of a step. Frame k: x = k mod 2(N + rest); step frame min(x, N) of a → b for x < N +
    /// rest, else frame min(x − N − rest, N) of b → a.
    static func series(_ id: String, _ a: Int, _ b: Int, rest: Int) throws -> (reading: FlashReading, builds: Int) {
        let made: Made = try LabyrinthLitFixture.finalScene(try LabyrinthLitShot.target(id, tick: a),
                                                            look: try LabyrinthLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        let half: Int = stepLength + rest
        var frames: [[Double]] = []
        var builds: Int = 0
        for k in 0..<stepFrames {
            let x: Int = k % (2 * half)
            let forward: Bool = x < half
            let frame: Int = min(forward ? x : x - half, stepLength)
            made.drawing.setTransition(from: forward ? a : b, to: forward ? b : a, frame: frame, length: stepLength)
            made.drawing.setBeat(k)
            let before: Int = made.drawing.partBuilds
            let bounded: Bool = made.drawing.retiredCount > LitPartDrawing<Int>.retiredLimit
            frames.append(regions(try LabyrinthLitFixture.frame(host, size: size, time: Double(k) / 60)))
            // Frame 0 rests on the start tick and frame 1 brings the step's snapshots. Past the shared bound on
            // superseded renderers one frame rebuilds every part, whatever it draws.
            if frame >= 2, frame < stepLength, !bounded { builds += made.drawing.partBuilds - before }
        }
        close(made, host, "\(id) \(a)-\(b) rest \(rest)")
        return (flashes(frames), builds)
    }

    /// Two steps back and forth with the resting frames the presenter must keep, each beside its control.
    @Test func opposingStepsDoNotFlash() throws {
        let sequences: [(id: String, a: Int, b: Int)] = [(id: "tl-015", a: 2, b: 3), (id: "tl-019", a: 1, b: 2)]
        for (id, a, b) in sequences {
            let name: String = "\(id)-\(a)\(b)"
            let judged: (reading: FlashReading, builds: Int) = try Self.series(id, a, b, rest: Self.restFrames)
            print("PROBE flash \(name) \(judged.reading.most) \(String(format: "%.4f", judged.reading.change))")
            #expect(judged.reading.most <= Self.flashLimit, "\(name): \(judged.reading.most) flashes in 60 frames")
            #expect(judged.reading.change >= Self.leastChange, "\(name): largest change \(judged.reading.change)")
            #expect(judged.builds == 0, "\(name): a step changes uniforms only, \(judged.builds) renderers built")
            let control: (reading: FlashReading, builds: Int) = try Self.series(id, a, b, rest: 0)
            print("PROBE flash \(name)-control \(control.reading.most) "
                + String(format: "%.4f", control.reading.change))
        }
    }

    // MARK: - T-R03G2005-029 Reduce Flashing and Reduce Motion

    /// Half the glow and one limiter; the beat runs on.
    @Test func reduceFlashingHalvesTheGlow() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-015", tick: 2)
        let look: LabyrinthLook = try LabyrinthLitFixture.steadyLook()
        let full: Double = try #require(look.glow, "tier 0 has a glow").intensity
        let size: Int = LabyrinthLitFixture.measureSize
        let made: Made = try LabyrinthLitFixture.finalScene(shot, look: look, reduceFlashing: true)
        let glow: EffectPassDescription? = made.scene.graph.passes.first { $0.id == GlowSetting.passID }
        #expect(glow?.params["intensity"] ?? [] == [full * 0.5], "half the glow's intensity")
        let host: RenderHost = try RenderHost(scene: made.scene)
        let reduced: StillImage = try LabyrinthLitFixture.frame(host, size: size)
        let order: [String] = made.scene.renderer?.lastOrder ?? []
        #expect(order.filter { $0 == GlowSetting.flashLimitPassID }.count == 1, "one limiter: \(order)")
        #expect(!order.contains(EffectScene.flashLimitPassID), "no second limiter: \(order)")
        Self.close(made, host, "reduce flashing")

        let glowing: StillImage = try LabyrinthLitFixture.final(shot, look: look, size: size)
        let plain: StillImage = try LabyrinthLitFixture.plain(shot, look: look, size: size)
        let footprint: LabyrinthFootprint = try shot.footprint(look: look, size: size)
        let whole: Double = LabyrinthLitFixture.band(glowing, plain, footprint, beyondAll: false).gain
        let half: Double = LabyrinthLitFixture.band(reduced, plain, footprint, beyondAll: false).gain
        try #require(whole > 0, "the full glow raises the band")
        let ratio: Double = half / whole
        print("PROBE reduce-flashing tl-015 \(String(format: "%.3f", ratio))")
        #expect(ratio >= Self.reducedLow && ratio <= Self.reducedHigh, "band gains \(half) of \(whole)")

        let running: TimeLockLabyrinthLitDrawing = try LabyrinthLitFixture.drawing(
            shot, look: try LabyrinthLitFixture.look())
        running.setReduceFlashing(true)
        let beatHost: RenderHost = try RenderHost(scene: running)
        let first: StillImage = try LabyrinthLitFixture.frame(beatHost, size: Self.size)
        running.setBeat(Self.laterBeat)
        let later: StillImage = try LabyrinthLitFixture.frame(beatHost, size: Self.size)
        LabyrinthLitFixture.finish(beatHost, "reduce flashing beat")
        #expect(first != later, "the beat runs on under Reduce Flashing")
    }

    /// The held beat, the cut steps and every request without a blend.
    @Test func reduceMotionHoldsTheBeatAndCuts() throws {
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-015", tick: 2)
        let end: StillImage = try LabyrinthLitFixture.plain(try LabyrinthLitShot.target("tl-015", tick: 3), look: look,
                                                            size: Self.size)
        let drawing: TimeLockLabyrinthLitDrawing = try LabyrinthLitFixture.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.setReduceMotion(true)
        let first: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        #expect(first != end, "the two ticks are two pictures")
        drawing.setBeat(Self.laterBeat)
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == first, "two beats draw the same frame")
        for frame in [0, 8, 15] {
            drawing.update(patterns: shot.patterns, tick: 2)
            drawing.setTransition(from: 2, to: 3, frame: frame, length: Self.stepLength)
            let cut: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
            #expect(cut == end, "frame \(frame) under Reduce Motion is the end tick")
        }
        drawing.setBeat(0)
        drawing.setReduceMotion(false)
        drawing.setTransition(from: 2, to: 3, frame: 8, length: Self.stepLength)
        let step: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        #expect(step != end && step != first, "without Reduce Motion the step is drawn")
        drawing.setReduceMotion(true)
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == end, "a running step is cut to its end tick")
        drawing.setReduceMotion(false)

        var cuts: [(name: String, from: Int, frame: Int, length: Int)] = [
            (name: "a jump of three", from: 0, frame: 8, length: Self.stepLength),
            (name: "no step", from: 3, frame: 8, length: Self.stepLength),
            (name: "frame -1", from: 2, frame: -1, length: Self.stepLength),
            (name: "frame N + 1", from: 2, frame: Self.stepLength + 1, length: Self.stepLength),
            (name: "length 0", from: 2, frame: 0, length: 0),
        ]
        for length in 1...15 { cuts.append((name: "length \(length)", from: 2, frame: length / 2, length: length)) }
        for item in cuts {
            drawing.update(patterns: shot.patterns, tick: 2)
            drawing.setTransition(from: item.from, to: 3, frame: item.frame, length: item.length)
            #expect(drawing.present == LabyrinthPresent(tick: 3), "\(item.name): at rest on the end tick")
            #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == end, "\(item.name): the end tick is drawn")
        }

        // A snapshot of other patterns through the seam: the next step is the ordinary one, never a mixture.
        let other: LabyrinthSceneSnapshot = try LabyrinthLitShot.start("tl-015", tick: 2).snapshot()
        #expect(other.patterns != shot.patterns, "the start is not the target")
        drawing.useSnapshotForTesting(other)
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) != first, "the seam's snapshot is drawn")
        drawing.setTransition(from: 2, to: 3, frame: 8, length: Self.stepLength)
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == step, "the step of the target's own snapshots")
        LabyrinthLitFixture.expectLit(drawing, "reduce motion")
        LabyrinthLitFixture.finish(host, "reduce motion")
    }

    // MARK: - T-R03G2005-025 refused parts and refused ticks

    /// Damaged doors and a damaged sentinel, at rest only (see the file header), then ticks the cache refuses.
    @Test func badCodesKeepThePartDark() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-041")
        let look: LabyrinthLook = try LabyrinthLitFixture.steadyLook()
        let size: Int = LabyrinthLitFixture.measureSize
        let snapshot: LabyrinthSceneSnapshot = try shot.snapshot()
        let bad: (snapshot: LabyrinthSceneSnapshot, hit: Int) = Self.damaged(snapshot) { (part: LabyrinthScenePart) in
            part.kind == .door || (part.kind == .sentinel && part.index == 0)
        }
        try #require(bad.hit == shot.entry.level.gateCount + 1, "every door and one sentinel")
        let sound: LabyrinthFootprint = try shot.footprint(look: look, size: size)
        #expect(sound.held.contains(.lintelOpen) && sound.held.contains(.pane), "one door is open and one closed")
        let refused: LabyrinthFootprint = LabyrinthFootprint(
            lower: bad.snapshot, upper: nil, level: shot.entry.level, present: shot.present, look: look,
            palette: shot.palette, variety: shot.variety, size: size)
        #expect(!refused.held.contains(.lintelOpen) && !refused.held.contains(.pane), "a refused door has no state")

        let drawing: TimeLockLabyrinthLitDrawing = try LabyrinthLitFixture.drawing(shot, look: look)
        drawing.useSnapshotForTesting(bad.snapshot)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try LabyrinthLitFixture.frame(host, size: size)
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.gpuParts == snapshot.parts.count + 1, "every part and the backdrop, no pane")
        let reason: String = drawing.codeReason ?? ""
        print("PROBE uncoded-reason \(reason)")
        #expect(reason.hasPrefix("codes: "), "\(reason)")
        for name in ["door 0", "door 1", "sentinel 0"] {
            #expect(reason.contains(name), "the reason names \(name): \(reason)")
        }
        // The whole frame is the twin's of the damaged scene: whole, opaque, unmoved brass and body.
        let means: [LabyrinthPartClass: Double] = LabyrinthLitFixture.means(image, refused, id: "tl-041-refused")
        for partClass in [LabyrinthPartClass.brass, .body] {
            let mean: Double = try #require(means[partClass], "\(partClass) is visible")
            #expect(LabyrinthLitFixture.isAtMost(mean, LabyrinthShading.cap), "\(partClass) \(mean) stays dark")
        }
        var lit: Int = 0
        for partClass in LabyrinthPartClass.allCases where LabyrinthFootprint.glowing.contains(partClass) {
            guard let mean = means[partClass] else { continue }
            lit += 1
            #expect(mean > LabyrinthShading.cap, "\(partClass) \(mean) still glows")
        }
        #expect(lit >= 3, "traveler, present echo and goal or ring are lit, \(lit) classes measured")

        // A sound request codes every part again, and the open lintel glows where the refused one was dark.
        drawing.update(patterns: shot.patterns, tick: shot.tick)
        let again: StillImage = try LabyrinthLitFixture.frame(host, size: size)
        LabyrinthLitFixture.expectLit(drawing, "sound again")
        let lintel: ProjectedCoverage = sound.visible(.lintelOpen, least: LabyrinthLitFixture.leastPixels).mask
        let dark: (mean: Double, pixels: Int) = LabyrinthLitFixture.mean(image, lintel)
        let bright: Double = LabyrinthLitFixture.mean(again, lintel).mean
        print("PROBE uncoded lintel \(String(format: "%.5f %.5f", dark.mean, bright)) \(dark.pixels)")
        #expect(dark.pixels >= LabyrinthLitFixture.leastPixels, "the open lintel is visible")
        #expect(LabyrinthLitFixture.isAtMost(dark.mean, LabyrinthShading.cap), "an uncoded lintel does not emit")
        #expect(bright > dark.mean, "a coded open lintel does")

        for tick in [-1, shot.entry.level.horizon + 1] {
            drawing.update(patterns: shot.patterns, tick: tick)
            let why: String = drawing.sceneReason ?? ""
            #expect(why.hasPrefix("scene: "), "tick \(tick) is refused: \(why)")
            #expect(try LabyrinthLitFixture.frame(host, size: size) == again, "tick \(tick): the picture stays")
            #expect(drawing.sceneReason != nil, "a frame does not clear the reason")
            #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        }
        drawing.update(patterns: shot.patterns, tick: shot.tick - 1)
        #expect(drawing.sceneReason == nil, "an accepted request clears the reason")
        #expect(try LabyrinthLitFixture.frame(host, size: size) != again, "an accepted request moves the picture")
        LabyrinthLitFixture.expectLit(drawing, "refused ticks")
        LabyrinthLitFixture.finish(host, "refused parts")
    }

    // MARK: - T-R03G2005-033 fallback and lifecycle

    /// A failed setup and a failed build each draw the flat scene.
    @Test func aFailedShaderFallsBack() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-021")
        let look: LabyrinthLook = try LabyrinthLitFixture.look()
        let flat: TimeLockLabyrinthGeometryDrawing = TimeLockLabyrinthGeometryDrawing(snapshot: try shot.snapshot())
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let expected: StillImage = try LabyrinthLitFixture.frame(flatHost, size: Self.size)
        #expect(flat.failureReason == nil, "\(flat.failureReason ?? "")")
        LabyrinthLitFixture.finish(flatHost, "flat")
        #expect(StillProbe.litPixels(expected) > 0, "the flat scene is not empty")
        for name in ["setup", "build"] {
            let drawing: TimeLockLabyrinthLitDrawing = try LabyrinthLitFixture.drawing(shot, look: look)
            if name == "setup" {
                drawing.failSetupForTesting = true
            } else {
                drawing.failAfterBuildsForTesting = 2
            }
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
            print("PROBE lit-fallback \(name) \(image == expected) \(drawing.fallbackReason ?? "none")")
            #expect(drawing.fallbackReason != nil, "\(name): the reason is reported")
            #expect(drawing.gpuParts == 0, "\(name): no lit renderer is kept")
            #expect(image == expected, "\(name): the flat scene is drawn")
            LabyrinthLitFixture.finish(host, name)
        }
    }

    /// Release, memory warning, a new context and a resize there and back redraw the first frame.
    @Test func releaseResizeAndMemoryWarningRedrawTheSameFrame() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.start("tl-063", from: 4, to: 5, frame: 9)
        let made: Made = try LabyrinthLitFixture.finalScene(shot, look: try LabyrinthLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        #expect(made.drawing.gpuParts == 0, "nothing is built before the first frame")
        let first: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        let parts: Int = made.drawing.gpuParts
        #expect(parts > 0)

        made.drawing.releaseGPU()
        #expect(made.drawing.gpuParts == 0, "releaseGPU")
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == first, "after releaseGPU")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(made.drawing.gpuParts == 0, "memory warning")
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == first, "after the memory warning")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context")
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == first, "on the new context")

        let large: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size * 2)
        #expect(large.rgba.count == first.rgba.count * 4)
        #expect(try LabyrinthLitFixture.frame(host, size: Self.size) == first, "after a resize and back")

        #expect(made.drawing.gpuParts == parts, "the same parts are held")
        Self.close(made, host, "lifecycle")
        #expect(made.drawing.gpuParts == 0, "nothing is held after the host")
    }

    /// Every kind of request in one host: steps, another board, a tier change, a refused part, a refused tick and a
    /// release, then no GPU object is left.
    @Test func nothingLeaks() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-063")
        let made: Made = try LabyrinthLitFixture.finalScene(shot, look: try LabyrinthLitFixture.look(),
                                                            reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: made.scene)
        let bad: LabyrinthSceneSnapshot = Self.damaged(try shot.snapshot()) { (part: LabyrinthScenePart) in
            part.kind == .dial
        }.snapshot
        let level: TimeLockLabyrinthLevel = shot.entry.level
        let requests: [(name: String, run: () throws -> Void)] = [
            (name: "rest", run: {}),
            (name: "step", run: { made.drawing.setTransition(from: 4, to: 5, frame: 9, length: 18) }),
            (name: "back", run: { made.drawing.setTransition(from: 4, to: 3, frame: 9, length: 18) }),
            (name: "start", run: { made.drawing.update(patterns: level.startPatterns, tick: 2) }),
            (name: "refused part", run: { made.drawing.useSnapshotForTesting(bad) }),
            (name: "refused tick", run: { made.drawing.update(patterns: shot.patterns, tick: level.horizon + 1) }),
            (name: "tier 3", run: {
                TimeLockLabyrinthLitDrawing.apply(try LabyrinthLitFixture.look(3), reduceFlashing: false,
                                                  to: made.scene)
            }),
            (name: "tier 1", run: {
                TimeLockLabyrinthLitDrawing.apply(try LabyrinthLitFixture.look(1), reduceFlashing: false,
                                                  to: made.scene)
            }),
            (name: "release", run: { made.drawing.releaseGPU() }),
        ]
        for request in requests {
            try request.run()
            let image: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
            #expect(StillProbe.litPixels(image) > 0, "\(request.name): an empty picture")
            #expect(made.drawing.fallbackReason == nil, "\(request.name): \(made.drawing.fallbackReason ?? "")")
            #expect(made.scene.lastError == nil, "\(request.name): \(String(describing: made.scene.lastError))")
        }
        LabyrinthLitFixture.finish(host, "requests")
        #expect(made.drawing.gpuParts == 0, "no part is held after the host")
    }

    /// Beats, steps and a refused action change no play.
    @Test func drawingLeavesThePlayUnchanged() throws {
        let entry: LabyrinthCurriculumEntry = try LabyrinthLitShot.entry("tl-063")
        var play: TimeLockLabyrinthPlay = TimeLockLabyrinthPlay(level: entry.level)
        let fingerprint: String = play.fingerprint
        let shot: LabyrinthLitShot = LabyrinthLitShot(entry: entry, patterns: play.patterns, tick: 0, step: nil)
        let made: Made = try LabyrinthLitFixture.finalScene(shot, look: try LabyrinthLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        for number in 0..<10 {
            made.drawing.setBeat(number * 7)
            made.drawing.setTransition(from: 0, to: 1, frame: number * 2, length: 18)
            _ = try LabyrinthLitFixture.frame(host, size: Self.size)
        }
        let before: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        if case .success = play.apply(.toggle(gate: "no-such-gate", slot: 0, tick: 1)) {
            Issue.record("a toggle of an unknown gate is refused")
        }
        // The refused action changed nothing, so the play's patterns draw the same frame again.
        made.drawing.update(patterns: play.patterns, tick: 0)
        made.drawing.setTransition(from: 0, to: 1, frame: 18, length: 18)
        let after: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        Self.close(made, host, "play")
        #expect(StillProbe.litPixels(before) > 0, "the frames are not empty")
        #expect(after == before, "a refused action changes no pixel")
        #expect(play.fingerprint == fingerprint, "the play is unchanged")
        #expect(TimeLockLabyrinthPlay(level: entry.level).fingerprint == fingerprint, "a fresh play is unchanged")
        #expect(play.patterns == entry.level.startPatterns, "the patterns are unchanged")
    }

    // MARK: - T-R03G2005-033 tiers

    /// Tiers 1 and 2 glow, tier 3 shows the lit frame itself; a governor step to tier 3 draws what a fresh scene draws.
    @Test func tierThreeHasNoGlow() throws {
        let shot: LabyrinthLitShot = try LabyrinthLitShot.target("tl-041")
        var pictures: [Int: StillImage] = [:]
        for tier in 1...3 {
            let look: LabyrinthLook = try LabyrinthLitFixture.look(tier)
            #expect((look.glow == nil) == (tier == 3), "tier \(tier)")
            let plain: StillImage = try LabyrinthLitFixture.plain(shot, look: look, size: Self.size)
            let shown: StillImage = try LabyrinthLitFixture.final(shot, look: look, size: Self.size)
            print("PROBE tier-glow \(tier) \(plain != shown)")
            #expect((plain != shown) == (tier < 3), "tier \(tier): the glow changes the picture when there is one")
            pictures[tier] = shown
        }
        let made: Made = try LabyrinthLitFixture.finalScene(shot, look: try LabyrinthLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        let full: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        TimeLockLabyrinthLitDrawing.apply(try LabyrinthLitFixture.look(3), reduceFlashing: false, to: made.scene)
        let changed: StillImage = try LabyrinthLitFixture.frame(host, size: Self.size)
        #expect(made.scene.bypassEffects, "tier 3 has no glow")
        Self.close(made, host, "tier change")
        #expect(changed == pictures[3], "the changed scene is the tier's")
        #expect(changed != full, "tier 3 differs from tier 0")
    }

    /// The glow graph's targets of every tier at the largest view, by the validator's arithmetic.
    @Test func everyTierFitsTheQuota() throws {
        var graphs: Int = 0
        for tier in 0...3 {
            guard let glow = try LabyrinthLitFixture.look(tier).glow else {
                #expect(tier == 3, "tier \(tier) has a glow")
                continue
            }
            for reduced in [false, true] {
                let checked: ValidatedGraph = try EffectGraphValidator.validate(
                    glow.graph(reduceFlashing: reduced), width: Self.largeWidth, height: Self.largeHeight)
                print("PROBE glow-bytes \(tier) \(reduced) \(checked.estimatedBytes)")
                #expect(checked.estimatedBytes > 0)
                #expect(checked.estimatedBytes <= EffectGraphValidator.defaultQuota, "tier \(tier)")
                graphs += 1
            }
        }
        #expect(graphs == 6, "three tiers with a glow, full and reduced")
    }
}
#endif
