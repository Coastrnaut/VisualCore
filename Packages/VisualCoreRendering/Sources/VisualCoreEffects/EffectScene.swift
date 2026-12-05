// EffectScene.swift — wraps any RenderScene with an effect graph (feature 005 T-F415; FR-F410, FR-F411).
// The content renders into a pooled-size scene target, the graph runs over it, and the result is
// copied to the window. With `reduceFlashing` the flash limiter is appended as the final pass.
// Feature 207 R02-F07 T-R02F07-005: for a graph with an `emissive` pass the limiter measures linear light.
import CVisualCoreGL
import VisualCoreEffectsGraph
import VisualCoreRendering

/// A RenderScene wrapper that renders `content` off-screen, runs an effect graph over it and copies the result to the host framebuffer (main thread only).
@MainActor
public final class EffectScene: RenderScene {
    /// Pass id and output name of the appended Reduce-Flashing limiter pass.
    public static let flashLimitPassID = "__flashLimit"

    /// The wrapped scene; its setup, resize, render and teardown are forwarded.
    public let content: RenderScene
    /// The app's effect graph; assigning it rebuilds the renderer on the next frame.
    public var graph: EffectGraphDescription { didSet { rebuildPending = true } }
    /// Appends the Reduce-Flashing limiter (FR-F409) as the final pass.
    public var reduceFlashing = false { didSet { if reduceFlashing != oldValue { rebuildPending = true } } }
    /// When true, the content renders straight into the host framebuffer: the graph and limiter are skipped and the
    /// renderer keeps its state (feature 016 T-A01-502). Use it when no effect is wanted, or for still exports that
    /// must not be limited.
    public var bypassEffects = false
    /// Maximum change of displayed mean luminance per second; a change rebuilds the graph (FR-F409).
    public var flashLimitPerSecond = 0.3 { didSet { if flashLimitPerSecond != oldValue, reduceFlashing { rebuildPending = true } } }
    /// The last graph-build, render or scene-target error; cleared when the renderer rebuilds successfully.
    public private(set) var lastError: Error?
    /// The current effect renderer; nil before the first frame or when the effective graph failed to build.
    public private(set) var renderer: EffectRenderer?

    private var sceneTarget: RenderTarget?
    private var present: ShaderProgram?
    private var rebuildPending = true
    /// The registry of the last `setup`, so that a memory warning can release the targets outside a frame
    /// (R03-G05-05 T-R03G0505-041).
    private weak var registry: ResourceRegistry?
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()

    /// True while the scene holds an effect renderer or its scene target (the glow and blur targets live in the
    /// renderer). `releaseTargets()` and a memory warning make it false; the next frame rebuilds both. Cost: O(1).
    public var holdsTargets: Bool { sceneTarget != nil || renderer != nil }

    /// Releases the effect renderer (with its pass targets) and the scene target to save memory; the present program
    /// and the content stay. The next frame recreates them at the current size and rebuilds the graph, so the picture
    /// is unchanged. Objects of an ended context are only forgotten. Runs on every memory warning between `setup`
    /// and `teardown` (R03-G05-05 T-R03G0505-041). Cost: O(passes).
    public func releaseTargets() {
        renderer?.invalidate()
        renderer = nil
        if let registry, let sceneTarget, sceneTarget.handle.generation == registry.generation {
            registry.release(sceneTarget)
        }
        sceneTarget = nil
        rebuildPending = true
    }

    /// Wraps `content` with `graph`; GPU work starts in `setup`.
    public init(content: RenderScene, graph: EffectGraphDescription) {
        self.content = content
        self.graph = graph
    }

    /// The graph actually run: the app graph plus the limiter when Reduce Flashing is on. When the app graph contains
    /// an `emissive` pass the limiter also gets `linear` = 1, so it measures linear light (feature 207); otherwise its
    /// parameters are only `limit`.
    public var effectiveGraph: EffectGraphDescription {
        guard reduceFlashing else { return graph }
        var g = graph
        var params: [String: [Double]] = ["limit": [flashLimitPerSecond]]
        if graph.passes.contains(where: { $0.type == "emissive" }) { params["linear"] = [1] }
        g.passes.append(EffectPassDescription(id: Self.flashLimitPassID, type: "flashLimit", inputs: ["input": graph.output],
                                              output: Self.flashLimitPassID, params: params))
        g.output = Self.flashLimitPassID
        return g
    }

    /// Sets up the content, compiles the present program and creates the pixel-sized scene target; starts releasing
    /// the targets on memory warnings.
    public func setup(_ context: RenderContext) throws {
        registry = context.resources
        memoryWarnings.start { [weak self] in self?.releaseTargets() }
        try content.setup(context)
        present = try context.resources.program(vertex: EffectShaders.vertex, fragment: EffectShaders.copy)
        rebuildPending = true
        if context.pixelWidth > 0, context.pixelHeight > 0 { try makeSceneTarget(context) }
    }

    /// Recreates the scene target at the new pixel size, invalidates the renderer's GPU state and resizes the content; errors go to `lastError`.
    public func resize(_ context: RenderContext) {
        do { try makeSceneTarget(context) } catch { lastError = error }
        renderer?.invalidate()
        content.resize(context)
    }

    /// Renders content into the scene target, runs the graph (rebuilding it when pending) and draws the output into `context.framebuffer`; with `bypassEffects` the content draws into `context.framebuffer` directly.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        if bypassEffects {
            vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
            vcglViewport(0, 0, GLsizei(context.pixelWidth), GLsizei(context.pixelHeight))
            try content.render(context, frame: frame)
            return
        }
        if sceneTarget == nil { try makeSceneTarget(context) }
        guard let sceneTarget, let present else { return }
        if rebuildPending {
            renderer?.invalidate()
            do {
                renderer = try EffectRenderer(graph: effectiveGraph, registry: context.resources)
                lastError = nil
            } catch {
                renderer = nil
                lastError = error
            }
            rebuildPending = false
        }
        sceneTarget.bind()
        vcglViewport(0, 0, GLsizei(sceneTarget.width), GLsizei(sceneTarget.height))
        // Content that binds `context.framebuffer` itself (the host contract, e.g. a foreign engine) must still land
        // in the scene target (feature 008 T-F706).
        try content.render(context.redirected(to: sceneTarget.handle.name, width: sceneTarget.width, height: sceneTarget.height),
                           frame: frame)
        var output = sceneTarget
        if let renderer {
            do { output = try renderer.render(scene: sceneTarget, time: frame.time, delta: frame.delta) }
            catch { lastError = error }
        }
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), context.framebuffer)
        vcglViewport(0, 0, GLsizei(context.pixelWidth), GLsizei(context.pixelHeight))
        present.use()
        output.bindColor(unit: 0)
        present.set("u_input", Int32(0))
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    /// Stops the memory-warning release, releases the renderer, scene target and present program, then tears down the
    /// content.
    public func teardown(_ context: RenderContext) {
        memoryWarnings.stop()
        renderer?.invalidate()
        renderer = nil
        if let sceneTarget { context.resources.release(sceneTarget) }
        sceneTarget = nil
        if let present { context.resources.release(present) }
        present = nil
        content.teardown(context)
    }

    private func makeSceneTarget(_ context: RenderContext) throws {
        guard context.pixelWidth > 0, context.pixelHeight > 0 else { return }
        if let t = sceneTarget, t.width == context.pixelWidth, t.height == context.pixelHeight { return }
        if let t = sceneTarget { context.resources.release(t) }
        sceneTarget = try context.resources.makeRenderTarget(width: context.pixelWidth, height: context.pixelHeight, label: "effect scene")
    }
}
