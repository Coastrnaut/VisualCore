// SpectrumGardenPuzzle — feature R03-G13-01 T-R03G1301-015 (agent C) (FR-R03G1301-010; User Story 5;
// SC-R03G1301-006; analyze amendments I2 and U1; contracts/spectrum-garden-core.md). Spectrum Garden expressed as a
// puzzle contract (`PuzzleRules`) so R03-G13-02 and R03-G13-03 can certify levels with `PuzzleValidator`: a state is
// the hue of every lamp (`GardenSetting`, pinned lamps included), a move is the shared `DialTurn` of one lamp bed
// (no game type of its own), the moves of every state are `SpectrumGardenLight.turns` (turnable lamps row-major, +1
// before −1: a dial always turns, so the list does not depend on the state), `apply` forwards to
// `SpectrumGardenLight.turned`, the one turn rule the play also uses, so it returns nil exactly where a play turn of
// that lamp is refused for its lamp (not a lamp, pinned), and a state is solved exactly when
// `SpectrumGardenLight.judge` says `solved` (so never on a level marked `certifiedImpossible`). The rules carry no
// budget, ticks, outcome, undo or redo: those belong to the play (analyze amendment I2), and a move here is exactly a
// play turn. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Spectrum Garden level as a puzzle contract.
public struct SpectrumGardenPuzzle: PuzzleRules {
    /// The hue of every lamp, in lamp order.
    public typealias State = GardenSetting

    /// One step of one lamp dial (control = lamp bed, direction +1 or −1): the shared VisualCoreMath dial step.
    public typealias Move = DialTurn

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g13-spectrum-garden"

    /// The level whose garden, pins, panes, blooms and pattern decide the results.
    public let level: SpectrumGardenLevel

    /// The rules of `level`. Cost O(1).
    public init(level: SpectrumGardenLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(lamps).
    public var start: GardenSetting { level.startSetting }

    /// The dial steps allowed in `state` (``SpectrumGardenLight/turns(_:)``): every turnable lamp in row-major order,
    /// +1 before −1, the same in every state. Deterministic; cost O(lamps).
    public func moves(in state: GardenSetting) -> [DialTurn] {
        SpectrumGardenLight.turns(level)
    }

    /// The setting after `move` (``SpectrumGardenLight/turned(_:_:_:)``: the lamp's hue one step round the ring), or
    /// nil exactly where that step is not allowed: a control that is not a lamp bed of the level or a pinned lamp.
    /// Exact; cost O(lamps).
    public func apply(_ move: DialTurn, to state: GardenSetting) -> GardenSetting? {
        SpectrumGardenLight.turned(level, state, move)
    }

    /// Whether `state` solves the level: ``SpectrumGardenLight/judge(_:_:)`` is `solved` (every marked flower blooms
    /// and every other flower stays closed; never on a `certifiedImpossible` level). Deterministic; cost one judgement,
    /// O(beds + panes).
    public func isSolved(_ state: GardenSetting) -> Bool {
        SpectrumGardenLight.judge(level, state) == .solved
    }
}
