// NeonMosaicRoutePuzzle — feature R03-G12-01 T-R03G1201-014 (agent C) (FR-R03G1201-010; User Story 5;
// SC-R03G1201-006; spec decisions 3, 4, 6 and 8; analyze amendment I1; contracts/neon-mosaic-route-core.md). Neon
// Mosaic Route expressed as a puzzle contract (`PuzzleRules`) so R03-G12-02 and R03-G12-03 can certify levels with
// `PuzzleValidator`: a state is the hue on every open square (`MosaicArrangement`, pinned squares included), a move is
// the shared `CellPair` of two orthogonally adjacent open squares (no game type of its own), the moves of a state are
// `NeonMosaicRouteWave.swaps` (both squares unpinned, the hues different, in `CellGrid.pairs` order), `apply` forwards
// to `NeonMosaicRouteWave.swapped`, the one swap rule the play also uses, so it returns nil exactly where a play swap
// of that pair is refused for its squares or hues (not (smaller, larger), off the board, not adjacent, a wall, a
// pinned square, equal hues), and a state is solved exactly when `NeonMosaicRouteWave.judge` says `solved` (so never
// on a level marked `certifiedImpossible`). The rules carry no budget, ticks, outcome, undo or redo: those belong to
// the play, and a move here is exactly a play swap. Solutions are counted per arrangement (decision 8). Integers only;
// no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Neon Mosaic Route level as a puzzle contract.
public struct NeonMosaicRoutePuzzle: PuzzleRules {
    /// The hue on every open square, in row-major order of the open squares.
    public typealias State = MosaicArrangement

    /// One swap of two orthogonally adjacent open squares, stored (smaller, larger): the shared VisualCoreMath pair.
    public typealias Move = CellPair

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g12-neon-mosaic-route"

    /// The level whose board, pins, transfer and source decide the results.
    public let level: NeonMosaicRouteLevel

    /// The rules of `level`. Cost O(1).
    public init(level: NeonMosaicRouteLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start arrangement (the play's start). Exact; cost O(open squares).
    public var start: MosaicArrangement { level.startArrangement }

    /// The swaps allowed in `state` (``NeonMosaicRouteWave/swaps(_:_:)``): every adjacent pair of `CellGrid.pairs`
    /// order whose squares are both open and unpinned and whose hues differ. Deterministic; cost O(squares).
    public func moves(in state: MosaicArrangement) -> [CellPair] {
        NeonMosaicRouteWave.swaps(level, state)
    }

    /// The arrangement after swapping the two tiles of `move` (``NeonMosaicRouteWave/swapped(_:_:_:)``), or nil exactly
    /// where that swap is not allowed: a pair that is not (smaller, larger), lies outside the board, is not
    /// orthogonally adjacent, touches a wall or a pinned square, or holds equal hues. Exact; cost O(open squares).
    public func apply(_ move: CellPair, to state: MosaicArrangement) -> MosaicArrangement? {
        NeonMosaicRouteWave.swapped(level, state, move)
    }

    /// Whether `state` solves the level: ``NeonMosaicRouteWave/judge(_:_:)`` is `solved` (the wave lights every open
    /// square exactly once without a fork; never on a `certifiedImpossible` level). Deterministic; cost one judgement
    /// (at most 36 wave steps).
    public func isSolved(_ state: MosaicArrangement) -> Bool {
        NeonMosaicRouteWave.judge(level, state) == .solved
    }
}
