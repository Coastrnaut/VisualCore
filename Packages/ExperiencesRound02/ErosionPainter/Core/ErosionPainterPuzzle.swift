// ErosionPainterPuzzle — feature 521 (R02-G23-01) T-R02G2301-005 (FR-R02G2301-011; research R14). Erosion Painter
// expressed as an R02-F23 puzzle contract so R02-G23-02 can certify levels with `PuzzleValidator`: a state is a
// `Position` (the arrangement — the height edits and the placed clouds — and the actions spent), a move is an
// `ErosionPainterAction` arrangement action (raise, lower, spillway, rain, clearRain; never the run), and a state is
// solved when the predicted run wins (`ErosionPainterErosion.report(level, arrangement:).wins`). While actions are left
// the legal moves are, in exactly this order: `raise(cell)` for the editable cells in ascending (row, column), then
// `lower(cell)` for the editable cells likewise, then `spillway(cell)` likewise, then `rain(cell)` for every board cell
// in ascending (row, column), then `clearRain(cell)` for the placed clouds in ascending (row, column) — each skipping
// the moves the play would refuse (a raise above the ceiling or without reserve, a lower or spillway below the floor,
// rain on an outlet, on a fixed or placed cloud or with the cloud count at its limit). With the budget spent nothing is
// legal. A move list holds at most 3 · E + W · H + 6 ≤ 4 · W · H + 6 moves (E editable cells, at most 6 placed
// clouds), so R02-G23-02's fairness budget passes a maxBranching of at least 4 · W · H + 6. Applying a move uses
// `ErosionPainterPlay.changed(_:_:by:)`, the action rules of data-model.md (the `.action` refusals, checked after the play's stage and
// fingerprint checks and before its budget check), so a move is legal here exactly when the play accepts it in
// `playing` with actions left, and both produce the same arrangement; a move the play would refuse, or the run, is
// refused (nil). The rules carry no stage, fingerprints, report, failure, records, undo or redo: those belong to the
// play. Integers only; no clock, no random source. Modelled on `MyceliumArchitectPuzzle` (feature 511).
// Feature 522 (R02-G23-02) T-R02G2302-002 (FR-R02G2302-009): with rain sites the rain candidates are the rain sites in
// ascending (row, column) instead of every board cell, so the play's "not a rain site" rule never has to refuse one.
import VisualCoreSimulation

/// The pure rules of one Erosion Painter level as an R02-F23 puzzle contract.
public struct ErosionPainterPuzzle: PuzzleRules {
    /// A position of an Erosion Painter play as the rules see it: the arrangement and the actions spent.
    public struct Position: Hashable, Codable, Sendable {
        /// The arrangement: the height edits and the placed clouds.
        public let arrangement: ErosionPainterArrangement
        /// The actions spent, 0 … the level's budget.
        public let actionsSpent: Int

        /// A position of the given values (not checked).
        public init(arrangement: ErosionPainterArrangement, actionsSpent: Int) {
            self.arrangement = arrangement
            self.actionsSpent = actionsSpent
        }
    }

    /// A position: the arrangement and the actions spent.
    public typealias State = Position
    /// A player action: a raise, lower, spillway, rain or clearRain (the run is never a legal move).
    public typealias Move = ErosionPainterAction

    /// The level whose board, limits, erosion law and budget decide the results.
    public let level: ErosionPainterLevel

    /// The rules of `level`.
    public init(level: ErosionPainterLevel) {
        self.level = level
    }

    /// The family's id, stored in every certified level.
    public var rulesID: String { "r02-g23-erosion-painter" }

    /// The start position: the level's starting arrangement (no edits, no clouds), no action spent.
    public var initialState: Position {
        Position(arrangement: level.start, actionsSpent: 0)
    }

    /// Whether `state` can take an arrangement action: an action left.
    func isOpen(_ state: Position) -> Bool {
        state.actionsSpent >= 0 && state.actionsSpent < level.budget
    }

    /// Every arrangement action of `arrangement` in the order of research R14, legal or not: raises on the editable
    /// cells in ascending (row, column), lowers likewise, spillways likewise, rains on every board cell (or every rain
    /// site, feature 522) in ascending (row, column), clearRains of the placed clouds in ascending (row, column).
    func candidates(_ arrangement: ErosionPainterArrangement) -> [ErosionPainterAction] {
        var result: [ErosionPainterAction] = []
        let editable: [ErosionPainterCell] = level.editable.sorted()
        for cell in editable { result.append(.raise(cell)) }
        for cell in editable { result.append(.lower(cell)) }
        for cell in editable { result.append(.spillway(cell)) }
        if let sites = level.rainSites {
            for cell in sites { result.append(.rain(cell)) }
        } else {
            for row in 0..<level.height {
                for column in 0..<level.width { result.append(.rain(ErosionPainterCell(column: column, row: row))) }
            }
        }
        for cell in arrangement.clouds.sorted() { result.append(.clearRain(cell)) }
        return result
    }

    /// The legal moves: none with the budget spent; otherwise every arrangement action the play would accept, in the
    /// order of research R14 (raises, lowers and spillways on editable cells ascending, rains ascending, clearRains
    /// ascending), at most 4 · W · H + 6.
    public func moves(in state: Position) -> [ErosionPainterAction] {
        guard isOpen(state) else { return [] }
        var result: [ErosionPainterAction] = []
        for move in candidates(state.arrangement) {
            if (try? ErosionPainterPlay.changed(level, state.arrangement, by: move)) != nil { result.append(move) }
        }
        return result
    }

    /// The position after `move`, or nil when the play would refuse it: the edit or cloud is changed and 1 action is
    /// spent. Refused: the run, a raise, lower or spillway on a cell off the board or not editable, a raise above the
    /// ceiling or without reserve, a lower or spillway below the floor, rain off the board, on an outlet, on a fixed or
    /// placed cloud or with the cloud count at its limit, a clearRain without a placed cloud, no action left.
    public func apply(_ move: ErosionPainterAction, to state: Position) -> Position? {
        guard isOpen(state) else { return nil }
        if case .run = move { return nil }
        guard let next = try? ErosionPainterPlay.changed(level, state.arrangement, by: move) else { return nil }
        return Position(arrangement: next, actionsSpent: state.actionsSpent + 1)
    }

    /// Whether a run from `state` would win: the predicted erosion report of its arrangement has no failure.
    public func isSolved(_ state: Position) -> Bool {
        ErosionPainterErosion.report(level, arrangement: state.arrangement).wins
    }
}
