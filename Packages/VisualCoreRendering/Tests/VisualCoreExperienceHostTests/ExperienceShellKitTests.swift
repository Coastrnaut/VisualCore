// ExperienceShellKitTests — feature R03-G05-10 T-R03G0510-002 (agent A) (FR-R03G0510-012; research R2, lifts P1,
// P2, P3; contracts/api.md). Proves `ExperienceShellKit`, `PresenterChecks`, `FaultChecks` and
// `ExperiencePortForwarder` on a tiny test-only presenter over the sample core (`SampleExperienceCore<NoFault>`,
// seed 0: the marker starts at (13, 12), the target is (4, 0)). The presenter clears to a dark backdrop with a light
// centre square, so every frame is non-blank and both backdrop corners are `dark`; it holds one texture while set
// up. The sample has no levels: its "level id" is "sample-1", a "win" walks the marker onto the target (outcome
// `target-reached`), and F025's "open" is `ping`. Every check must record no issue; the negative cases prove the
// recorded texts. Runs on iOS simulators (a render host per check). Seed 0; small frames; two memory cycles (the
// check's arithmetic is the same for twelve); no sleep, no clock, no wall-clock assertion.
import SwiftUI
import UIKit
import XCTest
import CVisualCoreGL
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreTestSupport

/// The issues a kit recorded, in order (test only).
final class KitIssueLog {
    /// The recorded texts.
    private(set) var texts: [String] = []

    /// Records `text`.
    func add(_ text: String) {
        texts.append(text)
    }
}

/// A dark backdrop with a light centre square over the sample core; one texture while set up (test only).
@MainActor
final class KitPresenter: ExperiencePresenter {
    typealias Core = SampleExperienceCore<NoFault>

    /// Whether the shell was made with reduce motion (the presenter draws the same either way).
    let reduceMotion: Bool
    /// The class the two backdrop probes declare (`dark` unless a test asks for a wrong one).
    var probeClass: String = FrameColorClass.dark.rawValue
    private var texture: Texture?

    init(reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
    }

    func setup(_ context: RenderContext) throws {
        texture = try context.resources.makeTexture(width: 1, height: 1, label: "shell-kit")
    }

    func draw(_ core: Core, tier: Int, context: RenderContext, frame: FrameInfo) throws {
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
        guard let texture else { return }
        context.resources.release(texture)
        self.texture = nil
    }

    func probes(_ core: Core) -> [FrameProbe] {
        [FrameProbe(name: "backdrop-top-left", x: 0.02, y: 0.02, expected: probeClass),
         FrameProbe(name: "backdrop-bottom-left", x: 0.02, y: 0.98, expected: probeClass)].compactMap { $0 }
    }

    func describe(_ core: Core) -> String {
        "marker at \(core.x), \(core.y)"
    }

    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(EmptyView())
    }
}

@MainActor
final class ExperienceShellKitTests: XCTestCase {
    typealias Kit = ExperienceShellKit<KitPresenter>

    /// The sample's one "level".
    static let levelID: String = "sample-1"
    /// The sample's solved outcome.
    static let solvedCode: String = "target-reached"
    /// The nudge: one cell left (13 → 12 → 11 for the two nudges of F022).
    static let nudge: Kit.Nudge = { _ in (control: "move", values: [-1, 0]) }
    /// The probe names the presenter declares.
    static let probeNames: [String] = ["backdrop-top-left", "backdrop-bottom-left"]

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog, id: ExperienceID? = SampleExperience.id) -> Kit {
        Kit(id: id, name: "SampleExperience", levelID: { _ in Self.levelID }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> ExperienceShell<KitPresenter> in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// Walks the marker onto the target (the sample's "win"; every number is the same level).
    func win(_ kit: Kit) -> Kit.Win {
        { (shell: ExperienceShell<KitPresenter>, number: Int) throws in
            for _ in 0..<32 {
                let core: SampleExperienceCore<NoFault> = try kit.core(shell)
                if core.x == core.targetX && core.y == core.targetY { break }
                let dx: Double = Double((core.targetX - core.x).signum())
                let dy: Double = Double((core.targetY - core.y).signum())
                kit.send(shell, [(control: "move", values: [dx, dy])], label: "win \(number)")
            }
            kit.expect(shell.engine.outcome?.code == Self.solvedCode, "win \(number): not on the target")
        }
    }

    // MARK: - P1 ExperienceShellKit

    func testTheKitOpensDrawsAndClosesCleanly() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: ExperienceShell<KitPresenter> = try await kit.open()
        XCTAssertEqual(shell.state, .active)
        XCTAssertEqual(try kit.levelID(shell), Self.levelID)
        let core: SampleExperienceCore<NoFault> = try kit.core(shell)
        XCTAssertEqual(core.x, 13)
        XCTAssertEqual(core.y, 12)
        let bareOpening: String = try await kit.bareDigest([])
        XCTAssertEqual(try kit.digest(shell), bareOpening)
        kit.send(shell, [(control: "move", values: [-1, 0])], label: "move")
        let bareMoved: String = try await kit.bareDigest([(control: "move", values: [-1, 0])])
        XCTAssertEqual(try kit.digest(shell), bareMoved)
        let host: RenderHost = try kit.laidOutHost(shell.scene)
        XCTAssertTrue(kit.drawLive(host))
        let live: Kit.LivePixels = kit.livePixels(host)
        XCTAssertTrue(FrameChecks.isNonBlank(live.rgba, width: live.width, height: live.height))
        XCTAssertEqual(kit.probeMismatches(shell.frameProbes, rgba: live.rgba, width: live.width,
                                           height: live.height), [])
        XCTAssertEqual(kit.probeClasses(shell.frameProbes),
                       ["backdrop-top-left": "dark", "backdrop-bottom-left": "dark"])
        XCTAssertTrue(kit.nonBlank(try kit.still(host)))
        XCTAssertEqual(try kit.still(host, width: 40, height: 20).width, 40)
        XCTAssertEqual(kit.refusal { try shell.setQualityTier(3) }, .invalidTier(3, tiers: 3))
        XCTAssertNil(kit.refusal { try shell.setQualityTier(1) })
        try kit.close(shell, host, label: "kit")
        XCTAssertEqual(log.texts, [])
    }

    func testTheKitRecordsTheGamesTexts() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: ExperienceShell<KitPresenter> = try await kit.open()
        kit.send(shell, [(control: "move", values: [0, 0])], label: "still")
        _ = try await kit.bareDigest([(control: "move", values: [0, 0])])
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "texts")
        XCTAssertEqual(log.texts, ["still: move [0.0, 0.0] gave action.rule.sample.no-move",
                                   "bare move [0.0, 0.0]: action.rule.sample.no-move"])
        XCTAssertThrowsError(try kit.core(shell)) { (error: any Error) in
            XCTAssertEqual(error as? ExperienceShellKitFailure, ExperienceShellKitFailure("the shell has no core"))
        }
        let missing: Kit = makeKit(log, id: nil)
        XCTAssertThrowsError(try missing.make()) { (error: any Error) in
            XCTAssertEqual(String(describing: error), "SampleExperience.id is nil")
        }
    }

    // MARK: - P2 PresenterChecks

    func testEveryPresenterCheckPassesOnTheKitPresenter() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let declared: [String: String] = ["backdrop-top-left": "dark", "backdrop-bottom-left": "dark"]
        try await PresenterChecks.opening(kit, openingID: Self.levelID, solvedCode: Self.solvedCode,
                                          probes: .named(Self.probeNames, colorClass: "dark", declared: declared),
                                          win: win(kit))
        try await PresenterChecks.tiers(kit, nudge: Self.nudge, coreTier: { $0.tier })
        try await PresenterChecks.deactivation(kit)
        try await PresenterChecks.memoryWarning(kit, nudge: Self.nudge)
        try await PresenterChecks.memoryCycles(kit, nudge: Self.nudge, cycles: 2,
                                               isolatedKey: "SHELL_KIT_TESTS_MEMORY_ISOLATED")
        XCTAssertEqual(log.texts, [])
        XCTAssertEqual(PresenterChecks.spelled(4), "four")
        XCTAssertEqual(PresenterChecks.spelled(13), "13")
    }

    func testTheOpeningCheckRecordsWrongProbes() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        try await PresenterChecks.opening(kit, openingID: Self.levelID, solvedCode: Self.solvedCode,
                                          probes: .exact([]), win: win(kit))
        XCTAssertEqual(log.texts, ["probes [\"backdrop-top-left\", \"backdrop-bottom-left\"] are the declared "
                                   + "backdrop probes"])
    }

    // MARK: - P3 FaultChecks

    func testEverySharedFaultCheckPassesOnTheKitPresenter() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        try await FaultChecks.contextRecreation(kit, nudge: Self.nudge)
        try await FaultChecks.rapidPauseResume(kit, nudge: Self.nudge)
        try await FaultChecks.nanPayload(kit) { _ in
            (handle: (control: (control: "move", values: [0, Double.nan]), label: "NaN move"),
             port: (control: (control: "tone", values: [Double.nan]), label: "NaN tone"))
        }
        try await FaultChecks.endOfLevelSave(kit, solvedCode: Self.solvedCode, win: win(kit))
        try await FaultChecks.tierSwitch(kit, nudge: Self.nudge, tiers: [0, 2, 0])
        try await FaultChecks.rotation(kit, nudge: Self.nudge)
        try await FaultChecks.motionReduction(kit, nudge: Self.nudge,
                                              then: [(control: "tone", values: [0.5]), (control: "ping", values: [])])
        try await FaultChecks.corruptSave(kit, nudge: Self.nudge, tamperedPayload: #"{"x":1}"#)
        try await FaultChecks.memoryWarning(kit, nudge: Self.nudge)
        try await FaultChecks.cameraClipping(kit, nudge: Self.nudge)
        try await FaultChecks.lostSurface(kit, nudge: Self.nudge)
        try await FaultChecks.diskWriteInterruption(kit, nudge: Self.nudge)
        try await FaultChecks.restartedProcess(kit, nudge: Self.nudge)
        try await FaultChecks.longProceduralScene(kit, win: win(kit), open: (control: "ping", values: []),
                                                  openedID: Self.levelID)
        // The sample core counts a tick per drawn frame (`SampleExperienceCore.update`), so the two checks that
        // draw between their digests see it change; the games' cores do not tick on frames. Every other check holds.
        XCTAssertEqual(log.texts, ["rotation changed the digest", "the surface loss changed the digest"])
        XCTAssertEqual(FaultChecks.firstNonFinite([0, .nan, .infinity]), 1)
        XCTAssertEqual(FaultChecks.firstNonFinite([1, 2]), 0)
    }

    func testTheNaNCheckRecordsAnAcceptedPayload() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        try await FaultChecks.nanPayload(kit) { _ in
            (handle: (control: (control: "ping", values: []), label: "NaN ping"),
             port: (control: (control: "tone", values: [Double.nan]), label: "NaN tone"))
        }
        XCTAssertEqual(log.texts, ["NaN ping: accepted", "a refused action is no revision"])
    }

    // MARK: - P3 ExperiencePortForwarder

    func testTheForwarderSendsMappedActionsInOrder() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: ExperienceShell<KitPresenter> = try await kit.open()
        let forwarder: ExperiencePortForwarder<Int> = ExperiencePortForwarder(port: shell.port) { (step: Int) in
            (control: "move", values: [Double(step), 0])
        }
        let revision: Int = shell.port.revision
        forwarder.deliver([-1, 0])
        XCTAssertEqual(forwarder.sent, ["move [-1.0, 0.0]", "move [0.0, 0.0]"])
        XCTAssertEqual(forwarder.results.first, .accepted)
        XCTAssertEqual(forwarder.results.last?.code, "action.rule.sample.no-move")
        XCTAssertEqual(shell.port.revision, revision + 1)
        XCTAssertEqual(ExperiencePortForwarder<Int>.text((control: "dial.turn", values: [0, 1])),
                       "dial.turn [0.0, 1.0]")
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "forwarder")
        XCTAssertEqual(log.texts, [])
    }
}
