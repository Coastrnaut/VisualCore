// MoireObservatoryLitSafetyTests — feature R03-G22-05 T-R03G2205-026, -031 (agent D) (SC-R03G2205-005, -007, -008; US4,
// US5; E12, E14 … E18, E20; contracts/shaders.md §Simulator tests, §Effects and flash budget). Motion that never
// flashes and a drawing that always shows something true, on the simulator:
//   - editsDoNotFlash, beatDoesNotFlash, cutsTenFramesApart: regions of 8 px at 128 px with the glow, swings of 0.1
//     with a darker state below 0.8, at most 3 in any 60 frames; `PROBE flash <series> <most> <largest change>`.
//   - changesAreMirrored: an undo is the same film backward, a turn and a slide, with one setting's dials (R4).
//   - reduceFlashingHalves, reduceMotionHolds: the two accessibility switches.
//   - brokenShaderFallsBack, badInputKeepsThePicture: every failure shows the scene or the last picture and says why.
//   - nothingLeaks: release, memory warning, a new context, a resize and the teardown.
// Every host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assertion. The model's
// predictions (1 flash and 0.1281; 0 and 0.0108; 3; 0.500) stand in comments only. Not device evidence.
#if os(iOS)
import Foundation
import MoireObservatoryCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import MoireObservatoryExperience
@testable import MoireObservatoryScene

/// The motion, accessibility, fallback and lifecycle tests of the lit drawing (see the file header).
///
/// Range: tiers 0 and 3, square frames. Cost: about 85 frames of 128 × 128, 100 of 256 × 256 and 3 of 1,024 × 1,024.
/// Deterministic on one runtime.
@Suite(.serialized) @MainActor struct MoireObservatoryLitSafetyTests {
    typealias Fixture = MoireObservatoryLitFixture
    typealias Shot = MoireObservatoryShot

    /// The frame edge and the flash region's edge in pixels.
    static let size: Int = 128
    static let regionSize: Int = 8
    /// The flash rule: at most 3 flashes in 60 frames, swings of at least 0.1 with a darker state below 0.8.
    static let flashWindow: Int = 60
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    static let flashLimit: Int = 3
    /// The given length of a drawn edit and the frames of a series.
    static let length: Int = 22
    static let seriesFrames: Int = 180
    /// The least largest region change of the alternation, so that the counter has something to count.
    static let leastChange: Double = 0.1
    /// Every how many frames the beat is drawn, and mo-061's period at its own pace.
    static let beatStride: Int = 6
    static let beatPeriod: Int = 237
    /// The frames between two cuts.
    static let cutFrames: Int = 10
    /// The bounds of the reduced glow's share of the band gain.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The parts built before a broken build fails.
    static let buildsBeforeFailure: Int = 2
    /// A setting that no level accepts: it has no layer.
    static let refused: MoireSetting = MoireSetting(rotations: [], offsets: [])

    // MARK: - Flash series

    /// The mean light of each region of `image`.
    static func regions(_ image: StillImage) -> [Double] {
        FlashCounter.regionMeans(rgba: image.rgba, width: image.width, height: image.height, region: regionSize)
    }

    /// The most flashes of any region in any `window` consecutive entries of `frames`, and the largest region change.
    static func flashes(_ frames: [[Double]], window: Int) -> (most: Int, change: Double) {
        var most: Int = 0
        var change: Double = 0
        for region in 0..<(frames.first?.count ?? 0) {
            let series: [Double] = frames.map { $0[region] }
            most = max(most, FlashCounter.mostInWindow(series, window: window, swing: flashSwing, darker: flashDarker))
            change = max(change, (series.max() ?? 0) - (series.min() ?? 0))
        }
        return (most, change)
    }

    /// mo-001's edit to and fro without a pause, 180 frames from the 23 distinct ones (1 flash and 0.1281 predicted).
    @Test func editsDoNotFlash() throws {
        let shot: Shot = try Shot.edit("mo-001", 1, frame: 0, length: Self.length)
        let made: Fixture.Made = try Fixture.finalScene(shot, look: try Fixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        var distinct: [[Double]] = []
        for frame in 0...Self.length {
            made.drawing.setChange(from: shot.setting, to: shot.goal, frame: frame, length: Self.length)
            distinct.append(Self.regions(try Fixture.frame(host, size: Self.size)))
        }
        Fixture.close(made, host, "edit")
        var frames: [[Double]] = []
        for k in 0..<Self.seriesFrames {
            let x: Int = k % (2 * Self.length)
            frames.append(distinct[x <= Self.length ? x : 2 * Self.length - x])
        }
        let reading: (most: Int, change: Double) = Self.flashes(frames, window: Self.flashWindow)
        print("PROBE flash edit \(reading.most) \(Fixture.text(reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one 60-frame window")
        #expect(reading.change >= Self.leastChange, "largest change \(reading.change)")
    }

    /// One beat of mo-061's target, every 6th frame, so a second is a window of 10 (0 flashes and 0.0108 predicted).
    @Test func beatDoesNotFlash() throws {
        let shot: Shot = try Shot.target("mo-061")
        let look: MoireLook = try Fixture.look()
        #expect(look.beatPeriod(variety: shot.variety) == Self.beatPeriod, "the frames cover one beat")
        let made: Fixture.Made = try Fixture.finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var frames: [[Double]] = []
        for beat in stride(from: 0, to: Self.beatPeriod, by: Self.beatStride) {
            made.drawing.setBeat(beat)
            frames.append(Self.regions(try Fixture.frame(host, size: Self.size)))
        }
        Fixture.close(made, host, "beat")
        let reading: (most: Int, change: Double) = Self.flashes(frames, window: Self.flashWindow / Self.beatStride)
        print("PROBE flash beat \(reading.most) \(Fixture.text(reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one second")
        #expect(reading.change > 0, "the beat moves the picture")
    }

    /// Two settings of mo-010 cut to and fro every 10 frames (3 flashes predicted).
    @Test func cutsTenFramesApart() throws {
        let shot: Shot = try Shot.edit("mo-010", 2, frame: 0, length: Self.length)
        let made: Fixture.Made = try Fixture.finalScene(shot.resting(atEnd: false), look: try Fixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        var both: [[Double]] = []
        for setting in [shot.setting, shot.goal] {
            made.drawing.update(setting)
            both.append(Self.regions(try Fixture.frame(host, size: Self.size)))
        }
        Fixture.close(made, host, "cuts")
        let frames: [[Double]] = (0..<Self.seriesFrames).map { both[($0 / Self.cutFrames) % 2] }
        let reading: (most: Int, change: Double) = Self.flashes(frames, window: Self.flashWindow)
        print("PROBE flash cuts \(reading.most) \(Fixture.text(reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one 60-frame window")
        #expect(reading.change > 0, "the two settings differ")
    }

    // MARK: - Mirrored changes

    /// One turn and one slide: equal bytes forward and backward, the end drawn as at rest, and a new edit from there.
    @Test func changesAreMirrored() throws {
        let look: MoireLook = try Fixture.look()
        let cases: [(name: String, shot: Shot, isTurn: Bool)] = [
            (name: "turn", shot: try Shot.edit("mo-001", 1, frame: 0, length: Self.length), isTurn: true),
            (name: "slide", shot: try Shot.edit("mo-010", 2, frame: 0, length: Self.length), isTurn: false),
        ]
        for (name, shot, isTurn) in cases {
            let from: MoireSetting = shot.setting
            let to: MoireSetting = shot.goal
            let change: MoireChange = try #require(MoireChange(level: shot.level, from: from, to: to))
            #expect((change.turn != 0) == isTurn && (change.slide != 0) == !isTurn, "\(name): \(change)")
            let start: StillImage = try Fixture.plain(shot.resting(atEnd: false), look: look)
            let end: StillImage = try Fixture.plain(shot.resting(atEnd: true), look: look)
            let drawing: MoireObservatoryLitDrawing = try Fixture.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            func picture(_ a: MoireSetting, _ b: MoireSetting, _ frame: Int) throws -> StillImage {
                drawing.setChange(from: a, to: b, frame: frame, length: Self.length)
                return try Fixture.frame(host)
            }

            // The film forward, with no part built or coded after its first frame, and backward.
            drawing.useSettledPartsForTesting(to)
            _ = try picture(from, to, 1)
            let builds: Int = drawing.partBuilds
            let codings: Int = drawing.codings
            var forward: [StillImage] = []
            for frame in [5, 11, 17] { forward.append(try picture(from, to, frame)) }
            #expect(drawing.partBuilds == builds, "\(name): \(drawing.partBuilds - builds) parts built on the way")
            #expect(drawing.codings == codings, "\(name): \(drawing.codings - codings) parts coded on the way")
            #expect(forward[0] != forward[1] && forward[1] != forward[2], "\(name): the frames move")
            for (index, frame) in [5, 11, 17].enumerated() {
                let back: StillImage = try picture(to, from, Self.length - frame)
                let difference: Int = Fixture.largestDifference(forward[index], back)
                print("PROBE mirrored \(name) \(frame) \(difference)")
                #expect(back == forward[index], "\(name): frame \(frame) and its mirror differ by \(difference)/255")
            }

            // Without the seam frame 0 already shows dials, field and tally of the setting asked for.
            let settled: StillImage = try picture(from, to, 0)
            drawing.useSettledPartsForTesting(from)
            let held: StillImage = try picture(from, to, 0)
            #expect(Fixture.largestDifference(held, start) <= 1, "\(name): the lattice starts where it stood")
            drawing.useSettledPartsForTesting(nil)
            let real: StillImage = try picture(from, to, 0)
            #expect(real == settled, "\(name): the dials show the end at frame 0")
            #expect(real != held, "\(name): the dials moved at once")

            // The last frame is the end at rest, and the way back starts there.
            #expect(try picture(from, to, Self.length) == end, "\(name): the last frame is the end drawn fresh")
            #expect(drawing.litContent?.setting == to)
            drawing.useSettledPartsForTesting(to)
            let again: StillImage = try picture(to, from, 0)
            #expect(Fixture.largestDifference(again, end) <= 1, "\(name): a new edit starts at that end")
            drawing.useSettledPartsForTesting(nil)
            Fixture.expectLit(drawing, name)
            Fixture.finish(host, name)
        }
    }

    // MARK: - Reduce Flashing and Reduce Motion

    /// Half the glow and one limiter (0.500 of the gain predicted), judged at 1,024 px.
    @Test func reduceFlashingHalves() throws {
        let shot: Shot = try Shot.target("mo-001")
        let look: MoireLook = try Fixture.look()
        let full: Double = try #require(look.glow, "tier 0 has a glow").intensity
        let size: Int = Fixture.measureSize
        let made: Fixture.Made = try Fixture.finalScene(shot, look: look, reduceFlashing: true)
        let glow: EffectPassDescription? = made.scene.graph.passes.first { $0.id == GlowSetting.passID }
        #expect(glow?.params["intensity"] ?? [] == [full * 0.5], "half the glow's intensity")
        let host: RenderHost = try RenderHost(scene: made.scene)
        let reduced: StillImage = try Fixture.frame(host, size: size)
        let order: [String] = made.scene.renderer?.lastOrder ?? []
        #expect(order.filter { $0 == GlowSetting.flashLimitPassID }.count == 1, "one limiter: \(order)")
        Fixture.close(made, host, "reduce flashing")

        let glowing: StillImage = try Fixture.final(shot, look: look, size: size)
        let plain: StillImage = try Fixture.plain(shot, look: look, size: size)
        let footprint: MoireFootprint = try Fixture.footprint(shot, look: look, size: size, isNearStars: true)
        let whole: Double = Fixture.band(glowing, plain, footprint).gain
        let half: Double = Fixture.band(reduced, plain, footprint).gain
        try #require(whole > 0, "the full glow raises the band")
        let share: Double = half / whole
        print("PROBE reduce-flashing mo-001 \(Fixture.text(share, 3))")
        #expect(share >= Self.reducedLow && share <= Self.reducedHigh, "band gains \(half) of \(whole)")
    }

    /// The beat is held at 0 and an edit, an undo and a governor step end on the setting asked for.
    @Test func reduceMotionHolds() throws {
        let look: MoireLook = try Fixture.look()
        let shot: Shot = try Shot.edit("mo-010", 2, frame: 11, length: Self.length)
        let from: MoireSetting = shot.setting
        let to: MoireSetting = shot.goal
        let older: StillImage = try Fixture.plain(shot.resting(atEnd: false), look: look)
        let newer: StillImage = try Fixture.plain(shot.resting(atEnd: true), look: look)
        let middle: StillImage = try Fixture.plain(shot, look: look)
        #expect(older != newer && middle != older && middle != newer, "three different pictures")

        let drawing: MoireObservatoryLitDrawing = try Fixture.drawing(shot.resting(atEnd: false), look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        func shows(_ wanted: StillImage, _ label: String) throws {
            let image: StillImage = try Fixture.frame(host)
            #expect(image == wanted, "\(label): \(MoireObservatoryStillTests.differingPixels(image, wanted)) px differ")
        }
        drawing.setBeat(60)
        #expect(try Fixture.frame(host) != older, "without the switch the beat moves the picture")
        drawing.setReduceMotion(true)
        let held: StillImage = try Fixture.frame(host)
        drawing.setBeat(17)
        try shows(held, "two frame indices")
        #expect(held == older, "the beat is held at 0")
        for frame in [1, 11] {
            drawing.setChange(from: from, to: to, frame: frame, length: Self.length)
            try shows(newer, "an edit cuts to its end at frame \(frame)")
            drawing.setChange(from: to, to: from, frame: frame, length: Self.length)
            try shows(older, "an undo cuts to its end at frame \(frame)")
        }
        drawing.setReduceMotion(false)
        drawing.setBeat(0)

        // The switch, and a bad length or frame, within a running edit and undo.
        for (a, b, goal) in [(from, to, newer), (to, from, older)] {
            drawing.setChange(from: a, to: b, frame: 11, length: Self.length)
            #expect(drawing.litContent?.setting == b, "the content is the setting asked for")
            #expect(try Fixture.frame(host) != goal, "the edit is on its way")
            drawing.setReduceMotion(true)
            try shows(goal, "the switch ends the edit at \(b.line)")
            drawing.setReduceMotion(false)
            for (frame, length) in [(11, 17), (0, 0), (23, 22), (-1, 22), (11, 61)] {
                drawing.setChange(from: a, to: b, frame: frame, length: length)
                try shows(goal, "frame \(frame) of \(length) cuts to \(b.line)")
            }
        }

        // A governor step within an edit and within an undo ends it at the new tier.
        let weak: MoireLook = try Fixture.look(3)
        for (a, b, atEnd) in [(from, to, true), (to, from, false)] {
            let wanted: StillImage = try Fixture.plain(shot.resting(atEnd: atEnd), look: weak)
            drawing.setLook(look)
            drawing.setChange(from: a, to: b, frame: 11, length: Self.length)
            drawing.setLook(weak)
            try shows(wanted, "a tier step ends the edit at \(b.line)")
        }
        Fixture.expectLit(drawing, "reduce motion")
        Fixture.finish(host, "reduce motion")
    }

    // MARK: - Fallback

    /// A failed setup and a failed build draw the flat scene of the setting asked for, at rest and within an edit.
    @Test func brokenShaderFallsBack() throws {
        let look: MoireLook = try Fixture.look()
        let moving: Shot = try Shot.edit("mo-010", 2, frame: 11, length: Self.length)
        for shot in [moving.resting(atEnd: true), moving] {
            let state: String = shot.edit == nil ? "rest" : "edit"
            let expected: StillImage = try MoireObservatoryStillTests.frame(try shot.snapshot(), "flat")
            #expect(StillProbe.litPixels(expected) > 0, "the flat scene is not empty")
            for name in ["setup", "build"] {
                let drawing: MoireObservatoryLitDrawing = try Fixture.drawing(shot, look: look)
                if name == "setup" {
                    drawing.failSetupForTesting = true
                } else {
                    drawing.failAfterBuildsForTesting = Self.buildsBeforeFailure
                }
                let host: RenderHost = try RenderHost(scene: drawing)
                let image: StillImage = try Fixture.frame(host)
                print("PROBE lit-fallback \(state) \(name) \(image == expected) \(drawing.fallbackReason ?? "none")")
                #expect(drawing.fallbackReason != nil, "\(state) \(name): the reason is reported")
                #expect(drawing.gpuParts == 0, "\(state) \(name): no lit renderer is kept")
                #expect(image == expected, "\(state) \(name): the flat scene is drawn")
                Fixture.finish(host, "\(state) \(name)")
            }
        }
    }

    /// Refused settings and looks keep the picture; a part without codes stays whole and dim and is named.
    @Test func badInputKeepsThePicture() throws {
        let look: MoireLook = try Fixture.look()
        let shot: Shot = try Shot.target("mo-061")
        let drawing: MoireObservatoryLitDrawing = try Fixture.drawing(shot, look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        let sound: StillImage = try Fixture.frame(host)
        Fixture.expectLit(drawing, "sound")
        let requests: [(name: String, ask: () -> Void)] = [
            (name: "a cut", ask: { drawing.update(Self.refused) }),
            (name: "an edit from nowhere", ask: {
                drawing.setChange(from: Self.refused, to: shot.setting, frame: 5, length: Self.length)
            }),
            (name: "an edit to nowhere", ask: {
                drawing.setChange(from: shot.setting, to: Self.refused, frame: 5, length: Self.length)
            }),
        ]
        for (name, ask) in requests {
            ask()
            #expect(drawing.sceneReason != nil, "\(name): the reason is reported")
            #expect(drawing.fallbackReason == nil, "\(name): \(drawing.fallbackReason ?? "")")
            #expect(try Fixture.frame(host) == sound, "\(name) keeps the picture")
            drawing.update(shot.setting)
            #expect(drawing.sceneReason == nil, "\(name): an accepted setting clears the reason")
        }
        // A look outside the schema cannot be made, so nothing reaches the drawing.
        #expect(throws: MoireLookError.self) { try Fixture.changed(look, tier: 4) }
        #expect(throws: MoireLookError.self) { try Fixture.changed(look, shimmer: .nan) }
        #expect(try Fixture.frame(host) == sound, "a refused look keeps the picture")

        let footprint: MoireFootprint = try Fixture.footprint(shot, look: look)
        for kind in [MoirePartKind.dial, .stars, .marks, .field, .tally, .grating, .board] {
            drawing.refuseCodesForTesting(kind)
            drawing.update(shot.setting)
            let image: StillImage = try Fixture.frame(host)
            let reason: String = drawing.codeReason ?? "none"
            print("PROBE uncoded \(kind.rawValue) \(reason)")
            #expect(reason.contains(kind.rawValue), "the reason names \(kind.rawValue): \(reason)")
            #expect(drawing.fallbackReason == nil, "\(kind): \(drawing.fallbackReason ?? "")")
            #expect(image != sound, "\(kind): the dim state is seen")
            Self.expectDim(image, kind, footprint, look)
            // Another request codes the part again.
            drawing.update(shot.level.startSetting)
            drawing.update(shot.setting)
            #expect(drawing.codeReason == nil, "\(kind): \(drawing.codeReason ?? "")")
            #expect(try Fixture.frame(host) == sound, "\(kind): sound codes draw the first picture again")
        }
        Fixture.expectLit(drawing, "sound again")
        Fixture.finish(host, "refusals")
    }

    /// Checks that an uncoded part of `kind` is still seen where it stood and is no lighter than its dim class.
    static func expectDim(_ image: StillImage, _ kind: MoirePartKind, _ footprint: MoireFootprint,
                          _ look: MoireLook) {
        let surfaces: Set<MoireSurface>
        switch kind {
        case .dial: surfaces = [.consoleGlyph, .raised, .sector, .lockBall, .lockCube]
        case .tally: surfaces = [.freePip, .usedPip, .diamond]
        case .stars:
            #expect(MoireObservatoryStarReading.groups(image, footprint) == 0, "no uncoded star glows")
            return
        default: return
        }
        let mask: ProjectedCoverage = kind == .dial
            ? footprint.mask(surfaces).eroded(radius: 1) : footprint.mask(surfaces)  // a pip is too small to erode
        let light: Double = Fixture.most(image, mask)
        #expect(mask.count > 0 && light > 0, "\(kind): the part is drawn")
        // One step of a byte at this light is below 0.003.
        #expect(light <= look.levels.sectorLow + 0.003, "\(kind): light \(light) above its dim class")
    }

    // MARK: - Lifecycle

    /// One frame of an edit through every loss of GPU objects, beside a play that nobody touches.
    @Test func nothingLeaks() throws {
        let shot: Shot = try Shot.edit("mo-010", 2, frame: 4, length: Self.length)
        let play: MoireObservatoryPlay = MoireObservatoryPlay(level: shot.level)
        let fingerprint: String = play.fingerprint
        let made: Fixture.Made = try Fixture.finalScene(shot, look: try Fixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        #expect(made.drawing.gpuParts == 0, "nothing is built before the first frame")
        let first: StillImage = try Fixture.frame(host, size: Self.size)
        let parts: Int = made.drawing.gpuParts
        #expect(parts > 0)

        made.drawing.releaseGPU()
        #expect(made.drawing.gpuParts == 0, "releaseGPU")
        #expect(try Fixture.frame(host, size: Self.size) == first, "after releaseGPU")
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(made.drawing.gpuParts == 0, "memory warning")
        #expect(try Fixture.frame(host, size: Self.size) == first, "after the memory warning")
        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context")
        #expect(try Fixture.frame(host, size: Self.size) == first, "on the new context")
        let large: StillImage = try Fixture.frame(host, size: Self.size * 2)
        #expect(large.rgba.count == first.rgba.count * 4)
        #expect(try Fixture.frame(host, size: Self.size) == first, "after a resize and back")
        #expect(made.drawing.gpuParts == parts, "the same parts are held")

        // A caller's camera draws another view; without it the authored one is back.
        var camera: OrbitCamera = MoireView(snapshot: try shot.snapshot(), width: Self.size, height: Self.size).camera
        camera.yaw += 0.4
        made.drawing.camera = camera
        #expect(try Fixture.frame(host, size: Self.size) != first, "a turned camera")
        made.drawing.camera = nil
        #expect(try Fixture.frame(host, size: Self.size) == first, "back to the authored camera")

        Fixture.close(made, host, "lifecycle")
        #expect(made.drawing.gpuParts == 0, "nothing is held after the host")
        #expect(play.fingerprint == fingerprint, "the play is unchanged")
        #expect(MoireObservatoryPlay(level: shot.level).fingerprint == fingerprint, "a fresh play is unchanged")
    }
}
#endif
