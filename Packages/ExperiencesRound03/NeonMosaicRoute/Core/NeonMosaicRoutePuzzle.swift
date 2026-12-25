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

// R03-G12-02 T-R03G1202-005 (agent B) (FR-R03G1202-007; specify clarification 10;
// contracts/neon-mosaic-route-solver.md): the board rule, additive.
extension NeonMosaicRoutePuzzle {
    /// Whether `state` is an arrangement the player can hold: one hue per open square, every pinned square at its
    /// level hue, and the movable squares' hues (in ``NeonMosaicRouteWave/variables(_:)`` order) all in
    /// ``NeonMosaicRouteWave/domain(_:)`` and giving back the same arrangement through
    /// ``NeonMosaicRouteWave/arrangement(_:values:)`` (so the movable hues are a permutation of the level's movable
    /// multiset). The level's start arrangement is a board, and a swap the puzzle applies keeps a board a board.
    ///
    /// Range: any arrangement; false for one of another length than the open squares. O(squares log squares).
    /// Deterministic; never traps.
    public func isBoard(_ state: MosaicArrangement) -> Bool {
        guard let values = boardValues(state) else { return false }
        return NeonMosaicRouteWave.arrangement(level, values: values) == state
    }

    /// The search value vector of `state`: for each variable (``NeonMosaicRouteWave/variables(_:)`` order) the index
    /// of its hue in ``NeonMosaicRouteWave/domain(_:)``; nil when `state` does not hold one hue per open square, a
    /// pinned square is away from its level hue, or a movable hue lies outside the domain. The vector of a board is
    /// the full prefix the backtracking search judges for that arrangement. O(squares · (walls + domain)).
    /// Deterministic; never traps.
    func boardValues(_ state: MosaicArrangement) -> [Int]? {
        guard state.hues.count == level.hues.count else { return nil }
        let open: [Int] = level.openSquares
        for index in 0..<open.count where level.pinned.contains(open[index]) {
            if state.hues[index] != level.hues[index] { return nil }
        }
        let options: [Int] = NeonMosaicRouteWave.domain(level)
        var values: [Int] = []
        for square in NeonMosaicRouteWave.variables(level) {
            guard let index = level.openIndex(of: square),
                  let value = options.firstIndex(of: state.hues[index]) else { return nil }
            values.append(value)
        }
        return values
    }
}
