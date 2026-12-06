// SteppedDragNudgeTests — feature R03-G06-06 T-R03G0606-037 (agent P2) (FR-R03G0606-012, FR-R03G0606-007; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). `SteppedDrag.nudge` moves a pending count
// by ±1 and clamps to ±limit, a 0 limit always giving 0, an overflowing sum saturating; it agrees with the games'
// copied formula min(max(current + delta, −limit), limit) over a fixed sweep. `SteppedDrag.place` gives (d − 1) − i
// for a digit in 1 … places and nil outside, 0 for the current place, and agrees with the games' copied rule over a
// fixed sweep. Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SteppedDragNudgeTests {
    // MARK: - Nudge

    @Test func nudgeMovesByOneAndClamps() {
        #expect(SteppedDrag.nudge(0, by: 1, limit: 3) == 1)
        #expect(SteppedDrag.nudge(0, by: -1, limit: 3) == -1)
        #expect(SteppedDrag.nudge(3, by: 1, limit: 3) == 3)
        #expect(SteppedDrag.nudge(-3, by: -1, limit: 3) == -3)
        #expect(SteppedDrag.nudge(2, by: -1, limit: 3) == 1)
        #expect(SteppedDrag.nudge(9, by: 1, limit: 3) == 3)
    }

    @Test func nudgeWithZeroLimitIsZero() {
        #expect(SteppedDrag.nudge(0, by: 1, limit: 0) == 0)
        #expect(SteppedDrag.nudge(0, by: -1, limit: 0) == 0)
        #expect(SteppedDrag.nudge(5, by: 1, limit: 0) == 0)
    }

    @Test func nudgeSaturatesInsteadOfTrapping() {
        #expect(SteppedDrag.nudge(Int.max, by: 1, limit: 4) == 4)
        #expect(SteppedDrag.nudge(Int.min, by: -1, limit: 4) == -4)
    }

    @Test func nudgeMatchesTheGamesFormula() {
        for limit in 0...6 {
            for current in -8...8 {
                for delta in [-1, 1] {
                    let copied: Int = min(max(current + delta, -limit), limit)
                    #expect(SteppedDrag.nudge(current, by: delta, limit: limit) == copied,
                            "limit \(limit) current \(current) delta \(delta)")
                }
            }
        }
    }

    // MARK: - Place

    @Test func placeGivesTheOffsetToTheDigitsPlace() {
        #expect(SteppedDrag.place(digit: 1, current: 0, places: 5) == 0)
        #expect(SteppedDrag.place(digit: 3, current: 0, places: 5) == 2)
        #expect(SteppedDrag.place(digit: 1, current: 4, places: 5) == -4)
        #expect(SteppedDrag.place(digit: 5, current: 4, places: 5) == 0)
    }

    @Test func placeRefusesDigitsOutsideThePlaces() {
        #expect(SteppedDrag.place(digit: 0, current: 0, places: 5) == nil)
        #expect(SteppedDrag.place(digit: 6, current: 0, places: 5) == nil)
        #expect(SteppedDrag.place(digit: -1, current: 0, places: 5) == nil)
        #expect(SteppedDrag.place(digit: 1, current: 0, places: 0) == nil)
    }

    @Test func placeMatchesTheGamesRule() {
        for places in 0...9 {
            for current in 0..<max(places, 1) {
                for digit in -1...10 {
                    let copied: Int? = digit >= 1 && digit <= places ? (digit - 1) - current : nil
                    #expect(SteppedDrag.place(digit: digit, current: current, places: places) == copied,
                            "places \(places) current \(current) digit \(digit)")
                }
            }
        }
    }
}
