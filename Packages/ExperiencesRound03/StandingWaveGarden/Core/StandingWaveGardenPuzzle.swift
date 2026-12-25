// StandingWaveGardenPuzzle — feature R03-G10-01 T-R03G1001-013 (agent C) (FR-R03G1001-005, 010; User Story 5;
// SC-R03G1001-006; clarifications 2 and 3; spec decisions 5 and 9; contracts/standing-wave-garden-core.md). Standing
// Wave Garden expressed as a puzzle contract (`PuzzleRules`) so R03-G10-02 and R03-G10-03 can certify levels with
// `PuzzleValidator`: a state is every wall's position and every bed's mode (`GardenSetting`, fixed dials included), the
// moves are, for each adjustable dial in `StandingWaveGardenField.variables` order (garden order: `bed0.mode`,
// `wall0.position`, `bed1.mode`, …), +1 and then −1, and a state is solved exactly when
// `StandingWaveGardenField.judge` says `solved` (so never on a level marked `certifiedImpossible`). The move list is
// the same for every state of the level; `apply` forwards to `StandingWaveGardenField.stepped`, the one step rule the
// play also uses, so it returns nil exactly where a play step is refused for its dial or direction (a fixed dial, a
// wall step past either end of its allowed list, a wall or bed outside the level, a direction other than ±1). Modes
// move on the ring of their sorted allowed lists (an allowed list of two entries reaches the same mode by +1 and by
// −1: two moves, one result); walls move along their sorted allowed lists and stop at the ends. The rules carry no
// budget, ticks, outcome, undo or redo: those belong to the play, and a move here is exactly a play dial step.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Standing Wave Garden level as a puzzle contract.
public struct StandingWaveGardenPuzzle: PuzzleRules {
    /// Every wall's position and every bed's mode.
    public typealias State = GardenSetting

    /// One puzzle move: a step of `dial` by `direction` (+1 or −1).
    public struct Move: Hashable, Sendable, Codable {
        /// The stepped dial: one bed's mode or one wall's position.
        public let dial: GardenDial
        /// The direction, +1 or −1 (legal only for these).
        public let direction: Int

        /// A move of `dial` by `direction` (unchecked; ``StandingWaveGardenPuzzle/apply(_:to:)`` refuses an illegal
        /// one). Exact; cost O(1).
        public init(dial: GardenDial, direction: Int) {
            self.dial = dial
            self.direction = direction
        }
    }

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g10-standing-wave-garden"

    /// The level whose walls, beds, seeds and thorns decide the results.
    public let level: StandingWaveGardenLevel

    /// The moves of the level in their fixed order (computed once).
    private let moveList: [Move]

    /// The rules of `level`. Cost O(walls + beds).
    public init(level: StandingWaveGardenLevel) {
        self.level = level
        var list: [Move] = []
        for dial in StandingWaveGardenField.variables(level) {
            list.append(Move(dial: dial, direction: 1))
            list.append(Move(dial: dial, direction: -1))
        }
        self.moveList = list
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(walls + beds).
    public var start: GardenSetting { level.startSetting }

    /// The moves in their fixed order: for each dial of ``StandingWaveGardenField/variables(_:)`` (the adjustable
    /// dials in garden order), +1 and then −1; the same list for every state of the level (a wall at the end of its
    /// list keeps its move, which ``apply(_:to:)`` refuses), and empty when `state` does not hold one position per wall
    /// and one mode per bed. Deterministic; cost O(variables).
    public func moves(in state: GardenSetting) -> [Move] {
        guard state.walls.count == level.walls.count, state.modes.count == level.beds.count else { return [] }
        return moveList
    }

    /// The setting after `move` (``StandingWaveGardenField/stepped(_:_:dial:direction:)``: a mode on the ring of its
    /// sorted allowed list, a wall one entry along its sorted allowed list), or nil exactly where that step is
    /// refused: a fixed dial, a wall step past either end of its list, a wall or bed outside the level, a direction
    /// other than ±1, a setting of another shape or a value missing from its allowed list. Exact; cost
    /// O(walls + beds + |allowed|).
    public func apply(_ move: Move, to state: GardenSetting) -> GardenSetting? {
        StandingWaveGardenField.stepped(level, state, dial: move.dial, direction: move.direction)
    }

    /// Whether `state` solves the level: ``StandingWaveGardenField/judge(_:_:)`` is `solved` (every seed's height in
    /// its socket and no seed's rise brushing a thorn; never on a `certifiedImpossible` level). Deterministic; cost of
    /// one judgement.
    public func isSolved(_ state: GardenSetting) -> Bool {
        StandingWaveGardenField.judge(level, state) == .solved
    }
}

// R03-G10-02 T-R03G1002-004 (agent A) (FR-R03G1002-007; clarification 8; research W10): the board rule, additive.
extension StandingWaveGardenPuzzle {
    /// Whether `state` is a setting the player can hold: exactly where
    /// ``StandingWaveGardenField/dialSteps(_:from:to:)`` from the level's start setting to `state` is defined (one
    /// position per wall and one mode per bed, each in its allowed list, so every fixed dial at its level value). The
    /// level's start is itself a board (R03-G10-01 validation), so this is exactly the board rule.
    ///
    /// Range: any setting; false for one of another shape than the level's. O(walls · |allowed| + beds · |allowed|).
    /// Deterministic; never traps.
    public func isBoard(_ state: GardenSetting) -> Bool {
        StandingWaveGardenField.dialSteps(level, from: level.startSetting, to: state) != nil
    }
}
