// KeptSolutionsTests — feature R03-G02-08 T-R03G0208-003 (agent B) (FR-R03G0208-005, 006; clarification 4; research
// D2; contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/persistence.md §KeptSolutions). The
// shared kept-solution rules of VisualCoreSimulation, driven through a private test action type (`TestAction`) so
// nothing here is Helix's or Ripple's. Written before the code it proves.
// - `ActionTrace` mirrors the play's stacks: moves, restarts and commits push and clear the redo list; undo and redo
//   move one entry; an undo or redo with nothing to move changes nothing. The solution is the effective moves since
//   the last restart, in order, renumbered 1 … n, then exactly one commit (tick n + 1); nil when the moves do not
//   number the moves spent (a restored play).
// - `KeptSolutions.keeps`: no old → true, fewer → true, a tie → false, more → false.
// - `KeptSolutions.reconcile`: one per level (the first that passes), sorted by level id, more than `maxActions` (64)
//   dropped while exactly 64 is kept, failing ones dropped, the dropped count.
// - `SolutionWatch`: "Step 0 of 3" … "Step 3 of 3", `next` nil at the end, `advanced()` nil past the end.
// - `KeptSolution` Codable keys are exactly `actions`, `level`, `moves`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation

/// A test-only action: a move on a cell (costs one move), undo, redo, restart and commit, each with its tick.
private enum TestAction: TraceableAction {
    case move(cell: Int, tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case restart(tick: Int)
    case commit(tick: Int)

    var traceKind: TraceKind {
        switch self {
        case .move: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    func renumbered(tick: Int) -> TestAction {
        switch self {
        case .move(let cell, _): .move(cell: cell, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

@Suite struct KeptSolutionsTests {
    fileprivate typealias Solution = KeptSolution<TestAction>
    fileprivate typealias Trace = ActionTrace<TestAction>
    fileprivate typealias Watch = SolutionWatch<TestAction>

    // MARK: Helpers

    /// A trace fed `actions` in order.
    fileprivate static func trace(_ actions: [TestAction]) -> Trace {
        var trace: Trace = Trace()
        for action in actions {
            trace.record(action)
        }
        return trace
    }

    /// The expected actions: moves on `cells` with ticks 1 … n, then one commit at n + 1.
    fileprivate static func expected(cells: [Int]) -> [TestAction] {
        var actions: [TestAction] = []
        for cell in cells {
            actions.append(.move(cell: cell, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return actions
    }

    /// A solution of `level` with `moveCount` moves and one commit (moveCount + 1 actions).
    fileprivate static func solution(_ level: String, moves moveCount: Int) -> Solution {
        var cells: [Int] = []
        for cell in 0..<moveCount {
            cells.append(cell)
        }
        return Solution(level: level, actions: expected(cells: cells), moves: moveCount)
    }

    /// The number of commits in `actions`.
    fileprivate static func commits(_ actions: [TestAction]) -> Int {
        var count: Int = 0
        for action in actions where action.traceKind == .commit {
            count += 1
        }
        return count
    }

    // MARK: Trace

    @Test func plainMovesThenCommitGiveTicksOneToN() throws {
        let trace: Trace = Self.trace([.move(cell: 7, tick: 40), .move(cell: 8, tick: 41), .move(cell: 9, tick: 45),
                                       .commit(tick: 46)])
        let solved: Solution = try #require(trace.solution(level: "tt-001", movesSpent: 3))
        #expect(solved.level == "tt-001")
        #expect(solved.moves == 3)
        #expect(solved.actions == Self.expected(cells: [7, 8, 9]))
        #expect(Self.commits(solved.actions) == 1)
        #expect(solved.actions.last?.traceKind == .commit)
        for (index, action) in solved.actions.enumerated() {
            #expect(action == action.renumbered(tick: index + 1))
        }
    }

    @Test func solutionWithoutRecordedCommitStillEndsWithOneCommit() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 5), .move(cell: 2, tick: 6)])
        let solved: Solution = try #require(trace.solution(level: "tt-002", movesSpent: 2))
        #expect(solved.actions == Self.expected(cells: [1, 2]))
        #expect(Self.commits(solved.actions) == 1)
    }

    @Test func undoneMoveIsDropped() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .undo(tick: 3),
                                       .move(cell: 3, tick: 4)])
        let solved: Solution = try #require(trace.solution(level: "tt-003", movesSpent: 2))
        #expect(solved.actions == Self.expected(cells: [1, 3]))
    }

    @Test func redoneMoveIsKept() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .undo(tick: 3),
                                       .undo(tick: 4), .redo(tick: 5)])
        let solved: Solution = try #require(trace.solution(level: "tt-004", movesSpent: 1))
        #expect(solved.actions == Self.expected(cells: [1]))
        let both: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .undo(tick: 3),
                                      .undo(tick: 4), .redo(tick: 5), .redo(tick: 6)])
        let solvedBoth: Solution = try #require(both.solution(level: "tt-004", movesSpent: 2))
        #expect(solvedBoth.actions == Self.expected(cells: [1, 2]))
    }

    @Test func newMoveClearsRedoList() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .undo(tick: 2), .move(cell: 2, tick: 3),
                                       .redo(tick: 4)])
        let solved: Solution = try #require(trace.solution(level: "tt-005", movesSpent: 1))
        #expect(solved.actions == Self.expected(cells: [2]))
    }

    @Test func restartKeepsOnlyLaterMoves() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .restart(tick: 3),
                                       .move(cell: 3, tick: 4)])
        let solved: Solution = try #require(trace.solution(level: "tt-006", movesSpent: 1))
        #expect(solved.actions == Self.expected(cells: [3]))
        #expect(trace.solution(level: "tt-006", movesSpent: 3) == nil)
    }

    @Test func undoOfRestartPopsTheRestart() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .restart(tick: 2), .undo(tick: 3)])
        let solved: Solution = try #require(trace.solution(level: "tt-007", movesSpent: 1))
        #expect(solved.actions == Self.expected(cells: [1]))
    }

    @Test func restartClearsRedoList() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .undo(tick: 3),
                                       .restart(tick: 4), .redo(tick: 5), .move(cell: 4, tick: 6)])
        let solved: Solution = try #require(trace.solution(level: "tt-008", movesSpent: 1))
        #expect(solved.actions == Self.expected(cells: [4]))
    }

    @Test func blockedCommitIsLeftOutAndUndoPopsIt() throws {
        let trace: Trace = Self.trace([.move(cell: 1, tick: 1), .commit(tick: 2), .move(cell: 2, tick: 3),
                                       .commit(tick: 4)])
        let solved: Solution = try #require(trace.solution(level: "tt-009", movesSpent: 2))
        #expect(solved.actions == Self.expected(cells: [1, 2]))
        #expect(Self.commits(solved.actions) == 1)
        let undone: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .commit(tick: 3),
                                        .undo(tick: 4)])
        let solvedUndone: Solution = try #require(undone.solution(level: "tt-009", movesSpent: 2))
        #expect(solvedUndone.actions == Self.expected(cells: [1, 2]))
    }

    @Test func undoAndRedoOnEmptyTraceChangeNothing() throws {
        let trace: Trace = Self.trace([.undo(tick: 1), .redo(tick: 2), .move(cell: 5, tick: 3)])
        let solved: Solution = try #require(trace.solution(level: "tt-010", movesSpent: 1))
        #expect(solved.actions == Self.expected(cells: [5]))
        #expect(Self.trace([.undo(tick: 1), .redo(tick: 2)]) == Trace())
    }

    @Test func nilWhenMovesDoNotNumberMovesSpent() {
        // A play restored from a save: the trace starts empty but the play has already spent moves.
        let restored: Trace = Trace()
        #expect(restored.solution(level: "tt-011", movesSpent: 2) == nil)
        let partial: Trace = Self.trace([.move(cell: 1, tick: 9), .commit(tick: 10)])
        #expect(partial.solution(level: "tt-011", movesSpent: 3) == nil)
        #expect(partial.solution(level: "tt-011", movesSpent: 0) == nil)
        let undone: Trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .undo(tick: 3)])
        #expect(undone.solution(level: "tt-011", movesSpent: 2) == nil)
        #expect(undone.solution(level: "tt-011", movesSpent: 1) != nil)
    }

    // MARK: Keep rule

    @Test func keepsRule() {
        let four: Solution = Self.solution("tt-001", moves: 4)
        let five: Solution = Self.solution("tt-001", moves: 5)
        let six: Solution = Self.solution("tt-001", moves: 6)
        let otherFour: Solution = Solution(level: "tt-001", actions: Self.expected(cells: [9, 8, 7, 6]), moves: 4)
        #expect(KeptSolutions.keeps(six, over: nil))
        #expect(KeptSolutions.keeps(four, over: six))
        #expect(!KeptSolutions.keeps(otherFour, over: four))
        #expect(!KeptSolutions.keeps(five, over: four))
    }

    // MARK: Reconcile

    @Test func maxActionsIsSixtyFour() {
        #expect(KeptSolutions.maxActions == 64)
    }

    @Test func reconcileKeepsFirstPerLevelSortedAndCountsDropped() {
        let firstB: Solution = Self.solution("tt-002", moves: 4)
        let secondB: Solution = Self.solution("tt-002", moves: 2)
        let a: Solution = Self.solution("tt-001", moves: 3)
        let c: Solution = Self.solution("tt-003", moves: 1)
        let input: [Solution] = [firstB, c, a, secondB]
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile(input) { (_: Solution) -> Bool in
            true
        }
        #expect(result.kept == [a, firstB, c])
        #expect(result.dropped == 1)
    }

    @Test func reconcileDropsOverMaxActionsAndKeepsExactlyMax() {
        let exact: Solution = Self.solution("tt-004", moves: 63)
        let over: Solution = Self.solution("tt-005", moves: 64)
        #expect(exact.actions.count == 64)
        #expect(over.actions.count == 65)
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile([over, exact]) { (_: Solution) -> Bool in
            true
        }
        #expect(result.kept == [exact])
        #expect(result.dropped == 1)
    }

    @Test func reconcileDropsFailingVerifies() {
        let good: Solution = Self.solution("tt-001", moves: 2)
        let bad: Solution = Self.solution("tt-002", moves: 2)
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile([bad, good]) { (s: Solution) -> Bool in
            s.level != "tt-002"
        }
        #expect(result.kept == [good])
        #expect(result.dropped == 1)
    }

    @Test func reconcileKeepsLaterOfLevelWhenFirstFails() {
        // The first solution of a level that fails is dropped; a later one of the same level may still be kept.
        let failing: Solution = Self.solution("tt-001", moves: 5)
        let passing: Solution = Self.solution("tt-001", moves: 3)
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile([failing, passing]) {
            (s: Solution) -> Bool in s.moves == 3
        }
        #expect(result.kept == [passing])
        #expect(result.dropped == 1)
    }

    @Test func reconcileOfEmptyListIsEmpty() {
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile([]) { (_: Solution) -> Bool in true }
        #expect(result.kept.isEmpty)
        #expect(result.dropped == 0)
    }

    @Test func reconcileCountsEveryKindOfDrop() {
        let kept: Solution = Self.solution("tt-003", moves: 2)
        let duplicate: Solution = Self.solution("tt-003", moves: 1)
        let tooLong: Solution = Self.solution("tt-004", moves: 70)
        let failing: Solution = Self.solution("tt-005", moves: 2)
        let input: [Solution] = [kept, duplicate, tooLong, failing]
        let result: (kept: [Solution], dropped: Int) = KeptSolutions.reconcile(input) { (s: Solution) -> Bool in
            s.level != "tt-005"
        }
        #expect(result.kept == [kept])
        #expect(result.dropped == 3)
    }

    // MARK: Watching

    @Test func watchStepsThroughToTheEnd() throws {
        let solved: Solution = Self.solution("tt-001", moves: 2)
        var watch: Watch = Watch(solution: solved)
        #expect(watch.solution == solved)
        #expect(watch.index == 0)
        #expect(watch.count == 3)
        #expect(watch.text == "Step 0 of 3")
        for step in 1...3 {
            #expect(watch.next == solved.actions[step - 1])
            watch = try #require(watch.advanced())
            #expect(watch.index == step)
            #expect(watch.text == "Step \(step) of 3")
        }
        #expect(watch.next == nil)
        #expect(watch.advanced() == nil)
    }

    @Test func watchTextFormat() {
        #expect(Watch.text(step: 0, count: 3) == "Step 0 of 3")
        #expect(Watch.text(step: 12, count: 33) == "Step 12 of 33")
    }

    // MARK: Codable

    @Test func keptSolutionCodableKeys() throws {
        let solved: Solution = Self.solution("tt-001", moves: 2)
        let data: Data = try JSONEncoder().encode(solved)
        let object: [String: Any] = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["actions", "level", "moves"])
        #expect(object["level"] as? String == "tt-001")
        #expect((object["moves"] as? NSNumber)?.intValue == 2)
        #expect((object["actions"] as? [Any])?.count == 3)
        let decoded: Solution = try JSONDecoder().decode(Solution.self, from: data)
        #expect(decoded == solved)
    }
}
