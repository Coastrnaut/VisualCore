// CrystalQuarryPuzzle — feature 531 (R02-G24-01) T-R02G2401-005 (research R15). Crystal Quarry expressed as an
// R02-F23 puzzle contract so R02-G24-02 can certify levels with `PuzzleValidator`: a state is a `Position` (the plan —
// the splits in plan order and the lifted piece names — and the actions spent), a move is a `CrystalQuarryMove`, a
// planning step with its plane named (`split(cell, plane)` or `lift(cell)`; never select, rotate, unsplit, unlift or
// the commit), and a state is solved when the predicted commit wins (`CrystalQuarryRock.report(level, plan:).wins`).
// While actions are left the legal moves are, in exactly this order: `split(piece, plane)` for each plane of the
// cleavage set in ascending (direction, offset) and, within a plane, each piece of the current plan in ascending name
// (row, column); then `lift(piece)` for each piece in ascending name — each skipping the moves the play would refuse
// (a split of a bedrock or lifted piece, a repeated split or one with an empty side; a lift of a bedrock piece or a
// piece already lifted). With the budget spent nothing is legal. `unsplit` and `unlift` are not moves: a plan they
// reach is reachable with fewer actions without them. Pieces are at most 12 + 24 = 36 and planes at most 16, so a move
// list holds at most 16 · 36 + 36 = 612 moves and R02-G24-02's fairness budget passes a maxBranching of at least 612.
// Applying a move uses `CrystalQuarryPlay.changed(_:plan:selected:by:)` with the move's plane as the selection, the
// action rules the play checks after its stage and fingerprint checks and before its budget check, so a move
// `split(cell, plane)` is legal here exactly when the play, in `playing` with actions left and `plane` selected,
// accepts `split(cell)`, a move `lift(cell)` exactly when it accepts `lift(cell)`, and both produce the same plan; a
// split naming a plane outside the cleavage set is refused (the play cannot select it). The rules carry no stage,
// selection, fingerprints, report, failure, records, undo or redo: those belong to the play. Integers only; no clock,
// no random source. Modelled on `ErosionPainterPuzzle` (feature 521).
import VisualCoreSimulation

/// A planning step of Crystal Quarry as a puzzle move: a split with its cleavage plane named, or a lift.
public enum CrystalQuarryMove: Sendable, Hashable, Codable {
    /// Splits the piece holding the cell by the plane (the play's `select(plane)` when needed, then `split(cell)`).
    case split(CrystalQuarryCell, CrystalQuarryPlane)
    /// Lifts the piece holding the cell (the play's `lift(cell)`).
    case lift(CrystalQuarryCell)
}

/// The pure rules of one Crystal Quarry level as an R02-F23 puzzle contract.
public struct CrystalQuarryPuzzle: PuzzleRules {
    /// A position of a Crystal Quarry play as the rules see it: the plan and the actions spent.
    public struct Position: Hashable, Codable, Sendable {
        /// The plan: the splits in plan order and the lifted piece names, ascending.
        public let plan: CrystalQuarryPlan
        /// The actions spent, 0 … the level's budget.
        public let actionsSpent: Int

        /// A position of the given values (not checked).
        public init(plan: CrystalQuarryPlan, actionsSpent: Int) {
            self.plan = plan
            self.actionsSpent = actionsSpent
        }
    }

    /// A position: the plan and the actions spent.
    public typealias State = Position
    /// A planning step: a split with its plane named, or a lift.
    public typealias Move = CrystalQuarryMove

    /// The level whose lattice, cleavage set, energy, gems and budget decide the results.
    public let level: CrystalQuarryLevel

    /// The rules of `level`.
    public init(level: CrystalQuarryLevel) {
        self.level = level
    }

    /// The family's id, stored in every certified level.
    public var rulesID: String { "r02-g24-crystal-quarry" }

    /// The start position: the level's starting plan (no splits, no lifts), no action spent.
    public var initialState: Position {
        Position(plan: level.start, actionsSpent: 0)
    }

    /// Whether `state` can take a planning step: an action left.
    func isOpen(_ state: Position) -> Bool {
        state.actionsSpent >= 0 && state.actionsSpent < level.budget
    }

    /// The names of the pieces of `plan` (after its splits), ascending by (row, column).
    func pieceNames(_ plan: CrystalQuarryPlan) -> [CrystalQuarryCell] {
        let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
        var names: Set<CrystalQuarryCell> = []
        for line in pieces {
            for name in line { names.insert(name) }
        }
        return names.sorted()
    }

    /// Every planning step of `plan` in the order of research R15, legal or not: for each plane of the cleavage set
    /// in ascending order a split of each piece in ascending name, then a lift of each piece in ascending name.
    func candidates(_ plan: CrystalQuarryPlan) -> [CrystalQuarryMove] {
        let names: [CrystalQuarryCell] = pieceNames(plan)
        let planes: [CrystalQuarryPlane] = level.planes.sorted()
        var result: [CrystalQuarryMove] = []
        for plane in planes {
            for name in names { result.append(.split(name, plane)) }
        }
        for name in names { result.append(.lift(name)) }
        return result
    }

    /// The play action a move stands for: `split(cell)` (with the move's plane selected) or `lift(cell)`.
    static func action(_ move: CrystalQuarryMove) -> CrystalQuarryAction {
        switch move {
        case .split(let cell, _): .split(cell)
        case .lift(let cell): .lift(cell)
        }
    }

    /// The plan after `move` on `plan`, or nil when the play would refuse it (ignoring stage and budget): the play's
    /// `changed(_:plan:selected:by:)` with the move's plane selected for a split (a plane outside the cleavage set is
    /// refused, as the play cannot select it) and the level's first plane for a lift (a lift ignores the selection).
    func changed(_ plan: CrystalQuarryPlan, by move: CrystalQuarryMove) -> CrystalQuarryPlan? {
        let selected: CrystalQuarryPlane
        switch move {
        case .split(_, let plane):
            guard level.planes.contains(plane) else { return nil }
            selected = plane
        case .lift:
            selected = level.planes[0]
        }
        let next: (plan: CrystalQuarryPlan, selected: CrystalQuarryPlane)? =
            try? CrystalQuarryPlay.changed(level, plan: plan, selected: selected, by: Self.action(move))
        return next?.plan
    }

    /// The legal moves: none with the budget spent; otherwise every split and lift the play would accept, in the
    /// order of research R15 (splits plane by plane ascending, pieces by name within a plane, then lifts by piece
    /// name), at most 612.
    public func moves(in state: Position) -> [CrystalQuarryMove] {
        guard isOpen(state) else { return [] }
        var result: [CrystalQuarryMove] = []
        for move in candidates(state.plan) where changed(state.plan, by: move) != nil {
            result.append(move)
        }
        return result
    }

    /// The position after `move`, or nil when the play would refuse it: the split is appended to the plan or the
    /// lifted piece added, and 1 action is spent. Refused: a cell off the lattice, a split by a plane outside the
    /// cleavage set, a split or lift of a bedrock or lifted piece, a repeated split, a split leaving a side empty, no
    /// action left. The actions spent grow as the play's `spends(_:)` counts the move's action (one for a split or a
    /// lift).
    public func apply(_ move: CrystalQuarryMove, to state: Position) -> Position? {
        guard isOpen(state) else { return nil }
        guard let next = changed(state.plan, by: move) else { return nil }
        let spent: Int = CrystalQuarryPlay.spends(Self.action(move)) ? 1 : 0
        return Position(plan: next, actionsSpent: state.actionsSpent + spent)
    }

    /// Whether a commit from `state` would win: the predicted commit report of its plan has no failure.
    public func isSolved(_ state: Position) -> Bool {
        CrystalQuarryRock.report(level, plan: state.plan).wins
    }
}
