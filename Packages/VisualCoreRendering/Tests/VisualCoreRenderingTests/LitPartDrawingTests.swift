// LitPartDrawingTests — feature R03-G03-05 T-R03G0305-007 (agent C) (research D3; data-model §LitPart;
// contracts/look.md §Shared VisualCore API). iOS simulator tests of the shared lit part table, off screen through
// `RenderHost.renderOffscreen` at 64 × 64: two program classes with a solid-colour fragment each (class 0 red, class 1
// green; the vertex stage passes clip-space positions through, so no camera is involved). A near red quad over a far
// green quad shows red at the centre in either class order (depth test LESS) and green where only the far quad lies;
// one changed mesh rebuilds exactly one renderer, a changed class rebuilds that part with the other program; a
// vanished key is retired; 17 superseded renderers release everything on the next sync; `programBuilds` counts one
// per class between releases; the seam throws the `PartMeshInjectedFailure` text and leaves the built renderer
// releasable; `release()` brings the registry's live objects back to the start; a context generation change forgets
// without a stale GL release; the uniforms closure runs once per drawn part with its key and class, classes in the
// given order and parts in part order. Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

/// A scene that draws one `LitPartDrawing<String>` with a fixed class order; a thrown draw is recorded and releases
/// everything, as the adopting drawings do (fail closed is the caller's).
@MainActor
private final class LitTableScene: RenderScene {
    nonisolated static let vertex: String = """
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    void main() {
        gl_Position = vec4(a_position, 1.0);
    }
    """
    nonisolated static let redFragment: String = """
    precision mediump float;
    out vec4 color;
    void main() { color = vec4(1.0, 0.0, 0.0, 1.0); }
    """
    nonisolated static let greenFragment: String = """
    precision mediump float;
    out vec4 color;
    void main() { color = vec4(0.0, 1.0, 0.0, 1.0); }
    """

    /// Class 0 draws red, every other class green.
    nonisolated static func program(_ partClass: Int) -> LitProgramSource {
        LitProgramSource(vertex: vertex, fragment: partClass == 0 ? redFragment : greenFragment,
                         vertexName: "lit-test-vertex", fragmentName: "lit-test-fragment-\(partClass)")
    }

    let drawing: LitPartDrawing<String> = LitPartDrawing<String>(label: "lit-part-test",
                                                                 programs: LitTableScene.program)
    /// The class order of every draw.
    var order: [Int] = [0, 1]
    /// When false, `render` draws nothing (the baseline frame).
    var drawEnabled: Bool = true
    /// When false, `teardown` keeps the GPU objects (to leave them to a context loss).
    var releaseOnTeardown: Bool = true
    /// The (key, class) of every uniforms call since the last reset.
    var uniformCalls: [String] = []
    /// The description of the last thrown draw, or nil.
    var failure: String?
    /// The renderers held when the last draw threw.
    var heldAtFailure: Int = -1

    func setup(_ context: RenderContext) throws {
        drawing.markNeedsSync()
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        guard drawEnabled else { return }
        do {
            try drawing.draw(context: context, order: order) { (key: String, partClass: Int, _: ShaderProgram) in
                self.uniformCalls.append("\(key):\(partClass)")
            }
        } catch {
            failure = "\(error)"
            heldAtFailure = drawing.gpuParts
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) {
        if releaseOnTeardown { drawing.release() }
    }
}

@Suite(.serialized) @MainActor struct LitPartDrawingTests {
    static let size: Int = 64

    /// A square of half side `half` centred at (`x`, 0) at clip depth `z` (−1 near … 1 far).
    static func quad(half: Double, x: Double = 0, z: Double) -> Mesh {
        var mesh: Mesh = Mesh.plane()
        var moved: [Vec3] = []
        for p in mesh.positions {
            moved.append(Vec3(p.x * 2 * half + x, p.y * 2 * half, z))
        }
        mesh.positions = moved
        return mesh
    }

    /// The near red quad (class 0) over the centre and the far green quad (class 1) almost filling the view.
    static func twoParts(nearX: Double = 0, nearClass: Int = 0) -> [LitPart<String>] {
        let parts: [LitPart<String>] = [
            LitPart(key: "near", mesh: quad(half: 0.4, x: nearX, z: -0.5), programClass: nearClass),
            LitPart(key: "far", mesh: quad(half: 0.9, z: 0.5), programClass: 1)
        ]
        return parts
    }

    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    static func centre(_ image: StillImage) -> SIMD4<UInt8> {
        image.pixel(x: image.width / 2, y: image.height / 2)
    }

    static func isRed(_ p: SIMD4<UInt8>) -> Bool { p.x > 200 && p.y < 50 && p.z < 50 }
    static func isGreen(_ p: SIMD4<UInt8>) -> Bool { p.y > 200 && p.x < 50 && p.z < 50 }
    static func isBlue(_ p: SIMD4<UInt8>) -> Bool { p.z > 200 && p.x < 50 && p.y < 50 }

    private static func finish(_ host: RenderHost, _ scene: LitTableScene, leakedBefore: Int = 0) {
        scene.releaseOnTeardown = true
        host.destroy()
        #expect(scene.drawing.gpuParts == 0, "teardown released the parts")
        #expect(host.resources.stats.leaked == leakedBefore, "leaked GPU objects")
    }

    @Test func depthOrderAndClearColour() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawing.update(Self.twoParts())
        scene.drawing.clearColor = Vec4(0, 0, 1, 1)
        let host: RenderHost = try RenderHost(scene: scene)
        #expect(scene.drawing.gpuParts == 0, "nothing is built before the first draw")
        let orders: [[Int]] = [[0, 1], [1, 0]]
        for order in orders {
            scene.order = order
            let image: StillImage = try Self.still(host)
            #expect(Self.isRed(Self.centre(image)), "near hides far with order \(order): \(Self.centre(image))")
            let farOnly: SIMD4<UInt8> = image.pixel(x: 4, y: 4)
            #expect(Self.isGreen(farOnly), "only the far quad at the corner: \(farOnly)")
            let clear: SIMD4<UInt8> = image.pixel(x: 0, y: 0)
            #expect(Self.isBlue(clear), "the clear colour outside both quads: \(clear)")
        }
        #expect(scene.drawing.partBuilds == 2, "a new order rebuilds nothing")
        scene.order = [1]
        let farClassOnly: StillImage = try Self.still(host)
        #expect(Self.isGreen(Self.centre(farClassOnly)), "a class absent from the order is not drawn")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    @Test func changedMeshOrClassRebuildsOnlyThatPart() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2)
        #expect(scene.drawing.partBuilds == 2)
        #expect(scene.drawing.programBuilds == 2, "one program per class")
        let near: ShaderMeshRenderer? = scene.drawing.renderer(for: "near")
        let far: ShaderMeshRenderer? = scene.drawing.renderer(for: "far")
        #expect(near != nil && far != nil)

        scene.drawing.update(Self.twoParts(nearX: 0.05))
        _ = try Self.still(host)
        #expect(scene.drawing.partBuilds == 3, "only the moved quad is rebuilt")
        #expect(scene.drawing.renderer(for: "far") === far, "the far renderer is kept")
        #expect(scene.drawing.renderer(for: "near") !== near, "the near renderer is new")
        #expect(scene.drawing.retiredCount == 1)

        scene.drawing.update(Self.twoParts(nearX: 0.05))
        _ = try Self.still(host)
        #expect(scene.drawing.partBuilds == 3, "equal parts rebuild nothing")

        let farKept: ShaderMeshRenderer? = scene.drawing.renderer(for: "far")
        scene.drawing.update(Self.twoParts(nearX: 0.05, nearClass: 1))
        let recoloured: StillImage = try Self.still(host)
        #expect(scene.drawing.partBuilds == 4, "a changed class rebuilds that part")
        #expect(scene.drawing.programClass(for: "near") == 1)
        #expect(scene.drawing.renderer(for: "far") === farKept)
        #expect(scene.drawing.programBuilds == 2, "a known class compiles nothing new")
        #expect(Self.isGreen(Self.centre(recoloured)), "the near quad now draws class 1: \(Self.centre(recoloured))")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    @Test func vanishedKeyIsRetired() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        let farOnly: [LitPart<String>] = [LitPart(key: "far", mesh: Self.quad(half: 0.9, z: 0.5), programClass: 1)]
        scene.drawing.update(farOnly)
        let image: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 1, "the vanished quad is dropped")
        #expect(scene.drawing.renderer(for: "near") == nil)
        #expect(scene.drawing.programClass(for: "near") == nil)
        #expect(scene.drawing.retiredCount == 1)
        #expect(scene.drawing.partBuilds == 2)
        #expect(Self.isGreen(Self.centre(image)))
        Self.finish(host, scene)
    }

    @Test func retiredLimitReleasesEverything() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        let limit: Int = LitPartDrawing<String>.retiredLimit
        #expect(limit == 16)
        for step in 1...(limit + 1) {
            scene.drawing.update(Self.twoParts(nearX: 0.01 * Double(step)))
            _ = try Self.still(host)
        }
        #expect(scene.drawing.retiredCount == limit + 1)
        #expect(scene.drawing.partBuilds == 2 + limit + 1)
        #expect(scene.drawing.programBuilds == 2, "superseded renderers share the cached programs")
        let rebuilt: StillImage = try Self.still(host)
        #expect(scene.drawing.retiredCount == 0, "more than the limit released everything")
        #expect(scene.drawing.gpuParts == 2)
        #expect(scene.drawing.partBuilds == 2 + limit + 1 + 2, "every part is rebuilt")
        #expect(scene.drawing.programBuilds == 4, "each class is requested again after the release")
        #expect(Self.isRed(Self.centre(rebuilt)))
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    @Test func programBuildsCountOnePerClassBetweenReleases() throws {
        let scene: LitTableScene = LitTableScene()
        let redOnly: [LitPart<String>] = [
            LitPart(key: "a", mesh: Self.quad(half: 0.3, x: -0.4, z: 0), programClass: 0),
            LitPart(key: "b", mesh: Self.quad(half: 0.3, x: 0.4, z: 0), programClass: 0)
        ]
        scene.drawing.update(redOnly)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        #expect(scene.drawing.partBuilds == 2)
        #expect(scene.drawing.programBuilds == 1, "two parts of one class request one program")
        scene.drawing.update(Self.twoParts())
        _ = try Self.still(host)
        #expect(scene.drawing.programBuilds == 2, "the second class adds one")
        scene.drawing.release()
        #expect(scene.drawing.programBuilds == 2, "release does not reset the counter")
        _ = try Self.still(host)
        #expect(scene.drawing.programBuilds == 4, "after a release each class counts again")
        Self.finish(host, scene)
    }

    @Test func failureSeamThrowsAndReleaseLeavesNothing() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawEnabled = false
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        let baseline: Int = host.resources.stats.liveTotal
        scene.drawEnabled = true
        scene.drawing.update(Self.twoParts())
        scene.drawing.failAfterBuildsForTesting = 1
        _ = try Self.still(host)
        #expect(scene.failure == "renderer build 2 refused by the test seam", "\(scene.failure ?? "nil")")
        #expect(scene.heldAtFailure == 1, "the thrown build leaves the built renderer held")
        #expect(scene.drawing.gpuParts == 0, "release leaves nothing")
        #expect(scene.drawing.partBuilds == 1)
        #expect(host.resources.stats.liveTotal == baseline, "no GPU object survives the release")

        scene.failure = nil
        scene.drawing.failAfterBuildsForTesting = nil
        let retried: StillImage = try Self.still(host)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        #expect(scene.drawing.gpuParts == 2)
        #expect(Self.isRed(Self.centre(retried)))
        Self.finish(host, scene)
    }

    @Test func releaseReturnsTheRegistryToItsStart() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawEnabled = false
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        let baseline: Int = host.resources.stats.liveTotal
        scene.drawEnabled = true
        scene.drawing.update(Self.twoParts())
        let first: StillImage = try Self.still(host)
        scene.drawing.update(Self.twoParts(nearX: 0.05))
        _ = try Self.still(host)
        #expect(scene.drawing.retiredCount == 1)
        #expect(host.resources.stats.liveTotal > baseline, "renderers, programs and the target are live")
        scene.drawing.release()
        #expect(scene.drawing.gpuParts == 0)
        #expect(scene.drawing.retiredCount == 0)
        #expect(scene.drawing.needsSync)
        #expect(host.resources.stats.liveTotal == baseline, "release leaves 0 GPU objects of the drawing")
        scene.drawing.release()
        #expect(host.resources.stats.liveTotal == baseline, "release is idempotent")

        scene.drawing.update(Self.twoParts())
        let rebuilt: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2)
        #expect(rebuilt == first, "the rebuilt frame equals the first")
        Self.finish(host, scene)
    }

    @Test func generationChangeForgetsWithoutGLCalls() throws {
        let scene: LitTableScene = LitTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        let first: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2)
        scene.releaseOnTeardown = false
        host.recreateContext()
        #expect(scene.drawing.gpuParts == 2, "the old objects are held until the next sync")
        let stale: Int = host.resources.stats.staleRejected
        let leaked: Int = host.resources.stats.leaked
        let onNew: StillImage = try Self.still(host)
        #expect(host.resources.stats.staleRejected == stale, "forgetting releases nothing stale")
        #expect(scene.drawing.gpuParts == 2, "the new generation rebuilds")
        #expect(scene.drawing.partBuilds == 4)
        #expect(scene.drawing.programBuilds == 4)
        #expect(scene.drawing.retiredCount == 0)
        #expect(onNew == first, "the frame on the new context equals the first")

        host.recreateContext()
        let staleAgain: Int = host.resources.stats.staleRejected
        let leakedAgain: Int = host.resources.stats.leaked
        #expect(leakedAgain >= leaked)
        scene.drawing.release()
        #expect(scene.drawing.gpuParts == 0, "a release after a context loss only forgets")
        #expect(host.resources.stats.staleRejected == staleAgain, "no GL release of an ended generation")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene, leakedBefore: leakedAgain)
    }

    @Test func uniformsRunOncePerDrawnPartInClassAndPartOrder() throws {
        let scene: LitTableScene = LitTableScene()
        let parts: [LitPart<String>] = [
            LitPart(key: "farB", mesh: Self.quad(half: 0.2, x: -0.6, z: 0.4), programClass: 1),
            LitPart(key: "near", mesh: Self.quad(half: 0.4, z: -0.5), programClass: 0),
            LitPart(key: "far", mesh: Self.quad(half: 0.9, z: 0.5), programClass: 1)
        ]
        scene.drawing.update(parts)
        scene.order = [1, 0]
        let host: RenderHost = try RenderHost(scene: scene)
        let frames: Int = 3
        for _ in 0..<frames {
            scene.uniformCalls = []
            _ = try Self.still(host)
            #expect(scene.uniformCalls == ["farB:1", "far:1", "near:0"], "\(scene.uniformCalls)")
        }
        scene.order = [0]
        scene.uniformCalls = []
        _ = try Self.still(host)
        #expect(scene.uniformCalls == ["near:0"], "only the ordered class is drawn: \(scene.uniformCalls)")
        #expect(scene.drawing.partBuilds == 3)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }
}
#endif
