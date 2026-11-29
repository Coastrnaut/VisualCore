// StarlightSurveyorsSolverTests — feature 542 (R02-G25-02) T-R02G2502-004 (agent A; FR-R02G2502-002, 003, 008;
// SC-R02G2502-001, 002, 005; clarifications Q3, Q4; research R3 … R6). The breadth-first solver of Starlight
// Surveyors, on the cached catalog (`StarlightSurveyorsCatalog.levels()`, built once per process from the manifest's
// planned seeds; this file draws no seed of its own):
// - minimal plans: every catalog plan holds its band's p (3, 4, 5, 6, 7) turns and zooms and one lock per checkpoint,
//   its actions are the moves then the one `commit`, the per-depth counts cover depths 0 … p − 1, and on the two
//   levels with the least solver work per band `solve` returns nil for every depth limit below p;
// - the work: one unit per settled state (pose, checkpoints locked), counted, never timed, within `workBound`
//   (486 031) on every level; on the least-work levels a recount in the solver's order (layers settled in discovery
//   order, a free lock first where the kernel's checkpoint report passes, then the turns and zooms in the puzzle's
//   order, visited across all depths, never beyond p) equals the work, the per-depth counts and the nearest miss, and
//   `passes` agrees with the kernel on every settled pose;
// - the loss: ordered by the checkpoints unlocked, then the failing pairs and glare entries, then the exact error sum
//   (0.1 + 0.2 equals 0.3; sums over denominators of the order (256·d)² ordered exactly); its parts agree with the
//   kernel's checkpoint report; the nearest miss replays through the puzzle and its failure is the kernel's;
// - every plan replays through `StarlightSurveyorsPlay` to `won` within the budget and through the puzzle to a solved
//   position;
// - the independent check (clarification Q4, research R6) on the two least-work levels per band: bands 1 and 2 by
//   `PuzzleValidator.certify` with `FairnessBudget(minLength: p + C, maxLength: p + C, maxBranching: 9, nodeBudget:
//   1_000_000)`, valid with shortest p + C (C the level's checkpoints); bands 3, 4 and 5, one test each, by every
//   sequence of exactly p − 1 turns and zooms through the puzzle contract (depth first, no visited set), each
//   checkpoint locked greedily at its earliest passing pose (the kernel's verdict memoised per checkpoint and pose),
//   finding no win, while the plan's own turns and zooms judged the same way win.
// Time per test (arithmetic of research R4 and the plan, at most 15 µs a settled state, 10 µs a kernel report, 20 µs a
// validator position, 3 µs an enumeration node; the shared catalog build is paid once by the first test and is not
// counted): recounts ≤ 2 × (114 + 364 + 1 956 + 4 840 + 8 955) states ≈ 0.25 s; nil-below sweeps ≤ 10 × p searches of
// at most 5 485 states ≈ 1.5 s; validator ≤ 2 × 1 515 + 2 × 34 770 positions ≈ 1.5 s; enumeration ≤ 2 × 4 681,
// 2 × 37 449 and 2 × 299 593 nodes plus ≤ 4 388 memoised reports per level ≈ 0.1 s, 0.4 s and 2 s; replay of 100
// plans ≤ 100 × (7 + 4) play actions ≈ 0.1 s. Every test stays below 10 s.
// Plain loops, explicit types, no clock. Modelled on `CrystalQuarrySolverTests` (feature 532).
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsSolverTests {
    typealias Level = StarlightSurveyorsLevel
    typealias Pose = StarlightSurveyorsPose
    typealias Move = StarlightSurveyorsMove
    typealias Action = StarlightSurveyorsAction
    typealias Puzzle = StarlightSurveyorsPuzzle
    typealias Position = StarlightSurveyorsPuzzle.Position
    typealias Solver = StarlightSurveyorsSolver
    typealias Solution = StarlightSurveyorsSolution
    typealias Loss = StarlightSurveyorsLoss
    typealias Fraction = StarlightSurveyorsFraction
    typealias Generated = StarlightSurveyorsGeneratedLevel
    typealias Sky = StarlightSurveyorsSky

    // MARK: - Catalog levels

    /// The plan length p of bands 1 … 5 (spec clarification Q2).
    static let planLengths: [Int] = [3, 4, 5, 6, 7]

    /// The 100 catalog levels in manifest order (cached by the catalog for the process; empty when generation fails,
    /// which the minimal-plan test reports).
    static let catalog: [Generated] = (try? StarlightSurveyorsCatalog.levels()) ?? []

    /// The two catalog levels with the least solver work in each band, band by band (ties keep manifest order).
    static let leastWork: [Generated] = {
        var result: [Generated] = []
        for band in 1...5 {
            var inBand: [Generated] = []
            for generated in catalog where generated.entry.band == band { inBand.append(generated) }
            var chosen: [Int] = []
            for _ in 0..<2 {
                var best: Int? = nil
                for index in 0..<inBand.count where !chosen.contains(index) {
                    if let current = best {
                        if inBand[index].solution.work < inBand[current].solution.work { best = index }
                    } else {
                        best = index
                    }
                }
                if let best { chosen.append(best) }
            }
            for index in chosen { result.append(inBand[index]) }
        }
        return result
    }()

    /// The recounts of the least-work levels to their plan length, computed once and shared by the work and loss
    /// tests.
    static let recounts: [(generated: Generated, recount: Recount)] = {
        var result: [(generated: Generated, recount: Recount)] = []
        for generated in leastWork {
            result.append((generated: generated, recount: recount(generated.level, depth: generated.solution.length)))
        }
        return result
    }()

    /// The band's plan length p of `generated`.
    static func planLength(_ generated: Generated) -> Int {
        planLengths[generated.entry.band - 1]
    }

    /// The least-work levels of `band`.
    static func leastWork(band: Int) -> [Generated] {
        var result: [Generated] = []
        for generated in leastWork where generated.entry.band == band { result.append(generated) }
        return result
    }

    // MARK: - Kernel verdicts

    /// Whether checkpoint `checkpoint` of `level` passes at `pose` by the kernel's checkpoint report alone: every
    /// pair projected, inside the viewport and inside its lens, and no glare.
    static func kernelPasses(_ level: Level, checkpoint: Int, pose: Pose) -> Bool {
        let report: StarlightSurveyorsCheckpointReport =
            Sky.checkpointReport(level, checkpoint: checkpoint, pose: pose, locked: true)
        if report.pairs.isEmpty { return false }
        for pair in report.pairs where !(pair.projected && pair.insideViewport && pair.insideLens) { return false }
        return report.glare.isEmpty
    }

    /// The failing pairs plus glare entries and the per-pair errors (pair order) of checkpoint `checkpoint` of `level`
    /// at `pose`, by the kernel's checkpoint report.
    static func kernelLossParts(_ level: Level, checkpoint: Int, pose: Pose) -> (failing: Int, errors: [Fraction]) {
        let report: StarlightSurveyorsCheckpointReport =
            Sky.checkpointReport(level, checkpoint: checkpoint, pose: pose, locked: true)
        var failing: Int = report.glare.count
        var errors: [Fraction] = []
        // Spec Q3: the loss sums the aperture errors of the failing pairs only (a passing pair adds nothing).
        for pair in report.pairs where !(pair.projected && pair.insideViewport && pair.insideLens) {
            failing += 1
            errors.append(pair.error)
        }
        return (failing: failing, errors: errors)
    }

    // MARK: - Recount in the solver's order

    /// A search state: the pose and the number of checkpoints locked.
    struct SearchState: Hashable {
        /// The pose.
        let pose: Pose
        /// The checkpoints locked, 0 … the level's checkpoint count.
        let locked: Int
    }

    /// What a recount in the solver's order found.
    struct Recount {
        /// The states settled until the first winner, the winner included.
        var work: Int
        /// The states settled at each depth below the winner's (or below the limit).
        var countsByDepth: [Int]
        /// The depth of the first winner, or nil when none was found within the limit.
        var winnerAt: Int?
        /// Whether `Solver.passes` agreed with the kernel on every settled state's next checkpoint.
        var passAgrees: Bool
        /// The smallest loss among the states settled below the limit (the earliest on ties), the start included.
        var nearest: Loss?
    }

    /// A breadth-first recount to `limit` turns and zooms over (pose, locked): each layer settled in discovery order,
    /// one unit of work per settled state; a state with every checkpoint locked wins; otherwise, where the kernel's
    /// report passes the next checkpoint, the state with one more lock joins the same layer, then the turns and zooms
    /// in the puzzle's order add unvisited states to the next layer (none beyond `limit`).
    static func recount(_ level: Level, depth limit: Int) -> Recount {
        let puzzle: Puzzle = Puzzle(level: level)
        let total: Int = level.checkpoints.count
        let start: SearchState = SearchState(pose: level.start, locked: 0)
        var visited: Set<SearchState> = [start]
        var layer: [SearchState] = [start]
        var work: Int = 0
        var counts: [Int] = []
        var passAgrees: Bool = true
        var nearest: Loss? = nil
        for depth in 0...limit {
            var next: [SearchState] = []
            var index: Int = 0
            while index < layer.count {
                let state: SearchState = layer[index]
                index += 1
                work += 1
                if state.locked == total {
                    return Recount(work: work, countsByDepth: counts, winnerAt: depth, passAgrees: passAgrees,
                                   nearest: nearest)
                }
                if depth < limit {
                    let loss: Loss = Solver.loss(level, locked: state.locked, pose: state.pose)
                    if let current = nearest {
                        if loss < current { nearest = loss }
                    } else {
                        nearest = loss
                    }
                }
                let passes: Bool = kernelPasses(level, checkpoint: state.locked, pose: state.pose)
                if Solver.passes(level, checkpoint: state.locked, pose: state.pose) != passes { passAgrees = false }
                if passes {
                    let locked: SearchState = SearchState(pose: state.pose, locked: state.locked + 1)
                    if visited.insert(locked).inserted { layer.append(locked) }
                }
                if depth >= limit { continue }
                let position: Position = Position(pose: state.pose, locks: [], actionsSpent: depth)
                for move in puzzle.moves(in: position) {
                    if move == .lock { continue }
                    guard let after = puzzle.apply(move, to: position) else { continue }
                    let successor: SearchState = SearchState(pose: after.pose, locked: state.locked)
                    if visited.insert(successor).inserted { next.append(successor) }
                }
            }
            if depth < limit { counts.append(layer.count) }
            layer = next
        }
        return Recount(work: work, countsByDepth: counts, winnerAt: nil, passAgrees: passAgrees, nearest: nearest)
    }

    // MARK: - Independent enumeration (bands 3 … 5)

    /// A memo key of the kernel's pass verdict: a checkpoint and a pose.
    struct PassKey: Hashable {
        /// The checkpoint.
        let checkpoint: Int
        /// The pose.
        let pose: Pose
    }

    /// What an enumeration of every sequence of exactly `length` turns and zooms found.
    struct Enumeration {
        /// The sequences of exactly the length walked (the leaves).
        var sequences: Int
        /// The tree nodes walked, prefixes and the start included.
        var nodes: Int
        /// The positions, at any depth, with every checkpoint locked greedily.
        var allLocked: Int
        /// The leaves the puzzle calls solved.
        var wins: Int
        /// The kernel reports taken (the memo's size).
        var reports: Int
    }

    /// Locks every checkpoint it can at `position`'s pose, in order, through the puzzle's `lock`, while the kernel's
    /// verdict (memoised in `memo`) passes the next checkpoint there.
    static func lockGreedily(_ position: Position, puzzle: Puzzle, memo: inout [PassKey: Bool]) -> Position {
        var current: Position = position
        while current.locks.count < puzzle.level.checkpoints.count {
            let key: PassKey = PassKey(checkpoint: current.locks.count, pose: current.pose)
            let passes: Bool
            if let known = memo[key] {
                passes = known
            } else {
                passes = kernelPasses(puzzle.level, checkpoint: key.checkpoint, pose: key.pose)
                memo[key] = passes
            }
            if !passes { break }
            guard let after = puzzle.apply(.lock, to: current) else { break }
            current = after
        }
        return current
    }

    /// Walks every sequence of exactly `length` turns and zooms from the start through the puzzle's moves and
    /// applies, depth first with no visited set, each checkpoint locked greedily at its earliest passing pose along
    /// the sequence (start included), and judges each leaf by the puzzle's `isSolved`.
    static func enumerate(_ level: Level, length: Int) -> Enumeration {
        let puzzle: Puzzle = Puzzle(level: level)
        let total: Int = level.checkpoints.count
        var memo: [PassKey: Bool] = [:]
        var found: Enumeration = Enumeration(sequences: 0, nodes: 0, allLocked: 0, wins: 0, reports: 0)
        var stack: [(position: Position, depth: Int)] = [(puzzle.initialState, 0)]
        while let (raw, depth) = stack.popLast() {
            found.nodes += 1
            let position: Position = lockGreedily(raw, puzzle: puzzle, memo: &memo)
            if position.locks.count == total { found.allLocked += 1 }
            if depth == length {
                found.sequences += 1
                if puzzle.isSolved(position) { found.wins += 1 }
                continue
            }
            for move in puzzle.moves(in: position) {
                if move == .lock { continue }
                if let next = puzzle.apply(move, to: position) { stack.append((next, depth + 1)) }
            }
        }
        found.reports = memo.count
        return found
    }

    /// Whether the turns and zooms of `moves`, judged like the enumeration (greedy earliest locks), solve `level`.
    static func greedyWins(_ level: Level, moves: [Move]) -> Bool {
        let puzzle: Puzzle = Puzzle(level: level)
        var memo: [PassKey: Bool] = [:]
        var position: Position = lockGreedily(puzzle.initialState, puzzle: puzzle, memo: &memo)
        for move in moves where move != .lock {
            guard let next = puzzle.apply(move, to: position) else { return false }
            position = lockGreedily(next, puzzle: puzzle, memo: &memo)
        }
        return puzzle.isSolved(position)
    }

    /// The enumeration check of `band` (3 … 5) on its two least-work levels: no sequence of exactly p − 1 turns and
    /// zooms wins, the plan's own turns and zooms do, and the walk stays inside the arithmetic bounds of research R6.
    static func checkEnumeration(band: Int) {
        let levels: [Generated] = leastWork(band: band)
        #expect(levels.count == 2, "band \(band)")
        let p: Int = planLengths[band - 1]
        var leafBound: Int = 1
        for _ in 0..<(p - 1) { leafBound *= 8 }
        for generated in levels {
            let level: Level = generated.level
            #expect(generated.solution.length == p, "level \(generated.entry.number)")
            let found: Enumeration = enumerate(level, length: p - 1)
            #expect(found.sequences > 0, "level \(generated.entry.number)")
            #expect(found.sequences <= leafBound, "level \(generated.entry.number)")
            #expect(found.nodes > found.sequences, "level \(generated.entry.number)")
            #expect(found.wins == 0, "level \(generated.entry.number)")
            #expect(found.allLocked == 0, "level \(generated.entry.number)")
            #expect(found.reports <= 4_388, "level \(generated.entry.number)")
            #expect(greedyWins(level, moves: generated.solution.moves), "level \(generated.entry.number)")
        }
    }

    // MARK: - Tests

    /// Every catalog level has a plan of its band's p turns and zooms and one lock per checkpoint, actions of the
    /// moves then the one commit, per-depth counts for depths 0 … p − 1, and a difficulty that agrees.
    @Test func testStarlightSurveyorsPlansAreMinimal() {
        #expect(Self.catalog.count == 100)
        for generated in Self.catalog {
            let number: Int = generated.entry.number
            let level: Level = generated.level
            let p: Int = Self.planLength(generated)
            let solution: Solution = generated.solution
            var steps: Int = 0
            var locks: Int = 0
            for move in solution.moves {
                if move == .lock { locks += 1 } else { steps += 1 }
            }
            #expect(solution.length == p, "level \(number)")
            #expect(steps == p, "level \(number)")
            #expect(locks == level.checkpoints.count, "level \(number)")
            #expect(solution.moves.count == p + level.checkpoints.count, "level \(number)")
            #expect(solution.actions.count == solution.moves.count + 1, "level \(number)")
            #expect(solution.actions.last == .commit, "level \(number)")
            var commits: Int = 0
            for action in solution.actions where action == .commit { commits += 1 }
            #expect(commits == 1, "level \(number)")
            #expect(solution.countsByDepth.count == p, "level \(number)")
            for count in solution.countsByDepth { #expect(count >= 1, "level \(number)") }
            #expect(solution.passing.count == level.checkpoints.count, "level \(number)")
            for passing in solution.passing {
                #expect(passing >= 1 && passing <= solution.posesSettled, "level \(number)")
            }
            #expect(p <= level.budget, "level \(number)")
            #expect(generated.difficulty.witnessLength == p, "level \(number)")
            #expect(generated.difficulty.turns + generated.difficulty.zooms == p, "level \(number)")
            #expect(generated.difficulty.checkpoints == level.checkpoints.count, "level \(number)")
            #expect(generated.difficulty.budgetSlack == level.budget - p, "level \(number)")
            #expect(generated.difficulty.countsByDepth == solution.countsByDepth, "level \(number)")
            #expect(generated.difficulty.posesSettled == solution.posesSettled, "level \(number)")
            #expect(generated.difficulty.passing == solution.passing, "level \(number)")
        }
    }

    /// The work is the settled states, counted and never timed: within the bound on every level, above the states
    /// settled below p; on the least-work levels a recount in the solver's order equals the work and the per-depth
    /// counts, finds the first winner at p, and `passes` agrees with the kernel on every settled pose.
    @Test func testStarlightSurveyorsWorkIsCounted() {
        #expect(Solver.workBound == 486_031)
        for generated in Self.catalog {
            let number: Int = generated.entry.number
            let solution: Solution = generated.solution
            let below: Int = solution.countsByDepth.reduce(0, +)
            #expect(solution.work <= Solver.workBound, "level \(number)")
            #expect(solution.work > below, "level \(number)")
            #expect(generated.difficulty.work == solution.work, "level \(number)")
        }
        #expect(Self.recounts.count == 10)
        for item in Self.recounts {
            let number: Int = item.generated.entry.number
            let solution: Solution = item.generated.solution
            #expect(item.recount.winnerAt == solution.length, "level \(number)")
            #expect(item.recount.work == solution.work, "level \(number)")
            #expect(item.recount.countsByDepth == solution.countsByDepth, "level \(number)")
            #expect(item.recount.passAgrees, "level \(number)")
        }
    }

    /// The loss order: checkpoints unlocked first, then failing pairs and glare entries, then the exact error sum
    /// (equal sums tie however they are split; sums over denominators of the order (256·d)² are ordered exactly).
    @Test func testStarlightSurveyorsLossOrderAndExactErrorSums() {
        let tenth: Fraction = Fraction(1, 10)
        let fifth: Fraction = Fraction(2, 10)
        let threeTenths: Fraction = Fraction(3, 10)
        let wide: Loss = Loss(unlocked: 0, failing: 5, errors: [Fraction(9, 1)])
        let unlockedOne: Loss = Loss(unlocked: 1, failing: 0, errors: [])
        #expect(wide < unlockedOne)
        #expect(!(unlockedOne < wide))
        let failingOne: Loss = Loss(unlocked: 1, failing: 1, errors: [Fraction(0, 1)])
        let failingTwo: Loss = Loss(unlocked: 1, failing: 2, errors: [Fraction(0, 1), Fraction(0, 1)])
        let failingOneLarge: Loss = Loss(unlocked: 1, failing: 1, errors: [Fraction(1_000, 1)])
        #expect(failingOneLarge < failingTwo)
        #expect(failingOne < failingOneLarge)
        // 0.1 + 0.2 equals 0.3 exactly (in binary floating point it would not), so neither ranks first.
        let split: Loss = Loss(unlocked: 0, failing: 2, errors: [tenth, fifth])
        let whole: Loss = Loss(unlocked: 0, failing: 2, errors: [threeTenths, Fraction(0, 1)])
        #expect(!(split < whole))
        #expect(!(whole < split))
        // Errors e/(256·d)² at depths 499 and 500 against their exact sum and its neighbours one part in 4.99·10⁸.
        let d499: Int = 65_536 * 499 * 499
        let d500: Int = 65_536 * 500 * 500
        let sumNumerator: Int = 500 * 500 + 499 * 499
        let sumDenominator: Int = 65_536 * 249_001 * 250_000
        let pair: Loss = Loss(unlocked: 0, failing: 2, errors: [Fraction(1, d499), Fraction(1, d500)])
        let exact: Loss = Loss(unlocked: 0, failing: 2, errors: [Fraction(sumNumerator, sumDenominator)])
        let above: Loss = Loss(unlocked: 0, failing: 2,
                               errors: [Fraction(sumNumerator * 1_000 + 1, sumDenominator * 1_000)])
        let under: Loss = Loss(unlocked: 0, failing: 2,
                               errors: [Fraction(sumNumerator * 1_000 - 1, sumDenominator * 1_000)])
        #expect(!(pair < exact))
        #expect(!(exact < pair))
        #expect(pair < above)
        #expect(!(above < pair))
        #expect(under < pair)
        #expect(!(pair < under))
        #expect(Loss(unlocked: 0, failing: 0, errors: []) < Loss(unlocked: 0, failing: 0, errors: [Fraction(1, d500)]))
    }

    /// The loss parts agree with the kernel (unlocked = checkpoints − locked; failing pairs plus glare entries and the
    /// per-pair errors of the next checkpoint at the pose); the solution's locked poses lose nothing; the nearest miss
    /// is the smallest loss below p in the recount, replays through the puzzle, and its failure is the kernel's.
    @Test func testStarlightSurveyorsLossAgreesWithKernel() throws {
        for generated in Self.catalog {
            let number: Int = generated.entry.number
            let level: Level = generated.level
            let total: Int = level.checkpoints.count
            let startLoss: Loss = Solver.loss(level, locked: 0, pose: level.start)
            let parts: (failing: Int, errors: [Fraction]) =
                Self.kernelLossParts(level, checkpoint: 0, pose: level.start)
            #expect(startLoss.unlocked == total, "level \(number)")
            #expect(startLoss.failing == parts.failing, "level \(number)")
            #expect(startLoss.errors == parts.errors, "level \(number)")
            let solution: Solution = generated.solution
            #expect(!(startLoss < solution.nearestMissLoss), "level \(number)")
            #expect(generated.difficulty.nearestMiss == solution.nearestMissLoss, "level \(number)")
            let puzzle: Puzzle = Puzzle(level: level)
            var position: Position = puzzle.initialState
            var steps: Int = 0
            for move in solution.nearestMiss {
                let next: Position = try #require(puzzle.apply(move, to: position), "level \(number)")
                if move != .lock { steps += 1 }
                position = next
            }
            #expect(steps < solution.length, "level \(number)")
            #expect(position.locks.count < total, "level \(number)")
            let missLoss: Loss = Solver.loss(level, locked: position.locks.count, pose: position.pose)
            #expect(missLoss == solution.nearestMissLoss, "level \(number)")
            var locked: [Pose] = position.locks
            locked.append(position.pose)
            let judged: StarlightSurveyorsReport = Sky.report(level, pose: position.pose, locks: locked)
            #expect(judged.failure == solution.nearestMissFailure, "level \(number)")
            #expect(solution.nearestMissFailure != nil, "level \(number)")
        }
        for item in Self.recounts {
            let number: Int = item.generated.entry.number
            let level: Level = item.generated.level
            let solution: Solution = item.generated.solution
            #expect(item.recount.nearest == solution.nearestMissLoss, "level \(number)")
            let puzzle: Puzzle = Puzzle(level: level)
            var position: Position = puzzle.initialState
            for move in solution.moves {
                if move == .lock {
                    let k: Int = position.locks.count
                    let loss: Loss = Solver.loss(level, locked: k, pose: position.pose)
                    let parts: (failing: Int, errors: [Fraction]) =
                        Self.kernelLossParts(level, checkpoint: k, pose: position.pose)
                    #expect(loss.unlocked == level.checkpoints.count - k, "level \(number) lock \(k)")
                    #expect(loss.failing == 0 && parts.failing == 0, "level \(number) lock \(k)")
                    #expect(loss.errors == parts.errors, "level \(number) lock \(k)")
                    for error in loss.errors { #expect(error == Fraction(0, 1), "level \(number) lock \(k)") }
                }
                position = try #require(puzzle.apply(move, to: position), "level \(number)")
            }
        }
    }

    /// Every catalog plan replays through the play to `won` within the budget, its actions being the moves' actions
    /// then the commit; the moves go through the puzzle to a solved position with the play's locked poses.
    @Test func testStarlightSurveyorsPlansReplayThroughPlay() throws {
        for generated in Self.catalog {
            let number: Int = generated.entry.number
            let level: Level = generated.level
            let solution: Solution = generated.solution
            #expect(Solver.actions(solution.moves) == solution.actions, "level \(number)")
            var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
            try play.handle(.begin)
            if play.stage == .tutorial { try play.handle(.dismissTutorial) }
            for action in solution.actions { try play.apply(action, expecting: play.fingerprint) }
            #expect(play.stage == .won, "level \(number)")
            #expect(play.report.wins, "level \(number)")
            #expect(play.actionsSpent == solution.length, "level \(number)")
            #expect(play.actionsSpent <= level.budget, "level \(number)")
            #expect(play.locks.count == level.checkpoints.count, "level \(number)")
            let puzzle: Puzzle = Puzzle(level: level)
            var position: Position = puzzle.initialState
            var followed: Bool = true
            for move in solution.moves {
                if !puzzle.moves(in: position).contains(move) { followed = false; break }
                guard let next = puzzle.apply(move, to: position) else { followed = false; break }
                position = next
            }
            #expect(followed, "level \(number)")
            #expect(puzzle.isSolved(position), "level \(number)")
            #expect(position.locks == play.locks, "level \(number)")
        }
    }

    /// On the least-work levels `solve` returns nil for every depth limit below p and the catalog solution at p and
    /// at p + 1.
    @Test func testStarlightSurveyorsSolveNilBelowMinimalLength() {
        #expect(Self.leastWork.count == 10)
        for generated in Self.leastWork {
            let number: Int = generated.entry.number
            let length: Int = generated.solution.length
            for depth in 0..<length {
                #expect(Solver.solve(generated.level, maxDepth: depth) == nil, "level \(number) depth \(depth)")
            }
            #expect(Solver.solve(generated.level, maxDepth: length) == generated.solution, "level \(number)")
            #expect(Solver.solve(generated.level, maxDepth: length + 1) == generated.solution, "level \(number)")
        }
    }

    /// Bands 1 and 2: `PuzzleValidator.certify` over full positions with the plan's moves, uniqueness none and the
    /// budget p + C … p + C, branching 9, 1 000 000 nodes, is valid with the shortest p + C.
    @Test func testStarlightSurveyorsValidatorCertifiesBandsOneAndTwo() throws {
        for band in 1...2 {
            let levels: [Generated] = Self.leastWork(band: band)
            #expect(levels.count == 2, "band \(band)")
            for generated in levels {
                let number: Int = generated.entry.number
                let level: Level = generated.level
                let length: Int = Self.planLength(generated) + level.checkpoints.count
                let rules: Puzzle = Puzzle(level: level)
                let budget: FairnessBudget = try FairnessBudget(minLength: length, maxLength: length, maxBranching: 9,
                                                                nodeBudget: 1_000_000)
                let puzzle: PuzzleLevel<Puzzle> =
                    try PuzzleLevel(rulesID: rules.rulesID, start: rules.initialState,
                                    solution: generated.solution.moves, uniqueness: .none, budget: budget,
                                    seed: level.seed)
                let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzle, rules: rules)
                #expect(certificate.verdict == .valid, "level \(number)")
                #expect(certificate.shortest == length, "level \(number)")
                #expect(certificate.maxBranching <= 9, "level \(number)")
                #expect(certificate.explored <= 34_770, "level \(number)")
            }
        }
    }

    /// Band 3: no sequence of exactly p − 1 = 4 turns and zooms wins with greedy earliest locks.
    @Test func testStarlightSurveyorsEnumerationBandThree() {
        Self.checkEnumeration(band: 3)
    }

    /// Band 4: no sequence of exactly p − 1 = 5 turns and zooms wins with greedy earliest locks.
    @Test func testStarlightSurveyorsEnumerationBandFour() {
        Self.checkEnumeration(band: 4)
    }

    /// Band 5: no sequence of exactly p − 1 = 6 turns and zooms wins with greedy earliest locks.
    @Test func testStarlightSurveyorsEnumerationBandFive() {
        Self.checkEnumeration(band: 5)
    }
}
