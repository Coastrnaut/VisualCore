// SnowflakeFoundryPuzzle — feature R03-G24-01 T-R03G2401-010 (agent B) (FR-R03G2401-010; User Story 5;
// SC-R03G2401-006; research S5; contracts/snowflake-foundry-core.md). Snowflake Foundry expressed as a puzzle contract
// (`PuzzleRules`) so R03-G24-02 and R03-G24-03 can certify levels with `PuzzleValidator`: a state is the rule
// (`SnowflakeFoundryRule`, locked dials included), a move is a `SnowflakeFoundryEdit` (one free dial set to another
// value 0 … 2), the moves of a state are `SnowflakeFoundryMould.moves` (every free dial in order, values 0 … 2 with
// the current value skipped), `apply` forwards to `SnowflakeFoundryMould.applied`, the one transition rule the play
// also uses, so it returns nil exactly where a play edit is refused for its dial or its value (a dial outside 0 … 5, a
// locked dial, a value outside 0 … 2, an unchanged value), and a state is solved exactly when
// `SnowflakeFoundryMould.physicalJudge` says `solved` (the physical growth; `certifiedImpossible` is a claim the
// search must confirm, not a rule). The rules carry no budget, ticks, outcome, undo or redo: those belong to the play,
// and a move here is exactly a play edit.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Snowflake Foundry level as a puzzle contract.
public struct SnowflakeFoundryPuzzle: PuzzleRules {
    /// The rule: six dial values 0 … 2.
    public typealias State = SnowflakeFoundryRule

    /// One free dial set to another value.
    public typealias Move = SnowflakeFoundryEdit

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g24-snowflake-foundry"

    /// The level whose mould, seeds, ticks, locks and target decide the results (the budget belongs to play).
    public let level: SnowflakeFoundryLevel

    /// The rules of `level`. Cost O(1).
    public init(level: SnowflakeFoundryLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's stored dials (the play's start). Exact; cost O(1).
    public var start: SnowflakeFoundryRule { level.startRule }

    /// The moves allowed in `state` (``SnowflakeFoundryMould/moves(_:_:)``): per free dial in order, values 0 … 2
    /// with the current value skipped; at most 6 · 2 = 12 moves. Deterministic; cost O(6).
    public func moves(in state: SnowflakeFoundryRule) -> [SnowflakeFoundryEdit] {
        SnowflakeFoundryMould.moves(level, state)
    }

    /// The rule after `move` (``SnowflakeFoundryMould/applied(_:_:_:)``), or nil exactly where `move` is not among
    /// ``moves(in:)``: a dial outside 0 … 5, a locked dial, a value outside 0 … 2 or the dial's current value. Exact;
    /// cost O(6).
    public func apply(_ move: SnowflakeFoundryEdit, to state: SnowflakeFoundryRule) -> SnowflakeFoundryRule? {
        SnowflakeFoundryMould.applied(level, state, move)
    }

    /// Whether `state` grows exactly the target form: ``SnowflakeFoundryMould/physicalJudge(_:_:)`` is `solved`.
    /// Deterministic; cost one judgement (at most 8 synchronous steps over at most 127 cells with 6 neighbours each).
    public func isSolved(_ state: SnowflakeFoundryRule) -> Bool {
        SnowflakeFoundryMould.physicalJudge(level, state) == .solved
    }
}
