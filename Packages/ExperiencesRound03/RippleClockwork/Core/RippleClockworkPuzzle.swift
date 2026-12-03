// RippleClockworkPuzzle — feature R03-G02-01 T-R03G0201-010 (agent B) (FR-R03G0201-010; second-pass clarification on
// the puzzle contract; research D7; contracts/ripple-clockwork-core.md). Ripple Clockwork expressed as a puzzle
// contract (`PuzzleRules`) so R03-G02-02 can certify levels with `PuzzleValidator`: a state is the control settings
// (dial steps and ratio indices), a move changes one control by one step or place, and a state is solved exactly when
// `RippleClockworkField.judge(level, state)` solves. Controls are numbered in level order: the dials 0 … d − 1, then
// the ratio selectors d … d + s − 1. The moves are, in this order, for every control: −1, then +1; they are always
// listed (2 · (d + s) moves, at most 24), and `apply` returns nil for a ratio shift past either end, while a dial wraps
// modulo its steps. The rules carry no budget, ticks, status, undo or redo: those belong to the play, and a move here
// is exactly a play turn by ±1 or a play shift by ±1. Integers only; no clock, no random source.
import VisualCoreSimulation

/// A step of Ripple Clockwork as a puzzle move: change control `control` by `delta` (±1 in the listed moves).
public struct ClockMove: Sendable, Hashable, Codable {
    /// The control index: dials 0 … d − 1, then ratio selectors d … d + s − 1.
    public let control: Int
    /// The change: dial steps (wrapping modulo the dial's steps) or ratio places (no wrap); the listed moves use ±1.
    public let delta: Int

    /// A move of the given values (checked by ``RippleClockworkPuzzle/apply(_:to:)``). Exact; cost O(1).
    public init(control: Int, delta: Int) {
        self.control = control
        self.delta = delta
    }
}

/// The pure rules of one Ripple Clockwork level as a puzzle contract.
public struct RippleClockworkPuzzle: PuzzleRules {
    /// The dial steps and ratio indices.
    public typealias State = ClockSettings
    /// A change of one control.
    public typealias Move = ClockMove

    /// The level whose gears, controls, nodes and volumes decide the results.
    public let level: RippleClockworkLevel

    /// The rules of `level`. Cost O(1).
    public init(level: RippleClockworkLevel) {
        self.level = level
    }

    /// The family's id, stored in every certified level.
    public var rulesID: String { "r03-g02-ripple-clockwork" }

    /// The moves in their fixed order: for each control (dials, then selectors) −1 then +1, listed even where a shift
    /// would pass a ratio end; empty when `state` does not hold one value per control. Deterministic; cost
    /// O(controls).
    public func moves(in state: ClockSettings) -> [ClockMove] {
        guard hasShape(state) else { return [] }
        var result: [ClockMove] = []
        for control in 0..<(level.dials.count + level.ratios.count) {
            result.append(ClockMove(control: control, delta: -1))
            result.append(ClockMove(control: control, delta: 1))
        }
        return result
    }

    /// The settings after `move`: a dial wraps modulo its steps, a ratio index moves one place. Nil when `state` does
    /// not hold one value per control or holds a value out of range, the control is unknown, a dial delta is 0 or
    /// beyond the dial's steps either way, a ratio delta is not ±1, or the ratio index would pass either end (the
    /// play's refusals of a turn or shift, the budget aside). Exact; cost O(controls).
    public func apply(_ move: ClockMove, to state: ClockSettings) -> ClockSettings? {
        guard hasShape(state), isInRange(state) else { return nil }
        let dials: Int = level.dials.count
        guard move.control >= 0 && move.control < dials + level.ratios.count else { return nil }
        var next: ClockSettings = state
        if move.control < dials {
            let steps: Int = level.dials[move.control].steps
            guard move.delta != 0 && move.delta <= steps && move.delta >= -steps else { return nil }
            let raw: Int = (next.dialSteps[move.control] + move.delta) % steps
            next.dialSteps[move.control] = raw < 0 ? raw + steps : raw
        } else {
            let selector: Int = move.control - dials
            guard move.delta == 1 || move.delta == -1 else { return nil }
            let index: Int = next.ratioIndices[selector] + move.delta
            guard index >= 0 && index < level.ratios[selector].allowed.count else { return nil }
            next.ratioIndices[selector] = index
        }
        return next
    }

    /// Whether `state` solves the level: the field's judgement at these settings (every node held in order for its
    /// hold ticks and no volume touched); false when `state` does not hold one in-range value per control.
    /// Deterministic; cost of one judgement.
    public func isSolved(_ state: ClockSettings) -> Bool {
        guard hasShape(state), isInRange(state) else { return false }
        return RippleClockworkField.judge(level, state).isSolved
    }

    /// Whether `state` holds one step per dial and one index per selector.
    private func hasShape(_ state: ClockSettings) -> Bool {
        state.dialSteps.count == level.dials.count && state.ratioIndices.count == level.ratios.count
    }

    /// Whether every step and index of a well-shaped `state` lies in its control's range.
    private func isInRange(_ state: ClockSettings) -> Bool {
        for (index, dial) in level.dials.enumerated() {
            if state.dialSteps[index] < 0 || state.dialSteps[index] >= dial.steps { return false }
        }
        for (index, selector) in level.ratios.enumerated() {
            if state.ratioIndices[index] < 0 || state.ratioIndices[index] >= selector.allowed.count { return false }
        }
        return true
    }
}
