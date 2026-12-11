// PolarWaveglassPuzzle — feature R03-G09-01 T-R03G0901-013 (agent C) (FR-R03G0901-005, 010; User Story 5;
// SC-R03G0901-006; clarifications 3 and 5; spec decision 8; contracts/polar-waveglass-core.md). Polar Waveglass
// expressed as a puzzle contract (`PuzzleRules`) so R03-G09-02 and R03-G09-03 can certify levels with
// `PuzzleValidator`: a state is every lens's petals, amplitude and twist (`PolarSetting`, fixed dials included), the
// moves are, for each adjustable dial in `PolarWaveglassRim.variables` order (lens by lens; petals, amplitude, twist
// within a lens), +1 and then −1, and a state is solved exactly when `PolarWaveglassRim.judge` says `solved` (so never
// on a level marked `certifiedImpossible`). The move list is the same for every state of the level; `apply` forwards to
// `PolarWaveglassRim.stepped`, the one step rule the play also uses, so it returns nil exactly where a play step is
// refused for its dial or direction (a fixed dial, a lens outside the level, a direction other than ±1). Petals and
// amplitude move cyclically in their sorted allowed lists and the twist on the ring of 24, both through
// `RingTurns.stepped` (no local modulo); an allowed list of two entries reaches the same value by +1 and by −1 (two
// moves, one result). The rules carry no budget, ticks, outcome, undo or redo: those belong to the play, and a move
// here is exactly a play dial step. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Polar Waveglass level as a puzzle contract.
public struct PolarWaveglassPuzzle: PuzzleRules {
    /// Every lens's petals, amplitude and twist.
    public typealias State = PolarSetting

    /// One puzzle move: a step of `variable` by `direction` (+1 or −1).
    public struct Move: Hashable, Sendable, Codable {
        /// The stepped dial: one lens's petals, amplitude or twist.
        public let variable: PolarVariable
        /// The direction, +1 or −1 (legal only for these).
        public let direction: Int

        /// A move of `variable` by `direction` (unchecked; ``PolarWaveglassPuzzle/apply(_:to:)`` refuses an
        /// illegal one). Exact; cost O(1).
        public init(variable: PolarVariable, direction: Int) {
            self.variable = variable
            self.direction = direction
        }
    }

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g09-polar-waveglass"

    /// The level whose lenses, gates and shards decide the results.
    public let level: PolarWaveglassLevel

    /// The moves of the level in their fixed order (computed once).
    private let moveList: [Move]

    /// The rules of `level`. Cost O(lenses).
    public init(level: PolarWaveglassLevel) {
        self.level = level
        var list: [Move] = []
        for variable in PolarWaveglassRim.variables(level) {
            list.append(Move(variable: variable, direction: 1))
            list.append(Move(variable: variable, direction: -1))
        }
        self.moveList = list
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(lenses).
    public var start: PolarSetting { level.startSetting }

    /// The moves in their fixed order: for each dial of ``PolarWaveglassRim/variables(_:)`` (the adjustable dials,
    /// lens by lens; petals, amplitude, twist within a lens), +1 and then −1; the same list for every state of the
    /// level, and empty when `state` does not hold one value per lens in each of its three lists. Deterministic; cost
    /// O(variables).
    public func moves(in state: PolarSetting) -> [Move] {
        let count: Int = level.lenses.count
        guard state.petals.count == count, state.amplitudes.count == count, state.twists.count == count else {
            return []
        }
        return moveList
    }

    /// The setting after `move` (``PolarWaveglassRim/stepped(_:_:variable:direction:)``: petals and amplitude move
    /// cyclically in their sorted allowed lists, the twist on the ring of 24), or nil exactly where that step is
    /// refused: a fixed dial, a lens outside the level, a direction other than ±1, a setting of another shape or a
    /// petal count or amplitude missing from its allowed list. Exact; cost O(lenses + |allowed|).
    public func apply(_ move: Move, to state: PolarSetting) -> PolarSetting? {
        PolarWaveglassRim.stepped(level, state, variable: move.variable, direction: move.direction)
    }

    /// Whether `state` solves the level: ``PolarWaveglassRim/judge(_:_:)`` is `solved` (the crests are exactly the
    /// gates, each inside its window, and no shard is crossed; never on a `certifiedImpossible` level).
    /// Deterministic; cost of one judgement.
    public func isSolved(_ state: PolarSetting) -> Bool {
        PolarWaveglassRim.judge(level, state) == .solved
    }
}

// R03-G09-02 T-R03G0902-004 (agent A) (FR-R03G0902-007; clarification 8; research W10): the board rule, additive.
extension PolarWaveglassPuzzle {
    /// Whether `state` is a setting the player can hold: exactly where
    /// ``PolarWaveglassRim/dialSteps(_:from:to:)`` from the level's start setting to `state` is defined (one entry per
    /// lens in each list, petals and amplitude in their allowed lists, twists in 0 … 23, fixed twists at their level
    /// value). The level's start is itself a board (R03-G09-01 validation), so this is exactly the board rule.
    ///
    /// Range: any setting; false for one of another shape than the level's. O(lenses · |allowed|). Deterministic;
    /// never traps.
    public func isBoard(_ state: PolarSetting) -> Bool {
        PolarWaveglassRim.dialSteps(level, from: level.startSetting, to: state) != nil
    }
}
