// GlowLitScene — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13). The presentation glue that the lit drawings of
// Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and Ripple Clockwork each repeated
// beside `EffectScene.glowWrapped`: `litDrawing(of:)` (the drawing inside a wrapping effect scene) and
// `apply(_:reduceFlashing:to:)` (a governor step: the drawing's look, its Reduce Flashing record, then
// `EffectScene.applyGlow` with the look's glow). It lives in VisualCoreEffects because `EffectScene` does; the lit
// lifecycle glue is `LitPartRenderScene` in VisualCoreRendering. The calls and their order are the copies', so every
// graph assignment, bypass and limiter setting stays unchanged.
import VisualCoreEffectsGraph
import VisualCoreRendering

/// A lit drawing that an `EffectScene` wraps as its `content` and whose look carries a shared `GlowSetting`.
///
/// Conformers supply `setLook(_:)`, `setReduceFlashing(_:)` and `glow(of:)`; the extension supplies
/// `litDrawing(of:)` and `apply(_:reduceFlashing:to:)`. Cost: O(1). Deterministic.
@MainActor
public protocol GlowLitScene: RenderScene {
    /// The drawing's look (its uniforms and quality tier).
    associatedtype Look

    /// Replaces the look the next frame uses.
    func setLook(_ look: Look)
    /// Records the Reduce Flashing setting of the wrapping effect scene.
    func setReduceFlashing(_ reduceFlashing: Bool)
    /// The shared glow setting of `look`, or nil when the look has no glow. Cost: O(1). Deterministic.
    static func glow(of look: Look) -> GlowSetting?
}

extension GlowLitScene {
    /// The lit drawing inside `scene` (its `content` when that is a `Self`); nil for any other scene. Cost: O(1).
    public static func litDrawing(of scene: EffectScene) -> Self? {
        scene.content as? Self
    }

    /// Switches `scene` (a scene whose content is a `Self`) to `look`, a governor step: the drawing's `setLook(_:)`
    /// and `setReduceFlashing(_:)`, then `EffectScene.applyGlow(glow(of: look), reduceFlashing:)` (the graph assigned
    /// only when it changes, `bypassEffects` without a glow, the scene's own limiter off). Another content only gets
    /// the glow step. Cost: O(1) plus what `setLook(_:)` costs.
    public static func apply(_ look: Look, reduceFlashing: Bool, to scene: EffectScene) {
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
        }
        scene.applyGlow(glow(of: look), reduceFlashing: reduceFlashing)
    }
}
