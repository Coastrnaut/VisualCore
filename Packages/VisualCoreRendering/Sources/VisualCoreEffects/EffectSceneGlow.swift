// EffectSceneGlow.swift — feature R03-G05-05 T-R03G0505-032 (CLAUDE.md rule 13): the glow wiring that the lit
// drawings of Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix each
// kept as `graph(look:)`, the tail of `effectScene(...)` and `apply(_:reduceFlashing:to:)`, lifted so that every lit
// game wraps its drawing and switches its glow the same way. A look's `GlowSetting` carries the flash limiter in its
// own graph under Reduce Flashing, so the scene's appended limiter stays off and the limiter runs once.
import VisualCoreEffectsGraph
import VisualCoreRendering

extension EffectScene {
    /// The effect graph of a look's glow: `glow.graph(reduceFlashing:)` (the emissive pass, plus the shared flash
    /// limit pass at half intensity under Reduce Flashing), or `EffectGraphDescription.passThrough` without a glow.
    /// Cost: O(1). Deterministic.
    public static func glowGraph(_ glow: GlowSetting?, reduceFlashing: Bool) -> EffectGraphDescription {
        glow?.graph(reduceFlashing: reduceFlashing) ?? EffectGraphDescription.passThrough
    }

    /// `content` wrapped in an effect scene running `glowGraph(glow, reduceFlashing:)`; `bypassEffects` is set when
    /// there is no glow, and the scene's own limiter stays off (the glow graph carries it). GPU work starts at the
    /// host's `setup`. Cost: O(1).
    public static func glowWrapped(content: RenderScene, glow: GlowSetting?, reduceFlashing: Bool) -> EffectScene {
        let scene: EffectScene = EffectScene(content: content, graph: glowGraph(glow, reduceFlashing: reduceFlashing))
        scene.bypassEffects = glow == nil
        scene.reduceFlashing = false
        return scene
    }

    /// Switches the scene to `glow`: the graph is assigned only when it changes (an assignment rebuilds the
    /// renderer), `bypassEffects` follows whether there is a glow, and the scene's own limiter stays off. Cost: O(1),
    /// plus one graph rebuild on the next frame when the graph changed.
    public func applyGlow(_ glow: GlowSetting?, reduceFlashing: Bool) {
        let next: EffectGraphDescription = EffectScene.glowGraph(glow, reduceFlashing: reduceFlashing)
        if graph != next { graph = next }
        bypassEffects = glow == nil
        self.reduceFlashing = false
    }
}
