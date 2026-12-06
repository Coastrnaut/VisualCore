// SceneSelectionCycleTests — feature R03-G06-06 T-R03G0606-003 (agent A) (research D8 lift L3; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The list and count forms of
// `SceneSelectionCycle.next`: forward and back, wrapping at both ends, a nil current giving the first (forward) or
// last (back), a current not in the list or out of range doing the same, an empty list or count below 1 giving nil;
// both forms agree with the games' copied formula over a fixed sweep. Fixed inputs only, plain loops and explicit
// types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SceneSelectionCycleTests {
    private static let order: [Int] = [3, 7, 1, 9]

    // MARK: - List

    @Test func listStepsForwardAndBackWithWrapping() {
        #expect(SceneSelectionCycle.next(in: Self.order, current: 3, forward: true) == 7)
        #expect(SceneSelectionCycle.next(in: Self.order, current: 1, forward: true) == 9)
        #expect(SceneSelectionCycle.next(in: Self.order, current: 9, forward: true) == 3)
        #expect(SceneSelectionCycle.next(in: Self.order, current: 7, forward: false) == 3)
        #expect(SceneSelectionCycle.next(in: Self.order, current: 3, forward: false) == 9)
    }

    @Test func listWithoutACurrentEntryStartsAtAnEnd() {
        #expect(SceneSelectionCycle.next(in: Self.order, current: nil, forward: true) == 3)
        #expect(SceneSelectionCycle.next(in: Self.order, current: nil, forward: false) == 9)
        #expect(SceneSelectionCycle.next(in: Self.order, current: 4, forward: true) == 3)
        #expect(SceneSelectionCycle.next(in: Self.order, current: -1, forward: false) == 9)
    }

    @Test func emptyListHasNoNext() {
        #expect(SceneSelectionCycle.next(in: [], current: nil, forward: true) == nil)
        #expect(SceneSelectionCycle.next(in: [], current: 0, forward: false) == nil)
    }

    @Test func singleEntryListStaysPut() {
        #expect(SceneSelectionCycle.next(in: [5], current: 5, forward: true) == 5)
        #expect(SceneSelectionCycle.next(in: [5], current: 5, forward: false) == 5)
        #expect(SceneSelectionCycle.next(in: [5], current: nil, forward: false) == 5)
    }

    @Test func listMatchesTheGamesFormula() {
        for current in -1...10 {
            for forward in [true, false] {
                var expected: Int = forward ? Self.order[0] : Self.order[Self.order.count - 1]
                if let at = Self.order.firstIndex(of: current) {
                    expected = forward ? Self.order[(at + 1) % Self.order.count]
                                       : Self.order[(at + Self.order.count - 1) % Self.order.count]
                }
                #expect(SceneSelectionCycle.next(in: Self.order, current: current, forward: forward) == expected)
            }
        }
    }

    // MARK: - Count

    @Test func countStepsForwardAndBackWithWrapping() {
        #expect(SceneSelectionCycle.next(count: 4, current: 0, forward: true) == 1)
        #expect(SceneSelectionCycle.next(count: 4, current: 3, forward: true) == 0)
        #expect(SceneSelectionCycle.next(count: 4, current: 2, forward: false) == 1)
        #expect(SceneSelectionCycle.next(count: 4, current: 0, forward: false) == 3)
    }

    @Test func countWithoutACurrentIndexStartsAtAnEnd() {
        #expect(SceneSelectionCycle.next(count: 4, current: nil, forward: true) == 0)
        #expect(SceneSelectionCycle.next(count: 4, current: nil, forward: false) == 3)
        #expect(SceneSelectionCycle.next(count: 4, current: 4, forward: true) == 0)
        #expect(SceneSelectionCycle.next(count: 4, current: -1, forward: false) == 3)
    }

    @Test func emptyCountHasNoNext() {
        #expect(SceneSelectionCycle.next(count: 0, current: nil, forward: true) == nil)
        #expect(SceneSelectionCycle.next(count: -2, current: 0, forward: false) == nil)
    }

    @Test func countMatchesTheGamesFormula() {
        for count in 1...6 {
            for current in -2...7 {
                for forward in [true, false] {
                    var expected: Int = forward ? 0 : count - 1
                    if current >= 0, current < count {
                        expected = forward ? (current + 1) % count : (current + count - 1) % count
                    }
                    #expect(SceneSelectionCycle.next(count: count, current: current, forward: forward) == expected)
                }
            }
        }
    }
}
