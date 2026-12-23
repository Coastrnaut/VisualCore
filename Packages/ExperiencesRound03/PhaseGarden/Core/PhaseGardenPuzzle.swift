// PhaseGardenPuzzle — feature R03-G21-01 T-R03G2101-011 (agent B) (FR-R03G2101-010; User Story 5; SC-R03G2101-006;
// research S5; contracts/phase-garden-core.md). Phase Garden expressed as a puzzle contract (`PuzzleRules`) so
// R03-G21-02 and R03-G21-03 can certify levels with `PuzzleValidator`: a state is the gust loop (`GustLoop`, locked
// slots included), a move is a `GustEdit` (one free slot set to calm or a flower), the moves of a state are
// `PhaseGardenRun.moves` (every free slot in order, each value 0 … n in order, the current value skipped), `apply`
// forwards to `PhaseGardenRun.applied`, the one transition rule the play also uses, so it returns nil exactly where a
// play edit is refused for its slot or its value (no such slot, a value outside 0 … n, a locked slot, an unchanged
// value), and a state is solved exactly when `PhaseGardenRun.physicalJudge` says `synced` (the physical run;
// `certifiedImpossible` is a claim the search must confirm, not a rule). The rules carry no budget, ticks, outcome,
// undo or redo: those belong to the play, and a move here is exactly a play edit.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Phase Garden level as a puzzle contract.
public struct PhaseGardenPuzzle: PuzzleRules {
    /// The gust loop: one value per slot, 0 calm or k a gust on flower k − 1.
    public typealias State = GustLoop

    /// One free slot set to another value.
    public typealias Move = GustEdit

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g21-phase-garden"

    /// The level whose flowers, links, loop, locks, hold and horizon decide the results.
    public let level: PhaseGardenLevel

    /// The rules of `level`. Cost O(1).
    public init(level: PhaseGardenLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start loop (the play's start). Exact; cost O(loop).
    public var start: GustLoop { level.startGusts }

    /// The moves allowed in `state` (``PhaseGardenRun/moves(_:_:)``): per free slot in order, each value 0 … n in
    /// order with the slot's current value skipped; at most 8 · 4 = 32 moves. Deterministic; cost O(loop · n).
    public func moves(in state: GustLoop) -> [GustEdit] {
        PhaseGardenRun.moves(level, state)
    }

    /// The loop after `move` (``PhaseGardenRun/applied(_:_:_:)``: the slot set to the move's value), or nil exactly
    /// where `move` is not among ``moves(in:)``: a slot outside 0 … loop − 1, a locked slot, a value outside 0 … n or
    /// the value the slot already holds. Exact; cost O(loop).
    public func apply(_ move: GustEdit, to state: GustLoop) -> GustLoop? {
        PhaseGardenRun.applied(level, state, move)
    }

    /// Whether `state` syncs the garden: ``PhaseGardenRun/physicalJudge(_:_:)`` is `synced` (every flower blooms on
    /// one tick and no flower wilts before it or during the hold). Deterministic; cost one run (at most 120 ticks of
    /// 4 growth steps, 4 blooms and 12 pushes each).
    public func isSolved(_ state: GustLoop) -> Bool {
        if case .synced = PhaseGardenRun.physicalJudge(level, state) { return true }
        return false
    }
}
