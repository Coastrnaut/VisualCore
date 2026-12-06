// PuzzleContrastTests — feature R03-G07-02 T-R03G0702-003 (research D11; contracts/bessel-fountain-solver.md). The
// shared contrast search over toy `PuzzleRules`: the first accepted failing move with its reason, refused moves
// skipped wherever listed, and nil when every accepted move still solves or no move is listed.
import Testing
@testable import VisualCoreSimulation

/// Toy rules: a counter in 0 … `top` whose listed moves are `steps` (by default +1, −1, +2, in that order) in every
/// state; `apply` refuses a step leaving 0 … `top` and any step not in `steps`; solved at `goal`.
private struct ContrastCounterRules: PuzzleRules {
    let top: Int
    let goal: Int
    var steps: [Int] = [1, -1, 2]

    var rulesID: String { "contrast-counter" }

    func moves(in state: Int) -> [Int] { steps }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard steps.contains(move) else { return nil }
        let next: Int = state + move
        return next >= 0 && next <= top ? next : nil
    }

    func isSolved(_ state: Int) -> Bool { state == goal }
}

@Suite struct PuzzleContrastTests {
    @Test func firstAcceptedFailingMoveIsReturnedWithItsReason() {
        // From 5: +1 gives 6 (still within ≤ 6, no reason), −1 gives 4 (no reason), +2 gives 7 ("high 7").
        let rules: ContrastCounterRules = ContrastCounterRules(top: 9, goal: 5)
        let found: (move: Int, reason: String)? = PuzzleContrast.first(rules, from: 5) { (state: Int) -> String? in
            state <= 6 ? nil : "high \(state)"
        }
        #expect(found?.move == 2)
        #expect(found?.reason == "high 7")
    }

    @Test func earliestOfSeveralFailingMovesWins() {
        // From 5 every result fails; +1 is listed first and gives 6.
        let rules: ContrastCounterRules = ContrastCounterRules(top: 9, goal: 5)
        let found: (move: Int, reason: String)? = PuzzleContrast.first(rules, from: 5) { (state: Int) -> String? in
            rules.isSolved(state) ? nil : "at \(state)"
        }
        #expect(found?.move == 1)
        #expect(found?.reason == "at 6")
    }

    @Test func refusedMoveListedFirstIsSkipped() {
        // At the top (9), +1 is listed first but refused; −1 gives 8, which is not the goal 9.
        let rules: ContrastCounterRules = ContrastCounterRules(top: 9, goal: 9)
        #expect(rules.moves(in: 9).first == 1)
        #expect(rules.apply(1, to: 9) == nil)
        var judged: Int = 0
        let found: (move: Int, reason: String)? = PuzzleContrast.first(rules, from: 9) { (state: Int) -> String? in
            judged += 1
            return rules.isSolved(state) ? nil : "low \(state)"
        }
        #expect(found?.move == -1)
        #expect(found?.reason == "low 8")
        #expect(judged == 1)
    }

    @Test func nilWhenEveryAcceptedMoveStillSolves() {
        // From 8 with top 9: +1 gives 9 and −1 gives 7, both inside 7 … 9 (no reason); +2 would give 10 and is
        // refused at the top, so it is never judged.
        let rules: ContrastCounterRules = ContrastCounterRules(top: 9, goal: 8)
        #expect(rules.apply(2, to: 8) == nil)
        var judged: [Int] = []
        let found: (move: Int, reason: String)? = PuzzleContrast.first(rules, from: 8) { (state: Int) -> String? in
            judged.append(state)
            return state >= 7 ? nil : "low \(state)"
        }
        #expect(found == nil)
        #expect(judged == [9, 7])
    }

    @Test func nilWhenEveryMoveIsRefused() {
        // The range 0 … 0 refuses +1, −1 and +2 from 0, so even an always-failing judgement finds nothing.
        let rules: ContrastCounterRules = ContrastCounterRules(top: 0, goal: 0)
        let found: (move: Int, reason: String)? = PuzzleContrast.first(rules, from: 0) { (state: Int) -> String? in
            "at \(state)"
        }
        #expect(found == nil)
    }

    @Test func nilWhenNoMoveIsListed() {
        let rules: ContrastCounterRules = ContrastCounterRules(top: 9, goal: 5, steps: [])
        #expect(rules.moves(in: 5).isEmpty)
        let found: (move: Int, reason: String)? = PuzzleContrast.first(rules, from: 5) { (state: Int) -> String? in
            "at \(state)"
        }
        #expect(found == nil)
    }
}
