// PhaseGardenLitSafetyTests — feature R03-G21-05 T-R03G2105-015, -019, -023 (agent D) (US3; US4; US5;
// FR-R03G2105-006, 007, 010, 011; SC-R03G2105-005 … 007; contracts/motion.md, contracts/shaders.md §Effects graph and
// flash budget; plan row 24). The lit Phase Garden in motion and in trouble, on real GL frames at 128 × 128 px unless a
// test says otherwise.
//   - beatNeverFlashes: pg-021's target at tick 4 over one beat period, 255 frames at its pace.
//     bloomToAndFroNeverFlashes: pg-001's target between ticks 2 and 3 at N = 16, 60 frames, the beat running; both
//     heads turn to light in that step. No 8 × 8 region of the final render shows more than 3 flashes in any 60-frame
//     window by the shared `FlashCounter` (`PROBE flash <sequence> <max> <largest change>`); the alternation changes a
//     region by at least 0.1 (model 0.2807), so the counter had something to count. From frame 2 to N − 1 of a step no
//     renderer is built.
//   - reduceMotionCutsAndHolds: two beats draw equal bytes; a step draws its end tick, also when the switch comes in
//     its middle; ticks that are not adjacent, a frame outside 0 … N and N = 0 cut to the end tick;
//     `BloomPartCodes.joins` refuses two snapshots that differ in level, gusts, tier or detail row or are not one tick
//     apart.
//   - reduceFlashingHalvesTheGlow: half the graph's intensity, one limiter pass and a band gain of 0.3 … 0.7 of the
//     full one at 512 px (`PROBE reduce-flashing <id> <ratio>`).
//   - forcedFailureDrawsFlat, lifecycleLeavesNothing: a failed setup and a failed build draw the flat fallback; a
//     release, a memory warning, a new context and a resize give the same pixels and leave no GPU object.
//   - refusedCodesDrawDark: pg-021's target with one flower a vertex short, handed over through the seam at 512 px: the
//     flower is whole, opaque and dark, `codeReason` names it and every other part is lit; then ticks outside 0 … H set
//     `sceneReason` and keep the pixels.
//   - playIsUntouchedByDrawing: beats, steps and a refused action change no play.
//   - quotaHoldsOnEveryTier: every tier's graph fits the quota at 2,048 × 2,732 px by the validator's arithmetic; a
//     graph made heavier than the quota at 2,048 px records `EffectGraphError.overQuota` and presents the lit scene
//     without a glow (`PROBE over-quota <edge> <passes>`; one pixel in 101 is compared).
// The scenes, drawings and masks come from `PhaseGardenLitStillTests.swift`. Every host is destroyed with no leaked GPU
// object. No clock, no random source, no wall-clock assertion. Simulator frames are never device evidence.
#if os(iOS)
import Foundation
import PhaseGardenCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PhaseGardenExperience
@testable import PhaseGardenScene

/// The motion, fallback and lifecycle tests of the lit drawing (see the file header).
@Suite(.serialized) @MainActor struct PhaseGardenLitSafetyTests {
    /// The frame edge and the flash region's edge in pixels.
    static let size: Int = 128
    static let regionSize: Int = 8
    /// The flash rule: at most 3 flashes in 60 frames, swings of at least 0.1 with a darker state below 0.8.
    static let flashWindow: Int = 60
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    static let flashLimit: Int = 3
    /// The least largest region change of the alternation.
    static let leastChange: Double = 0.1
    /// The step length and the frames of the alternation.
    static let stepLength: Int = 16
    static let stepFrames: Int = 60
    /// pg-021's beat period at its own pace: round(240 ÷ 0.9399).
    static let beatPeriod: Int = 255
    /// A beat far from 0 in every variety's period.
    static let laterBeat: Int = 60
    /// The bounds of the reduced glow's band gain ratio.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The largest view, pixels, and the edge of the over-quota draw.
    static let largeWidth: Int = 2_048
    static let largeHeight: Int = 2_732
    static let refusedEdge: Int = 2_048

    /// The most flashes of any region and the largest region change of a series of frames.
    struct FlashReading {
        let most: Int
        let change: Double
    }

    /// The scene and drawing of a final render.
    typealias Made = (scene: EffectScene, drawing: PhaseGardenLitDrawing)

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
        PhaseGardenLitFixture.expectLit(made.drawing, label)
        #expect(made.scene.lastError == nil, "\(label): \(String(describing: made.scene.lastError))")
        PhaseGardenLitFixture.finish(host, label)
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

    /// `snapshot` with `parts`, and with the detail row `detailTier` when given.
    static func copy(_ snapshot: BloomSceneSnapshot, parts: [BloomScenePart]? = nil,
                     detailTier: Int? = nil) -> BloomSceneSnapshot {
        BloomSceneSnapshot(
            fingerprint: snapshot.fingerprint, gusts: snapshot.gusts, tick: snapshot.tick, tier: snapshot.tier,
            detailTier: detailTier ?? snapshot.detailTier, parts: parts ?? snapshot.parts, trails: snapshot.trails,
            flowers: snapshot.flowers, verdict: snapshot.verdict, readout: snapshot.readout,
            judgement: snapshot.judgement, vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
            boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    /// `snapshot` whose flower `flower` lost its last vertex.
    static func damaged(_ snapshot: BloomSceneSnapshot, flower: Int) -> BloomSceneSnapshot {
        var parts: [BloomScenePart] = []
        for part in snapshot.parts {
            guard part.kind == .flower, part.index == flower else {
                parts.append(part)
                continue
            }
            parts.append(BloomScenePart(kind: part.kind, index: part.index, mesh: withoutLastVertex(part.mesh),
                                        records: part.records, role: part.role))
        }
        return copy(snapshot, parts: parts)
    }

    // MARK: - T-R03G2105-019 flashes

    /// One whole beat of pg-021 at rest: three lit heads, breathing.
    @Test func beatNeverFlashes() throws {
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-021", tick: 4)
        let look: BloomLook = try PhaseGardenLitFixture.look()
        #expect(look.beatPeriod(variety: shot.variety) == Self.beatPeriod, "the frames cover one beat")
        let made: Made = try PhaseGardenLitFixture.finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var frames: [[Double]] = []
        for beat in 0..<Self.beatPeriod {
            made.drawing.setBeat(beat)
            frames.append(Self.regions(try PhaseGardenLitFixture.frame(host, size: Self.size, time: Double(beat) / 60)))
        }
        Self.close(made, host, "beat")
        #expect(frames.first?.count == (Self.size / Self.regionSize) * (Self.size / Self.regionSize))
        let reading: FlashReading = Self.flashes(frames)
        print("PROBE flash beat \(reading.most) \(String(format: "%.4f", reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one 60-frame window")
        #expect(reading.change > 0, "the beat moves the picture")
    }

    /// pg-001's bloom to and fro without a rest. Frame k: x = k mod 2N; step frame x of 2 → 3 for x < N, else frame
    /// x − N of 3 → 2.
    @Test func bloomToAndFroNeverFlashes() throws {
        let made: Made = try PhaseGardenLitFixture.finalScene(try PhaseGardenLitShot.target("pg-001", tick: 2),
                                                              look: try PhaseGardenLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        var frames: [[Double]] = []
        var builds: Int = 0
        for k in 0..<Self.stepFrames {
            let x: Int = k % (2 * Self.stepLength)
            let forward: Bool = x < Self.stepLength
            let frame: Int = forward ? x : x - Self.stepLength
            made.drawing.setStep(from: forward ? 2 : 3, to: forward ? 3 : 2, frame: frame, length: Self.stepLength)
            made.drawing.setBeat(k)
            let before: Int = made.drawing.partBuilds
            let bounded: Bool = made.drawing.retiredCount > LitPartDrawing<Int>.retiredLimit
            frames.append(Self.regions(try PhaseGardenLitFixture.frame(host, size: Self.size, time: Double(k) / 60)))
            // Frame 0 rests on the start tick and frame 1 brings the step's snapshots. Past the shared bound on
            // superseded renderers one frame rebuilds every part, whatever it draws.
            if frame >= 2, !bounded { builds += made.drawing.partBuilds - before }
        }
        Self.close(made, host, "to and fro")
        let reading: FlashReading = Self.flashes(frames)
        print("PROBE flash pg-001-23 \(reading.most) \(String(format: "%.4f", reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in 60 frames")
        #expect(reading.change >= Self.leastChange, "largest region change \(reading.change)")
        #expect(builds == 0, "a step changes uniforms only, \(builds) renderers built")
    }

    // MARK: - T-R03G2105-019 Reduce Motion and Reduce Flashing

    /// The held beat, the cut steps and the snapshots no step may join.
    @Test func reduceMotionCutsAndHolds() throws {
        let look: BloomLook = try PhaseGardenLitFixture.look()
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-001", tick: 2)
        let end: StillImage = try PhaseGardenLitFixture.plain(try PhaseGardenLitShot.target("pg-001", tick: 3),
                                                              look: look, size: Self.size)
        let drawing: PhaseGardenLitDrawing = try PhaseGardenLitFixture.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.setReduceMotion(true)
        let first: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
        #expect(first != end, "the two ticks are two pictures")
        drawing.setBeat(Self.laterBeat)
        #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == first, "two beats draw the same frame")
        for frame in [0, 8, 15] {
            drawing.update(gusts: shot.gusts, tick: 2)
            drawing.setStep(from: 2, to: 3, frame: frame, length: Self.stepLength)
            #expect(drawing.present == BloomPresent(tick: 3), "frame \(frame): at rest on the end tick")
            let cut: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
            #expect(cut == end, "frame \(frame) under Reduce Motion is the end tick")
        }
        drawing.setBeat(0)
        drawing.setReduceMotion(false)
        drawing.setStep(from: 2, to: 3, frame: 8, length: Self.stepLength)
        let step: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
        #expect(step != end && step != first, "without Reduce Motion the step is drawn")
        drawing.setReduceMotion(true)
        #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == end, "a running step is cut to its end tick")
        drawing.setReduceMotion(false)

        let cuts: [(name: String, from: Int, frame: Int, length: Int)] = [
            (name: "a jump of three", from: 0, frame: 8, length: Self.stepLength),
            (name: "no step", from: 3, frame: 8, length: Self.stepLength),
            (name: "frame -1", from: 2, frame: -1, length: Self.stepLength),
            (name: "frame N + 1", from: 2, frame: Self.stepLength + 1, length: Self.stepLength),
            (name: "length 0", from: 2, frame: 0, length: 0),
        ]
        for item in cuts {
            drawing.update(gusts: shot.gusts, tick: 2)
            drawing.setStep(from: item.from, to: 3, frame: item.frame, length: item.length)
            #expect(drawing.present == BloomPresent(tick: 3), "\(item.name): at rest on the end tick")
            #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == end, "\(item.name): the end tick")
        }
        PhaseGardenLitFixture.expectLit(drawing, "reduce motion")
        PhaseGardenLitFixture.finish(host, "reduce motion")
        try Self.checkJoins(shot)
    }

    /// `BloomPartCodes.joins`: only two snapshots of one level, loop, tier and detail row, one tick apart in this
    /// order.
    static func checkJoins(_ shot: PhaseGardenLitShot) throws {
        let lower: BloomSceneSnapshot = try shot.snapshot()
        let after: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-001", tick: 3)
        let upper: BloomSceneSnapshot = try after.snapshot()
        #expect(BloomPartCodes.joins(lower, upper), "ticks 2 and 3 of one run")
        #expect(!BloomPartCodes.joins(upper, lower), "the order is lower, upper")
        #expect(!BloomPartCodes.joins(lower, lower), "one tick is no step")
        #expect(!BloomPartCodes.joins(lower, try PhaseGardenLitShot.target("pg-001", tick: 4).snapshot()), "two ticks")
        let other: BloomSceneSnapshot = try PhaseGardenLitShot.start("pg-001", tick: 3).snapshot()
        #expect(other.gusts != lower.gusts, "the start is not the target")
        #expect(!BloomPartCodes.joins(lower, other), "another gust loop")
        #expect(!BloomPartCodes.joins(lower, try after.snapshot(tier: 1)), "another tier")
        #expect(!BloomPartCodes.joins(lower, copy(upper, detailTier: upper.detailTier + 1)), "another detail row")
        #expect(!BloomPartCodes.joins(lower, try PhaseGardenLitShot.target("pg-005", tick: 3).snapshot()),
                "another level")
    }

    /// Half the glow and one limiter.
    @Test func reduceFlashingHalvesTheGlow() throws {
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-021", tick: 4)
        let look: BloomLook = try PhaseGardenLitFixture.steadyLook()
        let full: Double = try #require(look.glow, "tier 0 has a glow").intensity
        let size: Int = PhaseGardenLitFixture.measureSize
        let made: Made = try PhaseGardenLitFixture.finalScene(shot, look: look, reduceFlashing: true)
        let glow: EffectPassDescription? = made.scene.graph.passes.first { $0.id == GlowSetting.passID }
        #expect(glow?.params["intensity"] ?? [] == [full * 0.5], "half the glow's intensity")
        let host: RenderHost = try RenderHost(scene: made.scene)
        let reduced: StillImage = try PhaseGardenLitFixture.frame(host, size: size)
        let order: [String] = made.scene.renderer?.lastOrder ?? []
        #expect(order.filter { $0 == GlowSetting.flashLimitPassID }.count == 1, "one limiter: \(order)")
        #expect(!order.contains(EffectScene.flashLimitPassID), "no second limiter: \(order)")
        Self.close(made, host, "reduce flashing")

        let glowing: StillImage = try PhaseGardenLitFixture.final(shot, look: look, size: size)
        let plain: StillImage = try PhaseGardenLitFixture.plain(shot, look: look, size: size)
        let picture: PhaseGardenPicture = try shot.picture(look: look)
        let whole: Double = PhaseGardenLitFixture.band(glowing, plain, picture, beyondAll: false).gain
        let half: Double = PhaseGardenLitFixture.band(reduced, plain, picture, beyondAll: false).gain
        try #require(whole > 0, "the full glow raises the band")
        let ratio: Double = half / whole
        print("PROBE reduce-flashing pg-021 \(String(format: "%.3f", ratio))")
        #expect(ratio >= Self.reducedLow && ratio <= Self.reducedHigh, "band gains \(half) of \(whole)")
    }

    // MARK: - T-R03G2105-023 fallback and lifecycle

    /// A failed setup and a failed build each draw the flat scene.
    @Test func forcedFailureDrawsFlat() throws {
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-021", tick: 4)
        let look: BloomLook = try PhaseGardenLitFixture.look()
        let flat: PhaseGardenGeometryDrawing = PhaseGardenGeometryDrawing(snapshot: try shot.snapshot())
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let expected: StillImage = try PhaseGardenLitFixture.frame(flatHost, size: Self.size)
        #expect(flat.failureReason == nil, "\(flat.failureReason ?? "")")
        PhaseGardenLitFixture.finish(flatHost, "flat")
        #expect(StillProbe.litPixels(expected) > 0, "the flat scene is not empty")
        for name in ["setup", "build"] {
            let drawing: PhaseGardenLitDrawing = try PhaseGardenLitFixture.drawing(shot, look: look)
            if name == "setup" {
                drawing.failSetupForTesting = true
            } else {
                drawing.failAfterBuildsForTesting = 2
            }
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
            print("PROBE lit-fallback \(name) \(image == expected) \(drawing.fallbackReason ?? "none")")
            #expect(drawing.fallbackReason != nil, "\(name): the reason is reported")
            #expect(drawing.gpuParts == 0, "\(name): no lit renderer is kept")
            #expect(image == expected, "\(name): the flat scene is drawn")
            PhaseGardenLitFixture.finish(host, name)
        }
    }

    /// Release, memory warning, a new context and a resize there and back redraw the first frame.
    @Test func lifecycleLeavesNothing() throws {
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-042", from: 6, to: 7, frame: 15)
        let made: Made = try PhaseGardenLitFixture.finalScene(shot, look: try PhaseGardenLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        #expect(made.drawing.gpuParts == 0, "nothing is built before the first frame")
        let first: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
        let parts: Int = made.drawing.gpuParts
        #expect(parts > 0)

        made.drawing.releaseGPU()
        #expect(made.drawing.gpuParts == 0, "releaseGPU")
        #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == first, "after releaseGPU")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(made.drawing.gpuParts == 0, "memory warning")
        #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == first, "after the memory warning")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context")
        #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == first, "on the new context")

        let large: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size * 2)
        #expect(large.rgba.count == first.rgba.count * 4)
        #expect(try PhaseGardenLitFixture.frame(host, size: Self.size) == first, "after a resize and back")

        #expect(made.drawing.gpuParts == parts, "the same parts are held")
        Self.close(made, host, "lifecycle")
        #expect(made.drawing.gpuParts == 0, "nothing is held after the host")
    }

    // MARK: - T-R03G2105-015 refused parts and refused ticks

    /// A damaged flower at rest, a sound request after it, then ticks the cache refuses.
    @Test func refusedCodesDrawDark() throws {
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-021", tick: 4)
        let look: BloomLook = try PhaseGardenLitFixture.steadyLook()
        let size: Int = PhaseGardenLitFixture.measureSize
        let refused: Int = 1
        let flowers: Int = shot.level.flowerCount
        let snapshot: BloomSceneSnapshot = try shot.snapshot()
        let bad: BloomSceneSnapshot = Self.damaged(snapshot, flower: refused)
        let sound: PhaseGardenFootprint = try shot.footprint(look: look, size: size)
        let picture: PhaseGardenPicture = PhaseGardenPicture(lower: bad, upper: nil, level: shot.level,
                                                             present: shot.present, look: look)
        let ofRefused: [PhaseGardenPiece] = picture.pieces.filter { (piece: PhaseGardenPiece) -> Bool in
            [BloomDrawKind.plant, .corolla, .petals].contains(piece.kind) && piece.index == refused
        }
        #expect(ofRefused.count == 1 && ofRefused.first?.shown == .stem, "a refused flower is one stem piece")

        let drawing: PhaseGardenLitDrawing = try PhaseGardenLitFixture.drawing(shot, look: look)
        drawing.useSnapshotForTesting(bad)
        let host: RenderHost = try RenderHost(scene: drawing)
        let images: (whole: StillImage, bare: StillImage) = try PhaseGardenLitFixture.pair(drawing, host, size: size)
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        // Every flower blooms: a sound one is three parts, the refused one is one; and the backdrop.
        #expect(drawing.gpuParts == snapshot.parts.count + 2 * (flowers - 1) + 1, "\(drawing.gpuParts) renderers")
        let reason: String = drawing.codeReason ?? ""
        print("PROBE uncoded-reason \(reason)")
        #expect(reason.hasPrefix("codes: "), "\(reason)")
        for flower in 0..<flowers {
            #expect(reason.contains("flower \(flower)") == (flower == refused), "flower \(flower): \(reason)")
        }

        // The whole frame is the twin's of the damaged scene: a whole, opaque, unmoved stem among lit parts.
        let footprint: PhaseGardenFootprint = PhaseGardenFootprint(picture, look: look, palette: shot.palette,
                                                                   variety: shot.variety, size: size)
        let measure: PhaseGardenMeasure = PhaseGardenMeasure(whole: images.whole, bare: images.bare,
                                                             footprint: footprint, label: "pg-021-refused")
        let whole: (mask: ProjectedCoverage, bordered: Bool) = footprint.visible(
            petals: false, least: PhaseGardenLitFixture.leastPixels) { (piece: PhaseGardenPiece) -> Bool in
                piece.kind == .plant && !piece.coded
            }
        let dark: (mean: Double, pixels: Int) = PhaseGardenLitFixture.mean(images.bare, whole.mask)
        #expect(dark.pixels >= PhaseGardenLitFixture.leastPixels, "the refused flower is visible")
        #expect(PhaseGardenLitFixture.isAtMost(dark.mean, PhaseGardenLitFixture.cap), "refused flower \(dark.mean)")
        for shown in [PhaseGardenClass.beadPresent, .petalLit, .corollaLit] {
            let mean: Double = try #require(measure.means[shown], "\(shown) of the other flowers is visible")
            #expect(mean > PhaseGardenLitFixture.cap, "\(shown) \(mean) still glows")
        }

        // A sound request codes the flower again, and its corolla glows where the refused one was dark.
        drawing.update(gusts: shot.gusts, tick: shot.tick)
        let again: (whole: StillImage, bare: StillImage) = try PhaseGardenLitFixture.pair(drawing, host, size: size)
        PhaseGardenLitFixture.expectLit(drawing, "sound again")
        #expect(drawing.gpuParts == snapshot.parts.count + 2 * flowers + 1, "\(drawing.gpuParts) renderers")
        let corolla: ProjectedCoverage = sound.visible(petals: false, least: PhaseGardenLitFixture.leastPixels) {
            (piece: PhaseGardenPiece) -> Bool in piece.kind == .corolla && piece.index == refused
        }.mask
        let before: (mean: Double, pixels: Int) = PhaseGardenLitFixture.mean(images.bare, corolla)
        let bright: Double = PhaseGardenLitFixture.mean(again.bare, corolla).mean
        print("PROBE uncoded corolla \(String(format: "%.5f %.5f", before.mean, bright)) \(before.pixels)")
        #expect(before.pixels >= PhaseGardenLitFixture.leastPixels, "the corolla is visible")
        #expect(PhaseGardenLitFixture.isAtMost(before.mean, PhaseGardenLitFixture.cap), "a refused corolla is dark")
        #expect(bright > PhaseGardenLitFixture.cap, "a coded one glows")

        for tick in [-1, shot.level.horizon + 1] {
            drawing.update(gusts: shot.gusts, tick: tick)
            let why: String = drawing.sceneReason ?? ""
            #expect(why.hasPrefix("scene: "), "tick \(tick) is refused: \(why)")
            #expect(try PhaseGardenLitFixture.frame(host, size: size) == again.whole, "tick \(tick): the picture stays")
            #expect(drawing.sceneReason != nil, "a frame does not clear the reason")
            #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        }
        drawing.update(gusts: shot.gusts, tick: shot.tick - 1)
        #expect(drawing.sceneReason == nil, "an accepted request clears the reason")
        #expect(try PhaseGardenLitFixture.frame(host, size: size) != again.whole, "an accepted request is drawn")
        PhaseGardenLitFixture.expectLit(drawing, "refused ticks")
        PhaseGardenLitFixture.finish(host, "refused parts")
    }

    // MARK: - T-R03G2105-023 play and quota

    /// Beats, steps and a refused action change no play.
    @Test func playIsUntouchedByDrawing() throws {
        let entry: PhaseGardenCurriculumEntry = try PhaseGardenLitShot.entry("pg-061")
        var play: PhaseGardenPlay = PhaseGardenPlay(level: entry.level)
        let fingerprint: String = play.fingerprint
        let shot: PhaseGardenLitShot = PhaseGardenLitShot(entry: entry, gusts: play.gusts, tick: 0, step: nil)
        let made: Made = try PhaseGardenLitFixture.finalScene(shot, look: try PhaseGardenLitFixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        for number in 0..<10 {
            made.drawing.setBeat(number * 7)
            made.drawing.setStep(from: 0, to: 1, frame: number * 2, length: 18)
            _ = try PhaseGardenLitFixture.frame(host, size: Self.size)
        }
        let before: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
        if case .success = play.apply(.setGust(slot: "no-such-slot", flower: "calm", tick: 1)) {
            Issue.record("a gust on an unknown slot is refused")
        }
        // The refused action changed nothing, so the play's loop draws the same frame again.
        made.drawing.update(gusts: play.gusts, tick: 0)
        made.drawing.setStep(from: 0, to: 1, frame: 18, length: 18)
        let after: StillImage = try PhaseGardenLitFixture.frame(host, size: Self.size)
        Self.close(made, host, "play")
        #expect(StillProbe.litPixels(before) > 0, "the frames are not empty")
        #expect(after == before, "a refused action changes no pixel")
        #expect(play.fingerprint == fingerprint, "the play is unchanged")
        #expect(PhaseGardenPlay(level: entry.level).fingerprint == fingerprint, "a fresh play is unchanged")
        #expect(play.gusts == entry.level.startGusts, "the gust loop is unchanged")
    }

    /// The glow graph's targets of every tier at the largest view, then a graph the validator refuses.
    @Test func quotaHoldsOnEveryTier() throws {
        var graphs: Int = 0
        for tier in 0...3 {
            let look: BloomLook = try PhaseGardenLitFixture.look(tier)
            for reduced in [false, true] {
                guard let graph = look.glowGraph(reduceFlashing: reduced) else {
                    #expect(tier == 3, "tier \(tier) has a glow")
                    continue
                }
                let checked: ValidatedGraph = try EffectGraphValidator.validate(graph, width: Self.largeWidth,
                                                                                height: Self.largeHeight)
                print("PROBE glow-bytes \(tier) \(reduced) \(checked.estimatedBytes)")
                #expect(checked.estimatedBytes > 0)
                #expect(checked.estimatedBytes <= EffectGraphValidator.defaultQuota, "tier \(tier)")
                graphs += 1
            }
        }
        #expect(graphs == 6, "three tiers with a glow, full and reduced")
        try Self.checkOverQuota()
    }

    /// A view whose glow graph alone exceeds the quota is too large for the lit targets themselves, so the graph is
    /// made heavier instead: full-size limiter passes at a view that draws lit.
    static func checkOverQuota() throws {
        let shot: PhaseGardenLitShot = try PhaseGardenLitShot.target("pg-021", tick: 4)
        let made: Made = try PhaseGardenLitFixture.finalScene(shot, look: try PhaseGardenLitFixture.look(),
                                                              reduceFlashing: true)
        let edge: Int = refusedEdge
        var graph: EffectGraphDescription = made.scene.graph
        let limiter: EffectPassDescription = try #require(graph.passes.last, "a limiter pass")
        while graph.passes.count < 64, (try? EffectGraphValidator.validate(graph, width: edge, height: edge)) != nil {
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
        #expect(edge <= host.maxRenderSize && edge * edge <= RenderHost.maxOffscreenPixels, "the view can be drawn")
        let refused: StillImage = try PhaseGardenLitFixture.frame(host, size: edge)
        let error: Error? = made.scene.lastError
        made.scene.bypassEffects = true
        let plain: StillImage = try PhaseGardenLitFixture.frame(host, size: edge)
        PhaseGardenLitFixture.expectLit(made.drawing, "over quota")
        PhaseGardenLitFixture.finish(host, "over quota")
        if case EffectGraphError.overQuota? = error as? EffectGraphError {
            print("PROBE over-quota \(edge) \(graph.passes.count)")
        } else {
            Issue.record("expected an over-quota error at \(edge) px, got \(String(describing: error))")
        }
        try #require(refused.rgba.count == plain.rgba.count)
        // One pixel in 101 is read: the frame has more than 4 million.
        var different: Int = 0
        var lit: Int = 0
        for p in stride(from: 0, to: plain.width * plain.height, by: 101) {
            for c in 0..<3 where refused.rgba[p * 4 + c] != plain.rgba[p * 4 + c] { different += 1 }
            if StillProbe.isLit(plain.rgba, offset: p * 4) { lit += 1 }
        }
        #expect(different == 0, "the lit scene is presented without a glow")
        #expect(lit > 0, "the scene is not empty")
    }
}
#endif
