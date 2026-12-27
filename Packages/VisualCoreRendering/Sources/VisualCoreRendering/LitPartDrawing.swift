// LitPartDrawing — feature R03-G03-05 T-R03G0305-008 (agent C) (research D3; data-model §LitPart; contracts/look.md
// §Shared VisualCore API). The keyed lit part table that Harmonic Helix (R03-G01-05) and Ripple Clockwork (R03-G02-05)
// each held privately, lifted so Prism Symphony and later lit games share one copy: one `ShaderMeshRenderer` per key
// with the program of its class (`programs(class)`), built only for a new key, a changed mesh or a class the key has
// not had with its present mesh, and one depth-tested opaque draw of the parts, class by class in the caller's order
// (part order within a class), into an owned RGBA8 render target with a 24-bit depth buffer (the window surface and the
// effect scene target carry none), cleared to `clearColor` with depth 1 and depth test LESS; the colour is then blitted
// (nearest) to `context.framebuffer`, as `DepthMeshPass` does. The caller sets every uniform per draw through a closure
// that receives the key, the class and the bound program. No new GLSL.
//
// Translucent classes (R03-G17-05 lift, branch A; specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/
// translucent.md): a class named in `translucentClasses` is drawn with premultiplied alpha, depth test LESS, depth
// writes off and back faces culled, still in the caller's order (`SphereFraming.farToNear(_:eye:)` of VisualCoreScenes
// gives it). The depth mask is written after the part's uniforms closure, so a closure cannot switch the writes on
// again, and is on again after the part. The set is empty by default; then, and for every other class, the GL calls
// are those of the opaque draw above.
//
// GPU ownership mirrors `PartMeshDrawing`: the renderers and the target belong to the context generation that made
// them. `update(_:)` only keeps the parts (no GL call); the next `sync(_:)` (also run by `draw`) forgets objects of an
// ended generation (they died with their context), releases everything once more than `retiredLimit` superseded
// renderers are held (bounded memory), then builds a renderer for every key that is new, whose uploaded mesh differs
// or whose class differs and has no spare, and retires renderers of vanished keys.
//
// Spare renderers (R04-F05 ruling R-reuse, FR-R04F05-013; contract specs/r04-f05-shader-variant-compilation-and-emis/
// contracts/shaders.md §Renderer reuse): when only the class of a part changes, as a highlight or the marks do, the
// replaced renderer is kept as the key's spare for its class and drawn again when that class returns. The way back
// builds nothing and retires nothing, so such changes never lead to the full release above. A changed mesh or a
// vanished key retires the key's renderer together with its spares.
//
// Shared programs: the registry caches programs by source, so every renderer of a class holds the same program and
// `ShaderMeshRenderer.release()` deletes it for all of them. A superseded renderer is therefore kept as a spare or
// retired, never released by itself, so the renderers still drawing keep a live program; spares and retired renderers
// are released together with all others at the next `release()`. `programBuilds` counts the first request of each class
// since the last release (at most one per class between two releases).
//
// Fail closed is the caller's: a build or a draw that throws leaves the renderers already built held and draws
// nothing partial into `context.framebuffer` (the blit is the last step); the caller's `release()` frees every object
// and the caller chooses its fallback. But for the spares the semantics are those of the R03-G02-05 lit table.
import CVisualCoreGL
import VisualCoreMath
import VisualCoreScenes

/// The GLSL ES 3.00 sources of one lit program class: the vertex and fragment stage sources (expanded by the
/// registry, `#include` allowed) and the names under which compile errors are reported.
///
/// Cost: O(1). Deterministic: equal sources give the same cached program.
public struct LitProgramSource: Sendable, Equatable {
    /// The vertex stage source.
    public let vertex: String
    /// The fragment stage source.
    public let fragment: String
    /// The vertex stage name in error messages (default "vertex").
    public let vertexName: String
    /// The fragment stage name in error messages (default "fragment").
    public let fragmentName: String

    /// A program source of `vertex` and `fragment` reported as `vertexName` and `fragmentName`. Cost: O(1).
    public init(vertex: String, fragment: String, vertexName: String = "vertex", fragmentName: String = "fragment") {
        self.vertex = vertex
        self.fragment = fragment
        self.vertexName = vertexName
        self.fragmentName = fragmentName
    }

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes`
    /// (R03-G06-05 T-R03G0605-046). Throws what the expansion throws (an unknown include, a cycle). Cost: O(text).
    public static func expandIncludes(_ source: String, named name: String) throws -> String {
        try ShaderBundle.visualCoreIncludes.expand(source: source, named: name).text
    }

    /// A program source whose fragment has its VisualCore includes expanded (`expandIncludes(_:named:)`); the
    /// unexpanded fragment is kept when the expansion throws, so the compiler reports the problem by name
    /// (R03-G06-05 T-R03G0605-046). The vertex stage is used as given. Cost: O(text). Deterministic.
    public static func expanded(vertex: String, fragment: String, vertexName: String,
                                fragmentName: String) -> LitProgramSource {
        let text: String = (try? expandIncludes(fragment, named: fragmentName)) ?? fragment
        return LitProgramSource(vertex: vertex, fragment: text, vertexName: vertexName, fragmentName: fragmentName)
    }
}

/// One keyed part of a `LitPartDrawing`: its mesh and the program class that shades it.
///
/// Range: `programClass` is the caller's class number (the game uses 0 … 63); it is passed to the drawing's
/// `programs` closure and to the uniforms closure unchanged. Cost: O(1).
public struct LitPart<Key: Hashable & Sendable>: Sendable {
    /// The part's key; a key rebuilds only when its mesh or class changes.
    public let key: Key
    /// The mesh drawn (positions, normals, uvs).
    public let mesh: Mesh
    /// The program class whose program shades the part.
    public let programClass: Int

    /// A part `key` of `mesh` shaded by class `programClass`. Cost: O(1).
    public init(key: Key, mesh: Mesh, programClass: Int) {
        self.key = key
        self.mesh = mesh
        self.programClass = programClass
    }
}

/// The GPU copies of keyed lit parts and their depth-tested draw with one program per class, on the main thread;
/// opaque unless the class is named in `translucentClasses`.
///
/// One `ShaderMeshRenderer` per key is drawn, built lazily on the next `sync(_:)` or `draw` for a new key, a changed
/// mesh or a class that is new to the key's mesh. When only the class changes, the replaced renderer is kept as a spare
/// and drawn again when its class returns; when the mesh changes or the key vanishes, it is retired with its spares.
/// Spares and retired renderers are released together with all others. Memory: at most one renderer per class that a
/// key has had with its present mesh (two with a highlight, up to four where the marks have a variant too).
///
/// The programs are shared through the registry's cache. A program evicted from the cache stays alive for its holders,
/// but one that another holder releases is gone for this drawing too, and its parts and spares then draw nothing. So
/// release the drawing before any other holder of its programs (a `WarmProgramSet`, for example).
///
/// Cost: `update` O(1); `sync` O(parts) plus O(vertices) for each mesh compared and each renderer built; `draw`
/// O(classes in the order × parts) to select, one draw call per part, one clear and one blit. Deterministic: the same
/// parts, order, uniforms and context give the same pixels, whether a renderer was built or was a spare.
@MainActor
public final class LitPartDrawing<Key: Hashable & Sendable> {
    /// The most superseded renderers held before the next sync releases everything and rebuilds every part: 16 (the
    /// same limit as `PartMeshDrawing`).
    public static var retiredLimit: Int { 16 }

    /// The clear colour of the owned target (linear RGBA, 0 … 1); default opaque black (0, 0, 0, 1). Read every draw.
    public var clearColor: Vec4 = Vec4(0, 0, 0, 1)

    /// The program classes drawn translucent (default none): premultiplied alpha (ONE, ONE_MINUS_SRC_ALPHA), depth test
    /// LESS on, depth writes off, back faces culled (counter-clockwise fronts), in the order of `draw`'s `order` and,
    /// within a class, in part order: nothing is sorted here. The fragment writes colour times opacity and the opacity.
    /// Read every draw; changing it rebuilds nothing. With an empty set `draw` makes the same GL calls as before it
    /// existed. Cost: O(1).
    public var translucentClasses: Set<Int> = []

    /// Part renderers built since creation (0 …; never reset). Lets tests prove that an update rebuilds only the
    /// changed parts; a spare drawn again is no build. Cost: O(1).
    public private(set) var partBuilds: Int = 0

    /// Program requests that found no live program of their class since the last release (0 …; never reset): at most
    /// one per class between two releases, so an update that keeps the classes never adds one. Cost: O(1).
    public private(set) var programBuilds: Int = 0

    /// Whether the next `sync(_:)` compares the parts with the built renderers (true after creation, `update`,
    /// `markNeedsSync()`, `release()`, a generation change or a thrown build). Cost: O(1).
    public private(set) var needsSync: Bool = true

    /// The number of part renderers currently drawn (0 … the part count), spares not counted; 0 before the first sync
    /// and after `release()` or a generation change. Cost: O(1).
    public var gpuParts: Int { renderers.count }

    /// The number of retired renderers held until the next release (0 … `retiredLimit` + the parts of one sync and
    /// their spares). Spares are not counted; they join when their key's mesh changes or the key vanishes. Cost: O(1).
    public var retiredCount: Int { retired.count }

    /// Test seam: when set, building a part renderer once `partBuilds` has reached this count throws
    /// `PartMeshInjectedFailure` ("renderer build <n> refused by the test seam"; nil, the default, never refuses).
    /// Cost: O(1).
    public var failAfterBuildsForTesting: Int?

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam (R03-G06-06 T-R03G0606-040): when set, every renderer build throws `PartMeshInjectedFailure` with this
    /// text as its description, before the `failAfterBuildsForTesting` check (nil, the default, never refuses). Lets a
    /// drawing keep its own refusal text, e.g. Harmonic Helix's "program build refused by the test seam". Debug and
    /// automation builds only. Cost: O(1).
    public var refuseBuildsForTesting: String?
    #endif

    private let label: String
    private let programs: (Int) -> LitProgramSource
    private var parts: [LitPart<Key>] = []
    private var renderers: [Key: (renderer: ShaderMeshRenderer, programClass: Int)] = [:]
    /// Renderers kept for the way back: per key the renderers of its other classes, all with the mesh of the key's
    /// current renderer and never of its current class. Bounded by one per class and key.
    private var spares: [Key: [Int: ShaderMeshRenderer]] = [:]
    private var retired: [ShaderMeshRenderer] = []
    private var builtClasses: Set<Int> = []
    private var target: RenderTarget?
    private var registry: ResourceRegistry?
    private var builtGeneration: Int?

    /// An empty drawing whose owned target is labelled `label` and whose class programs come from `programs` (called
    /// on the main thread for every renderer build; it should return the same source for the same class). No GPU
    /// object is made here. Cost: O(1).
    public init(label: String, programs: @escaping (Int) -> LitProgramSource) {
        self.label = label
        self.programs = programs
    }

    /// Replaces the parts; their order is the draw order within a class. The next sync builds only the keys whose mesh
    /// changed or whose class is new to their mesh, draws a spare for a class that returned and retires the keys that
    /// vanished. In a repeated key each occurrence is compared with the one before it: another mesh is a build, another
    /// class with the same mesh a build the first time and a swap after it. Only occurrences of the last one's class
    /// are drawn, with the last renderer. No GL call is made here, so it may be called outside a host callback.
    /// Cost: O(1) now.
    public func update(_ parts: [LitPart<Key>]) {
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
    /// part without a renderer, or whose renderer holds a different mesh or class, gets another one. With the same mesh
    /// it is the key's spare of that class, or a new one when there is none, and the old one becomes the spare of its
    /// own class; with a different mesh it is a new one, and the old one is retired with the key's spares. Renderers of
    /// vanished keys are retired with their spares. Without a pending sync only the first two steps run.
    ///
    /// - Throws: a `ShaderError` (expansion, compile, link) or `ResourceError` (a buffer) from a renderer build, or
    ///   `PartMeshInjectedFailure` from the test seam. A drawn spare is no build and passes the seams. The renderers
    ///   built before the throw and all spares stay held, so the caller's `release()` frees them. Cost: O(parts) plus
    ///   O(vertices) per compared mesh and per build.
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
            let built: (renderer: ShaderMeshRenderer, programClass: Int)? = renderers[part.key]
            let sameMesh: Bool = built.map { $0.renderer.mesh == part.mesh } ?? false
            if let built, sameMesh {
                if built.programClass == part.programClass { continue }
                if let spare: ShaderMeshRenderer = spares[part.key]?.removeValue(forKey: part.programClass) {
                    spares[part.key, default: [:]][built.programClass] = built.renderer
                    renderers[part.key] = (renderer: spare, programClass: part.programClass)
                    continue
                }
            }
            #if DEBUG || VISUALCORE_AUTOMATION
            if let refusal = refuseBuildsForTesting {
                throw PartMeshInjectedFailure(description: refusal)
            }
            #endif
            if let limit = failAfterBuildsForTesting, partBuilds >= limit {
                throw PartMeshInjectedFailure(description: "renderer build \(partBuilds + 1) refused by the test seam")
            }
            let made: ShaderMeshRenderer = try makeRenderer(part, registry: registry)
            partBuilds += 1
            if let built {
                if sameMesh {
                    spares[part.key, default: [:]][built.programClass] = built.renderer
                } else {
                    retired.append(built.renderer)
                    retireSpares(of: part.key)
                }
            }
            renderers[part.key] = (renderer: made, programClass: part.programClass)
        }
        for key in Array(renderers.keys) where !present.contains(key) {
            if let old = renderers.removeValue(forKey: key) { retired.append(old.renderer) }
            retireSpares(of: key)
        }
        needsSync = false
    }

    /// The renderer currently built for `key`, or nil (none yet, vanished, released). Cost: O(1).
    public func renderer(for key: Key) -> ShaderMeshRenderer? {
        renderers[key]?.renderer
    }

    /// The program class of the renderer currently built for `key`, or nil (none built). Cost: O(1).
    public func programClass(for key: Key) -> Int? {
        renderers[key]?.programClass
    }

    /// Syncs with `context.resources`, then clears the owned RGBA8 + depth target (sized to the context, labelled with
    /// the init label) to `clearColor` and depth 1 and draws, for each class in `order` and within it in part order,
    /// every part of that class that has a renderer: opaque, no culling, depth test LESS with depth writes, calling
    /// `uniforms(key, class, program)` on the bound program once per draw. A class absent from `order` is not drawn;
    /// a class repeated in `order` is drawn again. A class in `translucentClasses` is drawn with premultiplied alpha,
    /// back faces culled and depth writes off instead (off after its uniforms closure, on again after each part), at
    /// its place in the same order. Finally the colour is blitted (nearest) to `context.framebuffer`.
    /// Depth test (off), depth mask (on), the framebuffer binding and the viewport are restored also on a throw. A
    /// zero-sized context syncs and draws nothing. With its context current.
    ///
    /// With `syncFirst` false (R03-G06-06 T-R03G0606-040) the leading sync is skipped: for a caller that has just
    /// synced in the same frame (`LitDrawingLifecycle.render` does) and must check the retired limit once per frame,
    /// as Harmonic Helix's own part table did; the parts are then drawn as that sync left them. Default true.
    ///
    /// - Throws: what `sync`, the target allocation (`ResourceError`) or a renderer draw throws; nothing is blitted
    ///   then and the caller releases (fail closed is the caller's). Cost: see the type.
    public func draw(context: RenderContext, order: [Int], syncFirst: Bool = true,
                     uniforms: (Key, Int, ShaderProgram) -> Void) throws {
        if syncFirst { try sync(context.resources) }
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        guard width > 0, height > 0 else { return }
        let target: RenderTarget = try ensureTarget(context.resources, width: width, height: height)
        defer {
            vcglDisable(GLenum(GL_DEPTH_TEST))
            vcglDepthMask(GLboolean(GL_TRUE))
            vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
            vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        }
        target.bind()
        vcglViewport(0, 0, GLsizei(width), GLsizei(height))
        vcglDisable(GLenum(GL_BLEND))
        vcglDisable(GLenum(GL_SCISSOR_TEST))
        vcglDepthMask(GLboolean(GL_TRUE))
        vcglClearColor(GLfloat(clearColor.x), GLfloat(clearColor.y), GLfloat(clearColor.z), GLfloat(clearColor.w))
        vcglClearDepthf(1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT))
        vcglDepthFunc(GLenum(GL_LESS))
        for partClass in order {
            let translucent: Bool = translucentClasses.contains(partClass)
            for part in parts where part.programClass == partClass {
                guard let built = renderers[part.key], built.programClass == partClass else { continue }
                let key: Key = part.key
                try built.renderer.draw(blend: translucent ? .premultipliedAlpha : .opaque, cullBackFaces: translucent,
                                        depthTest: true) { (p: ShaderProgram) in
                    uniforms(key, partClass, p)
                    if translucent { vcglDepthMask(GLboolean(GL_FALSE)) }
                }
                if translucent { vcglDepthMask(GLboolean(GL_TRUE)) }
            }
        }
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglBindFramebuffer(GLenum(GL_READ_FRAMEBUFFER), target.handle.name)
        vcglBindFramebuffer(GLenum(GL_DRAW_FRAMEBUFFER), context.framebuffer)
        vcglBlitFramebuffer(0, 0, GLint(width), GLint(height), 0, 0, GLint(width), GLint(height),
                            GLbitfield(GL_COLOR_BUFFER_BIT), GLenum(GL_NEAREST))
    }

    /// Releases every GPU object held (part renderers with their programs, spares, retired renderers, the owned target)
    /// when their generation is the registry's current one, with that context current; objects of an ended generation
    /// are only forgotten (no GL call). The parts are kept, so the next sync or draw rebuilds them, each in its present
    /// class only, and the next request of each class counts a program build again. Call it before any other holder of
    /// the same programs releases them. Idempotent. Cost: O(parts + spares + retired).
    public func release() {
        if let registry, let builtGeneration, registry.generation == builtGeneration {
            for built in renderers.values { built.renderer.release() }
            for kept in spares.values {
                for renderer in kept.values { renderer.release() }
            }
            for renderer in retired { renderer.release() }
        }
        if let registry, let target, target.handle.generation == registry.generation {
            registry.release(target)
        }
        forget()
    }

    // MARK: Private

    /// A renderer of `part.mesh` with its class's program; counts a program build the first time a class is
    /// requested since the last release.
    private func makeRenderer(_ part: LitPart<Key>, registry: ResourceRegistry) throws -> ShaderMeshRenderer {
        let source: LitProgramSource = programs(part.programClass)
        let made: ShaderMeshRenderer = try ShaderMeshRenderer(
            mesh: part.mesh, vertex: source.vertex, fragment: source.fragment, registry: registry,
            vertexName: source.vertexName, fragmentName: source.fragmentName)
        if builtClasses.insert(part.programClass).inserted { programBuilds += 1 }
        return made
    }

    /// Moves the spares of `key` to the retired renderers, in ascending class order; the registry still holds them. No
    /// GL call. Cost: O(classes of the key).
    private func retireSpares(of key: Key) {
        guard let kept: [Int: ShaderMeshRenderer] = spares.removeValue(forKey: key) else { return }
        for programClass in kept.keys.sorted() {
            if let renderer: ShaderMeshRenderer = kept[programClass] { retired.append(renderer) }
        }
    }

    /// The owned target at `width` × `height` with depth, rebuilt when missing, resized or from another generation
    /// (an old-generation target died with its context and is only forgotten).
    private func ensureTarget(_ registry: ResourceRegistry, width: Int, height: Int) throws -> RenderTarget {
        if let target, target.width == width, target.height == height,
           target.handle.generation == registry.generation {
            return target
        }
        if let target, target.handle.generation == registry.generation { registry.release(target) }
        target = nil
        let made: RenderTarget = try registry.makeRenderTarget(width: width, height: height, format: .rgba8,
                                                               depth: true, label: label)
        target = made
        return made
    }

    /// Drops every GPU reference without a GL call and marks a sync pending.
    private func forget() {
        renderers = [:]
        spares = [:]
        retired = []
        builtClasses = []
        target = nil
        builtGeneration = nil
        needsSync = true
    }
}
