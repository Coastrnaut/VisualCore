// TwistTouchHandlingTests — feature R03-G06-06 T-R03G0606-043 (agent T) (implement round 3; research D1). The shared
// touch wrappers of `TwistTouchHandling` over a probe controller with `Int` controls, a fixed camera and a log of its
// hooks: `handleTwistTouch` records the state and tick first, ignores non-finite input, clears the selection for
// input of another level before the re-frame, re-frames only on the first `began` of a touch, reads the camera after
// it, hands that camera to the target, applies with the event's state and tick and settles; the session's output
// passes through unchanged; `timeTwistTouch(now:)` applies with the last state and tick; `cancelTwistTouch()` drops
// the actions, settles and reports the controller's pending turn; the default `reframe(viewport:)` does nothing.
// Fixed inputs only, no randomness, no wall-clock asserts; plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// The hook calls of a probe controller, in order (a reference, so the camera getter can record its reads).
private final class TouchLog {
    var entries: [String] = []
}

/// The probe output: the actions, the pending turn, the session's events and the selection after them.
private struct ProbeOutput: TwistTouchOutput, Equatable {
    var actions: [String]
    var pending: TwistPendingTurn<Int>?
    var events: [TwistGestureEvent<Int>]
    var selection: Int?
}

/// A marker pending turn every probe `apply` reports, so a cancel's overwrite is visible.
private let sentinelTurn: TwistPendingTurn<Int> = TwistPendingTurn<Int>(control: -1, steps: 9)

/// The fixed camera every probe returns.
private let probeCamera: OrbitCamera = OrbitCamera(distance: 7, yaw: 0.25)

/// A game's event loop in miniature: selects, pends, commits ("commit c s"), discards and clears like the copies.
private func probeApply(_ result: TwistGestureOutput<Int>, session: inout TwistControlSession<Int>,
                        selection: inout Int?) -> ProbeOutput {
    var actions: [String] = ["applied"]
    for event in result.events {
        switch event {
        case .select(let control):
            if !session.suppressed { selection = control }
        case .pending(let control, let steps):
            if !session.suppressed { session.pend(control, steps: steps) }
        case .commit(let control, let steps):
            if session.takeCommit() { actions.append("commit \(control) \(steps)") }
        case .discardPending:
            session.discardPending()
        case .clearSelection:
            selection = nil
        case .blocked, .explain:
            break
        }
    }
    return ProbeOutput(actions: actions, pending: sentinelTurn, events: result.events, selection: selection)
}

/// A probe controller that re-frames and logs every hook.
private struct FramedProbe: TwistTouchHandling {
    var session: TwistControlSession<Int>
    var lastState: String? = nil
    var lastTick: Int = 0
    var selection: Int? = nil
    let log: TouchLog

    var camera: OrbitCamera {
        log.entries.append("camera")
        return probeCamera
    }

    var pending: TwistPendingTurn<Int>? { session.pending }

    mutating func reframe(viewport: Vec2) {
        log.entries.append("reframe \(session.pointers.count)")
    }

    mutating func clearTouchSelection() {
        log.entries.append("clear")
        selection = nil
    }

    mutating func apply(_ result: TwistGestureOutput<Int>, state: String?, tick: Int) -> ProbeOutput {
        log.entries.append("apply \(state ?? "nil") \(tick) \(session.pointers.count)")
        return probeApply(result, session: &session, selection: &selection)
    }

    func twistIdleOutput() -> ProbeOutput {
        log.entries.append("idle")
        return ProbeOutput(actions: [], pending: session.pending, events: [], selection: selection)
    }
}

/// A probe controller that keeps the default `reframe(viewport:)`.
private struct PlainProbe: TwistTouchHandling {
    var session: TwistControlSession<Int>
    var lastState: String? = nil
    var lastTick: Int = 0
    var selection: Int? = nil

    var camera: OrbitCamera { probeCamera }

    var pending: TwistPendingTurn<Int>? { session.pending }

    mutating func clearTouchSelection() {
        selection = nil
    }

    mutating func apply(_ result: TwistGestureOutput<Int>, state: String?, tick: Int) -> ProbeOutput {
        probeApply(result, session: &session, selection: &selection)
    }

    func twistIdleOutput() -> ProbeOutput {
        ProbeOutput(actions: [], pending: session.pending, events: [], selection: selection)
    }
}

@Suite struct TwistTouchHandlingTests {
    // MARK: - Fixtures

    private typealias Session = TwistControlSession<Int>

    private static let viewport: Vec2 = Vec2(400, 400)
    private static let start: Vec2 = Vec2(200, 200)
    private static let twistTarget: TwistTarget<Int> = .control(0, twist: nil, limit: 3)

    /// Limits yaw −1 … 1, pitch −0.5 … 0.5, distance 2 … 20 around the origin, authored at yaw 0, pitch 0, distance 10.
    private func makeOrbit() throws -> BoundedOrbit {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 2...20, target: Vec3.zero,
                                                  authoredYaw: 0, authoredPitch: 0, authoredDistance: 10)
        return BoundedOrbit(limits: limits)
    }

    private func makeFramed() throws -> FramedProbe {
        FramedProbe(session: Session(orbit: try makeOrbit(), stepTravel: 24), log: TouchLog())
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// Sends one event through the probe with a fixed target.
    @discardableResult
    private func send(_ probe: inout FramedProbe, _ event: PointerEvent, state: String = "s", tick: Int = 1,
                      usable: Bool = true, target: TwistTarget<Int> = Self.twistTarget) -> ProbeOutput {
        probe.handleTwistTouch(event, viewport: Self.viewport, state: state, tick: tick, usable: usable, ended: false,
                               target: { (_: OrbitCamera) -> TwistTarget<Int> in target })
    }

    /// A screen-x twist on control 0 from ``start`` by 48 points in 8 moves, 0.01 s apart, without a lift: 2 steps
    /// pending at 24 points per step.
    private func twistWithoutLift(_ probe: inout FramedProbe) {
        send(&probe, pointer(1, .began, Self.start, 0))
        for index in 1...8 {
            let point: Vec2 = Self.start + Vec2(6 * Double(index), 0)
            send(&probe, pointer(1, .moved, point, 0.01 * Double(index)))
        }
    }

    // MARK: - handle

    @Test func handleRunsTheHooksInTheCopiesOrder() throws {
        var probe: FramedProbe = try makeFramed()
        var seen: [OrbitCamera] = []
        let down: ProbeOutput = probe.handleTwistTouch(
            pointer(1, .began, Self.start, 0), viewport: Self.viewport, state: "s1", tick: 7, usable: false,
            ended: false, target: { (view: OrbitCamera) -> TwistTarget<Int> in
                seen.append(view)
                return .selectable(4)
            })
        #expect(probe.log.entries == ["clear", "reframe 0", "camera", "apply s1 7 1"], "\(probe.log.entries)")
        #expect(seen == [probeCamera], "the target is built once over the camera read after the re-frame")
        #expect(probe.lastState == "s1" && probe.lastTick == 7)
        #expect(down.actions == ["applied"] && down.pending == sentinelTurn, "handle keeps apply's output")
        probe.log.entries = []
        send(&probe, pointer(2, .began, Self.start + Vec2(80, 0), 0.01), state: "s2", tick: 8)
        #expect(probe.log.entries == ["camera", "apply s2 8 2"], "no re-frame with a pointer already down")
        probe.log.entries = []
        send(&probe, pointer(1, .ended, Self.start, 0.02), state: "s3", tick: 9)
        send(&probe, pointer(2, .ended, Self.start + Vec2(80, 0), 0.03), state: "s3", tick: 9)
        #expect(probe.log.entries == ["camera", "apply s3 9 1", "camera", "apply s3 9 0"], "\(probe.log.entries)")
        #expect(probe.session.pointers.isEmpty && !probe.session.suppressed && !probe.session.twisting)
    }

    @Test func handlePassesTheSessionsOutputThroughAndSettles() throws {
        var probe: FramedProbe = try makeFramed()
        var bare: Session = Session(orbit: try makeOrbit(), stepTravel: 24)
        var events: [PointerEvent] = [pointer(1, .began, Self.start, 0)]
        for index in 1...8 {
            events.append(pointer(1, .moved, Self.start + Vec2(6 * Double(index), 0), 0.01 * Double(index)))
        }
        events.append(pointer(1, .ended, Self.start + Vec2(48, 0), 0.09))
        var actions: [String] = []
        for (index, event) in events.enumerated() {
            let shared: ProbeOutput = send(&probe, event)
            let direct: TwistGestureOutput<Int> = bare.handle(event, viewport: Self.viewport, usable: true,
                                                              ended: false, target: {
                () -> TwistTarget<Int> in Self.twistTarget
            })
            var unusedSelection: Int? = nil
            _ = probeApply(direct, session: &bare, selection: &unusedSelection)
            bare.settle()
            #expect(shared.events == direct.events, "event \(index): the session's events pass through")
            actions += shared.actions
        }
        #expect(actions.contains("commit 0 2"), "the twist commits two steps on the lift: \(actions)")
        #expect(probe.session.pending == nil && probe.session.pointers.isEmpty && !probe.session.twisting)
    }

    @Test func nonFiniteInputRecordsTheStateAndChangesNothingElse() throws {
        var probe: FramedProbe = try makeFramed()
        probe.selection = 3
        let values: [Double] = [Double.nan, Double.infinity, -Double.infinity]
        for value in values {
            probe.log.entries = []
            let located: ProbeOutput = send(&probe, pointer(1, .began, Vec2(value, 10), 0), state: "n", tick: 5,
                                            usable: false)
            #expect(probe.log.entries == ["idle"], "location \(value): only the idle output")
            #expect(located.events.isEmpty && located.actions.isEmpty && located.selection == 3)
            probe.log.entries = []
            send(&probe, pointer(1, .began, Self.start, value), state: "t", tick: 6, usable: false)
            #expect(probe.log.entries == ["idle"], "timestamp \(value): only the idle output")
            #expect(probe.lastState == "t" && probe.lastTick == 6, "the state and tick are recorded first")
            #expect(probe.session.pointers.isEmpty && probe.selection == 3)
        }
    }

    @Test func inputOfAnotherLevelMidTouchSuppressesTheRestOfTheTouch() throws {
        var probe: FramedProbe = try makeFramed()
        twistWithoutLift(&probe)
        #expect(probe.session.pending == TwistPendingTurn<Int>(control: 0, steps: 2))
        probe.selection = 0
        probe.log.entries = []
        send(&probe, pointer(1, .moved, Self.start + Vec2(60, 0), 0.1), usable: false)
        #expect(probe.log.entries.first == "clear" && probe.selection == nil, "the selection clears first")
        #expect(probe.session.suppressed && probe.session.pending == nil, "a pointer is down: suppressed")
        let lift: ProbeOutput = send(&probe, pointer(1, .ended, Self.start + Vec2(60, 0), 0.11))
        #expect(lift.actions == ["applied"], "a suppressed touch commits nothing: \(lift.actions)")
        #expect(!probe.session.suppressed && probe.session.pointers.isEmpty, "the lift settles the flags")
    }

    // MARK: - time

    @Test func timeAppliesWithTheLastStateAndTick() throws {
        var probe: FramedProbe = try makeFramed()
        var bare: Session = Session(orbit: try makeOrbit(), stepTravel: 24)
        let tap: [PointerEvent] = [pointer(1, .began, Self.start, 0), pointer(1, .ended, Self.start, 0.05)]
        for event in tap {
            send(&probe, event, state: "tap", tick: 11, target: .selectable(6))
            _ = bare.handle(event, viewport: Self.viewport, usable: true, ended: false,
                            target: { () -> TwistTarget<Int> in .selectable(6) })
            bare.settle()
        }
        probe.log.entries = []
        let idle: ProbeOutput = probe.timeTwistTouch(now: Double.nan)
        #expect(probe.log.entries == ["idle"] && idle.events.isEmpty, "a non-finite time changes nothing")
        probe.log.entries = []
        let later: ProbeOutput = probe.timeTwistTouch(now: 1)
        let direct: TwistGestureOutput<Int> = bare.time(now: 1)
        #expect(probe.log.entries == ["apply tap 11 0"], "\(probe.log.entries)")
        #expect(later.events == direct.events, "the session's timeouts pass through")
        #expect(later.actions == ["applied"], "time keeps apply's actions")
    }

    // MARK: - cancel

    @Test func cancelDropsTheActionsSettlesAndReportsThePendingTurn() throws {
        var probe: FramedProbe = try makeFramed()
        twistWithoutLift(&probe)
        probe.log.entries = []
        let cancelled: ProbeOutput = probe.cancelTwistTouch()
        #expect(probe.log.entries == ["apply s 1 0"], "applied with the last state and tick: \(probe.log.entries)")
        #expect(cancelled.events == [.discardPending], "\(cancelled.events)")
        #expect(cancelled.actions.isEmpty, "a cancel sends nothing")
        #expect(cancelled.pending == nil, "the twist's pending turn ends and replaces apply's")
        #expect(probe.session.pointers.isEmpty && !probe.session.twisting && !probe.session.suppressed)
    }

    @Test func cancelKeepsAPendingTurnNoTwistOwns() throws {
        var probe: FramedProbe = try makeFramed()
        let keyboardTurn: TwistPendingTurn<Int> = TwistPendingTurn<Int>(control: 3, steps: 1)
        probe.session.pending = keyboardTurn
        let cancelled: ProbeOutput = probe.cancelTwistTouch()
        #expect(cancelled.pending == keyboardTurn, "a pending turn set outside a twist stays")
        #expect(cancelled.actions.isEmpty)
    }

    // MARK: - Default re-frame

    @Test func theDefaultReframeDoesNothing() throws {
        let orbit: BoundedOrbit = try makeOrbit()
        var probe: PlainProbe = PlainProbe(session: Session(orbit: orbit, stepTravel: 24))
        probe.reframe(viewport: Vec2(100, 900))
        #expect(probe.session.orbit == orbit, "the default re-frame keeps the orbit")
        let tap: ProbeOutput = probe.handleTwistTouch(
            pointer(1, .began, Self.start, 0), viewport: Vec2(100, 900), state: "p", tick: 2, usable: true,
            ended: false, target: { (_: OrbitCamera) -> TwistTarget<Int> in .selectable(1) })
        #expect(tap.actions == ["applied"] && probe.session.orbit == orbit && probe.session.pointers == [1])
        #expect(probe.session.gesture.stepTravel == 24, "the session is not rebuilt")
    }
}
