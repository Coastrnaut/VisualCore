// SteppedCommitUnitStepTests — feature R03-G07-06 T-R03G0706-003 (agent A) (research D8, lift L7; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). `unitStep` is ±1 for
// counts ±1 over places 2 … 7 and every current; nil for count 0, for counts `resolve` makes a set and for invalid
// inputs; with two places the clamp makes every non-zero count a step, as `resolve` does; and it equals Gradient
// Locksmith's `commitAction` mapping (`.step(k)` → k, `.set` or nil → nothing; copied below) over a fixed sweep.
// Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

/// Gradient Locksmith's `commitAction` mapping of the shared resolve, copied (the direction of the turn it sends).
private func locksmithDirection(current: Int, count: Int, places: Int) -> Int? {
    switch SteppedCommit.resolve(current: current, count: count, places: places) {
    case .step(let direction)?:
        return direction
    case .some(.set), .none:
        return nil
    }
}

@Suite struct SteppedCommitUnitStepTests {
    @Test func onePlaceIsOneStep() {
        for places in 2...7 {
            for current in 0..<places {
                #expect(SteppedCommit.unitStep(current: current, count: 1, places: places) == 1)
                #expect(SteppedCommit.unitStep(current: current, count: -1, places: places) == -1)
            }
        }
    }

    @Test func zeroAndSetsAreNil() {
        for places in 2...7 {
            for current in 0..<places {
                #expect(SteppedCommit.unitStep(current: current, count: 0, places: places) == nil)
            }
        }
        for places in 3...7 {
            for current in 0..<places {
                for count in [2, -2, places - 1, 1 - places, 40, -40, Int.max, Int.min] {
                    #expect(SteppedCommit.unitStep(current: current, count: count, places: places) == nil)
                }
            }
        }
    }

    @Test func twoPlacesClampEveryCountToAStep() {
        #expect(SteppedCommit.unitStep(current: 0, count: 5, places: 2) == 1)
        #expect(SteppedCommit.unitStep(current: 1, count: -5, places: 2) == -1)
        #expect(SteppedCommit.unitStep(current: 1, count: Int.max, places: 2) == 1)
    }

    @Test func invalidInputsAreNil() {
        #expect(SteppedCommit.unitStep(current: 0, count: 1, places: 1) == nil)
        #expect(SteppedCommit.unitStep(current: 0, count: 1, places: 0) == nil)
        #expect(SteppedCommit.unitStep(current: 0, count: -1, places: -4) == nil)
        #expect(SteppedCommit.unitStep(current: -1, count: 1, places: 5) == nil)
        #expect(SteppedCommit.unitStep(current: 5, count: 1, places: 5) == nil)
        #expect(SteppedCommit.unitStep(current: Int.max, count: -1, places: 5) == nil)
    }

    @Test func equalsLocksmithsCommitMapping() {
        var checked: Int = 0
        for places in -1...12 {
            for current in -2...13 {
                for count in -14...14 {
                    let expected: Int? = locksmithDirection(current: current, count: count, places: places)
                    #expect(SteppedCommit.unitStep(current: current, count: count, places: places) == expected)
                    checked += 1
                }
            }
        }
        #expect(checked == 14 * 16 * 29)
    }
}
