// LitDrawingLifecycleTests — feature R03-G05-05 T-R03G0505-034 (CLAUDE.md rule 13). iOS simulator tests of the shared
// lit drawing lifecycle, off screen through `RenderHost.renderOffscreen` at 32 × 32: a host scene draws one red quad
// through a `LitPartDrawing<String>` inside the lifecycle and falls back to an unlit scene that clears green. The lit
// path draws red and observes the memory warning between setup and teardown; the setup seam starts the fallback with
// "setup: forced failure (test seam)" and a new context drops it and draws lit again; a refused renderer build falls
// back in the same frame with "lit: <error>"; without an unlit scene, or when its setup throws, the black clear draws
// (the reason gains "; unlit: <error>"); no content draws the clear without building; teardown leaks nothing.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import UIKit
import VisualCoreMath
import VisualCoreScenes
import XCTest
@testable import VisualCoreRendering

/// The unlit scene's setup failure of these tests.
private struct LifeUnlitRefused: Error, CustomStringConvertible {
    /// The fixed text of the failure.
    var description: String { "unlit refused" }
}

/// Counts the unlit scenes' calls across instances.
@MainActor
private final class LifeUnlitCounter {
    var setups: Int = 0
    var teardowns: Int = 0
}

/// The unlit fallback of these tests: clears green; its setup throws when asked to.
@MainActor
private final class LifeUnlitScene: RenderScene {
    private let counter: LifeUnlitCounter
    private let fails: Bool
    private let clear: ClearColorScene = ClearColorScene(red: 0, green: 1, blue: 0)

    init(counter: LifeUnlitCounter, fails: Bool) {
        self.counter = counter
        self.fails = fails
    }

    func setup(_ context: RenderContext) throws {
        counter.setups += 1
        if fails { throw LifeUnlitRefused() }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        try clear.render(context, frame: frame)
    }

    func teardown(_ context: RenderContext) {
        counter.teardowns += 1
    }
}

/// A lit drawing laid out as the round-three drawings: one red quad through the shared parts, the shared lifecycle
/// around it, the unlit scene made on demand.
@MainActor
private final class LifeHostScene: RenderScene {
    nonisolated static let vertex: String = """
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    void main() {
        gl_Position = vec4(a_position, 1.0);
    }
    """
    nonisolated static let redFragment: String = """
    precision mediump float;
    out vec4 color;
    void main() { color = vec4(1.0, 0.0, 0.0, 1.0); }
    """

    nonisolated static func program(_ partClass: Int) -> LitProgramSource {
        LitProgramSource(vertex: vertex, fragment: redFragment, vertexName: "life-test-vertex",
                         fragmentName: "life-test-fragment-\(partClass)")
    }

    let parts: LitPartDrawing<String> = LitPartDrawing<String>(label: "lit-life-test", programs: LifeHostScene.program)
    let life: LitDrawingLifecycle<String, LifeUnlitScene>
    let counter: LifeUnlitCounter = LifeUnlitCounter()
    /// The content handed to `render`; nil draws the clear.
    var content: Int? = 1
    /// When false, the lifecycle gets no unlit scene.
    var makesUnlit: Bool = true
    /// When true, the unlit scene's setup throws.
    var unlitFails: Bool = false
    /// Memory warnings seen.
    var warnings: Int = 0
    /// Lit frames drawn.
    var litFrames: Int = 0

    init() {
        life = LitDrawingLifecycle<String, LifeUnlitScene>(parts: parts)
        var mesh: Mesh = Mesh.plane()
        var moved: [Vec3] = []
        for p in mesh.positions {
            moved.append(Vec3(p.x * 1.6, p.y * 1.6, 0))
        }
        mesh.positions = moved
        parts.update([LitPart(key: "quad", mesh: mesh, programClass: 0)])
    }

    private func unlit() -> LifeUnlitScene? {
        makesUnlit ? LifeUnlitScene(counter: counter, fails: unlitFails) : nil
    }

    func setup(_ context: RenderContext) throws {
        life.setup(context, unlit: { self.unlit() }, onMemoryWarning: { [weak self] in self?.warnings += 1 })
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        try life.render(context, frame: frame, content: content, unlit: { self.unlit() },
                        drawLit: { (drawContext: RenderContext, _: Int) throws in
                            try self.parts.draw(context: drawContext, order: [0]) { _, _, _ in }
                            self.litFrames += 1
                        })
    }

    func teardown(_ context: RenderContext) {
        life.teardown(context)
    }
}

@MainActor
final class LitDrawingLifecycleTests: XCTestCase {
    private typealias Life = LitDrawingLifecycle<String, LifeUnlitScene>
    private static let size: Int = 32
    private static let refused: String = "lit: renderer build 1 refused by the test seam"

    private static func centre(_ host: RenderHost) throws -> SIMD4<UInt8> {
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        return image.pixel(x: size / 2, y: size / 2)
    }

    private static func warn() {
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
    }

    private func finish(_ host: RenderHost, _ scene: LifeHostScene) {
        host.destroy()
        XCTAssertEqual(scene.parts.gpuParts, 0, "teardown released the parts")
        XCTAssertFalse(scene.life.isObservingMemoryWarnings, "teardown stops the observer")
        XCTAssertEqual(host.resources.stats.leaked, 0, "leaked GPU objects")
    }

    func testReasonTexts() {
        XCTAssertEqual(Life.setupFailureReason, "setup: forced failure (test seam)")
        XCTAssertEqual(Life.litFailurePrefix, "lit: ")
    }

    func testLitPathDrawsAndObservesTheMemoryWarning() throws {
        let scene: LifeHostScene = LifeHostScene()
        let host: RenderHost = try RenderHost(scene: scene)
        XCTAssertTrue(scene.life.isObservingMemoryWarnings, "setup starts the observer")
        let pixel1: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel1, SIMD4<UInt8>(255, 0, 0, 255), "the lit quad")
        XCTAssertNil(scene.life.fallbackReason)
        XCTAssertNil(scene.life.fallback)
        XCTAssertEqual(scene.litFrames, 1)
        XCTAssertEqual(scene.parts.gpuParts, 1)
        Self.warn()
        XCTAssertEqual(scene.warnings, 1, "one action per warning")
        finish(host, scene)
        Self.warn()
        XCTAssertEqual(scene.warnings, 1, "no action after teardown")
    }

    func testSetupSeamStartsTheFallbackAndANewContextRetries() throws {
        let scene: LifeHostScene = LifeHostScene()
        scene.life.failSetupForTesting = true
        let host: RenderHost = try RenderHost(scene: scene)
        XCTAssertEqual(scene.life.fallbackReason, "setup: forced failure (test seam)")
        XCTAssertNotNil(scene.life.fallback)
        XCTAssertEqual(scene.counter.setups, 1)
        let pixel2: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel2, SIMD4<UInt8>(0, 255, 0, 255), "the fallback draws")
        XCTAssertEqual(scene.litFrames, 0)
        scene.life.failSetupForTesting = false
        host.recreateContext()
        XCTAssertNil(scene.life.fallbackReason, "a new context is a new attempt")
        XCTAssertNil(scene.life.fallback)
        XCTAssertEqual(scene.counter.teardowns, 2, "torn down with the old context and dropped at setup")
        let pixel3: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel3, SIMD4<UInt8>(255, 0, 0, 255), "lit again")
        finish(host, scene)
    }

    func testRefusedBuildFallsBackInTheSameFrame() throws {
        let scene: LifeHostScene = LifeHostScene()
        scene.parts.failAfterBuildsForTesting = 0
        let host: RenderHost = try RenderHost(scene: scene)
        let pixel4: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel4, SIMD4<UInt8>(0, 255, 0, 255), "the fallback draws in the failing frame")
        XCTAssertEqual(scene.life.fallbackReason, Self.refused)
        XCTAssertNotNil(scene.life.fallback)
        XCTAssertEqual(scene.parts.gpuParts, 0, "the lit objects are released")
        let pixel5: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel5, SIMD4<UInt8>(0, 255, 0, 255), "the fallback keeps drawing")
        XCTAssertEqual(scene.counter.setups, 1, "one fallback")
        finish(host, scene)
        XCTAssertEqual(scene.counter.teardowns, 1, "teardown tears the fallback down")
    }

    func testNoUnlitSceneDrawsTheClear() throws {
        let scene: LifeHostScene = LifeHostScene()
        scene.makesUnlit = false
        scene.parts.failAfterBuildsForTesting = 0
        let host: RenderHost = try RenderHost(scene: scene)
        let pixel6: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel6, SIMD4<UInt8>(0, 0, 0, 255), "the black clear")
        XCTAssertEqual(scene.life.fallbackReason, Self.refused)
        XCTAssertNil(scene.life.fallback)
        finish(host, scene)
    }

    func testUnlitSetupFailureAppendsItsReason() throws {
        let scene: LifeHostScene = LifeHostScene()
        scene.unlitFails = true
        scene.parts.failAfterBuildsForTesting = 0
        let host: RenderHost = try RenderHost(scene: scene)
        let pixel7: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel7, SIMD4<UInt8>(0, 0, 0, 255), "the black clear")
        XCTAssertEqual(scene.life.fallbackReason, Self.refused + "; unlit: unlit refused")
        XCTAssertNil(scene.life.fallback)
        XCTAssertEqual(scene.counter.setups, 1)
        finish(host, scene)
    }

    func testNoContentDrawsTheClearWithoutBuilding() throws {
        let scene: LifeHostScene = LifeHostScene()
        scene.content = nil
        let host: RenderHost = try RenderHost(scene: scene)
        let pixel8: SIMD4<UInt8> = try Self.centre(host)
        XCTAssertEqual(pixel8, SIMD4<UInt8>(0, 0, 0, 255), "the black clear")
        XCTAssertEqual(scene.parts.partBuilds, 0, "nothing is built without content")
        XCTAssertEqual(scene.litFrames, 0)
        XCTAssertNil(scene.life.fallbackReason)
        finish(host, scene)
    }
}
#endif
