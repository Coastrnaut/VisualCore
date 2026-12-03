// HarmonicHelixSolver — feature R03-G01-02 T-R03G0102-004 (agent A) (FR-R03G0102-001 … 007, 010, 011;
// SC-R03G0102-001 … 004, 006, 007; clarifications 1, 2, 3 and 5; research D1, D2, D4; contract
// specs/r03-g01-02-deterministic-solver-proof-and-repl/contracts/solver.md). The exact, budgeted solver of a Harmonic
// Helix level: the minimal-move dial setting from a start, the turns that reach it, the count of solving settings and
// one contrasting ±1 turn with the block reason a commit of it gives.
//
// Validation order: budget (1 … 100,000,000), then start (one entry per dial, each 0 … steps − 1); the first bad value
// throws `HarmonicHelixSolverError` (reason code "r3-g01.solver"). Trivial start: the full `judge` of the start
// setting, counted as one unit of work per spiral (a budget below the spiral count gives `undecided(work: 0)` before
// any judgement); a solving start gives `trivial`. Per-spiral search (clarification 1): a level setting solves exactly
// when every spiral holds (`HarmonicHelixField.spiralHolds`), and each spiral depends only on its own dials, so the
// solving settings are the Cartesian product of the per-spiral solving sets. Spirals are searched in index order; a
// spiral's dials are taken in dial order and its settings enumerated lexicographically (first dial slowest), the other
// dials keeping their start values; one `spiralHolds` call is one unit of work. Before a spiral is enumerated, a
// product of its steps above the remaining budget (or beyond `Int`) gives `undecided(work:)` with the work spent so
// far (clarification 5); an empty solving set gives `unsolvable(work:)` including that spiral's enumeration. A spiral
// without dials costs one check. Combination (clarification 2): the target takes each spiral's solving setting of least
// circular distance from the start (Σ min(d, steps − d), d = (target − start) mod steps), the first one met in the
// lexicographic order on a tie; this is the minimal-move, lexicographically least level setting. The solving count is
// the product of the per-spiral counts, saturating at 2⁶². The target is re-checked with the full `judge`. Turns are
// listed in dial order as single ±1 turns the shorter way round, + on an exact half (research D2). Contrast
// (clarification 3): from the target, for each dial in order, +1 then −1 (wrapping); the first whose full `judge` does
// not solve is the contrast, its reason `HarmonicHelixPlay`'s block rule applied to that judgement. Neither the
// re-check nor the contrast judgements count as work: work counts exactly the judged spiral settings of the search.
// Integers only; no clock, no random source.

/// A refused solve request. The state of everything is unchanged.
public enum HarmonicHelixSolverError: Error, Sendable, Equatable {
    /// The budget is outside 1 … ``HarmonicHelixSolver/maxBudget`` (the value found).
    case budget(Int)
    /// The start setting is refused: "count" when it does not hold one entry per dial, else "dial <i>" for the first
    /// dial whose entry lies outside 0 … steps − 1.
    case start(String)

    /// The stable reason code of every solver refusal: "r3-g01.solver". Cost: O(1).
    public var reasonCode: String { "r3-g01.solver" }
}

/// A ±1 turn from a witness target that breaks the solution, and the block reason a commit of it gives.
public struct HelixContrast: Sendable, Equatable {
    /// The turn from the target: one dial, delta +1 or −1 (wrapping modulo the dial's steps).
    public let move: HelixMove
    /// `HarmonicHelixPlay`'s block rule applied to the full judgement of the turned setting.
    public let reason: HelixBlock

    /// A contrast of the given values (not checked). Exact; cost O(1).
    public init(move: HelixMove, reason: HelixBlock) {
        self.move = move
        self.reason = reason
    }
}

/// The proof that a level is solvable from a start: the minimal setting, the turns that reach it and what the search
/// found on the way.
public struct HelixWitness: Sendable, Equatable {
    /// The solving setting of least total circular distance from the start (lexicographically least on a tie), one
    /// step per dial in dial order, each 0 … steps − 1.
    public let target: [Int]
    /// The turns from the start to the target: in dial order, single ±1 turns the shorter way round, + on a half.
    public let turns: [HelixMove]
    /// The number of turns, `turns.count`: the minimal move count from the start.
    public let moves: Int
    /// The number of solving level settings (the product of the per-spiral counts), saturating at 2⁶².
    public let solvingSettings: UInt64
    /// The units of work spent: one per spiral for the start judgement plus one per judged spiral setting.
    public let work: Int
    /// The first ±1 turn from the target (dial order, +1 before −1) that does not solve; nil only with `noContrast`.
    public let contrast: HelixContrast?
    /// True when every ±1 turn from the target still solves (then `contrast` is nil).
    public let noContrast: Bool

    /// A witness of the given values (not checked; ``HarmonicHelixSolver/solve(_:start:budget:)`` produces checked
    /// ones). Exact; cost O(turns).
    public init(target: [Int], turns: [HelixMove], moves: Int, solvingSettings: UInt64, work: Int,
                contrast: HelixContrast?, noContrast: Bool) {
        self.target = target
        self.turns = turns
        self.moves = moves
        self.solvingSettings = solvingSettings
        self.work = work
        self.contrast = contrast
        self.noContrast = noContrast
    }
}

/// What a solve found. Deterministic: the same level, start and budget always give the same result.
public enum HelixSolveResult: Sendable, Equatable {
    /// The start does not solve; the witness reaches the minimal solving setting.
    case solved(HelixWitness)
    /// The start setting already solves; `work` is the spiral count.
    case trivial(work: Int)
    /// No setting solves: some spiral's solving set is empty; `work` includes that spiral's enumeration.
    case unsolvable(work: Int)
    /// The budget would be exceeded before the answer is known; `work` is what was spent before the cut.
    case undecided(work: Int)
}

/// The exact, budgeted solver of Harmonic Helix levels (see the file header for the rules).
public enum HarmonicHelixSolver {
    /// The default work budget: 1,000,000 judged spiral settings.
    public static let defaultBudget: Int = 1_000_000
    /// The largest accepted work budget: 100,000,000 judged spiral settings.
    public static let maxBudget: Int = 100_000_000
    /// The cap of ``HelixWitness/solvingSettings``: 2⁶².
    static let solvingCap: UInt64 = 1 << 62

    /// Solves `level` from `start` (default: the dials' start steps) within `budget` units of work.
    ///
    /// Range: `budget` 1 … ``maxBudget``; `start` one entry per dial, each 0 … steps − 1. Deterministic and identical
    /// on every platform (integer field, fixed enumeration order). Cost: at most `budget` spiral checks, each at most
    /// hold ticks of O(samples · (harmonics + rings + volumes)), plus 2 + 2 · dials full judgements (start, re-check,
    /// contrast candidates) and O(dials · steps) for the turns.
    /// - Throws: ``HarmonicHelixSolverError/budget(_:)`` for a budget out of range, then
    ///   ``HarmonicHelixSolverError/start(_:)`` for a start of the wrong length or with a value out of range.
    public static func solve(_ level: HarmonicHelixLevel, start: [Int]? = nil,
                             budget: Int = defaultBudget) throws(HarmonicHelixSolverError) -> HelixSolveResult {
        try solveDetailed(level, start: start, budget: budget).0
    }

    /// The result of ``solve(_:start:budget:)`` plus, per spiral in index order, the number of solving settings at that
    /// spiral's minimal circular distance from the start (R03-G01-03 clarification 2): the level's minimal answer is
    /// unique exactly when every entry is 1. The ties are empty unless the result is `.solved`. Same validation,
    /// enumeration, work and result as `solve`; internal. Cost: as `solve`.
    static func solveDetailed(
        _ level: HarmonicHelixLevel, start: [Int]? = nil, budget: Int = defaultBudget
    ) throws(HarmonicHelixSolverError) -> (HelixSolveResult, [Int]) {
        guard budget >= 1 && budget <= maxBudget else { throw .budget(budget) }
        let origin: [Int] = try checkedStart(level, start)
        let spiralCount: Int = level.spirals.count
        if spiralCount > budget { return (.undecided(work: 0), []) }
        var work: Int = spiralCount
        if HarmonicHelixField.judge(level, steps: origin).isSolved { return (.trivial(work: work), []) }

        var target: [Int] = origin
        var solving: UInt64 = 1
        var ties: [Int] = []
        for spiral in 0..<spiralCount {
            var dials: [Int] = []
            for d in 0..<level.dials.count where level.dials[d].spiral == spiral { dials.append(d) }
            guard let size = settingCount(level, dials: dials), size <= budget - work else {
                return (.undecided(work: work), [])
            }
            let part: SpiralPart = searchSpiral(level, spiral: spiral, dials: dials, origin: origin, size: size)
            work += size
            guard let best = part.best else { return (.unsolvable(work: work), []) }
            for i in 0..<dials.count { target[dials[i]] = best[i] }
            solving = saturatingProduct(solving, UInt64(part.count))
            ties.append(part.ties)
        }
        // Never fails by clarification 1; kept so a witness is only ever reported for a solving target.
        guard HarmonicHelixField.judge(level, steps: target).isSolved else { return (.undecided(work: work), []) }

        let turns: [HelixMove] = turnsBetween(level, from: origin, to: target)
        let breaking: HelixContrast? = contrast(level, target: target)
        let witness: HelixWitness = HelixWitness(target: target, turns: turns, moves: turns.count,
                                                 solvingSettings: solving, work: work, contrast: breaking,
                                                 noContrast: breaking == nil)
        return (.solved(witness), ties)
    }

    /// The first ±1 turn from `target`, dial by dial in order, +1 then −1 (wrapping), whose full judgement does not
    /// solve, with `HarmonicHelixPlay`'s block reason of that judgement; nil when every such turn still solves.
    ///
    /// Range: `target.count` == `level.dials.count`, each 0 … steps − 1. Deterministic. Cost: at most 2 · dials full
    /// judgements; not counted as solver work.
    static func contrast(_ level: HarmonicHelixLevel, target: [Int]) -> HelixContrast? {
        for dial in 0..<level.dials.count {
            let steps: Int = level.dials[dial].steps
            for delta in [1, -1] {
                var setting: [Int] = target
                setting[dial] = ((target[dial] + delta) % steps + steps) % steps
                let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: setting)
                if !judgement.isSolved {
                    return HelixContrast(move: HelixMove(dial: dial, delta: delta),
                                         reason: HarmonicHelixPlay.block(of: judgement))
                }
            }
        }
        return nil
    }

    /// The single ±1 turns from `origin` to `target` in dial order, each dial the shorter way round, + on an exact
    /// half. Range: both one entry per dial in range. Exact; cost O(Σ steps / 2).
    static func turnsBetween(_ level: HarmonicHelixLevel, from origin: [Int], to target: [Int]) -> [HelixMove] {
        var turns: [HelixMove] = []
        for dial in 0..<level.dials.count {
            let steps: Int = level.dials[dial].steps
            let forward: Int = ((target[dial] - origin[dial]) % steps + steps) % steps
            if forward == 0 { continue }
            let backward: Int = steps - forward
            let delta: Int = forward <= backward ? 1 : -1
            let count: Int = forward <= backward ? forward : backward
            for _ in 0..<count { turns.append(HelixMove(dial: dial, delta: delta)) }
        }
        return turns
    }

    /// The circular distance between two steps of a dial with `steps` steps: min(d, steps − d). Exact; O(1).
    static func circularDistance(_ a: Int, _ b: Int, steps: Int) -> Int {
        let forward: Int = ((b - a) % steps + steps) % steps
        return min(forward, steps - forward)
    }

    // MARK: - Search

    /// One spiral's search result: its solving count, its best setting (one step per dial of the spiral) and the
    /// number of solving settings at the best distance.
    private struct SpiralPart {
        let count: Int
        let best: [Int]?
        let ties: Int
    }

    /// The validated start: the dials' starts when `start` is nil.
    private static func checkedStart(_ level: HarmonicHelixLevel,
                                     _ start: [Int]?) throws(HarmonicHelixSolverError) -> [Int] {
        guard let start else {
            var starts: [Int] = []
            for dial in level.dials { starts.append(dial.start) }
            return starts
        }
        guard start.count == level.dials.count else { throw .start("count") }
        for index in 0..<start.count where start[index] < 0 || start[index] >= level.dials[index].steps {
            throw .start("dial \(index)")
        }
        return start
    }

    /// The product of the steps of `dials` (1 for none), or nil when it overflows `Int`.
    private static func settingCount(_ level: HarmonicHelixLevel, dials: [Int]) -> Int? {
        var product: Int = 1
        for d in dials {
            let (next, overflow): (Int, Bool) = product.multipliedReportingOverflow(by: level.dials[d].steps)
            if overflow { return nil }
            product = next
        }
        return product
    }

    /// Enumerates the `size` settings of `dials` lexicographically (first dial slowest), the other dials at `origin`,
    /// one `spiralHolds` call each; keeps the count and the first setting of least circular distance from `origin`.
    private static func searchSpiral(_ level: HarmonicHelixLevel, spiral: Int, dials: [Int], origin: [Int],
                                     size: Int) -> SpiralPart {
        var values: [Int] = Array(repeating: 0, count: dials.count)
        var setting: [Int] = origin
        var count: Int = 0
        var best: [Int]? = nil
        var bestDistance: Int = Int.max
        var ties: Int = 0
        for _ in 0..<size {
            for i in 0..<dials.count { setting[dials[i]] = values[i] }
            if HarmonicHelixField.spiralHolds(level, spiral: spiral, steps: setting) {
                count += 1
                var distance: Int = 0
                for i in 0..<dials.count {
                    distance += circularDistance(origin[dials[i]], values[i], steps: level.dials[dials[i]].steps)
                }
                if distance < bestDistance {
                    bestDistance = distance
                    best = values
                    ties = 1
                } else if distance == bestDistance {
                    ties += 1
                }
            }
            var i: Int = dials.count - 1
            while i >= 0 {
                values[i] += 1
                if values[i] < level.dials[dials[i]].steps { break }
                values[i] = 0
                i -= 1
            }
        }
        return SpiralPart(count: count, best: best, ties: ties)
    }

    /// a · b, saturating at ``solvingCap``.
    private static func saturatingProduct(_ a: UInt64, _ b: UInt64) -> UInt64 {
        let (product, overflow): (UInt64, Bool) = a.multipliedReportingOverflow(by: b)
        if overflow || product > solvingCap { return solvingCap }
        return product
    }
}
