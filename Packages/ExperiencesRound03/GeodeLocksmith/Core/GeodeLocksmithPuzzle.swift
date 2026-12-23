// GeodeLocksmithPuzzle — feature R03-G25-01 T-R03G2501-014 (agent B) (FR-R03G2501-010; User Story 5;
// SC-R03G2501-006, 007; research S4; contracts/geode-locksmith-core.md). Geode Locksmith expressed as a puzzle
// contract (`PuzzleRules`) so R03-G25-02 and R03-G25-03 can certify levels with `PuzzleValidator`: a state is the
// ring turns and the cut (`GeodeLocksmithState`, locked rings as stored), a move is a `GeodeLocksmithEdit` (a free
// ring turned by ±1, the cut's normal turned by ±1, the offset shifted by ±1 within −R … R), the moves of a state are
// `GeodeLocksmithGeode.moves` (free rings inside out +1 then −1, the normal +1 then −1, the offset +1 then −1 where it
// stays in range), `apply` forwards to `GeodeLocksmithGeode.applied`, the one transition rule the play also uses, so
// it returns nil exactly where a play edit is refused for its ring, its step or its offset (a ring outside
// 0 … R − 1, a locked ring, a step other than ±1, an offset beyond −R or R), and a state is solved exactly when
// `GeodeLocksmithGeode.physicalJudge` says `solved` (the geometry; `certifiedImpossible` is a claim the search must
// confirm, not a rule). The rules carry no budget, ticks, outcome, undo or redo: those belong to the play, and a move
// here is exactly a play edit.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Geode Locksmith level as a puzzle contract.
public struct GeodeLocksmithPuzzle: PuzzleRules {
    /// The state: R ring turns 0 … 5, the cut's normal 0 … 5 and its offset −R … R.
    public typealias State = GeodeLocksmithState

    /// One free ring turned, the cut's normal turned or its offset shifted, by ±1.
    public typealias Move = GeodeLocksmithEdit

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g25-geode-locksmith"

    /// The level whose crystals, locks and target decide the results (the budget belongs to play).
    public let level: GeodeLocksmithLevel

    /// The rules of `level`. Cost O(1).
    public init(level: GeodeLocksmithLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's stored turns and cut (the play's start). Exact; cost O(R).
    public var start: GeodeLocksmithState { level.startState }

    /// The moves allowed in `state` (``GeodeLocksmithGeode/moves(_:_:)``): per free ring inside out +1 then −1, the
    /// normal +1 then −1, the offset +1 then −1 where it stays in −R … R; at most 2 · 3 + 2 + 2 = 10 moves.
    /// Deterministic; cost O(R).
    public func moves(in state: GeodeLocksmithState) -> [GeodeLocksmithEdit] {
        GeodeLocksmithGeode.moves(level, state)
    }

    /// The state after `move` (``GeodeLocksmithGeode/applied(_:_:_:)``), or nil exactly where `move` is not among
    /// ``moves(in:)``: a ring outside 0 … R − 1, a locked ring, a step other than ±1 or an offset beyond −R or R.
    /// Exact; cost O(R).
    public func apply(_ move: GeodeLocksmithEdit, to state: GeodeLocksmithState) -> GeodeLocksmithState? {
        GeodeLocksmithGeode.applied(level, state, move)
    }

    /// Whether the key of `state` is exactly the target: ``GeodeLocksmithGeode/physicalJudge(_:_:)`` is `solved`.
    /// Deterministic; cost one judgement (at most 36 placed crystals, each tested against one half-plane).
    public func isSolved(_ state: GeodeLocksmithState) -> Bool {
        GeodeLocksmithGeode.physicalJudge(level, state) == .solved
    }
}
