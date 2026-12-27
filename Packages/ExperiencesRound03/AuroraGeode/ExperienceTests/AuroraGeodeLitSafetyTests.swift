// AuroraGeodeLitSafetyTests — feature R03-G23-05 T-R03G2305-031, -036 (agent D) (SC-R03G2305-005 … 008; US4, US5;
// E8 … E10, E17, E19 … E21; contracts/shaders.md §Simulator checks). Motion that never flashes and a drawing that
// always shows something true, on the simulator:
//   - beatDoesNotFlash, alternationStaysSafe, redShareStaysLow: one beat of ag-021's target (224 frames) and 180 frames
//     of its second edit forward and undone, built from the 21 frames drawn once; regions of 8 px at 128 px, with the
//     glow and the level camera. `PROBE flash <sequence> <max> <largest change>`, `PROBE red-share <sequence> <max>`.
//   - reduceMotionCutsAndHolds, reduceFlashingHalvesTheGlow: the two accessibility switches.
//   - tiersKeepTheFacts: every kind of part is seen on every tier, at most 17 draws, a tier change within a step keeps
//     the frame, the glow targets stay within the shared quota by the validator's arithmetic.
//   - failureDrawsTheFlatScene: a failed setup and a failed build draw the flat scene of R03-G23-04 byte for byte; a
//     refused setting keeps the pixels; refused codes are listed, and curtains without codes stand opaque without bars.
//   - nothingLeaksAndPlayIsUntouched: release, memory warning, a new context and a resize redraw the same frame.
// Every host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assertion. The model's
// predictions (0 flashes and 0.017; 2 and 0.138; red share 0.59) stand in comments only. Not device evidence.
#if os(iOS)
import AuroraGeodeCore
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
@testable import AuroraGeodeExperience
@testable import AuroraGeodeScene

/// The motion, tier, fallback and lifecycle tests of the lit drawing (see the file header).
@Suite(.serialized) @MainActor struct AuroraGeodeLitSafetyTests {
    typealias Fixture = AuroraGeodeLitFixture
    /// The scene and drawing of a final render.
    typealias Made = (scene: EffectScene, drawing: AuroraGeodeLitDrawing)

    /// The frame edge and the flash region's edge in pixels.
    static let size: Int = 128
    static let regionSize: Int = 8
    /// The flash rule: at most 3 flashes in 60 frames, swings of at least 0.1 with a darker state below 0.8.
    static let flashWindow: Int = 60
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    static let flashLimit: Int = 3
    /// ag-021's beat period at its own pace.
    static let beatPeriod: Int = 224
    /// The alternation: the shortest step and the frames of the series.
    static let stepLength: Int = 20
    static let stepFrames: Int = 180
    /// The least largest region change of the alternation, so that the counter has something to count.
    static let leastChange: Double = 0.1
    /// The largest linear red share of a pixel of at least this luminance.
    static let redLimit: Double = 0.80
    static let redLuminance: Double = 0.01
    /// The bounds of the reduced glow's band gain ratio.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The largest view, pixels, and the most draws of a frame.
    static let largeWidth: Int = 2_048
    static let largeHeight: Int = 2_732
    static let mostDraws: Int = 17

    // MARK: - Flash series

    /// The region means of a drawn sequence and its largest red share.
    struct Series {
        var frames: [[Double]] = []
        var red: Double = 0

        /// Adds one frame.
        @MainActor
        mutating func add(_ image: StillImage) {
            frames.append(FlashCounter.regionMeans(rgba: image.rgba, width: image.width, height: image.height,
                                                   region: AuroraGeodeLitSafetyTests.regionSize))
            for p in 0..<(image.width * image.height)
            where Fixture.luminance(image, p) >= AuroraGeodeLitSafetyTests.redLuminance {
                let r: Double = FlashCounter.decodeTable[Int(image.rgba[p * 4])]
                let g: Double = FlashCounter.decodeTable[Int(image.rgba[p * 4 + 1])]
                let b: Double = FlashCounter.decodeTable[Int(image.rgba[p * 4 + 2])]
                red = max(red, r / (r + g + b))
            }
        }
    }

    /// The sequences drawn so far; each is drawn once for the tests that read it.
    private static var drawnBeat: Series?
    private static var drawnStep: Series?

    /// One beat of ag-021's target.
    static func beatSeries() throws -> Series {
        if let drawnBeat { return drawnBeat }
        let shot: AuroraGeodeShot = try AuroraGeodeShot.target("ag-021")
        let look: AuroraGeodeLook = try Fixture.look()
        #expect(look.beatPeriod(variety: shot.variety) == beatPeriod, "the frames cover one beat")
        let made: Made = try Fixture.finalScene(shot, look: look)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var series: Series = Series()
        for beat in 0..<beatPeriod {
            made.drawing.setBeat(beat)
            series.add(try Fixture.frame(host, size: size))
        }
        close(made, host, "beat")
        drawnBeat = series
        return series
    }

    /// Frames 0 … 20 of ag-021's second edit; within the step nothing is built.
    static func stepSeries() throws -> Series {
        if let drawnStep { return drawnStep }
        let shot: AuroraGeodeShot = try AuroraGeodeShot.edit("ag-021", 2, frame: 0, length: stepLength)
        let to: AuroraGeodeSetting = shot.resting(newer: true).setting
        let made: Made = try Fixture.finalScene(shot, look: try Fixture.look())
        let host: RenderHost = try RenderHost(scene: made.scene)
        var series: Series = Series()
        var builds: Int = 0
        for frame in 0...stepLength {
            made.drawing.setStep(from: shot.setting, to: to, frame: frame, length: stepLength, undo: false)
            let before: Int = made.drawing.partBuilds
            series.add(try Fixture.frame(host, size: size))
            if frame >= 2, frame < stepLength { builds += made.drawing.partBuilds - before }
        }
        close(made, host, "step")
        #expect(builds == 0, "a frame within a step changes uniforms only, \(builds) renderers built")
        drawnStep = series
        return series
    }

    /// The most flashes of any region in 60 frames and the largest region change of `frames`.
    static func flashes(_ frames: [[Double]]) -> (most: Int, change: Double) {
        var most: Int = 0
        var change: Double = 0
        for region in 0..<(frames.first?.count ?? 0) {
            let series: [Double] = frames.map { $0[region] }
            most = max(most, FlashCounter.mostInWindow(series, window: flashWindow, swing: flashSwing,
                                                       darker: flashDarker))
            change = max(change, (series.max() ?? 0) - (series.min() ?? 0))
        }
        return (most, change)
    }

    /// Checks a finished effect scene and destroys its host.
    static func close(_ made: Made, _ host: RenderHost, _ label: String) {
        Fixture.expectLit(made.drawing, label)
        #expect(made.scene.lastError == nil, "\(label): \(String(describing: made.scene.lastError))")
        Fixture.finish(host, label)
    }

    /// One whole beat at rest (0 flashes and 0.017 predicted).
    @Test func beatDoesNotFlash() throws {
        let series: Series = try Self.beatSeries()
        let reading: (most: Int, change: Double) = Self.flashes(series.frames)
        print("PROBE flash beat \(reading.most) \(Fixture.text(reading.change))")
        #expect(series.frames.count == Self.beatPeriod)
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one 60-frame window")
        #expect(reading.change > 0, "the beat moves the picture")
    }

    /// The edit and its undo without a pause (2 flashes and 0.138 predicted).
    @Test func alternationStaysSafe() throws {
        let drawn: [[Double]] = try Self.stepSeries().frames
        try #require(drawn.count == Self.stepLength + 1)
        var frames: [[Double]] = []
        for k in 0..<Self.stepFrames {
            let x: Int = k % (2 * Self.stepLength)
            frames.append(drawn[x <= Self.stepLength ? x : 2 * Self.stepLength - x])
        }
        let reading: (most: Int, change: Double) = Self.flashes(frames)
        print("PROBE flash alternation \(reading.most) \(Fixture.text(reading.change))")
        #expect(reading.most <= Self.flashLimit, "\(reading.most) flashes in one 60-frame window")
        #expect(reading.change >= Self.leastChange, "largest change \(reading.change)")
    }

    /// The red share of both sequences (0.59 predicted).
    @Test func redShareStaysLow() throws {
        let sequences: [(name: String, series: Series)] = [
            (name: "beat", series: try Self.beatSeries()), (name: "alternation", series: try Self.stepSeries()),
        ]
        for (name, series) in sequences {
            print("PROBE red-share \(name) \(Fixture.text(series.red, 3))")
            #expect(series.red > 0, "\(name): no pixel was read")
            #expect(series.red < Self.redLimit, "\(name): red share \(series.red)")
        }
    }

    // MARK: - Reduce Motion and Reduce Flashing

    /// A setting that no level accepts: it has no light.
    static let refused: AuroraGeodeSetting = AuroraGeodeSetting(sources: [])

    /// The beat is held, a step cuts, and whatever ends a step leaves the snapshot it was going to.
    @Test func reduceMotionCutsAndHolds() throws {
        let look: AuroraGeodeLook = try Fixture.look()
        let shot: AuroraGeodeShot = try AuroraGeodeShot.edit("ag-021", 2, frame: 11, length: 22)
        let from: AuroraGeodeSetting = shot.setting
        let to: AuroraGeodeSetting = shot.resting(newer: true).setting
        let older: StillImage = try Fixture.plain(shot.resting(newer: false), look: look, size: Self.size)
        let newer: StillImage = try Fixture.plain(shot.resting(newer: true), look: look, size: Self.size)
        let middle: StillImage = try Fixture.plain(shot, look: look, size: Self.size)
        #expect(older != newer && middle != older && middle != newer, "three different pictures")

        let drawing: AuroraGeodeLitDrawing = try Fixture.drawing(shot.resting(newer: false), look: look)
        let host: RenderHost = try RenderHost(scene: drawing)
        func shows(_ wanted: StillImage, _ label: String) throws {
            let image: StillImage = try Fixture.frame(host, size: Self.size)
            #expect(image == wanted, "\(label)")
        }
        drawing.setBeat(60)
        let moving: StillImage = try Fixture.frame(host, size: Self.size)
        #expect(moving != older, "without the switch the beat moves the picture")
        drawing.setReduceMotion(true)
        try shows(older, "beat 60 is held at 0")
        drawing.setBeat(17)
        try shows(older, "beat 17 is held at 0")
        drawing.setStep(from: from, to: to, frame: 11, length: 22, undo: false)
        try shows(newer, "an edit cuts to its end")
        drawing.setStep(from: from, to: to, frame: 11, length: 22, undo: true)
        try shows(older, "an undo cuts to its end")
        drawing.setReduceMotion(false)
        drawing.setBeat(0)

        // A new request during a step: a refused one leaves the end of the step, not its middle.
        for undo in [false, true] {
            let goal: StillImage = undo ? older : newer
            drawing.setStep(from: from, to: to, frame: 11, length: 22, undo: undo)
            try shows(middle, "undo \(undo): the middle of the step")
            #expect(drawing.litContent?.setting == (undo ? from : to), "undo \(undo): the content is the goal")
            drawing.update(setting: Self.refused)
            #expect(drawing.sceneReason != nil, "undo \(undo): the setting is refused")
            try shows(goal, "undo \(undo): a new request ends the step at its goal")
            drawing.setStep(from: from, to: to, frame: 11, length: 22, undo: undo)
            #expect(drawing.sceneReason == nil, "an accepted request clears the reason")
            drawing.setReduceMotion(true)
            try shows(goal, "undo \(undo): the switch ends the step at its goal")
            drawing.setReduceMotion(false)
            // A short length, no length and a frame outside the step cut as well.
            for (frame, length) in [(11, 19), (0, 0), (23, 22), (-1, 22)] {
                drawing.setStep(from: from, to: to, frame: frame, length: length, undo: undo)
                try shows(goal, "undo \(undo): frame \(frame) of \(length) cuts")
            }
        }
        Fixture.expectLit(drawing, "reduce motion")
        Fixture.finish(host, "reduce motion")
    }

    /// Half the glow and one limiter; the drawing's own pixels and its beat stay.
    @Test func reduceFlashingHalvesTheGlow() throws {
        let shot: AuroraGeodeShot = try AuroraGeodeShot.target("ag-021")
        let look: AuroraGeodeLook = try Fixture.steadyLook()
        let full: Double = try #require(look.glow, "tier 0 has a glow").intensity
        let size: Int = Fixture.measureSize
        let camera: OrbitCamera = try shot.authoredCamera()
        let made: Made = try Fixture.finalScene(shot, look: look, camera: camera, reduceFlashing: true)
        let glow: EffectPassDescription? = made.scene.graph.passes.first { $0.id == GlowSetting.passID }
        #expect(glow?.params["intensity"] ?? [] == [full * 0.5], "half the glow's intensity")
        let host: RenderHost = try RenderHost(scene: made.scene)
        let reduced: StillImage = try Fixture.frame(host, size: size)
        let order: [String] = made.scene.renderer?.lastOrder ?? []
        #expect(order.filter { $0 == GlowSetting.flashLimitPassID }.count == 1, "one limiter: \(order)")
        Self.close(made, host, "reduce flashing")

        let glowing: StillImage = try Fixture.final(shot, look: look, camera: camera, size: size)
        let plain: StillImage = try Fixture.plain(shot, look: look, camera: camera, size: size)
        let footprint: AuroraGeodeFootprint = try AuroraGeodeFootprint(shot, look: look, camera: camera, size: size)
        let whole: Double = Fixture.band(glowing, plain, footprint).gain
        let half: Double = Fixture.band(reduced, plain, footprint).gain
        try #require(whole > 0, "the full glow raises the band")
        let ratio: Double = half / whole
        print("PROBE reduce-flashing ag-021 \(Fixture.text(ratio, 3))")
        #expect(ratio >= Self.reducedLow && ratio <= Self.reducedHigh, "band gains \(half) of \(whole)")
    }

    // MARK: - Tiers

    /// The same facts on four tiers, a tier change within a step, and the glow's memory.
    @Test func tiersKeepTheFacts() throws {
        let shot: AuroraGeodeShot = try AuroraGeodeShot.target("ag-006")
        #expect(shot.palette == .citrine)
        let kinds: [AuroraGeodeDrawKind] = AuroraGeodeDrawKind.allCases
        let states: AuroraGeodeStateUniforms = try shot.states()
        let step: AuroraGeodeShot = try AuroraGeodeShot.edit("ag-021", 2, frame: 4, length: 22)
        var graphs: Int = 0
        for tier in 0...3 {
            let look: AuroraGeodeLook = try Fixture.look(tier)
            #expect(try shot.states(tier: tier) == states, "tier \(tier): the states are tier 0's")
            let drawing: AuroraGeodeLitDrawing = try Fixture.drawing(shot, look: look)
            let host: RenderHost = try RenderHost(scene: drawing)
            let whole: StillImage = try Fixture.frame(host, size: Fixture.measureSize / 2)
            let draws: Int = drawing.drawCountForTesting
            print("PROBE tier-draws \(tier) \(draws)")
            #expect(draws == kinds.count + 1, "tier \(tier): one light, ten kinds and the backdrop")
            #expect(draws <= Self.mostDraws)
            for kind in kinds {
                drawing.hiddenKindsForTesting = [kind]
                let without: StillImage = try Fixture.frame(host, size: whole.width)
                #expect(without != whole, "tier \(tier): \(kind) is seen")
            }
            drawing.hiddenKindsForTesting = []
            Fixture.expectLit(drawing, "tier \(tier)")
            Fixture.finish(host, "tier \(tier)")

            // A governor step within a step shows the frame that a fresh drawing of the tier shows.
            let fresh: StillImage = try Fixture.final(step, look: look, size: Self.size)
            let made: Made = try Fixture.finalScene(step, look: try Fixture.look(tier == 0 ? 3 : 0))
            let governed: RenderHost = try RenderHost(scene: made.scene)
            let before: StillImage = try Fixture.frame(governed, size: Self.size)
            AuroraGeodeLitDrawing.apply(look, reduceFlashing: false, to: made.scene)
            let after: StillImage = try Fixture.frame(governed, size: Self.size)
            #expect(after == fresh, "tier \(tier): the frame of the step is kept")
            #expect(after != before, "tier \(tier): the tier is seen")
            #expect(made.scene.bypassEffects == (tier == 3), "tier \(tier): the glow of the tier")
            Self.close(made, governed, "tier \(tier) within a step")

            guard let glow = look.glow else { continue }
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

    // MARK: - Fallback

    /// Every failure still shows the scene and names its reason.
    @Test func failureDrawsTheFlatScene() throws {
        let look: AuroraGeodeLook = try Fixture.steadyLook()
        let step: AuroraGeodeShot = try AuroraGeodeShot.edit("ag-021", 2, frame: 11, length: 22)
        // A step falls back to the snapshot it was going to.
        let flat: AuroraGeodeGeometryDrawing = AuroraGeodeGeometryDrawing(snapshot: try step.snapshots().newer)
        let flatHost: RenderHost = try RenderHost(scene: flat)
        let expected: StillImage = try Fixture.frame(flatHost, size: Self.size)
        #expect(flat.failureReason == nil, "\(flat.failureReason ?? "")")
        Fixture.finish(flatHost, "flat")
        #expect(StillProbe.litPixels(expected) > 0, "the flat scene is not empty")
        for name in ["setup", "build"] {
            let drawing: AuroraGeodeLitDrawing = try Fixture.drawing(step, look: look)
            if name == "setup" { drawing.failSetupForTesting = true } else { drawing.failAfterBuildsForTesting = 2 }
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Fixture.frame(host, size: Self.size)
            print("PROBE lit-fallback \(name) \(image == expected) \(drawing.fallbackReason ?? "none")")
            #expect(drawing.fallbackReason != nil, "\(name): the reason is reported")
            #expect(drawing.gpuParts == 0, "\(name): no lit renderer is kept")
            #expect(image == expected, "\(name): the flat scene is drawn")
            Fixture.finish(host, name)
        }
        try Self.checkRefusals(look)
    }

    /// A refused setting keeps the picture; refused codes are listed and drawn in their dim state.
    static func checkRefusals(_ look: AuroraGeodeLook) throws {
        let shot: AuroraGeodeShot = try AuroraGeodeShot.start("ag-082")
        let camera: OrbitCamera = try shot.authoredCamera()
        let drawing: AuroraGeodeLitDrawing = try Fixture.drawing(shot, look: look, camera: camera)
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = Fixture.measureSize / 2
        let sound: StillImage = try Fixture.frame(host, size: size)
        Fixture.expectLit(drawing, "sound")
        drawing.update(setting: refused)
        #expect(drawing.sceneReason?.hasPrefix("scene: ") == true, "\(drawing.sceneReason ?? "no reason")")
        #expect(try Fixture.frame(host, size: size) == sound, "a refused setting keeps the picture")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        drawing.update(setting: shot.setting)
        #expect(drawing.sceneReason == nil, "an accepted setting clears the reason")

        for kind in [AuroraGeodeDrawKind.panes, .target, .source, .fan, .marks, .curtains] {
            drawing.refusedCodesForTesting = kind
            let image: StillImage = try Fixture.frame(host, size: size)
            let reason: String = drawing.codeReason ?? ""
            print("PROBE uncoded-reason \(reason)")
            #expect(reason.hasPrefix("codes: "), "\(kind): \(reason)")
            #expect(reason.contains("\(kind)"), "the reason names \(kind): \(reason)")
            if kind == .source || kind == .fan {
                for light in 0..<shot.entry.level.sourceCount {
                    #expect(reason.contains("\(kind) \(light)"), "every failing part is listed: \(reason)")
                }
            }
            #expect(drawing.fallbackReason == nil, "\(kind): \(drawing.fallbackReason ?? "")")
            #expect(image != sound, "\(kind): the dim state is seen")
            guard kind == .curtains else { continue }
            // Every curtain pixel is the light's colour at the stray luminance: opaque, without bars.
            let footprint: AuroraGeodeFootprint = try AuroraGeodeFootprint(shot, look: look, camera: camera, size: size)
            let cells: ProjectedCoverage = ProjectedCoverage(size: size, cells: footprint.curtained).eroded(radius: 1)
            let light: SIMD3<Double> = look.colours(shot.palette)[3]
            let wanted: SIMD3<Double> = AuroraGeodeShading.encoded(LitShading.levelled(light,
                                                                                       luminance: look.strayLevel))
            var worst: Int = 0
            for p in 0..<cells.cells.count where cells.cells[p] {
                for c in 0..<3 { worst = max(worst, abs(Int(image.rgba[p * 4 + c]) - ParityGrid.byte(wanted[c]))) }
            }
            print("PROBE uncoded-curtains \(worst) \(cells.count)")
            #expect(cells.count > 100, "curtains are seen")
            #expect(worst <= 2, "an uncoded curtain is off by \(worst)/255")
        }
        drawing.refusedCodesForTesting = nil
        #expect(try Fixture.frame(host, size: size) == sound, "sound codes draw the first picture again")
        Fixture.expectLit(drawing, "sound again")
        Fixture.finish(host, "refusals")
    }

    // MARK: - Lifecycle

    /// One frame of a step through every loss of GPU objects, beside a play that nobody touches.
    @Test func nothingLeaksAndPlayIsUntouched() throws {
        let shot: AuroraGeodeShot = try AuroraGeodeShot.edit("ag-021", 2, frame: 4, length: 22)
        let play: AuroraGeodePlay = AuroraGeodePlay(level: shot.entry.level)
        let fingerprint: String = play.fingerprint
        let made: Made = try Fixture.finalScene(shot, look: try Fixture.look())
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

        // A caller's camera with an eye that is not finite, a hidden verdict and a turned camera draw and come back.
        var broken: OrbitCamera = AuroraGeodeStep.levelCamera(shot.entry.level)
        broken.target = Vec3(Double.nan, 0, 0)
        made.drawing.setCamera(broken)
        #expect(try Fixture.frame(host, size: Self.size) == first, "a broken camera is drawn as the level camera")
        var turned: OrbitCamera = AuroraGeodeStep.levelCamera(shot.entry.level)
        turned.yaw += 2
        made.drawing.setCamera(turned)
        let order: [AuroraGeodeLane] = made.drawing.curtainOrder
        #expect(try Fixture.frame(host, size: Self.size) != first, "a turned camera")
        #expect(made.drawing.curtainOrder != order, "the curtains are ordered for the new eye")
        made.drawing.setCamera(nil)
        #expect(try Fixture.frame(host, size: Self.size) == first, "back to the level camera")
        made.drawing.setShowsVerdict(false)
        #expect(made.drawing.states.verdict.kind == .none)
        #expect(try Fixture.frame(host, size: Self.size) != first, "the verdict is hidden")
        made.drawing.setShowsVerdict(true)
        #expect(try Fixture.frame(host, size: Self.size) == first, "the verdict is back")

        Self.close(made, host, "lifecycle")
        #expect(made.drawing.gpuParts == 0, "nothing is held after the host")
        #expect(play.fingerprint == fingerprint, "the play is unchanged")
        #expect(AuroraGeodePlay(level: shot.entry.level).fingerprint == fingerprint, "a fresh play is unchanged")
    }
}
#endif
