// NeonMosaicRouteSolverTests — feature R03-G12-02 T-R03G1202-006 (agent D) (FR-R03G1202-001 … 007, 011, 013;
// SC-R03G1202-001 … 003, 007, 008; spec decisions 1 … 10, §Model predictions, §Counterexamples and §Edge Cases;
// contracts/neon-mosaic-route-solver.md and contracts/puzzle-shortest-path.md). The solver against one in-test brute
// force (`MosaicSolverFixtures`): every distinct arrangement of the movable tiles by its own multiset-permutation loop
// (remaining hue counts, ascending; pinned squares fixed; checked against R03-G12-01's next-permutation walk), judged
// with `physicalJudge == .solved` only; every arrangement reachable by swaps from a start by its own breadth-first loop
// over `NeonMosaicRouteWave.swaps` and `swapped` (discovery order, so the first solving arrangement discovered is the
// witness target and its position + 1 is the solver's state count); and every shortest swap list from a start to any
// solving arrangement, enumerated depth first in move order on levels with at most 720 reachable arrangements (the
// first list is the witness, SC-R03G1202-007).
//
// Levels: the ten R03-G12-01 fixtures (`MosaicFixtures`; nm-tall only in the model-table test, unsolvable after 14,629
// nodes, and in the opt-in memory measurement), the four spec counterexamples r03-g12-cx-two-orders, -cx-hamming,
// -cx-route-forks and -cx-pinned-dead, and the 24 small levels sx-01 … sx-24 (1 … 720 arrangements) transcribed field
// for field from the independent model's g1202/model/solver_fixtures.json (T-R03G1202-002, 2026-12-25) with its
// predicted verdict, swaps, target, solution count, reachable count, search work, certificate entries, states,
// contrast, flag contradiction and its count of shortest lists. Every other expectation is derived from the brute
// force. The replay tests (`NeonMosaicRouteReplayTests`) reuse ``MosaicSolverFixtures``; there is no second copy.
//
// The opt-in memory measurement (`VC_MEASURE_MEMORY=1`, skipped otherwise) runs `PuzzleShortestPath.search` over the
// solver's internal packed puzzle of nm-tall with a goal that never holds and prints the explored count and the peak
// resident size (T-R03G1202-011 records the figure; nothing about memory is asserted).
// Explicit types, plain loops, fixed values; no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore
#if canImport(Darwin)
import Darwin
#endif

/// The shared solver-test fixtures: the counterexample and small levels with the model's notes, the brute force over
/// arrangements, reachable sets and shortest swap lists, and result accessors. Internal so that the replay tests reuse
/// them.
enum MosaicSolverFixtures {
    typealias Level = NeonMosaicRouteLevel
    typealias E = NeonMosaicRouteError
    typealias F = MosaicFixtures
    typealias Wave = NeonMosaicRouteWave

    /// The most arrangements a brute-forced level may have: 16,384 (every R03-G12-01 fixture but nm-tall).
    static let bruteLimit: Int = 16_384

    /// The most arrangements a "small" level may have (SC-R03G1202-001): 4,096.
    static let smallLimit: Int = 4_096

    /// The most reachable arrangements on which ``shortestLists(_:from:)`` enumerates: 720.
    static let shortestListLimit: Int = 720

    /// The swap of squares `first` and `second` (first < second).
    static func p(_ first: Int, _ second: Int) -> CellPair {
        CellPair(first: first, second: second)
    }

    // MARK: Counterexample levels (spec §Counterexamples)

    /// r03-g12-cx-two-orders (counterexample 1): 2 × 3, δ 4, source r1c2, pinned r1c1 and r1c2, budget 4, start
    /// 6 6 10 / 10 2 2. 6 arrangements (24 tile permutations); only 10 10 6 / 6 2 2 solves (4 permutations give it).
    /// The witness r0c0–r1c0, r0c1–r0c2 is the first of 2 commuting orders. Work 19 + 5, 10 entries.
    static func twoOrders() throws -> Level {
        try Level(id: "r03-g12-cx-two-orders", rows: 2, columns: 3, delta: 4, source: 5, hues: [6, 6, 10, 10, 2, 2],
                  pinned: [4, 5], budget: 4)
    }

    /// The solving arrangement of r03-g12-cx-two-orders: 10 10 6 / 6 2 2.
    static let twoOrdersTarget: MosaicArrangement = MosaicArrangement(hues: [10, 10, 6, 6, 2, 2])

    /// r03-g12-cx-hamming (counterexample 2): 2 × 3, δ 2, source r1c2, pinned r0c0 and r1c2, budget 8, start
    /// 8 6 10 / 4 0 2. 24 arrangements, 2 solve: 8 6 4 / 10 0 2 (2 tiles off, 5 swaps away) and 8 10 0 / 6 4 2 (4 tiles
    /// off, 3 swaps away, the witness). Work 165 + 13, 124 entries.
    static func hamming() throws -> Level {
        try Level(id: "r03-g12-cx-hamming", rows: 2, columns: 3, delta: 2, source: 5, hues: [8, 6, 10, 4, 0, 2],
                  pinned: [0, 5], budget: 8)
    }

    /// The witness target of r03-g12-cx-hamming: 8 10 0 / 6 4 2.
    static let hammingTarget: MosaicArrangement = MosaicArrangement(hues: [8, 10, 0, 6, 4, 2])

    /// The near-looking solution of r03-g12-cx-hamming: 8 6 4 / 10 0 2 (2 tiles off, 5 swaps away).
    static let hammingDecoy: MosaicArrangement = MosaicArrangement(hues: [8, 6, 4, 10, 0, 2])

    /// r03-g12-cx-route-forks (counterexample 3): 3 × 2, δ 3, source r0c0, pinned r0c0 and r1c1, budget 8, start
    /// 6 3 / 9 6 / 9 0, `certifiedImpossible`. None of 12 arrangements solves; swaps reach 3. Work 22, 15 entries.
    static func routeForks() throws -> Level {
        try Level(id: "r03-g12-cx-route-forks", rows: 3, columns: 2, delta: 3, source: 0, hues: [6, 3, 9, 6, 9, 0],
                  pinned: [0, 3], budget: 8, certifiedImpossible: true)
    }

    /// The arrangement whose route has the wave's hue sequence but forks at the source: 6 9 / 9 6 / 0 3.
    static let routeForksFork: MosaicArrangement = MosaicArrangement(hues: [6, 9, 9, 6, 0, 3])

    /// r03-g12-cx-pinned-dead (the root-refutation case): 3 × 2, δ 4, source r2c0, pinned r1c0, r2c0 and r2c1, hues
    /// 9 5 / 1 5 / 1 9, budget 4. The pinned neighbours stall the wave, so the empty prefix is refuted: unsolvable
    /// after 1 node with a one-entry certificate.
    static func pinnedDead() throws -> Level {
        try Level(id: "r03-g12-cx-pinned-dead", rows: 3, columns: 2, delta: 4, source: 4, hues: [9, 5, 1, 5, 1, 9],
                  pinned: [2, 4, 5], budget: 4)
    }

    /// The four counterexample levels of this feature, in spec order.
    static func counterexamples() throws -> [Level] {
        [try twoOrders(), try hamming(), try routeForks(), try pinnedDead()]
    }

    /// The R03-G12-01 fixtures with at most ``bruteLimit`` arrangements (every fixture but nm-tall).
    static func bruteFixtures() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where level.arrangementCount <= bruteLimit { result.append(level) }
        return result
    }

    /// Every brute-forced level: the fixtures but nm-tall, the counterexamples and the sx levels.
    static func bruteLevels() throws -> [Level] {
        try bruteFixtures() + counterexamples() + smallLevels()
    }

    /// Every level with at most ``smallLimit`` arrangements among ``bruteLevels()`` (the "small levels" of
    /// SC-R03G1202-001 and -002).
    static func smallSet() throws -> [Level] {
        var result: [Level] = []
        for level in try bruteLevels() where level.arrangementCount <= smallLimit { result.append(level) }
        return result
    }

    // MARK: Brute force

    /// Every distinct arrangement of `level`'s movable tiles (pinned squares at their level hue), by a depth-first
    /// multiset-permutation loop over the movable squares in row-major order with the remaining hue counts tried in
    /// ascending hue order: so in lexicographic order of the movable hues, each arrangement once.
    static func allArrangements(_ level: Level) -> [MosaicArrangement] {
        let movable: [Int] = F.plainMovable(level)
        precondition(level.arrangementCount <= bruteLimit, "\(level.id): too many arrangements")
        var positions: [Int] = []
        for square in movable { positions.append(F.plainOpenIndex(level, square)) }
        var hues: [Int] = []
        var counts: [Int] = []
        for position in positions {
            let hue: Int = level.hues[position]
            if let index = hues.firstIndex(of: hue) {
                counts[index] += 1
            } else {
                hues.append(hue)
                counts.append(1)
            }
        }
        // Sort the distinct hues ascending, with their counts.
        var order: [Int] = Array(0..<hues.count)
        order.sort { (left: Int, right: Int) -> Bool in hues[left] < hues[right] }
        var sortedHues: [Int] = []
        var remaining: [Int] = []
        for index in order {
            sortedHues.append(hues[index])
            remaining.append(counts[index])
        }
        // choice[k] is the index into sortedHues placed on movable square k; -1 means not yet chosen.
        var choice: [Int] = Array(repeating: -1, count: positions.count)
        var result: [MosaicArrangement] = []
        var depth: Int = 0
        if positions.isEmpty { return [MosaicArrangement(hues: level.hues)] }
        while depth >= 0 {
            if choice[depth] >= 0 { remaining[choice[depth]] += 1 }
            var next: Int = choice[depth] + 1
            while next < sortedHues.count && remaining[next] == 0 { next += 1 }
            if next == sortedHues.count {
                choice[depth] = -1
                depth -= 1
                continue
            }
            choice[depth] = next
            remaining[next] -= 1
            if depth == positions.count - 1 {
                var board: [Int] = level.hues
                for k in 0..<positions.count { board[positions[k]] = sortedHues[choice[k]] }
                result.append(MosaicArrangement(hues: board))
            } else {
                depth += 1
            }
        }
        return result
    }

    /// The number of arrangements of `level` that solve physically (`physicalJudge == .solved` only; the
    /// `certifiedImpossible` flag ignored), over ``allArrangements(_:)``.
    static func solutionCount(_ level: Level) -> Int {
        var count: Int = 0
        for arrangement in allArrangements(level) where solves(level, arrangement) { count += 1 }
        return count
    }

    /// Whether `arrangement` solves `level` physically.
    static func solves(_ level: Level, _ arrangement: MosaicArrangement) -> Bool {
        Wave.physicalJudge(level, arrangement) == .solved
    }

    /// A breadth-first walk: the reachable arrangements in discovery order and the swap distance of each.
    typealias Walk = (order: [MosaicArrangement], depth: [MosaicArrangement: Int])

    /// The breadth-first layers from `start`: every reachable arrangement in discovery order (successors in
    /// `NeonMosaicRouteWave.swaps` order through `swapped`, each kept at its first discovery) and its swap distance.
    static func layers(_ level: Level, from start: MosaicArrangement) -> Walk {
        var depth: [MosaicArrangement: Int] = [start: 0]
        var order: [MosaicArrangement] = [start]
        var head: Int = 0
        while head < order.count {
            let current: MosaicArrangement = order[head]
            head += 1
            let here: Int = depth[current] ?? 0
            for pair in Wave.swaps(level, current) {
                guard let next = Wave.swapped(level, current, pair) else { continue }
                if depth[next] != nil { continue }
                depth[next] = here + 1
                order.append(next)
            }
        }
        return (order, depth)
    }

    /// Every arrangement reachable by swaps from `start` (the start included), in breadth-first discovery order.
    static func reachable(_ level: Level, from start: MosaicArrangement) -> [MosaicArrangement] {
        layers(level, from: start).order
    }

    /// Every shortest swap list from `start` to any physically solving arrangement, in move order (depth first, each
    /// state's swaps in `NeonMosaicRouteWave.swaps` order): `[[]]` when the start solves, `[]` when no reachable
    /// arrangement solves. Only for at most ``shortestListLimit`` reachable arrangements.
    static func shortestLists(_ level: Level, from start: MosaicArrangement) -> [[CellPair]] {
        let walk: Walk = layers(level, from: start)
        precondition(walk.order.count <= shortestListLimit, "\(level.id): too many reachable arrangements")
        var best: Int? = nil
        for arrangement in walk.order where solves(level, arrangement) {
            let distance: Int = walk.depth[arrangement] ?? 0
            if best == nil || distance < (best ?? 0) { best = distance }
        }
        guard let length = best else { return [] }
        var result: [[CellPair]] = []
        var path: [CellPair] = []
        collect(level, state: start, length: length, depth: walk.depth, path: &path, into: &result)
        return result
    }

    /// Appends to `result` every continuation of `path` (at `state`) that climbs one breadth-first layer per swap and
    /// ends, after `length` swaps, on a solving arrangement.
    private static func collect(_ level: Level, state: MosaicArrangement, length: Int,
                                depth: [MosaicArrangement: Int], path: inout [CellPair],
                                into result: inout [[CellPair]]) {
        if path.count == length {
            if solves(level, state) { result.append(path) }
            return
        }
        for pair in Wave.swaps(level, state) {
            guard let next = Wave.swapped(level, state, pair), depth[next] == path.count + 1 else { continue }
            path.append(pair)
            collect(level, state: next, length: length, depth: depth, path: &path, into: &result)
            path.removeLast()
        }
    }

    /// What the brute force predicts for a solve from one start.
    struct MosaicBrute: Equatable, Sendable {
        /// "solved", "trivial", "stranded" or "unsolvable".
        let kind: String
        /// The number of physically solving arrangements of the level (reachable or not).
        let solutionCount: Int
        /// The first solving arrangement in discovery order (nil unless solved or trivial).
        let target: MosaicArrangement?
        /// Its swap distance from the start (nil unless solved or trivial).
        let swapCount: Int?
        /// The discovery position + 1 of the target (solved or trivial), or the reachable count (stranded).
        let states: Int?
        /// The reachable count from the start (nil when no arrangement solves: not searched).
        let reachable: Int?
    }

    /// The brute-force prediction for `level` from `start` (default: the level's start).
    static func brute(_ level: Level, from start: MosaicArrangement? = nil) -> MosaicBrute {
        let origin: MosaicArrangement = start ?? level.startArrangement
        let count: Int = solutionCount(level)
        guard count > 0 else {
            return MosaicBrute(kind: "unsolvable", solutionCount: 0, target: nil, swapCount: nil, states: nil,
                               reachable: nil)
        }
        let walk: Walk = layers(level, from: origin)
        for index in 0..<walk.order.count where solves(level, walk.order[index]) {
            let target: MosaicArrangement = walk.order[index]
            let distance: Int = walk.depth[target] ?? -1
            return MosaicBrute(kind: distance == 0 ? "trivial" : "solved", solutionCount: count, target: target,
                               swapCount: distance, states: index + 1, reachable: walk.order.count)
        }
        return MosaicBrute(kind: "stranded", solutionCount: count, target: nil, swapCount: nil,
                           states: walk.order.count, reachable: walk.order.count)
    }

    /// The swaps applied one by one through `NeonMosaicRoutePuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: MosaicArrangement, _ swaps: [CellPair]) -> MosaicArrangement? {
        let puzzle: NeonMosaicRoutePuzzle = NeonMosaicRoutePuzzle(level: level)
        var state: MosaicArrangement = start
        for swap in swaps {
            guard let next = puzzle.apply(swap, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The witness of a solved or trivial result; nil otherwise.
    static func witness(_ result: MosaicSolverResult) -> MosaicWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .stranded, .unsolvable, .undecided: return nil
        }
    }

    /// The result kind: "solved", "trivial", "stranded", "unsolvable" or "undecided".
    static func kind(_ result: MosaicSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .stranded: return "stranded"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The certificate of a decided result (nil for undecided or past the certificate limit).
    static func certificate(_ result: MosaicSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .stranded(_, _, _, let certificate), .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result (search nodes plus states).
    static func work(_ result: MosaicSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .stranded(_, _, let work, _), .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The `ProductSearch` nodes of a decided result (work less the breadth-first states); nil for undecided.
    static func searchWork(_ result: MosaicSolverResult) -> Int? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.searchWork
        case .stranded(_, let reachable, let work, _): return work - reachable
        case .unsolvable(let work, _): return work
        case .undecided: return nil
        }
    }

    /// The breadth-first states of a result: the witness's states, the reachable count of a stranded result, nil
    /// otherwise.
    static func states(_ result: MosaicSolverResult) -> Int? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.states
        case .stranded(_, let reachable, _, _): return reachable
        case .unsolvable, .undecided: return nil
        }
    }

    /// The solution count of a decided result (0 when unsolvable); nil for undecided.
    static func solutionCount(_ result: MosaicSolverResult) -> Int? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.solutionCount
        case .stranded(let count, _, _, _): return count
        case .unsolvable: return 0
        case .undecided: return nil
        }
    }

    /// The model's text of a judgement: "stalled A C", "forked A S1,S2", "solved" or "impossible".
    static func judgementText(_ judgement: MosaicJudgement) -> String {
        switch judgement {
        case .solved: return "solved"
        case .impossible: return "impossible"
        case let .stalled(at, covered): return "stalled \(at) \(covered)"
        case let .forked(at, squares):
            var parts: [String] = []
            for square in squares { parts.append(String(square)) }
            return "forked \(at) " + parts.joined(separator: ",")
        }
    }

    /// The model's text of a contrast: "<first>-<second> " + ``judgementText(_:)``; nil for none.
    static func contrastText(_ contrast: MosaicContrast?) -> String? {
        guard let contrast = contrast else { return nil }
        return "\(contrast.swap.first)-\(contrast.swap.second) " + judgementText(contrast.judgement)
    }

    // MARK: The small levels and the model's notes

    /// One note of the independent model on a small level (default start and budget): the verdict, the witness swaps
    /// (empty for none), the target's hues (nil for none), the solution count, the reachable count (stranded only),
    /// the search work, the certificate entries, the states (nil for unsolvable), the contrast text (nil for none),
    /// the flag contradiction, the arrangement count, the reachable count from the start and the count of shortest
    /// swap lists (nil without a witness).
    struct SxNote: Sendable {
        let id: String
        let verdict: String
        let swaps: [CellPair]
        let target: [Int]?
        let solutionCount: Int
        let reachable: Int?
        let searchWork: Int
        let entries: Int
        let states: Int?
        let contrast: String?
        let contradictsFlag: Bool
        let arrangements: Int
        let reachableFromStart: Int
        let shortestLists: Int?
    }

    /// The ids of the small levels, in order.
    static let sxIDs: [String] = ["sx-01", "sx-02", "sx-03", "sx-04", "sx-05", "sx-06", "sx-07", "sx-08", "sx-09",
                                  "sx-10", "sx-11", "sx-12", "sx-13", "sx-14", "sx-15", "sx-16", "sx-17", "sx-18",
                                  "sx-19", "sx-20", "sx-21", "sx-22", "sx-23", "sx-24"]

    /// The small levels, in ``sxIDs`` order.
    static func smallLevels() throws -> [Level] {
        var levels: [Level] = []
        for id in sxIDs { levels.append(try sx(id)) }
        return levels
    }

    /// The small level `id`, transcribed field for field from the model's solver_fixtures.json.
    static func sx(_ id: String) throws -> Level {
        switch id {
        case "sx-01":
            // solved; 24 arrangements, 24 reachable; start stalled:5,1.
            return try Level(id: "sx-01", rows: 2, columns: 3, walls: [4], delta: 10,
                             source: 5, hues: [0, 2, 4, 6, 8], pinned: [5],
                             budget: 6)
        case "sx-02":
            // solved; 720 arrangements, 720 reachable; start stalled:7,1.
            return try Level(id: "sx-02", rows: 2, columns: 4, delta: 7,
                             source: 7, hues: [10, 1, 5, 0, 3, 8, 7, 6], pinned: [4, 7],
                             budget: 10)
        case "sx-03":
            // solved; 120 arrangements, 120 reachable; start stalled:4,2.
            return try Level(id: "sx-03", rows: 2, columns: 4, delta: 11,
                             source: 0, hues: [7, 0, 4, 1, 6, 2, 5, 3], pinned: [0, 4, 7],
                             budget: 5)
        case "sx-04":
            // solved; 12 arrangements, 12 reachable; start stalled:2,2.
            return try Level(id: "sx-04", rows: 3, columns: 2, delta: 3,
                             source: 4, hues: [2, 8, 5, 5, 2, 11], pinned: [0, 4],
                             budget: 6)
        case "sx-05":
            // solved; 180 arrangements, 180 reachable; start stalled:0,3.
            return try Level(id: "sx-05", rows: 3, columns: 3, walls: [4], delta: 9,
                             source: 6, hues: [7, 1, 10, 10, 7, 1, 4, 4], pinned: [6, 7],
                             budget: 8)
        case "sx-06":
            // solved; 120 arrangements, 120 reachable; start stalled:1,2.
            return try Level(id: "sx-06", rows: 3, columns: 2, delta: 2,
                             source: 3, hues: [8, 0, 6, 10, 4, 2], pinned: [3],
                             budget: 5)
        case "sx-07":
            // solved; 360 arrangements, 360 reachable; start stalled:1,2.
            return try Level(id: "sx-07", rows: 3, columns: 3, walls: [8], delta: 2,
                             source: 0, hues: [0, 2, 0, 6, 2, 4, 10, 8], pinned: [0, 2],
                             budget: 12)
        case "sx-08":
            // solved; 120 arrangements, 120 reachable; start stalled:2,1.
            return try Level(id: "sx-08", rows: 2, columns: 3, delta: 5,
                             source: 2, hues: [9, 0, 4, 2, 5, 7], pinned: [2],
                             budget: 12)
        case "sx-09":
            // solved; 30 arrangements, 30 reachable; start stalled:2,1.
            return try Level(id: "sx-09", rows: 2, columns: 3, delta: 4,
                             source: 2, hues: [1, 1, 5, 9, 9, 5], pinned: [2],
                             budget: 11)
        case "sx-10":
            // solved; 180 arrangements, 180 reachable; start stalled:4,1.
            return try Level(id: "sx-10", rows: 2, columns: 4, delta: 9,
                             source: 4, hues: [2, 8, 11, 5, 2, 8, 11, 5], pinned: [2, 4],
                             budget: 7)
        case "sx-11":
            // solved; 24 arrangements, 24 reachable; start stalled:3,1.
            return try Level(id: "sx-11", rows: 2, columns: 3, walls: [4], delta: 1,
                             source: 3, hues: [11, 10, 9, 8, 0], pinned: [3],
                             budget: 5)
        case "sx-12":
            // solved; 720 arrangements, 720 reachable; start stalled:3,2.
            return try Level(id: "sx-12", rows: 3, columns: 3, walls: [0], delta: 7,
                             source: 4, hues: [2, 9, 3, 8, 5, 0, 7, 10], pinned: [3, 4],
                             budget: 2)
        case "sx-13":
            // solved; 720 arrangements, 720 reachable; start stalled:2,1.
            return try Level(id: "sx-13", rows: 2, columns: 4, delta: 1,
                             source: 2, hues: [3, 7, 2, 6, 4, 5, 8, 9], pinned: [1, 2],
                             budget: 1)
        case "sx-14":
            // trivial; 1 arrangements, 1 reachable; start solved.
            return try Level(id: "sx-14", rows: 2, columns: 2, delta: 5,
                             source: 3, hues: [0, 5, 7, 2], pinned: [0, 1, 3],
                             budget: 6)
        case "sx-15":
            // trivial; 24 arrangements, 24 reachable; start solved.
            return try Level(id: "sx-15", rows: 2, columns: 3, delta: 5,
                             source: 0, hues: [1, 4, 9, 6, 11, 2], pinned: [0, 2],
                             budget: 2)
        case "sx-16":
            // stranded; 720 arrangements, 120 reachable; start stalled:4,1.
            return try Level(id: "sx-16", rows: 2, columns: 4, delta: 5,
                             source: 4, hues: [4, 11, 9, 6, 1, 0, 7, 2], pinned: [1, 4],
                             budget: 1)
        case "sx-17":
            // stranded; 120 arrangements, 6 reachable; start stalled:1,1.
            return try Level(id: "sx-17", rows: 3, columns: 3, walls: [4], delta: 5,
                             source: 1, hues: [9, 3, 2, 1, 6, 4, 11, 8], pinned: [1, 3, 7],
                             budget: 6)
        case "sx-18":
            // unsolvable; 630 arrangements, 630 reachable; start stalled:3,2.
            return try Level(id: "sx-18", rows: 3, columns: 4, delta: 4,
                             source: 2, hues: [6, 2, 2, 6, 10, 6, 10, 2, 10, 10, 6, 2], pinned: [1, 2, 11],
                             budget: 10)
        case "sx-19":
            // unsolvable; 60 arrangements, 60 reachable; start stalled:0,1.
            return try Level(id: "sx-19", rows: 3, columns: 2, delta: 6,
                             source: 0, hues: [7, 8, 2, 3, 3, 1], pinned: [0],
                             budget: 6)
        case "sx-20":
            // unsolvable; 24 arrangements, 24 reachable; start stalled:3,2.
            return try Level(id: "sx-20", rows: 2, columns: 3, delta: 6,
                             source: 4, hues: [9, 3, 5, 7, 1, 0], pinned: [4, 5],
                             budget: 4, certifiedImpossible: true)
        case "sx-21":
            // solved; 24 arrangements, 24 reachable; start stalled:1,2.
            return try Level(id: "sx-21", rows: 2, columns: 3, delta: 2,
                             source: 0, hues: [4, 6, 0, 10, 2, 8], pinned: [0, 2],
                             budget: 6, certifiedImpossible: true)
        case "sx-22":
            // trivial; 6 arrangements, 6 reachable; start solved.
            return try Level(id: "sx-22", rows: 2, columns: 2, delta: 1,
                             source: 0, hues: [0, 3, 1, 2], pinned: [0],
                             budget: 12, certifiedImpossible: true)
        case "sx-23":
            // unsolvable; 60 arrangements, 60 reachable; start stalled:8,1.
            return try Level(id: "sx-23", rows: 3, columns: 3, walls: [2, 5], delta: 7,
                             source: 8, hues: [3, 8, 6, 9, 8, 7, 3], pinned: [7, 8],
                             budget: 4)
        case "sx-24":
            // stranded; 720 arrangements, 36 reachable; start stalled:6,1.
            return try Level(id: "sx-24", rows: 2, columns: 4, delta: 7,
                             source: 6, hues: [10, 0, 7, 3, 5, 2, 8, 9], pinned: [1, 6],
                             budget: 10, certifiedImpossible: true)
        default:
            preconditionFailure("no small level \(id)")
        }
    }

    /// The model's notes on the small levels, in ``sxIDs`` order.
    static let sxNotes: [SxNote] = makeNotes()

    /// The notes, one append per level (no nested literal).
    private static func makeNotes() -> [SxNote] {
        var notes: [SxNote] = []
        notes.append(SxNote(id: "sx-01", verdict: "solved",
                            swaps: [p(0, 3), p(0, 1), p(1, 2)],
                            target: [2, 4, 6, 0, 8], solutionCount: 1, reachable: nil,
                            searchWork: 73, entries: 55, states: 13, contrast: "0-1 stalled 2 2",
                            contradictsFlag: false, arrangements: 24, reachableFromStart: 24,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-02", verdict: "solved",
                            swaps: [p(1, 2), p(2, 6), p(2, 3)],
                            target: [10, 5, 0, 7, 3, 8, 1, 6], solutionCount: 1, reachable: nil,
                            searchWork: 7423, entries: 6186, states: 62, contrast: "0-1 stalled 4 4",
                            contradictsFlag: false, arrangements: 720, reachableFromStart: 720,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-03", verdict: "solved",
                            swaps: [p(5, 6), p(2, 6), p(2, 3)],
                            target: [7, 0, 1, 2, 6, 5, 4, 3], solutionCount: 1, reachable: nil,
                            searchWork: 551, entries: 441, states: 52, contrast: "1-2 stalled 3 6",
                            contradictsFlag: false, arrangements: 120, reachableFromStart: 120,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-04", verdict: "solved",
                            swaps: [p(3, 5), p(2, 3), p(1, 3)],
                            target: [2, 5, 11, 8, 2, 5], solutionCount: 1, reachable: nil,
                            searchWork: 70, entries: 47, states: 12, contrast: "1-3 stalled 5 2",
                            contradictsFlag: false, arrangements: 12, reachableFromStart: 12,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-05", verdict: "solved",
                            swaps: [p(5, 8), p(2, 5), p(1, 2)],
                            target: [7, 4, 1, 10, 10, 1, 4, 7], solutionCount: 1, reachable: nil,
                            searchWork: 253, entries: 190, states: 43, contrast: "0-1 stalled 3 2",
                            contradictsFlag: false, arrangements: 180, reachableFromStart: 180,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-06", verdict: "solved",
                            swaps: [p(0, 1), p(0, 2), p(2, 4), p(4, 5)],
                            target: [6, 8, 4, 10, 2, 0], solutionCount: 2, reachable: nil,
                            searchWork: 1031, entries: 825, states: 33, contrast: "0-1 stalled 2 4",
                            contradictsFlag: false, arrangements: 120, reachableFromStart: 120,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-07", verdict: "solved",
                            swaps: [p(3, 6), p(3, 4), p(1, 4), p(4, 5), p(4, 7), p(6, 7)],
                            target: [0, 10, 0, 2, 8, 2, 4, 6], solutionCount: 1, reachable: nil,
                            searchWork: 721, entries: 577, states: 325, contrast: "1-4 stalled 7 4",
                            contradictsFlag: false, arrangements: 360, reachableFromStart: 360,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-08", verdict: "solved",
                            swaps: [p(0, 1), p(0, 3), p(4, 5), p(3, 4)],
                            target: [2, 9, 4, 7, 0, 5], solutionCount: 3, reachable: nil,
                            searchWork: 1031, entries: 825, states: 58, contrast: "0-1 stalled 2 1",
                            contradictsFlag: false, arrangements: 120, reachableFromStart: 120,
                            shortestLists: 8))
        notes.append(SxNote(id: "sx-09", verdict: "solved",
                            swaps: [p(0, 3), p(4, 5), p(1, 4)],
                            target: [9, 5, 5, 1, 1, 9], solutionCount: 3, reachable: nil,
                            searchWork: 181, entries: 121, states: 15, contrast: "0-1 forked 2 5,1",
                            contradictsFlag: false, arrangements: 30, reachableFromStart: 30,
                            shortestLists: 6))
        notes.append(SxNote(id: "sx-10", verdict: "solved",
                            swaps: [p(0, 1), p(5, 6), p(1, 5), p(0, 1), p(6, 7), p(3, 7), p(5, 6)],
                            target: [11, 8, 11, 8, 2, 5, 2, 5], solutionCount: 1, reachable: nil,
                            searchWork: 373, entries: 280, states: 100, contrast: "0-1 stalled 4 1",
                            contradictsFlag: false, arrangements: 180, reachableFromStart: 180,
                            shortestLists: 56))
        notes.append(SxNote(id: "sx-11", verdict: "solved",
                            swaps: [p(0, 1), p(1, 2), p(0, 1)],
                            target: [9, 10, 11, 8, 0], solutionCount: 1, reachable: nil,
                            searchWork: 17, entries: 13, states: 10, contrast: "0-1 stalled 3 1",
                            contradictsFlag: false, arrangements: 24, reachableFromStart: 24,
                            shortestLists: 2))
        notes.append(SxNote(id: "sx-12", verdict: "solved",
                            swaps: [p(1, 2), p(7, 8), p(5, 8), p(6, 7), p(7, 8)],
                            target: [9, 2, 3, 8, 7, 10, 5, 0], solutionCount: 1, reachable: nil,
                            searchWork: 3247, entries: 2706, states: 128, contrast: "1-2 stalled 5 6",
                            contradictsFlag: false, arrangements: 720, reachableFromStart: 720,
                            shortestLists: 10))
        notes.append(SxNote(id: "sx-13", verdict: "solved",
                            swaps: [p(0, 4), p(4, 5), p(0, 4), p(5, 6), p(4, 5), p(0, 4), p(6, 7), p(3, 7), p(5, 6),
                                    p(4, 5), p(6, 7), p(5, 6)],
                            target: [8, 7, 2, 3, 9, 6, 5, 4], solutionCount: 1, reachable: nil,
                            searchWork: 4543, entries: 3786, states: 685, contrast: "0-4 stalled 1 6",
                            contradictsFlag: false, arrangements: 720, reachableFromStart: 720,
                            shortestLists: 2112))
        notes.append(SxNote(id: "sx-14", verdict: "trivial",
                            swaps: [],
                            target: [0, 5, 7, 2], solutionCount: 1, reachable: nil,
                            searchWork: 2, entries: 1, states: 1, contrast: nil,
                            contradictsFlag: false, arrangements: 1, reachableFromStart: 1,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-15", verdict: "trivial",
                            swaps: [],
                            target: [1, 4, 9, 6, 11, 2], solutionCount: 2, reachable: nil,
                            searchWork: 61, entries: 46, states: 1, contrast: "1-4 stalled 3 2",
                            contradictsFlag: false, arrangements: 24, reachableFromStart: 24,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-16", verdict: "stranded",
                            swaps: [],
                            target: nil, solutionCount: 3, reachable: 120,
                            searchWork: 1627, entries: 1356, states: 120, contrast: nil,
                            contradictsFlag: false, arrangements: 720, reachableFromStart: 120,
                            shortestLists: nil))
        notes.append(SxNote(id: "sx-17", verdict: "stranded",
                            swaps: [],
                            target: nil, solutionCount: 1, reachable: 6,
                            searchWork: 161, entries: 129, states: 6, contrast: nil,
                            contradictsFlag: false, arrangements: 120, reachableFromStart: 6,
                            shortestLists: nil))
        notes.append(SxNote(id: "sx-18", verdict: "unsolvable",
                            swaps: [],
                            target: nil, solutionCount: 0, reachable: nil,
                            searchWork: 1813, entries: 1209, states: nil, contrast: nil,
                            contradictsFlag: false, arrangements: 630, reachableFromStart: 630,
                            shortestLists: nil))
        notes.append(SxNote(id: "sx-19", verdict: "unsolvable",
                            swaps: [],
                            target: nil, solutionCount: 0, reachable: nil,
                            searchWork: 73, entries: 55, states: nil, contrast: nil,
                            contradictsFlag: false, arrangements: 60, reachableFromStart: 60,
                            shortestLists: nil))
        notes.append(SxNote(id: "sx-20", verdict: "unsolvable",
                            swaps: [],
                            target: nil, solutionCount: 0, reachable: nil,
                            searchWork: 165, entries: 124, states: nil, contrast: nil,
                            contradictsFlag: false, arrangements: 24, reachableFromStart: 24,
                            shortestLists: nil))
        notes.append(SxNote(id: "sx-21", verdict: "solved",
                            swaps: [p(1, 4), p(3, 4), p(4, 5)],
                            target: [4, 2, 0, 6, 8, 10], solutionCount: 2, reachable: nil,
                            searchWork: 61, entries: 46, states: 12, contrast: "1-4 stalled 3 2",
                            contradictsFlag: true, arrangements: 24, reachableFromStart: 24,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-22", verdict: "trivial",
                            swaps: [],
                            target: [0, 3, 1, 2], solutionCount: 2, reachable: nil,
                            searchWork: 25, entries: 17, states: 1, contrast: "1-3 stalled 2 2",
                            contradictsFlag: true, arrangements: 6, reachableFromStart: 6,
                            shortestLists: 1))
        notes.append(SxNote(id: "sx-23", verdict: "unsolvable",
                            swaps: [],
                            target: nil, solutionCount: 0, reachable: nil,
                            searchWork: 1, entries: 1, states: nil, contrast: nil,
                            contradictsFlag: false, arrangements: 60, reachableFromStart: 60,
                            shortestLists: nil))
        notes.append(SxNote(id: "sx-24", verdict: "stranded",
                            swaps: [],
                            target: nil, solutionCount: 3, reachable: 36,
                            searchWork: 7423, entries: 6186, states: 36, contrast: nil,
                            contradictsFlag: false, arrangements: 720, reachableFromStart: 36,
                            shortestLists: nil))
        return notes
    }

    /// The note of small level `id`.
    static func note(_ id: String) -> SxNote? {
        for note in sxNotes where note.id == id { return note }
        return nil
    }
}

@Suite struct NeonMosaicRouteSolverTests {
    typealias Level = NeonMosaicRouteLevel
    typealias Solver = NeonMosaicRouteSolver
    typealias Wave = NeonMosaicRouteWave
    typealias Puzzle = NeonMosaicRoutePuzzle
    typealias F = MosaicFixtures
    typealias X = MosaicSolverFixtures

    /// The most arrangements a level may have for the every-arrangement-as-start test: 24.
    static let startLimit: Int = 24

    // MARK: Helpers

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: MosaicArrangement?, budget: Int) -> MosaicSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The nodes of plain enumeration: the root plus, per depth d, the domain size to the power d.
    static func plainNodes(_ level: Level) -> Int {
        let size: Int = Wave.domain(level).count
        var nodes: Int = 1
        var layer: Int = 1
        for _ in Wave.variables(level) {
            layer *= size
            nodes += layer
        }
        return nodes
    }

    /// The parts the pruning and the plain search must agree on (not the search work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let solutionCount: Int?
        let target: MosaicArrangement?
        let swaps: [CellPair]
        let states: Int?
        let contrast: MosaicContrast?
        let contradictsFlag: Bool
    }

    /// The summary of `result`.
    static func summary(_ result: MosaicSolverResult) -> Summary {
        let w: MosaicWitness? = X.witness(result)
        return Summary(kind: X.kind(result), solutionCount: X.solutionCount(result), target: w?.target,
                       swaps: w?.swaps ?? [], states: X.states(result), contrast: w?.contrast,
                       contradictsFlag: w?.contradictsFlag ?? false)
    }

    /// Checks `result` against the brute force `brute` (kind, solution count, target, swap count, states, reachable).
    static func expectMatches(_ result: MosaicSolverResult, _ brute: X.MosaicBrute, _ label: String) {
        #expect(X.kind(result) == brute.kind, "\(label) kind")
        #expect(X.solutionCount(result) == brute.solutionCount, "\(label) solutions")
        #expect(X.states(result) == brute.states, "\(label) states")
        let w: MosaicWitness? = X.witness(result)
        #expect(w?.target == brute.target, "\(label) target")
        #expect(w?.swapCount == brute.swapCount, "\(label) swaps")
        if case let .stranded(_, reachable, _, _) = result {
            #expect(reachable == brute.reachable, "\(label) reachable")
        }
        if let proof = X.certificate(result) {
            #expect(proof.solutions.count == brute.solutionCount, "\(label) listed solutions")
        }
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(MosaicSolverError.budget(0).reasonCode == "r3-g12.solver")
        #expect(MosaicSolverError.start("board").reasonCode == "r3-g12.solver")
    }

    @Test func smallLevelsCoverTheTask() throws {
        // T-R03G1202-002: at least 20 small levels, each at most 4,096 arrangements, with every class of the task.
        let levels: [Level] = try X.smallLevels()
        #expect(levels.count >= 20)
        #expect(levels.count == X.sxNotes.count)
        var kinds: [String: Int] = [:]
        var walls: Int = 0
        var equalHues: Int = 0
        var severalOrders: Int = 0
        var rootRefuted: Int = 0
        var noSwapTrivial: Int = 0
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let note: X.SxNote = X.sxNotes[index]
            #expect(level.id == note.id)
            #expect(level.id == X.sxIDs[index])
            #expect(level.arrangementCount == note.arrangements, "\(level.id)")
            #expect(level.arrangementCount <= X.smallLimit, "\(level.id)")
            kinds[note.verdict, default: 0] += 1
            if !level.walls.isEmpty { walls += 1 }
            if Set(level.movableHues).count < level.movableHues.count { equalHues += 1 }
            if (note.shortestLists ?? 0) >= 2 { severalOrders += 1 }
            if note.searchWork == 1 { rootRefuted += 1 }
            if note.verdict == "trivial" && Wave.swaps(level, level.startArrangement).isEmpty && note.contrast == nil {
                noSwapTrivial += 1
            }
        }
        for verdict in ["solved", "trivial", "stranded", "unsolvable"] {
            #expect((kinds[verdict] ?? 0) >= 1, "\(verdict)")
        }
        #expect(walls >= 1)
        #expect(equalHues >= 1)
        #expect(severalOrders >= 1)
        #expect(rootRefuted >= 1)
        #expect(noSwapTrivial >= 1)
    }

    @Test func ownEnumerationsAgree() throws {
        // The brute force's multiset-permutation loop equals R03-G12-01's next-permutation walk (same order), and its
        // reachable walk equals R03-G12-01's plain breadth-first walk on the levels that walk can hold.
        for level in try X.bruteLevels() {
            let mine: [MosaicArrangement] = X.allArrangements(level)
            let plain: [[Int]] = F.plainArrangements(level)
            #expect(mine.count == plain.count, "\(level.id)")
            #expect(mine.count == level.arrangementCount, "\(level.id)")
            var same: Bool = mine.count == plain.count
            for index in 0..<min(mine.count, plain.count) where mine[index].hues != plain[index] { same = false }
            #expect(same, "\(level.id) order")
            #expect(Set(mine).count == mine.count, "\(level.id) distinct")
            if let walk = F.plainReachable(level, limit: X.smallLimit) {
                let reached: [MosaicArrangement] = X.reachable(level, from: level.startArrangement)
                var hues: [[Int]] = []
                for arrangement in reached { hues.append(arrangement.hues) }
                #expect(hues == walk, "\(level.id) reachable")
            }
        }
        #expect(X.solutionCount(try X.twoOrders()) == 1)
        #expect(X.allArrangements(try X.twoOrders()).count == 6)
        #expect(X.solutionCount(try X.hamming()) == 2)
        #expect(X.solutionCount(try X.routeForks()) == 0)
        #expect(X.reachable(try X.routeForks(), from: try X.routeForks().startArrangement).count == 3)
    }

    // MARK: The board rule (FR-R03G1202-007)

    @Test func boardRuleAcceptsStartsAndEveryArrangement() throws {
        for level in try X.bruteLevels() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startArrangement), "\(level.id) start")
            var accepted: Int = 0
            let all: [MosaicArrangement] = X.allArrangements(level)
            for arrangement in all where puzzle.isBoard(arrangement) { accepted += 1 }
            #expect(accepted == all.count, "\(level.id)")
        }
        let tall: Level = try F.tall()
        #expect(Puzzle(level: tall).isBoard(tall.startArrangement))
    }

    @Test func boardRuleRefusesTheRest() throws {
        let small: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: small)
        // Start 0 5 3 / 1 8 4 / 10 6 11; pinned 0, 1, 4.
        let refused: [[Int]] = [
            [3, 5, 0, 1, 8, 4, 10, 6, 11],      // pinned r0c0 moved (swapped with r0c2)
            [0, 8, 3, 1, 5, 4, 10, 6, 11],      // pinned r0c1 and r1c1 exchanged
            [0, 5, 7, 1, 8, 4, 10, 6, 11],      // hue 7 is not a movable hue
            [0, 5, 3, 1, 8, 3, 10, 6, 11],      // hue 3 twice, hue 4 missing
            [0, 5, 3, 1, 8, 4, 10, 6, 12],      // hue 12 outside 0 … 11
            [0, 5, 3, 1, 8, 4, 10, 6],          // one short
            [0, 5, 3, 1, 8, 4, 10, 6, 11, 11],  // one long
            [],                                 // nothing
        ]
        for hues in refused {
            #expect(!puzzle.isBoard(MosaicArrangement(hues: hues)), "\(hues)")
        }
        // nm-ring has walls 5 and 6: an arrangement that gives the walls a hue (one per board square) is refused.
        let ring: Level = try F.ring()
        var withWalls: [Int] = []
        var next: Int = 0
        for square in 0..<(ring.rows * ring.columns) {
            if ring.walls.contains(square) {
                withWalls.append(0)
            } else {
                withWalls.append(ring.hues[next])
                next += 1
            }
        }
        #expect(withWalls.count == 12)
        #expect(!Puzzle(level: ring).isBoard(MosaicArrangement(hues: withWalls)))
        #expect(Puzzle(level: ring).isBoard(ring.startArrangement))
        #expect(Puzzle(level: ring).isBoard(F.ringSolution))
    }

    // MARK: Brute force (FR-R03G1202-001 … 003, SC-R03G1202-001)

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try X.bruteLevels() {
            let result: MosaicSolverResult = try Solver.solve(level)
            Self.expectMatches(result, X.brute(level), level.id)
        }
    }

    @Test func smallLevelsMatchTheModelNotes() throws {
        for note in X.sxNotes {
            let level: Level = try X.sx(note.id)
            let result: MosaicSolverResult = try Solver.solve(level)
            let w: MosaicWitness? = X.witness(result)
            #expect(X.kind(result) == note.verdict, "\(note.id) verdict")
            #expect((w?.swaps ?? []) == note.swaps, "\(note.id) swaps")
            #expect(w?.target.hues == note.target, "\(note.id) target")
            #expect(X.solutionCount(result) == note.solutionCount, "\(note.id) solutions")
            #expect(X.searchWork(result) == note.searchWork, "\(note.id) search work")
            #expect(X.certificate(result)?.entries.count == note.entries, "\(note.id) entries")
            #expect(X.states(result) == note.states, "\(note.id) states")
            #expect(X.contrastText(w?.contrast) == note.contrast, "\(note.id) contrast")
            #expect((w?.contradictsFlag ?? false) == note.contradictsFlag, "\(note.id) contradicts")
            if case let .stranded(_, reachable, _, _) = result {
                #expect(reachable == note.reachable, "\(note.id) reachable")
            } else {
                #expect(note.reachable == nil, "\(note.id) reachable")
            }
            // The brute force agrees with the model on its own counts.
            let brute: X.MosaicBrute = X.brute(level)
            #expect(brute.solutionCount == note.solutionCount, "\(note.id) brute solutions")
            #expect(X.reachable(level, from: level.startArrangement).count == note.reachableFromStart,
                    "\(note.id) brute reachable")
            if let lists = note.shortestLists {
                #expect(X.shortestLists(level, from: level.startArrangement).count == lists, "\(note.id) lists")
            }
        }
    }

    @Test func fixedLevelsGiveTheModelTable() throws {
        // Spec §Model predictions: verdict, swaps, solutions, search work, certificate entries, states (default start
        // and budget). nm-tall runs here only: unsolvable after 14,629 nodes, no breadth-first search.
        let levels: [Level] = try F.fixtures()
        let verdicts: [String] = ["solved", "unsolvable", "unsolvable", "unsolvable", "solved", "solved", "stranded",
                                  "unsolvable", "unsolvable", "unsolvable"]
        let swaps: [Int?] = [4, nil, nil, nil, 4, 3, nil, nil, nil, nil]
        let solutions: [Int] = [1, 0, 0, 0, 1, 2, 1, 0, 0, 0]
        let searchWork: [Int] = [313, 2_010, 29, 25, 79, 742, 4_255, 21_896, 136, 14_629]
        let entries: [Int] = [261, 1_723, 15, 17, 66, 495, 3_546, 17_517, 109, 10_972]
        let states: [Int?] = [93, nil, nil, nil, 26, 56, 16, nil, nil, nil]
        #expect(levels.count == 10)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let result: MosaicSolverResult = try Solver.solve(level)
            #expect(level.id == F.ids[index])
            #expect(X.kind(result) == verdicts[index], "\(level.id) verdict")
            #expect(X.witness(result)?.swapCount == swaps[index], "\(level.id) swaps")
            #expect(X.solutionCount(result) == solutions[index], "\(level.id) solutions")
            #expect(X.searchWork(result) == searchWork[index], "\(level.id) search work")
            #expect(X.certificate(result)?.entries.count == entries[index], "\(level.id) entries")
            #expect(X.states(result) == states[index], "\(level.id) states")
            #expect(X.work(result) == searchWork[index] + (states[index] ?? 0), "\(level.id) work")
            if let proof = X.certificate(result) {
                #expect(proof.domainSizes == Array(repeating: Wave.domain(level).count,
                                                   count: Wave.variables(level).count), "\(level.id) sizes")
            }
        }
    }

    @Test func otherFixedWitnesses() throws {
        // nm-ring: r0c2–r0c3, r0c3–r1c3, r2c0–r2c1, r2c1–r2c2 to the ring solution; 6 shortest lists of 4 swaps.
        let ring: Level = try F.ring()
        let ringResult: MosaicSolverResult = try Solver.solve(ring)
        #expect(X.witness(ringResult)?.swaps == [X.p(2, 3), X.p(3, 7), X.p(8, 9), X.p(9, 10)])
        #expect(X.witness(ringResult)?.target == F.ringSolution)
        #expect(X.witness(ringResult)?.isUnique == true)
        #expect(X.shortestLists(ring, from: ring.startArrangement).count == 6)
        // The flagged cx-parity has no solving arrangement: unsolvable, which confirms the flag.
        let parity: MosaicSolverResult = try Solver.solve(try F.cxParity())
        #expect(X.kind(parity) == "unsolvable")
        #expect(X.certificate(parity)?.solutions.isEmpty == true)
    }

    // MARK: Witness order and replay (SC-R03G1202-007, FR-R03G1202-004)

    @Test func witnessIsTheFirstShortestListAndReplays() throws {
        var checked: Int = 0
        for level in try X.bruteLevels() {
            let result: MosaicSolverResult = try Solver.solve(level)
            guard let w = X.witness(result) else { continue }
            // Accepted one by one by the puzzle from the start, ending at the target, which solves physically.
            #expect(X.replay(level, from: level.startArrangement, w.swaps) == w.target, "\(level.id) replay")
            #expect(X.solves(level, w.target), "\(level.id) target solves")
            #expect(w.swapCount == w.swaps.count, "\(level.id)")
            #expect(w.work == w.searchWork + w.states, "\(level.id)")
            #expect(w.isUnique == (w.solutionCount == 1), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id) flag")
            if let contrast = w.contrast {
                let swapped: MosaicArrangement? = Puzzle(level: level).apply(contrast.swap, to: w.target)
                #expect(Puzzle(level: level).moves(in: w.target).contains(contrast.swap), "\(level.id) contrast")
                if let arrangement = swapped {
                    #expect(Wave.physicalJudge(level, arrangement) == contrast.judgement, "\(level.id) contrast")
                    #expect(contrast.judgement != .solved, "\(level.id) contrast")
                } else {
                    Issue.record("\(level.id): contrast swap refused")
                }
            }
            let reached: Int = X.reachable(level, from: level.startArrangement).count
            guard reached <= X.shortestListLimit else { continue }
            let lists: [[CellPair]] = X.shortestLists(level, from: level.startArrangement)
            #expect(lists.first == w.swaps, "\(level.id) first in move order")
            for list in lists {
                #expect(list.count == w.swapCount, "\(level.id) length")
            }
            checked += 1
        }
        #expect(checked >= 20)
    }

    @Test func everyArrangementAsStartMatchesBruteForce() throws {
        // FR-R03G1202-002: the backtracking search does not read the start, so the search work, solution count and
        // certificate are the same from every start; the breadth-first part matches the brute force from that start.
        for level in try X.bruteLevels() where level.arrangementCount <= Self.startLimit {
            let base: MosaicSolverResult = try Solver.solve(level)
            for start in X.allArrangements(level) {
                let result: MosaicSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) from \(start.hues)"
                Self.expectMatches(result, X.brute(level, from: start), label)
                #expect(X.searchWork(result) == X.searchWork(base), "\(label) search work")
                #expect(X.certificate(result) == X.certificate(base), "\(label) certificate")
                if let w = X.witness(result) {
                    #expect(X.replay(level, from: start, w.swaps) == w.target, "\(label) replay")
                    #expect(X.shortestLists(level, from: start).first == w.swaps, "\(label) first")
                }
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in [try F.fxSmall(), try F.triad(), try X.hamming(), try X.sx("sx-13")] {
            #expect(try Solver.solve(level) == (try Solver.solve(level)), "\(level.id)")
        }
    }

    // MARK: Acceptance scenarios (User Story 1)

    @Test func acceptanceScenarioFxSmall() throws {
        let small: Level = try F.fxSmall()
        let result: MosaicSolverResult = try Solver.solve(small)
        #expect(X.kind(result) == "solved")
        let w: MosaicWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.target == MosaicArrangement(hues: [0, 5, 10, 1, 8, 3, 6, 11, 4]))
        #expect(w?.swaps == F.fxWitness)
        #expect(w?.swaps == [X.p(6, 7), X.p(7, 8), X.p(5, 8), X.p(2, 5)])
        #expect(w?.swapCount == 4)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.searchWork == 313)
        #expect(w?.states == 93)
        #expect(w?.work == 406)
        #expect(w?.contradictsFlag == false)
        #expect(w?.contrast == MosaicContrast(swap: X.p(2, 5), judgement: .stalled(at: 1, covered: 2)))
        #expect(w?.certificate?.entries.count == 261)
        #expect(w?.certificate?.solutions.count == 1)
        #expect(X.shortestLists(small, from: small.startArrangement) == [F.fxWitness])
    }

    @Test func acceptanceScenarioTriad() throws {
        let triad: Level = try F.triad()
        let result: MosaicSolverResult = try Solver.solve(triad)
        #expect(X.kind(result) == "solved")
        let w: MosaicWitness? = X.witness(result)
        #expect(w?.swaps == [X.p(3, 4), X.p(4, 5), X.p(3, 4)])
        #expect(w?.target == MosaicArrangement(hues: [0, 4, 8, 8, 4, 0, 0, 4, 8]))
        #expect(w?.solutionCount == 2)
        #expect(w?.isUnique == false)
        #expect(w?.work == 742 + 56)
        // The other solution is 6 swaps away.
        let walk: X.Walk = X.layers(triad, from: triad.startArrangement)
        var distances: [Int] = []
        for arrangement in walk.order where X.solves(triad, arrangement) {
            distances.append(walk.depth[arrangement] ?? -1)
        }
        #expect(distances == [3, 6])
    }

    @Test func acceptanceScenarioSnake() throws {
        let snake: Level = try F.snake()
        let result: MosaicSolverResult = try Solver.solve(snake)
        #expect(X.kind(result) == "stranded")
        #expect(X.witness(result) == nil)
        guard case let .stranded(count, reachable, work, certificate) = result else {
            Issue.record("nm-snake is not stranded")
            return
        }
        #expect(count == 1)
        #expect(reachable == 16)
        #expect(work == 4_255 + 16)
        #expect(certificate?.entries.count == 3_546)
        #expect(certificate?.solutions.count == 1)
    }

    // MARK: Counterexamples (SC-R03G1202-008)

    @Test func twoOrdersCountsOneArrangement() throws {
        let level: Level = try X.twoOrders()
        let result: MosaicSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: MosaicWitness? = X.witness(result)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.target == X.twoOrdersTarget)
        #expect(w?.swaps == [X.p(0, 3), X.p(1, 2)])
        #expect(w?.searchWork == 19)
        #expect(w?.states == 5)
        #expect(w?.certificate?.entries.count == 10)
        #expect(w?.contrast == MosaicContrast(swap: X.p(0, 3), judgement: .stalled(at: 4, covered: 4)))
        // 4 tile permutations of the 4 movable tiles give the one solving arrangement; 2 commuting orders reach it.
        #expect(X.allArrangements(level).count == 6)
        #expect(X.shortestLists(level, from: level.startArrangement) == [[X.p(0, 3), X.p(1, 2)],
                                                                         [X.p(1, 2), X.p(0, 3)]])
    }

    @Test func hammingTakesTheNearestBySwaps() throws {
        let level: Level = try X.hamming()
        let result: MosaicSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: MosaicWitness? = X.witness(result)
        #expect(w?.target == X.hammingTarget)
        #expect(w?.target != X.hammingDecoy)
        #expect(w?.swaps == [X.p(1, 4), X.p(1, 2), X.p(3, 4)])
        #expect(w?.solutionCount == 2)
        #expect(w?.searchWork == 165)
        #expect(w?.states == 13)
        #expect(w?.certificate?.entries.count == 124)
        // The decoy differs from the start in 2 tiles but is 5 swaps away; the target differs in 4 and is 3 away.
        let walk: X.Walk = X.layers(level, from: level.startArrangement)
        #expect(walk.depth[X.hammingDecoy] == 5)
        #expect(walk.depth[X.hammingTarget] == 3)
        var decoyOff: Int = 0
        var targetOff: Int = 0
        for index in 0..<level.hues.count {
            if X.hammingDecoy.hues[index] != level.hues[index] { decoyOff += 1 }
            if X.hammingTarget.hues[index] != level.hues[index] { targetOff += 1 }
        }
        #expect(decoyOff == 2)
        #expect(targetOff == 4)
    }

    @Test func routeForksIsUnsolvableBeyondItsReachableSet() throws {
        let level: Level = try X.routeForks()
        #expect(level.certifiedImpossible)
        let result: MosaicSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "unsolvable")
        #expect(X.work(result) == 22)
        #expect(X.certificate(result)?.entries.count == 15)
        #expect(X.certificate(result)?.solutions.isEmpty == true)
        // Only 3 of the 12 arrangements are reachable; the certificate covers all 12.
        #expect(X.allArrangements(level).count == 12)
        #expect(X.reachable(level, from: level.startArrangement).count == 3)
        // The route's hue sequence fits, but the wave forks at the source.
        #expect(Wave.physicalJudge(level, X.routeForksFork) == .forked(at: 0, squares: [1, 2]))
    }

    @Test func pinnedDeadIsRefutedAtTheRoot() throws {
        let level: Level = try X.pinnedDead()
        #expect(Wave.firstViolation(level, prefix: []) == 1)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [2, 2, 2],
                                                            entries: [.deadEnd(prefix: [], constraint: 1)])
        #expect(try Solver.solve(level) == .unsolvable(work: 1, certificate: expected))
        // Plain enumeration judges all 8 full vectors instead: 1 + 2 + 4 + 8 nodes.
        let plain: MosaicSolverResult = try Solver.solve(level, start: nil, budget: 1_000, checkAtFullDepth: true)
        #expect(X.kind(plain) == "unsolvable")
        #expect(X.work(plain) == 15)
        #expect(X.certificate(plain)?.entries.count == 8)
    }

    // MARK: Pruning (SC-R03G1202-002)

    @Test func pruningEqualsPlainEnumeration() throws {
        var cut: Int = 0
        for level in try X.smallSet() {
            let pruned: MosaicSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                              checkAtFullDepth: false)
            let plain: MosaicSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                             checkAtFullDepth: true)
            #expect(Self.summary(pruned) == Self.summary(plain), "\(level.id)")
            #expect(pruned == (try Solver.solve(level)), "\(level.id)")
            #expect(X.searchWork(plain) == Self.plainNodes(level), "\(level.id)")
            let prunedWork: Int = X.searchWork(pruned) ?? 0
            let plainWork: Int = X.searchWork(plain) ?? 0
            #expect(prunedWork <= plainWork, "\(level.id)")
            if prunedWork < plainWork { cut += 1 }
            if let a = X.certificate(pruned), let b = X.certificate(plain) {
                #expect(a.solutions == b.solutions, "\(level.id) listed solutions")
            }
        }
        #expect(cut >= 1)
    }

    // MARK: Budget, trivial starts (SC-R03G1202-003)

    @Test func budgetIsHonoured() throws {
        // r03-g12-fx-small needs 313 search nodes and 93 states (406).
        let small: Level = try F.fxSmall()
        let ample: MosaicSolverResult = try Solver.solve(small)
        #expect(X.work(ample) == 406)
        // The first search is unfinished.
        for budget in [1, 2, 100, 312] {
            #expect(try Solver.solve(small, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        // The second search is unfinished (313: no budget left for it); the work equals the budget.
        for budget in [313, 350, 405] {
            #expect(try Solver.solve(small, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(small, budget: 406) == ample)
        #expect(try Solver.solve(small, budget: Solver.defaultBudget) == ample)
        #expect(try Solver.solve(small, budget: Solver.maxBudget) == ample)
        #expect(Self.refusal(small, start: nil, budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: nil, budget: 100_000_001) == .budget(100_000_001))
        // Every small level: its need gives the result, one less gives undecided with that work.
        for level in try X.smallSet() {
            let result: MosaicSolverResult = try Solver.solve(level)
            let need: Int = X.work(result)
            #expect(X.kind(result) != "undecided", "\(level.id)")
            #expect(try Solver.solve(level, budget: need) == result, "\(level.id)")
            if need > 1 {
                #expect(try Solver.solve(level, budget: need - 1) == .undecided(work: need - 1), "\(level.id)")
            }
        }
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g12-fx-small from its only solving arrangement: trivial, 0 swaps, 1 state, the same search.
        let small: Level = try F.fxSmall()
        let result: MosaicSolverResult = try Solver.solve(small, start: F.fxSolution)
        #expect(X.kind(result) == "trivial")
        let w: MosaicWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.swaps.isEmpty == true)
        #expect(w?.swapCount == 0)
        #expect(w?.states == 1)
        #expect(w?.searchWork == 313)
        #expect(w?.work == 314)
        #expect(w?.solutionCount == 1)
        #expect(w?.contrast == MosaicContrast(swap: X.p(2, 5), judgement: .stalled(at: 1, covered: 2)))
        // A start that allows no swap (one movable square): trivial with no contrast.
        for note in X.sxNotes where note.verdict == "trivial" {
            let level: Level = try X.sx(note.id)
            guard Wave.swaps(level, level.startArrangement).isEmpty else { continue }
            let lone: MosaicSolverResult = try Solver.solve(level)
            #expect(X.kind(lone) == "trivial", "\(note.id)")
            #expect(X.witness(lone)?.contrast == nil, "\(note.id)")
            #expect(X.witness(lone)?.states == 1, "\(note.id)")
        }
    }

    // MARK: Refusals (FR-R03G1202-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        let wrongLength: MosaicArrangement = MosaicArrangement(hues: [0, 5, 3, 1, 8, 4, 10, 6])
        let movedPin: MosaicArrangement = MosaicArrangement(hues: [3, 5, 0, 1, 8, 4, 10, 6, 11])
        let starts: [MosaicArrangement?] = [nil, nil, nil, wrongLength, movedPin,
                                            MosaicArrangement(hues: [0, 5, 7, 1, 8, 4, 10, 6, 11])]
        let budgets: [Int] = [0, -1, Solver.maxBudget + 1, 100, 100, 100]
        let errors: [MosaicSolverError] = [.budget(0), .budget(-1), .budget(100_000_001), .start("board"),
                                           .start("board"), .start("board")]
        #expect(errors.count >= 4)
        for index in 0..<errors.count {
            let error: MosaicSolverError? = Self.refusal(small, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g12.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: wrongLength, budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: movedPin, budget: Solver.maxBudget + 1) == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: F.fxSolution, budget: 1) == nil)
        #expect(Self.refusal(small, start: small.startArrangement, budget: 100) == nil)
    }

    // MARK: The impossibility flag

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        var contradicting: Int = 0
        for level in try X.smallLevels() {
            let result: MosaicSolverResult = try Solver.solve(level)
            guard let w = X.witness(result) else {
                continue
            }
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            if w.contradictsFlag {
                contradicting += 1
                // A reachable arrangement solves although the level is flagged.
                #expect(X.solves(level, w.target), "\(level.id)")
            }
        }
        #expect(contradicting >= 1)
        // sx-21 (solved) and sx-22 (trivial) are flagged, and a reachable arrangement solves each.
        #expect(X.witness(try Solver.solve(try X.sx("sx-21")))?.contradictsFlag == true)
        #expect(X.witness(try Solver.solve(try X.sx("sx-22")))?.contradictsFlag == true)
        // Unflagged witnesses never contradict.
        #expect(X.witness(try Solver.solve(try F.fxSmall()))?.contradictsFlag == false)
        // Flagged levels without a reachable solution confirm the flag: unsolvable or stranded.
        #expect(X.kind(try Solver.solve(try X.sx("sx-20"))) == "unsolvable")
        #expect(X.kind(try Solver.solve(try X.sx("sx-24"))) == "stranded")
        #expect(X.kind(try Solver.solve(try X.routeForks())) == "unsolvable")
    }

    // MARK: Opt-in memory measurement (T-R03G1202-011)

    /// The peak resident size of this process in bytes (`getrusage`); nil where it is not available.
    static func peakResidentBytes() -> Int? {
        #if canImport(Darwin)
        var usage: rusage = rusage()
        guard getrusage(RUSAGE_SELF, &usage) == 0 else { return nil }
        return Int(usage.ru_maxrss)
        #else
        return nil
        #endif
    }

    @Test func memoryOfTheFullBreadthFirstSearch() throws {
        guard ProcessInfo.processInfo.environment["VC_MEASURE_MEMORY"] == "1" else { return }
        let tall: Level = try F.tall()
        let before: Int? = Self.peakResidentBytes()
        let puzzle: PackedMosaicPuzzle = PackedMosaicPuzzle(level: tall)
        let start: PackedMosaicPuzzle.State = puzzle.code(tall.startArrangement)
        let outcome: ShortestPathOutcome<PackedMosaicPuzzle> = try PuzzleShortestPath.search(
            puzzle, from: start, budget: 1_000_000, isGoal: { (_: PackedMosaicPuzzle.State) -> Bool in false })
        let after: Int? = Self.peakResidentBytes()
        #expect(outcome == .exhausted(explored: 900_900))
        if case let .exhausted(explored) = outcome {
            print("NeonMosaicRouteSolverTests memory: nm-tall explored \(explored)")
        }
        print("NeonMosaicRouteSolverTests memory: peak resident bytes before \(before.map { String($0) } ?? "n/a"), "
              + "after \(after.map { String($0) } ?? "n/a")")
    }
}
