// SinewaveSculptorPuzzle — feature R03-G11-01 T-R03G1101-014 (agent C) (FR-R03G1101-005, 010; User Story 5;
// SC-R03G1101-006; clarifications 1 and 3; spec decisions 5 and 10; contracts/sinewave-sculptor-core.md). Sinewave
// Sculptor expressed as a puzzle contract (`PuzzleRules`) so R03-G11-02 and R03-G11-03 can certify levels with
// `PuzzleValidator`: a state is every harmonic's amplitude and phase (`LoopSetting`, fixed dials included), the moves
// are, for each adjustable dial in `SinewaveSculptorLoop.variables` order (harmonic order, amplitude before phase:
// `harmonic0.amplitude`, `harmonic0.phase`, `harmonic1.amplitude`, …), +1 and then −1, and a state is solved exactly
// when `SinewaveSculptorLoop.judge` says `solved` (so never on a level marked `certifiedImpossible`). The move list is
// the same for every state of the level; `apply` forwards to `SinewaveSculptorLoop.stepped`, the one step rule the
// play also uses, so it returns nil exactly where a play step is refused for its dial or direction (a fixed dial, an
// amplitude step past either end of its allowed list, a harmonic outside the level, a direction other than ±1).
// Phases move on the ring of their sorted allowed lists (a silent harmonic's phase too, clarification 1); amplitudes
// move along their sorted allowed lists and stop at the ends. The rules carry no budget, ticks, outcome, undo or redo:
// those belong to the play, and a move here is exactly a play dial step. Solutions are counted per setting
// (decision 10). Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Sinewave Sculptor level as a puzzle contract.
public struct SinewaveSculptorPuzzle: PuzzleRules {
    /// Every harmonic's amplitude and phase.
    public typealias State = LoopSetting

    /// One puzzle move: a step of `dial` by `direction` (+1 or −1).
    public struct Move: Hashable, Sendable, Codable {
        /// The stepped dial: one harmonic's amplitude or phase.
        public let dial: LoopDial
        /// The direction, +1 or −1 (legal only for these).
        public let direction: Int

        /// A move of `dial` by `direction` (unchecked; ``SinewaveSculptorPuzzle/apply(_:to:)`` refuses an illegal
        /// one). Exact; cost O(1).
        public init(dial: LoopDial, direction: Int) {
            self.dial = dial
            self.direction = direction
        }
    }

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g11-sinewave-sculptor"

    /// The level whose harmonics, windows and voids decide the results.
    public let level: SinewaveSculptorLevel

    /// The moves of the level in their fixed order (computed once).
    private let moveList: [Move]

    /// The rules of `level`. Cost O(harmonics).
    public init(level: SinewaveSculptorLevel) {
        self.level = level
        var list: [Move] = []
        for dial in SinewaveSculptorLoop.variables(level) {
            list.append(Move(dial: dial, direction: 1))
            list.append(Move(dial: dial, direction: -1))
        }
        self.moveList = list
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(harmonics).
    public var start: LoopSetting { level.startSetting }

    /// The moves in their fixed order: for each dial of ``SinewaveSculptorLoop/variables(_:)`` (the adjustable dials
    /// in harmonic order, amplitude before phase), +1 and then −1; the same list for every state of the level (an
    /// amplitude at the end of its list keeps its move, which ``apply(_:to:)`` refuses), and empty when `state` does
    /// not hold one amplitude and one phase per harmonic. Deterministic; cost O(variables).
    public func moves(in state: LoopSetting) -> [Move] {
        guard state.amplitudes.count == level.harmonics.count, state.phases.count == level.harmonics.count else {
            return []
        }
        return moveList
    }

    /// The setting after `move` (``SinewaveSculptorLoop/stepped(_:_:dial:direction:)``: a phase on the ring of its
    /// sorted allowed list, an amplitude one entry along its sorted allowed list), or nil exactly where that step is
    /// refused: a fixed dial, an amplitude step past either end of its list, a harmonic outside the level, a direction
    /// other than ±1, a setting of another shape or a value missing from its allowed list. Exact; cost
    /// O(harmonics + |allowed|).
    public func apply(_ move: Move, to state: LoopSetting) -> LoopSetting? {
        SinewaveSculptorLoop.stepped(level, state, dial: move.dial, direction: move.direction)
    }

    /// Whether `state` solves the level: ``SinewaveSculptorLoop/judge(_:_:)`` is `solved` (the windows met in order
    /// from some start and no edge touching a void; never on a `certifiedImpossible` level). Deterministic; cost of
    /// one judgement.
    public func isSolved(_ state: LoopSetting) -> Bool {
        SinewaveSculptorLoop.judge(level, state) == .solved
    }
}

// R03-G11-02 T-R03G1102-005 (agent B) (FR-R03G1102-007; clarification 8; research S10): the board rule, additive.
extension SinewaveSculptorPuzzle {
    /// Whether `state` is a setting the player can hold: exactly where
    /// ``SinewaveSculptorLoop/dialSteps(_:from:to:)`` from the level's start setting to `state` is defined (one
    /// amplitude and one phase per harmonic, each in its allowed list, so every fixed dial at its level value). The
    /// level's start is itself a board (R03-G11-01 validation), so this is exactly the board rule.
    ///
    /// Range: any setting; false for one of another shape than the level's. O(harmonics · |allowed|).
    /// Deterministic; never traps.
    public func isBoard(_ state: LoopSetting) -> Bool {
        SinewaveSculptorLoop.dialSteps(level, from: level.startSetting, to: state) != nil
    }
}
