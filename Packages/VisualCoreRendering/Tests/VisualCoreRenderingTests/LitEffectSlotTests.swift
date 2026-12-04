// LitEffectSlotTests — feature R03-G04-10 (T-R03G0410-004, research R2 L7/L8; contracts/api.md
// §VisualCoreRendering). iOS simulator tests of the shared lit effect slot. The gate and state tests need no GL: a
// `FakeLitScene` (a `RenderScene` that is its own lit drawing, `LitFallbackReporting`) is installed on a context over
// a fresh registry and counts its setup, resize, teardown and `releaseGPU` calls. The probes gate is checked for both
// `requiresLitFrame` values (false: lit drawing present and not falling back; true: also a lit frame noted since the
// scene was made or set up again), a builder or setup that throws stores nothing, `teardown` forgets the drawn key,
// tier, orbit and lit frame. The GPU test runs on a real `RenderHost`: a `SlotHostScene` warms two programs
// (`WarmProgramSet`) and installs a lit scene that allocates a buffer, then teardown (slot first, warmed programs
// after, the presenters' order) leaves the registry at the baseline of live objects with no leak. Explicit types,
// plain loops, no wall-clock asserts.
#if os(iOS)
import Testing
import VisualCoreDiagnostics
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

/// A setup that fails on purpose.
struct InjectedSetupFailure: Error, CustomStringConvertible {
    /// The fixed text of the failure.
    var description: String { "injected setup failure" }
}

/// A scene that is its own lit drawing: counts the forwarded calls, optionally allocates one GPU buffer in setup
/// (released in teardown) and reports a settable fallback.
@MainActor
final class FakeLitScene: RenderScene, LitFallbackReporting {
    var fallbackReason: String?
    var allocates: Bool = false
    var failsSetup: Bool = false
    private(set) var setups: Int = 0
    private(set) var resizes: Int = 0
    private(set) var teardowns: Int = 0
    private(set) var releases: Int = 0
    private(set) var buffer: GPUBuffer?

    func setup(_ context: RenderContext) throws {
        setups += 1
        if failsSetup { throw InjectedSetupFailure() }
        if allocates, buffer == nil { buffer = try context.resources.makeBuffer(bytes: 256, label: "lit-slot-test") }
    }

    func resize(_ context: RenderContext) { resizes += 1 }

    func render(_ context: RenderContext, frame: FrameInfo) throws {}

    func teardown(_ context: RenderContext) {
        teardowns += 1
        if let buffer { context.resources.release(buffer) }
        buffer = nil
    }

    func releaseGPU() { releases += 1 }
}

/// The slot type of these tests: the scene is its own lit drawing, keys are strings.
typealias FakeSlot = LitEffectSlot<FakeLitScene, FakeLitScene, String>

/// A host scene laid out as the presenters' GPU part: warm, then install the lit scene in setup; slot teardown, then
/// release the warmed programs in teardown.
@MainActor
final class SlotHostScene: RenderScene {
    let slot: FakeSlot
    var warm: WarmProgramSet
    let lit: FakeLitScene

    init() {
        slot = FakeSlot(requiresLitFrame: true, lit: { (scene: FakeLitScene) in scene })
        warm = WarmProgramSet()
        lit = FakeLitScene()
    }

    func setup(_ context: RenderContext) throws {
        warm.warm([WarmTestSources.good("slot-a", 1, 0, 0), WarmTestSources.good("slot-b", 0, 0, 1)],
                  registry: context.resources)
        if try !slot.setUpAgain(context) {
            lit.allocates = true
            try slot.install(key: "level-1", tier: 2, context: context) { lit }
        }
    }

    func resize(_ context: RenderContext) { slot.resize(context) }

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let drawing = slot.drawing else { return }
        slot.noteRendered(drawing)
    }

    func teardown(_ context: RenderContext) {
        slot.teardown(context)
        warm.release(context.resources)
    }
}

@Suite(.serialized) @MainActor struct LitEffectSlotTests {
    /// A context over a fresh registry; the fake scenes make no GL call unless they allocate.
    static func context() -> RenderContext {
        RenderContext(generation: 0, pixelWidth: 8, pixelHeight: 8, framebuffer: 0,
                      resources: ResourceRegistry(budget: ResourceBudget(), generation: 0))
    }

    static func slot(requiresLitFrame: Bool) -> FakeSlot {
        FakeSlot(requiresLitFrame: requiresLitFrame, lit: { (scene: FakeLitScene) in scene })
    }

    static func orbit() throws -> BoundedOrbit {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 1...10,
                                                  target: Vec3(0, 0, 0), authoredYaw: 0, authoredPitch: 0,
                                                  authoredDistance: 5)
        return BoundedOrbit(limits: limits)
    }

    @Test func gateWithoutLitFrameFollowsTheDrawingAndItsFallback() throws {
        let context: RenderContext = Self.context()
        let slot: FakeSlot = Self.slot(requiresLitFrame: false)
        #expect(slot.requiresLitFrame == false)
        #expect(!slot.probesAllowed, "no probes before a scene exists")
        let lit: FakeLitScene = FakeLitScene()
        try slot.install(key: "k", tier: 1, context: context) { lit }
        #expect(slot.probesAllowed, "Helix and Ripple timing: probes as soon as the lit drawing exists")
        lit.fallbackReason = "program failed"
        #expect(!slot.probesAllowed, "none while falling back")
        lit.fallbackReason = nil
        #expect(slot.probesAllowed)
        slot.teardown(context)
        #expect(!slot.probesAllowed, "none after teardown")
    }

    @Test func gateWithLitFrameWaitsForALitFrame() throws {
        let context: RenderContext = Self.context()
        let slot: FakeSlot = Self.slot(requiresLitFrame: true)
        let lit: FakeLitScene = FakeLitScene()
        try slot.install(key: "k", tier: 0, context: context) { lit }
        #expect(!slot.probesAllowed, "Prism timing: none before a lit frame was drawn")
        slot.noteRendered(lit)
        #expect(slot.litFrameDrawn)
        #expect(slot.probesAllowed)
        lit.fallbackReason = "draw failed"
        #expect(!slot.probesAllowed, "none while falling back")
        slot.noteRendered(lit)
        #expect(!slot.litFrameDrawn, "a fallback frame is not a lit frame")
        lit.fallbackReason = nil
        #expect(!slot.probesAllowed, "still none until a lit frame is drawn again")
        slot.noteRendered(lit)
        #expect(slot.probesAllowed)
        #expect(try slot.setUpAgain(context))
        #expect(!slot.litFrameDrawn, "setting up again clears the lit frame")
        #expect(!slot.probesAllowed)
        #expect(lit.setups == 2)
    }

    @Test func installStoresStateOnlyAfterASuccessfulSetup() throws {
        let context: RenderContext = Self.context()
        let slot: FakeSlot = Self.slot(requiresLitFrame: true)
        let failing: FakeLitScene = FakeLitScene()
        failing.failsSetup = true
        var thrown: String?
        do {
            try slot.install(key: "k", tier: 3, context: context) { failing }
        } catch {
            thrown = "\(error)"
        }
        #expect(thrown == "injected setup failure")
        #expect(slot.effect == nil)
        #expect(slot.drawnKey == nil && slot.drawnTier == nil)
        do {
            try slot.install(key: "k", tier: 3, context: context) { throw InjectedSetupFailure() }
        } catch {
            thrown = "builder: \(error)"
        }
        #expect(thrown == "builder: injected setup failure")
        #expect(slot.effect == nil)
        #expect(try !slot.setUpAgain(context), "nothing to set up again")
    }

    @Test func installResizeShedAndTeardownForwardAndForget() throws {
        let context: RenderContext = Self.context()
        let slot: FakeSlot = Self.slot(requiresLitFrame: false)
        let lit: FakeLitScene = FakeLitScene()
        let made: FakeLitScene = try slot.install(key: "level-2", tier: 1, context: context) { lit }
        #expect(made === lit && slot.effect === lit && slot.drawing === lit)
        #expect(slot.drawnKey == "level-2" && slot.drawnTier == 1 && slot.drawnOrbit == nil)
        #expect(!slot.litFrameDrawn)
        slot.drawnOrbit = try Self.orbit()
        slot.noteRendered(lit)
        slot.resize(context)
        slot.shed()
        #expect(lit.setups == 1 && lit.resizes == 1 && lit.releases == 1)
        slot.teardown(context)
        #expect(lit.teardowns == 1)
        #expect(slot.effect == nil && slot.drawing == nil)
        #expect(slot.drawnKey == nil && slot.drawnTier == nil && slot.drawnOrbit == nil)
        #expect(!slot.litFrameDrawn)
        slot.resize(context)
        slot.shed()
        slot.teardown(context)
        #expect(lit.resizes == 1 && lit.releases == 1 && lit.teardowns == 1, "an empty slot forwards nothing")
    }

    @Test func aSceneWithoutALitDrawingDeclaresNoProbes() throws {
        let context: RenderContext = Self.context()
        let slot: FakeSlot = FakeSlot(requiresLitFrame: false, lit: { (_: FakeLitScene) in nil })
        let scene: FakeLitScene = FakeLitScene()
        try slot.install(key: nil, tier: 0, context: context) { scene }
        #expect(slot.effect === scene)
        #expect(slot.drawing == nil)
        #expect(!slot.probesAllowed)
        slot.shed()
        #expect(scene.releases == 0, "no lit drawing, nothing to shed")
    }

    @Test func teardownLeavesNoLiveObjectInTheRegistry() throws {
        let host: RenderHost = try RenderHost(scene: ProbeScene())
        let baseline: Int = host.resources.stats.liveTotal
        let programsBefore: Int = host.resources.stats.liveCount[.program, default: 0]
        let buffersBefore: Int = host.resources.stats.liveCount[.buffer, default: 0]
        let leakedBefore: Int = host.resources.stats.leaked
        let scene: SlotHostScene = SlotHostScene()
        host.replaceScene(scene)
        #expect(scene.warm.failure == nil)
        #expect(scene.warm.count == 2)
        #expect(scene.slot.effect === scene.lit)
        #expect(host.resources.stats.liveCount[.program, default: 0] == programsBefore + 2, "two warmed programs")
        #expect(host.resources.stats.liveCount[.buffer, default: 0] == buffersBefore + 1, "the lit scene's buffer")
        host.replaceScene(ProbeScene())
        #expect(scene.slot.effect == nil)
        #expect(scene.lit.teardowns == 1)
        #expect(scene.warm.count == 0)
        #expect(host.resources.stats.liveTotal == baseline, "teardown left no live object")
        host.destroy()
        #expect(host.resources.stats.leaked == leakedBefore, "leaked GPU objects")
    }
}
#endif
