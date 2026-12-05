// ColorAlchemySpiresSolverTests — feature R03-G05-02 T-R03G0502-007 (agent D) (FR-R03G0502-001 … 006, 008, 012;
// SC-R03G0502-001 … 003, 007; clarifications 1 … 4 and the second pass; contracts/color-alchemy-spires-solver.md).
// The solver against an in-test brute force that judges every stacking with `ColorAlchemySpiresPuzzle.isSolved` only:
// odometer order over the plinths' ranks (ascending cell order, the last plinth fastest, each rank a stack of
// `BoundedStacks` over the tray's kinds and the level's heights); cost Σ `BoundedStacks.distance` from the start over
// the plinths, ties by the changed plinths, then by the first stacking met (the lexicographically least rank vector).
// Every R03-G05-01 fixture with at most 4,096 stackings (cas-01-pair and cas-03-rock) and the 26 small levels of
// `SpireSolverFixtures` give the same result kind, target, move count, changed plinths, solving count and contrast;
// the moves are the lifts-first plan and the puzzle accepts each one from the start; the certificate lists exactly the
// brute force's solving rank vectors. The early-deciding search equals plain enumeration (the internal
// `checkAtFullDepth` variant, whose work is 1 + d + d² + … + dⁿ) on all of them, including cas-s09, whose only solution
// builds the second plinth of pair (0, 1) last (counterexample 2) and needs the disc plinth 1 holds at the start, and
// cas-s07, whose beam 0 crosses only fixed spires and a rock (depth 0). Decision depths are hand-worked on four levels.
// Budget: `undecided(work: budget)` below the need, the full result with an ample budget. cas-10-impossible gives
// `unsolvable` with a certificate; a solving start gives `trivial` with 0 moves; refusals carry "r3-g05.solver".
//
// The small levels (`SpireSolverFixtures`, budget 10; each checked by hand to be valid: tray ascending, stock within
// counts, no fixed conflict, start not solved; at most 4,096 stackings each): s01 one plinth; s02 two plinths, one disc
// (2 solutions); s03 one disc needed by two plinths (counterexample 1, unsolvable through the tray); s04 a fixed spire
// beside two plinths; s05 a rock between two plinths of one row; s06 two heights over a beam at height 0; s07 a fixed
// row (beam decided at depth 0, holding); s08 the same row failing (a root dead end); s09 lifts first and the pair's
// second plinth last; s10 no plinth at all; s11 six plinths of one kind; s12 three kinds on six plinths (4,096
// stackings); s13 three heights with a starting disc; s14 starting stacks and a fixed spire; s15 unsolvable through a
// pair; s16 a wrap-around turn (δ 11); s17 two heights, two kinds; s18 four kinds; s19 a two-disc fixed spire; s20 a
// tie on the move count broken by the changed plinths, again needing a disc another plinth holds; s21 a column only;
// s22 … s26 one row of three plinths for targets 2, 4, 6, 8 and 10. Explicit types, plain loops, fixed values; no
// random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

/// The small levels of the solver tests, built from the R03-G05-01 fixture builders.
enum SpireSolverFixtures {
    typealias Level = ColorAlchemySpiresLevel
    typealias E = ColorAlchemySpiresError
    typealias F = ColorAlchemySpiresLevelTests

    /// The targets of the row family s22 … s26.
    static let lineTargets: [Int] = [2, 4, 6, 8, 10]

    /// The ids of the small levels, in test order.
    static var ids: [String] {
        var result: [String] = [
            "cas-s01-single", "cas-s02-two-ways", "cas-s03-one-disc-two-beams", "cas-s04-fixed-beside",
            "cas-s05-rock-in-line", "cas-s06-above-beam", "cas-s07-fixed-line", "cas-s08-fixed-line-fails",
            "cas-s09-lift-first", "cas-s10-no-plinth", "cas-s11-tie", "cas-s12-three-kinds", "cas-s13-tall",
            "cas-s14-start-stacks", "cas-s15-pair-blocks", "cas-s16-wrap", "cas-s17-two-heights",
            "cas-s18-four-kinds", "cas-s19-fixed-tall", "cas-s20-changed-tie", "cas-s21-column",
        ]
        for index in 0..<lineTargets.count { result.append("cas-s\(22 + index)-line-\(lineTargets[index])") }
        return result
    }

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// A level with budget 10 and heights 1 unless given.
    static func make(_ id: String, rows: Int, columns: Int, heights: Int = 1, cells: [SpireCell], tray: [DiscKind],
                     beams: [SpireBeam]) throws(E) -> Level {
        try Level(id: id, rows: rows, columns: columns, heights: heights, cells: cells, tray: tray, beams: beams,
                  budget: 10)
    }

    /// The small level `id` (see the file header).
    static func small(_ id: String) throws(E) -> Level {
        for index in 0..<lineTargets.count where id == "cas-s\(22 + index)-line-\(lineTargets[index])" {
            // 2 × 3: plinths 0, 1, 2 and rocks 3, 4, 5; δ 2 and δ 4, two discs each; row 0 from 0 to the target.
            return try make(id, rows: 2, columns: 3,
                            cells: F.board(6, [(3, F.rock()), (4, F.rock()), (5, F.rock())]),
                            tray: [F.kind(2, 2), F.kind(4, 2)], beams: [F.row(0, height: 0, 0, lineTargets[index])])
        }
        let r: SpireCell = F.rock()
        switch id {
        case "cas-s01-single":
            // Plinth 0 alone; one disc δ 3 for a turn of 3: target {0: [0]}, unique.
            return try make(id, rows: 2, columns: 2, cells: F.board(4, [(1, r), (2, r), (3, r)]),
                            tray: [F.kind(3, 1)], beams: [F.row(0, height: 0, 0, 3)])
        case "cas-s02-two-ways":
            // Plinths 0 and 1, one disc δ 3: either plinth (2 solutions); the tie goes to {1: [0]} (ranks (0, 1)).
            return try make(id, rows: 2, columns: 2, cells: F.board(4, [(2, r), (3, r)]),
                            tray: [F.kind(3, 1)], beams: [F.row(0, height: 0, 0, 3)])
        case "cas-s03-one-disc-two-beams":
            // Plinths 0 and 3, one disc δ 3, both rows need it: unsolvable through the tray (counterexample 1).
            return try make(id, rows: 2, columns: 2, cells: F.board(4, [(1, r), (2, r)]),
                            tray: [F.kind(3, 1)], beams: [F.row(0, height: 0, 0, 3), F.row(1, height: 0, 0, 3)])
        case "cas-s04-fixed-beside":
            // Fixed [0] (δ 2) on 0, plinths 1 and 2: row 0 needs 2 + 5, column 0 needs 2: target {1: [1]}, unique.
            return try make(id, rows: 2, columns: 2, cells: F.board(4, [(0, F.fixed([0])), (3, r)]),
                            tray: [F.kind(2, 2), F.kind(5, 2)],
                            beams: [F.row(0, height: 0, 0, 7), F.column(0, height: 0, 0, 2)])
        case "cas-s05-rock-in-line":
            // Plinths 0 and 2 with rock 1 between: 4 + 4 = 8: target {0: [0], 2: [0]}, unique.
            return try make(id, rows: 2, columns: 3, cells: F.board(6, [(1, r), (3, r), (4, r), (5, r)]),
                            tray: [F.kind(4, 2)], beams: [F.row(0, height: 0, 0, 8)])
        case "cas-s06-above-beam":
            // Two heights, beam at height 0 only: one plinth's bottom is δ 3, the other plinth empty (6 solutions).
            return try make(id, rows: 2, columns: 2, heights: 2, cells: F.board(4, [(2, r), (3, r)]),
                            tray: [F.kind(3, 2), F.kind(6, 1)], beams: [F.row(0, height: 0, 0, 3)])
        case "cas-s07-fixed-line", "cas-s08-fixed-line-fails":
            // Row 0 is fixed [0], rock, fixed [1]: 1 + 2 = 3 (s07 holds at depth 0; s08 wants 4 and fails at the
            // root). Row 1 is three plinths needing 1 + 2 (s07: 3 solutions, target {4: [1], 5: [0]}).
            let target: Int = id == "cas-s07-fixed-line" ? 3 : 4
            return try make(id, rows: 2, columns: 3, cells: F.board(6, [(0, F.fixed([0])), (1, r), (2, F.fixed([1]))]),
                            tray: [F.kind(1, 1), F.kind(2, 1)],
                            beams: [F.row(0, height: 0, 0, target), F.row(1, height: 0, 0, 3)])
        case "cas-s09-lift-first":
            // Plinth 1 starts with the only δ 3 disc; column 0 needs it on plinth 0 and row 0 needs 3 + 4: the only
            // solution {0: [0], 1: [1]} lifts it first and builds plinth 1 (pair (0, 1)'s second plinth) last.
            return try make(id, rows: 2, columns: 2, cells: F.board(4, [(1, F.plinth([0])), (2, r), (3, r)]),
                            tray: [F.kind(3, 1), F.kind(4, 1)],
                            beams: [F.row(0, height: 0, 0, 7), F.column(0, height: 0, 0, 3)])
        case "cas-s10-no-plinth":
            // Fixed [0] on 0 and 3, rocks 1 and 2 (no neighbouring fixed spires): row 0 arrives 1 ≠ 5, no variable.
            return try make(id, rows: 2, columns: 2, cells: [F.fixed([0]), r, r, F.fixed([0])],
                            tray: [F.kind(1, 1)], beams: [F.row(0, height: 0, 0, 5)])
        case "cas-s11-tie":
            return try make(id, rows: 2, columns: 3, cells: F.board(6), tray: [F.kind(6, 2)],
                            beams: [F.row(0, height: 0, 0, 6)])
        case "cas-s12-three-kinds":
            return try make(id, rows: 3, columns: 2, cells: F.board(6),
                            tray: [F.kind(1, 1), F.kind(3, 1), F.kind(8, 1)],
                            beams: [F.column(0, height: 0, 0, 4), F.column(1, height: 0, 0, 8)])
        case "cas-s13-tall":
            return try make(id, rows: 2, columns: 2, heights: 3,
                            cells: F.board(4, [(0, F.plinth([0])), (2, r), (3, r)]),
                            tray: [F.kind(2, 2), F.kind(7, 1)],
                            beams: [F.row(0, height: 0, 0, 9), F.row(0, height: 2, 0, 2)])
        case "cas-s14-start-stacks":
            return try make(id, rows: 2, columns: 2, heights: 2,
                            cells: F.board(4, [(0, F.plinth([0, 1])), (2, F.plinth([0])), (3, F.fixed([1]))]),
                            tray: [F.kind(2, 2), F.kind(5, 1)],
                            beams: [F.row(0, height: 1, 0, 10), F.column(1, height: 0, 0, 7)])
        case "cas-s15-pair-blocks":
            // Both plinths of row 0 need δ 3, but they are neighbours: unsolvable through pair (0, 1).
            return try make(id, rows: 2, columns: 2, cells: F.board(4, [(2, r), (3, r)]), tray: [F.kind(3, 2)],
                            beams: [F.row(0, height: 0, 0, 6)])
        case "cas-s16-wrap":
            return try make(id, rows: 3, columns: 2, cells: F.board(6), tray: [F.kind(11, 3)],
                            beams: [F.column(0, height: 0, 0, 10)])
        case "cas-s17-two-heights":
            return try make(id, rows: 2, columns: 2, heights: 2, cells: F.board(4, [(3, r)]),
                            tray: [F.kind(1, 2), F.kind(4, 2)],
                            beams: [F.row(0, height: 1, 0, 5), F.column(0, height: 0, 0, 5)])
        case "cas-s18-four-kinds":
            return try make(id, rows: 2, columns: 3, cells: F.board(6, [(3, r), (5, r)]),
                            tray: [F.kind(1, 1), F.kind(2, 1), F.kind(3, 1), F.kind(4, 1)],
                            beams: [F.row(0, height: 0, 0, 6), F.column(1, height: 0, 0, 6)])
        case "cas-s19-fixed-tall":
            return try make(id, rows: 2, columns: 3, heights: 2,
                            cells: F.board(6, [(1, F.fixed([1, 0])), (3, r), (5, r)]),
                            tray: [F.kind(2, 1), F.kind(9, 2)],
                            beams: [F.row(0, height: 1, 0, 11), F.column(1, height: 0, 0, 9)])
        case "cas-s20-changed-tie":
            // Start {0: [0], 1: [1], 3: [0]}; row 0 must sum to 0 and row 1 to 7 (δ 5 × 2, δ 7 × 1): row 0 empty and
            // the δ 7 disc alone in row 1, on plinth 2 or 3 (2 solutions). Both cost 4 moves; {3: [1]} changes 3
            // plinths, {2: [1]} changes 4, so the target is {3: [1]}: lift 0, lift 1, lift 3, place δ 7 on 3.
            return try make(id, rows: 2, columns: 2,
                            cells: F.board(4, [(0, F.plinth([0])), (1, F.plinth([1])), (3, F.plinth([0]))]),
                            tray: [F.kind(5, 2), F.kind(7, 1)],
                            beams: [F.row(0, height: 0, 0, 0), F.row(1, height: 0, 0, 7)])
        case "cas-s21-column":
            return try make(id, rows: 3, columns: 2, cells: F.board(6), tray: [F.kind(4, 3)],
                            beams: [F.column(1, height: 0, 0, 8)])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct ColorAlchemySpiresSolverTests {
    typealias Level = ColorAlchemySpiresLevel
    typealias Solver = ColorAlchemySpiresSolver
    typealias Field = ColorAlchemySpiresField
    typealias Puzzle = ColorAlchemySpiresPuzzle
    typealias F = ColorAlchemySpiresLevelTests
    typealias Small = SpireSolverFixtures

    /// The most stackings a brute-forced level may have: 4,096.
    static let stackingLimit: Int = 4_096

    // MARK: Variables and stackings

    /// The plinth cells of `level` in ascending cell order (the variables).
    static func plinths(_ level: Level) -> [Int] {
        var result: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { result.append(cell) }
        return result
    }

    /// One plinth's domain size: `BoundedStacks.count(tray, heights)`.
    static func domain(_ level: Level) -> Int {
        BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) ?? 0
    }

    /// The certificate's domain sizes: one ``domain(_:)`` per plinth.
    static func domainSizes(_ level: Level) -> [Int] {
        Array(repeating: domain(level), count: plinths(level).count)
    }

    /// The number of stackings, or nil above ``stackingLimit``.
    static func stackingCount(_ level: Level) -> Int? {
        var total: Int = 1
        for size in domainSizes(level) {
            total *= size
            if total > stackingLimit { return nil }
        }
        return total
    }

    /// The rank vector of stacking number `index` (the last plinth fastest).
    static func ranks(_ level: Level, index: Int) -> [Int] {
        let count: Int = plinths(level).count
        let size: Int = domain(level)
        var result: [Int] = Array(repeating: 0, count: count)
        var rest: Int = index
        var position: Int = count - 1
        while position >= 0 {
            result[position] = rest % size
            rest /= size
            position -= 1
        }
        return result
    }

    /// The board of `ranks`: every plinth its ranked stack, rocks empty, fixed spires as stored.
    static func board(_ level: Level, ranks: [Int]) -> SpireStacks {
        let cells: [Int] = plinths(level)
        var stacks: SpireStacks = level.startStacks
        for index in 0..<cells.count {
            guard let stack = BoundedStacks.stack(at: ranks[index], alphabet: level.tray.count,
                                                  maxHeight: level.heights) else {
                preconditionFailure("rank \(ranks[index]) inside the domain has a stack")
            }
            stacks.cells[cells[index]] = stack
        }
        return stacks
    }

    /// `start` with every plinth emptied (always a board of the level).
    static func emptied(_ level: Level) -> SpireStacks {
        var stacks: SpireStacks = level.startStacks
        for cell in plinths(level) { stacks.cells[cell] = [] }
        return stacks
    }

    // MARK: Brute force

    /// What the brute force found from one start.
    struct Brute {
        /// The best solving board, nil when none solves.
        let target: SpireStacks?
        /// Σ `BoundedStacks.distance` from the start to the target.
        let distance: Int
        /// The plinths whose stack differs between the start and the target.
        let changed: Int
        /// Every solving rank vector, in odometer order.
        let solving: [[Int]]
    }

    /// Every stacking of `level` judged with `ColorAlchemySpiresPuzzle.isSolved` only; the best is the least
    /// (distance, changed plinths), the first met (the least rank vector) on a tie.
    static func brute(_ level: Level, start: SpireStacks) -> Brute {
        let puzzle: Puzzle = Puzzle(level: level)
        let cells: [Int] = plinths(level)
        guard let total = stackingCount(level) else { preconditionFailure("\(level.id): too many stackings") }
        var target: SpireStacks? = nil
        var bestDistance: Int = 0
        var bestChanged: Int = 0
        var solving: [[Int]] = []
        for index in 0..<total {
            let vector: [Int] = ranks(level, index: index)
            let stacks: SpireStacks = board(level, ranks: vector)
            guard puzzle.isSolved(stacks) else { continue }
            solving.append(vector)
            var distance: Int = 0
            var changed: Int = 0
            for cell in cells {
                distance += BoundedStacks.distance(from: start.cells[cell], to: stacks.cells[cell])
                if start.cells[cell] != stacks.cells[cell] { changed += 1 }
            }
            if target == nil || distance < bestDistance || (distance == bestDistance && changed < bestChanged) {
                target = stacks
                bestDistance = distance
                bestChanged = changed
            }
        }
        return Brute(target: target, distance: bestDistance, changed: bestChanged, solving: solving)
    }

    /// The lifts-first plan from `start` to `target`, computed here without `BoundedStacks.edit`: for each plinth in
    /// cell order, a lift per disc above the common bottom part; then for each plinth, a place per disc above it.
    static func expectedMoves(_ level: Level, from start: SpireStacks, to target: SpireStacks) -> [SpireMove] {
        var lifts: [SpireMove] = []
        var places: [SpireMove] = []
        for cell in plinths(level) {
            let a: [Int] = start.cells[cell]
            let b: [Int] = target.cells[cell]
            var common: Int = 0
            while common < a.count && common < b.count && a[common] == b[common] { common += 1 }
            for _ in common..<a.count { lifts.append(.lift(cell: cell)) }
            for height in common..<b.count { places.append(.place(cell: cell, kind: b[height])) }
        }
        return lifts + places
    }

    /// The first field move from `target` that the field accepts and the judge does not solve, with its reason.
    static func expectedContrast(_ level: Level, target: SpireStacks) -> SpireContrast? {
        for move in Field.moves(level) {
            guard let next = Field.apply(move, to: target, in: level) else { continue }
            let judgement: SpireJudgement = Field.judge(level, stacks: next)
            guard let reason = judgement.reason else { continue }
            return SpireContrast(move: move, reason: reason)
        }
        return nil
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: SpireSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: SpireSolverResult) -> SpireWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: SpireSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: SpireSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not work, not the certificate).
    struct Summary: Equatable {
        let kind: String
        let target: SpireStacks?
        let moves: [SpireMove]
        let changed: Int
        let solving: Int
        let contrast: SpireContrast?
    }

    /// The summary of `result`.
    static func summary(_ result: SpireSolverResult) -> Summary {
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: nil, moves: [], changed: -1, solving: 0, contrast: nil)
        }
        return Summary(kind: kind(result), target: w.target, moves: w.moves, changed: w.changedPlinths,
                       solving: w.solvingStackings, contrast: w.contrast)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: SpireStacks?, budget: Int) -> SpireSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The fixtures with at most 4,096 stackings.
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where stackingCount(level) != nil { result.append(level) }
        return result
    }

    /// The fixtures with at most 4,096 stackings and the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + Small.smallLevels()
    }

    /// The moves applied one by one through the puzzle from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: SpireStacks, _ moves: [SpireMove]) -> SpireStacks? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: SpireStacks = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 1_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
    }

    @Test func levelCountsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try Self.fixtureLevels() { fixtureIDs.append(level.id) }
        let expected: [String] = ["cas-01-pair", "cas-03-rock"]
        #expect(fixtureIDs == expected)
        let small: [Level] = try Small.smallLevels()
        #expect(small.count == 26)
        #expect(small.count >= 20)
        var seen: Set<String> = []
        var largest: Int = 0
        for level in small {
            let count: Int? = Self.stackingCount(level)
            #expect(count != nil, "\(level.id)")
            largest = max(largest, count ?? 0)
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
        }
        #expect(largest == 4_096)
        #expect(Self.stackingCount(try Small.small("cas-s12-three-kinds")) == 4_096)
        #expect(Self.stackingCount(try Small.small("cas-s10-no-plinth")) == 1)
    }

    // MARK: Witness against the brute force

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try Self.allLevels() {
            let start: SpireStacks = level.startStacks
            let brute: Brute = Self.brute(level, start: start)
            let result: SpireSolverResult = try Solver.solve(level)
            #expect(Self.work(result) >= 1 && Self.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            let expectedKind: String = brute.distance == 0 ? "trivial" : "solved"
            #expect(Self.kind(result) == expectedKind, "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(w.moveCount == brute.distance, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedPlinths == brute.changed, "\(level.id)")
            #expect(w.solvingStackings == brute.solving.count, "\(level.id)")
            #expect(w.isUnique == (brute.solving.count == 1), "\(level.id)")
            #expect(w.moves == Self.expectedMoves(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == Self.expectedContrast(level, target: target), "\(level.id)")
            if let contrast = w.contrast {
                let next: SpireStacks? = Field.apply(contrast.move, to: target, in: level)
                #expect(next != nil, "\(level.id)")
                if let next { #expect(Field.judge(level, stacks: next).reason == contrast.reason, "\(level.id)") }
            }
            // Every move is accepted one by one by the puzzle contract and the last board is the target.
            #expect(Self.replay(level, from: start, w.moves) == target, "\(level.id)")
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try Self.allLevels() {
            let result: SpireSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.domainSizes == Self.domainSizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == Self.brute(level, start: level.startStacks).solving, "\(level.id)")
        }
    }

    @Test func otherStartsMatchBruteForce() throws {
        for level in try Small.smallLevels() {
            let empty: SpireStacks = Self.emptied(level)
            let brute: Brute = Self.brute(level, start: empty)
            let result: SpireSolverResult = try Solver.solve(level, start: empty)
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            let w: SpireWitness? = Self.witness(result)
            #expect(w?.target == target, "\(level.id)")
            #expect(w?.moveCount == brute.distance, "\(level.id)")
            #expect(w?.changedPlinths == brute.changed, "\(level.id)")
            #expect(w?.moves == Self.expectedMoves(level, from: empty, to: target), "\(level.id)")
            #expect(Self.replay(level, from: empty, w?.moves ?? []) == target, "\(level.id)")
            // From its own target the level is trivial.
            let fromTarget: SpireSolverResult = try Solver.solve(level, start: target)
            #expect(Self.kind(fromTarget) == "trivial", "\(level.id)")
            #expect(Self.witness(fromTarget)?.target == target, "\(level.id)")
            #expect(Self.witness(fromTarget)?.moves.isEmpty == true, "\(level.id)")
            #expect(Self.witness(fromTarget)?.moveCount == 0, "\(level.id)")
            #expect(Self.witness(fromTarget)?.changedPlinths == 0, "\(level.id)")
            #expect(Self.witness(fromTarget)?.solvingStackings == brute.solving.count, "\(level.id)")
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try Self.allLevels() {
            let first: SpireSolverResult = try Solver.solve(level)
            let second: SpireSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes

    /// A hand-worked solved outcome from the level's start.
    struct Outcome {
        let id: String
        let target: SpireStacks
        let solving: Int
        let changed: Int
        let moves: [SpireMove]
    }

    /// The hand-worked outcomes (see the level comments in `SpireSolverFixtures`).
    static func outcomes() -> [Outcome] {
        var result: [Outcome] = []
        result.append(Outcome(id: "cas-s01-single", target: F.stacks(4, [(0, [0])]), solving: 1, changed: 1,
                              moves: [.place(cell: 0, kind: 0)]))
        result.append(Outcome(id: "cas-s02-two-ways", target: F.stacks(4, [(1, [0])]), solving: 2, changed: 1,
                              moves: [.place(cell: 1, kind: 0)]))
        result.append(Outcome(id: "cas-s04-fixed-beside", target: F.stacks(4, [(0, [0]), (1, [1])]), solving: 1,
                              changed: 1, moves: [.place(cell: 1, kind: 1)]))
        result.append(Outcome(id: "cas-s05-rock-in-line", target: F.stacks(6, [(0, [0]), (2, [0])]), solving: 1,
                              changed: 2, moves: [.place(cell: 0, kind: 0), .place(cell: 2, kind: 0)]))
        result.append(Outcome(id: "cas-s07-fixed-line", target: F.stacks(6, [(0, [0]), (2, [1]), (4, [1]), (5, [0])]),
                              solving: 3, changed: 2, moves: [.place(cell: 4, kind: 1), .place(cell: 5, kind: 0)]))
        result.append(Outcome(id: "cas-s09-lift-first", target: F.stacks(4, [(0, [0]), (1, [1])]), solving: 1,
                              changed: 2, moves: [.lift(cell: 1), .place(cell: 0, kind: 0), .place(cell: 1, kind: 1)]))
        result.append(Outcome(id: "cas-s20-changed-tie", target: F.stacks(4, [(3, [1])]), solving: 2, changed: 3,
                              moves: [.lift(cell: 0), .lift(cell: 1), .lift(cell: 3), .place(cell: 3, kind: 1)]))
        return result
    }

    @Test func namedLevelsHaveTheirOutcomes() throws {
        for outcome in Self.outcomes() {
            let result: SpireSolverResult = try Solver.solve(try Small.small(outcome.id))
            #expect(Self.kind(result) == "solved", "\(outcome.id)")
            let w: SpireWitness? = Self.witness(result)
            #expect(w?.target == outcome.target, "\(outcome.id)")
            #expect(w?.solvingStackings == outcome.solving, "\(outcome.id)")
            #expect(w?.isUnique == (outcome.solving == 1), "\(outcome.id)")
            #expect(w?.changedPlinths == outcome.changed, "\(outcome.id)")
            #expect(w?.moves == outcome.moves, "\(outcome.id)")
            #expect(w?.moveCount == outcome.moves.count, "\(outcome.id)")
        }
    }

    @Test func liftsComeFirst() throws {
        // cas-s09: plinth 1 holds the only δ 3 disc that plinth 0 needs. Placing on plinth 0 first is refused; the
        // witness lifts first, and every move is accepted.
        let level: Level = try Small.small("cas-s09-lift-first")
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.apply(.place(cell: 0, kind: 0), to: level.startStacks) == nil)
        let w: SpireWitness? = Self.witness(try Solver.solve(level))
        #expect(w?.moves.first == .lift(cell: 1))
        #expect(Self.replay(level, from: level.startStacks, w?.moves ?? []) == w?.target)
        // cas-s20: the δ 7 disc moves from plinth 1 to plinth 3, whose δ 5 disc goes back first.
        let tie: Level = try Small.small("cas-s20-changed-tie")
        #expect(Puzzle(level: tie).apply(.place(cell: 3, kind: 1), to: tie.startStacks) == nil)
        let tw: SpireWitness? = Self.witness(try Solver.solve(tie))
        #expect(tw?.moveCount == 4)
        #expect(Self.replay(tie, from: tie.startStacks, tw?.moves ?? []) == tw?.target)
    }

    // MARK: Early deciding

    @Test func earlyDecidingEqualsPlainEnumeration() throws {
        for level in try Self.allLevels() {
            let early: SpireSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                            checkAtFullDepth: false)
            let plain: SpireSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                            checkAtFullDepth: true)
            #expect(Self.summary(early) == Self.summary(plain), "\(level.id)")
            #expect(early == (try Solver.solve(level)), "\(level.id)")
            var nodes: Int = 1
            var layer: Int = 1
            for size in Self.domainSizes(level) {
                layer *= size
                nodes += layer
            }
            #expect(Self.work(plain) == nodes, "\(level.id)")
            #expect(Self.work(early) <= nodes, "\(level.id)")
            #expect(Self.certificate(plain)?.solutions == Self.certificate(early)?.solutions, "\(level.id)")
        }
    }

    @Test func onlySolutionBuildsThePairsSecondPlinthLast() throws {
        // cas-s09 (counterexample 2): variables plinth 0, plinth 1. Pair (0, 1) is decided at depth 2. At depth 1
        // (plinth 0 = [0]) the pair read with plinth 1 at its start stack [0] conflicts, so a premature check would
        // cut the only solution; on the prefix board plinth 1 is empty and the pair holds.
        let level: Level = try Small.small("cas-s09-lift-first")
        #expect(Self.domainSizes(level) == [3, 3])
        let pair: Int = 0
        #expect(level.grid.pairs[pair] == CellPair(first: 0, second: 1))
        #expect(Solver.decisionDepths(level)[2 + 2 + pair] == 2)
        let premature: SpireStacks = F.stacks(4, [(0, [0]), (1, [0])])
        #expect(!Field.pairHolds(level, pair: pair, stacks: premature))
        let prefix: SpireStacks = F.stacks(4, [(0, [0])])
        #expect(Field.pairHolds(level, pair: pair, stacks: prefix))
        // Row 0 (beam 0, depth 2) also fails on the depth-1 prefix board: it needs plinth 1.
        #expect(!Field.beamHolds(level, beam: 0, stacks: prefix))
        let target: SpireStacks = F.stacks(4, [(0, [0]), (1, [1])])
        #expect(Field.pairHolds(level, pair: pair, stacks: target))
        let early: SpireSolverResult = try Solver.solve(level)
        let plain: SpireSolverResult = try Solver.solve(level, start: nil, budget: 1_000, checkAtFullDepth: true)
        #expect(Self.witness(early)?.target == target)
        #expect(Self.witness(early)?.isUnique == true)
        #expect(Self.summary(early) == Self.summary(plain))
    }

    @Test func decisionDepthsHandWorked() throws {
        // Constraints: tray kinds, then beams, then grid pairs (2 × 2: (0,1), (0,2), (1,3), (2,3); 2 × 3: (0,1),
        // (0,3), (1,2), (1,4), (2,5), (3,4), (4,5)). Depth: 1 + the largest variable number among the plinths a
        // beam's line or a pair's cells hold, 0 when none; a tray kind 1 when the level has a plinth, else 0.
        // cas-s01: variable 0 = cell 0. Tray [1]; row 0 (cells 0, 1) → 1; pairs (0,1) → 1, (0,2) → 1, (1,3) → 0,
        //   (2,3) → 0.
        // cas-s07: variables cells 3, 4, 5 → 0, 1, 2. Tray [1, 1]; row 0 (fixed, rock, fixed) → 0; row 1 → 3;
        //   pairs (0,1) → 0, (0,3) → 1, (1,2) → 0, (1,4) → 2, (2,5) → 3, (3,4) → 2, (4,5) → 3.
        // cas-s09: variables cells 0, 1 → 0, 1. Tray [1, 1]; row 0 (cells 0, 1) → 2; column 0 (cells 0, 2) → 1;
        //   pairs (0,1) → 2, (0,2) → 1, (1,3) → 2, (2,3) → 0.
        // cas-s10: no variable. Tray [0]; row 0 → 0; every pair → 0.
        let ids: [String] = ["cas-s01-single", "cas-s07-fixed-line", "cas-s09-lift-first", "cas-s10-no-plinth"]
        let expected: [[Int]] = [
            [1, 1, 1, 1, 0, 0],
            [1, 1, 0, 3, 0, 1, 0, 2, 3, 2, 3],
            [1, 1, 2, 1, 2, 1, 2, 0],
            [0, 0, 0, 0, 0, 0],
        ]
        for index in 0..<ids.count {
            let level: Level = try Small.small(ids[index])
            #expect(Solver.decisionDepths(level) == expected[index], "\(ids[index])")
            #expect(Solver.constraintCount(level) == expected[index].count, "\(ids[index])")
            #expect(Solver.constraintCount(level) == level.tray.count + level.beams.count + level.grid.pairs.count,
                    "\(ids[index])")
        }
    }

    @Test func beamsDecidedAtTheRoot() throws {
        // cas-s07: beam 0 crosses only fixed spires and a rock (depth 0) and holds: the level is solved.
        let holding: Level = try Small.small("cas-s07-fixed-line")
        #expect(Solver.decisionDepths(holding)[2] == 0)
        #expect(Self.kind(try Solver.solve(holding)) == "solved")
        // cas-s08: the same beam fails, so the root is a dead end on constraint 2 (2 tray kinds, then beam 0).
        let failing: Level = try Small.small("cas-s08-fixed-line-fails")
        let expected: ProductRefutation = ProductRefutation(domainSizes: [3, 3, 3],
                                                            entries: [.deadEnd(prefix: [], constraint: 2)])
        #expect(try Solver.solve(failing) == .unsolvable(work: 1, certificate: expected))
        #expect(Self.kind(try Solver.solve(failing, start: nil, budget: 1_000, checkAtFullDepth: true))
            == "unsolvable")
        // cas-s10: no variable; the root is the only stacking and beam 0 (constraint 1) fails there.
        let none: Level = try Small.small("cas-s10-no-plinth")
        let empty: ProductRefutation = ProductRefutation(domainSizes: [],
                                                         entries: [.deadEnd(prefix: [], constraint: 1)])
        #expect(try Solver.solve(none) == .unsolvable(work: 1, certificate: empty))
        #expect(try Solver.solve(none, start: nil, budget: 10, checkAtFullDepth: true)
            == .unsolvable(work: 1, certificate: empty))
    }

    @Test func trayIsCheckedSummedAtEveryDepth() throws {
        // cas-s03 (counterexample 1): variables cell 0, cell 3 (domain 2). Constraints: tray 0, row 0 → 1 (depth 1),
        // row 1 → 2 (depth 2), pairs 3 … 6. Nodes: root; [0] fails row 0 (1); [1] passes; [1, 0] fails row 1 (2);
        // [1, 1] overdraws kind 0 (0, checked before the beams). Work 5.
        let level: Level = try Small.small("cas-s03-one-disc-two-beams")
        let entries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 1),
            .deadEnd(prefix: [1, 0], constraint: 2),
            .deadEnd(prefix: [1, 1], constraint: 0),
        ]
        let expected: ProductRefutation = ProductRefutation(domainSizes: [2, 2], entries: entries)
        #expect(try Solver.solve(level) == .unsolvable(work: 5, certificate: expected))
        #expect(try Solver.solve(level, budget: 4) == .undecided(work: 4))
        let plain: SpireSolverResult = try Solver.solve(level, start: nil, budget: 100, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 7)
    }

    // MARK: Budget, impossibility and trivial starts

    @Test func budgetIsHonoured() throws {
        let level: Level = try Small.small("cas-s20-changed-tie")
        #expect(try Solver.solve(level, budget: 1) == .undecided(work: 1))
        #expect(try Solver.solve(level, budget: 2) == .undecided(work: 2))
        let ample: SpireSolverResult = try Solver.solve(level, budget: 10_000)
        #expect(ample == (try Solver.solve(level)))
        #expect(Self.kind(ample) == "solved")
        let needed: Int = Self.work(ample)
        #expect(needed >= 3)
        #expect(try Solver.solve(level, budget: needed) == ample)
        #expect(try Solver.solve(level, budget: needed - 1) == .undecided(work: needed - 1))
        #expect(try Solver.solve(level, budget: Solver.maxBudget) == ample)
    }

    @Test func impossibleFixtureIsUnsolvable() throws {
        // cas-10-impossible: 23 plinths (cells 1 … 23, variable = cell − 1), one δ 6 disc, row 2 (cells 10 … 14)
        // needs a turn of 1 and is decided at depth 14. The tray cuts every prefix with two discs before any pair
        // can conflict, so the search visits 2L nodes at each depth L = 1 … 14 (1 + L with at most one disc, L − 1
        // with two): work 1 + Σ 2L = 211. Dead ends: L − 1 at each depth 1 … 13 (78) and all 28 nodes of depth 14
        // (row 2 arrives 0 or 6, or the tray is overdrawn): 106 entries, no solution.
        let level: Level = try F.impossible()
        #expect(level.certifiedImpossible)
        let result: SpireSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "unsolvable")
        #expect(Self.work(result) == 211)
        let certificate: ProductRefutation? = Self.certificate(result)
        #expect(certificate != nil)
        #expect(certificate?.domainSizes == Array(repeating: 2, count: 23))
        #expect(certificate?.solutions.isEmpty == true)
        #expect(certificate?.entries.count == 106)
        #expect(Solver.decisionDepths(level)[1] == 14)
        #expect(try Solver.solve(level, budget: 210) == .undecided(work: 210))
    }

    @Test func solvingStartIsTrivial() throws {
        // cas-01-pair from {0: [0]}: row 0 arrives 3, no pair conflicts, a board: trivial with 0 moves.
        let pair: Level = try F.pair()
        let solving: SpireStacks = F.stacks(4, [(0, [0])])
        #expect(Puzzle(level: pair).isSolved(solving))
        let result: SpireSolverResult = try Solver.solve(pair, start: solving)
        #expect(Self.kind(result) == "trivial")
        let w: SpireWitness? = Self.witness(result)
        #expect(w?.target == solving)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedPlinths == 0)
        #expect(w?.solvingStackings == Self.brute(pair, start: solving).solving.count)
        // cas-s02 from {1: [0]}: trivial, one of its 2 solutions.
        let twoWays: Level = try Small.small("cas-s02-two-ways")
        let other: SpireStacks = F.stacks(4, [(0, [0])])
        let fromOther: SpireSolverResult = try Solver.solve(twoWays, start: other)
        #expect(Self.kind(fromOther) == "trivial")
        #expect(Self.witness(fromOther)?.target == other)
        #expect(Self.witness(fromOther)?.moveCount == 0)
        #expect(Self.witness(fromOther)?.solvingStackings == 2)
        #expect(Self.witness(fromOther)?.isUnique == false)
    }

    // MARK: Refusals

    @Test func refusalsCarryTheReasonCode() throws {
        let single: Level = try Small.small("cas-s01-single")
        let twoWays: Level = try Small.small("cas-s02-two-ways")
        let fixed: Level = try Small.small("cas-s04-fixed-beside")
        let levels: [Level] = [single, single, single, single, single, twoWays, fixed, fixed, single, single, single]
        let starts: [SpireStacks?] = [
            nil, nil, nil,
            SpireStacks(cells: [[], [], []]),                    // three cells for four
            SpireStacks(cells: [[], [], [], [], []]),            // five cells for four
            F.stacks(4, [(0, [0]), (1, [0])]),                   // kind 0 overdrawn (one disc)
            F.stacks(4),                                         // fixed spire 0 emptied
            F.stacks(4, [(0, [1])]),                             // fixed spire 0 changed
            F.stacks(4, [(1, [0])]),                             // a disc on rock 1
            F.stacks(4, [(0, [0, 0])]),                          // above the single height
            F.stacks(4, [(0, [1])]),                             // kind 1 outside the tray
        ]
        let budgets: [Int] = [0, -1, Solver.maxBudget + 1, 100, 100, 100, 100, 100, 100, 100, 100]
        let errors: [SpireSolverError] = [
            .budget(0), .budget(-1), .budget(100_000_001), .start("board"), .start("board"), .start("board"),
            .start("board"), .start("board"), .start("board"), .start("board"), .start("board"),
        ]
        for index in 0..<errors.count {
            let error: SpireSolverError? = Self.refusal(levels[index], start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g05.solver", "refusal \(index)")
        }
        // The budget is checked before the start; the largest budget and a valid start are accepted.
        #expect(Self.refusal(single, start: SpireStacks(cells: []), budget: 0) == .budget(0))
        #expect(Self.refusal(single, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(single, start: F.stacks(4, [(0, [0])]), budget: 1) == nil)
        #expect(Self.refusal(fixed, start: F.stacks(4, [(0, [0]), (1, [1]), (2, [1])]), budget: 1) == nil)
    }
}
