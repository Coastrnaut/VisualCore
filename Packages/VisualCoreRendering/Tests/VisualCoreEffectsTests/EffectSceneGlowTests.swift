// EffectSceneGlowTests — feature R03-G05-05 T-R03G0505-032: the shared glow wiring builds the look's graph (or the
// pass-through graph without a glow), bypasses without a glow, keeps the scene's own limiter off and assigns the graph
// only when it changes, so an unchanged glow keeps its renderer.
import CVisualCoreGL
import UIKit
import VisualCoreEffectsGraph
import XCTest
@testable import VisualCoreEffects
@testable import VisualCoreRendering

/// Clears to one fixed colour.
@MainActor
private final class GlowFlatScene: RenderScene {
    func setup(_ context: RenderContext) throws {}
    func resize(_ context: RenderContext) {}
    func teardown(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {
        vcglClearColor(0.8, 0.7, 0.6, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
    }
}

@MainActor
final class EffectSceneGlowTests: XCTestCase {
    private func glow(_ intensity: Double) throws -> GlowSetting {
        try GlowSetting(threshold: 0.55, knee: 0.5, intensity: intensity, radius: 4, quality: 0, softStartAbove: 0.25)
    }

    func testGraphIsTheLooksGraphOrPassThrough() throws {
        let setting: GlowSetting = try glow(1.0)
        for reduce in [false, true] {
            XCTAssertEqual(EffectScene.glowGraph(setting, reduceFlashing: reduce),
                           setting.graph(reduceFlashing: reduce))
            XCTAssertEqual(EffectScene.glowGraph(nil, reduceFlashing: reduce), EffectGraphDescription.passThrough)
        }
    }

    func testWrappedSceneBypassesWithoutAGlowAndKeepsItsLimiterOff() throws {
        let content: GlowFlatScene = GlowFlatScene()
        let lit: EffectScene = EffectScene.glowWrapped(content: content, glow: try glow(1.0), reduceFlashing: true)
        XCTAssertTrue(lit.content === content)
        XCTAssertFalse(lit.bypassEffects)
        XCTAssertFalse(lit.reduceFlashing, "the glow graph carries the limiter")
        XCTAssertEqual(lit.graph, try glow(1.0).graph(reduceFlashing: true))
        let plain: EffectScene = EffectScene.glowWrapped(content: GlowFlatScene(), glow: nil, reduceFlashing: false)
        XCTAssertTrue(plain.bypassEffects)
        XCTAssertEqual(plain.graph, EffectGraphDescription.passThrough)
    }

    func testApplyGlowKeepsTheRendererWhenTheGraphIsUnchanged() throws {
        let effect: EffectScene = EffectScene.glowWrapped(content: GlowFlatScene(), glow: try glow(1.0),
                                                          reduceFlashing: false)
        let host: RenderHost = try RenderHost(scene: effect)
        defer { host.destroy() }
        host.view.frame = CGRect(x: 0, y: 0, width: 16, height: 16)
        host.view.layoutIfNeeded()
        XCTAssertTrue(host.renderOneFrame(present: false))
        let renderer: EffectRenderer = try XCTUnwrap(effect.renderer)
        effect.applyGlow(try glow(1.0), reduceFlashing: false)
        XCTAssertTrue(host.renderOneFrame(present: false))
        XCTAssertTrue(effect.renderer === renderer, "an unchanged glow keeps its renderer")
        effect.applyGlow(try glow(0.5), reduceFlashing: true)
        XCTAssertEqual(effect.graph, try glow(0.5).graph(reduceFlashing: true))
        XCTAssertFalse(effect.reduceFlashing)
        XCTAssertTrue(host.renderOneFrame(present: false))
        XCTAssertFalse(effect.renderer === renderer, "a changed glow rebuilds")
        effect.applyGlow(nil, reduceFlashing: false)
        XCTAssertTrue(effect.bypassEffects)
        XCTAssertEqual(effect.graph, EffectGraphDescription.passThrough)
        XCTAssertTrue(host.renderOneFrame(present: false))
    }
}
