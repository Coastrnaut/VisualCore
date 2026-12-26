// TimeLockLabyrinthPuzzle — feature R03-G20-01 T-R03G2001-011 (agent B) (FR-R03G2001-010; User Story 5;
// SC-R03G2001-006; research S5; contracts/time-lock-labyrinth-core.md). Time-Lock Labyrinth expressed as a puzzle
// contract (`PuzzleRules`) so R03-G20-02 and R03-G20-03 can certify levels with `PuzzleValidator`: a state is the gate
// patterns (`LabyrinthPatterns`, locked gates' patterns included), a move is a `LabyrinthToggle` (one free gate's slot
// of the loop opened or closed), the moves of a state are `TimeLockLabyrinthRun.moves` (every free gate in index order,
// each slot 0 ..< loop in order), `apply` forwards to `TimeLockLabyrinthRun.applied`, the one transition rule the play
// also uses, so it returns nil exactly where a play toggle is refused for its gate or its slot (no such gate, a locked
// gate, a slot outside the loop), and a state is solved exactly when `TimeLockLabyrinthRun.physicalJudge` says
// `escaped` (the physical run; `certifiedImpossible` is a claim the search must confirm, not a rule). The rules carry
// no budget, ticks, outcome, undo or redo: those belong to the play, and a move here is exactly a play toggle.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Time-Lock Labyrinth level as a puzzle contract.
public struct TimeLockLabyrinthPuzzle: PuzzleRules {
    /// The open slots of every gate, one list of `loop` values 0 or 1 per gate.
    public typealias State = LabyrinthPatterns

    /// One free gate's slot opened or closed.
    public typealias Move = LabyrinthToggle

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g20-time-lock-labyrinth"

    /// The level whose grid, route, gates, loop, locks, sentinels, hold and horizon decide the results.
    public let level: TimeLockLabyrinthLevel

    /// The rules of `level`. Cost O(1).
    public init(level: TimeLockLabyrinthLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start patterns (the play's start). Exact; cost O(gates · loop).
    public var start: LabyrinthPatterns { level.startPatterns }

    /// The moves allowed in `state` (``TimeLockLabyrinthRun/moves(_:_:)``): per free gate in index order, each slot
    /// 0 ..< loop in order; at most 6 · 8 = 48 moves, the same list in every state. Deterministic; cost
    /// O(gates · loop).
    public func moves(in state: LabyrinthPatterns) -> [LabyrinthToggle] {
        TimeLockLabyrinthRun.moves(level, state)
    }

    /// The patterns after `move` (``TimeLockLabyrinthRun/applied(_:_:_:)``: the gate's slot switched between open and
    /// closed), or nil exactly where `move` is not among ``moves(in:)``: a gate index of no gate 0 … g − 1, a locked
    /// gate or a slot outside 0 … loop − 1. Exact; cost O(gates · loop).
    public func apply(_ move: LabyrinthToggle, to state: LabyrinthPatterns) -> LabyrinthPatterns? {
        TimeLockLabyrinthRun.applied(level, state, move)
    }

    /// Whether `state` lets the traveler escape: ``TimeLockLabyrinthRun/physicalJudge(_:_:)`` is `escaped` (the
    /// traveler reaches the exit and finishes the hold before any contact). Deterministic; cost one run (at most 120
    /// traveler moves, 360 sentinel steps and 726 pair tests).
    public func isSolved(_ state: LabyrinthPatterns) -> Bool {
        if case .escaped = TimeLockLabyrinthRun.physicalJudge(level, state) { return true }
        return false
    }
}

// R03-G20-02 T-R03G2002-008 (FR-R03G2002-007; clarify Q8; research S4): the board rule the solver checks before any
// search.
extension TimeLockLabyrinthPuzzle {
    /// Whether `state` is a pattern set of this level's board: exactly one list per gate (`gateCount`), each exactly
    /// `loop` values of 0 or 1, and every locked gate's list equal to its stored pattern. The start and every pattern
    /// set reached by ``apply(_:to:)`` from it are boards; free gates may hold any 0/1 list. Exact; deterministic;
    /// cost O(gates · (loop + locked)).
    public func isBoard(_ state: LabyrinthPatterns) -> Bool {
        let gates: [[Int]] = state.gates
        guard gates.count == level.gateCount else { return false }
        for pattern in gates {
            guard pattern.count == level.loop else { return false }
            for value in pattern where value != 0 && value != 1 { return false }
        }
        for gate in level.locked {
            guard gate >= 0, gate < gates.count, gate < level.gatePatterns.count,
                  gates[gate] == level.gatePatterns[gate] else { return false }
        }
        return true
    }
}
