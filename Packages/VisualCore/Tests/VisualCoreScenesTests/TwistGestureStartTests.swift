// TwistGestureStartTests — feature R03-G07-06 T-R03G0706-003 (agent A) (research D8, lift L6; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). `startsTwist(at:)` is
// true for a `.select` directly followed by `.pending` of the same control (any count, 0 included) and false for
// another control, another event at the index or after it, the last index and an index out of range; it equals
// Gradient Locksmith's inline rule (copied below) at every index of fixed outputs. Fixed inputs only.
import Testing
@testable import VisualCoreScenes

/// Gradient Locksmith's twist-start rule of `apply(_:state:tick:)`, copied (with the select's control).
private func locksmithTwistStart(_ events: [TwistGestureEvent<Int>], index: Int) -> Bool {
    guard case .select(let control) = events[index] else { return false }
    var twistStart: Bool = false
    if index + 1 < events.count, case .pending(let next, _) = events[index + 1], next == control {
        twistStart = true
    }
    return twistStart
}

@Suite struct TwistGestureStartTests {
    private typealias Output = TwistGestureOutput<Int>

    @Test func selectThenPendingOfTheSameControlStarts() {
        let output: Output = Output(events: [.select(3), .pending(3, 1)])
        #expect(output.startsTwist(at: 0))
        #expect(!output.startsTwist(at: 1))
        #expect(Output(events: [.select(3), .pending(3, 0)]).startsTwist(at: 0))
        #expect(Output(events: [.discardPending, .select(1), .pending(1, -1), .commit(1, -1)]).startsTwist(at: 1))
    }

    @Test func otherSequencesDoNotStart() {
        #expect(!Output(events: [.select(3), .pending(4, 1)]).startsTwist(at: 0))
        #expect(!Output(events: [.select(3), .commit(3, 1)]).startsTwist(at: 0))
        #expect(!Output(events: [.select(3), .select(3)]).startsTwist(at: 0))
        #expect(!Output(events: [.pending(3, 1), .pending(3, 1)]).startsTwist(at: 0))
        #expect(!Output(events: [.select(3)]).startsTwist(at: 0))
        #expect(!Output(events: [.clearSelection, .select(3)]).startsTwist(at: 1))
    }

    @Test func outOfRangeIsFalse() {
        let output: Output = Output(events: [.select(3), .pending(3, 1)])
        #expect(!output.startsTwist(at: -1))
        #expect(!output.startsTwist(at: 2))
        #expect(!output.startsTwist(at: Int.max))
        #expect(!output.startsTwist(at: Int.min))
        #expect(!Output().startsTwist(at: 0))
    }

    @Test func equalsLocksmithsRule() {
        let outputs: [[TwistGestureEvent<Int>]] = [
            [.select(0), .pending(0, 1), .pending(0, 0), .commit(0, 1)],
            [.select(2), .select(2), .pending(2, -1), .select(5), .pending(4, 1), .explain],
            [.blocked(1), .select(1), .discardPending, .clearSelection, .select(7), .pending(7, 0)],
        ]
        var checked: Int = 0
        for events in outputs {
            let output: Output = Output(events: events, cameraChanged: true)
            for index in events.indices {
                #expect(output.startsTwist(at: index) == locksmithTwistStart(events, index: index))
                checked += 1
            }
        }
        #expect(checked == 16)
    }
}
