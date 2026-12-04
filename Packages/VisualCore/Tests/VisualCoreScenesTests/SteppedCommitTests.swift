// SteppedCommitTests — feature R03-G04-06 T-R03G0406-003 (FR-R03G0406-012; SC-R03G0406-006; research D1;
// contract specs/r03-g04-06-touch-and-spatial-interaction/contracts/interaction.md). The shared applied-count
// mapping: a count of ±1 is one step, any other count one set to the wrapped place; the count is clamped to
// ±(places − 1) first; count 0, fewer than two places or a current place outside the range give nil; every set index
// lies in 0 ..< places over a fixed sweep. Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SteppedCommitTests {
    @Test func oneStepIsAStep() {
        #expect(SteppedCommit.resolve(current: 2, count: 1, places: 5) == .step(1))
        #expect(SteppedCommit.resolve(current: 2, count: -1, places: 5) == .step(-1))
        #expect(SteppedCommit.resolve(current: 0, count: -1, places: 5) == .step(-1))
    }

    @Test func moreStepsAreOneWrappedSet() {
        #expect(SteppedCommit.resolve(current: 4, count: 2, places: 5) == .set(index: 1))
        #expect(SteppedCommit.resolve(current: 1, count: -3, places: 5) == .set(index: 3))
        #expect(SteppedCommit.resolve(current: 0, count: 2, places: 16) == .set(index: 2))
    }

    @Test func theCountIsClampedFirst() {
        // 9 clamps to 4: (3 + 4) mod 5 = 2; −9 clamps to −4: (3 − 4) mod 5 = 4.
        #expect(SteppedCommit.resolve(current: 3, count: 9, places: 5) == .set(index: 2))
        #expect(SteppedCommit.resolve(current: 3, count: -9, places: 5) == .set(index: 4))
        // Two places: every count clamps to ±1, a step.
        #expect(SteppedCommit.resolve(current: 0, count: 5, places: 2) == .step(1))
        #expect(SteppedCommit.resolve(current: 1, count: -5, places: 2) == .step(-1))
        #expect(SteppedCommit.resolve(current: 1, count: Int.max, places: 3) == .set(index: 0))
        #expect(SteppedCommit.resolve(current: 1, count: Int.min, places: 3) == .set(index: 2))
    }

    @Test func nothingToCommit() {
        #expect(SteppedCommit.resolve(current: 2, count: 0, places: 5) == nil)
        #expect(SteppedCommit.resolve(current: 0, count: 1, places: 1) == nil)
        #expect(SteppedCommit.resolve(current: 0, count: 1, places: 0) == nil)
        #expect(SteppedCommit.resolve(current: -1, count: 1, places: 5) == nil)
        #expect(SteppedCommit.resolve(current: 5, count: 1, places: 5) == nil)
    }

    @Test func everySetIndexIsInRange() {
        var sets: Int = 0
        for places in 2...16 {
            for current in 0..<places {
                for count in -20...20 {
                    guard let outcome = SteppedCommit.resolve(current: current, count: count, places: places) else {
                        #expect(count == 0)
                        continue
                    }
                    let limit: Int = places - 1
                    let clamped: Int = min(max(count, -limit), limit)
                    let expected: Int = ((current + clamped) % places + places) % places
                    switch outcome {
                    case .step(let k):
                        #expect(k == clamped && (k == 1 || k == -1))
                    case .set(let index):
                        sets += 1
                        #expect(index == expected && index >= 0 && index < places)
                        #expect(clamped != 1 && clamped != -1)
                    }
                }
            }
        }
        #expect(sets > 0)
    }
}
