// HarmonicHelixPuzzle — feature R03-G01-01 T-R03G0101-010 (agent B) (FR-R03G0101-010; SC-R03G0101-006; research D6;
// contracts/harmonic-helix-core.md). Harmonic Helix expressed as a puzzle contract (`PuzzleRules`) so R03-G01-02 can
// certify levels with `PuzzleValidator`: a state is the dial steps in dial order, a move is a turn of one dial by +1 or
// −1 step, and a state is solved exactly when `HarmonicHelixField.judge(level, steps:)` solves. The moves are, in this
// order, for every dial 0 … n − 1: +1, then −1; so a move list holds 2 · dials (at most 16) moves. A move wraps modulo
// the dial's steps. The rules carry no budget, ticks, status, undo or redo: those belong to the play, and a move here
// is exactly a play turn by ±1. Integers only; no clock, no random source.
import VisualCoreSimulation

/// A step of Harmonic Helix as a puzzle move: turn dial `dial` by `delta` steps (±1 in the listed moves).
public struct HelixMove: Sendable, Hashable, Codable {
    /// The dial index, 0 … dials − 1.
    public let dial: Int
    /// The steps to turn, wrapping modulo the dial's steps; the listed moves use +1 and −1.
    public let delta: Int

    /// A move of the given values (checked by ``HarmonicHelixPuzzle/apply(_:to:)``). Exact; cost O(1).
    public init(dial: Int, delta: Int) {
        self.dial = dial
        self.delta = delta
    }
}

/// The pure rules of one Harmonic Helix level as a puzzle contract.
public struct HarmonicHelixPuzzle: PuzzleRules {
    /// The dial steps in dial order.
    public typealias State = [Int]
    /// A turn of one dial.
    public typealias Move = HelixMove

    /// The level whose spirals, dials, rings and volumes decide the results.
    public let level: HarmonicHelixLevel

    /// The rules of `level`. Cost O(1).
    public init(level: HarmonicHelixLevel) {
        self.level = level
    }

    /// The family's id, stored in every certified level.
    public var rulesID: String { "r03-g01-harmonic-helix" }

    /// The moves in their fixed order: for each dial 0 … n − 1, +1 then −1; empty when `state` does not hold one step
    /// per dial. Deterministic; cost O(dials).
    public func moves(in state: [Int]) -> [HelixMove] {
        guard state.count == level.dials.count else { return [] }
        var result: [HelixMove] = []
        for dial in 0..<level.dials.count {
            result.append(HelixMove(dial: dial, delta: 1))
            result.append(HelixMove(dial: dial, delta: -1))
        }
        return result
    }

    /// The steps after `move`, the dial wrapping modulo its steps; nil when `state` does not hold one step per dial,
    /// a step lies outside its dial's range, the dial is unknown, or the delta is 0 or beyond the dial's steps either
    /// way (the play's refusals of a turn, the budget aside). Exact; cost O(dials).
    public func apply(_ move: HelixMove, to state: [Int]) -> [Int]? {
        guard state.count == level.dials.count else { return nil }
        guard move.dial >= 0 && move.dial < level.dials.count else { return nil }
        for index in 0..<state.count where state[index] < 0 || state[index] >= level.dials[index].steps {
            return nil
        }
        let steps: Int = level.dials[move.dial].steps
        guard move.delta != 0 && move.delta <= steps && move.delta >= -steps else { return nil }
        var next: [Int] = state
        let raw: Int = (next[move.dial] + move.delta) % steps
        next[move.dial] = raw < 0 ? raw + steps : raw
        return next
    }

    /// Whether `state` solves the level: the field's judgement at these steps (every spiral passes its rings in
    /// order and touches no volume for the hold); false when `state` does not hold one step per dial. Deterministic;
    /// cost of one judgement.
    public func isSolved(_ state: [Int]) -> Bool {
        guard state.count == level.dials.count else { return false }
        return HarmonicHelixField.judge(level, steps: state).isSolved
    }
}
