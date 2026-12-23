// SurfaceSonataPuzzle — feature R03-G14-01 T-R03G1401-015 (agent C) (FR-R03G1401-010; User Story 5;
// SC-R03G1401-006; analyze amendment U1; contracts/surface-sonata-core.md). Surface Sonata expressed as a puzzle
// contract (`PuzzleRules`) so R03-G14-02 and R03-G14-03 can certify levels with `PuzzleValidator`: a state is the
// frequency and phase of every patch (`SonataSetting`, pinned patches included), a move is the shared `DialTurn` of
// one dial (control 2k for patch k's frequency dial, 2k + 1 for its phase dial; no game type of its own), the moves of
// a state are `SurfaceSonataMembrane.turns` (each turnable patch in order, frequency before phase, +1 before −1, a
// frequency turn past a stop left out, so the list depends on the state), `apply` forwards to
// `SurfaceSonataMembrane.turned`, the one turn rule the play also uses, so it returns nil exactly where a play turn of
// that dial is refused for its dial (no such patch, pinned, a frequency stop), and a state is solved exactly when
// `SurfaceSonataMembrane.judge` says `solved` (so never on a level marked `certifiedImpossible`). The rules carry no
// budget, ticks, outcome, undo or redo: those belong to the play, and a move here is exactly a play turn. Integers
// only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Surface Sonata level as a puzzle contract.
public struct SurfaceSonataPuzzle: PuzzleRules {
    /// The frequency and phase of every patch, in patch order.
    public typealias State = SonataSetting

    /// One step of one patch dial (control 2k: patch k's frequency, 2k + 1: its phase; direction +1 or −1): the
    /// shared VisualCoreMath dial step.
    public typealias Move = DialTurn

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g14-surface-sonata"

    /// The level whose patches, pins, beads and cradles decide the results.
    public let level: SurfaceSonataLevel

    /// The rules of `level`. Cost O(1).
    public init(level: SurfaceSonataLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(patches).
    public var start: SonataSetting { level.startSetting }

    /// The dial steps allowed in `state` (``SurfaceSonataMembrane/turns(_:_:)``): per turnable patch k in order,
    /// frequency +1, frequency −1, phase +1, phase −1 (controls 2k and 2k + 1), a frequency step past 1 or 4 left out.
    /// Deterministic; cost O(patches).
    public func moves(in state: SonataSetting) -> [DialTurn] {
        SurfaceSonataMembrane.turns(level, state)
    }

    /// The setting after `move` (``SurfaceSonataMembrane/turned(_:_:_:)``: one frequency step, or one phase step
    /// wrapping 11 ↔ 0), or nil exactly where that step is not allowed: a control of no patch of the level, a pinned
    /// patch or a frequency stop. Exact; cost O(patches).
    public func apply(_ move: DialTurn, to state: SonataSetting) -> SonataSetting? {
        SurfaceSonataMembrane.turned(level, state, move)
    }

    /// Whether `state` solves the level: ``SurfaceSonataMembrane/judge(_:_:)`` is `solved` (every bead rests in its
    /// cradle, no two share a rest, none teeters; never on a `certifiedImpossible` level). Deterministic; cost one
    /// judgement (24 samples, at most 4 beads of at most 23 steps).
    public func isSolved(_ state: SonataSetting) -> Bool {
        SurfaceSonataMembrane.judge(level, state) == .solved
    }
}
