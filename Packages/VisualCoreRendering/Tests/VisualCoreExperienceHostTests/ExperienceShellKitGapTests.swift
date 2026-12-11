// ExperienceShellKitGapTests — feature R03-G08-10 (lift C6, analysis A20; FR-R03G0810-012). Proves the kit's action
// gap on `KitPresenter` (ExperienceShellKitTests) over the sample core, seed 0: with the default gap 0 `send` runs no
// step (every earlier game sends as before); with gap g `send`, `bareDigest` and `step` run g engine steps before each
// action, the port gains one revision per accepted action only (`ExperienceShell.run(steps:)` refreshes the summary
// without a revision), the shell's digest after `send` equals the bare engine's after the same controls, `step` does
// nothing at gap 0 or outside active, the gap is clamped to 0 … 1,000, and the forwarder's `beforeEach` and
// `FaultChecks.pointerActions`' `beforeEach` run once per action and per event. The sample core advances its phase
// on every step, so a step is visible in its digest. Seed 0; no frame drawn; no sleep, no clock.
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport

@Suite(.serialized) @MainActor struct ExperienceShellKitGapTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>

    /// Two accepted moves of the sample.
    static let moves: [Kit.Control] = [(control: "move", values: [-1, -1]), (control: "move", values: [0, -1])]

    /// A kit over `KitPresenter` with `gap` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog, gap: Int) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", actionGap: gap, levelID: { _ in "sample-1" },
            record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    @Test func theDefaultGapRunsNoStep() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, gap: 0)
        #expect(kit.actionGap == 0)
        let shell: Shell = try await kit.open()
        let revision: Int = shell.port.revision
        kit.send(shell, Self.moves, label: "gap 0")
        #expect(shell.engine.stepIndex == 0, "step \(shell.engine.stepIndex)")
        #expect(shell.port.revision == revision + 2)
        #expect(try kit.digest(shell) == (try await kit.bareDigest(Self.moves)))
        kit.step(shell)
        #expect(shell.engine.stepIndex == 0, "step at gap 0: \(shell.engine.stepIndex)")
        #expect(log.texts == [])
    }

    @Test func aGapRunsItsStepsBeforeEachActionAndOneRevisionPerAction() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, gap: 2)
        let shell: Shell = try await kit.open()
        let opening: String = try kit.digest(shell)
        let revision: Int = shell.port.revision
        kit.send(shell, Self.moves, label: "gap 2")
        #expect(shell.engine.stepIndex == 4, "step \(shell.engine.stepIndex)")
        #expect(shell.port.revision == revision + 2, "revision \(shell.port.revision - revision)")
        #expect(shell.port.summary == shell.accessibilitySummary)
        let sent: String = try kit.digest(shell)
        #expect(sent != opening)
        #expect(sent == (try await kit.bareDigest(Self.moves)), "the bare engine steps as the shell does")
        let ungapped: String = try await makeKit(KitIssueLog(), gap: 0).bareDigest(Self.moves)
        #expect(sent != ungapped, "the steps advance the sample's phase")
        #expect(log.texts == [])
    }

    @Test func stepRunsTheGapOnlyWhileActive() async throws {
        let kit: Kit = makeKit(KitIssueLog(), gap: 3)
        let shell: Shell = try await kit.open()
        let revision: Int = shell.port.revision
        kit.step(shell)
        #expect(shell.engine.stepIndex == 3)
        #expect(shell.port.revision == revision, "a step is no action")
        try shell.suspend()
        kit.step(shell)
        #expect(shell.engine.stepIndex == 3, "no step while suspended: \(shell.engine.stepIndex)")
    }

    @Test func theGapIsClamped() {
        #expect(makeKit(KitIssueLog(), gap: -5).actionGap == 0)
        #expect(makeKit(KitIssueLog(), gap: 5_000).actionGap == 1_000)
        #expect(makeKit(KitIssueLog(), gap: 1).actionGap == 1)
    }

    @Test func theForwarderRunsBeforeEachOncePerAction() async throws {
        let kit: Kit = makeKit(KitIssueLog(), gap: 1)
        let shell: Shell = try await kit.open()
        let forwarder: ExperiencePortForwarder<Int> = ExperiencePortForwarder(
            port: shell.port, map: { (dy: Int) -> Kit.Control in (control: "move", values: [0, Double(dy)]) })
        var calls: Int = 0
        forwarder.beforeEach = {
            calls += 1
            kit.step(shell)
        }
        forwarder.deliver([-1, -1, 1])
        #expect(calls == 3)
        #expect(shell.engine.stepIndex == 3)
        #expect(forwarder.results.allSatisfy { $0 == .accepted }, "\(forwarder.results)")
    }

    @Test func pointerActionsRunBeforeEachOncePerEvent() async throws {
        let kit: Kit = makeKit(KitIssueLog(), gap: 1)
        let shell: Shell = try await kit.open()
        var calls: Int = 0
        let events: [PointerEvent] = [
            PointerEvent(id: 1, phase: .began, location: Vec2(10, 10), timestamp: 0),
            PointerEvent(id: 1, phase: .ended, location: Vec2(10, 10), timestamp: 0.1),
        ]
        _ = FaultChecks.pointerActions(shell, events, viewSize: Vec2(100, 100), beforeEach: { calls += 1 })
        #expect(calls == 2)
        _ = FaultChecks.pointerActions(shell, events, viewSize: Vec2(100, 100))
        #expect(calls == 2, "no hook, no call")
    }
}
