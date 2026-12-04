// PartMeshDrawing — feature R03-G03-04 T-R03G0304-004 (agent B) (FR-R03G0304-011; SC-R03G0304-006; US5; plan
// §Context lifecycle; research D8 Shared lifts; contracts/scene.md §PartMeshDrawing). The per-part GPU table that
// Ripple Clockwork's geometry drawing (R03-G02-04) held privately, lifted so Prism Symphony and Ripple Clockwork share
// one copy: one `MeshRenderer` per key, rebuilt only for a new key or a changed mesh, and one depth-tested draw of the
// parts in their given order through an owned `DepthMeshPass` (clear colour settable, identity model). No new GLSL.
//
// GPU ownership: the renderers belong to the context generation that made them. `update(_:)` only keeps the keyed
// meshes (no GL call); the next `sync(_:)` (also run by `draw`) forgets objects of an ended generation (they died with
// their context), releases everything once more than `retiredLimit` superseded renderers are held (bounded memory),
// then builds a renderer for every key that is new or whose uploaded mesh differs (equal content is equal mesh
// digest, so this is the digest test without hashing), retiring the old one, and retires renderers of vanished keys.
//
// Shared program: every `MeshRenderer` takes the registry's one cached mesh program, and `MeshRenderer.release()`
// deletes that program for every holder. A superseded renderer is therefore retired, not released, so the renderers
// still drawing keep a live program; retired renderers are released together with all others at the next
// `release()`.
//
// Fail closed is the caller's: a build that throws leaves the renderers already built held, so the caller's
// `release()` frees them and nothing partial is drawn. The semantics are those of the R03-G02-04 table, unchanged.
import VisualCoreMath
import VisualCoreScenes

/// The failure injected by `PartMeshDrawing.failAfterBuildsForTesting`: a renderer build refused by the test seam.
///
/// Its description is "renderer build <n> refused by the test seam", where n is the refused build's 1-based number,
/// exactly as the R03-G02-04 drawing reported it. Cost: O(1). Deterministic.
public struct PartMeshInjectedFailure: Error, CustomStringConvertible, Sendable, Equatable {
    /// The human-readable reason.
    public let description: String

    /// A failure with `description`. Cost: O(1).
    public init(description: String) {
        self.description = description
    }
}

/// The GPU copies of keyed part meshes and their depth-tested draw, on the main thread.
///
/// One `MeshRenderer` per key, built lazily on the next `sync(_:)` or `draw` for a new key or a changed mesh only;
/// superseded renderers are retired and released together. Cost: `update` O(1); `sync` O(parts) plus O(vertices) for
/// each mesh compared and each renderer built; `draw` one draw call per part plus one depth pass (clear, blit).
/// Deterministic: the same parts, colours, matrices and context give the same pixels.
@MainActor
public final class PartMeshDrawing<Key: Hashable & Sendable> {
    /// The most superseded renderers held before the next sync releases everything and rebuilds every part: 16.
    public static var retiredLimit: Int { 16 }

    /// The clear colour of the depth pass (linear RGBA, 0 … 1); default opaque black (0, 0, 0, 1). Read every draw.
    public var clearColor: Vec4 = Vec4(0, 0, 0, 1)

    /// Part renderers built since creation (0 …; never reset). Lets tests prove that an update rebuilds only the
    /// changed parts. Cost: O(1).
    public private(set) var partBuilds: Int = 0

    /// The number of part renderers currently built (0 … the part count); 0 before the first sync and after
    /// `release()` or a generation change. Cost: O(1).
    public var gpuParts: Int { renderers.count }

    /// The number of superseded renderers held until the next release (0 … `retiredLimit` + the parts of one sync).
    /// Cost: O(1).
    public var retiredCount: Int { retired.count }

    /// Whether the next `sync(_:)` compares the parts with the built renderers (true after creation, `update`,
    /// `markNeedsSync()`, `release()`, a generation change or a thrown build). Cost: O(1).
    public private(set) var needsSync: Bool = true

    /// Test seam: when set, building a part renderer once `partBuilds` has reached this count throws
    /// `PartMeshInjectedFailure` (nil, the default, never refuses). Cost: O(1).
    public var failAfterBuildsForTesting: Int?

    private var parts: [(key: Key, mesh: Mesh)] = []
    private var renderers: [Key: MeshRenderer] = [:]
    private var retired: [MeshRenderer] = []
    private var depthPass: DepthMeshPass?
    private var registry: ResourceRegistry?
    private var builtGeneration: Int?

    /// An empty drawing: no parts, no GPU object. Cost: O(1).
    public init() {}

    /// Replaces the keyed meshes; their order is the draw order. The next sync rebuilds only the keys whose mesh
    /// changed and retires the keys that vanished. A repeated key is built and drawn once per occurrence (the last
    /// renderer is kept). No GL call is made here, so it may be called outside a host callback. Cost: O(1) now.
    public func update(_ parts: [(key: Key, mesh: Mesh)]) {
        self.parts = parts
        needsSync = true
    }

    /// Makes the next sync compare the parts with the built renderers again (e.g. on a new context's setup). No GL
    /// call. Cost: O(1).
    public func markNeedsSync() {
        needsSync = true
    }

    /// Brings the renderers in line with the parts for `registry`'s generation, with its context current: objects of
    /// an ended generation are forgotten; more than `retiredLimit` retired renderers release everything; then every
    /// part without a renderer, or whose renderer holds a different mesh, gets a new one (the old one is retired), and
    /// renderers of vanished keys are retired. Without a pending sync only the first two steps run. A build that
    /// throws (a registry or shader error, or `PartMeshInjectedFailure`) leaves the built renderers held, so the
    /// caller's `release()` frees them. Cost: O(parts) plus O(vertices) per compared mesh and per build.
    public func sync(_ registry: ResourceRegistry) throws {
        self.registry = registry
        if let builtGeneration, builtGeneration != registry.generation {
            forget()
        }
        if retired.count > Self.retiredLimit {
            release()
        }
        guard needsSync else { return }
        builtGeneration = registry.generation
        var present: Set<Key> = []
        for part in parts {
            present.insert(part.key)
            if let built = renderers[part.key], built.mesh == part.mesh { continue }
            if let limit = failAfterBuildsForTesting, partBuilds >= limit {
                throw PartMeshInjectedFailure(description: "renderer build \(partBuilds + 1) refused by the test seam")
            }
            let made: MeshRenderer = try MeshRenderer(mesh: part.mesh, registry: registry)
            partBuilds += 1
            if let old = renderers[part.key] { retired.append(old) }
            renderers[part.key] = made
        }
        for key in Array(renderers.keys) where !present.contains(key) {
            if let old = renderers.removeValue(forKey: key) { retired.append(old) }
        }
        needsSync = false
    }

    /// The renderer currently built for `key`, or nil (none yet, vanished, released). Cost: O(1).
    public func renderer(for key: Key) -> MeshRenderer? {
        renderers[key]
    }

    /// Syncs with `context.resources`, then draws every part that has a renderer, in part order, with the identity
    /// model and the straight colour `colors(key)` (RGBA 0 … 1), through the owned `DepthMeshPass` (cleared to
    /// `clearColor` with depth 1, depth test LESS) into `context.framebuffer`. Throws what `sync` or the pass throws;
    /// the caller releases on a throw. With its context current. Cost: one draw per part plus one clear and one blit.
    public func draw(colors: (Key) -> Vec4, view: Mat4, projection: Mat4, fog: MeshFog?,
                     context: RenderContext) throws {
        try sync(context.resources)
        let pass: DepthMeshPass = depthPass ?? DepthMeshPass(registry: context.resources)
        depthPass = pass
        pass.clearColor = clearColor
        var items: [DepthMeshPass.Item] = []
        items.reserveCapacity(parts.count)
        for part in parts {
            guard let renderer = renderers[part.key] else { continue }
            items.append(DepthMeshPass.Item(renderer: renderer, model: .identity, color: colors(part.key)))
        }
        try pass.draw(items, view: view, projection: projection, fog: fog, context: context)
    }

    /// Releases every GPU object held (part renderers, retired renderers, the depth target) when their generation is
    /// the registry's current one, with that context current; objects of an ended generation are only forgotten. The
    /// parts are kept, so the next sync or draw rebuilds them. Idempotent. Cost: O(parts + retired).
    public func release() {
        if let registry, let builtGeneration, registry.generation == builtGeneration {
            for renderer in renderers.values { renderer.release() }
            for renderer in retired { renderer.release() }
            depthPass?.release()
        }
        forget()
    }

    /// Drops every GPU reference without a GL call and marks a sync pending.
    private func forget() {
        renderers = [:]
        retired = []
        depthPass = nil
        builtGeneration = nil
        needsSync = true
    }
}
