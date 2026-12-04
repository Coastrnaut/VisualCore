// TwistControlGestureTests — feature R03-G03-06 T-R03G0306-003 (agent A) (FR-R03G0306-012; clarifications 6, 7;
// research D1; data-model.md §Shared). The shared twist-control flow with `Int` controls and fixed synthetic pointer
// events: taps select, clear or do nothing; a screen-x twist rounds half away from zero, clamps and commits once on
// release; a ring twist of a quarter turn at 100 pt travels ≈ 157; a second pointer, a cancelled pointer and
// `cancel()` discard; a fixed control blocks once; an ended level explains once; drags off controls orbit at π/600 rad
// per point within the limits; a double tap on empty space resets; `cameraChanged` follows the orbit; `target` is
// called once per touch. Taps use the shared recognizers' thresholds (10 pt, 0.3 s). Fixed inputs only, no
// randomness, no wall-clock asserts; plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct TwistControlGestureTests {
    // MARK: - Fixtures

    private typealias Flow = TwistControlGesture<Int>
    private typealias Event = TwistGestureEvent<Int>

    private static let viewport: Vec2 = Vec2(400, 400)
    private static let start: Vec2 = Vec2(200, 200)
    private static let rate: Double = Double.pi / 600

    /// Limits yaw −1 … 1, pitch −0.5 … 0.5, distance 2 … 20 around the origin, authored at yaw 0, pitch 0, distance 10.
    private func makeFlow() throws -> Flow {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 2...20, target: Vec3.zero,
                                                  authoredYaw: 0, authoredPitch: 0, authoredDistance: 10)
        return Flow(orbit: BoundedOrbit(limits: limits), stepTravel: 24)
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// Sends one event with a fixed target and returns its output.
    private func send(_ flow: inout Flow, _ event: PointerEvent, target: TwistTarget<Int>,
                      ended: Bool = false) -> TwistGestureOutput<Int> {
        flow.handle(event, viewport: Self.viewport, target: { () -> TwistTarget<Int> in target }, ended: ended)
    }

    /// A one-finger drag from `from` by `offset` in `moves` equal moves, 0.01 s apart, then (when `lift`) a lift at
    /// the last point. Returns every event in order.
    private func drag(_ flow: inout Flow, target: TwistTarget<Int>, from: Vec2 = TwistControlGestureTests.start,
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
    private func tap(_ flow: inout Flow, target: TwistTarget<Int>, at: Vec2 = TwistControlGestureTests.start,
                     time: Double = 0) -> [Event] {
        var events: [Event] = send(&flow, pointer(1, .began, at, time), target: target).events
        events += send(&flow, pointer(1, .ended, at, time + 0.05), target: target).events
        return events
    }

    private func commits(_ events: [Event]) -> [Event] {
        events.filter { (event: Event) -> Bool in
            if case .commit = event { return true }
            return false
        }
    }

    private func pendings(_ events: [Event]) -> [Int] {
        var counts: [Int] = []
        for event in events {
            if case .pending(_, let count) = event { counts.append(count) }
        }
        return counts
    }

    private func screenControl(limit: Int) -> TwistTarget<Int> {
        .control(0, twist: nil, limit: limit)
    }

    // MARK: - Taps

    @Test func tapsSelectClearOrDoNothing() throws {
        var flow: Flow = try makeFlow()
        let onControl: [Event] = tap(&flow, target: screenControl(limit: 3))
        #expect(onControl == [.select(0)])
        let onSelectable: [Event] = tap(&flow, target: .selectable(5), time: 1)
        #expect(onSelectable == [.select(5)])
        let onEmpty: [Event] = tap(&flow, target: .empty, time: 2)
        #expect(onEmpty == [.clearSelection, .discardPending])
        let onBlocker: [Event] = tap(&flow, target: .blocker, time: 3)
        #expect(onBlocker.isEmpty)
        #expect(!flow.orbit.isMoved)
    }

    // MARK: - Screen-x twist

    @Test func screenTwistPendsThenCommitsOnce() throws {
        var flow: Flow = try makeFlow()
        let events: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(48, 0), moves: 8)
        #expect(events.first == .select(0))
        // Every twisting move restates the count; collapsed, the counts rise 1 then 2.
        var collapsed: [Int] = []
        for k in pendings(events) where collapsed.last != k { collapsed.append(k) }
        #expect(collapsed == [1, 2])
        #expect(pendings(events).count > collapsed.count, "the count is restated on every move")
        #expect(commits(events) == [.commit(0, 2)])
        #expect(events.last == .commit(0, 2))
        #expect(!flow.orbit.isMoved)
    }

    @Test func screenTwistRoundsHalfAwayFromZeroAndClamps() throws {
        let offsets: [Double] = [60, 35.9, -36, 5_000]
        let expected: [Int] = [3, 1, -2, 3]
        for index in offsets.indices {
            var flow: Flow = try makeFlow()
            let events: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(offsets[index], 0),
                                       moves: 20)
            #expect(commits(events) == [.commit(0, expected[index])], "offset \(offsets[index])")
        }
    }

    @Test func twistBackToZeroCommitsNothing() throws {
        var flow: Flow = try makeFlow()
        var events: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(48, 0), moves: 8, lift: false)
        var point: Vec2 = Self.start + Vec2(48, 0)
        for index in 1...8 {
            point = Self.start + Vec2(48 - 6 * Double(index), 0)
            events += send(&flow, pointer(1, .moved, point, 1 + 0.01 * Double(index)), target: .empty).events
        }
        events += send(&flow, pointer(1, .ended, point, 2), target: .empty).events
        #expect(commits(events).isEmpty)
        #expect(pendings(events).last == 0)
        #expect(flow.phase == .idle)
    }

    // MARK: - Ring twist

    @Test func ringQuarterTurnTravelsAboutOneHundredFiftySeven() throws {
        let camera: OrbitCamera = OrbitCamera(target: Vec3.zero, distance: 5, yaw: 0, pitch: 0)
        let viewProjection: Mat4 = camera.viewProjection(aspect: Self.viewport.x / Self.viewport.y)
        let ring: RingTwist = try #require(RingTwist(centre: Vec3.zero, axis: Vec3(0, 0, 1), radius: 1,
                                                     viewport: Self.viewport, viewProjection: viewProjection,
                                                     eye: camera.eye, minimumExtent: 22))
        #expect(ring.sense == 1)
        var flow: Flow = try makeFlow()
        let target: TwistTarget<Int> = .control(0, twist: ring, limit: 10)
        let degree: Double = Double.pi / 180
        var point: Vec2 = ring.centre + Vec2(100, 0)
        var events: [Event] = send(&flow, pointer(1, .began, point, 0), target: target).events
        for k in 1...90 {
            let angle: Double = Double(k) * degree
            point = ring.centre + Vec2(100 * cos(angle), -100 * sin(angle))
            events += send(&flow, pointer(1, .moved, point, 0.01 * Double(k)), target: target).events
        }
        let travel: Double = try #require(flow.twistTravel)
        #expect(abs(travel - 157.08) <= 0.5)
        events += send(&flow, pointer(1, .ended, point, 1), target: target).events
        #expect(commits(events) == [.commit(0, 7)])
    }

    // MARK: - Pinch, cancel, block, explain

    @Test func secondPointerDiscardsAndPinchesUntilEveryPointerLifts() throws {
        var flow: Flow = try makeFlow()
        var events: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(48, 0), moves: 8, lift: false)
        #expect(pendings(events).last == 2)
        let first: Vec2 = Self.start + Vec2(48, 0)
        let second: Vec2 = first + Vec2(100, 100)
        let down: [Event] = send(&flow, pointer(2, .began, second, 1), target: .empty).events
        #expect(down.contains(.discardPending))
        let spread: TwistGestureOutput<Int> = send(&flow, pointer(2, .moved, second + Vec2(50, 50), 1.1),
                                                   target: .empty)
        #expect(spread.cameraChanged)
        #expect(abs(flow.orbit.distance - 10 / 1.5) < 1e-9)
        events = send(&flow, pointer(2, .ended, second + Vec2(50, 50), 1.2), target: .empty).events
        for index in 1...5 {
            let point: Vec2 = first + Vec2(10 * Double(index), 0)
            events += send(&flow, pointer(1, .moved, point, 1.2 + 0.01 * Double(index)), target: .empty).events
        }
        events += send(&flow, pointer(1, .ended, first + Vec2(50, 0), 1.3), target: .empty).events
        #expect(commits(events).isEmpty)
        #expect(pendings(events).isEmpty)
        #expect(flow.phase == .idle)
        let next: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(24, 0), moves: 4, time: 2)
        #expect(commits(next) == [.commit(0, 1)])
    }

    @Test func cancelAndCancelledPointerDiscardWithoutCommit() throws {
        var flow: Flow = try makeFlow()
        _ = drag(&flow, target: screenControl(limit: 3), offset: Vec2(48, 0), moves: 8, lift: false)
        let cancelled: TwistGestureOutput<Int> = flow.cancel()
        #expect(cancelled.events == [.discardPending])
        let after: [Event] = send(&flow, pointer(1, .ended, Self.start + Vec2(48, 0), 1), target: .empty).events
        #expect(after.isEmpty)
        #expect(flow.phase == .idle)

        var other: Flow = try makeFlow()
        var events: [Event] = drag(&other, target: screenControl(limit: 3), offset: Vec2(48, 0), moves: 8,
                                   lift: false)
        let lost: [Event] = send(&other, pointer(1, .cancelled, Self.start + Vec2(48, 0), 1), target: .empty).events
        #expect(lost.contains(.discardPending))
        events += lost
        #expect(commits(events).isEmpty)
        #expect(other.phase == .idle)
    }

    @Test func fixedControlBlocksOnceAndOrbits() throws {
        var flow: Flow = try makeFlow()
        let events: [Event] = drag(&flow, target: screenControl(limit: 0), offset: Vec2(60, 0), moves: 10)
        #expect(events == [.blocked(0)])
        #expect(abs(flow.orbit.yaw - 60 * Self.rate) < 1e-9)
        let tapped: [Event] = tap(&flow, target: screenControl(limit: 0), time: 1)
        #expect(tapped == [.select(0)])
    }

    @Test func endedLevelExplainsOncePerGesture() throws {
        var flow: Flow = try makeFlow()
        let events: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(60, 0), moves: 10,
                                   ended: true)
        #expect(events == [.explain])
        #expect(!flow.orbit.isMoved)
        let again: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(60, 0), moves: 10,
                                  ended: true, time: 1)
        #expect(again == [.explain])
    }

    @Test func makeInertStopsAPressUntilLift() throws {
        var flow: Flow = try makeFlow()
        _ = send(&flow, pointer(1, .began, Self.start, 0), target: screenControl(limit: 3))
        flow.makeInert()
        let up: [Event] = send(&flow, pointer(1, .ended, Self.start, 0.05), target: .empty).events
        #expect(up.isEmpty)
        let later: [Event] = drag(&flow, target: screenControl(limit: 3), offset: Vec2(24, 0), moves: 4, time: 1)
        #expect(commits(later) == [.commit(0, 1)])
    }

    // MARK: - Camera

    @Test func dragsOffControlsOrbitWithinLimits() throws {
        let targets: [TwistTarget<Int>] = [.selectable(4), .blocker, .empty]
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
        let second: TwistGestureOutput<Int> = send(&flow, pointer(1, .began, Self.start, 1.15), target: .blocker)
        let blockerUp: TwistGestureOutput<Int> = send(&flow, pointer(1, .ended, Self.start, 1.2), target: .blocker)
        #expect(!second.cameraChanged && !blockerUp.cameraChanged)
        #expect(flow.orbit.isMoved)
        let first: [Event] = tap(&flow, target: .empty, time: 2)
        #expect(first == [.clearSelection, .discardPending])
        _ = send(&flow, pointer(1, .began, Self.start, 2.15), target: .empty)
        let up: TwistGestureOutput<Int> = send(&flow, pointer(1, .ended, Self.start, 2.2), target: .empty)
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
        let targets: [TwistTarget<Int>] = [.empty, screenControl(limit: 3), screenControl(limit: 0)]
        for target in targets {
            var flow: Flow = try makeFlow()
            var point: Vec2 = Self.start
            let down: TwistGestureOutput<Int> = send(&flow, pointer(1, .began, point, 0), target: target)
            #expect(!down.cameraChanged)
            for index in 1...12 {
                point = Self.start + Vec2(5 * Double(index), 0)
                let before: BoundedOrbit = flow.orbit
                let output: TwistGestureOutput<Int> = send(&flow, pointer(1, .moved, point, 0.01 * Double(index)),
                                                           target: target)
                #expect(output.cameraChanged == (flow.orbit != before))
            }
            let before: BoundedOrbit = flow.orbit
            let up: TwistGestureOutput<Int> = send(&flow, pointer(1, .ended, point, 0.2), target: target)
            #expect(up.cameraChanged == (flow.orbit != before))
        }
    }

    // MARK: - Target calls and ignored input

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
            _ = flow.handle(event, viewport: Self.viewport, target: { () -> TwistTarget<Int> in
                calls += 1
                return .control(0, twist: nil, limit: 3)
            }, ended: false)
        }
        #expect(calls == 2)
    }

    @Test func nonFiniteInputIsIgnored() throws {
        var flow: Flow = try makeFlow()
        var calls: Int = 0
        let bad: PointerEvent = pointer(1, .began, Vec2(Double.nan, 0), 0)
        let output: TwistGestureOutput<Int> = flow.handle(bad, viewport: Self.viewport,
                                                          target: { () -> TwistTarget<Int> in
            calls += 1
            return .empty
        }, ended: false)
        #expect(output == TwistGestureOutput<Int>())
        #expect(calls == 0)
        #expect(flow.time(now: Double.infinity) == TwistGestureOutput<Int>())
        #expect(flow.phase == .idle)
    }
}
