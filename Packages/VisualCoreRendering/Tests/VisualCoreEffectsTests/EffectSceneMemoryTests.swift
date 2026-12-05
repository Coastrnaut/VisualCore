// EffectSceneMemoryTests — feature R03-G05-05 T-R03G0505-041: an effect scene releases its renderer and scene target
// on a memory warning between setup and teardown, the next frame rebuilds them with the same picture, and a torn-down
// scene ignores warnings.
import CVisualCoreGL
import UIKit
import VisualCoreEffectsGraph
import XCTest
@testable import VisualCoreEffects
@testable import VisualCoreRendering

/// Clears to one fixed colour.
@MainActor
private final class FlatScene: RenderScene {
    func setup(_ context: RenderContext) throws {}
    func resize(_ context: RenderContext) {}
    func teardown(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {
        vcglClearColor(0.2, 0.4, 0.6, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
    }
}

@MainActor
final class EffectSceneMemoryTests: XCTestCase {
    private let copyGraph: EffectGraphDescription = EffectGraphDescription(
        passes: [EffectPassDescription(id: "copy", type: "copy", inputs: ["input": effectSceneSource], output: "out")],
        output: "out")

    private func warn() {
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
    }

    func testAMemoryWarningReleasesTheTargetsAndTheNextFrameRebuildsThem() throws {
        let effect: EffectScene = EffectScene(content: FlatScene(), graph: copyGraph)
        let host: RenderHost = try RenderHost(scene: effect)
        host.view.frame = CGRect(x: 0, y: 0, width: 16, height: 16)
        host.view.layoutIfNeeded()
        let registry: ResourceRegistry = host.resources
        XCTAssertTrue(host.renderOneFrame(present: false))
        let before: [UInt8] = host.readPixels()
        XCTAssertTrue(effect.holdsTargets)
        let liveBefore: Int = registry.stats.liveTotal
        warn()
        XCTAssertFalse(effect.holdsTargets, "a warning releases the renderer and the scene target")
        XCTAssertLessThan(registry.stats.liveTotal, liveBefore, "the targets go back to the registry")
        XCTAssertTrue(host.renderOneFrame(present: false))
        XCTAssertTrue(effect.holdsTargets, "the next frame rebuilds")
        XCTAssertEqual(host.readPixels(), before, "same picture after the rebuild")
        XCTAssertEqual(registry.stats.liveTotal, liveBefore)
        host.destroy()
        warn()
        XCTAssertFalse(effect.holdsTargets, "a torn-down scene stays released")
        XCTAssertEqual(registry.stats.leaked, 0)
        XCTAssertEqual(registry.stats.liveTotal, 0)
    }

    func testReleaseTargetsTwiceIsHarmless() throws {
        let effect: EffectScene = EffectScene(content: FlatScene(), graph: copyGraph)
        let host: RenderHost = try RenderHost(scene: effect)
        defer { host.destroy() }
        host.view.frame = CGRect(x: 0, y: 0, width: 16, height: 16)
        host.view.layoutIfNeeded()
        XCTAssertTrue(host.renderOneFrame(present: false))
        effect.releaseTargets()
        effect.releaseTargets()
        XCTAssertFalse(effect.holdsTargets)
        XCTAssertTrue(host.renderOneFrame(present: false))
        XCTAssertTrue(effect.holdsTargets)
    }
}
