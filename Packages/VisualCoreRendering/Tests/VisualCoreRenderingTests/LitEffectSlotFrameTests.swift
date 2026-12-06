// LitEffectSlotFrameTests — feature R03-G07-10 (T-R03G0710-002, FR-R03G0710-012, research R2 lift B1;
// contracts/api.md §B1). iOS simulator tests of the five per-frame steps of the shared lit effect slot. No GL: a
// `FrameFakeScene` (a `RenderScene` holding a separate `FrameFakeLit`, `LitFallbackReporting`) is installed on a
// context over a fresh registry; its render can flip the lit drawing's fallback and can throw, and it counts its
// renders and teardowns. Covered: `dropIfLevelChanged` tears down and clears `drawn` only for another level (true
// then); `syncMesh` calls `update` only when `meshChanged` and always stores the key; `syncTier` applies and stores
// only a new tier; `syncOrbit` ignores nil and an unchanged orbit; `renderNoting` notes the frame and calls
// `fallbackFlipped` exactly when the fallback state changed during the render, and a render that throws (also after
// flipping) rethrows without noting the frame or reporting the flip, the copied lines' order. Explicit types, plain
// loops, no wall-clock asserts.
#if os(iOS)
import Testing
import VisualCoreDiagnostics
import VisualCoreMath
import VisualCoreScenes
@testable import VisualCoreRendering

/// A render that fails on purpose.
struct FrameRenderFailure: Error, CustomStringConvertible {
    /// The fixed text of the failure.
    var description: String { "injected render failure" }
}

/// A lit drawing apart from its scene: a settable fallback and counts of the mesh updates and cameras it received.
@MainActor
final class FrameFakeLit: LitFallbackReporting {
    var fallbackReason: String?
    var updates: Int = 0
    var cameras: Int = 0
    func releaseGPU() {}
}

/// A scene around a `FrameFakeLit`: counts renders, tier looks and teardowns; its render can set or clear the lit
/// drawing's fallback (`fallbackAfterRender`) and then throw (`throwsOnRender`).
@MainActor
final class FrameFakeScene: RenderScene {
    let lit: FrameFakeLit = FrameFakeLit()
    var fallbackAfterRender: String??
    var throwsOnRender: Bool = false
    var looks: [Int] = []
    private(set) var renders: Int = 0
    private(set) var teardowns: Int = 0

    func setup(_ context: RenderContext) throws {}

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        renders += 1
        if let fallbackAfterRender { lit.fallbackReason = fallbackAfterRender }
        if throwsOnRender { throw FrameRenderFailure() }
    }

    func teardown(_ context: RenderContext) { teardowns += 1 }
}

/// A snapshot key with a mesh part and a part that changes no mesh, as the games' keys.
struct FrameTestKey: Equatable {
    var meshKey: Int
    var tint: Int
}

/// The slot type of these tests.
typealias FrameSlot = LitEffectSlot<FrameFakeScene, FrameFakeLit, FrameTestKey>

@Suite(.serialized) @MainActor struct LitEffectSlotFrameTests {
    /// A context over a fresh registry; the fake scene makes no GL call.
    static func context() -> RenderContext {
        RenderContext(generation: 0, pixelWidth: 8, pixelHeight: 8, framebuffer: 0,
                      resources: ResourceRegistry(budget: ResourceBudget(), generation: 0))
    }

    static func frame(_ index: Int) -> FrameInfo {
        FrameInfo(index: index, time: Double(index) / 60, delta: 1.0 / 60, targetTimestamp: 0)
    }

    /// A slot holding `scene` with key `key` and tier `tier` (no orbit, no lit frame).
    static func installed(_ scene: FrameFakeScene, key: FrameTestKey?, tier: Int,
                          lit: Bool = true) throws -> FrameSlot {
        let slot: FrameSlot = lit
            ? FrameSlot(requiresLitFrame: true, lit: { (held: FrameFakeScene) in held.lit })
            : FrameSlot(requiresLitFrame: true, lit: { (_: FrameFakeScene) in nil })
        try slot.install(key: key, tier: tier, context: context()) { scene }
        return slot
    }

    static func orbit(yaw: Double) throws -> BoundedOrbit {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 1...10,
                                                  target: Vec3(0, 0, 0), authoredYaw: yaw, authoredPitch: 0,
                                                  authoredDistance: 5)
        return BoundedOrbit(limits: limits)
    }

    /// The games' mesh comparison.
    nonisolated static func meshChanged(_ held: FrameTestKey?, _ new: FrameTestKey?) -> Bool {
        held?.meshKey != new?.meshKey
    }

    @Test func dropIfLevelChangedDropsOnlyForAnotherLevel() throws {
        let context: RenderContext = Self.context()
        let empty: FrameSlot = FrameSlot(requiresLitFrame: true, lit: { (held: FrameFakeScene) in held.lit })
        var drawn: String? = "level-1"
        #expect(!empty.dropIfLevelChanged("level-2", drawn: &drawn, context: context), "no effect, nothing to drop")
        #expect(drawn == "level-1")
        let scene: FrameFakeScene = FrameFakeScene()
        let slot: FrameSlot = try Self.installed(scene, key: FrameTestKey(meshKey: 1, tint: 0), tier: 1)
        #expect(!slot.dropIfLevelChanged("level-1", drawn: &drawn, context: context), "same level keeps the effect")
        #expect(drawn == "level-1" && slot.effect === scene && scene.teardowns == 0)
        #expect(slot.dropIfLevelChanged("level-2", drawn: &drawn, context: context))
        #expect(drawn == nil, "drawn cleared")
        #expect(scene.teardowns == 1 && slot.effect == nil)
        #expect(slot.drawnKey == nil && slot.drawnTier == nil && slot.drawnOrbit == nil)
        #expect(!slot.dropIfLevelChanged("level-2", drawn: &drawn, context: context), "dropped once only")
        #expect(scene.teardowns == 1)
        let again: FrameFakeScene = FrameFakeScene()
        try slot.install(key: nil, tier: 0, context: context) { again }
        var unset: String?
        #expect(slot.dropIfLevelChanged("level-3", drawn: &unset, context: context), "an unknown level is another")
        #expect(again.teardowns == 1 && unset == nil)
    }

    @Test func syncMeshUpdatesOnlyOnAMeshChangeAndAlwaysStoresTheKey() throws {
        let scene: FrameFakeScene = FrameFakeScene()
        let slot: FrameSlot = try Self.installed(scene, key: FrameTestKey(meshKey: 1, tint: 0), tier: 0)
        let keys: [FrameTestKey?] = [FrameTestKey(meshKey: 1, tint: 0), FrameTestKey(meshKey: 1, tint: 4),
                                     FrameTestKey(meshKey: 2, tint: 4), nil, nil, FrameTestKey(meshKey: 2, tint: 0)]
        let expectedUpdates: [Int] = [0, 0, 1, 2, 2, 3]
        for i in 0..<keys.count {
            var received: FrameFakeLit?
            slot.syncMesh(keys[i], meshChanged: Self.meshChanged) { (lit: FrameFakeLit) in
                received = lit
                lit.updates += 1
            }
            #expect(scene.lit.updates == expectedUpdates[i], "step \(i)")
            #expect(received == nil || received === scene.lit, "update receives the lit drawing")
            #expect(slot.drawnKey == keys[i], "the key is stored at step \(i)")
        }
        let bare: FrameSlot = try Self.installed(FrameFakeScene(), key: nil, tier: 0, lit: false)
        var calls: Int = 0
        bare.syncMesh(FrameTestKey(meshKey: 9, tint: 0), meshChanged: Self.meshChanged) { (_: FrameFakeLit) in
            calls += 1
        }
        #expect(calls == 0, "no lit drawing, no update")
        #expect(bare.drawnKey == FrameTestKey(meshKey: 9, tint: 0), "the key is stored without a lit drawing")
    }

    @Test func syncTierAppliesAndStoresOnlyANewTier() throws {
        let scene: FrameFakeScene = FrameFakeScene()
        let slot: FrameSlot = try Self.installed(scene, key: nil, tier: 1)
        let tiers: [Int] = [1, 2, 2, 0, 1, 1]
        let expectedLooks: [[Int]] = [[], [2], [2], [2, 0], [2, 0, 1], [2, 0, 1]]
        for i in 0..<tiers.count {
            slot.syncTier(tiers[i]) { (held: FrameFakeScene) in held.looks.append(tiers[i]) }
            #expect(scene.looks == expectedLooks[i], "step \(i)")
            #expect(slot.drawnTier == tiers[i])
        }
        slot.teardown(Self.context())
        var calls: Int = 0
        slot.syncTier(3) { (_: FrameFakeScene) in calls += 1 }
        #expect(calls == 0 && slot.drawnTier == nil, "no effect scene, nothing applied or stored")
    }

    @Test func syncOrbitIgnoresNilAndAnUnchangedOrbit() throws {
        let scene: FrameFakeScene = FrameFakeScene()
        let slot: FrameSlot = try Self.installed(scene, key: nil, tier: 0)
        let first: BoundedOrbit = try Self.orbit(yaw: 0)
        let second: BoundedOrbit = try Self.orbit(yaw: 0.5)
        let orbits: [BoundedOrbit?] = [nil, first, first, nil, second, second, first]
        let expectedCameras: [Int] = [0, 1, 1, 1, 2, 2, 3]
        let expectedHeld: [BoundedOrbit?] = [nil, first, first, first, second, second, first]
        for i in 0..<orbits.count {
            slot.syncOrbit(orbits[i]) { (lit: FrameFakeLit) in lit.cameras += 1 }
            #expect(scene.lit.cameras == expectedCameras[i], "step \(i)")
            #expect(slot.drawnOrbit == expectedHeld[i], "step \(i)")
        }
        let bare: FrameSlot = try Self.installed(FrameFakeScene(), key: nil, tier: 0, lit: false)
        var calls: Int = 0
        bare.syncOrbit(first) { (_: FrameFakeLit) in calls += 1 }
        #expect(calls == 0 && bare.drawnOrbit == nil, "no lit drawing, no camera and no store")
    }

    @Test func renderNotingNotesTheFrameAndReportsAFlip() throws {
        let context: RenderContext = Self.context()
        let scene: FrameFakeScene = FrameFakeScene()
        let slot: FrameSlot = try Self.installed(scene, key: nil, tier: 0)
        // Per step: the fallback the render leaves (outer nil: unchanged), whether a flip is reported, lit frame.
        let after: [String??] = [nil, .some("draw failed"), nil, .some("still failing"), .some(nil), nil]
        let flips: [Bool] = [false, true, false, false, true, false]
        let litFrames: [Bool] = [true, false, false, false, true, true]
        var reported: Int = 0
        for i in 0..<after.count {
            scene.fallbackAfterRender = after[i]
            var flipped: Bool = false
            try slot.renderNoting(scene, lit: scene.lit, context: context, frame: Self.frame(i)) {
                flipped = true
                reported += 1
            }
            #expect(flipped == flips[i], "step \(i)")
            #expect(slot.litFrameDrawn == litFrames[i], "the frame is noted at step \(i)")
            #expect(scene.renders == i + 1)
        }
        #expect(reported == 2)
    }

    @Test func renderNotingRethrowsWithoutNotingOrReporting() throws {
        let context: RenderContext = Self.context()
        let scene: FrameFakeScene = FrameFakeScene()
        let slot: FrameSlot = try Self.installed(scene, key: nil, tier: 0)
        try slot.renderNoting(scene, lit: scene.lit, context: context, frame: Self.frame(0)) {}
        #expect(slot.litFrameDrawn)
        let cases: [String??] = [nil, .some("draw failed")]
        for i in 0..<cases.count {
            scene.fallbackAfterRender = cases[i]
            scene.throwsOnRender = true
            var flipped: Bool = false
            var thrown: String?
            do {
                try slot.renderNoting(scene, lit: scene.lit, context: context, frame: Self.frame(i + 1)) {
                    flipped = true
                }
            } catch {
                thrown = "\(error)"
            }
            #expect(thrown == "injected render failure", "case \(i)")
            #expect(!flipped, "a render that throws reports no flip, case \(i)")
            #expect(slot.litFrameDrawn, "a render that throws notes no frame, case \(i)")
        }
        #expect(scene.lit.fallbackReason == "draw failed", "the flip happened inside the failed render")
        scene.throwsOnRender = false
        scene.fallbackAfterRender = nil
        var flipped: Bool = false
        try slot.renderNoting(scene, lit: scene.lit, context: context, frame: Self.frame(3)) { flipped = true }
        #expect(!flipped, "the state before this render already fell back")
        #expect(!slot.litFrameDrawn, "the fallback frame is noted")
    }
}
#endif
