// LitDrawingLifecycle.swift — feature R03-G05-05 T-R03G0505-034 (CLAUDE.md rule 13): the lit drawing lifecycle that
// the lit drawings of Color Alchemy Spires, Harmonic Archipelago and Prism Symphony (the three `LitPartDrawing` users
// with an owned unlit fallback) each repeated in `setup`, `render`, `teardown` and `startFallback`, lifted so that
// every such drawing sets up, draws, falls back and tears down the same way. The order of the steps and every reason
// text ("setup: forced failure (test seam)", "lit: <error>", the "; unlit: <error>" suffix of `UnlitFallback`) are the
// copies', so every fallback reason, lit still and golden frame stays unchanged.
//
// Ownership: the lifecycle holds the drawing's `LitPartDrawing` (shared reference), its owned unlit fallback scene,
// the fallback reason, the memory-warning observer and the black clear. The drawing keeps everything game-specific:
// how the unlit scene is made from its snapshot (the `unlit` closures), what the memory warning releases
// (`onMemoryWarning`) and how a lit frame is drawn (`drawLit`).
import Foundation

/// The shared lifecycle of a lit drawing that draws through a `LitPartDrawing<Key>` and falls back to an owned unlit
/// scene of type `Fallback` when its lit path fails (fail closed), on the main thread.
///
/// - `setup(_:unlit:onMemoryWarning:)`: tears down a running fallback (a new context is a new attempt), clears
///   `fallbackReason`, marks the parts for sync, starts the memory-warning observer and, with the setup seam on,
///   starts the fallback with "setup: forced failure (test seam)".
/// - `render(_:frame:content:unlit:drawLit:)`: resets the GL state; draws the fallback while there is one; draws the
///   black clear when there is no content or no pixel; else syncs the parts and draws lit, and on any thrown error
///   resets the GL state, starts the fallback with "lit: <error>" and draws it in the same frame (the black clear when
///   there is none).
/// - `teardown(_:)`: releases the parts, tears the fallback down and stops the observer.
///
/// Cost: O(1) besides the parts' sync and draw and the fallback's own calls. Deterministic: no time, no randomness.
@MainActor
public final class LitDrawingLifecycle<Key: Hashable & Sendable, Fallback: RenderScene> {
    /// The reason recorded when the setup seam forces the fallback.
    public static var setupFailureReason: String { "setup: forced failure (test seam)" }

    /// The prefix of the reason recorded when a lit sync or draw throws ("lit: <error>").
    public static var litFailurePrefix: String { "lit: " }

    /// The keyed lit part drawing the lifecycle syncs, releases and marks (the drawing's own instance).
    public let parts: LitPartDrawing<Key>

    /// The owned unlit scene while falling back, set up on the current context; nil while the lit path draws.
    public private(set) var fallback: Fallback?

    /// Why the unlit scene (or the black clear) draws instead of the lit path; nil while the lit path draws. Set by
    /// `startFallback(_:context:unlit:)`, cleared by the next `setup`.
    public private(set) var fallbackReason: String?

    /// Test seam: when true, `setup` starts the fallback with `setupFailureReason` as if a program had failed.
    public var failSetupForTesting: Bool = false

    /// True between `setup` and `teardown` (the memory-warning observer runs). Cost: O(1).
    public var isObservingMemoryWarnings: Bool { memoryWarnings.isObserving }

    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A lifecycle around `parts`, with no fallback and no reason. No GL call. Cost: O(1).
    public init(parts: LitPartDrawing<Key>) {
        self.parts = parts
    }

    /// The `RenderScene.setup` step: tears down and drops an earlier fallback, clears `fallbackReason`, asks the parts
    /// to sync on the next frame and starts observing the memory warning with `onMemoryWarning` (a running observer
    /// keeps its first action); with `failSetupForTesting` on it starts the fallback made by `unlit`. The renderers are
    /// built on the first frame. Cost: O(1) plus the fallback's teardown and setup.
    public func setup(_ context: RenderContext, unlit: () -> Fallback?,
                      onMemoryWarning: @escaping @MainActor () -> Void) {
        if let fallback {
            fallback.teardown(context)
            self.fallback = nil
        }
        fallbackReason = nil
        parts.markNeedsSync()
        memoryWarnings.start(onMemoryWarning)
        if failSetupForTesting {
            startFallback(Self.setupFailureReason, context: context, unlit: unlit)
        }
    }

    /// The `RenderScene.render` step: resets the GL state for `context`; while falling back the fallback draws; with
    /// no `content` or a zero-sized context the black clear draws; else the parts sync and `drawLit(context, content)`
    /// draws. A sync or draw that throws resets the GL state, starts the fallback with "lit: <error>" (see
    /// `startFallback(_:context:unlit:)`) and draws it now, or the black clear when no fallback could be set up.
    /// - Throws: only what the fallback's or the clear's `render` throws (none in practice).
    /// Cost: the parts' sync and draw, or one fallback frame.
    public func render<Content>(_ context: RenderContext, frame: FrameInfo, content: Content?,
                                unlit: () -> Fallback?,
                                drawLit: (RenderContext, Content) throws -> Void) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        if let fallback {
            try fallback.render(context, frame: frame)
            return
        }
        guard let content, context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try parts.sync(context.resources)
            try drawLit(context, content)
        } catch {
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            startFallback(Self.litFailurePrefix + "\(error)", context: context, unlit: unlit)
            if let fallback {
                try fallback.render(context, frame: frame)
            } else {
                try clearScene.render(context, frame: frame)
            }
        }
    }

    /// The `RenderScene.teardown` step: releases every lit GPU object with the context current, tears the fallback
    /// down (it stays held until the next `setup` drops it) and stops observing the memory warning. Cost: O(parts).
    public func teardown(_ context: RenderContext) {
        parts.release()
        fallback?.teardown(context)
        memoryWarnings.stop()
    }

    /// Records `reason`, releases every lit GPU object, then sets up the scene made by `unlit` on `context` through
    /// `UnlitFallback.start`: it becomes `fallback` with the reason; when its setup throws, or `unlit` gives nil, no
    /// fallback is kept (the reason gains "; unlit: <error>" on a throw) and `render` draws the black clear.
    /// Cost: O(parts) plus one setup of the unlit scene.
    public func startFallback(_ reason: String, context: RenderContext, unlit: () -> Fallback?) {
        parts.release()
        (fallback, fallbackReason) = UnlitFallback.start(unlit(), reason: reason, context: context)
    }
}
