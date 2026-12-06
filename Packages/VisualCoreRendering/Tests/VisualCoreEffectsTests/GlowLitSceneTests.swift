// GlowLitSceneTests — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13). The shared presentation glue of the lit
// drawings without a GL context: `litDrawing(of:)` finds a `GlowLitScene` inside an effect scene (nil for other
// content), and `apply(_:reduceFlashing:to:)` sets the drawing's look, then its Reduce Flashing record, then applies
// the look's glow as `EffectScene.applyGlow` does (graph, bypass, the scene's own limiter off); other content only
// gets the glow step. Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Testing
import VisualCoreEffectsGraph
@testable import VisualCoreEffects
@testable import VisualCoreRendering

/// The look of these tests: an optional glow.
private struct GlueLook: Equatable {
    let glow: GlowSetting?
}

/// A lit drawing that records the glue's calls in order and draws nothing.
@MainActor
private final class GlueGlowScene: GlowLitScene {
    /// The calls received, in order ("look" or "flash:<value>").
    var calls: [String] = []
    /// The looks received, in order.
    var looks: [GlueLook] = []

    func setup(_ context: RenderContext) throws {}
    func resize(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {}
    func teardown(_ context: RenderContext) {}

    func setLook(_ look: GlueLook) {
        calls.append("look")
        looks.append(look)
    }

    func setReduceFlashing(_ reduceFlashing: Bool) {
        calls.append("flash:\(reduceFlashing)")
    }

    static func glow(of look: GlueLook) -> GlowSetting? {
        look.glow
    }
}

/// Content that is not a `GlueGlowScene`.
@MainActor
private final class GlueOtherScene: RenderScene {
    func setup(_ context: RenderContext) throws {}
    func resize(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {}
    func teardown(_ context: RenderContext) {}
}

@Suite @MainActor struct GlowLitSceneTests {
    private static func glow() throws -> GlowSetting {
        try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 4, quality: 0, softStartAbove: 0.25)
    }

    @Test func litDrawingFindsTheDrawingInsideTheEffectScene() {
        let lit: GlueGlowScene = GlueGlowScene()
        let wrapped: EffectScene = EffectScene.glowWrapped(content: lit, glow: nil, reduceFlashing: false)
        #expect(GlueGlowScene.litDrawing(of: wrapped) === lit)
        let other: EffectScene = EffectScene.glowWrapped(content: GlueOtherScene(), glow: nil, reduceFlashing: false)
        #expect(GlueGlowScene.litDrawing(of: other) == nil)
    }

    @Test func applySetsTheLookThenReduceFlashingThenTheGlow() throws {
        let lit: GlueGlowScene = GlueGlowScene()
        let scene: EffectScene = EffectScene.glowWrapped(content: lit, glow: nil, reduceFlashing: false)
        let setting: GlowSetting = try Self.glow()
        let glowing: GlueLook = GlueLook(glow: setting)
        for reduce in [false, true] {
            lit.calls = []
            GlueGlowScene.apply(glowing, reduceFlashing: reduce, to: scene)
            #expect(lit.calls == ["look", "flash:\(reduce)"], "reduce \(reduce): look first, then Reduce Flashing")
            #expect(lit.looks.last == glowing)
            #expect(scene.graph == EffectScene.glowGraph(setting, reduceFlashing: reduce))
            #expect(!scene.bypassEffects, "reduce \(reduce): a glow runs the effects")
            #expect(!scene.reduceFlashing, "reduce \(reduce): the glow graph carries the limiter")
        }
        GlueGlowScene.apply(GlueLook(glow: nil), reduceFlashing: false, to: scene)
        #expect(scene.graph == EffectGraphDescription.passThrough)
        #expect(scene.bypassEffects, "no glow bypasses the effects")
    }

    @Test func applyToOtherContentOnlyAppliesTheGlow() throws {
        let setting: GlowSetting = try Self.glow()
        let scene: EffectScene = EffectScene.glowWrapped(content: GlueOtherScene(), glow: nil, reduceFlashing: false)
        GlueGlowScene.apply(GlueLook(glow: setting), reduceFlashing: true, to: scene)
        #expect(scene.graph == EffectScene.glowGraph(setting, reduceFlashing: true))
        #expect(!scene.bypassEffects)
        #expect(!scene.reduceFlashing)
    }
}
#endif
