// PuzzleMoveResultTests — feature R03-G08-08 T-R03G0808-003 (L1). The shared initializer
// `PuzzleMoveResult.init(_:_:reason:solved:)` that maps a play's typed result to what a session reports.
// - A failure gives `.rejected(reason(failure))` and never calls `solved`.
// - A success of a move, undo, redo or restart gives `.moved` and calls neither closure.
// - A success of a commit gives `.committed(solved:)` with the value of `solved(state)`, and never calls `reason`.
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreSimulation

/// A minimal traceable action with one case per trace kind.
private enum ProbeAction: TraceableAction {
    case move(tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case restart(tick: Int)
    case commit(tick: Int)

    var traceKind: TraceKind {
        switch self {
        case .move: return .move
        case .undo: return .undo
        case .redo: return .redo
        case .restart: return .restart
        case .commit: return .commit
        }
    }

    func renumbered(tick: Int) -> ProbeAction {
        switch self {
        case .move: return .move(tick: tick)
        case .undo: return .undo(tick: tick)
        case .redo: return .redo(tick: tick)
        case .restart: return .restart(tick: tick)
        case .commit: return .commit(tick: tick)
        }
    }
}

/// A play refusal carrying its reason.
private struct ProbeError: Error {
    let reason: String
}

@Suite struct PuzzleMoveResultTests {
    private static let nonCommits: [ProbeAction] = [.move(tick: 1), .undo(tick: 2), .redo(tick: 3), .restart(tick: 4)]
    private static let all: [ProbeAction] = nonCommits + [.commit(tick: 5)]

    @Test func aFailureIsRejectedWithItsReasonAndSolvedIsNotCalled() {
        for action in Self.all {
            var reasonCalls: Int = 0
            var solvedCalls: Int = 0
            let result: Result<Int, ProbeError> = .failure(ProbeError(reason: "staleTick"))
            let moved = PuzzleMoveResult(action, result,
                                         reason: { (error: ProbeError) -> String in
                                             reasonCalls += 1
                                             return error.reason
                                         },
                                         solved: { (_: Int) -> Bool in
                                             solvedCalls += 1
                                             return true
                                         })
            #expect(moved == .rejected("staleTick"))
            #expect(reasonCalls == 1)
            #expect(solvedCalls == 0)
        }
    }

    @Test func aSuccessfulNonCommitIsMovedAndCallsNeitherClosure() {
        for action in Self.nonCommits {
            var reasonCalls: Int = 0
            var solvedCalls: Int = 0
            let result: Result<Int, ProbeError> = .success(7)
            let moved = PuzzleMoveResult(action, result,
                                         reason: { (error: ProbeError) -> String in
                                             reasonCalls += 1
                                             return error.reason
                                         },
                                         solved: { (_: Int) -> Bool in
                                             solvedCalls += 1
                                             return true
                                         })
            #expect(moved == .moved)
            #expect(reasonCalls == 0)
            #expect(solvedCalls == 0)
        }
    }

    @Test func aSuccessfulCommitReportsWhetherTheStateIsSolved() {
        let states: [Int] = [10, 11]
        for state in states {
            var reasonCalls: Int = 0
            var solvedCalls: Int = 0
            let result: Result<Int, ProbeError> = .success(state)
            let moved = PuzzleMoveResult(ProbeAction.commit(tick: 5), result,
                                         reason: { (error: ProbeError) -> String in
                                             reasonCalls += 1
                                             return error.reason
                                         },
                                         solved: { (value: Int) -> Bool in
                                             solvedCalls += 1
                                             return value == 10
                                         })
            #expect(moved == .committed(solved: state == 10))
            #expect(reasonCalls == 0)
            #expect(solvedCalls == 1)
        }
    }
}
