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
//
// R03-G01-07 T-R03G0107-013 (agent C) (FR-R03G0107-007, 009; research D2, D3, D8; contracts/guide.md):
// - `setClues(level:on:)` stores the level and the clue switch. Every part draw writes the four clue uniforms
//   (`HarmonicHelixShaders.setClue`): spiral part s and every ring part i with `level.rings[i].spiral == s` draw
//   `HelixClueSet.clue(spiral: s)` with cell `HelixClueSet.cell(for: level)`; volumes, markers, a ring whose index the
//   level does not carry, and every part while the switch is off or no level is set draw no clue (`u_clueOn = 0`).
//   The switch and the level are forwarded to the unlit fallback as `setClueLightness(_:level:)` (research D3).
// - `setCelebration(factor:)` stores the celebration glow (research D8, amended at analyze): every spiral part draws
//   `u_highlight = max(selection factor, celebration factor)`, so a celebration never dims a selection and a factor of
//   1 restores the R03-G01-06 values exactly.
// Both are uniforms only: nothing is rebuilt, `partBuilds` does not change and no GL call is made when they are set.
//
// R03-G05-05 T-R03G0505-032 (CLAUDE.md rule 13): `passThroughGraph` is the shared `EffectGraphDescription.passThrough`
// (the same value: one `copy` pass "copy" from the scene to "out", version `currentVersion`). The rest of the shared
// glow wiring (`EffectScene.glowWrapped`, `glowGraph`, `applyGlow`) is not adopted: a `HelixGlow` is not a
// `GlowSetting`, its graph has no flash-limit pass under Reduce Flashing, and this presentation forwards
// `reduceFlashing` to the scene's own limiter, whereas the shared wiring keeps that limiter off. The camera preamble
// stays too (T-R03G0505-033): the vertex stage takes `u_model`, `u_view` and `u_projection` separately, not one
// `u_mvp`, and the light uniforms have other names and packing (`u_keyLight`, `u_specular` vec2), so
// `LitProgramUniforms.frame`, `setCamera` and `setLight` would change the GL calls and the shader pins.
#if os(iOS)
import CVisualCoreGL
import Foundation
import HarmonicHelixCore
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

    /// The celebration glow factor of every spiral part (internal; tests), 1 … 2 (1 while nothing is celebrated); set
    /// by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    /// The level whose ring owners and clue cell the clue drawing uses (internal; tests); set by
    /// `setClues(level:on:)`.
    private(set) var clueLevel: HarmonicHelixLevel?

    /// Whether parts draw their clues (internal; tests); set by `setClues(level:on:)`.
    private(set) var cluesOn: Bool = false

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
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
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

    /// The `u_highlight` value of a part draw: for a spiral part, the larger of the selection factor
    /// (`highlightFactor` when its index is `highlightedSpiral`, else 1) and `celebrationFactor`; 1 for every other
    /// part. With no selection and no celebration it is 1 everywhere. Cost: O(1). Deterministic.
    func highlight(kind: HelixPartKind, index: Int) -> Double {
        guard kind == .spiral else { return 1 }
        let selection: Double = (highlightedSpiral == index) ? highlightFactor : 1
        return max(selection, celebrationFactor)
    }

    /// Turns the colour-independent clues on or off for `level` from the next frame on (research D2): spiral s and
    /// its rings draw `HelixClueSet.clue(spiral: s)` at cell `HelixClueSet.cell(for: level)`; volumes and markers
    /// never draw one. A uniform only: nothing is rebuilt and no GL call is made here. The unlit fallback gets the same
    /// switch as its lightness clue (`HarmonicHelixGeometryDrawing.setClueLightness(_:level:)`, research D3).
    ///
    /// Range: `level` nil, or `on` false, draws no clue on any part (fail closed); the level should be the one the
    /// snapshot was compiled from, and a ring index it does not carry draws no clue. Cost: O(1). Deterministic.
    public func setClues(level: HarmonicHelixLevel?, on: Bool) {
        clueLevel = level
        cluesOn = on
        fallback?.setClueLightness(on, level: level)
    }

    /// Sets the celebration glow of every spiral part from the next frame on (research D8): each spiral part writes
    /// `u_highlight = max(selection factor, factor)`, which multiplies its emission as the selection highlight does;
    /// `HelixCelebration.glowFactor(t:reduced:)` supplies the factor frame by frame. A uniform only: nothing is
    /// rebuilt and no GL call is made here. The unlit fallback draws no celebration.
    ///
    /// Range: `factor` is clamped to 1 … 2 (the normal curve peaks at 1.6); a non-finite factor gives 1, and 1
    /// restores the R03-G01-06 picture. Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// The clue of a part draw and its cell (research D2): spiral part s → `HelixClueSet.clue(spiral: s)`; ring part i
    /// → the clue of `clueLevel.rings[i].spiral`; volumes, markers, an unknown ring index and every part while
    /// `cluesOn` is false or `clueLevel` is nil → nil. The cell is `HelixClueSet.cell(for: clueLevel)` (0 without a
    /// level). Cost: O(1). Deterministic.
    func clue(kind: HelixPartKind, index: Int) -> (clue: HelixClue?, cell: Double) {
        guard cluesOn, let level = clueLevel else { return (nil, 0) }
        let cell: Double = HelixClueSet.cell(for: level)
        switch kind {
        case .spiral:
            return (HelixClueSet.clue(spiral: index), cell)
        case .ring:
            guard level.rings.indices.contains(index) else { return (nil, cell) }
            return (HelixClueSet.clue(spiral: level.rings[index].spiral), cell)
        case .volume, .marker:
            return (nil, cell)
        }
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
        memoryWarnings.start { [weak self] in self?.releaseGPU() }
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
        memoryWarnings.stop()
    }

    // MARK: Private

    /// Records `reason`, releases every lit GPU object and sets up the owned unlit drawing on `context`.
    private func startFallback(_ reason: String, context: RenderContext) throws {
        fallbackReason = reason
        releaseLit()
        let unlit: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        unlit.setClueLightness(cluesOn, level: clueLevel)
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
                let partClue: (clue: HelixClue?, cell: Double) = self.clue(kind: part.kind, index: part.index)
                try renderer.draw(blend: .opaque, cullBackFaces: false, depthTest: true) { (p: ShaderProgram) in
                    p.set(HarmonicHelixShaders.modelUniform, matrix4: model)
                    p.set(HarmonicHelixShaders.viewUniform, matrix4: view)
                    p.set(HarmonicHelixShaders.projectionUniform, matrix4: projection)
                    p.set(HarmonicHelixShaders.eyeUniform, eyeFloats)
                    HarmonicHelixShaders.setRole(p, role: role)
                    HarmonicHelixShaders.setLookUniforms(p, look: look)
                    HarmonicHelixShaders.setHighlight(p, factor: highlight)
                    HarmonicHelixShaders.setClue(p, clue: partClue.clue, cell: partClue.cell)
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
    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`, one `copy` pass from "scene" to "out" (T-R03G0505-032). It is valid, so
    /// un-bypassing never runs an invalid graph; it is never run while bypassed. Cost: O(1). Deterministic.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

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
