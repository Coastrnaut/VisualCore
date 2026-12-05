// KeptSolutionsReplayTests — feature R03-G05-08 T-R03G0508-003 (agent B) (research D1 L2; contract
// specs/r03-g05-08-persistence-privacy-and-offline-pai/contracts/persistence.md §KeptSolutions additions). The shared
// kept-solution replay lifted from Prism Symphony, Ripple Clockwork and Harmonic Archipelago, driven through a private
// test action (`ReplayStepAction`) and play (`ReplaySumPlay`: add positive steps, a commit solves at the target) so
// nothing here is a game's. Written before the code it proves.
// - `verifies(_:levelID:fresh:apply:solvedMoves:)`: true for a matching solution (and for exactly 64 actions); false
//   for another level id, 0 actions, 65 actions, an action `apply` refuses, an unsolved end, and stated moves that
//   are not the end's moves. Each false case is built so that only the rule under test refuses it.
// - `reconcile(_:levels:verifies:)`: keeps the verified solutions in level-id order, drops an unknown level (without
//   calling `verifies`) and a failing one and counts both; a level id listed twice in `levels` resolves to the first.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation

/// A test-only action: add a step (a move; refused unless 1 … 9), undo, redo, restart and commit, each at a tick.
private enum ReplayStepAction: TraceableAction {
    case step(amount: Int, tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case restart(tick: Int)
    case commit(tick: Int)

    var traceKind: TraceKind {
        switch self {
        case .step: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    func renumbered(tick: Int) -> ReplayStepAction {
        switch self {
        case .step(let amount, _): .step(amount: amount, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// A test-only play: a running sum toward `target`, the moves spent and whether a commit solved it.
private struct ReplaySumPlay: Sendable, Equatable {
    let target: Int
    var sum: Int
    var moves: Int
    var solved: Bool

    /// A fresh play toward `target` (not solved unless `solved`).
    init(target: Int, solved: Bool = false) {
        self.target = target
        self.sum = 0
        self.moves = 0
        self.solved = solved
    }
}

@Suite struct KeptSolutionsReplayTests {
    fileprivate typealias Solution = KeptSolution<ReplayStepAction>

    // MARK: Helpers

    /// Applies `action` to `play`: a step of 1 … 9 adds and spends a move, a commit solves at the target; any other
    /// action (and a step out of range) is refused and changes nothing.
    fileprivate static func apply(_ play: inout ReplaySumPlay, _ action: ReplayStepAction) -> Bool {
        switch action {
        case .step(let amount, _):
            guard amount >= 1, amount <= 9 else { return false }
            play.sum += amount
            play.moves += 1
            return true
        case .commit:
            if play.sum == play.target { play.solved = true }
            return true
        case .undo, .redo, .restart:
            return false
        }
    }

    /// The moves of a solved play, else nil.
    fileprivate static func solvedMoves(_ play: ReplaySumPlay) -> Int? {
        play.solved ? play.moves : nil
    }

    /// A solution of `level` stepping by `amounts` (ticks 1 … n), then one commit, stating `moves`.
    fileprivate static func solution(_ level: String, amounts: [Int], moves: Int) -> Solution {
        var actions: [ReplayStepAction] = []
        for amount in amounts {
            actions.append(.step(amount: amount, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return Solution(level: level, actions: actions, moves: moves)
    }

    /// `count` steps of 1.
    fileprivate static func ones(_ count: Int) -> [Int] {
        var amounts: [Int] = []
        for _ in 0..<count {
            amounts.append(1)
        }
        return amounts
    }

    /// `verifies` of `solution` against `levelID` on a fresh play toward `target` (already solved when `solved`).
    fileprivate static func verifies(_ solution: Solution, levelID: String, target: Int, solved: Bool = false)
        -> Bool {
        KeptSolutions.verifies(solution, levelID: levelID,
                               fresh: { () -> ReplaySumPlay in ReplaySumPlay(target: target, solved: solved) },
                               apply: { (play: inout ReplaySumPlay, action: ReplayStepAction) -> Bool in
                                   KeptSolutionsReplayTests.apply(&play, action)
                               },
                               solvedMoves: { (play: ReplaySumPlay) -> Int? in
                                   KeptSolutionsReplayTests.solvedMoves(play)
                               })
    }

    // MARK: verifies

    @Test func aMatchingSolutionVerifies() {
        let matching: Solution = Self.solution("rp-001", amounts: [1, 2], moves: 2)
        #expect(Self.verifies(matching, levelID: "rp-001", target: 3))
    }

    @Test func anotherLevelIDDoesNotVerify() {
        let matching: Solution = Self.solution("rp-001", amounts: [1, 2], moves: 2)
        #expect(Self.verifies(matching, levelID: "rp-002", target: 3) == false)
    }

    @Test func zeroActionsDoNotVerifyEvenOnASolvedStart() {
        let empty: Solution = Solution(level: "rp-001", actions: [], moves: 0)
        #expect(Self.verifies(empty, levelID: "rp-001", target: 0, solved: true) == false)
    }

    @Test func sixtyFourActionsVerifyAndSixtyFiveDoNot() {
        #expect(KeptSolutions.maxActions == 64)
        let longest: Solution = Self.solution("rp-001", amounts: Self.ones(63), moves: 63)
        #expect(longest.actions.count == 64)
        #expect(Self.verifies(longest, levelID: "rp-001", target: 63))
        let tooLong: Solution = Self.solution("rp-001", amounts: Self.ones(64), moves: 64)
        #expect(tooLong.actions.count == 65)
        #expect(Self.verifies(tooLong, levelID: "rp-001", target: 64) == false)
    }

    @Test func anActionApplyRefusesDoesNotVerify() {
        let refused: Solution = Self.solution("rp-001", amounts: [3, 0], moves: 1)
        #expect(Self.verifies(refused, levelID: "rp-001", target: 3) == false)
        let undone: Solution = Solution(level: "rp-001",
                                        actions: [.step(amount: 3, tick: 1), .undo(tick: 2), .commit(tick: 3)],
                                        moves: 1)
        #expect(Self.verifies(undone, levelID: "rp-001", target: 3) == false)
    }

    @Test func anUnsolvedEndDoesNotVerify() {
        let short: Solution = Self.solution("rp-001", amounts: [1], moves: 1)
        #expect(Self.verifies(short, levelID: "rp-001", target: 3) == false)
    }

    @Test func statedMovesUnequalToTheEndsDoNotVerify() {
        let more: Solution = Self.solution("rp-001", amounts: [1, 2], moves: 3)
        #expect(Self.verifies(more, levelID: "rp-001", target: 3) == false)
        let fewer: Solution = Self.solution("rp-001", amounts: [1, 2], moves: 1)
        #expect(Self.verifies(fewer, levelID: "rp-001", target: 3) == false)
    }

    // MARK: reconcile

    @Test func reconcileKeepsVerifiedInOrderAndCountsUnknownAndFailing() {
        let levels: [(id: String, level: Int)] = [(id: "rp-001", level: 3), (id: "rp-002", level: 5),
                                                  (id: "rp-003", level: 4)]
        let third: Solution = Self.solution("rp-003", amounts: [4], moves: 1)
        let unknown: Solution = Self.solution("rp-009", amounts: [3], moves: 1)
        let first: Solution = Self.solution("rp-001", amounts: [1, 2], moves: 2)
        let failing: Solution = Self.solution("rp-002", amounts: [1], moves: 1)
        var checked: [String] = []
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile(
            [third, unknown, first, failing], levels: levels,
            verifies: { (solution: Solution, target: Int) -> Bool in
                checked.append(solution.level)
                return KeptSolutionsReplayTests.verifies(solution, levelID: solution.level, target: target)
            })
        #expect(result.kept == [first, third])
        #expect(result.dropped == 2)
        #expect(checked.contains("rp-009") == false)
        #expect(checked.sorted() == ["rp-001", "rp-002", "rp-003"])
    }

    @Test func aLevelIDListedTwiceResolvesToTheFirst() {
        let levels: [(id: String, level: Int)] = [(id: "rp-001", level: 3), (id: "rp-001", level: 7)]
        let toFirst: Solution = Self.solution("rp-001", amounts: [1, 2], moves: 2)
        let toSecond: Solution = Self.solution("rp-001", amounts: [3, 4], moves: 2)
        var targets: [Int] = []
        let kept: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile(
            [toFirst], levels: levels,
            verifies: { (solution: Solution, target: Int) -> Bool in
                targets.append(target)
                return KeptSolutionsReplayTests.verifies(solution, levelID: solution.level, target: target)
            })
        #expect(kept.kept == [toFirst])
        #expect(kept.dropped == 0)
        let dropped: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile(
            [toSecond], levels: levels,
            verifies: { (solution: Solution, target: Int) -> Bool in
                targets.append(target)
                return KeptSolutionsReplayTests.verifies(solution, levelID: solution.level, target: target)
            })
        #expect(dropped.kept.isEmpty)
        #expect(dropped.dropped == 1)
        #expect(targets == [3, 3])
    }
}
