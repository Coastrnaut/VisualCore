// TimeLockLabyrinthGeometryDrawing — feature R03-G20-04 T-R03G2004-030 (agent E) (FR-R03G2004-011; spec §GL-still
// acceptance (colour roles); contracts/scene.md §4; constitution I, III). Draws one `LabyrinthSceneSnapshot` through
// the shared GL path: the part table and the depth-tested draw are the shared `PartMeshDrawing` of
// VisualCoreRendering, keyed by `LabyrinthPartKey` (kind, index), one Lambert `MeshRenderer` per part in its colour
// role's linear RGBA, through `TimeLockLabyrinthSceneCompiler.camera` (the `SphereFraming` camera of the snapshot's
// bounding sphere) at the context's aspect. Clear colour black. No new GLSL. The shape follows Pendulum Timeglass's
// drawing of R03-G19-04; nothing of the shared drawing is copied.
//
// Thread affinity: `@MainActor`, like `RenderScene`. Every GL call (the shared drawing's sync, draw and release) runs
// on the render host's main thread with the drawing's context current; the render host's ownership of the context is
// the EGL-thread guarantee, not the actor alone (constitution III). The snapshot is a `Sendable` value with no GL.
//
// GPU ownership: the renderers belong to the context generation that made them and are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (the shared drawing only forgets the objects of an ended generation).
// `update(_:)` hands the parts to the shared drawing; the next frame rebuilds only the parts whose mesh changed. On
// one level and one detail row a toggle of gate k at the same tick may rebuild dial k, door k (when the shown slot is
// the toggled one), the path and the traveler (when the run changes) and the verdict part (built per snapshot; a
// verdict that vanishes is dropped); a new tick with the same patterns rebuilds the cursor part and the doors, the
// traveler and the sentinels whose state changed. A toggle that moves the shown tick may rebuild all of these. Ground,
// route, corridors and sweeps depend on the level and the detail row only and keep their renderers. Retired renderers
// and the bound on them are the shared drawing's (`PartMeshDrawing.retiredLimit`): past it, everything is released and
// rebuilt once, the level-only parts included.
//
// Fail closed: a forced setup failure, a renderer that cannot be built or a draw that throws sets `failureReason`,
// releases every GPU object and from then on draws only the black clear colour (nothing partial); `render` does not
// throw for it, so the host keeps presenting frames. A new context (`setup`) clears the reason and tries again. The
// drawing never touches the play state: it only reads snapshots.
//
// R03-G20-06 T-R03G2006-022 adds `camera`: the lit drawing gives its fallback the camera of the player.
#if os(iOS)
import TimeLockLabyrinthScene
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// A part's identity across snapshots of one level: its kind and index (the key of the shared part drawing).
///
/// Range: unique within a snapshot. Cost: O(1). Deterministic.
struct LabyrinthPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: LabyrinthPartKind
    /// The part's index: the gate of a door or dial, the sentinel of a sweep or sentinel, 0 otherwise.
    let index: Int
}

/// Draws a Time-Lock Labyrinth scene snapshot through the shared OpenGL ES path with depth testing, on the main thread.
///
/// Range: any snapshot of the scene compiler (10 … 25 parts). Cost per frame: one draw per part plus one depth pass
/// (clear, blit); rebuilds are lazy and limited to changed parts. Deterministic: the same snapshot, size and context
/// give the same pixels.
@MainActor
public final class TimeLockLabyrinthGeometryDrawing: RenderScene {
    /// Why the drawing shows only the clear colour; nil while it draws the scene. Set by a failed setup, renderer
    /// build or draw; cleared by the next `setup` (a new context). Cost: O(1). Deterministic.
    public private(set) var failureReason: String?

    /// The camera of every frame; nil is `TimeLockLabyrinthSceneCompiler.camera` of the drawn snapshot (R03-G20-06). No
    /// GL call.
    ///
    /// Range: any camera of the shared orbit, or nil. Cost: O(1). Deterministic.
    public var camera: OrbitCamera?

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

    /// The snapshot drawn; its bounds give the authored camera.
    private var snapshot: LabyrinthSceneSnapshot
    /// The linear RGBA of every part of the snapshot.
    private var colors: [LabyrinthPartKey: Vec4] = [:]
    /// The shared GPU table and depth-tested draw of the parts.
    private let parts: PartMeshDrawing<LabyrinthPartKey> = PartMeshDrawing<LabyrinthPartKey>()
    /// The shared memory warning observer, running from `setup` to `teardown`.
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    /// The shared black clear shown after a failure.
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame.
    ///
    /// Range: any snapshot. Cost: O(parts). Deterministic.
    public init(snapshot: LabyrinthSceneSnapshot) {
        self.snapshot = snapshot
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(snapshot)
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (after a toggle of gate k: dial
    /// k, door k, the path, the traveler and the verdict; after a new tick: the cursor and the doors, traveler and
    /// sentinels that changed; never ground, route, corridors or sweeps on the same level and detail row, unless the
    /// shared retire bound is passed) and drops parts that no longer exist. No GL call is made here, so it may be
    /// called outside a host callback.
    ///
    /// Range: any snapshot, also of another level. Cost: O(parts) now; the next frame compares each part's mesh with
    /// the uploaded one (O(vertices)). Deterministic.
    public func update(_ snapshot: LabyrinthSceneSnapshot) {
        self.snapshot = snapshot
        hand(snapshot)
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target); the next
    /// frame rebuilds them from the CPU snapshot. Objects of an ended context generation are only forgotten. Also run
    /// on the system's memory warning between `setup` and `teardown`. Idempotent. Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
    }

    /// The linear RGBA of a colour role (spec §GL-still acceptance): ground (0.14, 0.15, 0.20, 1), route (0.62, 0.58,
    /// 0.50, 1), corridor (0.40, 0.42, 0.50, 1), door (0.72, 0.56, 0.30, 1), dial (0.86, 0.70, 0.40, 1), path (0.96,
    /// 0.92, 0.70, 1), sweep (0.55, 0.66, 0.90, 1), traveler (1.00, 0.95, 0.75, 1), sentinel (0.70, 0.74, 0.88, 1),
    /// cursor (0.90, 0.90, 0.95, 1), verdict (1.00, 0.96, 0.80, 1).
    ///
    /// Range: every channel in 0 … 1. Cost: O(1). Deterministic.
    public nonisolated static func color(_ role: LabyrinthColorRole) -> Vec4 {
        switch role {
        case .ground:
            return Vec4(0.14, 0.15, 0.20, 1)
        case .route:
            return Vec4(0.62, 0.58, 0.50, 1)
        case .corridor:
            return Vec4(0.40, 0.42, 0.50, 1)
        case .door:
            return Vec4(0.72, 0.56, 0.30, 1)
        case .dial:
            return Vec4(0.86, 0.70, 0.40, 1)
        case .path:
            return Vec4(0.96, 0.92, 0.70, 1)
        case .sweep:
            return Vec4(0.55, 0.66, 0.90, 1)
        case .traveler:
            return Vec4(1.00, 0.95, 0.75, 1)
        case .sentinel:
            return Vec4(0.70, 0.74, 0.88, 1)
        case .cursor:
            return Vec4(0.90, 0.90, 0.95, 1)
        case .verdict:
            return Vec4(1.00, 0.96, 0.80, 1)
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
    /// Cost: O(1). Deterministic.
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
            let camera: OrbitCamera = self.camera ?? TimeLockLabyrinthSceneCompiler.camera(snapshot)
            let table: [LabyrinthPartKey: Vec4] = colors
            let black: Vec4 = Vec4(0, 0, 0, 1)
            try parts.draw(colors: { (key: LabyrinthPartKey) -> Vec4 in table[key] ?? black }, view: camera.view(),
                           projection: camera.projection(aspect: aspect), fog: nil, context: context)
        } catch {
            fail("draw: \(error)")
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            try clearScene.render(context, frame: frame)
        }
    }

    /// Releases every GPU object with the context current and stops observing the memory warning. Idempotent. Cost:
    /// O(parts). Deterministic.
    public func teardown(_ context: RenderContext) {
        releaseGPU()
        memoryWarnings.stop()
    }

    // MARK: Private

    /// Hands the snapshot's parts, in draw order (the snapshot's order), and their role colours to the shared
    /// drawing. No GL call. Cost: O(parts). Deterministic.
    private func hand(_ snapshot: LabyrinthSceneSnapshot) {
        var keyed: [(key: LabyrinthPartKey, mesh: Mesh)] = []
        var table: [LabyrinthPartKey: Vec4] = [:]
        keyed.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: LabyrinthPartKey = LabyrinthPartKey(kind: part.kind, index: part.index)
            keyed.append((key: key, mesh: part.mesh))
            table[key] = Self.color(part.role)
        }
        colors = table
        parts.update(keyed)
    }

    /// Records `reason` and releases every GPU object, so nothing partial is ever drawn. Cost: O(parts).
    /// Deterministic.
    private func fail(_ reason: String) {
        failureReason = reason
        releaseGPU()
    }
}
#endif
