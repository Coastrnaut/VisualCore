// PuzzleWatchingTests — feature R03-G03-08 T-R03G0308-005 (agent C) (research D1; contract
// specs/r03-g03-08-persistence-privacy-and-offline-pai/contracts/persistence.md §VisualCoreSimulation). The shared
// keep-and-merge and watching value of VisualCoreSimulation, driven through a private test action (`WatchAction`)
// and a private play (`WatchPlay`) so nothing here is Ripple's, Helix's or Prism's.
// - `KeptSolutions.merge(_:into:)`: a new level is inserted and the list stays sorted by level id; an old solution is
//   replaced in place only by one with fewer moves; a tie or more moves keeps the old one; the result says whether
//   the new solution was kept.
// - `PuzzleWatching`: starts at step 0 ("Step 0 of n") on its own copy of the play; `stepped(apply:)` applies exactly
//   the next action and gives "Step p of n"; nil past the end; a refusal of the closure is passed on with its own
//   typed error and nothing advances; the value it was called on and the player's play never change; `solution`,
//   `level`, `index`, `count` and `text` read through the watch; Equatable when the play is.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation

/// A test-only action: a move on a cell (costs one move), undo, redo, restart and commit, each with its tick.
private enum WatchAction: TraceableAction {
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

    func renumbered(tick: Int) -> WatchAction {
        switch self {
        case .move(let cell, _): .move(cell: cell, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// A test-only play: the cells moved on, in order, and the number of commits.
private struct WatchPlay: Sendable, Equatable {
    var cells: [Int] = []
    var commits: Int = 0
}

/// Why the test play refused an action.
private enum WatchRefusal: Error, Equatable {
    /// A move on a negative cell.
    case badCell(Int)
    /// An action the play does not take while watching.
    case unexpected
}

@Suite struct PuzzleWatchingTests {
    fileprivate typealias Solution = KeptSolution<WatchAction>
    fileprivate typealias Watching = PuzzleWatching<WatchAction, WatchPlay>

    // MARK: Helpers

    /// A solution of `level` moving on `cells` (ticks 1 … n), then one commit; it spends `cells.count` moves unless
    /// `moves` is given.
    fileprivate static func solution(_ level: String, cells: [Int], moves: Int? = nil) -> Solution {
        var actions: [WatchAction] = []
        for cell in cells {
            actions.append(.move(cell: cell, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return Solution(level: level, actions: actions, moves: moves ?? cells.count)
    }

    /// The levels of `kept`, in order.
    fileprivate static func levels(_ kept: [Solution]) -> [String] {
        var ids: [String] = []
        for solution in kept {
            ids.append(solution.level)
        }
        return ids
    }

    /// The test play's step: a move appends its cell (a negative cell is refused), a commit counts; anything else is
    /// refused.
    fileprivate static func apply(_ play: inout WatchPlay, _ action: WatchAction) throws(WatchRefusal) {
        switch action {
        case .move(let cell, _):
            guard cell >= 0 else { throw WatchRefusal.badCell(cell) }
            play.cells.append(cell)
        case .commit:
            play.commits += 1
        case .undo, .redo, .restart:
            throw WatchRefusal.unexpected
        }
    }

    /// A step that never refuses: a move appends its cell, every other action counts as a commit.
    fileprivate static func applyAlways(_ play: inout WatchPlay, _ action: WatchAction) {
        switch action {
        case .move(let cell, _): play.cells.append(cell)
        case .undo, .redo, .restart, .commit: play.commits += 1
        }
    }

    // MARK: merge

    @Test func mergeIntoEmptyKeeps() {
        var kept: [Solution] = []
        let new: Solution = Self.solution("tt-005", cells: [1, 2])
        #expect(KeptSolutions.merge(new, into: &kept))
        #expect(kept == [new])
    }

    @Test func mergeInsertsSortedByLevel() {
        var kept: [Solution] = []
        let order: [String] = ["tt-050", "tt-003", "tt-100", "tt-001", "tt-020"]
        for (offset, level) in order.enumerated() {
            #expect(KeptSolutions.merge(Self.solution(level, cells: [offset]), into: &kept))
        }
        #expect(Self.levels(kept) == ["tt-001", "tt-003", "tt-020", "tt-050", "tt-100"])
        // Each level keeps its own solution after the re-sorts.
        for (offset, level) in order.enumerated() {
            let found: Solution? = kept.first { (solution: Solution) -> Bool in solution.level == level }
            #expect(found == Self.solution(level, cells: [offset]))
        }
    }

    @Test func mergeReplacesOnlyWithFewerMoves() {
        let low: Solution = Self.solution("tt-001", cells: [9])
        let old: Solution = Self.solution("tt-002", cells: [1, 2, 3])
        let high: Solution = Self.solution("tt-003", cells: [4])
        var kept: [Solution] = [low, old, high]
        let better: Solution = Self.solution("tt-002", cells: [5, 6])
        #expect(KeptSolutions.merge(better, into: &kept))
        #expect(kept == [low, better, high])
        #expect(kept.count == 3)
    }

    @Test func mergeTieKeepsTheOld() {
        let old: Solution = Self.solution("tt-002", cells: [1, 2])
        var kept: [Solution] = [Self.solution("tt-001", cells: [0]), old]
        let before: [Solution] = kept
        let tie: Solution = Self.solution("tt-002", cells: [7, 8])
        #expect(tie != old)
        #expect(!KeptSolutions.merge(tie, into: &kept))
        #expect(kept == before)
    }

    @Test func mergeMoreMovesKeepsTheOld() {
        let old: Solution = Self.solution("tt-002", cells: [1])
        var kept: [Solution] = [old]
        #expect(!KeptSolutions.merge(Self.solution("tt-002", cells: [1, 2, 3]), into: &kept))
        #expect(kept == [old])
    }

    @Test func mergeAgreesWithKeeps() {
        let old: Solution = Self.solution("tt-010", cells: [1, 2, 3])
        for moveCount in 0...5 {
            var cells: [Int] = []
            for cell in 0..<moveCount {
                cells.append(cell)
            }
            let new: Solution = Self.solution("tt-010", cells: cells)
            var kept: [Solution] = [old]
            let merged: Bool = KeptSolutions.merge(new, into: &kept)
            #expect(merged == KeptSolutions.keeps(new, over: old))
            #expect(kept == [merged ? new : old])
        }
    }

    // MARK: PuzzleWatching

    @Test func startsAtStepZero() {
        let solution: Solution = Self.solution("tt-007", cells: [3, 1])
        let watching: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay())
        #expect(watching.solution == solution)
        #expect(watching.level == "tt-007")
        #expect(watching.index == 0)
        #expect(watching.count == 3)
        #expect(watching.text == "Step 0 of 3")
        #expect(watching.watch == SolutionWatch(solution: solution))
        #expect(watching.play == WatchPlay())
    }

    @Test func steppedAppliesOneActionAtATime() throws {
        let solution: Solution = Self.solution("tt-007", cells: [3, 1])
        let start: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay())
        var current: Watching = start
        var texts: [String] = [current.text]
        var plays: [WatchPlay] = [current.play]
        for step in 1...3 {
            let next: Watching? = try current.stepped(apply: Self.apply)
            guard let next else {
                Issue.record("step \(step) gave nil")
                return
            }
            #expect(next.index == step)
            #expect(next.count == 3)
            #expect(next.level == "tt-007")
            #expect(next.solution == solution)
            texts.append(next.text)
            plays.append(next.play)
            current = next
        }
        #expect(texts == ["Step 0 of 3", "Step 1 of 3", "Step 2 of 3", "Step 3 of 3"])
        #expect(plays[1] == WatchPlay(cells: [3], commits: 0))
        #expect(plays[2] == WatchPlay(cells: [3, 1], commits: 0))
        #expect(plays[3] == WatchPlay(cells: [3, 1], commits: 1))
        // The value the steps started from is unchanged.
        #expect(start.index == 0)
        #expect(start.play == WatchPlay())
        #expect(start.text == "Step 0 of 3")
    }

    @Test func steppedPastTheEndIsNil() throws {
        let solution: Solution = Self.solution("tt-008", cells: [])
        var current: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay())
        #expect(current.count == 1)
        let last: Watching? = try current.stepped(apply: Self.apply)
        #expect(last != nil)
        if let last {
            current = last
        }
        #expect(current.text == "Step 1 of 1")
        #expect(current.watch.next == nil)
        let past: Watching? = try current.stepped(apply: Self.apply)
        #expect(past == nil)
        // Past the end the closure is not called.
        var calls: Int = 0
        let again: Watching? = current.stepped { (play: inout WatchPlay, action: WatchAction) -> Void in
            calls += 1
            Self.applyAlways(&play, action)
        }
        #expect(again == nil)
        #expect(calls == 0)
        #expect(current.play == WatchPlay(cells: [], commits: 1))
    }

    @Test func steppedNeverChangesTheValueOrThePlayersPlay() {
        let player: WatchPlay = WatchPlay(cells: [8, 8], commits: 0)
        let solution: Solution = Self.solution("tt-009", cells: [2])
        // The watching runs on its own copy: a value type copied from the player's play.
        let start: Watching = Watching(watch: SolutionWatch(solution: solution), play: player)
        let first: Watching? = start.stepped(apply: Self.applyAlways)
        #expect(first?.play == WatchPlay(cells: [8, 8, 2], commits: 0))
        #expect(start.play == player)
        #expect(start.index == 0)
        #expect(player == WatchPlay(cells: [8, 8], commits: 0))
        // Stepping the same value twice gives the same result (it was not advanced by the first call).
        let repeated: Watching? = start.stepped(apply: Self.applyAlways)
        #expect(repeated == first)
    }

    @Test func steppedPassesOnTheTypedRefusal() {
        let solution: Solution = Self.solution("tt-011", cells: [4, -2])
        let start: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay())
        var current: Watching = start
        do {
            if let next = try current.stepped(apply: Self.apply) {
                current = next
            }
        } catch {
            Issue.record("the first move was refused: \(error)")
        }
        #expect(current.index == 1)
        var refused: WatchRefusal? = nil
        var result: Watching? = nil
        do {
            result = try current.stepped(apply: Self.apply)
        } catch {
            refused = error
            #expect(error == WatchRefusal.badCell(-2))
        }
        #expect(refused == WatchRefusal.badCell(-2))
        #expect(result == nil)
        // Nothing advanced: the value it was called on is unchanged.
        #expect(current.index == 1)
        #expect(current.text == "Step 1 of 3")
        #expect(current.play == WatchPlay(cells: [4], commits: 0))
    }

    @Test func equatableWhenThePlayIs() {
        let solution: Solution = Self.solution("tt-012", cells: [1])
        let other: Solution = Self.solution("tt-013", cells: [1])
        let base: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay())
        let same: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay())
        let otherPlay: Watching = Watching(watch: SolutionWatch(solution: solution), play: WatchPlay(cells: [5]))
        let otherSolution: Watching = Watching(watch: SolutionWatch(solution: other), play: WatchPlay())
        #expect(base == same)
        #expect(base != otherPlay)
        #expect(base != otherSolution)
        let advanced: Watching? = base.stepped(apply: Self.applyAlways)
        #expect(advanced != nil)
        if let advanced {
            #expect(advanced != base)
            // Same play, different position: the watch takes part in equality.
            var moved: Watching = base
            moved.play = advanced.play
            #expect(moved != advanced)
            moved.watch = advanced.watch
            #expect(moved == advanced)
        }
    }
}
