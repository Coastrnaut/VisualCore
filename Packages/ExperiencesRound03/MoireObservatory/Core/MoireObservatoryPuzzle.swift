// MoireObservatoryPuzzle — feature R03-G22-01 T-R03G2201-011 (agent B) (FR-R03G2201-010; User Story 5;
// SC-R03G2201-006; research S5; contracts/moire-observatory-core.md). Moire Observatory expressed as a puzzle contract
// (`PuzzleRules`) so R03-G22-02 and R03-G22-03 can certify levels with `PuzzleValidator`: a state is the setting
// (`MoireSetting`, locked layers included), a move is a `MoireDialEdit` (one dial of one free layer set to another
// value), the moves of a state are `MoireObservatorySky.moves` (every free layer in order, rotations 0 … 7 then offsets
// 0 … p − 1, the current value skipped), `apply` forwards to `MoireObservatorySky.applied`, the one transition rule
// the play also uses, so it returns nil exactly where a play edit is refused for its layer or its value (no such
// layer, a value outside its dial, a locked layer, an unchanged value), and a state is solved exactly when
// `MoireObservatorySky.physicalJudge` says `solved` (the physical sky; `certifiedImpossible` is a claim the search
// must confirm, not a rule). The rules carry no budget, ticks, outcome, undo or redo: those belong to the play, and a
// move here is exactly a play edit.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Moire Observatory level as a puzzle contract.
public struct MoireObservatoryPuzzle: PuzzleRules {
    /// The setting: one rotation 0 … 7 and one offset 0 … p − 1 per layer.
    public typealias State = MoireSetting

    /// One dial of one free layer set to another value.
    public typealias Move = MoireDialEdit

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g22-moire-observatory"

    /// The level whose sky, layers, locks, targets, forbidden points and allowance decide the results.
    public let level: MoireObservatoryLevel

    /// The rules of `level`. Cost O(1).
    public init(level: MoireObservatoryLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's stored dials (the play's start). Exact; cost O(n).
    public var start: MoireSetting { level.startSetting }

    /// The moves allowed in `state` (``MoireObservatorySky/moves(_:_:)``): per free layer in order, rotations 0 … 7
    /// then offsets 0 … p − 1, the current value skipped; at most 4 · (7 + 5) = 48 moves. Deterministic; cost O(n).
    public func moves(in state: MoireSetting) -> [MoireDialEdit] {
        MoireObservatorySky.moves(level, state)
    }

    /// The setting after `move` (``MoireObservatorySky/applied(_:_:_:)``: the dial set to the move's value, a
    /// rotation edit keeping the offset), or nil exactly where `move` is not among ``moves(in:)``: a layer outside
    /// 0 … n − 1, a locked layer, a value outside its dial or the value the dial already holds. Exact; cost O(n).
    public func apply(_ move: MoireDialEdit, to state: MoireSetting) -> MoireSetting? {
        MoireObservatorySky.applied(level, state, move)
    }

    /// Whether `state` reveals the constellation: ``MoireObservatorySky/physicalJudge(_:_:)`` is `solved` (every
    /// target a star, no forbidden point a star, strays within the allowance). Deterministic; cost one judgement
    /// (at most 144 points of 4 layers).
    public func isSolved(_ state: MoireSetting) -> Bool {
        if case .solved = MoireObservatorySky.physicalJudge(level, state) { return true }
        return false
    }
}
