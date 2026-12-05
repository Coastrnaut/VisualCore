// ColorAlchemySpiresSolver — feature R03-G05-02 T-R03G0502-008 (agent B) (FR-R03G0502-001 … 006, 008, 011, 012;
// SC-R03G0502-001 … 003; clarifications 1 … 6 and second-pass clarifications 1, 2, 4, 5; research D1 … D3, D5, D6,
// D9; contract specs/r03-g05-02-deterministic-solver-proof-and-repl/contracts/color-alchemy-spires-solver.md). The
// exact, budgeted solver of a Color Alchemy Spires level: the stacking of fewest moves from a start, the lifts and
// places that reach it, the count of solving stackings, a refutation certificate over the shared `ProductSearch` and
// one contrasting puzzle move with the reason the judge gives for it.
//
// Validation order (FR-R03G0502-012): budget (1 … 100,000,000), then start (default the level's `startStacks`), which
// must be a board of the level (`ColorAlchemySpiresPuzzle.isBoard`, "board"); the first refusal throws
// `SpireSolverError` (reason code "r3-g05.solver") before any work.
//
// Variables (clarification 1): the plinths (`level.isBuildable`) in ascending cell order. A plinth's value is the
// `BoundedStacks` rank of its whole stack over alphabet `tray.count` and height `heights` (domain 1 + k + … + k^H,
// at most 259). Constraints (clarification 2): tray kinds 0 … K − 1, then beams K … K + B − 1 in beam order, then
// the pairs of `grid.pairs` K + B … K + B + P − 1. A tray kind holds when `ColorAlchemySpiresField.trayHolds`, a beam
// when `beamHolds`, a pair when `pairHolds`. Decision depth (second-pass clarification 1): a beam's line cells, a
// pair's two cells: 1 + the largest variable number among them that is a plinth, or 0 when none is; a tray kind 1
// when the level has a plinth, else 0. At a node with a prefix of length L the prefix board puts each assigned
// plinth's ranked stack on its cell and leaves every other plinth empty (rocks empty, fixed spires as stored); the
// tray kinds (when L ≥ their depth) and then the beams and pairs of depth exactly L are evaluated in number order, and
// the first that fails ends the branch as a dead end naming it. A board is solved exactly when every constraint holds,
// so no dead end contains a solving stacking. The internal `checkAtFullDepth` variant evaluates every constraint only
// at the full depth (plain enumeration with the same evaluators) for the tests' early-deciding-versus-plain check.
//
// Work (FR-R03G0502-005): one visited node of `ProductSearch` (the root and every single assignment); when the search
// would visit node budget + 1 the result is `undecided(work:)` with the counted nodes, never a verdict. Choice
// (clarification 3, research D5): among the solving stackings the least move distance Σ `BoundedStacks.distance`
// from the start over the plinths, then the fewest changed plinths, then the lexicographically least rank vector; the
// search reports solutions in odometer order, so keeping only strict improvements of (distance, changed) keeps the
// lexicographic minimum among ties. Moves (clarification 4, research D6): every lift first (plinths in order, each
// `BoundedStacks.edit` pops from the top down), then every place (plinths in order, the edit's pushes bottom up). A
// best stacking at distance 0 (the start solves) gives `trivial` with no moves; the whole search still runs, so the
// count, work and certificate are those of the whole space. The certificate is the search's refutation when it holds
// at most 65,536 entries, else nil; counts saturate at 2⁶² inside `ProductSearch`. The target is judged again with
// `ColorAlchemySpiresPuzzle.isSolved`; should it not solve, the solver answers `undecided(work:)` with the work spent
// rather than a witness it cannot back (this cannot happen while the evaluators decompose the judge). Contrast
// (clarification 6, research D9): the first move of `ColorAlchemySpiresField.moves(level)` that `apply` accepts from
// the target and whose board the judge does not solve, with the judge's reason; nil (noContrast) when every accepted
// move still solves. The contrast judgements are not counted as work. The level's move budget and
// `certifiedImpossible` flag are not read. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// A refused solve request; nothing was computed.
public enum SpireSolverError: Error, Sendable, Equatable {
    /// The work budget is outside 1 … ``ColorAlchemySpiresSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start stacks are refused: "board" when they are not a board of the level
    /// (`ColorAlchemySpiresPuzzle.isBoard`: wrong cell count, a changed rock or fixed spire, a kind out of range, a
    /// stack above the height or an overdrawn kind).
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g05.solver". Cost: O(1).
    public var reasonCode: String { "r3-g05.solver" }
}

/// A puzzle move from a witness target that breaks the solution, and the reason the judge gives for its board.
public struct SpireContrast: Sendable, Equatable {
    /// The puzzle move from the target (one of ``ColorAlchemySpiresField/moves(_:)``), accepted by
    /// ``ColorAlchemySpiresField/apply(_:to:in:)``.
    public let move: SpireMove
    /// ``ColorAlchemySpiresField/judge(_:stacks:)``'s reason for the moved board (the play's `blocked` reason on a
    /// commit while moves remain).
    public let reason: SpireBlock

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: SpireMove, reason: SpireBlock) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level is solvable from a start: the stacking of fewest moves, the moves that reach it, what the
/// search counted and the certificate of the whole space.
public struct SpireWitness: Sendable, Equatable {
    /// The solving stacking of least move distance from the start (fewest changed plinths, then the lexicographically
    /// least rank vector on a tie); rocks empty, fixed spires as stored.
    public let target: SpireStacks
    /// The moves from the start to the target: every lift first (plinths in ascending cell order, each from its top
    /// down to the common bottom part), then every place (plinths in ascending cell order, bottom up). Empty exactly
    /// for a trivial result.
    public let moves: [SpireMove]
    /// The number of plinths whose target stack differs from the start, 0 … plinths.
    public let changedPlinths: Int
    /// The number of solving stackings in the whole space, 1 … 2⁶² (saturating).
    public let solvingStackings: Int
    /// The visited search nodes (the root and every single assignment), 1 … the budget.
    public let work: Int
    /// The first puzzle move from the target (``ColorAlchemySpiresField/moves(_:)`` order, refused moves skipped)
    /// whose board the judge does not solve, with the judge's reason; nil when every accepted move still solves
    /// (noContrast).
    public let contrast: SpireContrast?
    /// The refutation certificate of the whole space (dead ends and solutions in odometer order); nil when it would
    /// hold more than ``ColorAlchemySpiresSolver/certificateLimit`` entries.
    public let certificate: ProductRefutation?

    /// A witness of the given values (not checked; ``ColorAlchemySpiresSolver/solve(_:start:budget:)`` produces
    /// checked ones). Exact; cost O(moves).
    public init(target: SpireStacks, moves: [SpireMove], changedPlinths: Int, solvingStackings: Int, work: Int,
                contrast: SpireContrast?, certificate: ProductRefutation?) {
        self.target = target
        self.moves = moves
        self.changedPlinths = changedPlinths
        self.solvingStackings = solvingStackings
        self.work = work
        self.contrast = contrast
        self.certificate = certificate
    }

    /// The number of moves: the least move distance from the start, Σ over the plinths of
    /// `BoundedStacks.distance(from: start, to: target)`, 0 … plinths · 2 · heights. Cost: O(1).
    public var moveCount: Int { moves.count }

    /// True when exactly one stacking solves the level (`solvingStackings` == 1). Cost: O(1).
    public var isUnique: Bool { solvingStackings == 1 }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum SpireSolverResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the solving stacking of fewest moves.
    case solved(SpireWitness)
    /// The start already solves; the witness targets the start with no moves and 0 changed plinths.
    case trivial(SpireWitness)
    /// The whole search found no solving stacking; `work` is the visited node count and `certificate` the refutation
    /// (nil past ``ColorAlchemySpiresSolver/certificateLimit`` entries).
    case unsolvable(work: Int, certificate: ProductRefutation?)
    /// No verdict: the search would visit more nodes than the budget (`work` is the counted nodes, the budget), or,
    /// never expected, the puzzle refused the target the search chose (`work` is the work spent; see the file header).
    case undecided(work: Int)
}

/// The exact, budgeted solver of Color Alchemy Spires levels (see the file header for the rules).
public enum ColorAlchemySpiresSolver {
    /// The default work budget: 1,000,000 visited search nodes.
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000 visited search nodes.
    public static let maxBudget: Int = 100_000_000
    /// The most certificate entries (dead ends plus solutions) kept: 65,536.
    public static let certificateLimit: Int = 65_536

    /// The number of constraints of `level`: one per tray kind, one per beam and one per neighbour pair of
    /// `level.grid.pairs`; 1 + 1 + 1 … 6 + 12 + 60. Cost: O(pairs). Deterministic.
    public static func constraintCount(_ level: ColorAlchemySpiresLevel) -> Int {
        level.tray.count + level.beams.count + level.grid.pairs.count
    }

    /// The decision depth of every constraint in solver numbering (tray kinds, beams, then grid pairs): a tray kind 1
    /// when the level has a plinth (checked at every depth ≥ 1), else 0; a beam or pair 1 + the largest variable
    /// number among its line's or its two cells that are plinths, or 0 when none is. Values 0 … plinths (at most 36).
    ///
    /// Cost: O(cells + beams · 6 + pairs). Deterministic; depends only on the level.
    public static func decisionDepths(_ level: ColorAlchemySpiresLevel) -> [Int] {
        let numbers: [Int] = variableNumbers(level)
        let anyPlinth: Bool = numbers.contains { $0 >= 0 }
        var result: [Int] = Array(repeating: anyPlinth ? 1 : 0, count: level.tray.count)
        for beam in level.beams {
            let line: [Int] = beam.axis == .row ? level.grid.rowCells(beam.index) : level.grid.columnCells(beam.index)
            result.append(depth(of: line, numbers: numbers))
        }
        for pair in level.grid.pairs {
            result.append(depth(of: [pair.first, pair.second], numbers: numbers))
        }
        return result
    }

    /// Solves `level` from `start` (default: the level's `startStacks`) within `budget` visited search nodes.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` a board of the level (`ColorAlchemySpiresPuzzle.isBoard`).
    /// Deterministic and identical on every platform (integer field, fixed search order). Cost: at most `budget`
    /// nodes, each the evaluators of the tray kinds and of the constraints of its depth on the prefix board (updated in
    /// place, O(plinths) per node), plus one judgement of the target and at most plinths · (kinds + 1) judgements for
    /// the contrast; the certificate holds at most 65,536 entries.
    /// - Throws: ``SpireSolverError/budget(_:)`` for a budget out of range, then ``SpireSolverError/start(_:)``
    ///   ("board") for start stacks that are not a board of the level.
    public static func solve(_ level: ColorAlchemySpiresLevel, start: SpireStacks? = nil,
                             budget: Int = defaultBudget) throws(SpireSolverError) -> SpireSolverResult {
        try solve(level, start: start, budget: budget, checkAtFullDepth: false)
    }

    /// The solve of ``solve(_:start:budget:)``, or with `checkAtFullDepth` the same search with every constraint
    /// evaluated only once all plinths are set (plain enumeration; for the tests' early-deciding-versus-plain check).
    ///
    /// Both modes give the same kind, target, moves, changed plinths, solving count and contrast; work and certificate
    /// differ (plain enumeration never cuts a branch early). Range, throws, cost and determinism: as `solve`.
    static func solve(_ level: ColorAlchemySpiresLevel, start: SpireStacks?, budget: Int,
                      checkAtFullDepth: Bool) throws(SpireSolverError) -> SpireSolverResult {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: SpireStacks = start ?? level.startStacks
        let puzzle: ColorAlchemySpiresPuzzle = ColorAlchemySpiresPuzzle(level: level)
        guard puzzle.isBoard(origin) else { throw .start("board") }

        let plinths: [Int] = plinthCells(level)
        let kinds: Int = level.tray.count
        guard let size = BoundedStacks.count(alphabet: kinds, maxHeight: level.heights) else {
            preconditionFailure("a level's stack count (at most 259) overflowed")
        }
        var table: [[Int]] = []
        table.reserveCapacity(size)
        for rank in 0..<size {
            guard let stack = BoundedStacks.stack(at: rank, alphabet: kinds, maxHeight: level.heights) else {
                preconditionFailure("rank \(rank) below the stack count has no stack")
            }
            table.append(stack)
        }
        var startValues: [Int] = []
        var distances: [[Int]] = []
        for cell in plinths {
            let from: [Int] = origin.cells[cell]
            guard let rank = BoundedStacks.rank(of: from, alphabet: kinds, maxHeight: level.heights) else {
                preconditionFailure("a board's plinth stack has no rank")
            }
            startValues.append(rank)
            var row: [Int] = []
            row.reserveCapacity(size)
            for stack in table { row.append(BoundedStacks.distance(from: from, to: stack)) }
            distances.append(row)
        }
        let sizes: [Int] = Array(repeating: size, count: plinths.count)

        let total: Int = constraintCount(level)
        let depths: [Int] = decisionDepths(level)
        var checks: [[Int]] = Array(repeating: [], count: plinths.count + 1)
        for index in 0..<total {
            if checkAtFullDepth {
                checks[plinths.count].append(index)
            } else if index < kinds {
                for length in depths[index]...plinths.count { checks[length].append(index) }
            } else {
                checks[depths[index]].append(index)
            }
        }

        var board: PrefixBoard = PrefixBoard(level: level, origin: origin, plinths: plinths, table: table)
        var tracker: Tracker = Tracker(startValues: startValues, distances: distances)
        let beams: Int = level.beams.count
        let outcome: ProductSearchOutcome
        do {
            outcome = try ProductSearch.run(
                domainSizes: sizes, budget: budget, keepLimit: certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    let checked: [Int] = checks[prefix.count]
                    if checked.isEmpty { return nil }
                    board.sync(prefix)
                    for index in checked
                    where !holds(level, index, kinds: kinds, beams: beams, stacks: board.stacks) {
                        return index
                    }
                    return nil
                },
                onSolution: { (values: [Int]) -> Void in tracker.record(values) })
        } catch {
            // Domains hold 2 … 259 values, at most 36 variables, and budget and keep limit are in range, so only a
            // budget the shared search refuses could arrive here; it is reported as this solver's budget refusal.
            switch error {
            case .budget: throw .budget(budget)
            default: preconditionFailure("validated search inputs refused: \(error)")
            }
        }
        if !outcome.finished { return .undecided(work: outcome.work) }
        guard let best = tracker.best else {
            return .unsolvable(work: outcome.work, certificate: outcome.refutation)
        }
        var target: SpireStacks = origin
        for position in 0..<plinths.count { target.cells[plinths[position]] = table[best[position]] }
        guard puzzle.isSolved(target) else { return .undecided(work: outcome.work) }
        let moves: [SpireMove] = movesBetween(plinths: plinths, from: origin, to: target)
        let witness: SpireWitness = SpireWitness(target: target, moves: moves, changedPlinths: tracker.bestChanged,
                                                 solvingStackings: outcome.solutionCount, work: outcome.work,
                                                 contrast: contrast(level, target: target),
                                                 certificate: outcome.refutation)
        return tracker.bestDistance == 0 ? .trivial(witness) : .solved(witness)
    }

    // MARK: - Variables and constraints

    /// The plinths of `level` (`isBuildable`) in ascending cell order: the search variables. Cost: O(cells).
    static func plinthCells(_ level: ColorAlchemySpiresLevel) -> [Int] {
        var result: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { result.append(cell) }
        return result
    }

    /// Per cell its variable number (its position among the plinths), or −1 for a rock or fixed spire.
    /// Cost: O(cells).
    private static func variableNumbers(_ level: ColorAlchemySpiresLevel) -> [Int] {
        var numbers: [Int] = Array(repeating: -1, count: level.cells.count)
        var next: Int = 0
        for cell in 0..<level.cells.count where level.isBuildable(cell) {
            numbers[cell] = next
            next += 1
        }
        return numbers
    }

    /// 1 + the largest variable number among `cells`, or 0 when none is a plinth. Cost: O(cells given).
    private static func depth(of cells: [Int], numbers: [Int]) -> Int {
        var result: Int = 0
        for cell in cells where cell >= 0 && cell < numbers.count && numbers[cell] >= 0 {
            result = max(result, numbers[cell] + 1)
        }
        return result
    }

    /// Whether constraint `index` (solver numbering: `kinds` tray kinds, `beams` beams, then grid pairs) holds on
    /// `stacks`, through the field's public evaluators. Cost: one evaluator.
    private static func holds(_ level: ColorAlchemySpiresLevel, _ index: Int, kinds: Int, beams: Int,
                              stacks: SpireStacks) -> Bool {
        if index < kinds { return ColorAlchemySpiresField.trayHolds(level, kind: index, stacks: stacks) }
        if index < kinds + beams {
            return ColorAlchemySpiresField.beamHolds(level, beam: index - kinds, stacks: stacks)
        }
        return ColorAlchemySpiresField.pairHolds(level, pair: index - kinds - beams, stacks: stacks)
    }

    // MARK: - Witness parts

    /// The moves from `start` to `target` on `plinths`: for each plinth in order its `BoundedStacks.edit` pops as
    /// lifts, then for each plinth in order its pushes as places, bottom up. Range: both boards of one level.
    /// Exact; cost O(plinths · heights).
    static func movesBetween(plinths: [Int], from start: SpireStacks, to target: SpireStacks) -> [SpireMove] {
        var edits: [(pops: Int, pushes: [Int])] = []
        for cell in plinths { edits.append(BoundedStacks.edit(from: start.cells[cell], to: target.cells[cell])) }
        var moves: [SpireMove] = []
        for position in 0..<plinths.count {
            for _ in 0..<edits[position].pops { moves.append(.lift(cell: plinths[position])) }
        }
        for position in 0..<plinths.count {
            for kind in edits[position].pushes { moves.append(.place(cell: plinths[position], kind: kind)) }
        }
        return moves
    }

    /// The first move of ``ColorAlchemySpiresField/moves(_:)`` that ``ColorAlchemySpiresField/apply(_:to:in:)``
    /// accepts from `target` and whose board the judge does not solve, with the judge's reason; nil when every
    /// accepted move still solves.
    ///
    /// Range: `target` a board of the level. Deterministic. Cost: at most plinths · (kinds + 1) judgements; not
    /// counted as work.
    static func contrast(_ level: ColorAlchemySpiresLevel, target: SpireStacks) -> SpireContrast? {
        for move in ColorAlchemySpiresField.moves(level) {
            guard let next = ColorAlchemySpiresField.apply(move, to: target, in: level) else { continue }
            let judgement: SpireJudgement = ColorAlchemySpiresField.judge(level, stacks: next)
            if let reason = judgement.reason { return SpireContrast(move: move, reason: reason) }
        }
        return nil
    }

    // MARK: - Search state

    /// The prefix board of the search, updated in place: assigned plinths hold their ranked stacks, every other
    /// plinth is empty, rocks are empty and fixed spires hold their level stacks.
    private struct PrefixBoard {
        /// The plinth cells in variable order.
        let plinths: [Int]
        /// Every stack by rank.
        let table: [[Int]]
        /// The current board.
        var stacks: SpireStacks
        /// The prefix the board currently shows.
        var assigned: [Int] = []

        /// The empty-plinth board of `origin` (rocks emptied, fixed spires kept). Cost: O(cells).
        init(level: ColorAlchemySpiresLevel, origin: SpireStacks, plinths: [Int], table: [[Int]]) {
            self.plinths = plinths
            self.table = table
            var cells: [[Int]] = origin.cells
            for cell in 0..<cells.count where cell >= level.cells.count || level.cells[cell].kind != .fixed {
                cells[cell] = []
            }
            self.stacks = SpireStacks(cells: cells)
            assigned.reserveCapacity(plinths.count)
        }

        /// Makes the board show `prefix`: keeps the common leading part of the shown prefix, empties the plinths
        /// past it and places the rest of `prefix`. Cost: O(prefix length).
        mutating func sync(_ prefix: [Int]) {
            let shared: Int = min(assigned.count, prefix.count)
            var first: Int = 0
            while first < shared && assigned[first] == prefix[first] { first += 1 }
            while assigned.count > first {
                stacks.cells[plinths[assigned.count - 1]] = []
                assigned.removeLast()
            }
            for position in first..<prefix.count {
                stacks.cells[plinths[position]] = table[prefix[position]]
                assigned.append(prefix[position])
            }
        }
    }

    /// Keeps the best solving rank vector by (move distance, changed plinths); the first of a tie is kept, which is
    /// the lexicographically least because solutions arrive in odometer order.
    private struct Tracker {
        /// The start rank of each plinth.
        let startValues: [Int]
        /// Per plinth, the move distance from its start stack to the stack of each rank.
        let distances: [[Int]]
        /// The best rank vector so far.
        var best: [Int]? = nil
        /// Its move distance from the start.
        var bestDistance: Int = Int.max
        /// Its changed plinths.
        var bestChanged: Int = Int.max

        init(startValues: [Int], distances: [[Int]]) {
            self.startValues = startValues
            self.distances = distances
        }

        /// Records the solution `values` (one rank per plinth, odometer order). Cost: O(plinths).
        mutating func record(_ values: [Int]) {
            var distance: Int = 0
            var changed: Int = 0
            for position in 0..<values.count {
                distance += distances[position][values[position]]
                if values[position] != startValues[position] { changed += 1 }
            }
            if best != nil {
                if distance > bestDistance { return }
                if distance == bestDistance && changed >= bestChanged { return }
            }
            best = values
            bestDistance = distance
            bestChanged = changed
        }
    }
}
