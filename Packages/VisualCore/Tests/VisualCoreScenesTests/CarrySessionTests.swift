// CarrySessionTests — feature R03-G18-06 T-R03G1806-005 (FR-R03G1806-001, 008; SC-R03G1806-001; research D2; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/shared.md §L2). The state a game keeps round `CarryGesture`,
// with `Int` sources and targets and fixed synthetic pointer events: a carry over two targets drops once; a release
// over nothing, a second finger, a cancelled pointer and `cancel()` end it without a drop; an unusable event and
// `forget()` make the rest of a touch inert (no drop, no selection, the orbit stays, the next touch is normal) while a
// camera drag goes on; the drop target is asked only for a carryable source; non-finite events change nothing; the
// orbit is re-framed only between touches; and `carry` always equals a value rebuilt from the events alone, which are
// the bare flow's. Fixed inputs only, no randomness, no wall-clock asserts; plain loops and explicit types (CI
// type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct CarrySessionTests {
    // MARK: - Fixtures

    private typealias Session = CarrySession<Int, Int>
    private typealias Carry = CarrySession<Int, Int>.Carry
    private typealias Flow = CarryGesture<Int, Int>
    private typealias Event = CarryGestureEvent<Int, Int>
    private typealias Output = CarryGestureOutput<Int, Int>

    private static let viewport: Vec2 = Vec2(400, 400)
    private static let start: Vec2 = Vec2(200, 200)

    /// Limits yaw −1 … 1, pitch −0.5 … 0.5, distance 2 … 20 around the origin, authored at yaw 0, pitch 0, distance 10.
    private func makeOrbit() throws -> BoundedOrbit {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 2...20, target: Vec3.zero,
                                                  authoredYaw: 0, authoredPitch: 0, authoredDistance: 10)
        return BoundedOrbit(limits: limits)
    }

    private func makeSession() throws -> Session {
        Session(orbit: try makeOrbit())
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// The fixed drop targets: nil left of x = 230, then one target per 30 points (x 230 … 259 → 1, 260 … 289 → 2).
    private static func columns(_ point: Vec2) -> Int? {
        point.x >= 230 ? Int((point.x - 200) / 30) : nil
    }

    /// Sends one event with a fixed target and the fixed drop targets, then settles as a game does after it applied the
    /// events.
    @discardableResult
    private func send(_ session: inout Session, _ event: PointerEvent, target: CarryTarget<Int>,
                      usable: Bool = true, ended: Bool = false) -> Output {
        let output: Output = session.handle(event, viewport: Self.viewport, usable: usable, ended: ended,
                                            target: { () -> CarryTarget<Int> in target },
                                            dropTarget: { (_: Int, point: Vec2) -> Int? in Self.columns(point) })
        session.settle()
        return output
    }

    /// Finger 1 goes down on `target` at ``start`` and moves right by `distance` points in steps of 10, 0.01 s apart,
    /// without a lift. Returns every event in order.
    @discardableResult
    private func dragWithoutLift(_ session: inout Session, target: CarryTarget<Int>, distance: Int,
                                 time: Double = 0) -> [Event] {
        var events: [Event] = send(&session, pointer(1, .began, Self.start, time), target: target).events
        for step in 1...(distance / 10) {
            let point: Vec2 = Self.start + Vec2(10 * Double(step), 0)
            events += send(&session, pointer(1, .moved, point, time + 0.01 * Double(step)), target: target).events
        }
        return events
    }

    /// Lifts finger 1 `distance` points right of ``start``.
    @discardableResult
    private func lift(_ session: inout Session, distance: Double, time: Double) -> Output {
        send(&session, pointer(1, .ended, Self.start + Vec2(distance, 0), time), target: .empty)
    }

    /// A whole new touch from `time` on carries source 3 over target 1 and drops it: the session is normal again.
    private func expectNormalCarry(_ session: inout Session, time: Double) {
        let events: [Event] = dragWithoutLift(&session, target: .source(3), distance: 40, time: time)
        #expect(events == [.select(3), .hover(nil), .hover(1)], "the next touch carries")
        #expect(session.carry == Carry(source: 3, hover: 1), "the next touch has its carry")
        let up: Output = lift(&session, distance: 40, time: time + 0.1)
        #expect(up.events == [.drop(3, 1)], "the next touch drops")
        expectIdle(session)
    }

    /// No pointer, no source, no carry and nothing suppressed.
    private func expectIdle(_ session: Session) {
        #expect(session.pointers.isEmpty, "no pointer is down")
        #expect(session.source == nil, "no source is held")
        #expect(session.carry == nil, "nothing is carried")
        #expect(!session.suppressed, "nothing is suppressed")
    }

    // MARK: - Carry and release

    @Test func carryOverTwoTargetsDropsOnce() throws {
        var session: Session = try makeSession()
        expectIdle(session)
        let down: PointerEvent = pointer(1, .began, Self.start, 0)
        #expect(session.beginsTouch(down), "the first finger begins a touch")
        send(&session, down, target: .source(7))
        #expect(session.pointers == [1] && session.source == 7, "the source is held from the touch-down on")
        #expect(session.carry == nil, "a press is no carry")
        #expect(!session.beginsTouch(pointer(2, .began, Self.start, 0.005)), "a second finger begins no touch")
        // Moves at x 210 … 260: the carry begins at 220 over nothing, then 230 … 250 → 1, 260 → 2.
        let hovers: [Carry?] = [nil, Carry(source: 7, hover: nil), Carry(source: 7, hover: 1),
                                Carry(source: 7, hover: 1), Carry(source: 7, hover: 1), Carry(source: 7, hover: 2)]
        for index in 0..<hovers.count {
            let point: Vec2 = Self.start + Vec2(10 * Double(index + 1), 0)
            send(&session, pointer(1, .moved, point, 0.01 * Double(index + 1)), target: .empty)
            #expect(session.carry == hovers[index], "move \(index + 1)")
        }
        let up: Output = lift(&session, distance: 60, time: 0.07)
        #expect(up.events == [.drop(7, 2)], "one drop, on the last target")
        #expect(!up.cameraChanged && !session.orbit.isMoved, "a carry leaves the camera alone")
        expectIdle(session)
        let late: Output = session.time(now: 2)
        #expect(late.events.isEmpty, "nothing follows the drop")
    }

    @Test func releaseWithoutATargetSendsNothing() throws {
        var session: Session = try makeSession()
        let events: [Event] = dragWithoutLift(&session, target: .source(4), distance: 40)
        #expect(events == [.select(4), .hover(nil), .hover(1)])
        let back: Vec2 = Self.start + Vec2(20, 0)
        send(&session, pointer(1, .moved, back, 0.05), target: .empty)
        #expect(session.carry == Carry(source: 4, hover: nil), "carried over nothing")
        let up: Output = lift(&session, distance: 20, time: 0.06)
        #expect(up.events == [.cancelCarry], "no drop")
        expectIdle(session)
    }

    // MARK: - The carry ends without a drop

    @Test func secondFingerEndsTheCarry() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .source(7), distance: 40)
        try #require(session.carry == Carry(source: 7, hover: 1), "the carry really runs")
        let second: Output = send(&session, pointer(2, .began, Vec2(300, 300), 0.05), target: .source(9))
        #expect(second.events == [.cancelCarry], "the second finger ends the carry")
        #expect(session.carry == nil && session.pointers == [1, 2])
        let first: Output = lift(&session, distance: 40, time: 0.06)
        #expect(first.events.isEmpty, "the first lift drops nothing")
        #expect(session.pointers == [2], "one finger is still down")
        let last: Output = send(&session, pointer(2, .ended, Vec2(300, 300), 0.07), target: .empty)
        #expect(last.events.isEmpty, "the last lift drops nothing")
        expectIdle(session)
        expectNormalCarry(&session, time: 1)
    }

    @Test func cancelledPointerEndsTheCarry() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .source(7), distance: 40)
        try #require(session.carry == Carry(source: 7, hover: 1), "the carry really runs")
        let output: Output = send(&session, pointer(1, .cancelled, Self.start + Vec2(40, 0), 0.05), target: .empty)
        #expect(output.events == [.cancelCarry], "no drop")
        expectIdle(session)
        expectNormalCarry(&session, time: 1)
    }

    @Test func cancelThenSettle() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .source(7), distance: 40)
        try #require(session.carry == Carry(source: 7, hover: 1), "the carry really runs")
        let output: Output = session.cancel()
        #expect(output.events == [.cancelCarry], "no drop")
        #expect(session.carry == nil && session.pointers.isEmpty, "every pointer is forgotten")
        session.settle()
        expectIdle(session)
        let stray: Output = lift(&session, distance: 40, time: 0.05)
        #expect(stray.events.isEmpty, "a late lift of the forgotten finger sends nothing")

        // A suppressed touch stays suppressed until the events were applied; `settle()` ends it.
        dragWithoutLift(&session, target: .source(7), distance: 40, time: 1)
        session.forget()
        let silent: Output = session.cancel()
        #expect(silent.events.isEmpty, "a forgotten carry is not cancelled again")
        #expect(session.suppressed, "the caller still reads the suppressed touch")
        session.settle()
        expectIdle(session)
        expectNormalCarry(&session, time: 2)
    }

    // MARK: - The rest of a touch made inert

    @Test func unusableEventMakesTheRestInert() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .source(7), distance: 40)
        try #require(session.carry == Carry(source: 7, hover: 1), "the carry really runs")
        let before: BoundedOrbit = session.orbit
        let foreign: Output = send(&session, pointer(1, .moved, Self.start + Vec2(50, 0), 0.05), target: .empty,
                                   usable: false)
        #expect(foreign == Output(), "the unusable event sends nothing")
        #expect(session.carry == nil && session.source == nil && session.suppressed)
        let later: Output = send(&session, pointer(1, .moved, Self.start + Vec2(70, 0), 0.06), target: .empty)
        #expect(later == Output(), "a usable move of the same touch sends nothing")
        #expect(session.carry == nil && session.suppressed)
        let up: Output = lift(&session, distance: 70, time: 0.07)
        #expect(up == Output(), "the release drops nothing")
        #expect(session.orbit == before)
        expectIdle(session)
        // A touch that begins with an unusable event is not suppressed: the game reports a blocker for it.
        send(&session, pointer(1, .began, Self.start, 1), target: .blocker, usable: false)
        #expect(session.pointers == [1] && !session.suppressed && session.source == nil)
        lift(&session, distance: 0, time: 1.05)
        expectNormalCarry(&session, time: 2)
    }

    @Test func forgetDuringACarry() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .source(7), distance: 40)
        try #require(session.carry == Carry(source: 7, hover: 1), "the carry really runs over a target")
        let before: BoundedOrbit = session.orbit
        session.forget()
        #expect(session.carry == nil && session.source == nil && session.suppressed)
        #expect(session.pointers == [1], "the finger is still down")
        let moved: Output = send(&session, pointer(1, .moved, Self.start + Vec2(60, 0), 0.05), target: .empty)
        #expect(moved == Output(), "a further move gives no hover and no camera change")
        #expect(session.carry == nil)
        let up: Output = lift(&session, distance: 60, time: 0.06)
        #expect(up == Output(), "the release gives no drop")
        #expect(session.orbit == before, "the orbit stays")
        expectIdle(session)
        expectNormalCarry(&session, time: 1)
    }

    @Test func forgetDuringAPress() throws {
        // Without the call the tap selects, at the lift or by its timeout.
        var plain: Session = try makeSession()
        send(&plain, pointer(1, .began, Self.start, 0), target: .source(7))
        var selected: [Event] = lift(&plain, distance: 0, time: 0.05).events
        selected += plain.time(now: 2).events
        try #require(selected == [.select(7)], "a plain tap selects")

        let targets: [CarryTarget<Int>] = [.source(7), .blockedSource(7), .selectable(7)]
        for target in targets {
            var session: Session = try makeSession()
            send(&session, pointer(1, .began, Self.start, 0), target: target)
            session.forget()
            #expect(session.source == nil && session.suppressed, "\(target)")
            var events: [Event] = lift(&session, distance: 0, time: 0.05).events
            events += session.time(now: 0.9).events
            #expect(events.isEmpty, "\(target): the release selects nothing")
            #expect(!session.orbit.isMoved, "\(target): the orbit stays")
            expectIdle(session)
            expectNormalCarry(&session, time: 1)
        }
    }

    @Test func forgetDuringACameraDrag() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .blocker, distance: 40)
        try #require(session.orbit.isMoved, "the camera drag really runs")
        let before: BoundedOrbit = session.orbit
        session.forget()
        #expect(session.orbit == before, "the call itself moves nothing")
        #expect(session.suppressed, "the touch sends nothing more")
        let moved: Output = send(&session, pointer(1, .moved, Self.start + Vec2(60, 0), 0.05), target: .empty)
        #expect(moved.cameraChanged && moved.events.isEmpty, "the camera drag goes on")
        #expect(session.orbit != before)
        let up: Output = lift(&session, distance: 60, time: 0.06)
        #expect(up.events.isEmpty)
        expectIdle(session)
        expectNormalCarry(&session, time: 1)
    }

    @Test func forgetBetweenTouches() throws {
        var session: Session = try makeSession()
        let before: BoundedOrbit = session.orbit
        session.forget()
        #expect(session.orbit == before)
        expectIdle(session)
        expectNormalCarry(&session, time: 0)
        session.forget()
        expectIdle(session)
        expectNormalCarry(&session, time: 1)
    }

    // MARK: - What the closures are asked

    @Test func dropTargetIsNeverAskedForABlocker() throws {
        let targets: [CarryTarget<Int>] = [.source(7), .blocker, .empty, .selectable(7), .blockedSource(7)]
        for target in targets {
            var session: Session = try makeSession()
            var touched: Int = 0
            var sources: [Int] = []
            var points: [Vec2] = []
            for index in 0...5 {
                let phase: PointerPhase = index == 0 ? .began : (index == 5 ? .ended : .moved)
                let point: Vec2 = Self.start + Vec2(10 * Double(min(index, 4)), 0)
                _ = session.handle(pointer(1, phase, point, 0.01 * Double(index)), viewport: Self.viewport,
                                   usable: true, ended: false,
                                   target: { () -> CarryTarget<Int> in
                                       touched += 1
                                       return target
                                   }, dropTarget: { (source: Int, at: Vec2) -> Int? in
                                       sources.append(source)
                                       points.append(at)
                                       return nil
                                   })
                session.settle()
            }
            #expect(touched == 1, "\(target): the touch-down is asked for once")
            if case .source = target {
                // The carry begins on the second move; it asks there and on each of the two moves after it.
                #expect(sources == [7, 7, 7], "the held source is passed on")
                #expect(points == [Vec2(220, 200), Vec2(230, 200), Vec2(240, 200)], "the finger is passed on")
            } else {
                #expect(sources.isEmpty, "\(target): no drop target is asked for")
            }
        }
    }

    @Test func nonFiniteEventsGiveAnEmptyOutput() throws {
        var session: Session = try makeSession()
        dragWithoutLift(&session, target: .source(7), distance: 40)
        let carried: Carry? = session.carry
        try #require(carried == Carry(source: 7, hover: 1), "the carry really runs")
        let events: [PointerEvent] = [
            pointer(2, .began, Vec2(Double.nan, 0), 0.05), pointer(1, .moved, Vec2(0, Double.infinity), 0.05),
            pointer(1, .ended, Self.start, Double.nan), pointer(1, .cancelled, Self.start, -Double.infinity)
        ]
        for (index, event) in events.enumerated() {
            var asked: Int = 0
            let output: Output = session.handle(event, viewport: Self.viewport, usable: false, ended: false,
                                                target: { () -> CarryTarget<Int> in
                                                    asked += 1
                                                    return .empty
                                                }, dropTarget: { (_: Int, _: Vec2) -> Int? in
                                                    asked += 1
                                                    return nil
                                                })
            session.settle()
            #expect(output == Output() && asked == 0, "event \(index): an empty output, nothing asked")
            #expect(session.carry == carried && session.pointers == [1], "event \(index): nothing changes")
            #expect(session.source == 7 && !session.suppressed, "event \(index): nothing is forgotten")
        }
        let timed: Output = session.time(now: Double.nan)
        #expect(timed == Output() && session.carry == carried)
        let up: Output = lift(&session, distance: 40, time: 0.06)
        #expect(up.events == [.drop(7, 1)], "the carry still drops")
        #expect(!session.beginsTouch(pointer(1, .began, Vec2(Double.nan, 0), 1)), "no touch begins")
        #expect(!session.beginsTouch(pointer(1, .began, Self.start, Double.nan)), "no touch begins")
        #expect(!session.beginsTouch(pointer(1, .moved, Self.start, 1)), "a move begins no touch")
    }

    // MARK: - Framing

    @Test func reframeOnlyBetweenTouches() throws {
        let centre: Vec3 = Vec3(0, 1, 0)
        let radius: Double = 3
        let portrait: Vec2 = Vec2(390, 844)
        var framer: SphereFramer = SphereFramer(centre: centre, radius: radius)
        var session: Session = Session(orbit: framer.initialOrbit)
        let first: BoundedOrbit = session.orbit

        session.reframe(framer: &framer, viewport: Vec2(844, 390))
        #expect(session.orbit == first, "an unchanged aspect changes nothing")

        dragWithoutLift(&session, target: .source(7), distance: 40)
        session.reframe(framer: &framer, viewport: portrait)
        #expect(session.orbit == first && framer.framedAspect == nil, "a finger is down: nothing changes")
        #expect(session.carry == Carry(source: 7, hover: 1), "the carry goes on")
        let up: Output = lift(&session, distance: 40, time: 0.05)
        #expect(up.events == [.drop(7, 1)])

        session.reframe(framer: &framer, viewport: portrait)
        let expected: BoundedOrbit = SphereFraming.reframed(first, centre: centre, radius: radius,
                                                            aspect: portrait.x / portrait.y)
        try #require(expected != first, "the portrait view really is another one")
        #expect(session.orbit == expected, "between touches the orbit is framed for the new aspect")
        #expect(framer.framedAspect != nil)
        session.reframe(framer: &framer, viewport: portrait)
        #expect(session.orbit == expected, "the same aspect again changes nothing")
        expectNormalCarry(&session, time: 1)
    }

    // MARK: - The carry and the events

    /// One step of the script of ``carryEqualsTheEvents()``.
    private struct Step {
        let event: PointerEvent
        let target: CarryTarget<Int>
        let ended: Bool
    }

    /// Appends one finger's drag right by `distance` points and its last event, `last`.
    private func append(_ steps: inout [Step], target: CarryTarget<Int>, distance: Int, last: PointerPhase,
                        time: Double, ended: Bool = false) {
        steps.append(Step(event: pointer(1, .began, Self.start, time), target: target, ended: ended))
        for step in 0..<(distance / 10) {
            let point: Vec2 = Self.start + Vec2(10 * Double(step + 1), 0)
            steps.append(Step(event: pointer(1, .moved, point, time + 0.01 * Double(step + 1)), target: target,
                              ended: ended))
        }
        let point: Vec2 = Self.start + Vec2(Double(distance), 0)
        steps.append(Step(event: pointer(1, last, point, time + 0.2), target: target, ended: ended))
    }

    @Test func carryEqualsTheEvents() throws {
        var steps: [Step] = []
        append(&steps, target: .source(1), distance: 90, last: .ended, time: 0)
        append(&steps, target: .source(2), distance: 20, last: .ended, time: 1)
        append(&steps, target: .source(3), distance: 50, last: .cancelled, time: 2)
        append(&steps, target: .source(4), distance: 0, last: .ended, time: 3)
        append(&steps, target: .blockedSource(5), distance: 40, last: .ended, time: 4)
        append(&steps, target: .selectable(6), distance: 40, last: .ended, time: 5)
        append(&steps, target: .source(7), distance: 40, last: .ended, time: 6, ended: true)
        append(&steps, target: .empty, distance: 0, last: .ended, time: 7)
        // A second finger comes down in the middle of a carry.
        append(&steps, target: .source(8), distance: 40, last: .moved, time: 8)
        let other: Vec2 = Vec2(300, 300)
        steps.append(Step(event: pointer(2, .began, other, 8.3), target: .source(9), ended: false))
        steps.append(Step(event: pointer(2, .moved, Vec2(340, 340), 8.32), target: .empty, ended: false))
        steps.append(Step(event: pointer(1, .ended, Self.start + Vec2(40, 0), 8.4), target: .empty, ended: false))
        steps.append(Step(event: pointer(2, .ended, Vec2(340, 340), 8.5), target: .empty, ended: false))
        append(&steps, target: .source(10), distance: 60, last: .ended, time: 10)

        var session: Session = try makeSession()
        var flow: Flow = Flow(orbit: try makeOrbit())
        var chosen: Int?
        var rebuilt: Carry?
        var carrying: Int = 0
        var drops: [Event] = []
        for (index, step) in steps.enumerated() {
            let output: Output = send(&session, step.event, target: step.target, ended: step.ended)
            let bare: Output = flow.handle(step.event, viewport: Self.viewport,
                                           target: { () -> CarryTarget<Int> in step.target },
                                           dropTarget: { (point: Vec2) -> Int? in Self.columns(point) },
                                           ended: step.ended)
            #expect(output == bare, "step \(index): the flow's output passes unchanged")
            #expect(session.orbit == flow.orbit, "step \(index): the flow's orbit")
            for event in output.events {
                switch event {
                case .select(let source):
                    chosen = source
                case .hover(let target):
                    let source: Int = try #require(chosen, "step \(index): a hover follows a selection")
                    rebuilt = Carry(source: source, hover: target)
                case .drop:
                    drops.append(event)
                    rebuilt = nil
                case .cancelCarry:
                    rebuilt = nil
                case .blocked, .clearSelection, .explain:
                    break
                }
            }
            #expect(session.carry == rebuilt, "step \(index): the carry is the one of the events")
            #expect((session.carry != nil) == flow.isCarrying, "step \(index): a carry only while the flow carries")
            if session.carry != nil { carrying += 1 }
        }
        #expect(drops == [.drop(1, 3), .drop(10, 2)], "the script drops twice")
        #expect(carrying > 10, "the script carries for \(carrying) steps")
        expectIdle(session)
    }
}
