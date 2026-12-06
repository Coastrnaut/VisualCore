// SteppedCommitWrapTests — feature R03-G06-06 T-R03G0606-003 (agent A) (research D8 lift L2; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). `SteppedCommit.wrap(_:places:)` equals
// ((v mod n) + n) mod n for v −25 … 25 and n 1 … 12, gives 0 for n below 1 and stays in range at the Int extremes.
// Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SteppedCommitWrapTests {
    @Test func wrapEqualsTheFormula() {
        for places in 1...12 {
            for value in -25...25 {
                let expected: Int = ((value % places) + places) % places
                #expect(SteppedCommit.wrap(value, places: places) == expected)
            }
        }
    }

    @Test func wrapIsZeroBelowOnePlace() {
        let placesList: [Int] = [0, -1, -12, Int.min]
        for places in placesList {
            for value in -3...3 {
                #expect(SteppedCommit.wrap(value, places: places) == 0)
            }
        }
    }

    @Test func wrapStaysInRangeAtTheExtremes() {
        #expect(SteppedCommit.wrap(Int.max, places: 7) == Int.max % 7)
        #expect(SteppedCommit.wrap(Int.min, places: 7) == (Int.min % 7) + 7)
        #expect(SteppedCommit.wrap(-1, places: Int.max) == Int.max - 1)
        #expect(SteppedCommit.wrap(Int.min, places: Int.max) == Int.max - 1)
    }
}
