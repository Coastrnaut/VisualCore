// FaultChecksShaderAndReleaseTests — feature R03-G05-10 T-R03G0510-031, T-R03G0510-032 (convergence round 1;
// FR-R03G0510-012). Proves `FaultChecks.shaderFallbackAndRetry`, `FaultChecks.twoFingerEvents` and
// `FaultChecks.twoFingerRelease` on a test lit scene and the kit presenter of `ExperienceShellKitTests`: the passing
// paths record nothing and a broken drawing or a miscount is recorded with its text.
import XCTest
import CVisualCoreGL
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport

/// A lit drawing stand-in: one "lit part" while set up, none after a refused setup or a teardown; a dark backdrop
/// with a light centre square either way (test only).
@MainActor
final class FaultLitScene: RenderScene, LitFallbackReporting {
    /// Refuse the next setups (the games' `failSetupForTesting`).
    var failSetup: Bool = false
    /// Report no reason even when the setup is refused (a broken drawing).
    var hidesReason: Bool = false
    /// The live lit parts.
    private(set) var parts: Int = 0
    private(set) var fallbackReason: String?

    func setup(_ context: RenderContext) throws {
        if failSetup {
            fallbackReason = hidesReason ? nil : "program refused"
            parts = 0
        } else {
            fallbackReason = nil
            parts = 1
        }
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        vcglClearColor(0.04, 0.04, 0.06, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        guard width >= 4, height >= 4 else { return }
        vcglEnable(GLenum(GL_SCISSOR_TEST))
        vcglScissor(GLint(width / 4), GLint(height / 4), GLsizei(width / 2), GLsizei(height / 2))
        vcglClearColor(0.9, 0.9, 0.9, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        vcglDisable(GLenum(GL_SCISSOR_TEST))
    }

    func teardown(_ context: RenderContext) {
        parts = 0
    }

    func releaseGPU() {
        parts = 0
    }
}

@MainActor
final class FaultChecksShaderAndReleaseTests: XCTestCase {
    typealias Kit = ExperienceShellKit<KitPresenter>

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> ExperienceShell<KitPresenter> in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// A three-event gesture of pointer 1 (began, moved, ended), as a carry or a twist gives it.
    static let gesture: [PointerEvent] = [
        PointerEvent(id: 1, phase: .began, location: Vec2(10, 10), timestamp: 1),
        PointerEvent(id: 1, phase: .moved, location: Vec2(20, 10), timestamp: 1.05),
        PointerEvent(id: 1, phase: .ended, location: Vec2(30, 10), timestamp: 1.1)]

    func testTheShaderFallbackAndRetryPassesOnADrawingThatFallsBackAndRecovers() throws {
        let log: KitIssueLog = KitIssueLog()
        let scene: FaultLitScene = FaultLitScene()
        try FaultChecks.shaderFallbackAndRetry(makeKit(log), drawing: scene, gpuParts: { $0.parts },
                                               failSetup: { $0.failSetup = $1 })
        XCTAssertEqual(log.texts, [])
        XCTAssertFalse(scene.failSetup, "the refusal is lifted for the retry")
    }

    func testTheShaderFallbackRecordsAMissingReason() throws {
        let log: KitIssueLog = KitIssueLog()
        let scene: FaultLitScene = FaultLitScene()
        scene.hidesReason = true
        try FaultChecks.shaderFallbackAndRetry(makeKit(log), drawing: scene, gpuParts: { $0.parts },
                                               failSetup: { $0.failSetup = $1 })
        XCTAssertEqual(log.texts, ["a refused program reports a typed reason"])
    }

    func testTheTwoFingerEventsInterleaveTheRestingPointer() {
        let events: [PointerEvent] = FaultChecks.twoFingerEvents(Self.gesture, second: Vec2(50, 50), secondBegan: 1)
        XCTAssertEqual(events.map(\.id), [1, 2, 1, 1, 2])
        XCTAssertEqual(events.map(\.phase), [.began, .began, .moved, .ended, .ended])
        XCTAssertEqual(events[3].location, Vec2(30, 10))
        XCTAssertEqual(events[3].timestamp, 1.1)
        XCTAssertEqual(events[4].timestamp, 1.1)
        XCTAssertEqual(events[4].location, Vec2(50, 50))
        XCTAssertEqual(FaultChecks.twoFingerEvents([Self.gesture[0]], second: Vec2(0, 0), secondBegan: 1).count, 1)
    }

    func testTheTwoFingerReleasePassesWhenTheShellCountsAsThePureInteraction() async throws {
        let log: KitIssueLog = KitIssueLog()
        var fed: [[PointerEvent]] = []
        try await FaultChecks.twoFingerRelease(makeKit(log), gesture: Self.gesture, second: Vec2(50, 50),
                                               secondBegan: 1, pure: { _ in 0 },
                                               pointer: { (_, events: [PointerEvent]) -> Int in
                                                   fed.append(events)
                                                   return 0
                                               })
        XCTAssertEqual(log.texts, [])
        XCTAssertEqual(fed.map(\.count), [5, 2], "the two-finger sequence, then the repeated ends")
    }

    func testTheTwoFingerReleaseRecordsAMiscountAndARepeatedAction() async throws {
        let log: KitIssueLog = KitIssueLog()
        try await FaultChecks.twoFingerRelease(makeKit(log), gesture: Self.gesture, second: Vec2(50, 50),
                                               secondBegan: 1, pure: { _ in 1 },
                                               pointer: { (_, _) -> Int in 0 },
                                               repeatedText: "repeated ends added a turn")
        XCTAssertEqual(log.texts, ["two-finger release: 0 accepted, pure 1"])
        let second: KitIssueLog = KitIssueLog()
        try await FaultChecks.twoFingerRelease(makeKit(second), gesture: Self.gesture, second: Vec2(50, 50),
                                               secondBegan: 1, pure: { _ in 0 },
                                               pointer: { (_, events: [PointerEvent]) -> Int in
                                                   events.count == 2 ? 1 : 0
                                               },
                                               repeatedText: "repeated ends added a turn")
        XCTAssertEqual(second.texts, ["repeated ends added a turn"])
    }
}
