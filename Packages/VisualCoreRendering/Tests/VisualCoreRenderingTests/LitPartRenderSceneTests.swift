// LitPartRenderSceneTests — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13). iOS simulator tests of the shared
// lit drawing glue without a GL context: a `PartGlueScene` is a `LitPartRenderScene` over a `LitPartDrawing<String>`
// and a `LitDrawingLifecycle` with an unlit scene that only counts its calls, on a context over a fresh registry with
// nothing built, so no step reaches GL. The switches and counters read and write the lifecycle and the parts; the
// setup seam starts the fallback with the shared reason and a new setup drops it; resize reaches the fallback; the
// memory warning runs `releaseGPU()` between setup and teardown only; without an unlit scene no fallback is kept. The
// parts' refusal seam throws its own text before any build, and `draw(syncFirst: false)` skips the sync. `render`
// resets GL state first, so its forwarding is covered by the lifecycle's GL tests and the games' lit stills.
// Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import Testing
import UIKit
import VisualCoreDiagnostics
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

/// The unlit scene of these tests: counts its calls, draws nothing.
@MainActor
private final class GlueUnlitScene: RenderScene {
    var setups: Int = 0
    var resizes: Int = 0
    var teardowns: Int = 0

    func setup(_ context: RenderContext) throws {
        setups += 1
    }

    func resize(_ context: RenderContext) {
        resizes += 1
    }

    func render(_ context: RenderContext, frame: FrameInfo) throws {}

    func teardown(_ context: RenderContext) {
        teardowns += 1
    }
}

/// A lit drawing laid out as the round-three drawings, made of the shared glue only.
@MainActor
private final class PartGlueScene: LitPartRenderScene {
    nonisolated static func program(_ partClass: Int) -> LitProgramSource {
        LitProgramSource(vertex: "void main() {}", fragment: "void main() {}", vertexName: "glue-test-vertex",
                         fragmentName: "glue-test-fragment-\(partClass)")
    }

    let parts: LitPartDrawing<String> = LitPartDrawing<String>(label: "lit-glue-test", programs: PartGlueScene.program)
    private let life: LitDrawingLifecycle<String, GlueUnlitScene>
    /// When false, `unlitDrawing()` gives nil.
    var makesUnlit: Bool = true
    /// The unlit scenes made, in order.
    var unlitScenes: [GlueUnlitScene] = []
    /// `releaseGPU()` calls.
    var releases: Int = 0
    /// Lit frames drawn.
    var litFrames: Int = 0

    init() {
        life = LitDrawingLifecycle<String, GlueUnlitScene>(parts: parts)
    }

    var litLifecycle: any LitLifecycleControl<GlueUnlitScene> { life }

    var litContent: Int? { 1 }

    func unlitDrawing() -> GlueUnlitScene? {
        guard makesUnlit else { return nil }
        let made: GlueUnlitScene = GlueUnlitScene()
        unlitScenes.append(made)
        return made
    }

    func drawLit(_ context: RenderContext, content: Int) throws {
        litFrames += 1
    }

    func releaseGPU() {
        releases += 1
        parts.release()
    }
}

@Suite(.serialized) @MainActor struct LitPartRenderSceneTests {
    private typealias Life = LitDrawingLifecycle<String, GlueUnlitScene>
    private static let refusal: String = "program build refused by the test seam"

    /// A context over a fresh registry at `size` × `size` pixels; nothing built on it makes a GL call here.
    private static func context(size: Int = 8) -> RenderContext {
        RenderContext(generation: 0, pixelWidth: size, pixelHeight: size, framebuffer: 0,
                      resources: ResourceRegistry(budget: ResourceBudget(), generation: 0))
    }

    private static func warn() {
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
    }

    @Test func switchesAndCountersForwardToTheLifecycleAndTheParts() {
        let scene: PartGlueScene = PartGlueScene()
        #expect(scene.fallbackReason == nil)
        #expect(scene.fallback == nil)
        #expect(scene.gpuParts == 0)
        #expect(scene.partBuilds == 0)
        #expect(scene.programBuilds == 0)
        #expect(scene.retiredCount == 0)
        #expect(scene.failSetupForTesting == false)
        #expect(scene.failAfterBuildsForTesting == nil)
        scene.failSetupForTesting = true
        #expect(scene.litLifecycle.failSetupForTesting, "the switch writes the lifecycle's seam")
        scene.failAfterBuildsForTesting = 3
        #expect(scene.parts.failAfterBuildsForTesting == 3, "the switch writes the parts' seam")
        #expect(scene.litLifecycle.failAfterBuildsForTesting == 3)
        scene.failSetupForTesting = false
        scene.failAfterBuildsForTesting = nil
        #expect(scene.litLifecycle.failSetupForTesting == false)
        #expect(scene.parts.failAfterBuildsForTesting == nil)
    }

    @Test func setupSeamStartsTheFallbackAndANewSetupDropsIt() throws {
        let context: RenderContext = Self.context()
        let scene: PartGlueScene = PartGlueScene()
        scene.failSetupForTesting = true
        try scene.setup(context)
        #expect(scene.fallbackReason == Life.setupFailureReason)
        #expect(scene.unlitScenes.count == 1)
        let first: GlueUnlitScene = try #require(scene.fallback)
        #expect(first === scene.unlitScenes[0])
        #expect(first.setups == 1, "the fallback is set up on the same context")
        #expect(scene.litLifecycle.isObservingMemoryWarnings)
        scene.resize(context)
        #expect(first.resizes == 1, "resize reaches the fallback")
        scene.failSetupForTesting = false
        try scene.setup(context)
        #expect(first.teardowns == 1, "a new setup tears the old fallback down")
        #expect(scene.fallback == nil)
        #expect(scene.fallbackReason == nil)
        scene.resize(context)
        #expect(first.resizes == 1, "no fallback, nothing resized")
        scene.teardown(context)
        #expect(!scene.litLifecycle.isObservingMemoryWarnings)
        #expect(scene.litFrames == 0, "no frame was rendered")
    }

    @Test func memoryWarningRunsReleaseGPUBetweenSetupAndTeardownOnly() throws {
        let context: RenderContext = Self.context()
        let scene: PartGlueScene = PartGlueScene()
        Self.warn()
        #expect(scene.releases == 0, "not observed before setup")
        try scene.setup(context)
        Self.warn()
        #expect(scene.releases == 1, "one release per warning")
        scene.teardown(context)
        Self.warn()
        #expect(scene.releases == 1, "not observed after teardown")
    }

    @Test func withoutAnUnlitSceneNoFallbackIsKept() throws {
        let context: RenderContext = Self.context()
        let scene: PartGlueScene = PartGlueScene()
        scene.makesUnlit = false
        scene.failSetupForTesting = true
        try scene.setup(context)
        #expect(scene.fallback == nil)
        #expect(scene.fallbackReason == Life.setupFailureReason)
        scene.teardown(context)
    }

    @Test func refusalSeamThrowsItsOwnTextBeforeAnyBuild() {
        let context: RenderContext = Self.context()
        let parts: LitPartDrawing<String> = LitPartDrawing<String>(label: "lit-glue-refusal",
                                                                    programs: PartGlueScene.program)
        parts.update([LitPart(key: "quad", mesh: Mesh.plane(), programClass: 0)])
        parts.refuseBuildsForTesting = Self.refusal
        #expect(throws: PartMeshInjectedFailure(description: Self.refusal)) {
            try parts.sync(context.resources)
        }
        #expect(parts.partBuilds == 0)
        #expect(parts.programBuilds == 0)
        #expect(parts.needsSync, "a refused sync stays pending")
        parts.refuseBuildsForTesting = nil
        parts.failAfterBuildsForTesting = 0
        #expect(throws: PartMeshInjectedFailure(description: "renderer build 1 refused by the test seam")) {
            try parts.sync(context.resources)
        }
        parts.release()
    }

    @Test func drawWithoutSyncFirstSkipsTheSync() throws {
        let empty: RenderContext = Self.context(size: 0)
        let parts: LitPartDrawing<String> = LitPartDrawing<String>(label: "lit-glue-draw",
                                                                    programs: PartGlueScene.program)
        parts.update([LitPart(key: "quad", mesh: Mesh.plane(), programClass: 0)])
        parts.refuseBuildsForTesting = Self.refusal
        var uniformCalls: Int = 0
        try parts.draw(context: empty, order: [0], syncFirst: false) { _, _, _ in uniformCalls += 1 }
        #expect(parts.needsSync, "no sync ran")
        #expect(uniformCalls == 0, "a zero-sized context draws nothing")
        #expect(throws: PartMeshInjectedFailure(description: Self.refusal)) {
            try parts.draw(context: empty, order: [0]) { _, _, _ in }
        }
        parts.release()
    }
}
#endif
