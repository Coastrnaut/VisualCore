// HarmonicHelixGeometryDrawing — feature R03-G01-04 T-R03G0104-014 (agent C) (FR-R03G0104-011; SC-R03G0104-006;
// spec §Colour roles; research D5; contracts/scene.md). Draws one `HelixSceneSnapshot` through the shared GL path: one
// `MeshRenderer` per part in its colour role's linear RGBA, drawn with `MeshRenderer.draw(model: .identity, view:,
// projection:, color:, fog: nil)` by a `DepthMeshPass` (the window surface and the offscreen export target carry no
// depth buffer, so the pass owns a depth target, clears it black with depth 1, draws with depth test LESS and copies
// the colour to the context's framebuffer), through `HelixSceneFraming.camera` at the context's aspect. No new GLSL.
//
// GPU ownership: the renderers belong to the context generation that made them. They are built lazily on the first
// frame, after `releaseGPU()` (also run on `UIApplication.didReceiveMemoryWarningNotification`, observed from `setup`
// to `teardown`) and after a context loss (a new generation, whose old objects died with their context and are only
// forgotten). `update(_:)` keeps the snapshot; the next frame rebuilds only the parts, keyed by (kind, index), whose
// mesh differs from the uploaded one (equal content is equal digest, so this is the digest test without hashing).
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
// R03-G01-07 T-R03G0107-014 (agent C) (FR-R03G0107-007; research D3; contracts/guide.md): the lightness clue of the
// fallback. `setClueLightness(_:level:)` switches it: while on, the flat colour of spiral s and of every ring owned by
// spiral s (`level.rings[i].spiral`) is its role colour scaled to the relative luminance
// `HelixClueSet.fallbackLuminance(spiral: s)` (0.12, 0.30, 0.55), so ownership reads in greyscale; volumes and markers
// keep their colours. While off, every colour is exactly `color(_:)` of R03-G01-04. The colour is a per-draw value of
// the shared mesh program, so switching rebuilds nothing: the next frame (the host draws every frame) uses the new
// colours, and `partBuilds` does not change.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import HarmonicHelixScene
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Harmonic Helix scene snapshot through the shared OpenGL ES path with depth testing, on the main thread.
///
/// Cost per frame: one draw per part plus one depth pass (clear, blit). Rebuilds are lazy and limited to changed parts.
/// Deterministic: the same snapshot, size and context give the same pixels.
@MainActor
public final class HarmonicHelixGeometryDrawing: RenderScene {
    /// A part's identity across snapshots: its kind and its index within the kind.
    struct PartKey: Hashable {
        let kind: HelixPartKind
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
    /// `teardown` or a failure and before the first frame.
    public var gpuParts: Int { renderers.count }

    /// Test seam (internal): when true, `setup` records a failure instead of preparing the drawing.
    var failSetupForTesting: Bool = false
    /// Test seam (internal): when set, building the part renderer after this many builds in total throws.
    var failAfterBuildsForTesting: Int?
    /// Part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed parts).
    private(set) var partBuilds: Int = 0
    /// Whether the lightness clue is on (internal; tests); set by `setClueLightness(_:level:)`.
    private(set) var clueLightness: Bool = false
    /// The owning spiral of each ring index (internal; tests), from the level given to `setClueLightness(_:level:)`;
    /// empty without a level.
    private(set) var ringSpirals: [Int] = []

    private var snapshot: HelixSceneSnapshot
    private var renderers: [PartKey: MeshRenderer] = [:]
    private var retired: [MeshRenderer] = []
    private var depthPass: DepthMeshPass?
    private var registry: ResourceRegistry?
    private var builtGeneration: Int?
    private var needsSync: Bool = true
    private var memoryWarningToken: (any NSObjectProtocol)?
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A drawing of `snapshot`; no GPU work happens before the host's `setup` and first frame. Cost: O(1).
    public init(snapshot: HelixSceneSnapshot) {
        self.snapshot = snapshot
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (and drops parts that no longer
    /// exist). No GL call is made here, so it may be called outside a host callback. Cost: O(1) now; the next frame
    /// compares each part's mesh with the uploaded one (O(vertices)).
    public func update(_ snapshot: HelixSceneSnapshot) {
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

    /// The linear RGBA of a colour role (spec §Colour roles): spiral 0 (0.20, 0.85, 1.00, 1), spiral 1 (1.00, 0.30,
    /// 0.85, 1), spiral 2 (1.00, 0.80, 0.25, 1), ring (0.95, 0.95, 0.95, 1), volume (0.60, 0.12, 0.12, 1), marker
    /// (0.95, 0.95, 0.95, 1). A spiral index outside 0 … 2 is clamped into it. Exact; cost O(1).
    public static func color(_ role: HelixColorRole) -> Vec4 {
        switch role {
        case .spiral(let index):
            switch min(max(index, 0), 2) {
            case 0: return Vec4(0.20, 0.85, 1.00, 1)
            case 1: return Vec4(1.00, 0.30, 0.85, 1)
            default: return Vec4(1.00, 0.80, 0.25, 1)
            }
        case .ring:
            return Vec4(0.95, 0.95, 0.95, 1)
        case .volume:
            return Vec4(0.60, 0.12, 0.12, 1)
        case .marker:
            return Vec4(0.95, 0.95, 0.95, 1)
        }
    }

    /// Turns the lightness clue of the fallback on or off from the next frame on (research D3; see the file header).
    /// `level` names each ring's owning spiral; without it (the contract's one-argument form) spirals are still
    /// scaled and rings keep the ring colour, so nothing claims an owner it cannot prove. Nothing is rebuilt and no
    /// GL call is made here. Off gives exactly the R03-G01-04 colours. Cost: O(rings). Deterministic.
    public func setClueLightness(_ on: Bool, level: HarmonicHelixLevel? = nil) {
        clueLightness = on
        ringSpirals = level?.rings.map(\.spiral) ?? []
    }

    /// The flat colour of `part` in the next frame: `color(part.role)`, or with the lightness clue on, the
    /// lightness colour of the owning spiral for a spiral part (its index) or a ring part (`ringSpirals[index]`, when
    /// known). Cost: O(1). Deterministic.
    func color(of part: HelixScenePart) -> Vec4 {
        let base: Vec4 = Self.color(part.role)
        guard clueLightness else { return base }
        switch part.kind {
        case .spiral:
            return Self.lightness(base, luminance: HelixClueSet.fallbackLuminance(spiral: part.index))
        case .ring:
            guard ringSpirals.indices.contains(part.index) else { return base }
            return Self.lightness(base, luminance: HelixClueSet.fallbackLuminance(spiral: ringSpirals[part.index]))
        case .volume, .marker:
            return base
        }
    }

    /// `color`'s RGB scaled so its relative luminance 0.2126 r + 0.7152 g + 0.0722 b equals `luminance`, each channel
    /// then clamped to 0 … 1 (no role needs the clamp: every target is below the role's own luminance); alpha is
    /// kept. A colour of luminance ≤ 0, or a target that is not finite, returns `color` unchanged (fail closed).
    /// Cost: O(1). Deterministic.
    static func lightness(_ color: Vec4, luminance: Double) -> Vec4 {
        let current: Double = 0.2126 * color.x + 0.7152 * color.y + 0.0722 * color.z
        guard current > 0, luminance.isFinite, luminance >= 0 else { return color }
        let scale: Double = luminance / current
        func channel(_ value: Double) -> Double { min(max(value * scale, 0), 1) }
        return Vec4(channel(color.x), channel(color.y), channel(color.z), color.w)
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
    /// failure, or when a build or draw fails now, only the black clear is drawn. Never throws.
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
            let camera: OrbitCamera = HelixSceneFraming.camera(snapshot)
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
