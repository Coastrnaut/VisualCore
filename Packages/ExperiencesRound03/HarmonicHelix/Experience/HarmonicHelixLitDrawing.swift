// HarmonicHelixLitDrawing — feature R03-G01-05 T-R03G0105-009 (agent C) (FR-R03G0105-001, 004, 010, 011; research D1,
// D2, D3; plan §Context lifecycle; contracts/look.md). Draws one `HelixSceneSnapshot` lit: one `ShaderMeshRenderer`
// per part with its class's program (`HarmonicHelixShaders`: spiral, ring, matte), into an owned render target with a
// 24-bit depth buffer (the window surface and the effect scene target carry none) cleared black with depth 1, opaque,
// depth test LESS, in the order matte (volumes, markers), spirals, rings; the colour is then blitted (nearest) to
// `context.framebuffer`, as `DepthMeshPass` does. The camera is the given one, or `HelixSceneFraming.camera` of the
// snapshot when none is given. `HarmonicHelixPresentation.scene` wraps the drawing in the shared `EffectScene` with
// the look's glow graph (T-R03G0105-009).
//
// GPU ownership mirrors `HarmonicHelixGeometryDrawing` (R03-G01-04): renderers belong to the context generation that
// made them; they are built lazily on the first frame, after `releaseGPU()` (also run on the system's memory warning,
// observed from `setup` to `teardown`) and after a context loss (old objects are only forgotten). `update(snapshot:)`
// keeps the snapshot; the next frame rebuilds only the parts, keyed by (kind, index), whose mesh changed. `setLook(_:)`
// changes uniforms only.
//
// Shared programs (research D3): the registry caches programs by source, so every renderer of a class holds the same
// program and `ShaderMeshRenderer.release()` deletes it for all of them. A superseded renderer is therefore retired,
// not released; retired renderers are released together with all others at the next `releaseGPU()` or `teardown`,
// and once more than `HarmonicHelixGeometryDrawing.retiredLimit` (16) are held the next frame releases everything and
// rebuilds every part.
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer) or a draw that
// throws sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `HarmonicHelixGeometryDrawing` (the R03-G01-04 unlit drawing) in the same frame; that drawing owns its own objects
// and, if it fails too, draws only the black clear. `render` does not throw. A new context (`setup`) drops the
// fallback and tries the lit path again. Drawing never mutates a Core value.
//
// R03-G01-06 T-R03G0106-018 (agent C) (research D7; contracts/interaction.md): `setHighlight(spiral:factor:)` stores
// the selected spiral and its rim factor; every part draw writes `u_highlight` (the factor on that spiral's parts,
// 1 elsewhere) where the program keeps the uniform. It is a uniform only: nothing is rebuilt, `partBuilds` does not
// change, and with no highlight every draw writes 1, which leaves the R03-G01-05 picture unchanged. The unlit fallback
// draws no highlight.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicHelixScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Harmonic Helix scene snapshot lit by a `HelixLook` through the shared OpenGL ES path with depth testing,
/// on the main thread; falls back to the unlit drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus a clear and a blit. Rebuilds are lazy and limited to changed parts; a look
/// change sets uniforms only. Deterministic: the same snapshot, look, camera, size and context give the same pixels.
@MainActor
public final class HarmonicHelixLitDrawing: RenderScene {
    typealias PartKey = HarmonicHelixGeometryDrawing.PartKey

    /// The failure injected by the test seam.
    struct InjectedFailure: Error, CustomStringConvertible {
        let description: String
    }

    /// Why the unlit drawing draws instead of the lit one; nil while the lit path draws. Set when a program (or
    /// another lit GPU object) cannot be built or a lit draw throws; cleared by the next `setup` (a new context).
    public private(set) var fallbackReason: String?

    /// The camera of every frame; nil frames the snapshot with `HelixSceneFraming.camera` (the stills' camera). The
    /// unlit fallback always uses `HelixSceneFraming.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms the next frame uses.
    public private(set) var look: HelixLook

    /// The highlighted spiral index (internal; tests): parts of kind spiral with this index, nil for none; set by
    /// `setHighlight(spiral:factor:)`.
    private(set) var highlightedSpiral: Int?

    /// The rim factor of the highlighted spiral (internal; tests), 1 … 1.5 (1 while nothing is highlighted).
    private(set) var highlightFactor: Double = 1

    /// The number of lit part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a fallback and before the first frame.
    public var gpuParts: Int { renderers.count }

    /// Test seam (internal): when true, the next renderer build throws as if program creation had failed, so the
    /// drawing takes the fallback path.
    var failProgramForTesting: Bool = false
    /// Lit part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed
    /// parts).
    private(set) var partBuilds: Int = 0
    /// The owned unlit drawing while falling back (internal; tests).
    private(set) var fallback: HarmonicHelixGeometryDrawing?

    private var snapshot: HelixSceneSnapshot
    private var renderers: [PartKey: ShaderMeshRenderer] = [:]
    private var retired: [ShaderMeshRenderer] = []
    private var target: RenderTarget?
    private var registry: ResourceRegistry?
    private var builtGeneration: Int?
    private var needsSync: Bool = true
    private var memoryWarningToken: (any NSObjectProtocol)?
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// The draw order of the part classes: matte (volumes, markers), spirals, rings.
    static let classOrder: [HelixPartClass] = [.matte, .spiral, .ring]

    /// A lit drawing of `snapshot` with `look` through `camera` (nil: `HelixSceneFraming.camera` of each snapshot);
    /// no GPU work happens before the host's `setup` and first frame. Cost: O(1).
    public init(snapshot: HelixSceneSnapshot, look: HelixLook, camera: OrbitCamera? = nil) {
        self.snapshot = snapshot
        self.look = look
        self.camera = camera
    }

    /// Replaces the snapshot; the next frame rebuilds only the parts whose mesh changed (and retires parts that no
    /// longer exist). No GL call is made here. Cost: O(1) now; the next frame compares each part's mesh with the
    /// uploaded one (O(vertices)).
    public func update(snapshot: HelixSceneSnapshot) {
        self.snapshot = snapshot
        needsSync = true
        fallback?.update(snapshot)
    }

    /// Replaces the look; the next frame sets its uniforms. Nothing is rebuilt (tier switches are uniforms, research
    /// D2). Cost: O(1).
    public func setLook(_ look: HelixLook) {
        self.look = look
    }

    /// Highlights the spiral parts with index `spiral` (nil: none) with rim factor `factor` from the next frame on
    /// (research D7: `HelixInputSettings.highlightRim` on the selected spiral). A uniform only: nothing is rebuilt and
    /// no GL call is made here.
    ///
    /// Range: `factor` is clamped to 1 … 1.5; a non-finite factor, or `spiral` nil, gives 1 (no highlight). An index
    /// that no spiral part carries highlights nothing. Cost: O(1). Deterministic.
    public func setHighlight(spiral: Int?, factor: Double) {
        guard let spiral, factor.isFinite else {
            highlightedSpiral = nil
            highlightFactor = 1
            return
        }
        highlightedSpiral = spiral
        highlightFactor = min(max(factor, 1), 1.5)
    }

    /// The `u_highlight` value of a part draw: `highlightFactor` for a spiral part whose index is
    /// `highlightedSpiral`, otherwise 1. Cost: O(1). Deterministic.
    func highlight(kind: HelixPartKind, index: Int) -> Double {
        guard kind == .spiral, let highlightedSpiral, index == highlightedSpiral else { return 1 }
        return highlightFactor
    }

    /// Releases every GPU object the drawing holds (part renderers, retired renderers, the depth target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU snapshot. Objects of an ended context generation
    /// are only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        releaseLit()
        fallback?.releaseGPU()
    }

    // MARK: RenderScene

    /// Records the registry, drops an earlier fallback (a new context is a new attempt) and observes the memory
    /// warning. The renderers are built on the first frame. Never throws.
    public func setup(_ context: RenderContext) throws {
        registry = context.resources
        if let fallback {
            fallback.teardown(context)
            self.fallback = nil
        }
        fallbackReason = nil
        needsSync = true
        observeMemoryWarnings()
    }

    /// Nothing depends on the size: the aspect is read every frame and the depth target follows the context's size.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws the snapshot lit into `context.framebuffer`: the black clear, then matte, spirals and rings with depth
    /// testing, then the colour blit. While falling back, or when a build or draw fails now, the unlit drawing draws
    /// instead. Never throws.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        registry = context.resources
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        if let fallback {
            try fallback.render(context, frame: frame)
            return
        }
        guard context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try syncRenderers(context.resources)
            try drawLit(context)
        } catch {
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            try startFallback("lit: \(error)", context: context)
            try fallback?.render(context, frame: frame)
        }
    }

    /// Releases every GPU object with the context current, tears the fallback down and stops observing the memory
    /// warning.
    public func teardown(_ context: RenderContext) {
        registry = context.resources
        releaseLit()
        fallback?.teardown(context)
        if let memoryWarningToken {
            NotificationCenter.default.removeObserver(memoryWarningToken)
        }
        memoryWarningToken = nil
    }

    // MARK: Private

    /// Records `reason`, releases every lit GPU object and sets up the owned unlit drawing on `context`.
    private func startFallback(_ reason: String, context: RenderContext) throws {
        fallbackReason = reason
        releaseLit()
        let unlit: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        try unlit.setup(context)
        fallback = unlit
    }

    /// Releases (current generation) or forgets (ended generation) every lit renderer and the depth target.
    private func releaseLit() {
        if let registry, let builtGeneration, registry.generation == builtGeneration {
            for renderer in renderers.values { renderer.release() }
            for renderer in retired { renderer.release() }
        }
        if let registry, let target, target.handle.generation == registry.generation {
            registry.release(target)
        }
        renderers = [:]
        retired = []
        target = nil
        builtGeneration = nil
        needsSync = true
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
    /// renderer holds a different mesh, gets a new one with its class's program (the old one is retired), and
    /// renderers of vanished parts are retired. A build that throws leaves the built renderers held, so the fallback
    /// releases them.
    private func syncRenderers(_ registry: ResourceRegistry) throws {
        if let builtGeneration, builtGeneration != registry.generation {
            renderers = [:]
            retired = []
            target = nil
            self.builtGeneration = nil
            needsSync = true
        }
        if retired.count > HarmonicHelixGeometryDrawing.retiredLimit {
            releaseLit()
        }
        guard needsSync else { return }
        builtGeneration = registry.generation
        var present: Set<PartKey> = []
        for part in snapshot.parts {
            let key: PartKey = PartKey(kind: part.kind, index: part.index)
            present.insert(key)
            if let built = renderers[key], built.mesh == part.mesh { continue }
            if failProgramForTesting {
                throw InjectedFailure(description: "program build refused by the test seam")
            }
            let partClass: HelixPartClass = HarmonicHelixShaders.partClass(part.kind)
            let made: ShaderMeshRenderer = try ShaderMeshRenderer(
                mesh: part.mesh, vertex: HarmonicHelixShaders.vertex,
                fragment: HarmonicHelixShaders.expandedFragment(partClass: partClass), registry: registry,
                vertexName: HarmonicHelixShaders.vertexName,
                fragmentName: HarmonicHelixShaders.fragmentName(partClass: partClass))
            partBuilds += 1
            if let old = renderers[key] { retired.append(old) }
            renderers[key] = made
        }
        for key in Array(renderers.keys) where !present.contains(key) {
            if let old = renderers.removeValue(forKey: key) { retired.append(old) }
        }
        needsSync = false
    }

    /// The depth target at `width` × `height`, rebuilt when missing, resized or from another generation.
    private func ensureTarget(_ registry: ResourceRegistry, width: Int, height: Int) throws -> RenderTarget {
        if let target, target.width == width, target.height == height,
           target.handle.generation == registry.generation {
            return target
        }
        if let target, target.handle.generation == registry.generation { registry.release(target) }
        target = nil
        let made: RenderTarget = try registry.makeRenderTarget(width: width, height: height, depth: true,
                                                               label: "harmonic-helix-lit")
        target = made
        return made
    }

    /// Clears the owned depth target black with depth 1, draws every part opaque with depth test LESS in the class
    /// order, and blits the colour to `context.framebuffer`; depth state, framebuffer binding and viewport are
    /// restored even when a draw throws.
    private func drawLit(_ context: RenderContext) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let registry: ResourceRegistry = context.resources
        let target: RenderTarget = try ensureTarget(registry, width: width, height: height)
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
        vcglClearColor(0, 0, 0, 1)
        vcglClearDepthf(1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT))
        vcglDepthFunc(GLenum(GL_LESS))

        let camera: OrbitCamera = self.camera ?? HelixSceneFraming.camera(snapshot)
        let aspect: Double = Double(width) / Double(height)
        let model: [Float] = Mat4.identity.floats
        let view: [Float] = camera.view().floats
        let projection: [Float] = camera.projection(aspect: aspect).floats
        let eye: Vec3 = camera.eye
        let eyeFloats: SIMD3<Float> = SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z))
        let look: HelixLook = self.look
        for partClass in Self.classOrder {
            for part in snapshot.parts where HarmonicHelixShaders.partClass(part.kind) == partClass {
                guard let renderer = renderers[PartKey(kind: part.kind, index: part.index)] else { continue }
                let role: SIMD3<Double> = part.role.linear
                let highlight: Double = self.highlight(kind: part.kind, index: part.index)
                try renderer.draw(blend: .opaque, cullBackFaces: false, depthTest: true) { (p: ShaderProgram) in
                    p.set(HarmonicHelixShaders.modelUniform, matrix4: model)
                    p.set(HarmonicHelixShaders.viewUniform, matrix4: view)
                    p.set(HarmonicHelixShaders.projectionUniform, matrix4: projection)
                    p.set(HarmonicHelixShaders.eyeUniform, eyeFloats)
                    HarmonicHelixShaders.setRole(p, role: role)
                    HarmonicHelixShaders.setLookUniforms(p, look: look)
                    HarmonicHelixShaders.setHighlight(p, factor: highlight)
                }
            }
        }
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglBindFramebuffer(GLenum(GL_READ_FRAMEBUFFER), target.handle.name)
        vcglBindFramebuffer(GLenum(GL_DRAW_FRAMEBUFFER), context.framebuffer)
        vcglBlitFramebuffer(0, 0, GLint(width), GLint(height), 0, 0, GLint(width), GLint(height),
                            GLbitfield(GL_COLOR_BUFFER_BIT), GLenum(GL_NEAREST))
    }
}

/// Builds the presented Harmonic Helix scene: the lit drawing wrapped in the shared `EffectScene` with the look's glow
/// (T-R03G0105-009; contracts/look.md).
@MainActor
public enum HarmonicHelixPresentation {
    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): one `copy` pass from
    /// "scene" to "out". It is valid, so un-bypassing never runs an invalid graph; it is never run while bypassed.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription(
        passes: [EffectPassDescription(id: "copy", type: "copy", inputs: ["input": effectSceneSource],
                                       output: "out")],
        output: "out")

    /// The lit drawing of `snapshot` with `look` through `camera` (nil: `HelixSceneFraming.camera`), wrapped in the
    /// shared `EffectScene` with `look.glowGraph(reduceFlashing:)` (or `passThroughGraph` when the look has no glow);
    /// `bypassEffects` is set when the look has no glow and `reduceFlashing` is forwarded. The drawing is the scene's
    /// `content` (see `litDrawing(of:)`). Cost: O(1); GPU work starts at the host's `setup`.
    public static func scene(snapshot: HelixSceneSnapshot, look: HelixLook, camera: OrbitCamera? = nil,
                             reduceFlashing: Bool) -> EffectScene {
        let lit: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look, camera: camera)
        let effect: EffectScene = EffectScene(content: lit,
                                              graph: look.glowGraph(reduceFlashing: reduceFlashing) ?? passThroughGraph)
        effect.bypassEffects = look.glow == nil
        effect.reduceFlashing = reduceFlashing
        return effect
    }

    /// The lit drawing inside a scene made by `scene(snapshot:look:camera:reduceFlashing:)`; nil for any other scene.
    public static func litDrawing(of scene: EffectScene) -> HarmonicHelixLitDrawing? {
        scene.content as? HarmonicHelixLitDrawing
    }

    /// Switches a scene made by `scene(snapshot:look:camera:reduceFlashing:)` to `look` (a tier step): the drawing's
    /// uniforms, the glow graph (assigned only when it changes, since an assignment rebuilds the effect renderer),
    /// `bypassEffects` and `reduceFlashing`. Nothing else is rebuilt. Cost: O(1).
    public static func apply(_ look: HelixLook, reduceFlashing: Bool, to scene: EffectScene) {
        litDrawing(of: scene)?.setLook(look)
        let graph: EffectGraphDescription = look.glowGraph(reduceFlashing: reduceFlashing) ?? passThroughGraph
        if scene.graph != graph { scene.graph = graph }
        scene.bypassEffects = look.glow == nil
        scene.reduceFlashing = reduceFlashing
    }
}
#endif
