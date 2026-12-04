// HarmonicArchipelagoPuzzle — feature R03-G04-01 T-R03G0401-014 (agent C) (FR-R03G0401-010; clarification 7;
// User Story 5; contracts/harmonic-archipelago-core.md). Harmonic Archipelago expressed as a puzzle contract
// (`PuzzleRules`) so R03-G04-02 can certify levels with `PuzzleValidator`: a state is the island settings (one mode
// index and one phase step per island, fixed controls at their start), a move tunes one control of one adjustable
// island by one place round its mode list or phase ring, and a state is solved exactly when
// `HarmonicArchipelagoField.judge(level, settings:)` solves (the win predicate, independent of any budget or
// certificate). The moves are, for every adjustable island in level order, mode −1, mode +1, phase −1, phase +1, but
// only the controls the island has (a mode control needs more than one mode, a phase control more than one step); they
// are always listed (at most 4 · 8 = 32) and `apply` never refuses a listed move on a valid state, because lists and
// rings wrap. The rules carry no budget, ticks, status, undo or redo: those belong to the play, and a move here is
// exactly a play tune by ±1. Integers only; no clock, no random source.
import VisualCoreSimulation

/// The pure rules of one Harmonic Archipelago level as a puzzle contract.
public struct HarmonicArchipelagoPuzzle: PuzzleRules {
    /// One mode index and one phase step per island.
    public typealias State = ArchipelagoSettings

    /// A tune of one control of one adjustable island: its mode (`phase` false) or its phase (`phase` true), by
    /// `by` places (±1 in the listed moves), wrapping.
    public struct Move: Hashable, Codable, Sendable {
        /// The island index, 0 … islands − 1 (an adjustable island in the listed moves).
        public let island: Int
        /// Whether the move tunes the phase ring (true) or the mode list (false).
        public let phase: Bool
        /// The tune: −1 or +1 places, wrapping.
        public let by: Int

        /// A move of the given values (checked by ``HarmonicArchipelagoPuzzle/apply(_:to:)``). Exact; cost O(1).
        public init(island: Int, phase: Bool, by: Int) {
            self.island = island
            self.phase = phase
            self.by = by
        }
    }

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g04-harmonic-archipelago"

    /// The level whose islands, bridges, stones, volumes and clearance decide the results.
    public let level: HarmonicArchipelagoLevel

    /// The rules of `level`. Cost O(1).
    public init(level: HarmonicArchipelagoLevel) {
        self.level = level
    }

    /// The puzzle's start state: the play's start settings (``HarmonicArchipelagoPlay/start(of:)``). Exact; cost
    /// O(islands).
    public var start: ArchipelagoSettings { HarmonicArchipelagoPlay.start(of: level) }

    /// The moves in their fixed order: for each adjustable island in level order, mode −1, mode +1 (when it has more
    /// than one mode), phase −1, phase +1 (when it has more than one step); empty when `state` does not hold one mode
    /// index and one phase step per island. Deterministic; cost O(islands).
    public func moves(in state: ArchipelagoSettings) -> [Move] {
        let count: Int = level.islands.count
        guard state.modes.count == count, state.steps.count == count else { return [] }
        var result: [Move] = []
        for (index, island) in level.islands.enumerated() {
            if island.modes.count > 1 {
                result.append(Move(island: index, phase: false, by: -1))
                result.append(Move(island: index, phase: false, by: 1))
            }
            if island.steps > 1 {
                result.append(Move(island: index, phase: true, by: -1))
                result.append(Move(island: index, phase: true, by: 1))
            }
        }
        return result
    }

    /// The settings after `move`: the island's mode index or phase step moves one place round its list or ring,
    /// wrapping both ways. Nil only for a move off the listed moves or a state that is not a valid setting: `state`
    /// does not hold one in-range mode index and phase step per island, the island is unknown, the control is fixed
    /// (one mode, or one step), or `by` is not ±1 (the play's refusals of a tune, the budget aside). Exact; cost
    /// O(islands).
    public func apply(_ move: Move, to state: ArchipelagoSettings) -> ArchipelagoSettings? {
        guard isValid(state) else { return nil }
        guard move.island >= 0 && move.island < level.islands.count else { return nil }
        let island: ArchipelagoIsland = level.islands[move.island]
        let count: Int = move.phase ? island.steps : island.modes.count
        guard count > 1, move.by == 1 || move.by == -1 else { return nil }
        var modes: [Int] = state.modes
        var steps: [Int] = state.steps
        if move.phase {
            steps[move.island] = HarmonicArchipelagoPlay.wrapped(steps[move.island] + move.by, count: count)
        } else {
            modes[move.island] = HarmonicArchipelagoPlay.wrapped(modes[move.island] + move.by, count: count)
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// Whether `state` solves the level: the field's judgement at these settings (every bridge passes its stones in
    /// order, touches no volume and keeps the clearance at every tick 0 … 6); false when `state` is not a valid
    /// setting. The level's budget and `certifiedImpossible` flag play no part. Deterministic; cost of one judgement.
    public func isSolved(_ state: ArchipelagoSettings) -> Bool {
        guard isValid(state) else { return false }
        return HarmonicArchipelagoField.judge(level, settings: state).isSolved
    }

    /// Whether `state` holds one mode index (0 … modes − 1) and one phase step (0 … steps − 1) per island.
    private func isValid(_ state: ArchipelagoSettings) -> Bool {
        let count: Int = level.islands.count
        guard state.modes.count == count, state.steps.count == count else { return false }
        for (index, island) in level.islands.enumerated() {
            if state.modes[index] < 0 || state.modes[index] >= island.modes.count { return false }
            if state.steps[index] < 0 || state.steps[index] >= island.steps { return false }
        }
        return true
    }
}
