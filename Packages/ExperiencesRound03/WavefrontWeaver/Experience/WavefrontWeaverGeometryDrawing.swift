// WavefrontWeaverGeometryDrawing — feature R03-G18-04 T-R03G1804-030 (agent D) (FR-R03G1804-011; SC-R03G1804-006;
// research D8 (drawing and stills); spec §GL-still acceptance (colour roles); plan §Context lifecycle;
// contracts/scene.md §4; constitution I, III).
// Draws one `WavefrontSceneSnapshot` through the shared GL path: the part table and the depth-tested draw are the
// shared `PartMeshDrawing` of VisualCoreRendering, keyed by `WavefrontPartKey` (kind, index), one Lambert
// `MeshRenderer` per part in its colour role's linear RGBA, through `WavefrontWeaverSceneCompiler.camera` (the
// `SphereFraming` camera of the snapshot's bounding sphere) at the context's aspect. Clear colour black. No new GLSL.
// The shape follows Photon Orchard's drawing of R03-G17-04 (`PhotonOrchardGeometryDrawing`); nothing of the shared
// drawing is copied.
//
// Thread affinity: `@MainActor`, like `RenderScene`. Every GL call (the shared drawing's sync, draw and release) runs
// on the render host's main thread with the drawing's context current; the render host's ownership of the context is
// the EGL-thread guarantee, not the actor alone (constitution III). The snapshot is a `Sendable` value with no GL.
//
// GPU ownership: the renderers belong to the context generation that made them and are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (the shared drawing only forgets the objects of an ended generation).
// `update(_:)` hands the parts to the shared drawing; the next frame rebuilds only the parts whose mesh changed, so a
// step of one source (a move or a phase turn) rebuilds the stepped source's part, its shells part (when it has kept
// facets before or after the step; a shells part that vanishes is dropped) and the nodes part only, while the
// ground, the rocks, the marks and every other source's source and shells parts keep their renderers (ground, rocks
// and marks depend on the level and the detail row only). Retired renderers and the bound on them are the shared
// drawing's (`PartMeshDrawing.retiredLimit`).
//
// Fail closed: a forced setup failure, a renderer that cannot be built or a draw that throws sets `failureReason`,
// releases every GPU object and from then on draws only the black clear colour (nothing partial); `render` does not
// throw, so the host keeps presenting frames. A new context (`setup`) clears the reason and tries again. The drawing
// never touches the play state: it only reads snapshots.
//
// Camera — feature R03-G18-06 T-R03G1806-037 (FR-R03G1806-006; research D7; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §iOS drawing): `camera` replaces the authored
// view; nil draws it as before. The lit drawing passes its own camera on, so a fallback after an orbit shows the view
// that picking uses. The setter makes no GL call.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import WavefrontWeaverCore
import WavefrontWeaverScene

/// A Wavefront Weaver part's identity across snapshots: its kind and its index (internal; the key of the shared part
/// drawing and of the tests).
struct WavefrontPartKey: Hashable, Sendable {
    /// The part's kind.
    let kind: WavefrontPartKind
    /// The part's index: the source index for source and shells parts, 0 for the single parts (ground, rocks, marks,
    /// nodes).
    let index: Int
}

/// Draws a Wavefront Weaver scene snapshot through the shared OpenGL ES path with depth testing, on the main thread.
///
/// Cost per frame: one draw per part plus one depth pass (clear, blit). Rebuilds are lazy and limited to changed parts.
/// Deterministic: the same snapshot, camera, size and context give the same pixels.
@MainActor
public final class WavefrontWeaverGeometryDrawing: RenderScene {
    /// Why the drawing shows only the clear colour; nil while it draws the scene. Set by a failed setup, renderer
    /// build or draw; cleared by the next `setup` (a new context).
    public private(set) var failureReason: String?

    /// The camera to draw with; nil draws the authored view of the snapshot (`WavefrontWeaverSceneCompiler.camera`), as
    /// in R03-G18-04. Read every frame; setting it rebuilds nothing and makes no GL call.
    ///
    /// Range: any camera of the shared orbit, or nil. Cost: O(1). Deterministic.
    public var camera: OrbitCamera?

    /// The number of part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a failure and before the first frame. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (internal; debug and automation builds only): when true, `setup` records a failure instead of
    /// preparing the drawing.
    var failSetupForTesting: Bool = false
    /// Test seam (internal; debug and automation builds only): when set, building the part renderer after this many
    /// builds in total throws (forwarded to the shared part drawing).
    var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }
    #endif
    /// Part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed parts).
    var partBuilds: Int { parts.partBuilds }

    private var snapshot: WavefrontSceneSnapshot
    private var colors: [WavefrontPartKey: Vec4] = [:]
    private let parts: PartMeshDrawing<WavefrontPartKey> = PartMeshDrawing<WavefrontPartKey>()
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame. Cost: O(parts).
    /// Deterministic.
    public init(snapshot: WavefrontSceneSnapshot) {
        self.snapshot = snapshot
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(snapshot)
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (after a step of one source:
    /// that source's part, its shells part and the nodes part) and drops parts that no longer exist (a shells part
    /// whose facets all vanished). No GL call is made here, so it may be called outside a host callback. Cost:
    /// O(parts) now; the next frame compares each part's mesh with the uploaded one (O(vertices)). Deterministic.
    public func update(_ snapshot: WavefrontSceneSnapshot) {
        self.snapshot = snapshot
        hand(snapshot)
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target); the next
    /// frame rebuilds them from the CPU snapshot. Objects of an ended context generation are only forgotten. Also run
    /// on the system's memory warning between `setup` and `teardown`. Idempotent. Cost: O(parts).
    public func releaseGPU() {
        parts.release()
    }

    /// The linear RGBA of a colour role (spec §GL-still acceptance): ground (0.18, 0.20, 0.26, 1), rock (0.40, 0.38,
    /// 0.36, 1), mark (0.92, 0.92, 0.86, 1), source (0.96, 0.78, 0.46, 1), shell (0.46, 0.72, 0.96, 1), node (1.00,
    /// 0.98, 0.86, 1). Every channel in 0 … 1. Exact; cost O(1); deterministic.
    public nonisolated static func color(_ role: WavefrontColorRole) -> Vec4 {
        switch role {
        case .ground:
            return Vec4(0.18, 0.20, 0.26, 1)
        case .rock:
            return Vec4(0.40, 0.38, 0.36, 1)
        case .mark:
            return Vec4(0.92, 0.92, 0.86, 1)
        case .source:
            return Vec4(0.96, 0.78, 0.46, 1)
        case .shell:
            return Vec4(0.46, 0.72, 0.96, 1)
        case .node:
            return Vec4(1.00, 0.98, 0.86, 1)
        }
    }

    // MARK: RenderScene

    /// Clears an earlier failure (a new context is a new attempt) and observes the memory warning. The renderers are
    /// built on the first frame. Never throws: a failure is recorded in `failureReason`. Cost: O(1).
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
            let camera: OrbitCamera = self.camera ?? WavefrontWeaverSceneCompiler.camera(snapshot)
            let table: [WavefrontPartKey: Vec4] = colors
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

    /// Hands the snapshot's parts, in draw order (the snapshot's order), and their role colours to the shared
    /// drawing. No GL call.
    private func hand(_ snapshot: WavefrontSceneSnapshot) {
        var keyed: [(key: WavefrontPartKey, mesh: Mesh)] = []
        var table: [WavefrontPartKey: Vec4] = [:]
        keyed.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: WavefrontPartKey = WavefrontPartKey(kind: part.kind, index: part.index)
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
