// PhasePrismPuzzle — feature R03-G08-01 T-R03G0801-013 (agent C) (FR-R03G0801-010; User Story 5; SC-R03G0801-006;
// clarifications 4 and 5; spec decision 8; contracts/phase-prism-core.md). Phase Prism expressed as a puzzle contract
// (`PuzzleRules`) so R03-G08-02 and R03-G08-03 can certify levels with `PuzzleValidator`: a state is every chamber's
// phase and every packet's harmonic (`PrismSetting`, fixed chambers and locked harmonics included), the moves are, for
// each adjustable variable in `PhasePrismCrystal.variables` order (adjustable harmonics in packet order, then
// adjustable chambers by layer, then lane), +1 and then −1, and a state is solved exactly when
// `PhasePrismCrystal.judge` says `solved` (so never on a level marked `certifiedImpossible`). The move list is the same
// for every state of the level; `apply` forwards to `PhasePrismCrystal.stepped`, the one step rule the play also uses,
// so it returns nil exactly where a play step is refused for its variable or direction (a fixed chamber, a locked
// harmonic, an index outside the level, a direction other than ±1). A harmonic ring of two entries reaches the same
// harmonic by +1 and by −1 (two moves, one result). The rules carry no budget, ticks, outcome, undo or redo: those
// belong to the play, and a move here is exactly a play dial step. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// One puzzle move: a step of `variable` by `direction` (+1 or −1).
public struct PrismMove: Hashable, Sendable, Codable {
    /// The stepped dial: a packet's harmonic or a chamber's phase.
    public let variable: PrismVariable
    /// The direction, +1 or −1 (legal only for these).
    public let direction: Int

    /// A move of `variable` by `direction` (unchecked; ``PhasePrismPuzzle/apply(_:to:)`` refuses an illegal one).
    /// Exact; cost O(1).
    public init(variable: PrismVariable, direction: Int) {
        self.variable = variable
        self.direction = direction
    }
}

/// The pure rules of one Phase Prism level as a puzzle contract.
public struct PhasePrismPuzzle: PuzzleRules {
    /// Every chamber's phase and every packet's harmonic.
    public typealias State = PrismSetting
    /// A ±1 step of one adjustable dial.
    public typealias Move = PrismMove

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g08-phase-prism"

    /// The level whose chambers, packets, beads and traps decide the results.
    public let level: PhasePrismLevel

    /// The moves of the level in their fixed order (computed once).
    private let moveList: [PrismMove]

    /// The rules of `level`. Cost O(variables · log variables).
    public init(level: PhasePrismLevel) {
        self.level = level
        var list: [PrismMove] = []
        for variable in PhasePrismCrystal.variables(level) {
            list.append(PrismMove(variable: variable, direction: 1))
            list.append(PrismMove(variable: variable, direction: -1))
        }
        self.moveList = list
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(chambers + packets).
    public var start: PrismSetting { level.startSetting }

    /// The moves in their fixed order: for each variable of ``PhasePrismCrystal/variables(_:)`` (adjustable harmonics
    /// in packet order, then adjustable chambers by layer, then lane), +1 and then −1; the same list for every state
    /// of the level, and empty when `state` does not hold one phase per chamber and one harmonic per packet.
    /// Deterministic; cost O(variables).
    public func moves(in state: PrismSetting) -> [PrismMove] {
        guard state.phases.count == level.chambers.count && state.harmonics.count == level.packets.count else {
            return []
        }
        return moveList
    }

    /// The setting after `move` (``PhasePrismCrystal/stepped(_:_:variable:direction:)``: a phase wraps on the ring
    /// of 4, a harmonic moves cyclically in the sorted allowed list), or nil exactly where that step is refused: a
    /// fixed chamber, a packet with one allowed harmonic, an index outside the level or a direction other than ±1.
    /// Exact; cost O(chambers + packets).
    public func apply(_ move: PrismMove, to state: PrismSetting) -> PrismSetting? {
        PhasePrismCrystal.stepped(level, state, variable: move.variable, direction: move.direction)
    }

    /// Whether `state` solves the level: ``PhasePrismCrystal/judge(_:_:)`` is `solved` (every packet reaches each of
    /// its beads at full intensity and lights no trap; never on a `certifiedImpossible` level). Deterministic; cost
    /// of one judgement.
    public func isSolved(_ state: PrismSetting) -> Bool {
        PhasePrismCrystal.judge(level, state) == .solved
    }
}

// Board rule — feature R03-G08-02 T-R03G0802 (agent A) (FR-R03G0802-007; clarification 8; research P10; contract
// specs/r03-g08-02-deterministic-solver-proof-and-repl/contracts/phase-prism-solver.md). Additive: the settings a
// player can hold, the start settings ``PhasePrismSolver/solve(_:start:budget:)`` accepts.
extension PhasePrismPuzzle {
    /// Whether `state` is a setting the player can hold: one phase per chamber and one harmonic per packet; fixed
    /// chambers at their level phase; adjustable phases in 0 … 3; every harmonic in its packet's allowed list (so a
    /// one-harmonic packet at its harmonic).
    ///
    /// Range: any setting; false for one of another length than the level's. O(chambers + packets · |allowed|).
    /// Deterministic; never traps.
    public func isBoard(_ state: PrismSetting) -> Bool {
        guard state.phases.count == level.chambers.count, state.harmonics.count == level.packets.count else {
            return false
        }
        for (index, chamber) in level.chambers.enumerated() {
            let phase: Int = state.phases[index]
            if chamber.adjustable {
                guard phase >= 0 && phase <= 3 else { return false }
            } else if phase != chamber.phase {
                return false
            }
        }
        for (index, packet) in level.packets.enumerated() where !packet.allowed.contains(state.harmonics[index]) {
            return false
        }
        return true
    }
}
