// CarryGestureTests — feature R03-G05-06 T-R03G0506-003/004 (agent A) (FR-R03G0506-001, -003, -005, -012; research
// D1; data-model.md §Shared). The shared carry flow with `Int` sources and targets and fixed synthetic pointer events:
// taps select, clear or do nothing; a drag from a source past 10 points selects, hovers its first target and every
// change only, and drops once on release over a target or cancels over nothing; a second pointer, a cancelled pointer
// and `cancel()` cancel the carry; a blocked source blocks once and orbits; an ended level explains once; drags off
// sources orbit at π/600 rad per point within the limits; a double tap on empty space resets; `cameraChanged` follows
// the orbit; `target` is called once per touch; two runs of one transcript are equal. Taps use the shared
// recognizers' thresholds (10 pt, 0.3 s). Fixed inputs only, no randomness, no wall-clock asserts; plain loops and
// explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct CarryGestureTests {
    // MARK: - Fixtures

    private typealias Flow = CarryGesture<Int, Int>
    private typealias Event = CarryGestureEvent<Int, Int>
    private typealias Output = CarryGestureOutput<Int, Int>

    private static let viewport: Vec2 = Vec2(400, 400)
    private static let start: Vec2 = Vec2(200, 200)
    private static let rate: Double = Double.pi / 600

    /// Limits yaw −1 … 1, pitch −0.5 … 0.5, distance 2 … 20 around the origin, authored at yaw 0, pitch 0, distance 10.
    private func makeFlow() throws -> Flow {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 2...20, target: Vec3.zero,
                                                  authoredYaw: 0, authoredPitch: 0, authoredDistance: 10)
        return Flow(orbit: BoundedOrbit(limits: limits))
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// The fixed drop targets: nil left of x = 230, then one target per 30 points (x 230 … 259 → 1, 260 … 289 → 2).
    private static func columns(_ point: Vec2) -> Int? {
        point.x >= 230 ? Int((point.x - 200) / 30) : nil
    }

    /// Sends one event with a fixed target and the fixed drop targets and returns its output.
    private func send(_ flow: inout Flow, _ event: PointerEvent, target: CarryTarget<Int>,
                      ended: Bool = false) -> Output {
        flow.handle(event, viewport: Self.viewport, target: { () -> CarryTarget<Int> in target },
                    dropTarget: { (point: Vec2) -> Int? in Self.columns(point) }, ended: ended)
    }

    /// A one-finger drag from `from` by `offset` in `moves` equal moves, 0.01 s apart, then (when `lift`) a lift at
    /// the last point. Returns every event in order.
    private func drag(_ flow: inout Flow, target: CarryTarget<Int>, from: Vec2 = CarryGestureTests.start,
                      offset: Vec2, moves: Int, lift: Bool = true, ended: Bool = false,
                      time: Double = 0) -> [Event] {
        var events: [Event] = []
        events += send(&flow, pointer(1, .began, from, time), target: target, ended: ended).events
        var point: Vec2 = from
        for index in 1...moves {
            let fraction: Double = Double(index) / Double(moves)
            point = from + offset * fraction
            let event: PointerEvent = pointer(1, .moved, point, time + 0.01 * Double(index))
            events += send(&flow, event, target: target, ended: ended).events
        }
        if lift {
            let event: PointerEvent = pointer(1, .ended, point, time + 0.01 * Double(moves + 1))
            events += send(&flow, event, target: target, ended: ended).events
        }
        return events
    }

    /// A tap at `at`: down at `time`, up 0.05 s later.
    private func tap(_ flow: inout Flow, target: CarryTarget<Int>, at: Vec2 = CarryGestureTests.start,
                     time: Double = 0) -> [Event] {
        var events: [Event] = send(&flow, pointer(1, .began, at, time), target: target).events
        events += send(&flow, pointer(1, .ended, at, time + 0.05), target: target).events
        return events
    }

    private func count(_ events: [Event], of wanted: Event) -> Int {
        var total: Int = 0
        for event in events where event == wanted { total += 1 }
        return total
    }

    private func drops(_ events: [Event]) -> [Event] {
        events.filter { (event: Event) -> Bool in
            if case .drop = event { return true }
            return false
        }
    }

    // MARK: - Taps

    @Test func tapsSelectClearOrDoNothing() throws {
        var flow: Flow = try makeFlow()
        let onSource: [Event] = tap(&flow, target: .source(1))
        #expect(onSource == [.select(1)])
        let onBlocked: [Event] = tap(&flow, target: .blockedSource(2), time: 1)
        #expect(onBlocked == [.select(2)])
        let onSelectable: [Event] = tap(&flow, target: .selectable(3), time: 2)
        #expect(onSelectable == [.select(3)])
        let onBlocker: [Event] = tap(&flow, target: .blocker, time: 3)
        #expect(onBlocker.isEmpty)
        let onEmpty: [Event] = tap(&flow, target: .empty, time: 4)
        #expect(onEmpty == [.clearSelection])
        #expect(!flow.orbit.isMoved)
        #expect(!flow.isCarrying)
    }

    // MARK: - Carry

    @Test func carryHoversOnChangeAndDropsOnce() throws {
        var flow: Flow = try makeFlow()
        // Moves at x 210 … 260: the drag begins at 220 (past 10 points) over nothing, then 230 … 250 → 1, 260 → 2.
        var events: [Event] = drag(&flow, target: .source(7), offset: Vec2(60, 0), moves: 6, lift: false)
        #expect(events == [.select(7), .hover(nil), .hover(1), .hover(2)])
        #expect(flow.isCarrying)
        #expect(!flow.orbit.isMoved)
        let up: Output = send(&flow, pointer(1, .ended, Self.start + Vec2(60, 0), 0.07), target: .empty)
        events += up.events
        #expect(up.events == [.drop(7, 2)])
        #expect(!up.cameraChanged)
        #expect(drops(events) == [.drop(7, 2)])
        #expect(!flow.isCarrying)
        #expect(flow.phase == .idle)
        #expect(!flow.orbit.isMoved)
    }

    @Test func releaseOverNothingCancelsTheCarry() throws {
        var flow: Flow = try makeFlow()
        let short: [Event] = drag(&flow, target: .source(4), offset: Vec2(15, 0), moves: 3)
        #expect(short == [.select(4), .hover(nil), .cancelCarry])

        // Over a target and back to nothing: the last hover is nil, so the release cancels.
        var events: [Event] = drag(&flow, target: .source(4), offset: Vec2(40, 0), moves: 4, lift: false, time: 1)
        #expect(events == [.select(4), .hover(nil), .hover(1)])
        let back: PointerEvent = pointer(1, .moved, Self.start + Vec2(20, 0), 1.1)
        events += send(&flow, back, target: .empty).events
        events += send(&flow, pointer(1, .ended, Self.start + Vec2(20, 0), 1.2), target: .empty).events
        #expect(events == [.select(4), .hover(nil), .hover(1), .hover(nil), .cancelCarry])
        #expect(drops(events).isEmpty)
        #expect(!flow.orbit.isMoved)
    }

    @Test func dropTargetIsAskedOnlyWhileCarrying() throws {
        var flow: Flow = try makeFlow()
        var calls: Int = 0
        let targets: [CarryTarget<Int>] = [.source(1), .blockedSource(2), .selectable(3), .blocker, .empty]
        var time: Double = 0
        for target in targets {
            calls = 0
            var point: Vec2 = Self.start
            for phase in [PointerPhase.began, .moved, .moved, .moved, .ended] {
                if phase == .moved { point = point + Vec2(10, 0) }
                _ = flow.handle(pointer(1, phase, point, time), viewport: Self.viewport,
                                target: { () -> CarryTarget<Int> in target },
                                dropTarget: { (_: Vec2) -> Int? in
                                    calls += 1
                                    return nil
                                }, ended: false)
                time += 0.01
            }
            time += 1
            // A source drag begins on the second move and asks once there and once on the third move.
            if case .source = target {
                #expect(calls == 2)
            } else {
                #expect(calls == 0)
            }
        }
    }

    // MARK: - Pinch, cancel, block, explain

    @Test func secondPointerCancelsAndPinchesUntilEveryPointerLifts() throws {
        var flow: Flow = try makeFlow()
        _ = drag(&flow, target: .source(5), offset: Vec2(40, 0), moves: 4, lift: false)
        #expect(flow.isCarrying)
        let first: Vec2 = Self.start + Vec2(40, 0)
        let second: Vec2 = first + Vec2(100, 100)
        let down: [Event] = send(&flow, pointer(2, .began, second, 1), target: .empty).events
        #expect(down == [.cancelCarry])
        #expect(!flow.isCarrying)
        let spread: Output = send(&flow, pointer(2, .moved, second + Vec2(50, 50), 1.1), target: .empty)
        #expect(spread.cameraChanged)
        #expect(abs(flow.orbit.distance - 10 / 1.5) < 1e-9)
        var events: [Event] = send(&flow, pointer(2, .ended, second + Vec2(50, 50), 1.2), target: .empty).events
        for index in 1...5 {
            let point: Vec2 = first + Vec2(10 * Double(index), 0)
            events += send(&flow, pointer(1, .moved, point, 1.2 + 0.01 * Double(index)), target: .empty).events
        }
        events += send(&flow, pointer(1, .ended, first + Vec2(50, 0), 1.3), target: .empty).events
        #expect(events.isEmpty)
        #expect(flow.phase == .idle)
        let next: [Event] = drag(&flow, target: .source(5), offset: Vec2(40, 0), moves: 4, time: 2)
        #expect(next == [.select(5), .hover(nil), .hover(1), .drop(5, 1)])
    }

    @Test func cancelAndCancelledPointerCancelTheCarryOnce() throws {
        var flow: Flow = try makeFlow()
        _ = drag(&flow, target: .source(5), offset: Vec2(40, 0), moves: 4, lift: false)
        let cancelled: Output = flow.cancel()
        #expect(cancelled.events == [.cancelCarry])
        #expect(!cancelled.cameraChanged)
        let after: [Event] = send(&flow, pointer(1, .ended, Self.start + Vec2(40, 0), 1), target: .empty).events
        #expect(after.isEmpty)
        #expect(flow.phase == .idle)

        var other: Flow = try makeFlow()
        var events: [Event] = drag(&other, target: .source(5), offset: Vec2(40, 0), moves: 4, lift: false)
        let lost: [Event] = send(&other, pointer(1, .cancelled, Self.start + Vec2(40, 0), 1), target: .empty).events
        #expect(lost == [.cancelCarry])
        events += lost
        #expect(count(events, of: .cancelCarry) == 1)
        #expect(drops(events).isEmpty)
        #expect(other.phase == .idle)
    }

    @Test func blockedSourceBlocksOnceAndOrbits() throws {
        var flow: Flow = try makeFlow()
        let events: [Event] = drag(&flow, target: .blockedSource(3), offset: Vec2(60, 0), moves: 10)
        #expect(events == [.blocked(3)])
        #expect(abs(flow.orbit.yaw - 60 * Self.rate) < 1e-9)
        let tapped: [Event] = tap(&flow, target: .blockedSource(3), time: 1)
        #expect(tapped == [.select(3)])
    }

    @Test func endedLevelExplainsOncePerGestureAndCarriesNothing() throws {
        var flow: Flow = try makeFlow()
        let events: [Event] = drag(&flow, target: .source(2), offset: Vec2(60, 0), moves: 10, ended: true)
        #expect(events == [.explain])
        #expect(!flow.orbit.isMoved)
        #expect(!flow.isCarrying)
        let again: [Event] = drag(&flow, target: .source(2), offset: Vec2(60, 0), moves: 10, ended: true, time: 1)
        #expect(again == [.explain])
    }

    @Test func makeInertStopsACarryUntilLift() throws {
        var flow: Flow = try makeFlow()
        _ = drag(&flow, target: .source(6), offset: Vec2(40, 0), moves: 4, lift: false)
        flow.makeInert()
        #expect(!flow.isCarrying)
        var events: [Event] = send(&flow, pointer(1, .moved, Self.start + Vec2(70, 0), 0.1), target: .empty).events
        events += send(&flow, pointer(1, .ended, Self.start + Vec2(70, 0), 0.2), target: .empty).events
        #expect(events.isEmpty)
        #expect(!flow.orbit.isMoved)
        let later: [Event] = drag(&flow, target: .source(6), offset: Vec2(40, 0), moves: 4, time: 1)
        #expect(drops(later) == [.drop(6, 1)])
    }

    // MARK: - Camera

    @Test func dragsOffSourcesOrbitWithinLimits() throws {
        let targets: [CarryTarget<Int>] = [.selectable(4), .blocker, .empty]
        for target in targets {
            var flow: Flow = try makeFlow()
            let events: [Event] = drag(&flow, target: target, offset: Vec2(60, 30), moves: 10)
            #expect(events.isEmpty)
            #expect(abs(flow.orbit.yaw - 60 * Self.rate) < 1e-9)
            #expect(abs(flow.orbit.pitch + 30 * Self.rate) < 1e-9)
            _ = drag(&flow, target: target, offset: Vec2(2_000, -2_000), moves: 20, time: 1)
            #expect(flow.orbit.yaw == 1)
            #expect(flow.orbit.pitch == 0.5)
        }
    }

    @Test func doubleTapResetsOnlyOnEmpty() throws {
        var flow: Flow = try makeFlow()
        _ = drag(&flow, target: .empty, offset: Vec2(60, 0), moves: 10)
        #expect(flow.orbit.isMoved)
        _ = tap(&flow, target: .blocker, time: 1)
        let second: Output = send(&flow, pointer(1, .began, Self.start, 1.15), target: .blocker)
        let blockerUp: Output = send(&flow, pointer(1, .ended, Self.start, 1.2), target: .blocker)
        #expect(!second.cameraChanged && !blockerUp.cameraChanged)
        #expect(flow.orbit.isMoved)
        let first: [Event] = tap(&flow, target: .empty, time: 2)
        #expect(first == [.clearSelection])
        _ = send(&flow, pointer(1, .began, Self.start, 2.15), target: .empty)
        let up: Output = send(&flow, pointer(1, .ended, Self.start, 2.2), target: .empty)
        #expect(up.cameraChanged)
        #expect(!flow.orbit.isMoved)
    }

    @Test func resetViewReturnsToTheAuthoredView() throws {
        var flow: Flow = try makeFlow()
        _ = drag(&flow, target: .blocker, offset: Vec2(60, 30), moves: 10)
        #expect(flow.orbit.isMoved)
        flow.resetView()
        #expect(!flow.orbit.isMoved)
    }

    @Test func cameraChangedExactlyWhenTheOrbitChanged() throws {
        let targets: [CarryTarget<Int>] = [.empty, .source(1), .blockedSource(2)]
        for target in targets {
            var flow: Flow = try makeFlow()
            var point: Vec2 = Self.start
            let down: Output = send(&flow, pointer(1, .began, point, 0), target: target)
            #expect(!down.cameraChanged)
            for index in 1...12 {
                point = Self.start + Vec2(5 * Double(index), 0)
                let before: BoundedOrbit = flow.orbit
                let output: Output = send(&flow, pointer(1, .moved, point, 0.01 * Double(index)), target: target)
                #expect(output.cameraChanged == (flow.orbit != before))
            }
            let before: BoundedOrbit = flow.orbit
            let up: Output = send(&flow, pointer(1, .ended, point, 0.2), target: target)
            #expect(up.cameraChanged == (flow.orbit != before))
        }
    }

    // MARK: - Target calls, ignored input, determinism

    @Test func targetIsCalledOncePerTouch() throws {
        var flow: Flow = try makeFlow()
        var calls: Int = 0
        let script: [PointerEvent] = [
            pointer(1, .began, Self.start, 0),
            pointer(1, .moved, Self.start + Vec2(20, 0), 0.01),
            pointer(2, .began, Self.start + Vec2(100, 100), 0.02),
            pointer(2, .moved, Self.start + Vec2(150, 150), 0.03),
            pointer(2, .ended, Self.start + Vec2(150, 150), 0.04),
            pointer(1, .ended, Self.start + Vec2(20, 0), 0.05),
            pointer(3, .began, Self.start, 1),
            pointer(3, .ended, Self.start, 1.05),
        ]
        for event in script {
            _ = flow.handle(event, viewport: Self.viewport, target: { () -> CarryTarget<Int> in
                calls += 1
                return .source(0)
            }, dropTarget: { (point: Vec2) -> Int? in Self.columns(point) }, ended: false)
        }
        #expect(calls == 2)
    }

    @Test func nonFiniteInputIsIgnored() throws {
        var flow: Flow = try makeFlow()
        var calls: Int = 0
        let bad: [PointerEvent] = [
            pointer(1, .began, Vec2(Double.nan, 0), 0),
            pointer(1, .began, Vec2(0, Double.infinity), 0),
            pointer(1, .began, Self.start, Double.nan),
            pointer(1, .began, Self.start, -Double.infinity),
        ]
        for event in bad {
            let output: Output = flow.handle(event, viewport: Self.viewport, target: { () -> CarryTarget<Int> in
                calls += 1
                return .source(1)
            }, dropTarget: { (_: Vec2) -> Int? in
                calls += 1
                return 1
            }, ended: false)
            #expect(output == Output())
        }
        #expect(calls == 0)
        #expect(flow.time(now: Double.infinity) == Output())
        #expect(flow.time(now: Double.nan) == Output())
        #expect(flow.phase == .idle)

        // A non-finite move inside a carry changes nothing either.
        _ = drag(&flow, target: .source(1), offset: Vec2(40, 0), moves: 4, lift: false, time: 1)
        let move: Output = send(&flow, pointer(1, .moved, Vec2(Double.nan, 200), 1.1), target: .empty)
        #expect(move == Output())
        #expect(flow.isCarrying)
    }

    @Test func twoRunsOfOneTranscriptAreEqual() throws {
        let script: [PointerEvent] = [
            pointer(1, .began, Self.start, 0),
            pointer(1, .ended, Self.start, 0.05),
            pointer(1, .began, Self.start, 1),
            pointer(1, .moved, Self.start + Vec2(20, 0), 1.01),
            pointer(1, .moved, Self.start + Vec2(35, 0), 1.02),
            pointer(1, .moved, Self.start + Vec2(70, 0), 1.03),
            pointer(1, .ended, Self.start + Vec2(70, 0), 1.04),
            pointer(1, .began, Self.start, 2),
            pointer(1, .moved, Self.start + Vec2(30, 10), 2.01),
            pointer(2, .began, Self.start + Vec2(100, 100), 2.02),
            pointer(2, .moved, Self.start + Vec2(130, 130), 2.03),
            pointer(2, .ended, Self.start + Vec2(130, 130), 2.04),
            pointer(1, .ended, Self.start + Vec2(30, 10), 2.05),
            pointer(1, .began, Self.start, 3),
            pointer(1, .moved, Self.start + Vec2(-40, 25), 3.01),
            pointer(1, .ended, Self.start + Vec2(-40, 25), 3.02),
        ]
        let targets: [CarryTarget<Int>] = [.source(1), .source(1), .source(2), .empty]
        var runs: [[Output]] = []
        var orbits: [BoundedOrbit] = []
        for _ in 0..<2 {
            var flow: Flow = try makeFlow()
            var outputs: [Output] = []
            var touch: Int = 0
            for event in script {
                let target: CarryTarget<Int> = targets[min(touch, targets.count - 1)]
                outputs.append(send(&flow, event, target: target))
                if event.phase == .ended, event.id == 1 { touch += 1 }
            }
            outputs.append(flow.time(now: 4))
            runs.append(outputs)
            orbits.append(flow.orbit)
        }
        #expect(runs[0] == runs[1])
        #expect(orbits[0] == orbits[1])
        var all: [Event] = []
        for output in runs[0] { all += output.events }
        #expect(drops(all) == [.drop(1, 2)])
        #expect(count(all, of: .cancelCarry) == 1)
    }
}
