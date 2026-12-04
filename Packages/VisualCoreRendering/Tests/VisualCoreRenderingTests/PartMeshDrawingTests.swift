// PartMeshDrawingTests — feature R03-G03-04 T-R03G0304-004 (agent B) (FR-R03G0304-011; SC-R03G0304-006; US5; plan
// §Context lifecycle; research D8 Shared lifts; contracts/scene.md §PartMeshDrawing). iOS simulator tests of the shared
// part table, off screen through `RenderHost.renderOffscreen` at 32 × 32: two small meshes (a cube at the origin, a
// low-poly sphere to its right) build 2 renderers and draw the red cube at the centre; an update of one mesh builds
// exactly 1 more and keeps the other renderer identical; a vanished key is dropped; more than `retiredLimit` retired
// renderers release everything on the next sync; `release()` gives 0 and the next draw rebuilds, also on a new context;
// the failure seam throws after the first build, leaves that build held, `release()` leaves 0 and a retry without the
// seam draws again. Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

/// A scene that draws one `PartMeshDrawing<String>` through a fixed orbit camera; a thrown draw is recorded and
/// releases everything, as the adopting drawings do.
@MainActor
private final class PartTableScene: RenderScene {
    let drawing: PartMeshDrawing<String> = PartMeshDrawing<String>()
    /// The description of the last thrown draw, or nil.
    var failure: String?
    /// The renderers held when the last draw threw.
    var heldAtFailure: Int = -1
    static let camera: OrbitCamera = OrbitCamera(distance: 4)

    func setup(_ context: RenderContext) throws {
        drawing.markNeedsSync()
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        let aspect: Double = Double(context.pixelWidth) / Double(max(context.pixelHeight, 1))
        do {
            try drawing.draw(colors: Self.color, view: Self.camera.view(),
                             projection: Self.camera.projection(aspect: aspect), fog: nil, context: context)
        } catch {
            failure = "\(error)"
            heldAtFailure = drawing.gpuParts
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) {
        drawing.release()
    }

    /// Red for the cube, green for everything else.
    nonisolated static func color(_ key: String) -> Vec4 {
        key == "cube" ? Vec4(1, 0, 0, 1) : Vec4(0, 1, 0, 1)
    }
}

@Suite(.serialized) @MainActor struct PartMeshDrawingTests {
    static let size: Int = 32

    static func cube() -> Mesh { Mesh.cube() }

    static func sphere(_ x: Double) -> Mesh {
        Mesh.uvSphere(segments: 8, rings: 4, radius: 0.4).translated(by: Vec3(x, 0, 0))
    }

    static func twoParts(sphereX: Double = 1.2) -> [(key: String, mesh: Mesh)] {
        let parts: [(key: String, mesh: Mesh)] = [(key: "cube", mesh: cube()), (key: "sphere", mesh: sphere(sphereX))]
        return parts
    }

    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// Whether the centre pixel is the lit red cube (red above 0.25 and above green).
    static func centreIsRed(_ image: StillImage) -> Bool {
        let p: SIMD4<UInt8> = image.pixel(x: image.width / 2, y: image.height / 2)
        return p.x > p.y && Double(p.x) / 255 > 0.25
    }

    private static func finish(_ host: RenderHost, _ scene: PartTableScene) {
        host.destroy()
        #expect(scene.drawing.gpuParts == 0, "teardown released the parts")
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }

    @Test func updateRebuildsOnlyTheChangedPart() throws {
        let scene: PartTableScene = PartTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        #expect(scene.drawing.gpuParts == 0, "nothing is built before the first draw")
        let first: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2)
        #expect(scene.drawing.partBuilds == 2)
        #expect(Self.centreIsRed(first), "the cube is drawn: \(first.pixel(x: Self.size / 2, y: Self.size / 2))")
        let cube: MeshRenderer? = scene.drawing.renderer(for: "cube")
        let sphere: MeshRenderer? = scene.drawing.renderer(for: "sphere")
        #expect(cube != nil && sphere != nil)

        scene.drawing.update(Self.twoParts(sphereX: 1.0))
        _ = try Self.still(host)
        #expect(scene.drawing.partBuilds == 3, "only the moved sphere is rebuilt")
        #expect(scene.drawing.renderer(for: "cube") === cube, "the cube renderer is kept")
        #expect(scene.drawing.renderer(for: "sphere") !== sphere, "the sphere renderer is new")
        #expect(scene.drawing.retiredCount == 1)

        scene.drawing.update(Self.twoParts(sphereX: 1.0))
        _ = try Self.still(host)
        #expect(scene.drawing.partBuilds == 3, "equal meshes rebuild nothing")

        let cubeOnly: [(key: String, mesh: Mesh)] = [(key: "cube", mesh: Self.cube())]
        scene.drawing.update(cubeOnly)
        let dropped: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 1, "the vanished sphere is dropped")
        #expect(scene.drawing.renderer(for: "sphere") == nil)
        #expect(scene.drawing.retiredCount == 2)
        #expect(Self.centreIsRed(dropped))
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    @Test func retiredLimitReleasesEverything() throws {
        let scene: PartTableScene = PartTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        let limit: Int = PartMeshDrawing<String>.retiredLimit
        #expect(limit == 16)
        for step in 1...(limit + 1) {
            scene.drawing.update(Self.twoParts(sphereX: 1.2 - 0.01 * Double(step)))
            _ = try Self.still(host)
        }
        #expect(scene.drawing.retiredCount == limit + 1)
        #expect(scene.drawing.partBuilds == 2 + limit + 1)
        let rebuilt: StillImage = try Self.still(host)
        #expect(scene.drawing.retiredCount == 0, "more than the limit released everything")
        #expect(scene.drawing.gpuParts == 2)
        #expect(scene.drawing.partBuilds == 2 + limit + 1 + 2, "every part is rebuilt")
        #expect(Self.centreIsRed(rebuilt))
        Self.finish(host, scene)
    }

    @Test func releaseAndRebuild() throws {
        let scene: PartTableScene = PartTableScene()
        scene.drawing.update(Self.twoParts())
        let host: RenderHost = try RenderHost(scene: scene)
        let first: StillImage = try Self.still(host)
        scene.drawing.release()
        #expect(scene.drawing.gpuParts == 0, "release")
        #expect(scene.drawing.needsSync)
        scene.drawing.release()
        #expect(scene.drawing.gpuParts == 0, "release is idempotent")
        let afterRelease: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2)
        #expect(scene.drawing.partBuilds == 4)
        #expect(afterRelease == first, "the rebuilt frame equals the first")

        host.recreateContext()
        let afterRecreate: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2, "a new generation rebuilds")
        #expect(scene.drawing.partBuilds == 6)
        #expect(afterRecreate == first, "the frame on the new context equals the first")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    @Test func failureSeamThrowsAndReleaseLeavesNothing() throws {
        let scene: PartTableScene = PartTableScene()
        scene.drawing.update(Self.twoParts())
        scene.drawing.failAfterBuildsForTesting = 1
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        #expect(scene.failure == "renderer build 2 refused by the test seam", "\(scene.failure ?? "nil")")
        #expect(scene.heldAtFailure == 1, "the thrown build leaves the built renderer held")
        #expect(scene.drawing.gpuParts == 0, "release leaves nothing")
        #expect(scene.drawing.partBuilds == 1)

        scene.failure = nil
        scene.drawing.failAfterBuildsForTesting = nil
        let retried: StillImage = try Self.still(host)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        #expect(scene.drawing.gpuParts == 2)
        #expect(Self.centreIsRed(retried))
        Self.finish(host, scene)
    }
}
