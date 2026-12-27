// MoireObservatoryGeometryDrawing — feature R03-G22-04 T-R03G2204-028 (agent A) (FR-R03G2204-012; SC-R03G2204-006;
// spec §GL-still acceptance (colour roles); contracts/scene.md §7; constitution I, III). Draws one `MoireSceneSnapshot`
// through the shared GL path: the part table and the depth-tested draw are the shared `PartMeshDrawing` of
// VisualCoreRendering, keyed by the scene's `MoirePartKey` (kind, index), one Lambert `MeshRenderer` per part in its
// colour role's linear RGBA, through `MoireObservatorySceneCompiler.camera` (the `SphereFraming` camera of the
// snapshot's bounding sphere) at the context's aspect. Clear colour black. No new GLSL.
// The shape follows Phase Garden's drawing of R03-G21-04; nothing of the shared drawing is copied.
//
// Thread affinity: `@MainActor`, like `RenderScene`. Every GL call (the shared drawing's sync, draw and release) runs
// on the render host's main thread with the drawing's context current; the render host's ownership of the context is
// the EGL-thread guarantee, not the actor alone (constitution III). The snapshot is a `Sendable` value with no GL.
//
// GPU ownership: the renderers belong to the context generation that made them and are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (the shared drawing only forgets the objects of an ended generation).
// `update(_:)` hands the parts to the shared drawing; the next frame rebuilds only the parts whose mesh changed. On
// one level and one detail row an edit of layer k may rebuild grating k, dial k, field, stars, tally and verdict, and
// nothing else; stars, tally or verdict parts that vanish are dropped. Board, frame and marks depend on the level and
// the detail row only and keep their renderers, as do the gratings and dials of the other layers. Retired renderers
// and the bound on them are the shared drawing's (`PartMeshDrawing.retiredLimit`): past it, everything is released and
// rebuilt once, board, frame and marks included.
//
// Fail closed: a forced setup failure, a renderer that cannot be built or a draw that throws sets `failureReason`,
// releases every GPU object and from then on draws only the black clear colour (nothing partial); `render` does not
// throw for it, so the host keeps presenting frames. A new context (`setup`) clears the reason and tries again. The
// drawing never touches the play state: it only reads snapshots.
#if os(iOS)
import MoireObservatoryScene
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Moire Observatory scene snapshot through the shared OpenGL ES path with depth testing, on the main thread.
///
/// Range: any snapshot of the scene compiler (9 … 15 parts). Cost per frame: one draw per part plus one depth pass
/// (clear, blit); rebuilds are lazy and limited to changed parts. Deterministic: the same snapshot, size and context
/// give the same pixels.
@MainActor
public final class MoireObservatoryGeometryDrawing: RenderScene {
    /// Why the drawing shows only the clear colour; nil while it draws the scene. Set by a failed setup, renderer
    /// build or draw; cleared by the next `setup` (a new context). Cost: O(1). Deterministic.
    public private(set) var failureReason: String?

    /// The number of part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a failure and before the first frame. Cost: O(1). Deterministic.
    public var gpuParts: Int { parts.gpuParts }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (internal; debug and automation builds only): when true, `setup` records a failure instead of
    /// preparing the drawing; false by default. Cost: O(1). Deterministic.
    var failSetupForTesting: Bool = false
    /// Test seam (internal; debug and automation builds only): when set (0 …), building a part renderer after this
    /// many builds in total throws (forwarded to the shared part drawing); nil by default. Cost: O(1). Deterministic.
    var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }
    #endif
    /// Part renderers built since creation (internal; 0 …, never reset): the tests count rebuilds with it. Cost:
    /// O(1). Deterministic.
    var partBuilds: Int { parts.partBuilds }

    /// The snapshot drawn; its bounds give the camera. Range: any snapshot. Cost: O(1). Deterministic.
    private var snapshot: MoireSceneSnapshot
    /// The linear RGBA of every part of the snapshot; looked up by key, never iterated. Cost: O(1). Deterministic.
    private var colors: [MoirePartKey: Vec4] = [:]
    /// The shared GPU table and depth-tested draw of the parts. Cost: O(1). Deterministic.
    private let parts: PartMeshDrawing<MoirePartKey> = PartMeshDrawing<MoirePartKey>()
    /// The shared memory warning observer, running from `setup` to `teardown`. Cost: O(1). Deterministic.
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    /// The shared black clear shown after a failure. Cost: O(1). Deterministic.
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame.
    ///
    /// Range: any snapshot. Cost: O(parts). Deterministic.
    public init(snapshot: MoireSceneSnapshot) {
        self.snapshot = snapshot
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(snapshot)
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (after an edit of layer k at
    /// most grating k, dial k, field, stars, tally and verdict; never board, frame or marks on the same level and
    /// detail row, unless the shared retire bound is passed) and drops parts that no longer exist. No GL call is made
    /// here, so it may be called outside a host callback.
    ///
    /// Range: any snapshot, also of another level. Cost: O(parts) now; the next frame compares each part's mesh with
    /// the uploaded one (O(vertices)). Deterministic.
    public func update(_ snapshot: MoireSceneSnapshot) {
        self.snapshot = snapshot
        hand(snapshot)
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target); the next
    /// frame rebuilds them from the CPU snapshot. Objects of an ended context generation are only forgotten. Also run
    /// on the system's memory warning between `setup` and `teardown`. Range: any state; idempotent. Cost: O(parts).
    /// Deterministic.
    public func releaseGPU() {
        parts.release()
    }

    /// The linear RGBA of a colour role (spec §GL-still acceptance): board (0.08, 0.10, 0.16, 1), frame (0.45, 0.42,
    /// 0.36, 1), marks (0.95, 0.80, 0.40, 1), field (0.30, 0.38, 0.55, 1), grating (0.55, 0.75, 0.95, 1), dial (0.70,
    /// 0.66, 0.52, 1), stars (1.00, 0.95, 0.75, 1), tally (0.75, 0.60, 0.80, 1), verdict (1.00, 1.00, 0.90, 1).
    ///
    /// Range: every channel in 0 … 1. Cost: O(1). Deterministic.
    public nonisolated static func color(_ role: MoireColorRole) -> Vec4 {
        switch role {
        case .board:
            return Vec4(0.08, 0.10, 0.16, 1)
        case .frame:
            return Vec4(0.45, 0.42, 0.36, 1)
        case .marks:
            return Vec4(0.95, 0.80, 0.40, 1)
        case .field:
            return Vec4(0.30, 0.38, 0.55, 1)
        case .grating:
            return Vec4(0.55, 0.75, 0.95, 1)
        case .dial:
            return Vec4(0.70, 0.66, 0.52, 1)
        case .stars:
            return Vec4(1.00, 0.95, 0.75, 1)
        case .tally:
            return Vec4(0.75, 0.60, 0.80, 1)
        case .verdict:
            return Vec4(1.00, 1.00, 0.90, 1)
        }
    }

    // MARK: RenderScene

    /// Clears an earlier failure (a new context is a new attempt) and observes the memory warning; the renderers are
    /// built on the first frame. Never throws: a failure is recorded in `failureReason`.
    ///
    /// Range: any context. Cost: O(1). Deterministic.
    public func setup(_ context: RenderContext) throws {
        failureReason = nil
        memoryWarnings.start { [weak self] in self?.releaseGPU() }
        #if DEBUG || VISUALCORE_AUTOMATION
        if failSetupForTesting {
            fail("setup: forced failure (test seam)")
        }
        #endif
    }

    /// Nothing depends on the size: the aspect is read every frame and the depth pass follows the context's size.
    ///
    /// Range: any context. Cost: O(1). Deterministic.
    public func resize(_ context: RenderContext) {}

    /// Draws the snapshot into `context.framebuffer`: the black clear, then every part with depth testing. After a
    /// failure, or when a build or draw fails now, only the black clear is drawn; only that clear can throw.
    ///
    /// Range: any size (an empty one is cleared only). Cost: one draw per part, plus the lazy builds of changed parts.
    /// Deterministic; the frame time is not read.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        guard failureReason == nil, context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            let aspect: Double = Double(context.pixelWidth) / Double(context.pixelHeight)
            let camera: OrbitCamera = MoireObservatorySceneCompiler.camera(snapshot)
            let table: [MoirePartKey: Vec4] = colors
            let black: Vec4 = Vec4(0, 0, 0, 1)
            try parts.draw(colors: { (key: MoirePartKey) -> Vec4 in table[key] ?? black }, view: camera.view(),
                           projection: camera.projection(aspect: aspect), fog: nil, context: context)
        } catch {
            fail("draw: \(error)")
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            try clearScene.render(context, frame: frame)
        }
    }

    /// Releases every GPU object with the context current and stops observing the memory warning.
    ///
    /// Range: any context; idempotent. Cost: O(parts). Deterministic.
    public func teardown(_ context: RenderContext) {
        releaseGPU()
        memoryWarnings.stop()
    }

    // MARK: Private

    /// Hands the snapshot's parts, in draw order (the snapshot's order), and their role colours to the shared
    /// drawing. No GL call. Range: any snapshot. Cost: O(parts). Deterministic.
    private func hand(_ snapshot: MoireSceneSnapshot) {
        var keyed: [(key: MoirePartKey, mesh: Mesh)] = []
        var table: [MoirePartKey: Vec4] = [:]
        keyed.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: MoirePartKey = MoirePartKey(kind: part.kind, index: part.index)
            keyed.append((key: key, mesh: part.mesh))
            table[key] = Self.color(part.role)
        }
        colors = table
        parts.update(keyed)
    }

    /// Records `reason` and releases every GPU object, so nothing partial is ever drawn. Range: any text. Cost:
    /// O(parts). Deterministic.
    private func fail(_ reason: String) {
        failureReason = reason
        releaseGPU()
    }
}
#endif
