// PendulumTimeglassPuzzle — feature R03-G19-01 T-R03G1901-014 (agent C) (FR-R03G1901-010; User Story 5;
// SC-R03G1901-006; research S5; contracts/pendulum-timeglass-core.md). Pendulum Timeglass expressed as a puzzle
// contract (`PuzzleRules`) so R03-G19-02 and R03-G19-03 can certify levels with `PuzzleValidator`: a state is the
// schedule of holds (`TimeglassSchedule`, locked pendulums' holds included), a move is a `TimeglassToggle` (one free
// pendulum's hold in one slot of the loop switched on or off), the moves of a state are `PendulumTimeglassRun.moves`
// (every free pendulum in index order, each slot 0 ..< loop in order), `apply` forwards to
// `PendulumTimeglassRun.applied`, the one transition rule the play also uses, so it returns nil exactly where a play
// toggle is refused for its pendulum or its slot (no such pendulum, a locked pendulum, a slot outside the loop), and a
// state is solved exactly when `PendulumTimeglassRun.physicalJudge` says `synced` (the physical run;
// `certifiedImpossible` is a claim the search must confirm, not a rule). The rules carry no budget, ticks, outcome,
// undo or redo: those belong to the play, and a move here is exactly a play toggle. Integers only; no clock, no random
// source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Pendulum Timeglass level as a puzzle contract.
public struct PendulumTimeglassPuzzle: PuzzleRules {
    /// The holds of every slot of the loop, one sorted, distinct list per slot.
    public typealias State = TimeglassSchedule

    /// One free pendulum's hold in one slot switched on or off.
    public typealias Move = TimeglassToggle

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g19-pendulum-timeglass"

    /// The level whose line, pendulums, loop, locks, horizon and window decide the results.
    public let level: PendulumTimeglassLevel

    /// The rules of `level`. Cost O(1).
    public init(level: PendulumTimeglassLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start schedule (the play's start). Exact; cost O(pendulums · loop).
    public var start: TimeglassSchedule { level.startSchedule }

    /// The moves allowed in `state` (``PendulumTimeglassRun/moves(_:_:)``): per free pendulum in index order, each
    /// slot 0 ..< loop in order; at most 4 · 8 = 32 moves, the same list in every state. Deterministic; cost
    /// O(pendulums · loop).
    public func moves(in state: TimeglassSchedule) -> [TimeglassToggle] {
        PendulumTimeglassRun.moves(level, state)
    }

    /// The schedule after `move` (``PendulumTimeglassRun/applied(_:_:_:)``: the pendulum added to or removed from the
    /// slot's sorted hold list), or nil exactly where `move` is not among ``moves(in:)``: a pendulum index of no
    /// pendulum 0 … n − 1, a locked pendulum or a slot outside 0 … loop − 1. Exact; cost O(pendulums · loop).
    public func apply(_ move: TimeglassToggle, to state: TimeglassSchedule) -> TimeglassSchedule? {
        PendulumTimeglassRun.applied(level, state, move)
    }

    /// Whether `state` synchronizes the bobs: ``PendulumTimeglassRun/physicalJudge(_:_:)`` is `synced` (every bob on
    /// its mark at a tick of the window before any contact). Deterministic; cost one run (at most 480 bob steps and
    /// 726 pair tests).
    public func isSolved(_ state: TimeglassSchedule) -> Bool {
        if case .synced = PendulumTimeglassRun.physicalJudge(level, state) { return true }
        return false
    }
}

// R03-G19-02 T-R03G1902-002 (FR-R03G1902-007; clarify Q4): the board rule the solver checks before any search.
extension PendulumTimeglassPuzzle {
    /// Whether `state` is a schedule of this level's board: exactly `loop` slots, each hold list strictly ascending
    /// with every index in 0 ..< `pendulumCount`, and every locked pendulum held in exactly the slots of the level's
    /// start holds. The start and every schedule reached by ``apply(_:to:)`` from it are boards; free pendulums may be
    /// held anywhere. Exact; cost O(loop · pendulums).
    public func isBoard(_ state: TimeglassSchedule) -> Bool {
        let holds: [[Int]] = state.holds
        guard holds.count == level.loop else { return false }
        let count: Int = level.pendulumCount
        for slot in holds {
            var previous: Int = -1
            for index in slot {
                if index <= previous || index >= count { return false }
                previous = index
            }
        }
        for pendulum in level.locked {
            for slot in 0 ..< level.loop
            where holds[slot].contains(pendulum) != level.startHolds[slot].contains(pendulum) {
                return false
            }
        }
        return true
    }
}
