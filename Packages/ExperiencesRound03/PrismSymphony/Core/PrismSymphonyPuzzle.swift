// PrismSymphonyPuzzle — feature R03-G03-01 T-R03G0301-013 (agent C) (FR-R03G0301-010; second-pass clarification on
// the puzzle contract; research D8; contracts/prism-symphony-core.md). Prism Symphony expressed as a puzzle contract
// (`PuzzleRules`) so R03-G03-02 can certify levels with `PuzzleValidator`: a state is the prism settings (one
// allowed-list index per prism, fixed prisms at 0), a move turns one adjustable prism by one place round its allowed
// list, and a state is solved exactly when `PrismSymphonyField.judge(level, state)` solves. The moves are, for every
// adjustable prism in level order, −1 then +1; they are always listed (2 · adjustable prisms moves, at most 48) and
// `apply` never refuses a listed move on a valid state, because prisms wrap. The rules carry no budget, ticks, status,
// undo or redo: those belong to the play, and a move here is exactly a play turn by ±1. Integers only; no clock, no
// random source.
import VisualCoreSimulation

/// A step of Prism Symphony as a puzzle move: turn prism `prism` by `delta` places (±1 in the listed moves).
public struct PrismMove: Sendable, Hashable, Codable {
    /// The prism index, 0 … prisms − 1 (an adjustable prism in the listed moves).
    public let prism: Int
    /// The turn: −1 or +1 places round the prism's allowed list, wrapping.
    public let delta: Int

    /// A move of the given values (checked by ``PrismSymphonyPuzzle/apply(_:to:)``). Exact; cost O(1).
    public init(prism: Int, delta: Int) {
        self.prism = prism
        self.delta = delta
    }
}

/// The pure rules of one Prism Symphony level as a puzzle contract.
public struct PrismSymphonyPuzzle: PuzzleRules {
    /// One allowed-list index per prism.
    public typealias State = PrismSettings
    /// A turn of one adjustable prism.
    public typealias Move = PrismMove

    /// The level whose prisms, voices, junctions and neighbours decide the results.
    public let level: PrismSymphonyLevel

    /// The rules of `level`. Cost O(1).
    public init(level: PrismSymphonyLevel) {
        self.level = level
    }

    /// The family's id, stored in every certified level.
    public var rulesID: String { "r03-g03-prism-symphony" }

    /// The moves in their fixed order: for each adjustable prism in level order, −1 then +1; empty when `state` does
    /// not hold one index per prism. Deterministic; cost O(prisms).
    public func moves(in state: PrismSettings) -> [PrismMove] {
        guard state.indices.count == level.prisms.count else { return [] }
        var result: [PrismMove] = []
        for prism in level.adjustablePrisms {
            result.append(PrismMove(prism: prism, delta: -1))
            result.append(PrismMove(prism: prism, delta: 1))
        }
        return result
    }

    /// The settings after `move`: the prism's index moves one place round its allowed list, wrapping both ways. Nil
    /// only for a move off the listed moves or a state that is not a valid setting: `state` does not hold one in-range
    /// index per prism, the prism is unknown or fixed, or the delta is not ±1 (the play's refusals of a turn, the
    /// budget aside). Exact; cost O(prisms).
    public func apply(_ move: PrismMove, to state: PrismSettings) -> PrismSettings? {
        guard isValid(state) else { return nil }
        guard move.prism >= 0 && move.prism < level.prisms.count else { return nil }
        let prism: SpectralPrism = level.prisms[move.prism]
        guard prism.isAdjustable, move.delta == 1 || move.delta == -1 else { return nil }
        let count: Int = prism.allowed.count
        var next: PrismSettings = state
        let raw: Int = (next.indices[move.prism] + move.delta) % count
        next.indices[move.prism] = raw < 0 ? raw + count : raw
        return next
    }

    /// Whether `state` solves the level: the field's judgement at these settings (every junction sounds its target
    /// chord and no neighbour pair, listed or implied, carries one hue twice); false when `state` is not a valid
    /// setting. Deterministic; cost of one judgement.
    public func isSolved(_ state: PrismSettings) -> Bool {
        guard isValid(state) else { return false }
        return PrismSymphonyField.judge(level, state).isSolved
    }

    /// Whether `state` holds one index per prism, each inside its prism's allowed list.
    private func isValid(_ state: PrismSettings) -> Bool {
        guard state.indices.count == level.prisms.count else { return false }
        for (index, prism) in level.prisms.enumerated() {
            if state.indices[index] < 0 || state.indices[index] >= prism.allowed.count { return false }
        }
        return true
    }
}
