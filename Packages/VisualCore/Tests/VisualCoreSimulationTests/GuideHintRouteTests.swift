// GuideHintRouteTests — feature R03-G06-07 T-R03G0607-003 (agent A) (research D2; contracts/guide.md §L1; plan §Hint
// route). The shared hint dispatch, driven with an integer witness (its own cost) and a test failure, counting the
// solver calls:
// - ladder levels 0 and −1 give `.none` without calling `solve`;
// - an ended play gives `.solvedAlready` or `.failed(f)` without calling `solve`;
// - a throwing `solve` gives `.undecided`; `undecided`, `unsolvable` and `trivial` give `.undecided`, `.unsolvable`
//   and `.ready`;
// - `solved(w)` gives `.notEnoughMoves` when `cost(w) > movesLeft` and a witness when equal;
// - the witness level is 1, 2, 3, 3 for ladder levels 1, 2, 3, 7; `solve` is called exactly once otherwise.
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreSimulation

/// The failure of the test plays.
private enum RouteTestFailure: Sendable, Equatable {
    /// The test play ran out of moves.
    case outOfMoves
}

/// The error of a refusing test solver.
private struct RouteTestRefusal: Error {}

/// The route under test: an integer witness whose cost is its value.
private typealias TestRoute = GuideHintRoute<Int, RouteTestFailure>

@Suite struct GuideHintRouteTests {

    /// The route of one request with `outcome` as the solver's answer (nil: the solver throws), and the number of
    /// solver calls. The cost of a witness is the witness itself.
    private static func route(ladderLevel: Int, ended: GuidePlayEnd<RouteTestFailure>? = nil, movesLeft: Int = 5,
                              outcome: GuideSolveOutcome<Int>?) -> (route: TestRoute, calls: Int) {
        var calls: Int = 0
        let result: TestRoute = TestRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: movesLeft,
            cost: { (witness: Int) -> Int in witness },
            solve: { () throws -> GuideSolveOutcome<Int> in
                calls += 1
                guard let outcome else { throw RouteTestRefusal() }
                return outcome
            })
        return (result, calls)
    }

    /// Levels below 1 give no hint and never run the solver, even for an ended play.
    @Test func belowLevelOneGivesNoneWithoutSolving() {
        for level in [0, -1] {
            let open: (route: TestRoute, calls: Int) = Self.route(ladderLevel: level, outcome: .solved(1))
            #expect(open.route == TestRoute.none)
            #expect(open.calls == 0)
            let ended: (route: TestRoute, calls: Int) = Self.route(ladderLevel: level, ended: .solved,
                                                                   outcome: .solved(1))
            #expect(ended.route == TestRoute.none)
            #expect(ended.calls == 0)
        }
    }

    /// An ended play names its end without running the solver.
    @Test func endedPlayNamesItsEndWithoutSolving() {
        let solved: (route: TestRoute, calls: Int) = Self.route(ladderLevel: 2, ended: .solved, outcome: .solved(1))
        #expect(solved.route == .solvedAlready)
        #expect(solved.calls == 0)
        let failed: (route: TestRoute, calls: Int) = Self.route(ladderLevel: 2, ended: .failed(.outOfMoves),
                                                                outcome: .solved(1))
        #expect(failed.route == .failed(.outOfMoves))
        #expect(failed.calls == 0)
    }

    /// A refusing solver claims no answer; each payload-free outcome maps to its route; the solver runs once.
    @Test func outcomesMapToTheirRoutes() {
        let thrown: (route: TestRoute, calls: Int) = Self.route(ladderLevel: 1, outcome: nil)
        #expect(thrown.route == .undecided)
        #expect(thrown.calls == 1)
        let outcomes: [GuideSolveOutcome<Int>] = [.undecided, .unsolvable, .trivial]
        let expected: [TestRoute] = [.undecided, .unsolvable, .ready]
        for index in 0..<outcomes.count {
            let result: (route: TestRoute, calls: Int) = Self.route(ladderLevel: 1, outcome: outcomes[index])
            #expect(result.route == expected[index])
            #expect(result.calls == 1)
        }
    }

    /// A witness that costs more than the moves left is refused; one that costs exactly the moves left is shown.
    @Test func witnessCostAgainstMovesLeft() {
        let over: (route: TestRoute, calls: Int) = Self.route(ladderLevel: 2, movesLeft: 3, outcome: .solved(4))
        #expect(over.route == .notEnoughMoves)
        #expect(over.calls == 1)
        let equal: (route: TestRoute, calls: Int) = Self.route(ladderLevel: 2, movesLeft: 3, outcome: .solved(3))
        #expect(equal.route == .witness(3, level: 2))
        #expect(equal.calls == 1)
    }

    /// The witness level is the ladder level capped at `HintLadder.maximumLevel`.
    @Test func witnessLevelIsCapped() {
        let ladderLevels: [Int] = [1, 2, 3, 7]
        let witnessLevels: [Int] = [1, 2, 3, 3]
        #expect(HintLadder.maximumLevel == 3)
        for index in 0..<ladderLevels.count {
            let result: (route: TestRoute, calls: Int) = Self.route(ladderLevel: ladderLevels[index],
                                                                    outcome: .solved(2))
            #expect(result.route == .witness(2, level: witnessLevels[index]))
            #expect(result.calls == 1)
        }
    }
}
