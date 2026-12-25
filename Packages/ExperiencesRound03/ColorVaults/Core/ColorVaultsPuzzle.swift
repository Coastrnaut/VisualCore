// ColorVaultsPuzzle — feature R03-G16-01 T-R03G1601-015 (agent C) (FR-R03G1601-010; User Story 5; SC-R03G1601-006;
// contracts/color-vaults-core.md). Color Vaults expressed as a puzzle contract (`PuzzleRules`) so R03-G16-02 and
// R03-G16-03 can certify levels with `PuzzleValidator`: a state is the shift of every gate (`VaultSetting`, pinned
// gates and the outer vault's 0 included), a move is the shared `DialTurn` of one gate (control = the chamber index of
// the gate, 1 … n − 1; no game type of its own), the moves of a state are `ColorVaultsField.turns` (each turnable gate
// in chamber order, +1 before −1; no gate dial stops, so the list is the same in every state), `apply` forwards to
// `ColorVaultsField.turned`, the one turn rule the play also uses, so it returns nil exactly where a play turn of that
// gate is refused for its gate (no such gate, the outer vault, pinned), and a state is solved exactly when
// `ColorVaultsField.judge` says `solved` (so never on a level marked `certifiedImpossible`). The rules carry no budget,
// ticks, outcome, undo or redo: those belong to the play, and a move here is exactly a play turn. Integers only; no
// clock, no random source.
// R03-G16-02 T-R03G1602-002 (lead) adds the board rule `isBoard` in an extension (clarify Q4, research S3,
// FR-R03G1602-007); the rules above are unchanged.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Color Vaults level as a puzzle contract.
public struct ColorVaultsPuzzle: PuzzleRules {
    /// The shift of every gate, one per chamber in stored order (entry 0, the outer vault, is always 0).
    public typealias State = VaultSetting

    /// One hue step of one gate (control k: the gate into chamber k, 1 … n − 1; direction +1 or −1): the shared
    /// VisualCoreMath dial step.
    public typealias Move = DialTurn

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g16-color-vaults"

    /// The level whose nest, shifts, filters, pins and targets decide the results.
    public let level: ColorVaultsLevel

    /// The rules of `level`. Cost O(1).
    public init(level: ColorVaultsLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(chambers).
    public var start: VaultSetting { level.startSetting }

    /// The gate steps allowed in `state` (``ColorVaultsField/turns(_:_:)``): per turnable gate k in chamber order,
    /// (k, +1) then (k, −1); 2 to 8 moves. Deterministic; cost O(chambers).
    public func moves(in state: VaultSetting) -> [DialTurn] {
        ColorVaultsField.turns(level, state)
    }

    /// The setting after `move` (``ColorVaultsField/turned(_:_:_:)``: one shift step wrapping 11 ↔ 0), or nil exactly
    /// where that step is not allowed: a control of no chamber 1 … n − 1 of the level (the outer vault included) or a
    /// pinned gate. Exact; cost O(chambers).
    public func apply(_ move: DialTurn, to state: VaultSetting) -> VaultSetting? {
        ColorVaultsField.turned(level, state, move)
    }

    /// Whether `state` solves the level: ``ColorVaultsField/judge(_:_:)`` is `solved` (every hue target lit with its
    /// hue, every dark target dark, no two lit neighbours of equal hue; never on a `certifiedImpossible` level).
    /// Deterministic; cost one judgement (at most 12 chambers and 21 wall pairs).
    public func isSolved(_ state: VaultSetting) -> Bool {
        ColorVaultsField.judge(level, state) == .solved
    }
}

extension ColorVaultsPuzzle {
    /// Whether `state` is a setting the player can hold (R03-G16-02 clarify Q4, research S3): exactly one shift per
    /// chamber (the count equals `level.parents.count`), every shift 0 … 11, shift 0 for the outer vault (chamber 0)
    /// and every pinned gate at its level shift. Unlike the field's lenient reading, a short or long setting is not a
    /// board. The level's start setting and every setting ``apply(_:to:)`` reaches from it are boards.
    ///
    /// Cost: O(chambers + pinned). Deterministic; never traps.
    public func isBoard(_ state: VaultSetting) -> Bool {
        guard state.shifts.count == level.parents.count, state.shifts.first == 0 else { return false }
        for shift in state.shifts where shift < 0 || shift >= ColorVaultsField.domainSize { return false }
        for gate in level.pinned where state.shifts[gate] != level.shifts[gate] { return false }
        return true
    }
}
