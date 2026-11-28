// ErosionPainterSolverTests — feature 522 (R02-G23-02) T-R02G2302-004 (FR-R02G2302-002; SC-R02G2302-001, 002, 005;
// clarification Q3; research R3, R5). The breadth-first solver of Erosion Painter, on generated catalog levels (the
// first four manifest entries of each band, generated in manifest order within the band — the first of a band with no
// previous level — and cached per process):
// - minimal plans: the solver's plan has the band's length p on every sampled level, ends with the run, and `solve`
//   with a depth limit below the length returns nil;
// - an independent enumeration of every action sequence shorter than the plan through `ErosionPainterPuzzle` moves
//   (no visited set, no loss order) on the two sampled levels with the smallest move space in each band judges every
//   sequence's arrangement: none wins, the number first reached at each length equals `countsByDepth`, and the plan's
//   own sequence goes through the puzzle's moves to a win (only the judge's verdict per arrangement is memoised);
// - the work: the arrangements judged, the start included — every arrangement first reached below the plan plus the
//   ones of the plan's depth judged before the first winner in the loss order — within `workBound` (20 000);
// - the nearest miss is the smallest loss below the plan, its arrangement and failure agree with the kernel;
// - the loss is 0 exactly for winning reports and positive otherwise (research R5);
// - the stored difficulty agrees with the level and the solution;
// - the plan replays through `ErosionPainterPlay` to `won` within the budget.
// Plain loops, explicit types, no clock. Modelled on `MyceliumArchitectSolverTests` (feature 512).
import Foundation
import Testing
import VisualCoreSimulation
@testable import ErosionPainterCore

@Suite struct ErosionPainterSolverTests {
    typealias Level = ErosionPainterLevel
    typealias Arrangement = ErosionPainterArrangement
    typealias Action = ErosionPainterAction
    typealias Puzzle = ErosionPainterPuzzle
    typealias Solver = ErosionPainterSolver
    typealias Generated = ErosionPainterGeneratedLevel
    typealias Report = ErosionPainterReport

    // MARK: - Generated levels

    /// The plan length p of bands 1 … 5 (spec clarification Q2; never changed by research R4).
    static let planLengths: [Int] = [1, 2, 3, 3, 4]

    /// The sampled levels per band: the first `perBand` manifest entries of each band.
    static let perBand: Int = 4

    /// The sampled generated levels, band by band in manifest order (generated once per process; within a band each
    /// entry gets the previous sampled level, the first of a band none).
    static let sample: [Generated] = {
        var result: [Generated] = []
        for band in 1...5 {
            var previous: Level? = nil
            var taken: Int = 0
            for entry in ErosionPainterManifest.entries where entry.band == band && taken < perBand {
                if let generated = try? ErosionPainterGenerator.generate(entry, previous: previous) {
                    result.append(generated)
                    previous = generated.level
                }
                taken += 1
            }
        }
        return result
    }()

    /// The full sweeps of the smallest sampled level of each band (the first of ``smallest`` per band), computed once
    /// and shared by the work and loss tests so each stays well under 10 s.
    static let sweeps: [(generated: Generated, sweep: Sweep)] = {
        var result: [(generated: Generated, sweep: Sweep)] = []
        var seen: Set<Int> = []
        for generated in smallest where !seen.contains(generated.entry.band) {
            seen.insert(generated.entry.band)
            result.append((generated: generated, sweep: sweep(generated.level, depth: length(generated.solution))))
        }
        return result
    }()

    /// The two sampled levels with the smallest move space at the start in each band (ties keep manifest order).
    static let smallest: [Generated] = {
        var result: [Generated] = []
        for band in 1...5 {
            var inBand: [Generated] = []
            for generated in sample where generated.entry.band == band { inBand.append(generated) }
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

    /// The plan length of `solution`: its actions without the final run.
    static func length(_ solution: ErosionPainterSolution) -> Int {
        solution.actions.count - 1
    }

    // MARK: - Independent enumeration

    /// What an enumeration of every action sequence shorter than `length` found.
    struct Enumeration {
        /// The distinct arrangements first reached at each length 0 … length − 1.
        var firstReached: [Int]
        /// The action sequences judged (every sequence, repeats included).
        var sequences: Int
        /// The judged sequences whose arrangement wins.
        var wins: Int
    }

    /// Enumerates every action sequence of fewer than `length` actions through the puzzle's moves and applies, with no
    /// visited set and no loss order, judging the arrangement of every sequence by the erosion (the verdict of an
    /// arrangement already judged is reused; every sequence is still walked and counted).
    static func enumerate(_ level: Level, below length: Int) -> Enumeration {
        let puzzle = Puzzle(level: level)
        var reached: [Set<Arrangement>] = Array(repeating: [], count: max(length, 0))
        var verdicts: [Arrangement: Bool] = [:]
        var sequences: Int = 0
        var wins: Int = 0
        if length <= 0 { return Enumeration(firstReached: [], sequences: 0, wins: 0) }
        var stack: [(state: Puzzle.Position, depth: Int)] = [(puzzle.initialState, 0)]
        while let (state, depth) = stack.popLast() {
            sequences += 1
            let won: Bool
            if let known = verdicts[state.arrangement] {
                won = known
            } else {
                won = ErosionPainterErosion.report(level, arrangement: state.arrangement).wins
                verdicts[state.arrangement] = won
            }
            if won { wins += 1 }
            reached[depth].insert(state.arrangement)
            if depth + 1 >= length { continue }
            for move in puzzle.moves(in: state) {
                if let next = puzzle.apply(move, to: state) { stack.append((next, depth + 1)) }
            }
        }
        var seen: Set<Arrangement> = []
        var firstReached: [Int] = []
        for depth in 0..<length {
            var fresh: Int = 0
            for arrangement in reached[depth] where !seen.contains(arrangement) { fresh += 1 }
            seen.formUnion(reached[depth])
            firstReached.append(fresh)
        }
        return Enumeration(firstReached: firstReached, sequences: sequences, wins: wins)
    }

    /// What a counting sweep in the solver's order found.
    struct Sweep {
        /// The arrangements judged until the first winner, the start included.
        var judged: Int
        /// The distinct arrangements first reached at the depth of the first winner.
        var lastLayer: Int
        /// Whether every judged report had loss 0 exactly when it won.
        var lossAgrees: Bool
        /// The arrangements judged in all (to the end of the winner's depth).
        var total: Int
        /// The smallest loss among the arrangements of the depths below the winner's, the start included.
        var nearestBelow: Int
    }

    /// A breadth-first sweep to `depth` that expands each layer in ascending loss (stable) and the puzzle's move
    /// order, counting the arrangements judged until the first winner and checking the loss against every report.
    static func sweep(_ level: Level, depth limit: Int) -> Sweep {
        let puzzle = Puzzle(level: level)
        var seen: Set<Arrangement> = [level.start]
        let startReport: Report = ErosionPainterErosion.report(level, arrangement: level.start)
        let startLoss: Int = Solver.loss(level, startReport)
        var lossAgrees: Bool = (startLoss == 0) == startReport.wins
        var judged: Int = 1
        var winnerAt: Int? = nil
        var total: Int = 1
        var lastLayer: Int = 0
        var nearestBelow: Int = startLoss
        var layer: [(arrangement: Arrangement, loss: Int)] = [(level.start, startLoss)]
        for depth in 0..<limit {
            var ordered: [(offset: Int, arrangement: Arrangement, loss: Int)] = []
            for (offset, item) in layer.enumerated() { ordered.append((offset, item.arrangement, item.loss)) }
            ordered.sort { a, b in a.loss != b.loss ? a.loss < b.loss : a.offset < b.offset }
            var next: [(arrangement: Arrangement, loss: Int)] = []
            for item in ordered {
                let state = Puzzle.Position(arrangement: item.arrangement, actionsSpent: depth)
                for move in puzzle.moves(in: state) {
                    guard let after = puzzle.apply(move, to: state) else { continue }
                    if seen.contains(after.arrangement) { continue }
                    seen.insert(after.arrangement)
                    total += 1
                    let report: Report = ErosionPainterErosion.report(level, arrangement: after.arrangement)
                    let loss: Int = Solver.loss(level, report)
                    if (loss == 0) != report.wins { lossAgrees = false }
                    if winnerAt == nil {
                        judged += 1
                        if report.wins { winnerAt = depth + 1 }
                    }
                    next.append((after.arrangement, loss))
                }
            }
            lastLayer = next.count
            if winnerAt != nil { break }
            for item in next where item.loss < nearestBelow { nearestBelow = item.loss }
            layer = next
        }
        return Sweep(judged: judged, lastLayer: lastLayer, lossAgrees: lossAgrees, total: total,
                     nearestBelow: nearestBelow)
    }

    // MARK: - Tests

    /// Every sampled entry generates, and its solver plan has the band's length p and ends with the run; re-solving
    /// gives the same solution.
    @Test func testErosionPainterPlansAreMinimal() {
        #expect(Self.sample.count == 5 * Self.perBand)
        for generated in Self.sample {
            let p: Int = Self.planLengths[generated.entry.band - 1]
            let solution: ErosionPainterSolution = generated.solution
            #expect(Self.length(solution) == p, "entry \(generated.entry.number)")
            #expect(solution.countsByDepth.count == p, "entry \(generated.entry.number)")
            #expect(solution.actions.last == .run, "entry \(generated.entry.number)")
            var runs: Int = 0
            for action in solution.actions where action == .run { runs += 1 }
            #expect(runs == 1, "entry \(generated.entry.number)")
            let again: ErosionPainterSolution? = Solver.solve(generated.level, maxDepth: p)
            #expect(again == solution, "entry \(generated.entry.number)")
            #expect(generated.difficulty.witnessLength == p, "entry \(generated.entry.number)")
        }
    }

    /// The independent enumeration: no sequence shorter than the plan wins, the arrangements first reached at each
    /// length equal the solver's per-depth counts, and the plan goes through the puzzle's moves to a win.
    @Test func testErosionPainterIndependentEnumeration() {
        #expect(Self.smallest.count == 10)
        for generated in Self.smallest {
            let level: Level = generated.level
            let solution: ErosionPainterSolution = generated.solution
            let found: Enumeration = Self.enumerate(level, below: Self.length(solution))
            #expect(found.wins == 0, "entry \(generated.entry.number)")
            #expect(found.firstReached == solution.countsByDepth, "entry \(generated.entry.number)")
            #expect(found.sequences >= solution.countsByDepth.reduce(0, +), "entry \(generated.entry.number)")
            let puzzle = Puzzle(level: level)
            var state: Puzzle.Position = puzzle.initialState
            var followed: Bool = true
            for action in solution.actions.dropLast() {
                if !puzzle.moves(in: state).contains(action) { followed = false; break }
                guard let next = puzzle.apply(action, to: state) else { followed = false; break }
                state = next
            }
            #expect(followed, "entry \(generated.entry.number)")
            #expect(puzzle.isSolved(state), "entry \(generated.entry.number)")
        }
    }

    /// On the smallest sampled level of each band, the work is the arrangements judged: the start, every arrangement first reached below the plan, and the
    /// arrangements of the plan's depth judged in the loss order up to the first winner; it stays within the bound.
    @Test func testErosionPainterWorkCountsJudgedArrangements() {
        #expect(Solver.workBound == 20_000)
        for item in Self.sweeps {
            let generated: Generated = item.generated
            let solution: ErosionPainterSolution = generated.solution
            let swept: Sweep = item.sweep
            let below: Int = solution.countsByDepth.reduce(0, +)
            #expect(solution.work == swept.judged, "entry \(generated.entry.number)")
            #expect(solution.work > below, "entry \(generated.entry.number)")
            #expect(solution.work <= below + swept.lastLayer, "entry \(generated.entry.number)")
            #expect(solution.nearestMissLoss == swept.nearestBelow, "entry \(generated.entry.number)")
        }
        for generated in Self.sample {
            #expect(generated.solution.work <= Solver.workBound, "entry \(generated.entry.number)")
            #expect(generated.solution.work >= 2, "entry \(generated.entry.number)")
        }
    }

    /// The loss is 0 exactly for winning reports: every arrangement reached to the plan's depth, the start and the
    /// plan's arrangement; the nearest miss's loss is positive and agrees with its arrangement and failure.
    @Test func testErosionPainterLossZeroExactlyForWins() {
        for item in Self.sweeps {
            let generated: Generated = item.generated
            let swept: Sweep = item.sweep
            #expect(swept.lossAgrees, "entry \(generated.entry.number)")
            #expect(swept.total >= generated.solution.work, "entry \(generated.entry.number)")
        }
        for generated in Self.sample {
            let level: Level = generated.level
            let solution: ErosionPainterSolution = generated.solution
            #expect(!level.startReport.wins, "entry \(generated.entry.number)")
            #expect(Solver.loss(level, level.startReport) > 0, "entry \(generated.entry.number)")
            #expect(solution.nearestMissLoss > 0, "entry \(generated.entry.number)")
            let missReport: Report = ErosionPainterErosion.report(level, arrangement: solution.nearestMiss)
            #expect(Solver.loss(level, missReport) == solution.nearestMissLoss, "entry \(generated.entry.number)")
            #expect(missReport.failure == solution.nearestMissFailure, "entry \(generated.entry.number)")
            #expect(solution.nearestMissFailure != nil, "entry \(generated.entry.number)")
            #expect(solution.nearestMissLoss <= Solver.loss(level, level.startReport),
                    "entry \(generated.entry.number)")
        }
    }

    /// The stored difficulty agrees with the level, the puzzle's start moves and the solution.
    @Test func testErosionPainterDifficultyAgrees() {
        for generated in Self.sample {
            let level: Level = generated.level
            let solution: ErosionPainterSolution = generated.solution
            let difficulty: ErosionPainterDifficulty = generated.difficulty
            let puzzle = Puzzle(level: level)
            #expect(difficulty.witnessLength == Self.length(solution), "entry \(generated.entry.number)")
            #expect(difficulty.canyonCells == level.canyon.count, "entry \(generated.entry.number)")
            #expect(difficulty.boardCells == level.width * level.height, "entry \(generated.entry.number)")
            #expect(difficulty.ridges == level.ridges.count, "entry \(generated.entry.number)")
            #expect(difficulty.basinCells == level.basin.count, "entry \(generated.entry.number)")
            #expect(difficulty.editableCells == level.editable.count, "entry \(generated.entry.number)")
            #expect(difficulty.rainSites == (level.rainSites?.count ?? 0), "entry \(generated.entry.number)")
            #expect(difficulty.moveSpace == puzzle.moves(in: puzzle.initialState).count,
                    "entry \(generated.entry.number)")
            #expect(difficulty.searchedBelow == solution.countsByDepth.reduce(0, +), "entry \(generated.entry.number)")
            #expect(difficulty.work == solution.work, "entry \(generated.entry.number)")
            #expect(difficulty.nearestMiss == solution.nearestMissLoss, "entry \(generated.entry.number)")
        }
    }

    /// Every sampled plan replays through the play to `won` within the budget, its run last; the arrangement actions
    /// alone leave a winning report and a truncated plan does not win.
    @Test func testErosionPainterPlansReplayThroughPlay() throws {
        for generated in Self.sample {
            let actions: [Action] = generated.solution.actions
            var play = ErosionPainterPlay(level: generated.level)
            try play.handle(.begin)
            if play.stage == .tutorial { try play.handle(.dismissTutorial) }
            for action in actions.dropLast() { try play.apply(action, expecting: play.fingerprint) }
            #expect(play.report.wins, "entry \(generated.entry.number)")
            #expect(Solver.loss(generated.level, play.report) == 0, "entry \(generated.entry.number)")
            try play.apply(.run, expecting: play.fingerprint)
            #expect(play.stage == .won, "entry \(generated.entry.number)")
            #expect(play.actionsSpent == Self.length(generated.solution), "entry \(generated.entry.number)")
            #expect(play.actionsSpent <= generated.level.budget, "entry \(generated.entry.number)")
            var truncated = ErosionPainterPlay(level: generated.level)
            try truncated.handle(.begin)
            if truncated.stage == .tutorial { try truncated.handle(.dismissTutorial) }
            for action in actions.dropLast(2) { try truncated.apply(action, expecting: truncated.fingerprint) }
            try truncated.apply(.run, expecting: truncated.fingerprint)
            #expect(truncated.stage == .failed, "entry \(generated.entry.number) won with a shorter plan")
        }
    }

    /// `solve` returns nil when the depth limit is below the minimal length, and the same plan above it.
    @Test func testErosionPainterSolveNilBelowMinimalLength() {
        for generated in Self.smallest {
            let length: Int = Self.length(generated.solution)
            for depth in 0..<length {
                #expect(Solver.solve(generated.level, maxDepth: depth) == nil,
                        "entry \(generated.entry.number) depth \(depth)")
            }
            #expect(Solver.solve(generated.level, maxDepth: length + 1)?.actions == generated.solution.actions,
                    "entry \(generated.entry.number)")
        }
    }

    /// With rain sites, the start's move list holds rains only on rain sites (ascending) after the edits of the
    /// editable cells, and a rain off a site is refused by the puzzle.
    @Test func testErosionPainterMovesUseRainSitesOnly() throws {
        for generated in Self.smallest {
            let level: Level = generated.level
            let sites: [ErosionPainterCell] = try #require(level.rainSites, "entry \(generated.entry.number)")
            let puzzle = Puzzle(level: level)
            let moves: [Action] = puzzle.moves(in: puzzle.initialState)
            var rains: [ErosionPainterCell] = []
            for move in moves {
                if case .rain(let cell) = move { rains.append(cell) }
            }
            for cell in rains { #expect(sites.contains(cell), "entry \(generated.entry.number) rain off a site") }
            #expect(rains == rains.sorted(), "entry \(generated.entry.number)")
            var offSite: ErosionPainterCell? = nil
            for row in 0..<level.height where offSite == nil {
                for column in 0..<level.width {
                    let cell = ErosionPainterCell(column: column, row: row)
                    if !sites.contains(cell) && !level.outlets.contains(cell) && !level.fixedRain.contains(cell) {
                        offSite = cell
                        break
                    }
                }
            }
            let cell: ErosionPainterCell = try #require(offSite)
            #expect(puzzle.apply(.rain(cell), to: puzzle.initialState) == nil, "entry \(generated.entry.number)")
        }
    }
}
