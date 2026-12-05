// ColorAlchemySpiresReplay — feature R03-G05-02 T-R03G0502-010 (agent C), tested by T-R03G0502-009 and 011
// (FR-R03G0502-008 … 010, 012; SC-R03G0502-004 … 006; clarifications 3 and 6 and the second pass; research D7, D8,
// D10; contracts/color-alchemy-spires-solver.md). The replay digest of a Color Alchemy Spires play and the public
// checks of a solver witness and of a refutation certificate.
//
// `digest` plays a list of actions on a fresh `ColorAlchemySpiresPlay` and hashes, through the shared
// `FingerprintChain`, the state fingerprint before the first action and after every action, accepted or refused (a
// refused action changes nothing, so its line repeats the one before it; the fingerprint excludes the last tick).
//
// A witness is checked twice (research D8), always from the level's start stacks: its moves, applied one by one by
// `ColorAlchemySpiresPuzzle.apply` (no budget), must reach the target, and their count must equal the move distance
// (the sum over the plinths of `BoundedStacks.distance` from the start stack to the target stack; rocks and fixed
// spires never change); and the same moves as play actions (`actions(for:)`: places and lifts on ticks 1 … n, then a
// commit), played on a fresh play, must all be accepted and leave the status `solved`. A witness needing more moves
// than the level's budget is refused by the play (`budgetExhausted`), and a level marked `certifiedImpossible` fails
// its commit, so the check gives false for both.
//
// A certificate is checked from the level alone (research D7), sharing no code with the solver. The variables are the
// plinths (`level.isBuildable`) in ascending cell order; a variable's value is the rank (`BoundedStacks`, alphabet the
// tray kind count, maximum height the level's heights) of its stack, so every domain has
// `BoundedStacks.count(alphabet: kinds, maxHeight: heights)` values. The constraints are numbered tray kinds
// 0 … K − 1, then beams K … K + B − 1 (beam order), then the neighbour pairs of `level.grid.pairs`. A beam's decision
// depth is 1 + the largest variable number among the plinths of its line, a pair's among its two cells, 0 when none is
// a plinth; a tray kind's depth is 1 when the level has a plinth, else 0. The prefix board of a prefix gives the
// assigned plinths their ranked stacks, every other plinth an empty stack, rocks nothing and fixed spires their level
// stack. A dead end is accepted only when its prefix reaches the constraint's depth and the constraint's evaluator
// (`ColorAlchemySpiresField.trayHolds`, `beamHolds` or `pairHolds`) is false on the prefix board; a listed solution
// must be solved by `ColorAlchemySpiresPuzzle.isSolved` (a board of the level and the judge). The tiling is confirmed
// by the shared `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Color Alchemy Spires, built only
/// on ``ColorAlchemySpiresPlay``, ``ColorAlchemySpiresPuzzle``, ``ColorAlchemySpiresField`` and `BoundedStacks`.
public enum ColorAlchemySpiresReplay {
    /// The SHA-256 lowercase hex (64 characters, `FingerprintChain`) of the state fingerprint of a fresh play of
    /// `level`, then the fingerprint after each action of `actions` in order (accepted or refused), each fingerprint
    /// followed by LF. Any action list is allowed. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform. Cost O(n) play actions (a commit adds its judgement) plus O(n) hashing.
    public static func digest(_ level: ColorAlchemySpiresLevel, actions: [ColorAlchemySpiresAction]) -> String {
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        var chain: FingerprintChain = FingerprintChain()
        chain.append(play.state.fingerprint)
        for action in actions {
            _ = play.apply(action)
            chain.append(play.state.fingerprint)
        }
        return chain.digest
    }

    /// The witness moves as play actions: move i (witness order, 0-based) as `place(cell:kind:tick: i + 1)` or
    /// `lift(cell:tick: i + 1)`, then `commit` at the next tick; so moves + 1 actions at ticks 1, 2, …. The moves are
    /// not checked here; the play refuses a bad one (and every move past the budget). Deterministic; cost O(moves).
    public static func actions(for witness: SpireWitness) -> [ColorAlchemySpiresAction] {
        var result: [ColorAlchemySpiresAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        var tick: Int = 1
        for move in witness.moves {
            switch move {
            case .place(let cell, let kind):
                result.append(.place(cell: cell, kind: kind, tick: tick))
            case .lift(let cell):
                result.append(.lift(cell: cell, tick: tick))
            }
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start stacks: true exactly when the
    /// target holds one stack per cell with every rock and fixed spire as at the start; the move count equals the
    /// move distance (Σ over the plinths of `BoundedStacks.distance` from the start stack to the target stack) and
    /// equals `moveCount`; the moves applied by ``ColorAlchemySpiresPuzzle/apply(_:to:)`` from the start reach the
    /// target (a refused move gives false); and the actions of ``actions(for:)``, played on a fresh
    /// ``ColorAlchemySpiresPlay``, are all accepted and leave the status solved at the target. A witness needing more
    /// moves than the budget, or a level marked `certifiedImpossible`, gives false. Deterministic; cost
    /// O(moves · cells · heights) plus one judgement.
    public static func verify(_ level: ColorAlchemySpiresLevel, witness: SpireWitness) -> Bool {
        let start: SpireStacks = level.startStacks
        let target: SpireStacks = witness.target
        guard target.cells.count == start.cells.count else { return false }
        var distance: Int = 0
        for cell in 0..<start.cells.count {
            if level.isBuildable(cell) {
                distance += BoundedStacks.distance(from: start.cells[cell], to: target.cells[cell])
            } else if target.cells[cell] != start.cells[cell] {
                return false
            }
        }
        guard witness.moves.count == distance && witness.moveCount == distance else { return false }
        let puzzle: ColorAlchemySpiresPuzzle = ColorAlchemySpiresPuzzle(level: level)
        var board: SpireStacks = start
        for move in witness.moves {
            guard let next = puzzle.apply(move, to: board) else { return false }
            board = next
        }
        guard board == target else { return false }
        var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
        for action in actions(for: witness) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.stacks == target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone (research D7) and returns the proven
    /// number of solving stackings (0 for an unsolvable level, 1 for a unique one). The domain sizes must be one
    /// `BoundedStacks.count(alphabet: kinds, maxHeight: heights)` per plinth; every dead end must name a constraint
    /// (tray kinds, then beams, then grid pairs) whose decision depth its prefix reaches and whose evaluator
    /// (``ColorAlchemySpiresField/trayHolds(_:kind:stacks:)``, ``ColorAlchemySpiresField/beamHolds(_:beam:stacks:)``
    /// or ``ColorAlchemySpiresField/pairHolds(_:pair:stacks:)``) is false on the prefix board (assigned plinths their
    /// ranked stacks, the other plinths empty); every listed solution must be solved by
    /// ``ColorAlchemySpiresPuzzle/isSolved(_:)``; and the entries must tile the stacking space (`RefutationChecker`).
    /// A constraint number outside the list, a prefix longer than the plinths or a value outside its domain is judged
    /// not violated.
    ///
    /// Cost: O(entries · (cells · heights + kinds)) plus the tiling check. Deterministic.
    /// - Throws: `RefutationError.size` for domain sizes that do not match the level, else the checker's refusal
    ///   (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: ColorAlchemySpiresLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let variables: [Int] = plinths(level)
        let size: Int = domainSize(level)
        let sizes: [Int] = Array(repeating: size, count: variables.count)
        guard size >= 1 && certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let depths: [Int] = decisionDepths(level)
        let kinds: Int = level.tray.count
        let beams: Int = level.beams.count
        let puzzle: ColorAlchemySpiresPuzzle = ColorAlchemySpiresPuzzle(level: level)
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard constraint >= 0 && constraint < depths.count else { return false }
            guard depths[constraint] <= prefix.count else { return false }
            guard let board = prefixBoard(level, plinths: variables, values: prefix) else { return false }
            if constraint < kinds {
                return !ColorAlchemySpiresField.trayHolds(level, kind: constraint, stacks: board)
            }
            if constraint < kinds + beams {
                return !ColorAlchemySpiresField.beamHolds(level, beam: constraint - kinds, stacks: board)
            }
            return !ColorAlchemySpiresField.pairHolds(level, pair: constraint - kinds - beams, stacks: board)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables.count,
                  let board = prefixBoard(level, plinths: variables, values: setting) else {
                return false
            }
            return puzzle.isSolved(board)
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness: the moves as the solution, the move count as the shortest length and the work
    /// as the explored count. Exact; cost O(moves).
    public static func pipelineParts(_ witness: SpireWitness)
        -> (solution: [SpireMove], shortest: Int, explored: Int) {
        (witness.moves, witness.moveCount, witness.work)
    }

    // MARK: - Independent plinth, constraint and depth computation (research D7)

    /// The plinths of `level` (`isBuildable`) in ascending cell order: variable i is cell `plinths(level)[i]`.
    /// Deterministic; cost O(cells).
    static func plinths(_ level: ColorAlchemySpiresLevel) -> [Int] {
        var result: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { result.append(cell) }
        return result
    }

    /// The domain size of every variable: `BoundedStacks.count(alphabet: kinds, maxHeight: heights)` (at most 259
    /// for a checked level), or 0 when the count is not defined. Deterministic; cost O(heights).
    static func domainSize(_ level: ColorAlchemySpiresLevel) -> Int {
        BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) ?? 0
    }

    /// The number of constraints of `level`: tray kinds + beams + grid pairs. Deterministic; cost O(pairs).
    static func constraintCount(_ level: ColorAlchemySpiresLevel) -> Int {
        level.tray.count + level.beams.count + level.grid.pairs.count
    }

    /// Per constraint (tray kinds, beams in beam order, then grid pairs), the sorted, distinct variable numbers of the
    /// plinths it reads: a tray kind every plinth, a beam the plinths of its line, a pair the plinths among its two
    /// cells. Deterministic; cost O(constraints · plinths).
    static func dependencies(_ level: ColorAlchemySpiresLevel) -> [[Int]] {
        let variables: [Int] = plinths(level)
        var numberOf: [Int] = Array(repeating: -1, count: level.cells.count)
        for (number, cell) in variables.enumerated() { numberOf[cell] = number }
        var result: [[Int]] = []
        let all: [Int] = Array(0..<variables.count)
        for _ in 0..<level.tray.count { result.append(all) }
        for beam in level.beams {
            let line: [Int] = beam.axis == .row ? level.grid.rowCells(beam.index) : level.grid.columnCells(beam.index)
            result.append(variableNumbers(line, numberOf: numberOf))
        }
        for pair in level.grid.pairs {
            result.append(variableNumbers([pair.first, pair.second], numberOf: numberOf))
        }
        return result
    }

    /// Per constraint, its decision depth: a tray kind 1 when the level has a plinth (it is checked at every depth
    /// from 1 on), else 0; a beam or pair 1 + the largest variable number it reads, or 0 when it reads none.
    /// Deterministic; cost O(constraints · plinths).
    static func decisionDepths(_ level: ColorAlchemySpiresLevel) -> [Int] {
        let hasPlinth: Bool = !plinths(level).isEmpty
        var result: [Int] = []
        for (index, numbers) in dependencies(level).enumerated() {
            if index < level.tray.count {
                result.append(hasPlinth ? 1 : 0)
            } else {
                result.append((numbers.last ?? -1) + 1)
            }
        }
        return result
    }

    /// The prefix board of `values`: plinth `plinths[i]` holds `BoundedStacks.stack(at: values[i], …)` for
    /// i < values.count, every other plinth is empty, rocks are empty and fixed spires hold their level stack; nil
    /// when `values` is longer than the plinths or holds a rank outside the domain. Deterministic; cost
    /// O(cells · heights).
    static func prefixBoard(_ level: ColorAlchemySpiresLevel, plinths: [Int], values: [Int]) -> SpireStacks? {
        guard values.count <= plinths.count else { return nil }
        var cells: [[Int]] = []
        cells.reserveCapacity(level.cells.count)
        for cell in level.cells { cells.append(cell.kind == .fixed ? cell.stack : []) }
        for position in 0..<values.count {
            guard let stack = BoundedStacks.stack(at: values[position], alphabet: level.tray.count,
                                                  maxHeight: level.heights) else {
                return nil
            }
            cells[plinths[position]] = stack
        }
        return SpireStacks(cells: cells)
    }

    /// The sorted, distinct variable numbers of the plinths among `cells` (cells outside the board are skipped).
    private static func variableNumbers(_ cells: [Int], numberOf: [Int]) -> [Int] {
        var found: Set<Int> = []
        for cell in cells where cell >= 0 && cell < numberOf.count && numberOf[cell] >= 0 {
            found.insert(numberOf[cell])
        }
        return found.sorted()
    }
}
