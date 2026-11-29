// CrystalQuarrySolverTests — feature 532 (R02-G24-02) T-R02G2402-004 (FR-R02G2402-002; SC-R02G2402-001, 002, 005;
// clarifications Q3, Q5; research R3, R5). The breadth-first solver of Crystal Quarry, on the cached catalog
// (`CrystalQuarryCatalog.levels()`, built once per process):
// - minimal plans: every catalog plan has its band's length p (2, 2, 3, 3, 4), ends with the one `commit`, its
//   per-depth counts cover depths 0 … p − 1 with the start alone at depth 0, and `solve` with a depth limit below the
//   length returns nil;
// - an independent enumeration of every action sequence shorter than the plan through `CrystalQuarryPuzzle` moves
//   (no visited set, no loss order) on the two levels with the smallest move space in each band judges every
//   sequence's plan by the kernel's commit report: none wins, the number of distinct plans first reached at each
//   length equals the solver's `countsByDepth` (the proof counts), and the plan's own moves go through the puzzle to a
//   win (only the kernel's verdict per plan is memoised; every sequence is still walked and counted);
// - the work: the plans judged, the start included — every plan first reached below the plan's depth plus the ones of
//   the plan's depth judged before the first winner in the loss order — counted (never timed) and within `workBound`
//   (50 000); the nearest miss is the smallest loss below the plan and agrees with the kernel;
// - the loss formula: 16 × the targets buried, plus 1 024 on `energy`, `gem` (cleaved or carried) or `collapse`, none
//   on `buried`; 0 exactly for winning reports;
// - every plan replays through `CrystalQuarryPlay` to `won` within the budget, its actions agreeing with the moves.
// Plain loops, explicit types, no clock. Modelled on `ErosionPainterSolverTests` (feature 522).
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

@Suite struct CrystalQuarrySolverTests {
    typealias Level = CrystalQuarryLevel
    typealias Plan = CrystalQuarryPlan
    typealias Move = CrystalQuarryMove
    typealias Action = CrystalQuarryAction
    typealias Puzzle = CrystalQuarryPuzzle
    typealias Solver = CrystalQuarrySolver
    typealias Generated = CrystalQuarryGeneratedLevel
    typealias Report = CrystalQuarryReport
    typealias Solution = CrystalQuarrySolution

    // MARK: - Catalog levels

    /// The plan length p of bands 1 … 5 (spec clarification Q2).
    static let planLengths: [Int] = [2, 2, 3, 3, 4]

    /// The 100 catalog levels in manifest order (cached by the catalog for the process; empty when generation fails,
    /// which the minimal-plan test reports).
    static let catalog: [Generated] = (try? CrystalQuarryCatalog.levels()) ?? []

    /// The two catalog levels with the smallest move space at the start in each band (ties keep manifest order).
    static let smallest: [Generated] = {
        var result: [Generated] = []
        for band in 1...5 {
            var inBand: [Generated] = []
            for generated in catalog where generated.entry.band == band { inBand.append(generated) }
            var chosen: [Int] = []
            for _ in 0..<2 {
                var best: Int? = nil
                for index in 0..<inBand.count where !chosen.contains(index) {
                    if let current = best {
                        if inBand[index].difficulty.moveSpace < inBand[current].difficulty.moveSpace { best = index }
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

    /// The counting sweeps of the smallest levels, computed once and shared by the work and loss tests.
    static let sweeps: [(generated: Generated, sweep: Sweep)] = {
        var result: [(generated: Generated, sweep: Sweep)] = []
        for generated in smallest {
            result.append((generated: generated, sweep: sweep(generated.level, depth: generated.solution.length)))
        }
        return result
    }()

    /// The band's plan length p of `generated`.
    static func planLength(_ generated: Generated) -> Int {
        planLengths[generated.entry.band - 1]
    }

    // MARK: - Independent enumeration

    /// What an enumeration of every action sequence shorter than a length found.
    struct Enumeration {
        /// The distinct plans first reached at each length 0 … length − 1.
        var firstReached: [Int]
        /// The action sequences judged (every sequence, repeats included).
        var sequences: Int
        /// The judged sequences whose plan wins.
        var wins: Int
    }

    /// Enumerates every move sequence of fewer than `length` moves through the puzzle's moves and applies, depth first
    /// with no visited set and no loss order, judging the plan of every sequence by the kernel's commit report (the
    /// verdict of a plan already judged is reused; every sequence is still walked and counted).
    static func enumerate(_ level: Level, below length: Int) -> Enumeration {
        if length <= 0 { return Enumeration(firstReached: [], sequences: 0, wins: 0) }
        let puzzle = Puzzle(level: level)
        var reached: [Set<Plan>] = Array(repeating: [], count: length)
        var verdicts: [Plan: Bool] = [:]
        var sequences: Int = 0
        var wins: Int = 0
        var stack: [(state: Puzzle.Position, depth: Int)] = [(puzzle.initialState, 0)]
        while let (state, depth) = stack.popLast() {
            sequences += 1
            let won: Bool
            if let known = verdicts[state.plan] {
                won = known
            } else {
                won = CrystalQuarryRock.report(level, plan: state.plan).wins
                verdicts[state.plan] = won
            }
            if won { wins += 1 }
            reached[depth].insert(state.plan)
            if depth + 1 >= length { continue }
            for move in puzzle.moves(in: state) {
                if let next = puzzle.apply(move, to: state) { stack.append((next, depth + 1)) }
            }
        }
        var seen: Set<Plan> = []
        var firstReached: [Int] = []
        for depth in 0..<length {
            var fresh: Int = 0
            for plan in reached[depth] where !seen.contains(plan) { fresh += 1 }
            seen.formUnion(reached[depth])
            firstReached.append(fresh)
        }
        return Enumeration(firstReached: firstReached, sequences: sequences, wins: wins)
    }

    /// What a counting sweep in the solver's order found.
    struct Sweep {
        /// The plans judged until the first winner, the start included.
        var judged: Int
        /// The depth of the first winner, or nil when none was found within the limit.
        var winnerAt: Int?
        /// Whether every judged report had loss 0 exactly when it won.
        var lossAgrees: Bool
        /// The smallest loss among the plans of the depths below the winner's, the start included.
        var nearestBelow: Int
    }

    /// A breadth-first sweep to `limit` that expands each layer in ascending loss (stable) and the puzzle's move
    /// order, counting the plans judged until the first winner and checking the loss against every report.
    static func sweep(_ level: Level, depth limit: Int) -> Sweep {
        let puzzle = Puzzle(level: level)
        var seen: Set<Plan> = [level.start]
        let startReport: Report = CrystalQuarryRock.report(level, plan: level.start)
        let startLoss: Int = Solver.loss(level, startReport)
        var lossAgrees: Bool = (startLoss == 0) == startReport.wins
        var judged: Int = 1
        var nearestBelow: Int = startLoss
        var layer: [(plan: Plan, loss: Int)] = [(level.start, startLoss)]
        for depth in 0..<limit {
            var ordered: [(offset: Int, plan: Plan, loss: Int)] = []
            for (offset, item) in layer.enumerated() { ordered.append((offset, item.plan, item.loss)) }
            ordered.sort { a, b in a.loss != b.loss ? a.loss < b.loss : a.offset < b.offset }
            var next: [(plan: Plan, loss: Int)] = []
            for item in ordered {
                let state = Puzzle.Position(plan: item.plan, actionsSpent: depth)
                for move in puzzle.moves(in: state) {
                    guard let after = puzzle.apply(move, to: state) else { continue }
                    if seen.contains(after.plan) { continue }
                    seen.insert(after.plan)
                    judged += 1
                    let report: Report = CrystalQuarryRock.report(level, plan: after.plan)
                    let loss: Int = Solver.loss(level, report)
                    if (loss == 0) != report.wins { lossAgrees = false }
                    if report.wins {
                        return Sweep(judged: judged, winnerAt: depth + 1, lossAgrees: lossAgrees,
                                     nearestBelow: nearestBelow)
                    }
                    next.append((after.plan, loss))
                }
            }
            for item in next where item.loss < nearestBelow { nearestBelow = item.loss }
            layer = next
        }
        return Sweep(judged: judged, winnerAt: nil, lossAgrees: lossAgrees, nearestBelow: nearestBelow)
    }

    /// A report of `level` with only the exposed nodes and the failure set (the other fields empty).
    static func report(exposed: [Int], failure: CrystalQuarryFailure?) -> Report {
        Report(chunks: [], pieces: [], pieceNames: [], steps: [], energySpent: 0, energyLeft: 0, lifted: [],
               supported: [], supportGraph: [], exposedNodes: exposed, exposedSeams: [], failure: failure)
    }

    // MARK: - Tests

    /// Every catalog level has a plan of its band's length p ending with the one commit, per-depth counts for depths
    /// 0 … p − 1 with the start alone at depth 0, and a stored witness length of p.
    @Test func testCrystalQuarryPlansAreMinimal() {
        #expect(Self.catalog.count == 100)
        for generated in Self.catalog {
            let p: Int = Self.planLength(generated)
            let solution: Solution = generated.solution
            #expect(solution.length == p, "level \(generated.entry.number)")
            #expect(solution.countsByDepth.count == p, "level \(generated.entry.number)")
            #expect(solution.countsByDepth.first == 1, "level \(generated.entry.number)")
            #expect(solution.actions.last == .commit, "level \(generated.entry.number)")
            var commits: Int = 0
            for action in solution.actions where action == .commit { commits += 1 }
            #expect(commits == 1, "level \(generated.entry.number)")
            #expect(generated.difficulty.witnessLength == p, "level \(generated.entry.number)")
            #expect(generated.difficulty.searchedBelow == solution.countsByDepth.reduce(0, +),
                    "level \(generated.entry.number)")
        }
    }

    /// The independent enumeration on the two smallest levels per band: no sequence shorter than the plan wins, the
    /// distinct plans first reached at each length equal the solver's per-depth counts, and the plan's moves go through
    /// the puzzle's moves to a win.
    @Test func testCrystalQuarryIndependentEnumeration() {
        #expect(Self.smallest.count == 10)
        for generated in Self.smallest {
            let level: Level = generated.level
            let solution: Solution = generated.solution
            let found: Enumeration = Self.enumerate(level, below: solution.length)
            #expect(found.wins == 0, "level \(generated.entry.number)")
            #expect(found.firstReached == solution.countsByDepth, "level \(generated.entry.number)")
            #expect(found.sequences >= solution.countsByDepth.reduce(0, +), "level \(generated.entry.number)")
            let puzzle = Puzzle(level: level)
            var state: Puzzle.Position = puzzle.initialState
            var followed: Bool = true
            for move in solution.moves {
                if !puzzle.moves(in: state).contains(move) { followed = false; break }
                guard let next = puzzle.apply(move, to: state) else { followed = false; break }
                state = next
            }
            #expect(followed, "level \(generated.entry.number)")
            #expect(puzzle.isSolved(state), "level \(generated.entry.number)")
        }
    }

    /// The work is the plans judged (counted, never timed): on the smallest levels it equals a recount in the solver's
    /// order — the start, every plan first reached below the plan's depth and the plans of the plan's depth judged up to
    /// the first winner — and the nearest miss's loss equals the smallest loss below; every catalog level stays within
    /// the bound.
    @Test func testCrystalQuarryWorkCountsJudgedPlans() {
        #expect(Solver.workBound == 50_000)
        for item in Self.sweeps {
            let generated: Generated = item.generated
            let solution: Solution = generated.solution
            let swept: Sweep = item.sweep
            let below: Int = solution.countsByDepth.reduce(0, +)
            #expect(swept.winnerAt == solution.length, "level \(generated.entry.number)")
            #expect(solution.work == swept.judged, "level \(generated.entry.number)")
            #expect(solution.work > below, "level \(generated.entry.number)")
            #expect(solution.nearestMissLoss == swept.nearestBelow, "level \(generated.entry.number)")
        }
        for generated in Self.catalog {
            #expect(generated.solution.work <= Solver.workBound, "level \(generated.entry.number)")
            #expect(generated.solution.work > generated.solution.countsByDepth.reduce(0, +),
                    "level \(generated.entry.number)")
            #expect(generated.difficulty.work == generated.solution.work, "level \(generated.entry.number)")
        }
    }

    /// The loss formula: 16 per buried target, 1 024 more on `energy`, `cleaved`, `carried` or `collapse`, nothing
    /// more on `buried`, 0 for a winning report; loss 0 exactly for wins on every plan the sweeps judged; the start
    /// and the nearest miss lose, and the nearest miss's loss and failure agree with the kernel.
    @Test func testCrystalQuarryLossFormula() throws {
        let generated: Generated = try #require(Self.catalog.last)
        let level: Level = generated.level
        var targets: [Int] = []
        for index in 0..<level.nodes.count where level.nodes[index].kind == .target { targets.append(index) }
        #expect(!targets.isEmpty)
        let plane: CrystalQuarryPlane = level.planes[0]
        let cell: CrystalQuarryCell = level.seeds[0]
        let none: Int = targets.count
        #expect(Solver.loss(level, Self.report(exposed: targets, failure: nil)) == 0)
        #expect(Solver.loss(level, Self.report(exposed: [], failure: .buried(node: targets[0]))) == 16 * none)
        let failures: [CrystalQuarryFailure] = [
            .energy(step: 0, plane: plane, piece: cell, cost: 3, energyLeft: 1),
            .cleaved(step: 0, seam: 0),
            .carried(piece: cell, node: 0),
            .collapse(piece: cell),
        ]
        for failure in failures {
            #expect(Solver.loss(level, Self.report(exposed: targets, failure: failure)) == 1_024, "\(failure)")
            #expect(Solver.loss(level, Self.report(exposed: [], failure: failure)) == 1_024 + 16 * none,
                    "\(failure)")
        }
        let partial: [Int] = Array(targets.dropFirst())
        #expect(Solver.loss(level, Self.report(exposed: partial, failure: .buried(node: targets[0]))) == 16)
        for item in Self.sweeps {
            #expect(item.sweep.lossAgrees, "level \(item.generated.entry.number)")
        }
        for generated in Self.catalog {
            let level: Level = generated.level
            let solution: Solution = generated.solution
            #expect(!level.startReport.wins, "level \(generated.entry.number)")
            #expect(Solver.loss(level, level.startReport) > 0, "level \(generated.entry.number)")
            #expect(solution.nearestMissLoss > 0, "level \(generated.entry.number)")
            #expect(solution.nearestMissLoss <= Solver.loss(level, level.startReport),
                    "level \(generated.entry.number)")
            let missReport: Report = CrystalQuarryRock.report(level, plan: solution.nearestMiss)
            #expect(Solver.loss(level, missReport) == solution.nearestMissLoss, "level \(generated.entry.number)")
            #expect(missReport.failure == solution.nearestMissFailure, "level \(generated.entry.number)")
            #expect(generated.difficulty.nearestMiss == solution.nearestMissLoss, "level \(generated.entry.number)")
            let plan: Plan = try #require(solution.plan(level), "level \(generated.entry.number)")
            #expect(Solver.loss(level, CrystalQuarryRock.report(level, plan: plan)) == 0,
                    "level \(generated.entry.number)")
        }
    }

    /// Every catalog plan replays through the play to `won` within the budget: its actions are the moves' splits and
    /// lifts (a select only before a split on another plane) then the commit, and the play's report wins.
    @Test func testCrystalQuarryPlansReplayThroughPlay() throws {
        for generated in Self.catalog {
            let level: Level = generated.level
            let solution: Solution = generated.solution
            #expect(Solver.actions(level, solution.moves) == solution.actions, "level \(generated.entry.number)")
            var steps: Int = 0
            for action in solution.actions {
                switch action {
                case .split, .lift: steps += 1
                default: break
                }
            }
            #expect(steps == solution.moves.count, "level \(generated.entry.number)")
            var play = CrystalQuarryPlay(level: level)
            try play.handle(.begin)
            if play.stage == .tutorial { try play.handle(.dismissTutorial) }
            for action in solution.actions { try play.apply(action, expecting: play.fingerprint) }
            #expect(play.stage == .won, "level \(generated.entry.number)")
            #expect(play.report.wins, "level \(generated.entry.number)")
            #expect(Solver.loss(level, play.report) == 0, "level \(generated.entry.number)")
            #expect(play.plan == solution.plan(level), "level \(generated.entry.number)")
            #expect(play.actionsSpent <= level.budget, "level \(generated.entry.number)")
            #expect(Solver.replay(level, solution.actions) == play.report, "level \(generated.entry.number)")
        }
    }

    /// On the smallest levels `solve` returns nil for every depth limit below the minimal length and the same
    /// solution at and above it.
    @Test func testCrystalQuarrySolveNilBelowMinimalLength() {
        for generated in Self.smallest {
            let length: Int = generated.solution.length
            for depth in 0..<length {
                #expect(Solver.solve(generated.level, maxDepth: depth) == nil,
                        "level \(generated.entry.number) depth \(depth)")
            }
            #expect(Solver.solve(generated.level, maxDepth: length) == generated.solution,
                    "level \(generated.entry.number)")
            #expect(Solver.solve(generated.level, maxDepth: length + 1) == generated.solution,
                    "level \(generated.entry.number)")
        }
    }
}
