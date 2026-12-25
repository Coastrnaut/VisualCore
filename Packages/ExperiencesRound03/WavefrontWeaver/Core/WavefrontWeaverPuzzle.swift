// WavefrontWeaverPuzzle — feature R03-G18-01 T-R03G1801-014 (agent C) (FR-R03G1801-010; User Story 5;
// SC-R03G1801-006; contracts/wavefront-weaver-core.md). Wavefront Weaver expressed as a puzzle contract
// (`PuzzleRules`) so R03-G18-02 and R03-G18-03 can certify levels with `PuzzleValidator`: a state is the cell and
// phase of every source (`WeaveState`, anchored and locked sources included), a move is a `WeaveMove` (one source one
// cell along a `LatticeAxis`, or the shared `DialTurn` of one source's phase dial, control = the source index), the
// moves of a state are `WavefrontWeaverField.moves` (per source in order: its free axis moves in `LatticeAxis` order
// if movable, then +1 and −1 if tunable), `apply` forwards to `WavefrontWeaverField.applied`, the one transition rule
// the play also uses, so it returns nil exactly where a play move or turn of that source is refused for its source,
// its axis or its cell (no such source, anchored, locked, rock, another source, outside the lattice), and a state is
// solved exactly when `WavefrontWeaverField.physicalJudge` says `woven` (the physical field; `certifiedImpossible` is
// a claim the search must confirm, not a rule). The rules carry no budget, ticks, outcome, undo or redo: those belong
// to the play, and a move here is exactly a play move or turn. Integers only; no clock, no random source.
// R03-G18-02 T-R03G1802-002 (lead) adds the board rule `isBoard` (clarify Q4), additively in an extension.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Wavefront Weaver level as a puzzle contract.
public struct WavefrontWeaverPuzzle: PuzzleRules {
    /// The cell and phase of every source, one each per source in stored order.
    public typealias State = WeaveState

    /// One source moved one cell along an axis, or one source's phase dial turned by +1 or −1.
    public typealias Move = WeaveMove

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g18-wavefront-weaver"

    /// The level whose lattice, sources, anchors, locks, rocks, targets and forbidden cells decide the results.
    public let level: WavefrontWeaverLevel

    /// The rules of `level`. Cost O(1).
    public init(level: WavefrontWeaverLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start state (the play's start). Exact; cost O(sources).
    public var start: WeaveState { level.startState }

    /// The moves allowed in `state` (``WavefrontWeaverField/moves(_:_:)``): per source k in order, each axis in
    /// `LatticeAxis` order whose target cell is free if k is movable, then (k, +1) and (k, −1) if k is tunable; at most
    /// 4 · (6 + 2) = 32 moves. Deterministic; cost O(sources²).
    public func moves(in state: WeaveState) -> [WeaveMove] {
        WavefrontWeaverField.moves(level, state)
    }

    /// The state after `move` (``WavefrontWeaverField/applied(_:_:_:)``: one cell along the axis, or one twelfth
    /// round the dial, wrapping 11 ↔ 0), or nil exactly where `move` is not among ``moves(in:)``: a source index of no
    /// source 0 … n − 1, an anchored source's move, a locked source's turn, or a move into a rock, onto another source
    /// or out of the lattice. Exact; cost O(sources²).
    public func apply(_ move: WeaveMove, to state: WeaveState) -> WeaveState? {
        WavefrontWeaverField.applied(level, state, move)
    }

    /// Whether `state` weaves the contour: ``WavefrontWeaverField/physicalJudge(_:_:)`` is `woven` (every target a
    /// bright node, no forbidden cell one). Deterministic; cost one judgement (at most 16 marked cells of at most 4
    /// arrivals each).
    public func isSolved(_ state: WeaveState) -> Bool {
        WavefrontWeaverField.physicalJudge(level, state) == .woven
    }
}

extension WavefrontWeaverPuzzle {
    /// Whether `state` is a board of the level, a state the solver may start from: one position and one phase per
    /// source, every position inside the lattice, on no rock and distinct from the others, every phase 0 … 11, every
    /// anchored source on its start cell and every locked source at its start phase. Every state reachable from the
    /// start by ``apply(_:to:)`` is a board. Exact; cost O(sources² + sources · rocks). Never traps.
    public func isBoard(_ state: WeaveState) -> Bool {
        let count: Int = level.sourceCells.count
        guard state.positions.count == count, state.phases.count == count else { return false }
        let start: WeaveState = level.startState
        for source in 0..<count {
            let cell: GridPoint = state.positions[source]
            guard level.cellIndex(cell) != nil, !level.isRock(cell) else { return false }
            for other in 0..<source where state.positions[other] == cell { return false }
            let phase: Int = state.phases[source]
            guard phase >= 0, phase < WavefrontWeaverLevel.steps else { return false }
            if level.anchored.contains(source), cell != start.positions[source] { return false }
            if level.locked.contains(source), phase != start.phases[source] { return false }
        }
        return true
    }
}
