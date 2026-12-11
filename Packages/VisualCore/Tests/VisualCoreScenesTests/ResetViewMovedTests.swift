// ResetViewMovedTests — feature R03-G08-06 T-R03G0806-003 (agent A) (research D8, lift M2; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). `resetView()` of
// `TwistControlGesture` and `CarryGesture` returns whether the orbit had moved (`orbit.isMoved` before the reset):
// true after an orbit, a pinch or both, false at the authored view; the orbit is the authored one afterwards. Fixed
// synthetic pointer events, plain loops and explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct ResetViewMovedTests {
    private typealias Twist = TwistControlGesture<Int>
    private typealias Carry = CarryGesture<Int, Int>

    /// How the camera is moved before the reset.
    private enum Move: CaseIterable {
        case none
        case orbit
        case pinch
        case both
    }

    private static let viewport: Vec2 = Vec2(400, 400)

    /// Limits yaw −1 … 1, pitch −0.5 … 0.5, distance 2 … 20 around the origin, authored at yaw 0, pitch 0, distance 10.
    private func makeOrbit() throws -> BoundedOrbit {
        let limits: OrbitLimits = try OrbitLimits(yaw: -1...1, pitch: -0.5...0.5, distance: 2...20, target: Vec3.zero,
                                                  authoredYaw: 0, authoredPitch: 0, authoredDistance: 10)
        return BoundedOrbit(limits: limits)
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// The events of `move`, all on empty space: a one-finger drag of 60 × 30 points, a two-finger spread, or the
    /// drag then the spread. Empty for `.none`.
    private func events(_ move: Move) -> [PointerEvent] {
        var list: [PointerEvent] = []
        if move == .orbit || move == .both {
            let start: Vec2 = Vec2(200, 200)
            list.append(pointer(1, .began, start, 0))
            for index in 1...6 {
                list.append(pointer(1, .moved, start + Vec2(10 * Double(index), 5 * Double(index)),
                                    0.01 * Double(index)))
            }
            list.append(pointer(1, .ended, start + Vec2(60, 30), 0.1))
        }
        if move == .pinch || move == .both {
            let first: Vec2 = Vec2(150, 150)
            let second: Vec2 = Vec2(250, 250)
            list.append(pointer(1, .began, first, 1))
            list.append(pointer(2, .began, second, 1.01))
            list.append(pointer(2, .moved, second + Vec2(50, 50), 1.1))
            list.append(pointer(2, .ended, second + Vec2(50, 50), 1.2))
            list.append(pointer(1, .ended, first, 1.3))
        }
        return list
    }

    @Test func twistGestureReportsWhetherTheOrbitHadMoved() throws {
        let authored: BoundedOrbit = try makeOrbit()
        for move in Move.allCases {
            var flow: Twist = Twist(orbit: authored, stepTravel: 24)
            for event in events(move) {
                _ = flow.handle(event, viewport: Self.viewport, target: { () -> TwistTarget<Int> in .empty },
                                ended: false)
            }
            #expect(flow.orbit.isMoved == (move != .none), "\(move): the move")
            let moved: Bool = flow.resetView()
            #expect(moved == (move != .none), "\(move): the result")
            #expect(flow.orbit == authored, "\(move): the authored orbit afterwards")
            let again: Bool = flow.resetView()
            #expect(!again, "\(move): a second reset finds the authored view")
        }
    }

    @Test func carryGestureReportsWhetherTheOrbitHadMoved() throws {
        let authored: BoundedOrbit = try makeOrbit()
        for move in Move.allCases {
            var flow: Carry = Carry(orbit: authored)
            for event in events(move) {
                _ = flow.handle(event, viewport: Self.viewport, target: { () -> CarryTarget<Int> in .empty },
                                dropTarget: { (_: Vec2) -> Int? in nil }, ended: false)
            }
            #expect(flow.orbit.isMoved == (move != .none), "\(move): the move")
            let moved: Bool = flow.resetView()
            #expect(moved == (move != .none), "\(move): the result")
            #expect(flow.orbit == authored, "\(move): the authored orbit afterwards")
            let again: Bool = flow.resetView()
            #expect(!again, "\(move): a second reset finds the authored view")
        }
    }
}
