// TwistControlSessionTests — feature R03-G06-06 T-R03G0606-035 (agent P1) (converge round 1; research D1). The shared
// twist-control session with `Int` controls and fixed synthetic pointer events: `handle` passes every event through
// the gesture unchanged and tracks the pointers; `pend`, `takeCommit`, `discardPending` and `choose(keeping:)` keep
// the pending turn and `twisting` as the three games' copies did; input of another level clears the pending turn and,
// mid-touch, suppresses the rest of the touch until every pointer lifts; `cancel()` discards a twist's pending turn
// (only a twist's) and forgets every pointer; `settle()` resets the flags only with no pointer down; non-finite input
// changes nothing; `rebuild(orbit:)` keeps the step travel. Fixed inputs only, no randomness, no wall-clock asserts;
// plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct TwistControlSessionTests {
    // MARK: - Fixtures

    private typealias Session = TwistControlSession<Int>
    private typealias Flow = TwistControlGesture<Int>
    private typealias Output = TwistGestureOutput<Int>

    private static let viewport: Vec2 = Vec2(400, 400)
    private static let start: Vec2 = Vec2(200, 200)
    private static let twistTarget: TwistTarget<Int> = .control(0, twist: nil, limit: 3)

    /// Limits yaw −1 … 1, pitch −0.5 … 0.5, distance 2 … 20 around the origin, authored at yaw 0, pitch 0, distance 10.
    private func makeOrbit() throws -> BoundedOrbit {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 2...20, target: Vec3.zero,
                                                  authoredYaw: 0, authoredPitch: 0, authoredDistance: 10)
        return BoundedOrbit(limits: limits)
    }

    private func makeSession() throws -> Session {
        Session(orbit: try makeOrbit(), stepTravel: 24)
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// Sends one event with a fixed target, applies the shared arms like a game would, then settles.
    @discardableResult
    private func send(_ session: inout Session, _ event: PointerEvent, target: TwistTarget<Int>,
                      usable: Bool = true) -> Output {
        let output: Output = session.handle(event, viewport: Self.viewport, usable: usable, ended: false,
                                            target: { () -> TwistTarget<Int> in target })
        applyShared(&session, output)
        session.settle()
        return output
    }

    /// The shared arms of a game's event loop: pend, commit and discard.
    private func applyShared(_ session: inout Session, _ output: Output) {
        for event in output.events {
            switch event {
            case .pending(let control, let steps):
                if !session.suppressed { session.pend(control, steps: steps) }
            case .commit:
                _ = session.takeCommit()
            case .discardPending:
                session.discardPending()
            case .select, .blocked, .clearSelection, .explain:
                break
            }
        }
    }

    /// A screen-x twist on control 0 from ``start`` by 48 points in 8 moves, 0.01 s apart, without a lift: 2 steps
    /// pending at 24 points per step.
    private func twistWithoutLift(_ session: inout Session) {
        send(&session, pointer(1, .began, Self.start, 0), target: Self.twistTarget)
        for index in 1...8 {
            let point: Vec2 = Self.start + Vec2(6 * Double(index), 0)
            send(&session, pointer(1, .moved, point, 0.01 * Double(index)), target: Self.twistTarget)
        }
    }

    // MARK: - Pass-through

    @Test func handlePassesEveryEventThroughTheGestureAndTracksPointers() throws {
        var session: Session = try makeSession()
        var flow: Flow = Flow(orbit: try makeOrbit(), stepTravel: 24)
        var events: [PointerEvent] = [pointer(1, .began, Self.start, 0)]
        for index in 1...8 {
            events.append(pointer(1, .moved, Self.start + Vec2(6 * Double(index), 0), 0.01 * Double(index)))
        }
        events.append(pointer(1, .ended, Self.start + Vec2(48, 0), 0.09))
        for (index, event) in events.enumerated() {
            let shared: Output = send(&session, event, target: Self.twistTarget)
            let bare: Output = flow.handle(event, viewport: Self.viewport,
                                           target: { () -> TwistTarget<Int> in Self.twistTarget }, ended: false)
            #expect(shared == bare, "event \(index): the session passes the gesture's output through")
            let down: Int = event.phase == .ended ? 0 : 1
            #expect(session.pointers.count == down, "event \(index): \(session.pointers.count) pointers down")
        }
        #expect(session.pending == nil, "the commit ends the pending turn")
        #expect(!session.twisting && !session.suppressed)
    }

    @Test func aTwistPendsAndSettlesOnlyWhenEveryPointerLifts() throws {
        var session: Session = try makeSession()
        twistWithoutLift(&session)
        #expect(session.pending == TwistPendingTurn<Int>(control: 0, steps: 2), "two steps are pending")
        #expect(session.twisting, "the twist owns the pending turn")
        session.settle()
        #expect(session.twisting, "settle keeps the flags while a pointer is down")
        let lift: Output = send(&session, pointer(1, .ended, Self.start + Vec2(48, 0), 0.09), target: Self.twistTarget)
        #expect(lift.events == [.commit(0, 2)])
        #expect(session.pending == nil && !session.twisting && session.pointers.isEmpty)
    }

    // MARK: - Shared arms

    @Test func pendTakeCommitAndDiscardKeepThePendingTurn() throws {
        var session: Session = try makeSession()
        session.pend(3, steps: 2)
        #expect(session.pending == TwistPendingTurn<Int>(control: 3, steps: 2) && session.twisting)
        session.pend(3, steps: 0)
        #expect(session.pending == nil, "0 steps is no pending turn")
        #expect(session.twisting, "the twist still owns the (empty) pending turn")
        session.pend(3, steps: -1)
        let sent: Bool = session.takeCommit()
        #expect(sent, "an unsuppressed commit may send")
        #expect(session.pending == nil && !session.twisting)
        session.pend(4, steps: 1)
        session.discardPending()
        #expect(session.pending == nil && !session.twisting)
    }

    @Test func chooseDiscardsOnlyAPendingTurnItDoesNotKeep() throws {
        var session: Session = try makeSession()
        var calls: Int = 0
        session.choose(keeping: { (_: TwistPendingTurn<Int>) -> Bool in
            calls += 1
            return false
        })
        #expect(calls == 0, "with nothing pending the closure is not called")
        session.pend(2, steps: 1)
        session.choose(keeping: { (turn: TwistPendingTurn<Int>) -> Bool in turn.control == 2 })
        #expect(session.pending == TwistPendingTurn<Int>(control: 2, steps: 1) && session.twisting, "kept")
        session.choose(keeping: { (turn: TwistPendingTurn<Int>) -> Bool in turn.control == 5 })
        #expect(session.pending == nil && !session.twisting, "another part discards the pending turn")
    }

    // MARK: - Input of another level

    @Test func foreignInputMidTouchSuppressesUntilEveryPointerLifts() throws {
        var session: Session = try makeSession()
        twistWithoutLift(&session)
        let foreign: Output = send(&session, pointer(1, .moved, Self.start + Vec2(60, 0), 0.10),
                                   target: Self.twistTarget, usable: false)
        #expect(foreign.events.isEmpty, "the inert gesture sends nothing")
        #expect(session.pending == nil && !session.twisting, "the pending turn is cleared")
        #expect(session.suppressed, "the rest of the touch is suppressed")
        let later: Output = send(&session, pointer(1, .moved, Self.start + Vec2(90, 0), 0.11), target: Self.twistTarget)
        #expect(later.events.isEmpty && session.pending == nil && session.suppressed)
        let suppressedSend: Bool = session.takeCommit()
        #expect(!suppressedSend, "a suppressed commit sends nothing")
        let lift: Output = send(&session, pointer(1, .ended, Self.start + Vec2(90, 0), 0.12), target: Self.twistTarget)
        #expect(lift.events.isEmpty)
        #expect(!session.suppressed && !session.twisting && session.pointers.isEmpty, "the lift settles the touch")
    }

    @Test func foreignInputBetweenTouchesClearsWithoutSuppressing() throws {
        var session: Session = try makeSession()
        session.pending = TwistPendingTurn<Int>(control: 1, steps: 1)
        send(&session, pointer(1, .began, Self.start, 0), target: .blocker, usable: false)
        #expect(session.pending == nil, "the pending turn is cleared")
        #expect(!session.suppressed, "a touch that starts on a foreign snapshot is not suppressed")
        #expect(session.pointers == [1])
    }

    // MARK: - Cancel, time and non-finite input

    @Test func cancelDiscardsATwistAndForgetsEveryPointer() throws {
        var session: Session = try makeSession()
        twistWithoutLift(&session)
        let output: Output = session.cancel()
        #expect(output.events == [.discardPending])
        #expect(session.pending == nil && session.pointers.isEmpty)
        applyShared(&session, output)
        session.settle()
        #expect(!session.twisting && !session.suppressed)
    }

    @Test func cancelKeepsAPendingTurnNoTwistOwns() throws {
        var session: Session = try makeSession()
        session.pending = TwistPendingTurn<Int>(control: 2, steps: -1)
        send(&session, pointer(1, .began, Self.start, 0), target: .empty)
        let output: Output = session.cancel()
        session.settle()
        #expect(output.events.isEmpty)
        #expect(session.pending == TwistPendingTurn<Int>(control: 2, steps: -1), "a keyboard pending turn stays")
        #expect(session.pointers.isEmpty)
    }

    @Test func nonFiniteInputChangesNothing() throws {
        var session: Session = try makeSession()
        twistWithoutLift(&session)
        let pending: TwistPendingTurn<Int>? = session.pending
        let locations: [Vec2] = [Vec2(Double.nan, 0), Vec2(0, Double.infinity)]
        for location in locations {
            let output: Output = session.handle(pointer(2, .began, location, 0.2), viewport: Self.viewport,
                                                usable: false, ended: false,
                                                target: { () -> TwistTarget<Int> in .empty })
            #expect(output == Output(), "\(location): an empty output")
        }
        let timed: Output = session.handle(pointer(2, .began, Self.start, Double.nan), viewport: Self.viewport,
                                           usable: false, ended: false,
                                           target: { () -> TwistTarget<Int> in .empty })
        #expect(timed == Output())
        let ticked: Output = session.time(now: Double.nan)
        #expect(ticked == Output())
        #expect(session.pending == pending && session.twisting && !session.suppressed && session.pointers == [1])
    }

    @Test func rebuildKeepsTheStepTravelAndTakesTheOrbit() throws {
        var session: Session = try makeSession()
        var moved: BoundedOrbit = try makeOrbit()
        moved.orbit(dYaw: 0.5, dPitch: 0.2)
        session.rebuild(orbit: moved)
        #expect(session.orbit == moved)
        #expect(session.gesture.stepTravel == 24)
        #expect(session.orbit == session.gesture.orbit)
    }

    // MARK: - A command during a touch (R03-G17-06 T-R03G1706-007, lift L5)

    @Test func commandEndsASweepUntilThePointerLifts() throws {
        var session: Session = try makeSession()
        twistWithoutLift(&session)
        #expect(session.pending == TwistPendingTurn<Int>(control: 0, steps: 2), "the sweep really is pending")
        session.endForCommand()
        #expect(session.pending == nil && !session.twisting, "the sweep's turn is discarded")
        let moved: Output = send(&session, pointer(1, .moved, Self.start + Vec2(90, 0), 0.10), target: Self.twistTarget)
        #expect(moved == Output(), "a further move gives no event and no camera change")
        #expect(session.pending == nil)
        let lift: Output = send(&session, pointer(1, .ended, Self.start + Vec2(90, 0), 0.11), target: Self.twistTarget)
        #expect(lift == Output(), "the release sends nothing")
        #expect(session.pointers.isEmpty && !session.twisting && !session.suppressed)
        send(&session, pointer(2, .began, Self.start, 1), target: Self.twistTarget)
        for index in 1...8 {
            let point: Vec2 = Self.start + Vec2(6 * Double(index), 0)
            send(&session, pointer(2, .moved, point, 1 + 0.01 * Double(index)), target: Self.twistTarget)
        }
        #expect(session.pending == TwistPendingTurn<Int>(control: 0, steps: 2), "the next touch turns again")
        let commit: Output = send(&session, pointer(2, .ended, Self.start + Vec2(48, 0), 1.09),
                                  target: Self.twistTarget)
        #expect(commit.events == [.commit(0, 2)])
    }

    @Test func commandEndsAPressOnAControl() throws {
        var plain: Session = try makeSession()
        send(&plain, pointer(1, .began, Self.start, 0), target: Self.twistTarget)
        var selected: [TwistGestureEvent<Int>] = send(&plain, pointer(1, .ended, Self.start, 0.05),
                                                      target: Self.twistTarget).events
        selected += plain.time(now: 2).events
        #expect(!selected.isEmpty, "without a command the tap selects")

        var session: Session = try makeSession()
        send(&session, pointer(1, .began, Self.start, 0), target: Self.twistTarget)
        session.endForCommand()
        var events: [TwistGestureEvent<Int>] = send(&session, pointer(1, .ended, Self.start, 0.05),
                                                    target: Self.twistTarget).events
        events += session.time(now: 2).events
        #expect(events.isEmpty, "after a command the lift selects nothing")

        var empty: Session = try makeSession()
        send(&empty, pointer(1, .began, Self.start, 0), target: .empty)
        empty.endForCommand()
        var cleared: [TwistGestureEvent<Int>] = send(&empty, pointer(1, .ended, Self.start, 0.05),
                                                     target: .empty).events
        cleared += empty.time(now: 2).events
        #expect(cleared.contains(.clearSelection), "a press on empty space is not ended")
    }

    @Test func commandLeavesACameraDragRunning() throws {
        var session: Session = try makeSession()
        send(&session, pointer(1, .began, Self.start, 0), target: .empty)
        for index in 1...4 {
            send(&session, pointer(1, .moved, Self.start + Vec2(10 * Double(index), 0), 0.01 * Double(index)),
                 target: .empty)
        }
        let before: BoundedOrbit = session.orbit
        #expect(before.isMoved, "the drag orbits")
        session.endForCommand()
        let output: Output = send(&session, pointer(1, .moved, Self.start + Vec2(80, 0), 0.05), target: .empty)
        #expect(output.cameraChanged && session.orbit != before, "the drag goes on")
    }

    @Test func commandKeepsAPendingTurnNoTwistOwns() throws {
        let turn: TwistPendingTurn<Int> = TwistPendingTurn<Int>(control: 2, steps: -1)
        var session: Session = try makeSession()
        session.pending = turn
        session.endForCommand()
        #expect(session.pending == turn, "no touch: a keyboard pending turn stays")
        send(&session, pointer(1, .began, Self.start, 0), target: Self.twistTarget)
        session.endForCommand()
        #expect(session.pending == turn, "a finger that rests on a control does not own it")
        let lift: Output = send(&session, pointer(1, .ended, Self.start, 0.05), target: Self.twistTarget)
        #expect(lift.events.isEmpty)
        #expect(session.pending == turn)
    }
}
