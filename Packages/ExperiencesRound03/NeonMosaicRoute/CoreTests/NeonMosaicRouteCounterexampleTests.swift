// NeonMosaicRouteCounterexampleTests — feature R03-G12-01 T-R03G1201-015 (agent D) (User Stories 3 and 5;
// FR-R03G1201-005, -007; SC-R03G1201-007; spec §Certified fixture, §Counterexamples 1–3;
// contracts/neon-mosaic-route-core.md). The certified fixture and the three counterexamples, each checked twice: by
// the kernel (wave, play, puzzle, `ProductSearch`, `RefutationChecker`) and by a plain-integer model in this file that
// never calls the kernel (`PlainBoard`): from the source, step to the one unlit orthogonal neighbour (east, south,
// west, north) whose hue is the current hue + δ (mod 12); stop when there is none, fork when there are two or more;
// solved when every square is lit. The plain model also enumerates every distinct arrangement of the movable hues
// (next-permutation order) and counts the routes through every square of the empty board (Hamiltonian paths).
//
// `r03-g12-fx-small`: 3 × 3, δ 5, source r0c0, hues 0 5 3 / 1 8 4 / 10 6 11, pinned r0c0, r0c1, r1c1, budget 8. The
// start lights r0c0 and r0c1 and stalls (`stalled(at: 1, covered: 2)`). All 720 arrangements are reachable; exactly one
// solves (0 5 10 / 1 8 3 / 6 11 4, the snake r0c0 r0c1 r0c2 r1c2 r1c1 r1c0 r2c0 r2c1 r2c2); the others stall with 2 lit
// 600, 3 lit 96, 5 lit 12, 6 lit 6, 7 lit 4, 8 lit 1; no fork. The fewest swaps are 4 and only one shortest sequence
// exists (r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2); the farthest arrangement is 15 swaps away. Variables r0c2, r1c0,
// r1c2, r2c0, r2c1, r2c2 over the domain 1 3 4 6 10 11: the prefix search visits 313 nodes, refutes 196 prefixes on
// constraint 0 and 64 on constraint 1, and keeps the one solution (indices 4 0 1 3 5 2); of all 55,987 prefixes
// 55,934 are refuted and none of them starts the solution.
// Counterexample 1 `r03-g12-cx-parity`: the fixture's tiles with source r0c1 (hue 0), pinned r0c1 and r1c1; start
// hues 5 0 10 / 3 8 1 / 6 11 4 (`stalled(at: 0, covered: 2)`). 5,040 arrangements, all reachable, none solves: 3,600
// stall with 1 lit, 1,200 with 2, 192 with 3, 48 with 4. The 3 × 3 board has no route through every square from an
// edge square (0 routes from r0c1; 8 from each corner and the centre). The exhaustive prefix search visits 2,010 nodes,
// refutes 1,376 prefixes on constraint 0 and 347 on constraint 1, finds nothing, and `RefutationChecker` accepts it.
// Counterexample 2 `r03-g12-cx-fork`: 2 × 3, δ 6, source r0c0 pinned, hues 0 6 0 / 6 0 6: `forked(at: 0, squares:
// [1, 3])`; of 10 arrangements 3 fork and 7 stall (1 with 1 lit, 3 with 2, 3 with 4); the route r0c0 r0c1 r0c2 r1c2
// r1c1 r1c0 carries 0 6 0 6 0 6. The search visits 29 nodes; 49 of 63 prefixes are refuted.
// Counterexample 3 `r03-g12-cx-revisit`: 2 × 2, δ 4, source r0c0 pinned, hues 0 4 / 5 8: the wave lights r0c0, r0c1,
// r1c1, needs hue 0 again (only on the lit source) and stops: `stalled(at: 3, covered: 3)`; none of 6 arrangements
// solves (2 each with 1, 2 and 3 lit). The search visits 25 nodes; 32 of 40 prefixes are refuted.
// Every number was confirmed by an independent exact enumeration (agent D's Python model) on 2026-12-22. Explicit
// types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

/// A wall-free board in plain integers, judged without the kernel (see the file header). Hues are one per square in
/// row-major order.
fileprivate struct PlainBoard {
    let rows: Int
    let columns: Int
    let delta: Int
    let source: Int
    let pinned: [Int]

    /// The in-board neighbours of `cell` in the order east, south, west, north.
    func neighbours(_ cell: Int) -> [Int] {
        let row: Int = cell / columns
        let column: Int = cell % columns
        var result: [Int] = []
        if column + 1 < columns { result.append(cell + 1) }
        if row + 1 < rows { result.append(cell + columns) }
        if column > 0 { result.append(cell - 1) }
        if row > 0 { result.append(cell - columns) }
        return result
    }

    /// The wave's route and its judgement as text: `solved`, `stalled:<at>,<covered>` or `forked:<at>:<a>,<b>…`.
    func judgement(_ hues: [Int]) -> (text: String, route: [Int]) {
        var route: [Int] = [source]
        var lit: Set<Int> = [source]
        var current: Int = source
        while true {
            let wanted: Int = (hues[current] + delta) % 12
            var candidates: [Int] = []
            for next in neighbours(current) where !lit.contains(next) && hues[next] == wanted {
                candidates.append(next)
            }
            if candidates.count >= 2 {
                var names: [String] = []
                for candidate in candidates { names.append(String(candidate)) }
                return ("forked:\(current):" + names.joined(separator: ","), route)
            }
            guard let next = candidates.first else { break }
            current = next
            route.append(next)
            lit.insert(next)
        }
        if route.count == rows * columns { return ("solved", route) }
        return ("stalled:\(current),\(route.count)", route)
    }

    /// The text reduced to its kind: `solved`, `forked` or `stalled:<covered>`.
    static func summary(_ text: String) -> String {
        if text == "solved" { return "solved" }
        if text.hasPrefix("forked") { return "forked" }
        let parts: [Substring] = text.split(separator: ",")
        return "stalled:\(parts[parts.count - 1])"
    }

    /// Every distinct arrangement of the hues of the unpinned squares of `start` (pinned squares keep their hue), in
    /// lexicographic order of the movable hues (next permutation).
    func arrangements(_ start: [Int]) -> [[Int]] {
        var movable: [Int] = []
        for square in 0..<start.count where !pinned.contains(square) { movable.append(square) }
        var values: [Int] = []
        for square in movable { values.append(start[square]) }
        values.sort()
        var result: [[Int]] = []
        while true {
            var hues: [Int] = start
            for index in 0..<movable.count { hues[movable[index]] = values[index] }
            result.append(hues)
            var pivot: Int = values.count - 2
            while pivot >= 0 && values[pivot] >= values[pivot + 1] { pivot -= 1 }
            if pivot < 0 { break }
            var successor: Int = values.count - 1
            while values[successor] <= values[pivot] { successor -= 1 }
            values.swapAt(pivot, successor)
            values[(pivot + 1)...].reverse()
        }
        return result
    }

    /// The number of routes from `from` through every square of the empty board, each square once (orthogonal
    /// steps); depth-first with an explicit stack.
    func fullRoutes(from: Int) -> Int {
        var count: Int = 0
        var stack: [[Int]] = [[from]]
        while let route = stack.popLast() {
            if route.count == rows * columns {
                count += 1
                continue
            }
            for next in neighbours(route[route.count - 1]) where !route.contains(next) { stack.append(route + [next]) }
        }
        return count
    }
}

/// The plain twins and kernel levels of this file (spec §Certified fixture, §Counterexamples), kept here so the file
/// depends on no shared fixture.
fileprivate enum MosaicCases {
    typealias Level = NeonMosaicRouteLevel

    static let fixtureHues: [Int] = [0, 5, 3, 1, 8, 4, 10, 6, 11]
    static let parityHues: [Int] = [5, 0, 10, 3, 8, 1, 6, 11, 4]
    static let forkHues: [Int] = [0, 6, 0, 6, 0, 6]
    static let revisitHues: [Int] = [0, 4, 5, 8]

    static let plainFixture: PlainBoard = PlainBoard(rows: 3, columns: 3, delta: 5, source: 0, pinned: [0, 1, 4])
    static let plainParity: PlainBoard = PlainBoard(rows: 3, columns: 3, delta: 5, source: 1, pinned: [1, 4])
    static let plainFork: PlainBoard = PlainBoard(rows: 2, columns: 3, delta: 6, source: 0, pinned: [0])
    static let plainRevisit: PlainBoard = PlainBoard(rows: 2, columns: 2, delta: 4, source: 0, pinned: [0])

    /// `r03-g12-fx-small`, the certified fixture.
    static func fxSmall() throws -> Level {
        try Level(version: 1, id: "r03-g12-fx-small", rows: 3, columns: 3, walls: [], delta: 5, source: 0,
                  hues: fixtureHues, pinned: [0, 1, 4], budget: 8, certifiedImpossible: false)
    }

    /// Counterexample 1: the source on an edge square (certified impossible).
    static func cxParity() throws -> Level {
        try Level(version: 1, id: "r03-g12-cx-parity", rows: 3, columns: 3, walls: [], delta: 5, source: 1,
                  hues: parityHues, pinned: [1, 4], budget: 8, certifiedImpossible: true)
    }

    /// Counterexample 2: a route exists, but the wave forks at the source.
    static func cxFork() throws -> Level {
        try Level(version: 1, id: "r03-g12-cx-fork", rows: 2, columns: 3, walls: [], delta: 6, source: 0,
                  hues: forkHues, pinned: [0], budget: 8, certifiedImpossible: false)
    }

    /// Counterexample 3: the wave's next hue lies only on a lit square.
    static func cxRevisit() throws -> Level {
        try Level(version: 1, id: "r03-g12-cx-revisit", rows: 2, columns: 2, walls: [], delta: 4, source: 0,
                  hues: revisitHues, pinned: [0], budget: 8, certifiedImpossible: false)
    }
}

@Suite struct NeonMosaicRouteCounterexampleTests {
    typealias Wave = NeonMosaicRouteWave
    typealias Puzzle = NeonMosaicRoutePuzzle
    typealias Level = NeonMosaicRouteLevel

    /// The fixture's unique solution.
    static let solution: MosaicArrangement = MosaicArrangement(hues: [0, 5, 10, 1, 8, 3, 6, 11, 4])
    /// The fixture's only shortest witness, in `CellPair` form.
    static let witness: [CellPair] = [CellPair(first: 6, second: 7), CellPair(first: 7, second: 8),
                                      CellPair(first: 5, second: 8), CellPair(first: 2, second: 5)]

    /// The kernel judgement in the plain model's text form.
    static func text(_ judgement: MosaicJudgement) -> String {
        switch judgement {
        case .solved: return "solved"
        case .stalled(let square, let covered): return "stalled:\(square),\(covered)"
        case .forked(let square, let squares):
            var names: [String] = []
            for candidate in squares { names.append(String(candidate)) }
            return "forked:\(square):" + names.joined(separator: ",")
        case .impossible: return "impossible"
        }
    }

    /// The domain indices of `arrangement` in `Wave.variables` order (-1 for a hue outside the domain).
    static func values(_ level: Level, _ arrangement: MosaicArrangement) -> [Int] {
        let domain: [Int] = Wave.domain(level)
        var result: [Int] = []
        for square in Wave.variables(level) {
            let hue: Int = Wave.hue(level, arrangement, square: square) ?? -1
            result.append(domain.firstIndex(of: hue) ?? -1)
        }
        return result
    }

    /// Breadth-first search over `Puzzle.moves` from the start: each reachable arrangement's depth and the number of
    /// shortest swap sequences reaching it.
    static func shortestPaths(_ level: Level)
        -> (depths: [MosaicArrangement: Int], paths: [MosaicArrangement: Int]) {
        let puzzle: Puzzle = Puzzle(level: level)
        var queue: [MosaicArrangement] = [puzzle.start]
        var depths: [MosaicArrangement: Int] = [puzzle.start: 0]
        var paths: [MosaicArrangement: Int] = [puzzle.start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: MosaicArrangement = queue[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("listed swap refused: \(move)")
                    continue
                }
                if let known = depths[next] {
                    if known == depth + 1 { paths[next, default: 0] += count }
                } else {
                    depths[next] = depth + 1
                    paths[next] = count
                    queue.append(next)
                }
            }
        }
        return (depths, paths)
    }

    /// Checks every reachable arrangement of `level` against `plain` and the plain enumeration (the same set, of
    /// `level.arrangementCount`), each one's route, physical judgement, `judge`, `arrangement(values:)`, the
    /// full-prefix `firstViolation` and `violates`; returns the plain texts by arrangement.
    fileprivate static func judgedTexts(_ level: Level, _ plain: PlainBoard) -> [MosaicArrangement: String] {
        let reachable: [MosaicArrangement: Int] = Self.shortestPaths(level).depths
        let enumerated: [[Int]] = plain.arrangements(level.startArrangement.hues)
        #expect(enumerated.count == level.arrangementCount)
        #expect(reachable.count == enumerated.count)
        var result: [MosaicArrangement: String] = [:]
        for hues in enumerated {
            let arrangement: MosaicArrangement = MosaicArrangement(hues: hues)
            let line: String = arrangement.line
            #expect(reachable[arrangement] != nil, "unreachable \(line)")
            let expected: (text: String, route: [Int]) = plain.judgement(hues)
            let wave: MosaicWave = Wave.wave(level, arrangement)
            #expect(wave.route == expected.route, "\(line)")
            let physical: MosaicJudgement = Wave.physicalJudge(level, arrangement)
            #expect(Self.text(physical) == expected.text, "\(line)")
            let judged: MosaicJudgement = Wave.judge(level, arrangement)
            #expect(judged == (level.certifiedImpossible ? MosaicJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, arrangement)
            #expect(Wave.arrangement(level, values: values) == arrangement, "\(line)")
            let violation: Int? = Wave.firstViolation(level, prefix: values)
            #expect((violation == nil) == (expected.text == "solved"), "\(line)")
            if let constraint = violation {
                #expect(constraint == 1, "\(line)")
                #expect(Wave.violates(level, prefix: values, constraint: constraint), "\(line)")
            }
            result[arrangement] = expected.text
        }
        return result
    }

    /// How often each kind (`PlainBoard.summary`) occurs.
    static func tally(_ texts: [MosaicArrangement: String]) -> [String: Int] {
        var result: [String: Int] = [:]
        for text in texts.values { result[PlainBoard.summary(text), default: 0] += 1 }
        return result
    }

    /// The search's work, solutions (domain indices) and dead ends per constraint.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
    }

    /// An exhaustive `ProductSearch` with the prefix judgement, its refutation checked by `RefutationChecker`
    /// against `violates` and the kernel's physical judgement.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        var sizes: [Int] = []
        for _ in Wave.variables(level) { sizes.append(Wave.domain(level).count) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Wave.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return SearchResult(work: outcome.work, solutions: found, deadEnds: [:])
        }
        #expect(refutation.solutions == found)
        var deadEnds: [Int: Int] = [:]
        for entry in refutation.entries {
            if case .deadEnd(_, let constraint) = entry { deadEnds[constraint, default: 0] += 1 }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Wave.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in
                guard let arrangement = Wave.arrangement(level, values: setting) else { return false }
                return Wave.physicalJudge(level, arrangement) == .solved
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Every prefix of every length 0 … the variable count (odometer order) judged by `firstViolation`: each refuted
    /// prefix must satisfy `violates` and start no solution in `solutions`. Returns (prefixes, refuted).
    static func prefixSoundness(_ level: Level, solutions: [[Int]]) -> (total: Int, refuted: Int) {
        let size: Int = Wave.domain(level).count
        let variables: Int = Wave.variables(level).count
        var total: Int = 0
        var refuted: Int = 0
        for length in 0...variables {
            var prefix: [Int] = Array(repeating: 0, count: length)
            while true {
                total += 1
                if let constraint = Wave.firstViolation(level, prefix: prefix) {
                    refuted += 1
                    #expect(Wave.violates(level, prefix: prefix, constraint: constraint), "\(prefix)")
                    for solution in solutions where Array(solution.prefix(length)) == prefix {
                        Issue.record("prefix \(prefix) refuted but starts solution \(solution)")
                    }
                }
                var position: Int = length - 1
                while position >= 0 && prefix[position] == size - 1 {
                    prefix[position] = 0
                    position -= 1
                }
                if position < 0 { break }
                prefix[position] += 1
            }
        }
        return (total, refuted)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [NeonMosaicRouteAction]) -> NeonMosaicRoutePlay {
        var play: NeonMosaicRoutePlay = NeonMosaicRoutePlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The fixture's 4-swap witness as play actions on ticks 1 … 4, then a commit on tick 5.
    static let witnessActions: [NeonMosaicRouteAction] = [.swap(first: "r2c0", second: "r2c1", tick: 1),
                                                          .swap(first: "r2c1", second: "r2c2", tick: 2),
                                                          .swap(first: "r1c2", second: "r2c2", tick: 3),
                                                          .swap(first: "r0c2", second: "r1c2", tick: 4),
                                                          .commit(tick: 5)]

    // MARK: - The plain model's board facts

    @Test func plainRoutesThroughEveryEmptySquareStartOnCornersOrCentre() {
        var counts: [Int] = []
        for square in 0..<9 { counts.append(MosaicCases.plainParity.fullRoutes(from: square)) }
        #expect(counts == [8, 0, 8, 0, 8, 0, 8, 0, 8])
        #expect(MosaicCases.plainFork.fullRoutes(from: 0) == 3)
        #expect(MosaicCases.plainRevisit.fullRoutes(from: 0) == 2)
    }

    // MARK: - r03-g12-fx-small

    @Test func smallFixtureStartStallsAfterTwoSquares() throws {
        let level: Level = try MosaicCases.fxSmall()
        #expect(level.id == "r03-g12-fx-small")
        #expect(level.startArrangement == MosaicArrangement(hues: MosaicCases.fixtureHues))
        let wave: MosaicWave = Wave.wave(level, level.startArrangement)
        #expect(wave.route == [0, 1])
        #expect(wave.ending == .stalled)
        let expected: MosaicJudgement = .stalled(at: 1, covered: 2)
        #expect(Wave.judge(level, level.startArrangement) == expected)
        #expect(MosaicCases.plainFixture.judgement(MosaicCases.fixtureHues).text == "stalled:1,2")
        let play: NeonMosaicRoutePlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func smallFixtureSolvesAtExactlyOneOfSevenHundredTwentyArrangements() throws {
        let level: Level = try MosaicCases.fxSmall()
        #expect(Wave.variables(level) == [2, 3, 5, 6, 7, 8])
        #expect(Wave.domain(level) == [1, 3, 4, 6, 10, 11])
        #expect(level.arrangementCount == 720)
        let texts: [MosaicArrangement: String] = Self.judgedTexts(level, MosaicCases.plainFixture)
        #expect(texts.count == 720)
        let expected: [String: Int] = ["solved": 1, "stalled:2": 600, "stalled:3": 96, "stalled:5": 12,
                                       "stalled:6": 6, "stalled:7": 4, "stalled:8": 1]
        #expect(Self.tally(texts) == expected)
        var solving: [MosaicArrangement] = []
        for (arrangement, text) in texts where text == "solved" { solving.append(arrangement) }
        #expect(solving == [Self.solution])
        let wave: MosaicWave = Wave.wave(level, Self.solution)
        #expect(wave.route == [0, 1, 2, 5, 4, 3, 6, 7, 8])
        #expect(wave.ending == .complete)
        #expect(Wave.judge(level, Self.solution) == .solved)
    }

    @Test func smallFixtureFewestSwapsIsFourWithOneShortestSequence() throws {
        let level: Level = try MosaicCases.fxSmall()
        let search: (depths: [MosaicArrangement: Int], paths: [MosaicArrangement: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 720)
        var farthest: Int = 0
        for depth in search.depths.values { farthest = max(farthest, depth) }
        #expect(farthest == 15)
        #expect(search.depths[Self.solution] == 4)
        #expect(search.paths[Self.solution] == 1)
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.moves(in: puzzle.start) == [CellPair(first: 2, second: 5), CellPair(first: 3, second: 6),
                                                   CellPair(first: 5, second: 8), CellPair(first: 6, second: 7),
                                                   CellPair(first: 7, second: 8)])
        // The one shortest sequence is the witness: it reaches the solution in 4 swaps and only 1 path exists.
        var state: MosaicArrangement = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness swap refused: \(move)")
                return
            }
            #expect(Wave.swapped(level, state, move) == next)
            state = next
        }
        #expect(state == Self.solution)
        #expect(puzzle.isSolved(state))
        let play: NeonMosaicRoutePlay = Self.played(level, Self.witnessActions)
        #expect(play.arrangement == Self.solution)
        #expect(play.moves == 4)
        #expect(play.outcome == .solved)
    }

    @Test func smallFixtureProductSearchVisitsThreeHundredThirteenNodes() throws {
        let level: Level = try MosaicCases.fxSmall()
        let result: SearchResult = try Self.searchAndVerify(level)
        // r0c2 10 → 4, r1c0 1 → 0, r1c2 3 → 1, r2c0 6 → 3, r2c1 11 → 5, r2c2 4 → 2.
        #expect(result.solutions == [[4, 0, 1, 3, 5, 2]])
        #expect(Self.values(level, Self.solution) == [4, 0, 1, 3, 5, 2])
        #expect(result.work == 313)
        #expect(result.deadEnds == [0: 196, 1: 64])
        let soundness: (total: Int, refuted: Int) = Self.prefixSoundness(level, solutions: result.solutions)
        #expect(soundness.total == 55_987)
        #expect(soundness.refuted == 55_934)
    }

    // MARK: - Counterexample 1: a source of the wrong colour class (SC-R03G1201-007)

    @Test func paritySourceRefutesEveryOneOfFiveThousandFortyArrangements() throws {
        let level: Level = try MosaicCases.cxParity()
        #expect(level.id == "r03-g12-cx-parity")
        #expect(level.certifiedImpossible)
        #expect(Wave.variables(level) == [0, 2, 3, 5, 6, 7, 8])
        #expect(Wave.domain(level) == [1, 3, 4, 5, 6, 10, 11])
        #expect(level.arrangementCount == 5_040)
        let texts: [MosaicArrangement: String] = Self.judgedTexts(level, MosaicCases.plainParity)
        #expect(texts.count == 5_040)
        let expected: [String: Int] = ["stalled:1": 3_600, "stalled:2": 1_200, "stalled:3": 192, "stalled:4": 48]
        #expect(Self.tally(texts) == expected)
        #expect(Wave.physicalJudge(level, level.startArrangement) == .stalled(at: 0, covered: 2))
    }

    @Test func parityProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try MosaicCases.cxParity()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 2_010)
        #expect(result.deadEnds == [0: 1_376, 1: 347])
    }

    @Test func parityCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try MosaicCases.cxParity()
        #expect(Wave.judge(level, level.startArrangement) == .impossible)
        let play: NeonMosaicRoutePlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the wave (constraint 1).
        let values: [Int] = Self.values(level, level.startArrangement)
        // r0c0 5 → 3, r0c2 10 → 5, r1c0 3 → 1, r1c2 1 → 0, r2c0 6 → 4, r2c1 11 → 6, r2c2 4 → 2.
        #expect(values == [3, 5, 1, 0, 4, 6, 2])
        #expect(Wave.firstViolation(level, prefix: values) == 1)
        #expect(Wave.violates(level, prefix: values, constraint: 1))
    }

    // MARK: - Counterexample 2: a route exists, but the wave forks

    @Test func forkAtTheSourceFailsAlthoughARouteCarriesTheHues() throws {
        let level: Level = try MosaicCases.cxFork()
        #expect(level.id == "r03-g12-cx-fork")
        let expected: MosaicJudgement = .forked(at: 0, squares: [1, 3])
        #expect(Wave.judge(level, level.startArrangement) == expected)
        let wave: MosaicWave = Wave.wave(level, level.startArrangement)
        #expect(wave.route == [0])
        #expect(wave.ending == .forked(candidates: [1, 3]))
        #expect(MosaicCases.plainFork.judgement(MosaicCases.forkHues).text == "forked:0:1,3")
        // The route r0c0, r0c1, r0c2, r1c2, r1c1, r1c0 carries 0, 6, 0, 6, 0, 6: each step adds δ = 6.
        let route: [Int] = [0, 1, 2, 5, 4, 3]
        var routeHues: [Int] = []
        for square in route { routeHues.append(Wave.hue(level, level.startArrangement, square: square) ?? -1) }
        #expect(routeHues == [0, 6, 0, 6, 0, 6])
        for step in 1..<route.count {
            #expect(MosaicCases.plainFork.neighbours(route[step - 1]).contains(route[step]), "step \(step)")
            #expect((routeHues[step - 1] + 6) % 12 == routeHues[step], "step \(step)")
        }
        let play: NeonMosaicRoutePlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
        // Equal hues never swap: of the 7 adjacent pairs, the 5 with different unpinned hues remain.
        #expect(Wave.swaps(level, level.startArrangement) == [CellPair(first: 1, second: 2),
                                                               CellPair(first: 1, second: 4),
                                                               CellPair(first: 2, second: 5),
                                                               CellPair(first: 3, second: 4),
                                                               CellPair(first: 4, second: 5)])
    }

    @Test func forkLevelNoneOfTenArrangementsSolves() throws {
        let level: Level = try MosaicCases.cxFork()
        #expect(Wave.variables(level) == [1, 2, 3, 4, 5])
        #expect(Wave.domain(level) == [0, 6])
        #expect(level.arrangementCount == 10)
        let texts: [MosaicArrangement: String] = Self.judgedTexts(level, MosaicCases.plainFork)
        #expect(texts.count == 10)
        #expect(Self.tally(texts) == ["forked": 3, "stalled:1": 1, "stalled:2": 3, "stalled:4": 3])
        var farthest: Int = 0
        for depth in Self.shortestPaths(level).depths.values { farthest = max(farthest, depth) }
        #expect(farthest == 3)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 29)
        let soundness: (total: Int, refuted: Int) = Self.prefixSoundness(level, solutions: [])
        #expect(soundness.total == 63)
        #expect(soundness.refuted == 49)
    }

    // MARK: - Counterexample 3: the wave never returns

    @Test func revisitStallsOnTheLitSource() throws {
        let level: Level = try MosaicCases.cxRevisit()
        #expect(level.id == "r03-g12-cx-revisit")
        let expected: MosaicJudgement = .stalled(at: 3, covered: 3)
        #expect(Wave.judge(level, level.startArrangement) == expected)
        let wave: MosaicWave = Wave.wave(level, level.startArrangement)
        #expect(wave.route == [0, 1, 3])
        #expect(wave.ending == .stalled)
        // r1c1 (8) + 4 = 0: only the lit source carries it; r1c0 holds 5.
        #expect((8 + 4) % 12 == MosaicCases.revisitHues[0])
        #expect(MosaicCases.plainRevisit.judgement(MosaicCases.revisitHues).text == "stalled:3,3")
        let play: NeonMosaicRoutePlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func revisitLevelNoneOfSixArrangementsSolves() throws {
        let level: Level = try MosaicCases.cxRevisit()
        #expect(Wave.variables(level) == [1, 2, 3])
        #expect(Wave.domain(level) == [4, 5, 8])
        #expect(level.arrangementCount == 6)
        let texts: [MosaicArrangement: String] = Self.judgedTexts(level, MosaicCases.plainRevisit)
        #expect(texts.count == 6)
        #expect(Self.tally(texts) == ["stalled:1": 2, "stalled:2": 2, "stalled:3": 2])
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 25)
        let soundness: (total: Int, refuted: Int) = Self.prefixSoundness(level, solutions: [])
        #expect(soundness.total == 40)
        #expect(soundness.refuted == 32)
    }
}
