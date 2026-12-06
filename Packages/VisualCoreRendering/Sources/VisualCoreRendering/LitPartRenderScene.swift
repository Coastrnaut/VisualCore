// LitPartRenderScene — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13). The glue that every lit drawing built on
// `LitPartDrawing` and `LitDrawingLifecycle` repeated (Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago,
// Prism Symphony; since this task Harmonic Helix too): the forwarded test switches and build counters, and the
// `RenderScene` methods that only hand `setup`, `resize`, `render` and `teardown` to the shared lifecycle. A drawing
// conforms by naming its lifecycle, its drawn content, how its unlit scene is made, how a lit frame is drawn and what
// its memory warning releases; the protocol extension supplies the rest with the exact calls the copies made, so every
// GL call, fallback reason, lit still and golden frame stays unchanged.
//
// The lifecycle is reached through `LitLifecycleControl`, a key-free view of `LitDrawingLifecycle<Key, Fallback>`, so a
// public drawing can keep its part key type internal (a public protocol requirement cannot name an internal type).
import Foundation

/// A key-free view of a `LitDrawingLifecycle<Key, Fallback>`: its fallback, its reason, its seams, its parts' counters
/// and its three lifecycle steps. `LitDrawingLifecycle` is the only conformer the package provides.
///
/// Cost: every member is O(1) besides the steps, which cost what `LitDrawingLifecycle` documents.
@MainActor
public protocol LitLifecycleControl<Fallback>: AnyObject {
    /// The unlit scene type the lifecycle falls back to.
    associatedtype Fallback: RenderScene

    /// The owned unlit scene while falling back; nil while the lit path draws.
    var fallback: Fallback? { get }
    /// Why the unlit scene (or the black clear) draws instead of the lit path; nil while the lit path draws.
    var fallbackReason: String? { get }
    /// Test seam: when true, `setup` starts the fallback as if a program had failed.
    var failSetupForTesting: Bool { get set }
    /// Test seam of the parts: building a renderer once this many were built throws (nil never refuses).
    var failAfterBuildsForTesting: Int? { get set }
    /// True between `setup` and `teardown`.
    var isObservingMemoryWarnings: Bool { get }
    /// The number of part renderers currently built (0 … the part count).
    var gpuParts: Int { get }
    /// Part renderers built since creation (0 …; never reset).
    var partBuilds: Int { get }
    /// Program requests that found no live program of their class since the last release (0 …; never reset).
    var programBuilds: Int { get }
    /// The superseded renderers held until the next release.
    var retiredCount: Int { get }

    /// The `RenderScene.setup` step (see `LitDrawingLifecycle.setup(_:unlit:onMemoryWarning:)`).
    func setup(_ context: RenderContext, unlit: () -> Fallback?, onMemoryWarning: @escaping @MainActor () -> Void)
    /// The `RenderScene.render` step (see `LitDrawingLifecycle.render(_:frame:content:unlit:drawLit:)`).
    /// - Throws: only what the fallback's or the clear's `render` throws.
    func render<Content>(_ context: RenderContext, frame: FrameInfo, content: Content?, unlit: () -> Fallback?,
                         drawLit: (RenderContext, Content) throws -> Void) throws
    /// The `RenderScene.teardown` step (see `LitDrawingLifecycle.teardown(_:)`).
    func teardown(_ context: RenderContext)
}

extension LitDrawingLifecycle: LitLifecycleControl {
    /// The parts' seam `LitPartDrawing.failAfterBuildsForTesting` (read and written through). Cost: O(1).
    public var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }

    /// The parts' `LitPartDrawing.gpuParts`. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// The parts' `LitPartDrawing.partBuilds`. Cost: O(1).
    public var partBuilds: Int { parts.partBuilds }

    /// The parts' `LitPartDrawing.programBuilds`. Cost: O(1).
    public var programBuilds: Int { parts.programBuilds }

    /// The parts' `LitPartDrawing.retiredCount`. Cost: O(1).
    public var retiredCount: Int { parts.retiredCount }
}

/// A lit drawing that draws through a `LitPartDrawing` inside a `LitDrawingLifecycle` and falls back to an owned unlit
/// scene of type `UnlitScene`, on the main thread.
///
/// Conformers supply `litLifecycle` (their lifecycle), `litContent` (what a lit frame draws; nil draws the black
/// clear), `unlitDrawing()` (the unlit scene the lifecycle sets up when the lit path fails; nil keeps none),
/// `drawLit(_:content:)` (one lit frame, after the lifecycle synced the parts) and `releaseGPU()` (what the memory
/// warning releases). The extension supplies the `RenderScene` methods and the forwarded switches and counters.
///
/// Cost: the extension's members are O(1) besides the lifecycle steps. Deterministic: no time, no randomness.
@MainActor
public protocol LitPartRenderScene: RenderScene {
    /// The unlit scene the drawing falls back to.
    associatedtype UnlitScene: RenderScene
    /// The value a lit frame draws (a snapshot).
    associatedtype LitContent

    /// The drawing's shared lifecycle (one instance for the drawing's life).
    var litLifecycle: any LitLifecycleControl<UnlitScene> { get }
    /// What the next lit frame draws; nil draws the black clear.
    var litContent: LitContent? { get }
    /// A new unlit scene of the current content for the lifecycle to set up; nil keeps no fallback (black clear).
    func unlitDrawing() -> UnlitScene?
    /// Draws one lit frame of `content` into `context.framebuffer`; called by the lifecycle after it synced the parts,
    /// with the context current. Not meant to be called directly.
    /// - Throws: a build, allocation or draw failure; the lifecycle then falls back in the same frame.
    func drawLit(_ context: RenderContext, content: LitContent) throws
    /// Releases every GPU object of the drawing (lit parts and the fallback's); run on the memory warning between
    /// `setup` and `teardown`.
    func releaseGPU()
}

extension LitPartRenderScene {
    /// Why the unlit scene (or the black clear) draws instead of the lit one; nil while the lit path draws. Set when a
    /// program (or another lit GPU object) cannot be built, a lit draw throws or the setup seam is on; cleared by the
    /// next `setup` (a new context). Cost: O(1).
    public var fallbackReason: String? { litLifecycle.fallbackReason }

    /// The owned unlit scene while falling back; nil while the lit path draws. Cost: O(1).
    public var fallback: UnlitScene? { litLifecycle.fallback }

    /// The number of lit renderers currently built (0 … the handed part count); 0 after `releaseGPU()`, `teardown` or
    /// a fallback and before the first frame. Cost: O(1).
    public var gpuParts: Int { litLifecycle.gpuParts }

    /// Lit renderers built since creation (0 …; never reset): lets tests prove that an update rebuilds only the
    /// changed parts. Cost: O(1).
    public var partBuilds: Int { litLifecycle.partBuilds }

    /// Program requests that found no live program of their class since the last release (at most one per class
    /// between two releases). Cost: O(1).
    public var programBuilds: Int { litLifecycle.programBuilds }

    /// The superseded renderers held until the next release. Cost: O(1).
    public var retiredCount: Int { litLifecycle.retiredCount }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: when true, `setup` starts the unlit fallback as if a program had failed (the lifecycle's
    /// `failSetupForTesting`, read and written through). Debug and automation builds only. Cost: O(1).
    public var failSetupForTesting: Bool {
        get { litLifecycle.failSetupForTesting }
        set { litLifecycle.failSetupForTesting = newValue }
    }

    /// Test seam: when set, building the renderer after this many builds in total throws, so the drawing takes the
    /// fallback path (the parts' `failAfterBuildsForTesting`, read and written through). Debug and automation builds
    /// only. Cost: O(1).
    public var failAfterBuildsForTesting: Int? {
        get { litLifecycle.failAfterBuildsForTesting }
        set { litLifecycle.failAfterBuildsForTesting = newValue }
    }
    #endif

    /// Drops an earlier fallback (a new context is a new attempt), asks the parts to sync on the next frame and
    /// observes the memory warning (`releaseGPU()`); with the setup seam on it starts the fallback. The renderers are
    /// built on the first frame. Never throws in practice. Cost: O(1) plus the fallback's teardown and setup.
    public func setup(_ context: RenderContext) throws {
        litLifecycle.setup(context, unlit: { self.unlitDrawing() },
                           onMemoryWarning: { [weak self] in self?.releaseGPU() })
    }

    /// Nothing lit depends on the size (the aspect is read every frame and the owned target follows the context's
    /// size); a running fallback is resized. Cost: the fallback's resize.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws `litContent` lit into `context.framebuffer` through `drawLit(_:content:)`. While falling back, or when a
    /// build or draw fails now, the unlit scene draws instead; with no content only the black clear. Never throws in
    /// practice. Cost: the parts' sync and draw, or one fallback frame.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        try litLifecycle.render(context, frame: frame, content: litContent, unlit: { self.unlitDrawing() },
                                drawLit: { (drawContext: RenderContext, content: LitContent) throws in
                                    try self.drawLit(drawContext, content: content)
                                })
    }

    /// Releases every lit GPU object with the context current, tears the fallback down and stops observing the memory
    /// warning. Cost: O(parts) plus the fallback's teardown.
    public func teardown(_ context: RenderContext) {
        litLifecycle.teardown(context)
    }
}
