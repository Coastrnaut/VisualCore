// EmissivePeakTests — feature R04-F05 T-R04F05-024 (agent C) (FR-R04F05-007, 010; SC-R04F05-005, 006;
// contracts/shaders.md §P5; data-model.md §Parity grids, `glow-peak`; research D6, D7). The emissive pass with the peak
// key: its prefilter text differs from the old one in the level line alone; a graph without the key and one with key 0
// give the same frames byte for byte; the peak program is built on its first use and once; the picture equals the CPU
// reference within 2/255; a text that does not compile passes the input through; the program returns after a context
// rebuild. The grid prints `PROBE round4-parity glow-peak <worst>`. Every host ends with no leaked GPU object. Explicit
// types, plain loops, no clock, no random source.
#if os(iOS)
import CoreGraphics
import Testing
import VisualCoreEffectsGraph
@testable import VisualCoreEffects
@testable import VisualCoreRendering

/// What one run of an emissive pass left behind.
private struct PeakRun {
    /// The output bytes of each frame (RGBA, rows bottom-up).
    var frames: [[UInt8]] = []
    /// The failed passes after each frame.
    var failed: [Set<String>] = []
    /// The programs compiled since the start of the run, after each frame.
    var compiled: [Int] = []
    /// The format of the blur targets of the last frame.
    var blurFormat: TextureFormat?
    /// The warnings of the registry at the end.
    var warnings: [String] = []
}

@Suite("EmissivePeakTests", .serialized) @MainActor
struct EmissivePeakTests {
    /// The largest difference between GPU and twin, in 1/255.
    static let tolerance: Double = 2
    /// The edge of the grid `glow-peak` in cells and pixels.
    static let gridSize: Int = 64

    // MARK: - Pictures

    /// The grid `glow-peak`: hue min(⌊x ÷ 9⌋, 6) of red, green, blue, yellow, cyan, magenta and white at the encoded
    /// level (y + 1) ÷ 64, each channel rounded to a byte so the reference reads what the texture holds.
    private static func hueGrid() -> EmissivePicture {
        let hues: [SIMD3<Double>] = [
            SIMD3<Double>(1, 0, 0), SIMD3<Double>(0, 1, 0), SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 1, 0),
            SIMD3<Double>(0, 1, 1), SIMD3<Double>(1, 0, 1), SIMD3<Double>(1, 1, 1),
        ]
        var picture: EmissivePicture = EmissivePicture(width: gridSize, height: gridSize)
        for y in 0..<gridSize {
            let level: Double = Double(y + 1) / 64
            let stored: Double = (level * 255).rounded() / 255
            for x in 0..<gridSize {
                let hue: SIMD3<Double> = hues[min(x / 9, 6)]
                picture[x, y] = SIMD4<Double>(hue.x * stored, hue.y * stored, hue.z * stored, 1)
            }
        }
        return picture
    }

    /// The settings of the grid: threshold 0.55, knee 0.2, quality 0.
    private static func gridRun(_ key: GlowKey) -> EmissiveRun {
        EmissiveRun(threshold: 0.55, knee: 0.2, quality: 0, key: key)
    }

    // MARK: - Runs

    /// The graph of one emissive pass "E" with `params`.
    private static func graph(_ params: [String: [Double]]) -> EffectGraphDescription {
        EffectHarness.graph([
            EffectPassDescription(id: "E", type: "emissive", inputs: ["input": "scene"], output: "e", params: params),
        ], output: "e")
    }

    /// Uploads `picture` and runs one emissive pass with `params` over it for `frames` frames; `peakFragment` goes to
    /// the internal test switch of the renderer.
    private static func render(_ picture: EmissivePicture, params: [String: [Double]], frames: Int = 1,
                               peakFragment: String? = nil) throws -> PeakRun {
        var run: PeakRun = PeakRun()
        var finished: Bool = false
        let host: RenderHost = try EffectHarness.run { (context: RenderContext) in
            let scene: RenderTarget = try context.resources.makeRenderTarget(width: picture.width,
                                                                             height: picture.height,
                                                                             label: "peak input")
            #expect(scene.upload(rgba: picture.bytes))
            let start: Int = context.resources.compileCount
            let renderer: EffectRenderer = try EffectRenderer(graph: graph(params), registry: context.resources)
            renderer.emissivePeakFragment = peakFragment
            for _ in 0..<frames {
                let output: RenderTarget = try renderer.render(scene: scene, time: 0, delta: 1.0 / 60)
                run.frames.append(output.readPixels())
                run.failed.append(renderer.failedPasses)
                run.compiled.append(context.resources.compileCount - start)
            }
            run.blurFormat = (renderer.runners["E"] as? EmissivePass)?.lastBlurFormat
            run.warnings = context.resources.stats.warnings
            renderer.invalidate()
            context.resources.release(scene)
            finished = true
        }
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
        try #require(finished && run.frames.count == frames)
        return run
    }

    /// The largest difference of two byte pictures in 1/255; 255 for different sizes.
    private static func worst(_ a: [UInt8], _ b: [UInt8]) -> Int {
        guard a.count == b.count, !a.isEmpty else { return 255 }
        var worst: Int = 0
        for i in 0..<a.count { worst = max(worst, abs(Int(a[i]) - Int(b[i]))) }
        return worst
    }

    // MARK: - Tests

    @Test func peakTextDiffersInOneLine() {
        let old: [Substring] = EffectShaders.emissivePrefilter.split(separator: "\n", omittingEmptySubsequences: false)
        let new: [Substring] = EffectShaders.emissivePrefilterPeak.split(separator: "\n",
                                                                         omittingEmptySubsequences: false)
        #expect(old.count == new.count)
        var changed: [Int] = []
        for i in 0..<min(old.count, new.count) where old[i] != new[i] { changed.append(i) }
        #expect(changed.count == 1, "lines \(changed)")
        if let line: Int = changed.first {
            #expect(old[line] == "    float l = dot(s, vec3(0.2126, 0.7152, 0.0722));")
            #expect(new[line] == "    float l = max(s.r, max(s.g, s.b));")
        }
        // It joins none of the lists that older tests count.
        #expect(EffectShaders.emissiveFragments.count == 3)
        #expect(!EffectShaders.emissiveFragments.values.contains(EffectShaders.emissivePrefilterPeak))
        #expect(!EffectShaders.fragments.values.contains(EffectShaders.emissivePrefilterPeak))
    }

    @Test func noKeyEqualsKeyZero() throws {
        let picture: EmissivePicture = Self.hueGrid()
        let plain: [String: [Double]] = Self.gridRun(.luminance).params
        #expect(plain.count == 7 && plain["key"] == nil, "the helper sends what it sent before")
        var zero: [String: [Double]] = plain
        zero["key"] = [0]
        let without: PeakRun = try Self.render(picture, params: plain, frames: 2)
        let with: PeakRun = try Self.render(picture, params: zero, frames: 2)
        #expect(without.failed == [[], []])
        #expect(with.failed == [[], []])
        #expect(without.frames == with.frames, "byte for byte")
        #expect(without.compiled == [3, 3])
        #expect(with.compiled == [3, 3], "key 0 builds no fourth program")
        #expect(Self.worst(without.frames[0], picture.bytes) > 10, "the pass glows")
        // The other key gives another picture, so equal frames are no accident.
        let peak: PeakRun = try Self.render(picture, params: Self.gridRun(.peak).params)
        #expect(Self.worst(without.frames[0], peak.frames[0]) > 10)
    }

    @Test func peakProgramIsBuiltOnFirstUse() throws {
        let picture: EmissivePicture = Self.hueGrid()
        var counts: [Int] = []
        var afterInit: Int = -1
        var failed: Set<String> = []
        let host: RenderHost = try EffectHarness.run { (context: RenderContext) in
            let registry: ResourceRegistry = context.resources
            let scene: RenderTarget = try registry.makeRenderTarget(width: picture.width, height: picture.height,
                                                                    label: "peak input")
            #expect(scene.upload(rgba: picture.bytes))
            let start: Int = registry.compileCount
            _ = try EffectRenderer.makeRunner(type: "emissive", registry: registry)
            afterInit = registry.compileCount - start
            let luminance: EffectRenderer = try EffectRenderer(graph: Self.graph(Self.gridRun(.luminance).params),
                                                               registry: registry)
            _ = try luminance.render(scene: scene, time: 0, delta: 1.0 / 60)
            counts.append(registry.compileCount - start)
            // The three programs come from the cache; only the peak prefilter is new, and only once.
            let peak: EffectRenderer = try EffectRenderer(graph: Self.graph(Self.gridRun(.peak).params),
                                                          registry: registry)
            for _ in 0..<2 {
                _ = try peak.render(scene: scene, time: 0, delta: 1.0 / 60)
                counts.append(registry.compileCount - start)
            }
            failed = luminance.failedPasses.union(peak.failedPasses)
            luminance.invalidate()
            peak.invalidate()
            registry.release(scene)
        }
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
        #expect(afterInit == 3, "init builds three programs")
        #expect(counts == [3, 4, 4])
        #expect(failed == [])
    }

    @Test func peakPictureMatchesTheTwin() throws {
        let picture: EmissivePicture = Self.hueGrid()
        let run: EmissiveRun = Self.gridRun(.peak)
        #expect(run.params.count == 8 && run.params["key"] == [1])
        let drawn: PeakRun = try Self.render(picture, params: run.params)
        #expect(drawn.failed == [[]])
        // The format is named, not assumed: without half floats the reference stores 8 bits as the pass does.
        let half: Bool = drawn.blurFormat == .rgba16f
        let twin: [Double] = run.reference(picture, half: half)
        let bytes: [UInt8] = drawn.frames[0]
        try #require(bytes.count == twin.count)
        var worst: Double = 0
        var place: Int = 0
        for i in 0..<bytes.count {
            let difference: Double = abs(Double(bytes[i]) - twin[i])
            if difference > worst {
                worst = difference
                place = i / 4
            }
        }
        print("PROBE round4-parity glow-peak \(worst)")
        #expect(worst <= Self.tolerance,
                "cell (\(place % Self.gridSize), \(place / Self.gridSize)), half float \(half): \(worst)")
        // The luminance twin is far away on the same grid: a pass that ignored the key would fail here.
        let other: [Double] = Self.gridRun(.luminance).reference(picture, half: half)
        var apart: Double = 0
        for i in 0..<bytes.count { apart = max(apart, abs(Double(bytes[i]) - other[i])) }
        #expect(apart > 20, "\(apart)")
    }

    @Test func brokenPeakTextPassesTheInputThrough() throws {
        let picture: EmissivePicture = Self.hueGrid()
        let broken: String = "#error peak prefilter broken on purpose\n"
        let run: PeakRun = try Self.render(picture, params: Self.gridRun(.peak).params, frames: 3,
                                           peakFragment: broken)
        #expect(run.failed == [["E"], ["E"], ["E"]])
        for frame in 0..<3 {
            #expect(Self.worst(run.frames[frame], picture.bytes) <= 1, "frame \(frame) shows the input")
        }
        // It is not tried again: the counts stand still, and the failure is reported once.
        #expect(run.compiled[1] == run.compiled[0])
        #expect(run.compiled[2] == run.compiled[0])
        var reports: Int = 0
        for warning in run.warnings where warning.contains("effect pass E failed") { reports += 1 }
        #expect(reports == 1, "\(run.warnings)")
        // The luminance key never compiles that text.
        let luminance: PeakRun = try Self.render(picture, params: Self.gridRun(.luminance).params,
                                                 peakFragment: broken)
        #expect(luminance.failed == [[]])
        #expect(Self.worst(luminance.frames[0], picture.bytes) > 10)
    }

    @Test func peakProgramReturnsAfterAContextRebuild() throws {
        // Red to blue: only the peak key sees light above the threshold at both ends.
        let scene: EffectScene = EffectScene(content: GradientQuadScene(),
                                             graph: Self.graph(Self.gridRun(.peak).params))
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: 32, height: 16)
        host.view.layoutIfNeeded()
        #expect(host.renderOneFrame(present: false))
        let before: [UInt8] = host.readPixels()
        #expect(scene.lastError == nil)
        #expect(scene.renderer?.failedPasses == [])
        let compiled: Int = host.resources.compileCount
        host.recreateContext()
        #expect(host.renderOneFrame(present: false))
        let after: [UInt8] = host.readPixels()
        #expect(scene.lastError == nil)
        #expect(scene.renderer?.failedPasses == [])
        #expect(host.resources.compileCount > compiled, "the programs were built anew")
        #expect(Self.worst(before, after) <= 1)
        // The glow is there: with the luminance key the same content gives another picture.
        scene.graph = Self.graph(Self.gridRun(.luminance).params)
        #expect(host.renderOneFrame(present: false))
        #expect(Self.worst(after, host.readPixels()) > 10)
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }
}
#endif
