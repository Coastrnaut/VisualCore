// LitEffectSlot — feature R03-G04-10 (T-R03G0410-004, research R2 L7/L8; contracts/api.md §VisualCoreRendering).
// The effect-scene slot that Harmonic Helix, Ripple Clockwork and Prism Symphony each held privately, lifted so
// Harmonic Archipelago and later lit games share one copy: the scene around the lit drawing (`effect`), the key, tier
// and orbit the drawing holds (`drawnKey`, `drawnTier`, `drawnOrbit`), whether a frame of the lit drawing (not its
// fallback) has been drawn (`litFrameDrawn`), the setup, resize, teardown and memory-warning parts, and the probes
// gate. Each presenter keeps its own scene builder (passed as a closure to `install`), its own draw and its own
// uniforms; the slot adds no GL call and changes no order: `install` builds, sets up, then stores (a setup that
// throws stores nothing), `setUpAgain` sets an existing scene up again, `teardown` tears the scene down and forgets
// the drawn state (the caller releases its warmed programs after it, as before), `shed` calls the lit drawing's
// `releaseGPU`.
//
// Probes: none without a lit drawing or while it falls back (`fallbackReason` non-nil); with `requiresLitFrame`
// (Prism Symphony, Harmonic Archipelago) also none until a frame of the lit drawing has been drawn since the scene was
// made or set up again (the caller sets `litFrameDrawn` after each render). Helix and Ripple keep `requiresLitFrame`
// false, their current timing. The slot is generic over the scene type (the games use `EffectScene` of
// VisualCoreEffects; this module only needs `RenderScene`), the lit drawing type and the game's snapshot key.
import VisualCoreScenes

/// A lit drawing that can fall back to an unlit picture and release its GPU objects on a memory warning: what
/// ``LitEffectSlot`` needs of a game's lit drawing (Helix, Ripple, Prism and Archipelago lit drawings conform).
@MainActor
public protocol LitFallbackReporting: AnyObject {
    /// Why the lit drawing fell back to its unlit picture, or nil while it draws lit.
    var fallbackReason: String? { get }
    /// Releases the drawing's GPU objects; they are rebuilt from the kept snapshot on the next frame.
    func releaseGPU()
}

/// The scene around a game's lit drawing and the state of what it holds, with setup, resize, teardown, the memory
/// warning and the probes gate, on the main thread.
///
/// `Scene` is the wrapping scene (the games use `EffectScene`), `Lit` the lit drawing found inside it by the `lit`
/// closure, `Key` the game's snapshot key. Cost: every member O(1) plus the forwarded scene call. Deterministic: no
/// clock, no randomness; the same calls give the same state.
@MainActor
public final class LitEffectSlot<Scene: RenderScene, Lit: LitFallbackReporting, Key: Equatable> {
    /// Whether probes also wait for a drawn frame of the lit drawing (``litFrameDrawn``); fixed at creation.
    public let requiresLitFrame: Bool
    /// The scene around the lit drawing; nil before `install` and after `teardown`.
    public private(set) var effect: Scene?
    /// The key the drawing holds; set by `install`, updated by the caller's draw, nil after `teardown`.
    public var drawnKey: Key?
    /// The tier whose look the drawing holds; set by `install`, updated by the caller's draw, nil after `teardown`.
    public var drawnTier: Int?
    /// The orbit the drawing's camera was made from; nil after `install` and `teardown` (and when the caller's
    /// interaction is made again), so the next frame sets the camera.
    public var drawnOrbit: BoundedOrbit?
    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the scene was made or set up again;
    /// the caller sets it after each render (``noteRendered(_:)``).
    public var litFrameDrawn: Bool = false
    /// Finds the lit drawing inside a scene.
    private let litOf: @MainActor (Scene) -> Lit?

    /// An empty slot whose probes wait for a lit frame when `requiresLitFrame`; `lit` finds the lit drawing inside a
    /// scene (for example `PrismSymphonyPresentation.litDrawing(of:)`). Cost: O(1).
    public init(requiresLitFrame: Bool, lit: @escaping @MainActor (Scene) -> Lit?) {
        self.requiresLitFrame = requiresLitFrame
        litOf = lit
    }

    /// The lit drawing inside ``effect``, nil without one. Cost: O(1) plus the `lit` closure.
    public var drawing: Lit? {
        guard let effect else { return nil }
        return litOf(effect)
    }

    /// Builds a scene with `make`, sets it up on `context`, then stores it with the drawn key `key` and tier `tier`
    /// (no orbit, no lit frame yet) and returns it. A builder or setup that throws stores nothing and rethrows.
    /// Cost: the builder plus the scene's setup.
    @discardableResult
    public func install(key: Key?, tier: Int, context: RenderContext, make: () throws -> Scene) throws -> Scene {
        let made: Scene = try make()
        try made.setup(context)
        effect = made
        drawnKey = key
        drawnTier = tier
        drawnOrbit = nil
        litFrameDrawn = false
        return made
    }

    /// Sets the stored scene up again on `context` (after a context loss) and returns true; returns false without a
    /// scene (the caller then installs one when it can). Clears ``litFrameDrawn`` first. Cost: the scene's setup.
    @discardableResult
    public func setUpAgain(_ context: RenderContext) throws -> Bool {
        guard let effect else { return false }
        litFrameDrawn = false
        try effect.setup(context)
        return true
    }

    /// Follows the new drawable size (forwarded to the scene, if any). Cost: the scene's resize.
    public func resize(_ context: RenderContext) {
        effect?.resize(context)
    }

    /// Records the frame just rendered: ``litFrameDrawn`` becomes true when `lit` draws lit (no fallback).
    /// Cost: O(1).
    public func noteRendered(_ lit: Lit) {
        litFrameDrawn = lit.fallbackReason == nil
    }

    /// Tears the scene down (every buffer, program and target of the scene and its lit drawing), drops it and forgets
    /// the drawn key, tier and orbit and the lit frame. The caller releases its warmed programs afterwards.
    /// Cost: the scene's teardown.
    public func teardown(_ context: RenderContext) {
        effect?.teardown(context)
        effect = nil
        drawnKey = nil
        drawnTier = nil
        drawnOrbit = nil
        litFrameDrawn = false
    }

    /// Releases the lit drawing's GPU objects on a memory warning (rebuilt on the next frame). Cost: the drawing's
    /// `releaseGPU`.
    public func shed() {
        drawing?.releaseGPU()
    }

    /// Whether frame probes may be declared: a lit drawing exists and draws lit (no fallback) and, with
    /// ``requiresLitFrame``, a frame of it has been drawn. Cost: O(1).
    public var probesAllowed: Bool {
        guard let lit = drawing, lit.fallbackReason == nil else { return false }
        return !requiresLitFrame || litFrameDrawn
    }
}
