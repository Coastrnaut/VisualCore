// StandingWaveGardenGeometryDrawing — feature R03-G10-04 T-R03G1004-019 (agent C) (SC-R03G1004-006; spec
// clarification 5 (colour roles); research D8; plan §StandingWaveGardenExperience; contracts/scene.md).
// Draws one `GardenSceneSnapshot` through the shared GL path: the part table and the depth-tested draw are the shared
// `PartMeshDrawing` of VisualCoreRendering, keyed by `GardenPartKey` (kind, index), one Lambert `MeshRenderer` per part
// in its colour role's linear RGBA, through `StandingWaveGardenSceneCompiler.camera` (the `SphereFraming` camera of
// the snapshot's bounding sphere) at the context's aspect. Clear colour black. No new GLSL. The shape follows Polar
// Waveglass's drawing of R03-G09-04.
//
// GPU ownership: the renderers belong to the context generation that made them and are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (the shared drawing only forgets the objects of an ended generation).
// `update(_:)` hands the parts to the shared drawing; the next frame rebuilds only the parts whose mesh changed, so a
// turn of one wall or mode dial rebuilds that dial's part and the parts its readout changes (the membranes it
// reshapes, the seeds, the thorns), while the frame, the sockets and the untouched walls and membranes keep their
// renderers. Retired renderers and the bound on them are the shared drawing's (`PartMeshDrawing.retiredLimit`).
//
// Fail closed: a forced setup failure, a renderer that cannot be built or a draw that throws sets `failureReason`,
// releases every GPU object and from then on draws only the black clear colour (nothing partial); `render` does not
// throw, so the host keeps presenting frames. A new context (`setup`) clears the reason and tries again.
#if os(iOS)
import StandingWaveGardenCore
import StandingWaveGardenScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// A Standing Wave Garden part's identity across snapshots: its kind and its index (internal; the key of the shared
/// part drawing and of the tests).
struct GardenPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: GardenPartKind
    /// The part's index: the bed for membranes, the wall for walls, 0 for the frame, seeds, sockets and thorns.
    let index: Int
}

/// Draws a Standing Wave Garden scene snapshot through the shared OpenGL ES path with depth testing, on the main
/// thread.
///
/// Cost per frame: one draw per part plus one depth pass (clear, blit). Rebuilds are lazy and limited to changed parts.
/// Deterministic: the same snapshot, size and context give the same pixels.
@MainActor
public final class StandingWaveGardenGeometryDrawing: RenderScene {
    /// Why the drawing shows only the clear colour; nil while it draws the scene. Set by a failed setup, renderer
    /// build or draw; cleared by the next `setup` (a new context).
    public private(set) var failureReason: String?

    /// The number of part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a failure and before the first frame. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// Test seam (internal): when true, `setup` records a failure instead of preparing the drawing.
    var failSetupForTesting: Bool = false
    /// Test seam (internal): when set, building the part renderer after this many builds in total throws (forwarded
    /// to the shared part drawing).
    var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }
    /// Part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed parts).
    var partBuilds: Int { parts.partBuilds }

    private var snapshot: GardenSceneSnapshot
    private var colors: [GardenPartKey: Vec4] = [:]
    private let parts: PartMeshDrawing<GardenPartKey> = PartMeshDrawing<GardenPartKey>()
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame. Cost: O(parts).
    /// Deterministic.
    public init(snapshot: GardenSceneSnapshot) {
        self.snapshot = snapshot
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(snapshot)
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (and drops parts that no longer
    /// exist). No GL call is made here, so it may be called outside a host callback. Cost: O(parts) now; the next
    /// frame compares each part's mesh with the uploaded one (O(vertices)). Deterministic.
    public func update(_ snapshot: GardenSceneSnapshot) {
        self.snapshot = snapshot
        hand(snapshot)
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target); the next
    /// frame rebuilds them from the CPU scene. Objects of an ended context generation are only forgotten. Also run on
    /// the system's memory warning between `setup` and `teardown`. Idempotent. Cost: O(parts).
    public func releaseGPU() {
        parts.release()
    }

    /// The linear RGBA of a colour role (spec clarification 5, research D8): frame (0.70, 0.78, 0.92, 1), membrane
    /// (0.55, 0.85, 0.95, 1), wall (0.85, 0.85, 1.00, 1), seed (1.00, 0.95, 0.80, 1), socket (0.55, 0.95, 0.70, 1),
    /// thorn (0.95, 0.55, 0.55, 1). Every channel in 0 … 1. Exact; cost O(1); deterministic.
    public nonisolated static func color(_ role: GardenColorRole) -> Vec4 {
        switch role {
        case .frame:
            return Vec4(0.70, 0.78, 0.92, 1)
        case .membrane:
            return Vec4(0.55, 0.85, 0.95, 1)
        case .wall:
            return Vec4(0.85, 0.85, 1.00, 1)
        case .seed:
            return Vec4(1.00, 0.95, 0.80, 1)
        case .socket:
            return Vec4(0.55, 0.95, 0.70, 1)
        case .thorn:
            return Vec4(0.95, 0.55, 0.55, 1)
        }
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: GardenPartKind, _ index: Int) -> MeshRenderer? {
        parts.renderer(for: GardenPartKey(kind: kind, index: index))
    }

    // MARK: RenderScene

    /// Clears an earlier failure (a new context is a new attempt) and observes the memory warning. The renderers are
    /// built on the first frame. Never throws: a failure is recorded in `failureReason`. Cost: O(1).
    public func setup(_ context: RenderContext) throws {
        failureReason = nil
        memoryWarnings.start { [weak self] in self?.releaseGPU() }
        if failSetupForTesting {
            fail("setup: forced failure (test seam)")
        }
    }

    /// Nothing depends on the size: the aspect is read every frame and the depth pass follows the context's size.
    /// Cost: O(1).
    public func resize(_ context: RenderContext) {}

    /// Draws the snapshot into `context.framebuffer`: the black clear, then every part with depth testing. After a
    /// failure, or when a build or draw fails now, only the black clear is drawn. Never throws in practice. Cost: one
    /// draw per part, plus the lazy builds of changed parts. Deterministic.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        guard failureReason == nil, context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            let aspect: Double = Double(context.pixelWidth) / Double(context.pixelHeight)
            let camera: OrbitCamera = StandingWaveGardenSceneCompiler.camera(snapshot)
            let table: [GardenPartKey: Vec4] = colors
            let black: Vec4 = Vec4(0, 0, 0, 1)
            try parts.draw(colors: { key in table[key] ?? black }, view: camera.view(),
                           projection: camera.projection(aspect: aspect), fog: nil, context: context)
        } catch {
            fail("draw: \(error)")
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            try clearScene.render(context, frame: frame)
        }
    }

    /// Releases every GPU object with the context current and stops observing the memory warning. Cost: O(parts).
    public func teardown(_ context: RenderContext) {
        releaseGPU()
        memoryWarnings.stop()
    }

    // MARK: Private

    /// Hands the snapshot's parts, in draw order, and their role colours to the shared drawing. No GL call.
    private func hand(_ snapshot: GardenSceneSnapshot) {
        var keyed: [(key: GardenPartKey, mesh: Mesh)] = []
        var table: [GardenPartKey: Vec4] = [:]
        keyed.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: GardenPartKey = GardenPartKey(kind: part.kind, index: part.index)
            keyed.append((key: key, mesh: part.mesh))
            table[key] = Self.color(part.role)
        }
        colors = table
        parts.update(keyed)
    }

    /// Records `reason` and releases every GPU object, so nothing partial is ever drawn.
    private func fail(_ reason: String) {
        failureReason = reason
        releaseGPU()
    }
}
#endif
