// NeonMosaicRouteTestFixtures — feature R03-G12-01 T-R03G1201-007, T-R03G1201-009 (agent B). The fixed levels shared
// by every test file of `NeonMosaicRouteCoreTests` (level, wave, play, puzzle and counterexample tests), the pin check,
// a small deterministic LCG and an independent plain evaluation of the rules (its own neighbour order east, south,
// west, north from row and column arithmetic, its own (h + δ) mod 12, its own swap rule and its own enumeration of
// every distinct arrangement), written without the kernel's helpers so the tests compare two separate evaluations.
//
// The ten fixed levels (2 × 2 … 6 × 6, with and without walls, δ 1, 3, 4, 5, 6, 7 and 11):
// - r03-g12-fx-small, the certified fixture of the spec (3 × 3, δ 5, 720 arrangements, one solves);
// - r03-g12-cx-parity, counterexample 1 (source r0c1, `certifiedImpossible`, 5,040 arrangements, none solves);
// - r03-g12-cx-fork, counterexample 2 (2 × 3, δ 6, forked at the source with [1, 3]);
// - r03-g12-cx-revisit, counterexample 3 (2 × 2, δ 4, stalled at 3 with 3 lit);
// - nm-ring (3 × 4, walls 5 and 6, δ 1; the ring 0, 1, 2, 3, 7, 11, 10, 9, 8, 4 solves around the walls);
// - nm-triad (3 × 3, δ 4, three tiles each of hues 0, 4 and 8; forks after a few steps; 2 of 560 solve);
// - nm-snake (4 × 4, δ 11, 8 pinned), nm-cross (5 × 5, corner walls, δ 7, source r2c2), nm-big (6 × 6, centre
//   walls, δ 1, budget 60) and nm-tall (6 × 3, walls 4 and 13, δ 3, 900,900 arrangements).
// Every value below was computed before the first build by an independent Python model of the rules (2026-12-22).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

/// The fixed levels and the independent evaluation shared by every test file of `NeonMosaicRouteCoreTests`.
enum MosaicFixtures {
    typealias Level = NeonMosaicRouteLevel
    typealias E = NeonMosaicRouteError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and fails, so no placeholder
    /// can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("NeonMosaicRouteCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g12-fx-small (the certified fixture): 3 × 3, δ 5, source r0c0, pinned 0, 1, 4, budget 8; start hues
    /// 0 5 3 / 1 8 4 / 10 6 11. 720 arrangements, all reachable; only ``fxSolution`` solves; the start reads
    /// stalled(at: 1, covered: 2); 5 swaps at the start.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g12-fx-small", rows: 3, columns: 3, delta: 5, source: 0, hues: [0, 5, 3, 1, 8, 4, 10, 6, 11],
                  pinned: [0, 1, 4], budget: 8)
    }

    /// The unique solution of r03-g12-fx-small: 0 5 10 / 1 8 3 / 6 11 4 (the route 0, 1, 2, 5, 4, 3, 6, 7, 8).
    static let fxSolution: MosaicArrangement = MosaicArrangement(hues: [0, 5, 10, 1, 8, 3, 6, 11, 4])

    /// The route of ``fxSolution``: a snake through all nine squares.
    static let fxSolutionRoute: [Int] = [0, 1, 2, 5, 4, 3, 6, 7, 8]

    /// The 4-swap witness of r03-g12-fx-small (the only shortest one): r2c0–r2c1, r2c1–r2c2, r1c2–r2c2, r0c2–r1c2.
    static let fxWitness: [CellPair] = [CellPair(first: 6, second: 7), CellPair(first: 7, second: 8),
                                        CellPair(first: 5, second: 8), CellPair(first: 2, second: 5)]

    /// r03-g12-cx-parity (counterexample 1): the fixture's tiles with the source on r0c1 (hue 0), pinned 1 and 4,
    /// start 5 0 10 / 3 8 1 / 6 11 4, `certifiedImpossible`. 5,040 arrangements, none solves; the start's wave reads
    /// stalled(at: 0, covered: 2).
    static func cxParity() throws(E) -> Level {
        try Level(id: "r03-g12-cx-parity", rows: 3, columns: 3, delta: 5, source: 1,
                  hues: [5, 0, 10, 3, 8, 1, 6, 11, 4], pinned: [1, 4], budget: 8, certifiedImpossible: true)
    }

    /// r03-g12-cx-fork (counterexample 2): 2 × 3, δ 6, source r0c0 pinned, hues 0 6 0 / 6 0 6. The start reads
    /// forked(at: 0, squares: [1, 3]) although the route 0, 1, 2, 5, 4, 3 has the right hues; of 10 arrangements 3 fork
    /// and 7 stall.
    static func cxFork() throws(E) -> Level {
        try Level(id: "r03-g12-cx-fork", rows: 2, columns: 3, delta: 6, source: 0, hues: [0, 6, 0, 6, 0, 6],
                  pinned: [0], budget: 8)
    }

    /// r03-g12-cx-revisit (counterexample 3): 2 × 2, δ 4, source r0c0 pinned, hues 0 4 / 5 8. The wave lights 0, 1, 3
    /// and the next hue 0 is only on the lit source: stalled(at: 3, covered: 3). None of 6 arrangements solves.
    static func cxRevisit() throws(E) -> Level {
        try Level(id: "r03-g12-cx-revisit", rows: 2, columns: 2, delta: 4, source: 0, hues: [0, 4, 5, 8], pinned: [0],
                  budget: 8)
    }

    // MARK: Further levels

    /// nm-ring: 3 × 4 with walls 5 and 6 (open 0, 1, 2, 3, 4, 7, 8, 9, 10, 11), δ 1, source 0, pinned 0, 1, 4, 11,
    /// budget 12. 720 arrangements, 36 reachable; ``ringSolution`` (reachable) solves around the walls.
    static func ring() throws(E) -> Level {
        try Level(id: "nm-ring", rows: 3, columns: 4, walls: [5, 6], delta: 1, source: 0,
                  hues: [0, 1, 4, 2, 9, 3, 6, 8, 7, 5], pinned: [0, 1, 4, 11], budget: 12)
    }

    /// The solution of nm-ring: hues 0 … 9 along 0, 1, 2, 3, 7, 11, 10, 9, 8, 4 (open-square order).
    static let ringSolution: MosaicArrangement = MosaicArrangement(hues: [0, 1, 2, 3, 9, 4, 8, 7, 6, 5])

    /// The route of ``ringSolution``.
    static let ringSolutionRoute: [Int] = [0, 1, 2, 3, 7, 11, 10, 9, 8, 4]

    /// nm-triad: 3 × 3, δ 4, source 0 pinned, three tiles each of hues 0, 4, 8, budget 10. 560 arrangements, all
    /// reachable; 2 solve, 124 fork.
    static func triad() throws(E) -> Level {
        try Level(id: "nm-triad", rows: 3, columns: 3, delta: 4, source: 0, hues: [0, 4, 8, 0, 4, 8, 0, 4, 8],
                  pinned: [0], budget: 10)
    }

    /// An nm-triad arrangement that forks after a few steps: 0 4 8 / 8 4 0 / 4 8 0 lights 0, 1, 2, 5, 4 and forks at 4
    /// with [7, 3].
    static let triadLateFork: MosaicArrangement = MosaicArrangement(hues: [0, 4, 8, 8, 4, 0, 4, 8, 0])

    /// An nm-triad arrangement with a full route of the right hues (0, 1, 4, 3, 6, 7, 8, 5, 2) whose wave forks
    /// earlier: 0 4 8 / 0 8 4 / 4 8 0 forks at 1 with [2, 4].
    static let triadEarlyFork: MosaicArrangement = MosaicArrangement(hues: [0, 4, 8, 0, 8, 4, 4, 8, 0])

    /// nm-snake: 4 × 4, δ 11, source 0, pinned 0, 3, 5, 6, 9, 10, 12, 15, budget 20. 10,080 arrangements, 16
    /// reachable; the start reads stalled(at: 0, covered: 1).
    static func snake() throws(E) -> Level {
        try Level(id: "nm-snake", rows: 4, columns: 4, delta: 11, source: 0,
                  hues: [0, 8, 11, 9, 1, 6, 7, 10, 11, 3, 2, 5, 9, 4, 10, 0], pinned: [0, 3, 5, 6, 9, 10, 12, 15],
                  budget: 20)
    }

    /// nm-cross: 5 × 5 with the four corners walled, δ 7, source r2c2 (12), 8 movable squares, budget 30. 5,040
    /// arrangements.
    static func cross() throws(E) -> Level {
        try Level(id: "nm-cross", rows: 5, columns: 5, walls: [0, 4, 20, 24], delta: 7, source: 12,
                  hues: [5, 2, 6, 10, 0, 1, 8, 1, 5, 9, 0, 8, 3, 0, 1, 6, 6, 1, 3, 1, 8],
                  pinned: [1, 2, 3, 5, 9, 10, 12, 14, 15, 19, 21, 22, 23], budget: 30)
    }

    /// The hues of nm-big: 5 · i mod 12 on the i-th open square.
    static let bigHues: [Int] = [0, 5, 10, 3, 8, 1, 6, 11, 4, 9, 2, 7, 0, 5, 10, 3, 8, 1, 6, 11, 4, 9, 2, 7, 0, 5, 10,
                                 3, 8, 1, 6, 11]

    /// nm-big: 6 × 6 with the centre walled (14, 15, 20, 21), δ 1, source 0, movable 1, 2, 6, 7, 8, 13, budget 60.
    /// 360 arrangements, all reachable.
    static func big() throws(E) -> Level {
        try Level(id: "nm-big", rows: 6, columns: 6, walls: [14, 15, 20, 21], delta: 1, source: 0, hues: bigHues,
                  pinned: bigPinned, budget: 60)
    }

    /// The pinned squares of nm-big: every open square except 1, 2, 6, 7, 8 and 13.
    static let bigPinned: [Int] = [0, 3, 4, 5, 9, 10, 11, 12, 16, 17, 18, 19, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31,
                                   32, 33, 34, 35]

    /// nm-tall: 6 × 3 with walls 4 and 13, δ 3, source 1, pinned 1, 7, 10, budget 40; hues 0, 3, 6, 9 repeated.
    /// 900,900 arrangements (13 movable tiles: four each of 0 and 9, three of 6, two of 3 — 13! / (4! 4! 3! 2!)).
    static func tall() throws(E) -> Level {
        try Level(id: "nm-tall", rows: 6, columns: 3, walls: [4, 13], delta: 3, source: 1,
                  hues: [0, 3, 6, 9, 0, 3, 6, 9, 0, 3, 6, 9, 0, 3, 6, 9], pinned: [1, 7, 10], budget: 40)
    }

    /// The ten fixed levels, in pin order.
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxParity(), cxFork(), cxRevisit(), ring(), triad(), snake(), cross(), big(), tall()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g12-fx-small", "r03-g12-cx-parity", "r03-g12-cx-fork", "r03-g12-cx-revisit",
                                "nm-ring", "nm-triad", "nm-snake", "nm-cross", "nm-big", "nm-tall"]

    /// The arrangement count of each of ``fixtures()``, in order, from the independent model.
    static let arrangementCounts: [Int] = [720, 5_040, 10, 6, 720, 560, 10_080, 5_040, 360, 900_900]

    /// The number of arrangements reachable by swaps from the start of each of ``fixtures()`` (nil: more than 4,096).
    static let reachableCounts: [Int?] = [720, nil, 10, 6, 36, 560, 16, nil, 360, nil]

    /// The start judgement (`canonicalText`) of each of ``fixtures()``.
    static let startJudgements: [String] = ["stalled:1,2", "impossible", "forked:0:1,3", "stalled:3,3", "stalled:1,2",
                                            "stalled:2,3", "stalled:0,1", "stalled:12,1", "stalled:0,1",
                                            "stalled:2,2"]

    /// The number of allowed swaps at the start of each of ``fixtures()``.
    static let startSwapCounts: [Int] = [5, 6, 5, 2, 4, 5, 4, 6, 6, 12]

    // MARK: A deterministic generator

    /// A 64-bit linear congruential generator (Knuth's MMIX constants), for reproducible test sequences only.
    struct LCG {
        /// The current state.
        var state: UInt64

        /// A generator starting at `seed`.
        init(seed: UInt64) {
            self.state = seed
        }

        /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
        mutating func next(below bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 32) % UInt64(bound))
        }
    }

    // MARK: Independent evaluation

    /// The hue of every square (nil for a wall), row-major, from the level's walls and `hues` in open-square order.
    static func plainBoard(_ level: Level, _ hues: [Int]) -> [Int?] {
        var board: [Int?] = []
        var next: Int = 0
        for square in 0..<(level.rows * level.columns) {
            if level.walls.contains(square) {
                board.append(nil)
            } else {
                board.append(hues[next])
                next += 1
            }
        }
        return board
    }

    /// The in-board neighbours of `square` in the order east, south, west, north (row and column arithmetic).
    static func plainNeighbours(_ level: Level, _ square: Int) -> [Int] {
        let row: Int = square / level.columns
        let column: Int = square % level.columns
        var result: [Int] = []
        if column + 1 < level.columns { result.append(square + 1) }
        if row + 1 < level.rows { result.append(square + level.columns) }
        if column > 0 { result.append(square - 1) }
        if row > 0 { result.append(square - level.columns) }
        return result
    }

    /// The plain wave of `hues` (open-square order): the route and the ending text ("complete", "stalled" or
    /// "forked:" + candidates joined by ",").
    static func plainWave(_ level: Level, _ hues: [Int]) -> (route: [Int], ending: String) {
        let board: [Int?] = plainBoard(level, hues)
        var route: [Int] = [level.source]
        var current: Int = level.source
        while true {
            let want: Int = ((board[current] ?? 0) + level.delta) % 12
            var candidates: [Int] = []
            for neighbour in plainNeighbours(level, current) where board[neighbour] == want {
                if !route.contains(neighbour) { candidates.append(neighbour) }
            }
            if candidates.count >= 2 {
                var text: [String] = []
                for candidate in candidates { text.append(String(candidate)) }
                return (route, "forked:" + text.joined(separator: ","))
            }
            if candidates.isEmpty { return (route, route.count == hues.count ? "complete" : "stalled") }
            current = candidates[0]
            route.append(current)
        }
    }

    /// The plain judgement text of `hues` ignoring the certified flag: "solved", "forked:<at>:<squares>" or
    /// "stalled:<at>,<covered>".
    static func plainJudge(_ level: Level, _ hues: [Int]) -> String {
        let wave: (route: [Int], ending: String) = plainWave(level, hues)
        let last: Int = wave.route[wave.route.count - 1]
        if wave.ending == "complete" { return "solved" }
        if wave.ending == "stalled" { return "stalled:\(last),\(wave.route.count)" }
        return "forked:\(last):" + String(wave.ending.dropFirst("forked:".count))
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ hues: [Int]) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, hues)
    }

    /// The open squares that are not pinned, ascending.
    static func plainMovable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for square in 0..<(level.rows * level.columns)
            where !level.walls.contains(square) && !level.pinned.contains(square) {
            result.append(square)
        }
        return result
    }

    /// The position of `square` among the open squares.
    static func plainOpenIndex(_ level: Level, _ square: Int) -> Int {
        var below: Int = 0
        for wall in level.walls where wall < square { below += 1 }
        return square - below
    }

    /// Every distinct arrangement of the movable tiles (hues in open-square order), in lexicographic order of the
    /// movable hues (the next-permutation walk over the sorted multiset).
    static func plainArrangements(_ level: Level) -> [[Int]] {
        let movable: [Int] = plainMovable(level)
        var values: [Int] = []
        for square in movable { values.append(level.hues[plainOpenIndex(level, square)]) }
        values.sort()
        var result: [[Int]] = []
        while true {
            var hues: [Int] = level.hues
            for position in 0..<movable.count { hues[plainOpenIndex(level, movable[position])] = values[position] }
            result.append(hues)
            var pivot: Int = values.count - 2
            while pivot >= 0 && values[pivot] >= values[pivot + 1] { pivot -= 1 }
            if pivot < 0 { return result }
            var swap: Int = values.count - 1
            while values[swap] <= values[pivot] { swap -= 1 }
            values.swapAt(pivot, swap)
            values[(pivot + 1)...].reverse()
        }
    }

    /// The plain allowed swaps of `hues`: adjacent pairs (smaller square first, row-major, east before south) of open,
    /// unpinned squares of different hues.
    static func plainSwaps(_ level: Level, _ hues: [Int]) -> [(Int, Int)] {
        let board: [Int?] = plainBoard(level, hues)
        var result: [(Int, Int)] = []
        for square in 0..<(level.rows * level.columns) {
            var partners: [Int] = []
            if square % level.columns + 1 < level.columns { partners.append(square + 1) }
            if square / level.columns + 1 < level.rows { partners.append(square + level.columns) }
            for other in partners {
                guard let first = board[square], let second = board[other] else { continue }
                if level.pinned.contains(square) || level.pinned.contains(other) || first == second { continue }
                result.append((square, other))
            }
        }
        return result
    }

    /// `hues` with the tiles of squares `first` and `second` exchanged.
    static func plainApply(_ level: Level, _ hues: [Int], _ first: Int, _ second: Int) -> [Int] {
        var result: [Int] = hues
        result.swapAt(plainOpenIndex(level, first), plainOpenIndex(level, second))
        return result
    }

    /// The plain breadth-first walk from the start: every reachable arrangement in visit order (successors in
    /// ``plainSwaps(_:_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [[Int]]? {
        var seen: Set<[Int]> = [level.hues]
        var queue: [[Int]] = [level.hues]
        var head: Int = 0
        while head < queue.count {
            let current: [Int] = queue[head]
            head += 1
            for (first, second) in plainSwaps(level, current) {
                let next: [Int] = plainApply(level, current, first, second)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }
}
