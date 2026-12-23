// InterferenceOrchardPuzzle — feature R03-G15-01 T-R03G1501-015 (agent C) (FR-R03G1501-010; User Story 5;
// SC-R03G1501-006; contracts/interference-orchard-core.md). Interference Orchard expressed as a puzzle contract
// (`PuzzleRules`) so R03-G15-02 and R03-G15-03 can certify levels with `PuzzleValidator`: a state is the power and
// phase of every emitter (`OrchardSetting`, pinned emitters included), a move is the shared `DialTurn` of one dial
// (control 2k for emitter k's power dial, 2k + 1 for its phase dial; no game type of its own), the moves of a state are
// `InterferenceOrchardField.turns` (each turnable emitter in order, power before phase, +1 before −1, a power turn past
// a stop left out, so the list depends on the state), `apply` forwards to `InterferenceOrchardField.turned`, the one
// turn rule the play also uses, so it returns nil exactly where a play turn of that dial is refused for its dial (no
// such emitter, pinned, a power stop), and a state is solved exactly when `InterferenceOrchardField.judge` says
// `solved` (so never on a level marked `certifiedImpossible`). The rules carry no budget, ticks, outcome, undo or redo:
// those belong to the play, and a move here is exactly a play turn. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Interference Orchard level as a puzzle contract.
public struct InterferenceOrchardPuzzle: PuzzleRules {
    /// The power and phase of every emitter, in emitter order.
    public typealias State = OrchardSetting

    /// One step of one emitter dial (control 2k: emitter k's power, 2k + 1: its phase; direction +1 or −1): the
    /// shared VisualCoreMath dial step.
    public typealias Move = DialTurn

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g15-interference-orchard"

    /// The level whose emitters, pins, spots and thresholds decide the results.
    public let level: InterferenceOrchardLevel

    /// The rules of `level`. Cost O(1).
    public init(level: InterferenceOrchardLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(emitters).
    public var start: OrchardSetting { level.startSetting }

    /// The dial steps allowed in `state` (``InterferenceOrchardField/turns(_:_:)``): per turnable emitter k in order,
    /// power +1, power −1, phase +1, phase −1 (controls 2k and 2k + 1), a power step past 0 or 3 left out.
    /// Deterministic; cost O(emitters).
    public func moves(in state: OrchardSetting) -> [DialTurn] {
        InterferenceOrchardField.turns(level, state)
    }

    /// The setting after `move` (``InterferenceOrchardField/turned(_:_:_:)``: one power step, or one phase step
    /// wrapping 11 ↔ 0), or nil exactly where that step is not allowed: a control of no emitter of the level, a pinned
    /// emitter or a power stop. Exact; cost O(emitters).
    public func apply(_ move: DialTurn, to state: OrchardSetting) -> OrchardSetting? {
        InterferenceOrchardField.turned(level, state, move)
    }

    /// Whether `state` solves the level: ``InterferenceOrchardField/judge(_:_:)`` is `solved` (no spot scorched, every
    /// growth spot lit, every dormant spot dark; never on a `certifiedImpossible` level). Deterministic; cost one
    /// judgement (at most 4 table terms per spot over at most 12 spots).
    public func isSolved(_ state: OrchardSetting) -> Bool {
        InterferenceOrchardField.judge(level, state) == .solved
    }
}
