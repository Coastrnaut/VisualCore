// RippleClockworkGeometryDrawing — feature R03-G02-04 T-R03G0204-014 (agent C) (FR-R03G0204-011; SC-R03G0204-006;
// spec §Colour roles; research D6; contracts/scene.md). Draws one `ClockSceneSnapshot` through the shared GL path: one
// `MeshRenderer` per part in its colour role's linear RGBA, drawn by a `DepthMeshPass` (the window surface and the
// offscreen export target carry no depth buffer, so the pass owns a depth target, clears it black with depth 1, draws
// with depth test LESS and copies the colour to the context's framebuffer), through `ClockSceneFraming.camera` at the
// context's aspect. No new GLSL. The shape follows Harmonic Helix's drawing of R03-G01-04.
//
// GPU ownership: the renderers belong to the context generation that made them. They are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (a new generation, whose old objects died with their context and are only
// forgotten). `update(_:)` keeps the snapshot; the next frame rebuilds only the parts, keyed by (kind, index), whose
// mesh differs from the uploaded one (equal content is equal mesh digest, so this is the digest test without
// hashing). A tick change therefore rebuilds only gear rings and the particle marker; path, nodes and volumes stay.
//
// Shared program: every `MeshRenderer` takes the registry's one cached mesh program, and `MeshRenderer.release()`
// deletes that program for every holder. A superseded renderer is therefore retired, not released, so the renderers
// still drawing keep a live program; retired renderers are released together with all others at the next
// `releaseGPU()` or `teardown`, and once more than `retiredLimit` are held the next frame releases everything and
// rebuilds every part (bounded memory).
//
// Fail closed: a forced setup failure, a renderer that cannot be built or a draw that throws sets `failureReason`,
// releases every GPU object and from then on draws only the black clear colour (nothing partial); `render` does not
// throw, so the host keeps presenting frames. A new context (`setup`) clears the reason and tries again.
//
// The lightness clue of the fallback — feature R03-G02-07 T-R03G0207-020 (agent G) (FR-R03G0207-009; US4; research
// D5; contracts/guide.md §iOS), as Harmonic Helix's R03-G01-07 fallback: `setClueLightness(_:level:)` switches it.
// While on, the flat colour of every node, of every capsule and of every gear that has a clue
// (`ClockClueSet.clue(kind: .gear, index:level:)` non-nil: the gear a dial drives) is its role colour scaled to the
// relative luminance `ClockClueSet.fallbackLuminance(kind)` (nodes 0.55, dial gears 0.30, capsules 0.12), so goal,
// hazard and dial gears read apart in greyscale; the path, the particle and gears without a clue keep their colours.
// While off, every colour is exactly `color(_:)` of R03-G02-04. The colour is a per-draw value of the shared mesh
// program, so switching rebuilds nothing: the next frame uses the new colours, and `partBuilds` does not change.
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Ripple Clockwork scene snapshot through the shared OpenGL ES path with depth testing, on the main thread.
///
/// Cost per frame: one draw per part plus one depth pass (clear, blit). Rebuilds are lazy and limited to changed parts.
/// Deterministic: the same snapshot, size and context give the same pixels.
@MainActor
public final class RippleClockworkGeometryDrawing: RenderScene {
    /// A part's identity across snapshots: its kind and its index within the kind.
    struct PartKey: Hashable {
        let kind: ClockPartKind
        let index: Int
    }

    /// The failure injected by the test seams.
    struct InjectedFailure: Error, CustomStringConvertible {
        let description: String
    }

    /// The most superseded renderers held before the next frame releases everything and rebuilds every part.
    static let retiredLimit: Int = 16

    /// Why the drawing shows only the clear colour; nil while it draws the scene. Set by a failed setup, renderer
    /// build or draw; cleared by the next `setup` (a new context).
    public private(set) var failureReason: String?

    /// The number of part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a failure and before the first frame. Cost: O(1).
    public var gpuParts: Int { renderers.count }

    /// Test seam (internal): when true, `setup` records a failure instead of preparing the drawing.
    var failSetupForTesting: Bool = false
    /// Test seam (internal): when set, building the part renderer after this many builds in total throws.
    var failAfterBuildsForTesting: Int?
    /// Part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed parts).
    private(set) var partBuilds: Int = 0
    /// Whether the lightness clue is on (internal; tests); set by `setClueLightness(_:level:)`.
    private(set) var clueLightness: Bool = false
    /// The level whose dial gears the lightness clue scales (internal; tests); set by `setClueLightness(_:level:)`.
    private(set) var clueLevel: RippleClockworkLevel?

    private var snapshot: ClockSceneSnapshot
    private var renderers: [PartKey: MeshRenderer] = [:]
    private var retired: [MeshRenderer] = []
    private var depthPass: DepthMeshPass?
    private var registry: ResourceRegistry?
    private var builtGeneration: Int?
    private var needsSync: Bool = true
    private var memoryWarningToken: (any NSObjectProtocol)?
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame. Cost: O(1).
    public init(snapshot: ClockSceneSnapshot) {
        self.snapshot = snapshot
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (and drops parts that no longer
    /// exist). No GL call is made here, so it may be called outside a host callback. Cost: O(1) now; the next frame
    /// compares each part's mesh with the uploaded one (O(vertices)). Deterministic.
    public func update(_ snapshot: ClockSceneSnapshot) {
        self.snapshot = snapshot
        needsSync = true
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target); the next
    /// frame rebuilds them from the CPU scene. Objects of an ended context generation are only forgotten. Also run on
    /// the system's memory warning between `setup` and `teardown`. Idempotent. Cost: O(parts).
    public func releaseGPU() {
        if let registry, let builtGeneration, registry.generation == builtGeneration {
            for renderer in renderers.values { renderer.release() }
            for renderer in retired { renderer.release() }
            depthPass?.release()
        }
        renderers = [:]
        retired = []
        depthPass = nil
        builtGeneration = nil
        needsSync = true
    }

    /// The linear RGBA of a colour role (spec §Colour roles): path (0.20, 0.85, 1.00, 1), gear (1.00, 0.80, 0.25, 1),
    /// node (0.30, 1.00, 0.55, 1), volume (0.60, 0.12, 0.12, 1), particle (0.95, 0.95, 0.95, 1). Exact; cost O(1).
    public static func color(_ role: ClockColorRole) -> Vec4 {
        switch role {
        case .path:
            return Vec4(0.20, 0.85, 1.00, 1)
        case .gear:
            return Vec4(1.00, 0.80, 0.25, 1)
        case .node:
            return Vec4(0.30, 1.00, 0.55, 1)
        case .volume:
            return Vec4(0.60, 0.12, 0.12, 1)
        case .particle:
            return Vec4(0.95, 0.95, 0.95, 1)
        }
    }

    /// Turns the lightness clue of the fallback on or off from the next frame on (research D5; see the file header).
    /// `level` names the gears a dial drives; without it (the one-argument form) nodes and capsules are still scaled
    /// and every gear keeps the gear colour, so no gear claims a dial it cannot prove. Nothing is rebuilt and no GL
    /// call is made here. Off gives exactly the R03-G02-04 colours. Cost: O(1). Deterministic.
    public func setClueLightness(_ on: Bool, level: RippleClockworkLevel? = nil) {
        clueLightness = on
        clueLevel = level
    }

    /// The flat colour of `part` in the next frame: `color(part.role)`, or with the lightness clue on, that colour
    /// scaled to `ClockClueSet.fallbackLuminance(part.kind)` for a node, a capsule, or a gear with a clue in
    /// `clueLevel`. Cost: O(1). Deterministic.
    func color(of part: ClockScenePart) -> Vec4 {
        let base: Vec4 = Self.color(part.role)
        guard clueLightness, let luminance = ClockClueSet.fallbackLuminance(part.kind) else { return base }
        if part.kind == .gear {
            guard let clueLevel, ClockClueSet.clue(kind: .gear, index: part.index, level: clueLevel) != nil else {
                return base
            }
        }
        return Self.lightness(base, luminance: luminance)
    }

    /// `color`'s RGB scaled so its relative luminance 0.2126 r + 0.7152 g + 0.0722 b equals `luminance`, each channel
    /// then clamped to 0 … 1 (no role needs the clamp: every target is below the role's own luminance: node 0.82 →
    /// 0.55, gear 0.80 → 0.30, volume 0.22 → 0.12); alpha is kept. A colour of luminance ≤ 0, or a target that is not
    /// finite and non-negative, returns `color` unchanged (fail closed). Cost: O(1). Deterministic.
    static func lightness(_ color: Vec4, luminance: Double) -> Vec4 {
        let current: Double = 0.2126 * color.x + 0.7152 * color.y + 0.0722 * color.z
        guard current > 0, luminance.isFinite, luminance >= 0 else { return color }
        let scale: Double = luminance / current
        func channel(_ value: Double) -> Double { min(max(value * scale, 0), 1) }
        return Vec4(channel(color.x), channel(color.y), channel(color.z), color.w)
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: ClockPartKind, _ index: Int) -> MeshRenderer? {
        renderers[PartKey(kind: kind, index: index)]
    }

    // MARK: RenderScene

    /// Records the registry, clears an earlier failure (a new context is a new attempt) and observes the memory
    /// warning. The renderers are built on the first frame. Never throws: a failure is recorded in `failureReason`.
    public func setup(_ context: RenderContext) throws {
        registry = context.resources
        failureReason = nil
        needsSync = true
        observeMemoryWarnings()
        if failSetupForTesting {
            fail("setup: forced failure (test seam)")
        }
    }

    /// Nothing depends on the size: the aspect is read every frame and the depth pass follows the context's size.
    public func resize(_ context: RenderContext) {}

    /// Draws the snapshot into `context.framebuffer`: the black clear, then every part with depth testing. After a
    /// failure, or when a build or draw fails now, only the black clear is drawn. Never throws in practice.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        registry = context.resources
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        guard failureReason == nil, context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try syncRenderers(context.resources)
            let pass: DepthMeshPass = depthPass ?? DepthMeshPass(registry: context.resources)
            depthPass = pass
            pass.clearColor = Vec4(0, 0, 0, 1)
            var items: [DepthMeshPass.Item] = []
            items.reserveCapacity(snapshot.parts.count)
            for part in snapshot.parts {
                guard let renderer = renderers[PartKey(kind: part.kind, index: part.index)] else { continue }
                items.append(DepthMeshPass.Item(renderer: renderer, model: .identity, color: color(of: part)))
            }
            let aspect: Double = Double(context.pixelWidth) / Double(context.pixelHeight)
            let camera: OrbitCamera = ClockSceneFraming.camera(snapshot)
            try pass.draw(items, view: camera.view(), projection: camera.projection(aspect: aspect), fog: nil,
                          context: context)
        } catch {
            fail("draw: \(error)")
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            try clearScene.render(context, frame: frame)
        }
    }

    /// Releases every GPU object with the context current and stops observing the memory warning.
    public func teardown(_ context: RenderContext) {
        registry = context.resources
        releaseGPU()
        if let memoryWarningToken {
            NotificationCenter.default.removeObserver(memoryWarningToken)
        }
        memoryWarningToken = nil
    }

    // MARK: Private

    /// Records `reason` and releases every GPU object, so nothing partial is ever drawn.
    private func fail(_ reason: String) {
        failureReason = reason
        releaseGPU()
    }

    private func observeMemoryWarnings() {
        guard memoryWarningToken == nil else { return }
        memoryWarningToken = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.releaseGPU()
            }
        }
    }

    /// Brings the renderers in line with the snapshot for `registry`'s generation: objects of an ended generation are
    /// forgotten; too many retired renderers release everything; then every part without a renderer, or whose
    /// renderer holds a different mesh, gets a new one (the old one is retired), and renderers of vanished parts are
    /// retired. A build that throws leaves the already built renderers held, so `fail` releases them.
    private func syncRenderers(_ registry: ResourceRegistry) throws {
        if let builtGeneration, builtGeneration != registry.generation {
            renderers = [:]
            retired = []
            depthPass = nil
            self.builtGeneration = nil
            needsSync = true
        }
        if retired.count > Self.retiredLimit {
            releaseGPU()
        }
        guard needsSync else { return }
        builtGeneration = registry.generation
        var present: Set<PartKey> = []
        for part in snapshot.parts {
            let key: PartKey = PartKey(kind: part.kind, index: part.index)
            present.insert(key)
            if let built = renderers[key], built.mesh == part.mesh { continue }
            if let limit = failAfterBuildsForTesting, partBuilds >= limit {
                throw InjectedFailure(description: "renderer build \(partBuilds + 1) refused by the test seam")
            }
            let made: MeshRenderer = try MeshRenderer(mesh: part.mesh, registry: registry)
            partBuilds += 1
            if let old = renderers[key] { retired.append(old) }
            renderers[key] = made
        }
        for key in Array(renderers.keys) where !present.contains(key) {
            if let old = renderers.removeValue(forKey: key) { retired.append(old) }
        }
        needsSync = false
    }
}
#endif
