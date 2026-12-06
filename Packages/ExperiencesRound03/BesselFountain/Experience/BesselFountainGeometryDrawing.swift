// BesselFountainGeometryDrawing — feature R03-G07-04 T-R03G0704-015 (agent D) (SC-R03G0704-006; spec clarification 5
// (colour roles); research D11; plan §Context lifecycle and CPU renderer isolation; contracts/scene.md).
// Draws one `FountainSceneSnapshot` through the shared GL path: the part table and the depth-tested draw are the
// shared `PartMeshDrawing` of VisualCoreRendering, keyed by `FountainPartKey` (kind, index), one Lambert
// `MeshRenderer` per part in its colour role's linear RGBA, through `BesselFountainSceneCompiler.camera` (the
// `SphereFraming` camera of the snapshot's bounding sphere) at the context's aspect. Clear colour black. No new GLSL.
// The shape follows Gradient Locksmith's drawing of R03-G06-04.
//
// GPU ownership: the renderers belong to the context generation that made them and are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (the shared drawing only forgets the objects of an ended generation).
// `update(_:)` hands the parts to the shared drawing; the next frame rebuilds only the parts whose mesh changed, so a
// step of one slot rebuilds only the fountain, that slot's emitter and the pump (basin, crowns, lids and the other
// emitters keep their renderers). Retired renderers and the bound on them are the shared drawing's
// (`PartMeshDrawing.retiredLimit`).
//
// Fail closed: a forced setup failure, a renderer that cannot be built or a draw that throws sets `failureReason`,
// releases every GPU object and from then on draws only the black clear colour (nothing partial); `render` does not
// throw, so the host keeps presenting frames. A new context (`setup`) clears the reason and tries again.
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// A Bessel Fountain part's identity across snapshots: its kind and its index (internal; the key of the shared part
/// drawing and of the tests).
struct FountainPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: FountainPartKind
    /// The part's index: the slot for emitters, 0 for the basin, the fountain, the crowns, the lids and the pump.
    let index: Int
}

/// Draws a Bessel Fountain scene snapshot through the shared OpenGL ES path with depth testing, on the main thread.
///
/// Cost per frame: one draw per part plus one depth pass (clear, blit). Rebuilds are lazy and limited to changed parts.
/// Deterministic: the same snapshot, size and context give the same pixels.
@MainActor
public final class BesselFountainGeometryDrawing: RenderScene {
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

    private var snapshot: FountainSceneSnapshot
    private var colors: [FountainPartKey: Vec4] = [:]
    private let parts: PartMeshDrawing<FountainPartKey> = PartMeshDrawing<FountainPartKey>()
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame. Cost: O(parts).
    /// Deterministic.
    public init(snapshot: FountainSceneSnapshot) {
        self.snapshot = snapshot
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(snapshot)
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (and drops parts that no longer
    /// exist). No GL call is made here, so it may be called outside a host callback. Cost: O(parts) now; the next
    /// frame compares each part's mesh with the uploaded one (O(vertices)). Deterministic.
    public func update(_ snapshot: FountainSceneSnapshot) {
        self.snapshot = snapshot
        hand(snapshot)
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target); the next
    /// frame rebuilds them from the CPU scene. Objects of an ended context generation are only forgotten. Also run on
    /// the system's memory warning between `setup` and `teardown`. Idempotent. Cost: O(parts).
    public func releaseGPU() {
        parts.release()
    }

    /// The linear RGBA of a colour role (spec clarification 5, research D11): rim (0.75, 0.80, 0.90, 1), fountain
    /// (0.55, 0.80, 1.00, 1), crowns (1.00, 0.85, 0.45, 1), lids (0.85, 0.85, 0.95, 1), emitter (0.80, 0.86, 1.00, 1),
    /// pump (1.00, 1.00, 1.00, 1). Every channel in 0 … 1. Exact; cost O(1); deterministic.
    public nonisolated static func color(_ role: FountainColorRole) -> Vec4 {
        switch role {
        case .rim:
            return Vec4(0.75, 0.80, 0.90, 1)
        case .fountain:
            return Vec4(0.55, 0.80, 1.00, 1)
        case .crowns:
            return Vec4(1.00, 0.85, 0.45, 1)
        case .lids:
            return Vec4(0.85, 0.85, 0.95, 1)
        case .emitter:
            return Vec4(0.80, 0.86, 1.00, 1)
        case .pump:
            return Vec4(1.00, 1.00, 1.00, 1)
        }
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: FountainPartKind, _ index: Int) -> MeshRenderer? {
        parts.renderer(for: FountainPartKey(kind: kind, index: index))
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
            let camera: OrbitCamera = BesselFountainSceneCompiler.camera(snapshot)
            let table: [FountainPartKey: Vec4] = colors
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
    private func hand(_ snapshot: FountainSceneSnapshot) {
        var keyed: [(key: FountainPartKey, mesh: Mesh)] = []
        var table: [FountainPartKey: Vec4] = [:]
        keyed.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: FountainPartKey = FountainPartKey(kind: part.kind, index: part.index)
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
