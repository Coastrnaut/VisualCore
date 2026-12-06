// FaultChecksHeldDragTests — feature R03-G06-06 T-R03G0606-045 (convergence round 2; FR-R03G0510-012). Proves
// `FaultChecks.tapDuringHeldEvents`, `FaultChecks.doubleTapAfterEvents`, `FaultChecks.doubleTapDuringDrag`,
// `FaultChecks.pureActions`, `FaultChecks.pointerActions` and `SceneInteractionView.layOutForwarding` on the kit
// presenter of `ExperienceShellKitTests` and a tiny test driver: the passing paths record nothing, a miscount is
// recorded with the games' texts (both pure rules, the gesture's name, unit and effect), a gesture too short to hold
// is a typed failure, and an input view's actions reach the shell's port. Seed 0; small frames; no sleep, no clock.
#if os(iOS)
import CoreGraphics
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI

/// The key commands of the held-drag test driver (only "Reset view").
enum HeldDragTestCommand: Sendable, Equatable {
    /// Returns the camera to the authored view.
    case resetView
}

/// The output of the held-drag test driver: the snapshot's value once per ended pointer.
struct HeldDragTestOutput: Equatable {
    /// The play actions of the call (the step of a "move").
    var actions: [Int] = []
}

/// A pure driver that makes one action (the snapshot's value) per ended pointer event and counts its handles; the
/// snapshot is the step, the state is unused (test only).
struct HeldDragTestDriver: SceneInteractionDriving {
    typealias Snapshot = Int
    typealias State = Int

    /// Valid limits (authored pitch 0.2, distance 5, around the origin); the force-try cannot trap.
    static let limits: OrbitLimits = try! OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 1...10,
                                                      target: Vec3(0, 0, 0), authoredYaw: 0, authoredPitch: 0.2,
                                                      authoredDistance: 5)

    /// The camera orbit (never moved).
    var orbit: BoundedOrbit = BoundedOrbit(limits: HeldDragTestDriver.limits)
    /// The pointer events handled so far.
    var handled: Int = 0

    var camera: OrbitCamera { orbit.camera }

    mutating func handle(_ event: PointerEvent, viewport: Vec2, snapshot: Int, state: Int,
                         tick: Int) -> HeldDragTestOutput {
        handled += 1
        return HeldDragTestOutput(actions: event.phase == .ended ? [snapshot] : [])
    }

    mutating func command(_ command: HeldDragTestCommand, state: Int, tick: Int) -> HeldDragTestOutput {
        HeldDragTestOutput()
    }

    mutating func accessibility(_ action: ControlAction, control id: Int, state: Int,
                                tick: Int) -> HeldDragTestOutput {
        HeldDragTestOutput()
    }

    mutating func time(now: Double) -> HeldDragTestOutput {
        HeldDragTestOutput()
    }

    mutating func cancel() -> HeldDragTestOutput {
        HeldDragTestOutput()
    }

    static func isQuiet(_ output: HeldDragTestOutput, before: HeldDragTestDriver) -> Bool {
        output.actions.isEmpty
    }

    static var resetViewCommand: HeldDragTestCommand { .resetView }

    static var keyBindings: [SceneKeyBinding<HeldDragTestCommand>] { [] }

    static func keyTitle(_ command: HeldDragTestCommand) -> String {
        "Reset view"
    }
}

/// A game view over the held-drag test driver (test only).
final class HeldDragTestView: SceneInteractionView<HeldDragTestDriver> {
    /// A view named "held-drag-test".
    init() {
        super.init(accessibilityIdentifier: "held-drag-test")
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HeldDragTestView is made in code only")
    }
}

@Suite(.serialized) @MainActor struct FaultChecksHeldDragTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>

    /// A three-event gesture of pointer 1 (began, moved, ended), as a carry or a twist gives it.
    static let gesture: [PointerEvent] = [
        PointerEvent(id: 1, phase: .began, location: Vec2(10, 10), timestamp: 1),
        PointerEvent(id: 1, phase: .moved, location: Vec2(20, 10), timestamp: 1.05),
        PointerEvent(id: 1, phase: .ended, location: Vec2(30, 10), timestamp: 1.1)]
    /// The tap point.
    static let tap: Vec2 = Vec2(30, 10)

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// A shell pointer that accepts `during` actions for the held run (5 events) and, for the full run (7 events),
    /// moves the marker `full` times through the port and reports `full`.
    static func pointer(during: Int, full: Int) -> (Shell, [PointerEvent]) -> Int {
        { (shell: Shell, events: [PointerEvent]) -> Int in
            guard events.count == 7 else { return during }
            for _ in 0..<full { _ = shell.port.send("move", [-1, 0]) }
            return full
        }
    }

    @Test func theHeldEventsPutTheTapBeforeTheLastEvent() {
        let events: [PointerEvent] = FaultChecks.tapDuringHeldEvents(Self.gesture, tap: Vec2(50, 50))
        #expect(events.map(\.id) == [1, 1, 2, 2, 1])
        #expect(events.map(\.phase) == [.began, .moved, .began, .ended, .ended])
        #expect(events[2].timestamp == 1.05, "the tap is on the last held event's timestamp")
        #expect(events[3].timestamp == 1.05)
        #expect(events[3].location == Vec2(50, 50))
        #expect(events[4] == Self.gesture[2])
        #expect(FaultChecks.tapDuringHeldEvents([Self.gesture[0]], tap: Self.tap).count == 1)
    }

    @Test func theDoubleTapFollowsTheWholeGesture() {
        let events: [PointerEvent] = FaultChecks.doubleTapAfterEvents(Self.gesture, tap: Self.tap)
        #expect(events.map(\.id) == [1, 1, 1, 3, 3, 4, 4])
        #expect(events.map(\.phase) == [.began, .moved, .ended, .began, .ended, .began, .ended])
        let first: Double = 1.1 + 0.05 * 1
        let second: Double = 1.1 + 0.05 * 2
        #expect(events[3].timestamp == first)
        #expect(events[4].timestamp == first + 0.01)
        #expect(events[5].timestamp == second)
        #expect(events[6].timestamp == second + 0.01)
        #expect(events[6].location == Self.tap)
        #expect(FaultChecks.doubleTapAfterEvents([], tap: Self.tap).isEmpty)
    }

    @Test func theHeldDragPassesWhenTheShellCountsAsThePureInteraction() async throws {
        let log: KitIssueLog = KitIssueLog()
        var fed: [Int] = []
        let accept: (Shell, [PointerEvent]) -> Int = Self.pointer(during: 0, full: 1)
        try await FaultChecks.doubleTapDuringDrag(makeKit(log), gesture: Self.gesture, tap: Self.tap,
                                                  pure: { (events: [PointerEvent]) -> Int in
                                                      events.count == 7 ? 1 : 0
                                                  },
                                                  pointer: { (shell: Shell, events: [PointerEvent]) -> Int in
                                                      fed.append(events.count)
                                                      return accept(shell, events)
                                                  })
        #expect(log.texts == [])
        #expect(fed == [5, 7], "the held run, then the full gesture and the double tap")
    }

    @Test func theHeldDragRecordsEveryMiscountWithTheGamesTexts() async throws {
        let log: KitIssueLog = KitIssueLog()
        try await FaultChecks.doubleTapDuringDrag(makeKit(log), gesture: Self.gesture, tap: Self.tap,
                                                  pure: { (_: [PointerEvent]) -> Int in 0 },
                                                  pointer: Self.pointer(during: 2, full: 0),
                                                  name: "twist", unit: "turn")
        #expect(log.texts == ["twist + tap: 2 accepted, pure 0", "twist then double tap: 0 accepted turns",
                              "the pure controller makes one turn", "the twist's turn changed the digest"])
    }

    @Test func theAtLeastRuleAndTheEffectNameTheirTexts() async throws {
        let passing: KitIssueLog = KitIssueLog()
        try await FaultChecks.doubleTapDuringDrag(makeKit(passing), gesture: Self.gesture, tap: Self.tap,
                                                  pure: { (events: [PointerEvent]) -> Int in
                                                      events.count == 7 ? 2 : 0
                                                  },
                                                  pointer: Self.pointer(during: 0, full: 1),
                                                  name: "carry", effect: "place", pureRule: .atLeastAccepted)
        #expect(passing.texts == [], "a pure count above the accepted one passes the at-least rule")
        let failing: KitIssueLog = KitIssueLog()
        try await FaultChecks.doubleTapDuringDrag(makeKit(failing), gesture: Self.gesture, tap: Self.tap,
                                                  pure: { (_: [PointerEvent]) -> Int in 0 },
                                                  pointer: Self.pointer(during: 0, full: 1),
                                                  name: "carry", effect: "place", pureRule: .atLeastAccepted)
        #expect(failing.texts == ["the pure controller proposes at least the accepted action, made 0"])
        let unchanged: KitIssueLog = KitIssueLog()
        try await FaultChecks.doubleTapDuringDrag(makeKit(unchanged), gesture: Self.gesture, tap: Self.tap,
                                                  pure: { (events: [PointerEvent]) -> Int in
                                                      events.count == 7 ? 1 : 0
                                                  },
                                                  pointer: { (_: Shell, events: [PointerEvent]) -> Int in
                                                      events.count == 7 ? 1 : 0
                                                  },
                                                  name: "carry", effect: "place", pureRule: .atLeastAccepted)
        #expect(unchanged.texts == ["the carry's place changed the digest"])
    }

    @Test func aGestureTooShortToHoldIsATypedFailure() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        await #expect(throws: ExperienceShellKitFailure.self) {
            try await FaultChecks.doubleTapDuringDrag(kit, gesture: [Self.gesture[0]], tap: Self.tap,
                                                      pure: { (_: [PointerEvent]) -> Int in 0 },
                                                      pointer: { (_: Shell, _: [PointerEvent]) -> Int in 0 })
        }
        #expect(log.texts == [])
    }

    @Test func thePureCountRunsOnACopyOfTheDriver() {
        let driver: HeldDragTestDriver = HeldDragTestDriver()
        let during: [PointerEvent] = FaultChecks.tapDuringHeldEvents(Self.gesture, tap: Self.tap)
        let count: Int = FaultChecks.pureActions(during, driver: driver, viewport: Vec2(200, 100), snapshot: -1,
                                                 state: 0, tick: 0,
                                                 actions: { (output: HeldDragTestOutput) -> Int in
                                                     output.actions.count
                                                 })
        #expect(count == 2, "one action per ended pointer (pointer 2 and pointer 1)")
        #expect(driver.handled == 0, "the caller's driver is unchanged")
        #expect(FaultChecks.pureActions([], driver: driver, viewport: Vec2(200, 100), snapshot: -1, state: 0,
                                        tick: 0, actions: { (output: HeldDragTestOutput) -> Int in
                                            output.actions.count
                                        }) == 0)
    }

    @Test func thePointerCountIsTheEngineAcceptedDelta() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        let accepted: Int = shell.engine.acceptedActions
        // The kit presenter ignores canvas touches, so no event is accepted.
        #expect(FaultChecks.pointerActions(shell, Self.gesture, viewSize: Vec2(200, 100)) == 0)
        #expect(shell.engine.acceptedActions == accepted)
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "pointer")
        #expect(log.texts == [])
    }

    @Test func theLaidOutViewForwardsItsActionsToThePort() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        let view: HeldDragTestView = HeldDragTestView()
        let map: @MainActor (Int) -> ExperiencePortForwarder<Int>.Control = { (step: Int) in
            (control: "move", values: [Double(step), 0])
        }
        let forwarder: ExperiencePortForwarder<Int> = view.layOutForwarding(
            to: shell.port, size: Vec2(200, 100), map: map,
            actions: { (output: HeldDragTestOutput) -> [Int] in output.actions })
        #expect(view.bounds.size == CGSize(width: 200, height: 100))
        view.replaceDriver(HeldDragTestDriver())
        view.setScene(snapshot: -1, state: 0, tick: 0)
        for event in Self.gesture { view.send(event) }
        #expect(forwarder.sent == ["move [-1.0, 0.0]"])
        #expect(forwarder.results == [.accepted])
        let host: RenderHost = try kit.offscreenHost(shell)
        try kit.close(shell, host, label: "forwarding")
        #expect(log.texts == [])
    }
}
#endif
