// ActionTraceUntracedCommitTests — feature R03-G08-08 L2 (Phase Prism's commit records nothing in its play's
// history). A test action that declares `commitEntersHistory` false: its commits are not pushed and do not clear the
// redo list, so a turn, a failed commit and an undo leave no move (the play undid the turn), and a turn, an undo, a
// failed commit and a redo bring the turn back. The default is true (`KeptSolutionsTests` keeps its behaviour).
import Foundation
import Testing
import VisualCoreSimulation

/// A test-only action whose commit enters no history.
private enum UntracedCommitAction: TraceableAction {
    case move(cell: Int, tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case commit(tick: Int)

    static var commitEntersHistory: Bool { false }

    var traceKind: TraceKind {
        switch self {
        case .move: .move
        case .undo: .undo
        case .redo: .redo
        case .commit: .commit
        }
    }

    func renumbered(tick: Int) -> UntracedCommitAction {
        switch self {
        case .move(let cell, _): .move(cell: cell, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// A test-only action that keeps the default.
private enum DefaultCommitAction: TraceableAction {
    case commit(tick: Int)
    var traceKind: TraceKind { .commit }
    func renumbered(tick: Int) -> DefaultCommitAction { .commit(tick: tick) }
}

@Suite struct ActionTraceUntracedCommitTests {
    private typealias Action = UntracedCommitAction

    private static func trace(_ actions: [Action]) -> ActionTrace<Action> {
        var trace: ActionTrace<Action> = ActionTrace<Action>()
        for action in actions {
            trace.record(action)
        }
        return trace
    }

    @Test("the default is that a commit enters the play's history")
    func theDefaultIsTrue() {
        #expect(DefaultCommitAction.commitEntersHistory)
        #expect(!UntracedCommitAction.commitEntersHistory)
    }

    @Test("a failed commit then an undo undoes the move before it")
    func aFailedCommitThenUndoUndoesTheMove() {
        let trace = Self.trace([.move(cell: 1, tick: 1), .move(cell: 2, tick: 2), .commit(tick: 3), .undo(tick: 4)])
        let expected = KeptSolution<Action>(level: "l", actions: [.move(cell: 1, tick: 1), .commit(tick: 2)], moves: 1)
        #expect(trace.solution(level: "l", movesSpent: 1) == expected)
        #expect(trace.solution(level: "l", movesSpent: 2) == nil)
    }

    @Test("a failed commit keeps the redo list")
    func aFailedCommitKeepsTheRedoList() {
        let trace = Self.trace([.move(cell: 1, tick: 1), .undo(tick: 2), .commit(tick: 3), .redo(tick: 4)])
        let expected = KeptSolution<Action>(level: "l", actions: [.move(cell: 1, tick: 1), .commit(tick: 2)], moves: 1)
        #expect(trace.solution(level: "l", movesSpent: 1) == expected)
    }
}
