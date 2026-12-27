// LitPartReuseTests — feature R04-F05 T-R04F05-027 (agent D) (FR-R04F05-013; SC-R04F05-009; ruling R-reuse; contract
// specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §Renderer reuse; research D16). iOS simulator
// tests of the spare renderers of `LitPartDrawing`, off screen at 64 × 64: flat quads, class 0 red, 1 green, 2 blue.
//   - 100 selection changes between two parts build nothing after the first of each class, and each class of a part
//     keeps its renderer object; every picture equals the one of a fresh drawing;
//   - a part that cycles three classes, and 20 parts that change class together (as the marks do), never retire;
//   - a changed mesh and a vanished key retire the spares with the renderer, and the way back is a build again;
//   - a refused build changes nothing that is held, and a spare passes both seams;
//   - a lost context forgets the spares without a stale release, and `release()` and a teardown leave nothing.
// Explicit types, plain loops, no clock.
#if os(iOS)
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

/// Draws one `LitPartDrawing<String>` of flat clip-space quads; a thrown draw is recorded and nothing is released, so
/// a test can look at what is held after a refusal.
@MainActor
private final class ReuseScene: RenderScene {
    static let vertex: String = """
    layout(location = 0) in vec3 a_position;
    void main() { gl_Position = vec4(a_position, 1.0); }
    """

    /// Red, green or blue for class 0, 1 or 2.
    static func program(_ partClass: Int) -> LitProgramSource {
        let tones: [String] = ["1.0, 0.0, 0.0", "0.0, 1.0, 0.0", "0.0, 0.0, 1.0"]
        let fragment: String = "precision mediump float;\nout vec4 color;\n"
            + "void main() { color = vec4(\(tones[partClass]), 1.0); }\n"
        return LitProgramSource(vertex: vertex, fragment: fragment, vertexName: "reuse.vert",
                                fragmentName: "reuse-\(partClass).frag")
    }

    let drawing: LitPartDrawing<String> = LitPartDrawing<String>(label: "reuse-test",
                                                                 programs: { ReuseScene.program($0) })
    /// When false, `render` makes no call of the drawing (the baseline frame).
    var drawEnabled: Bool = true
    /// When false, `teardown` keeps the GPU objects, to leave them to a context loss.
    var releaseOnTeardown: Bool = true
    /// The description of the last thrown draw, or nil.
    var failure: String?

    func setup(_ context: RenderContext) throws { drawing.markNeedsSync() }
    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        guard drawEnabled else { return }
        do {
            try drawing.draw(context: context, order: [0, 1, 2]) { (_: String, _: Int, _: ShaderProgram) in }
        } catch {
            failure = "\(error)"
        }
    }

    func teardown(_ context: RenderContext) {
        if releaseOnTeardown { drawing.release() }
    }
}

@Suite("LitPartReuseTests", .serialized) @MainActor
struct LitPartReuseTests {
    /// The picture's edge in pixels.
    static let size: Int = 64

    // MARK: - Helpers

    /// A square of half side `half` centred at (`x`, `y`) in clip space.
    static func quad(half: Double, x: Double, y: Double = 0) -> Mesh {
        var mesh: Mesh = Mesh.plane()
        var moved: [Vec3] = []
        for p in mesh.positions { moved.append(Vec3(p.x * 2 * half + x, p.y * 2 * half + y, 0)) }
        mesh.positions = moved
        return mesh
    }

    /// Part `a` on the left with half side `half` and part `b` on the right, in the given classes.
    static func pair(_ first: Int, _ second: Int, half: Double = 0.3) -> [LitPart<String>] {
        [LitPart<String>(key: "a", mesh: quad(half: half, x: -0.5), programClass: first),
         LitPart<String>(key: "b", mesh: quad(half: 0.3, x: 0.5), programClass: second)]
    }

    /// The classes of `pair` in selection `step`: `a` and `b` in turn have class 1.
    static func selection(_ step: Int) -> [LitPart<String>] {
        step % 2 == 0 ? pair(1, 0) : pair(0, 1)
    }

    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// Shows `parts`, draws one frame and expects no refusal.
    @discardableResult
    private static func show(_ parts: [LitPart<String>], _ scene: ReuseScene, _ host: RenderHost) throws -> StillImage {
        scene.drawing.update(parts)
        let image: StillImage = try still(host)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        return image
    }

    /// The picture a new drawing makes of `parts`.
    static func fresh(_ parts: [LitPart<String>]) throws -> StillImage {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try show(parts, scene, host)
        finish(host, scene)
        return image
    }

    /// The pixel in the middle of part `a`.
    static func left(_ image: StillImage) -> SIMD4<UInt8> { image.pixel(x: size / 4, y: size / 2) }

    /// Destroys the host and expects that nothing of the drawing is left.
    private static func finish(_ host: RenderHost, _ scene: ReuseScene, leakedBefore: Int = 0) {
        scene.releaseOnTeardown = true
        host.destroy()
        #expect(scene.drawing.gpuParts == 0, "teardown released the parts")
        #expect(host.resources.stats.leaked == leakedBefore, "leaked GPU objects")
    }

    // MARK: - Tests

    @Test func hundredSelectionsBuildNothing() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        try Self.show(Self.pair(0, 0), scene, host)
        #expect(scene.drawing.partBuilds == 2)
        #expect(scene.drawing.programBuilds == 1)
        var known: [String: ShaderMeshRenderer] = [:]
        known["a0"] = scene.drawing.renderer(for: "a")
        known["b0"] = scene.drawing.renderer(for: "b")
        var compilesAfterFirst: Int = -1
        var changed: Int = 0
        for step in 0..<100 {
            let parts: [LitPart<String>] = Self.selection(step)
            try Self.show(parts, scene, host)
            if step == 0 { compilesAfterFirst = host.resources.compileCount }
            for part in parts {
                let name: String = "\(part.key)\(part.programClass)"
                let drawn: ShaderMeshRenderer = try #require(scene.drawing.renderer(for: part.key), "\(name)")
                #expect(scene.drawing.programClass(for: part.key) == part.programClass, "step \(step): \(name)")
                if let before = known[name] {
                    if before !== drawn { changed += 1 }
                } else {
                    #expect(step < 2, "step \(step): \(name) is new")
                    known[name] = drawn
                }
            }
            #expect(scene.drawing.retiredCount == 0, "step \(step)")
        }
        #expect(known.count == 4)
        #expect(changed == 0, "each class of a part keeps its renderer")
        #expect(scene.drawing.partBuilds == 4, "one build per part and class")
        #expect(scene.drawing.programBuilds == 2, "one program per class")
        #expect(scene.drawing.gpuParts == 2, "spares are not counted")
        #expect(host.resources.compileCount == compilesAfterFirst, "no program after the first selection")
        Self.finish(host, scene)
    }

    @Test func everySelectionEqualsAFreshDrawing() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let plain: StillImage = try Self.show(Self.pair(0, 0), scene, host)
        for step in 0..<4 {
            let parts: [LitPart<String>] = Self.selection(step)
            let image: StillImage = try Self.show(parts, scene, host)
            #expect(image == (try Self.fresh(parts)), "selection \(step)")
            #expect(image != plain, "selection \(step) shows")
        }
        let cleared: StillImage = try Self.show(Self.pair(0, 0), scene, host)
        #expect(cleared == plain, "the cleared selection is the first picture")
        #expect(cleared == (try Self.fresh(Self.pair(0, 0))))
        #expect(scene.drawing.partBuilds == 4, "the pictures came from spares")
        Self.finish(host, scene)
    }

    @Test func threeClassesCycleWithoutARelease() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let single: Mesh = Self.quad(half: 0.1, x: 0, y: 0.8)
        for frame in 0..<30 {
            let image: StillImage = try Self.show(
                [LitPart<String>(key: "one", mesh: single, programClass: frame % 3)], scene, host)
            let pixel: SIMD4<UInt8> = image.pixel(x: Self.size / 2, y: Self.size / 10)
            for channel in 0..<3 {
                #expect(pixel[channel] == (channel == frame % 3 ? 255 : 0), "frame \(frame): \(pixel)")
            }
        }
        #expect(scene.drawing.partBuilds == 3)
        #expect(scene.drawing.programBuilds == 3)
        #expect(scene.drawing.retiredCount == 0)

        // 20 parts change together, as the marks do; the single part stays in its last class.
        func marked(_ partClass: Int) -> [LitPart<String>] {
            var parts: [LitPart<String>] = [LitPart<String>(key: "one", mesh: single, programClass: 2)]
            for index in 0..<20 {
                let x: Double = -0.8 + 0.4 * Double(index % 5)
                let y: Double = -0.8 + 0.4 * Double(index / 5)
                parts.append(LitPart<String>(key: "m\(index)", mesh: Self.quad(half: 0.1, x: x, y: y),
                                             programClass: partClass))
            }
            return parts
        }
        let plain: StillImage = try Self.show(marked(0), scene, host)
        var builds: Int = scene.drawing.partBuilds
        #expect(builds == 23, "the 20 parts are built once")
        for round in 0..<5 {
            let on: StillImage = try Self.show(marked(1), scene, host)
            #expect(scene.drawing.partBuilds - builds == (round == 0 ? 20 : 0), "round \(round): the marks on")
            #expect(scene.drawing.retiredCount == 0, "round \(round): the marks on")
            #expect(on != plain, "round \(round): the marks show")
            builds = scene.drawing.partBuilds
            let off: StillImage = try Self.show(marked(0), scene, host)
            #expect(scene.drawing.partBuilds == builds, "round \(round): the marks off")
            #expect(scene.drawing.retiredCount == 0, "round \(round): the marks off")
            #expect(off == plain, "round \(round): the first picture again")
        }
        #expect(scene.drawing.programBuilds == 3, "no program is requested again")
        #expect(scene.drawing.gpuParts == 21)
        Self.finish(host, scene)
    }

    @Test func changedMeshRetiresTheSpares() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        try Self.show(Self.pair(0, 0), scene, host)
        try Self.show(Self.pair(1, 0), scene, host)
        #expect(scene.drawing.partBuilds == 3)
        #expect(scene.drawing.retiredCount == 0)

        let grown: StillImage = try Self.show(Self.pair(1, 0, half: 0.35), scene, host)
        #expect(scene.drawing.partBuilds == 4, "one build for the new mesh")
        #expect(scene.drawing.retiredCount == 2, "the renderer and its spare are retired")
        #expect(grown == (try Self.fresh(Self.pair(1, 0, half: 0.35))))

        let earlier: StillImage = try Self.show(Self.pair(0, 0, half: 0.35), scene, host)
        #expect(scene.drawing.partBuilds == 5, "the earlier class is a build with the new mesh")
        #expect(scene.drawing.retiredCount == 2)
        #expect(earlier == (try Self.fresh(Self.pair(0, 0, half: 0.35))), "not the old mesh")

        // Mesh and class change together: the class 1 spare holds the old mesh and must not be drawn.
        let both: StillImage = try Self.show(Self.pair(1, 0, half: 0.4), scene, host)
        #expect(scene.drawing.partBuilds == 6)
        #expect(scene.drawing.retiredCount == 4)
        #expect(both == (try Self.fresh(Self.pair(1, 0, half: 0.4))))
        try Self.show(Self.pair(0, 0, half: 0.4), scene, host)
        #expect(scene.drawing.partBuilds == 7, "nothing was kept")
        #expect(scene.drawing.retiredCount == 4)
        #expect(scene.drawing.programBuilds == 2)
        Self.finish(host, scene)
    }

    @Test func vanishedKeyRetiresItsSpares() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        try Self.show(Self.pair(0, 0), scene, host)
        try Self.show(Self.pair(1, 0), scene, host)
        let other: ShaderMeshRenderer? = scene.drawing.renderer(for: "b")
        try Self.show([Self.pair(1, 0)[1]], scene, host)
        #expect(scene.drawing.retiredCount == 2, "the renderer and its spare are retired")
        #expect(scene.drawing.gpuParts == 1)
        #expect(scene.drawing.renderer(for: "a") == nil)
        #expect(scene.drawing.programClass(for: "a") == nil)
        #expect(scene.drawing.renderer(for: "b") === other, "the other part is kept")
        #expect(scene.drawing.partBuilds == 3)

        try Self.show(Self.pair(1, 0), scene, host)
        #expect(scene.drawing.partBuilds == 4, "the returned key is built anew")
        let back: StillImage = try Self.show(Self.pair(0, 0), scene, host)
        #expect(scene.drawing.partBuilds == 5, "its spare is gone too")
        #expect(scene.drawing.retiredCount == 2)
        #expect(back == (try Self.fresh(Self.pair(0, 0))))
        Self.finish(host, scene)
    }

    @Test func refusedBuildKeepsWhatIsHeld() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        let plain: StillImage = try Self.show(Self.pair(0, 0), scene, host)
        let first: ShaderMeshRenderer = try #require(scene.drawing.renderer(for: "a"))
        try Self.show(Self.pair(1, 0), scene, host)
        let second: ShaderMeshRenderer = try #require(scene.drawing.renderer(for: "a"))
        #expect(first !== second)
        let builds: Int = scene.drawing.partBuilds
        for seam in ["limit", "refusal"] {
            if seam == "limit" {
                scene.drawing.failAfterBuildsForTesting = builds
            } else {
                scene.drawing.failAfterBuildsForTesting = nil
                scene.drawing.refuseBuildsForTesting = "reuse test refuses"
            }
            let known: StillImage = try Self.show(Self.pair(0, 0), scene, host)
            #expect(known == plain, "\(seam): a known class returns and draws")
            #expect(scene.drawing.renderer(for: "a") === first, "\(seam)")

            scene.drawing.update(Self.pair(2, 0))
            _ = try Self.still(host)
            let want: String = seam == "limit" ? "renderer build \(builds + 1) refused by the test seam"
                                               : "reuse test refuses"
            #expect(scene.failure == want, "\(seam): \(scene.failure ?? "nil")")
            #expect(scene.drawing.renderer(for: "a") === first, "\(seam): the drawn renderer is held")
            #expect(scene.drawing.programClass(for: "a") == 0, "\(seam)")
            #expect(scene.drawing.gpuParts == 2 && scene.drawing.retiredCount == 0, "\(seam)")
            #expect(scene.drawing.needsSync, "\(seam): the change is still pending")
            scene.failure = nil

            // The spare is the same object too: the seam is still armed, and class 1 returns.
            try Self.show(Self.pair(1, 0), scene, host)
            #expect(scene.drawing.renderer(for: "a") === second, "\(seam): the spare is held")
            #expect(scene.drawing.partBuilds == builds, "\(seam): nothing was built")
        }
        scene.drawing.refuseBuildsForTesting = nil
        let blue: StillImage = try Self.show(Self.pair(2, 0), scene, host)
        #expect(Self.left(blue) == SIMD4<UInt8>(0, 0, 255, 255), "the new class is built when it may be")
        #expect(scene.drawing.partBuilds == builds + 1)
        #expect(scene.drawing.retiredCount == 0)
        Self.finish(host, scene)
    }

    @Test func contextLossForgetsTheSpares() throws {
        let scene: ReuseScene = ReuseScene()
        let host: RenderHost = try RenderHost(scene: scene)
        try Self.show(Self.pair(0, 0), scene, host)
        let selected: StillImage = try Self.show(Self.pair(1, 0), scene, host)
        #expect(scene.drawing.partBuilds == 3)
        scene.releaseOnTeardown = false
        host.recreateContext()
        let stale: Int = host.resources.stats.staleRejected
        let leaked: Int = host.resources.stats.leaked
        let again: StillImage = try Self.still(host)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        #expect(again == selected, "the same picture on the new context")
        #expect(scene.drawing.partBuilds == 5, "only what is drawn is built again")
        #expect(scene.drawing.programBuilds == 4)
        #expect(scene.drawing.retiredCount == 0)
        #expect(host.resources.stats.staleRejected == stale, "forgetting releases nothing stale")

        let cleared: StillImage = try Self.show(Self.pair(0, 0), scene, host)
        #expect(scene.drawing.partBuilds == 6, "the old spare is forgotten")
        #expect(cleared == (try Self.fresh(Self.pair(0, 0))))
        #expect(host.resources.stats.staleRejected == stale, "nothing of the ended context is used")

        // A release after a loss only forgets, the spare of class 1 included.
        host.recreateContext()
        let staleAgain: Int = host.resources.stats.staleRejected
        let leakedAgain: Int = host.resources.stats.leaked
        #expect(leakedAgain >= leaked)
        scene.drawing.release()
        #expect(host.resources.stats.staleRejected == staleAgain, "no GL release of an ended generation")
        #expect(scene.drawing.gpuParts == 0)
        Self.finish(host, scene, leakedBefore: leakedAgain)
    }

    @Test func releaseLeavesNothing() throws {
        let scene: ReuseScene = ReuseScene()
        scene.drawEnabled = false
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        let start: Int = host.resources.stats.liveTotal
        scene.drawEnabled = true
        for round in 0..<2 {
            // Three classes of one part, so two spares; then a retired pair of part `b`.
            var live: [Int] = []
            for partClass in 0..<3 {
                try Self.show(Self.pair(partClass, 0), scene, host)
                live.append(host.resources.stats.liveTotal)
            }
            #expect(live[0] < live[1] && live[1] < live[2], "round \(round): spares are live: \(live)")
            try Self.show(Self.pair(1, 1), scene, host)
            try Self.show([Self.pair(1, 1)[0]], scene, host)
            #expect(scene.drawing.retiredCount == 2, "round \(round)")
            scene.drawing.release()
            #expect(host.resources.stats.liveTotal == start, "round \(round): release leaves nothing")
            #expect(scene.drawing.gpuParts == 0 && scene.drawing.retiredCount == 0, "round \(round)")
            scene.drawing.release()
            #expect(host.resources.stats.liveTotal == start, "round \(round): release twice")
        }
        // After a release the spares are gone: each class is a build again.
        let builds: Int = scene.drawing.partBuilds
        try Self.show(Self.pair(0, 0), scene, host)
        try Self.show(Self.pair(1, 0), scene, host)
        #expect(scene.drawing.partBuilds == builds + 3)
        host.replaceScene(ProbeScene())
        #expect(scene.drawing.gpuParts == 0)
        #expect(host.resources.stats.liveTotal == start, "the teardown leaves nothing")
        Self.finish(host, scene)
    }
}
#endif
