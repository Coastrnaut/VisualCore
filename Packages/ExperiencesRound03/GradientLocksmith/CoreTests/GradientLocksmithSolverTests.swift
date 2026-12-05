// GradientLocksmithSolverTests — feature R03-G06-02 T-R03G0602-006 (agent D) (FR-R03G0602-001 … 007, 012;
// SC-R03G0602-001 … 003, 007; clarifications 1 … 4 and 8, second-pass clarifications 1 and 2; spec §Edge cases and
// §Counterexamples 1 … 3; contracts/gradient-locksmith-solver.md). The solver against an in-test brute force that
// judges every setting with `GradientLocksmithPuzzle.isSolved` only: odometer order over the free wheels' values
// (`level.freeWheels`, the last free wheel fastest, values 0 … S − 1), each value vector turned into offsets by
// `GradientLocksmithLock.prefixOffsets`; cost Σ `RingTurns.distance` from the start over the free wheels, ties by the
// changed free wheels, then by the first vector met (the lexicographically least). Every R03-G06-01 fixture (all ten
// have at most 4,096 settings), the three counterexample levels and the 23 small levels of `LockSolverFixtures` give
// the same result kind, target, turns, turn count, changed wheels, opening count and contrast; the turns are accepted
// one by one by `GradientLocksmithPuzzle.apply` from the start and end at the target; the certificate lists exactly
// the brute force's opening vectors. The decomposition (pins, then seam places, each at its decision depth) equals the
// judgement on every reachable setting and every prefix, `isBoard` accepts exactly the reachable settings among the
// probes, and the early-deciding search equals plain enumeration (the internal `checkAtFullDepth` variant, whose work
// is 1 + S + S² + … + S^F). Decision depths are hand-worked on four levels. Budget: `undecided(work: budget)` below the
// need (`ProductSearch` stops before the node that would exceed it), the full result with an ample budget.
// gl-10-twelve and r03-g06-cx-handedness give `unsolvable` with a certificate; an opening start gives `trivial` with 0
// turns; refusals carry "r3-g06.solver", the budget checked first.
//
// The small levels (budget 10; S 3 … 12; 2 … 4 wheels; fixed, free and geared wheels; each checked before the run
// with an independent model of the R03-G06-01 rules: paintings without equal neighbours and aperiodic, drivers nearer
// the core, fixed seams holding, the start closed; their openings are noted per level): s01 S 3; s02 the only opening
// one turn backward (counterexample 2: a forward-only count gives 7); s03 half the ring (+1 on the tie); s04 two
// openings of equal turns and changed wheels (the value tie); s05 the changed-wheel tie (the lexicographically
// smaller (1, 1) loses to (2, 0)); s06 … s08 geared with (+1), against (−1) and a chain; s09 and s10 two fixed wheels
// (seam 0 decided at depth 0); s11, s12 and s22 unsolvable; s13 and s19 three free wheels; s14 S 12 with a six-turn
// half ring; s15 two free wheels backward; s16 a geared wheel at S 10; s17 two openings at S 11; s18 a geared wheel
// between free wheels; s20 a fixed middle wheel; s21 a value tie between starts off zero; s23 twelve openings.
// Explicit types, plain loops, fixed values; no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

/// The small levels of the solver tests, built from the R03-G06-01 fixture builders (budget 10).
enum LockSolverFixtures {
    typealias Level = GradientLocksmithLevel
    typealias E = GradientLocksmithError
    typealias F = GradientLocksmithLevelTests

    /// The ids of the small levels, in test order.
    static let ids: [String] = [
        "gl-s01-three", "gl-s02-backward", "gl-s03-half", "gl-s04-value-tie", "gl-s05-changed-tie",
        "gl-s06-gear-with", "gl-s07-gear-against", "gl-s08-chain", "gl-s09-fixed-pair", "gl-s10-late-free",
        "gl-s11-none", "gl-s12-none-two", "gl-s13-three-free", "gl-s14-twelve", "gl-s15-nine", "gl-s16-ten-gear",
        "gl-s17-eleven", "gl-s18-mixed", "gl-s19-many", "gl-s20-fixed-middle", "gl-s21-starts", "gl-s22-none-gear",
        "gl-s23-seven-pair",
    ]

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// A level with budget 10.
    static func make(_ id: String, sectors: Int, wheels: [LockWheel], pins: [LockPin]) throws(E) -> Level {
        try Level(id: id, sectors: sectors, wheels: wheels, pins: pins, budget: 10)
    }

    /// The small level `id` (see the file header; offsets are written in wheel order, the core first).
    static func small(_ id: String) throws(E) -> Level {
        switch id {
        case "gl-s01-three":
            // Start (0, 1); 1 opening free value vector(s) (2); target (0, 2): 1 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 3,
                            wheels: [F.fixed([5, 9, 3]),
                                     F.free([8, 2, 4], start: 1)],
                            pins: [F.pin(0, 0, 9)])
        case "gl-s02-backward":
            // Start (0, 1); 1 opening free value vector(s) (0); target (0, 0): 1 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 8,
                            wheels: [F.fixed([6, 10, 1, 6, 5, 1, 7, 2]),
                                     F.free([8, 6, 2, 3, 10, 3, 5, 10], start: 1)],
                            pins: [F.pin(0, 2, 1), F.pin(0, 3, 9), F.pin(0, 5, 2), F.pin(0, 6, 10)])
        case "gl-s03-half":
            // Start (0, 0); 1 opening free value vector(s) (2); target (0, 2): 2 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 4,
                            wheels: [F.fixed([7, 0, 7, 4]),
                                     F.free([11, 2, 9, 10])],
                            pins: [F.pin(0, 0, 2), F.pin(0, 3, 10)])
        case "gl-s04-value-tie":
            // Start (0, 0, 0); 2 opening free value vector(s) (0, 1), (1, 0); target (0, 0, 1): 1 turn(s), 1 changed
            // wheel(s).
            return try make(id, sectors: 5,
                            wheels: [F.fixed([3, 8, 4, 10, 0]),
                                     F.free([9, 2, 1, 4, 11]),
                                     F.free([10, 3, 8, 5, 0])],
                            pins: [F.pin(1, 3, 4)])
        case "gl-s05-changed-tie":
            // Start (0, 0, 0); 3 opening free value vector(s) (1, 1), (2, 0), (5, 3); target (0, 2, 0): 2 turn(s), 1
            // changed wheel(s).
            return try make(id, sectors: 6,
                            wheels: [F.fixed([4, 6, 7, 10, 9, 5]),
                                     F.free([11, 5, 8, 1, 6, 5]),
                                     F.free([0, 6, 2, 11, 10, 6])],
                            pins: [F.pin(1, 3, 6)])
        case "gl-s06-gear-with":
            // Start (0, 0, 2); 1 opening free value vector(s) (3); target (0, 3, 1): 1 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 4,
                            wheels: [F.fixed([3, 5, 6, 7]),
                                     F.free([1, 8, 6, 0]),
                                     F.geared([7, 10, 6, 9], on: 1, sign: 1, start: 2)],
                            pins: [F.pin(0, 3, 6)])
        case "gl-s07-gear-against":
            // Start (0, 2, 1); 1 opening free value vector(s) (4); target (0, 4, 4): 2 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 5,
                            wheels: [F.fixed([4, 9, 1, 5, 3]),
                                     F.free([10, 1, 10, 9, 3], start: 2),
                                     F.geared([9, 11, 8, 4, 0], on: 1, sign: -1, start: 1)],
                            pins: [F.pin(1, 1, 10), F.pin(1, 3, 9), F.pin(1, 4, 11)])
        case "gl-s08-chain":
            // Start (0, 0, 0, 1); 1 opening free value vector(s) (2); target (0, 2, 1, 0): 1 turn(s), 1 changed
            // wheel(s).
            return try make(id, sectors: 3,
                            wheels: [F.fixed([7, 1, 6]),
                                     F.free([3, 8, 5]),
                                     F.geared([3, 5, 10], on: 1, sign: -1),
                                     F.geared([4, 2, 8], on: 2, sign: -1, start: 1)],
                            pins: [F.pin(0, 0, 1), F.pin(2, 1, 11)])
        case "gl-s09-fixed-pair":
            // Start (0, 0, 0); 1 opening free value vector(s) (3); target (0, 0, 3): 3 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 6,
                            wheels: [F.fixed([1, 3, 5, 0, 6, 5]),
                                     F.fixed([2, 9, 0, 8, 2, 1]),
                                     F.free([1, 6, 11, 5, 3, 5])],
                            pins: [F.pin(0, 4, 8), F.pin(1, 2, 5)])
        case "gl-s10-late-free":
            // Start (0, 0, 0, 0); 1 opening free value vector(s) (1); target (0, 0, 1, 1): 1 turn(s), 1 changed
            // wheel(s).
            return try make(id, sectors: 4,
                            wheels: [F.fixed([7, 9, 8, 11]),
                                     F.fixed([10, 4, 1, 6]),
                                     F.free([2, 3, 4, 5]),
                                     F.geared([0, 5, 11, 2], on: 2, sign: 1)],
                            pins: [F.pin(0, 1, 7), F.pin(1, 2, 2), F.pin(2, 0, 9), F.pin(2, 2, 2)])
        case "gl-s11-none":
            // Start (0, 0); none of the 7 settings opens.
            return try make(id, sectors: 7,
                            wheels: [F.fixed([9, 4, 0, 11, 1, 11, 0]),
                                     F.free([1, 10, 9, 6, 0, 4, 0])],
                            pins: [F.pin(0, 0, 10), F.pin(0, 5, 10)])
        case "gl-s12-none-two":
            // Start (0, 0, 0); none of the 16 settings opens.
            return try make(id, sectors: 4,
                            wheels: [F.fixed([0, 8, 6, 8]),
                                     F.free([8, 4, 0, 4]),
                                     F.free([2, 7, 0, 5])],
                            pins: [F.pin(0, 1, 11), F.pin(1, 1, 9)])
        case "gl-s13-three-free":
            // Start (0, 0, 0, 0); 3 opening free value vector(s) (1, 2, 0), (1, 2, 1), (1, 2, 2); target (0, 1, 2, 0):
            // 2 turn(s), 2 changed wheel(s).
            return try make(id, sectors: 3,
                            wheels: [F.fixed([1, 7, 11]),
                                     F.free([0, 9, 8]),
                                     F.free([10, 0, 2]),
                                     F.free([11, 4, 9])],
                            pins: [F.pin(1, 2, 1)])
        case "gl-s14-twelve":
            // Start (0, 5); 1 opening free value vector(s) (11); target (0, 11): 6 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 12,
                            wheels: [F.fixed([10, 6, 0, 4, 3, 4, 9, 6, 2, 5, 1, 9]),
                                     F.free([6, 1, 9, 8, 3, 0, 5, 0, 7, 10, 2, 7], start: 5)],
                            pins: [F.pin(0, 0, 3), F.pin(0, 1, 3)])
        case "gl-s15-nine":
            // Start (0, 3, 7); 1 opening free value vector(s) (1, 4); target (0, 1, 4): 5 turn(s), 2 changed wheel(s).
            return try make(id, sectors: 9,
                            wheels: [F.fixed([5, 1, 8, 6, 1, 3, 9, 3, 1]),
                                     F.free([4, 7, 5, 10, 8, 11, 9, 10, 0], start: 3),
                                     F.free([2, 0, 6, 4, 3, 5, 2, 8, 4], start: 7)],
                            pins: [F.pin(0, 7, 6), F.pin(1, 2, 1), F.pin(1, 8, 5)])
        case "gl-s16-ten-gear":
            // Start (0, 0, 4); 1 opening free value vector(s) (7); target (0, 7, 7): 3 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 10,
                            wheels: [F.fixed([6, 3, 1, 6, 3, 7, 6, 9, 3, 2]),
                                     F.free([0, 7, 0, 7, 9, 2, 9, 6, 2, 11]),
                                     F.geared([8, 2, 3, 0, 11, 5, 1, 10, 0, 2], on: 1, sign: -1, start: 4)],
                            pins: [F.pin(1, 3, 4)])
        case "gl-s17-eleven":
            // Start (0, 6); 2 opening free value vector(s) (2), (9); target (0, 9): 3 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 11,
                            wheels: [F.fixed([11, 6, 3, 7, 2, 0, 4, 2, 6, 7, 2]),
                                     F.free([5, 3, 8, 11, 5, 6, 8, 2, 1, 0, 9], start: 6)],
                            pins: [F.pin(0, 2, 2), F.pin(0, 4, 6)])
        case "gl-s18-mixed":
            // Start (0, 0, 0, 2); 1 opening free value vector(s) (4, 5); target (0, 4, 4, 5): 5 turn(s), 2 changed
            // wheel(s).
            return try make(id, sectors: 6,
                            wheels: [F.fixed([6, 5, 9, 0, 7, 10]),
                                     F.free([6, 5, 2, 6, 3, 4]),
                                     F.geared([1, 7, 5, 9, 4, 5], on: 1, sign: 1),
                                     F.free([8, 2, 6, 3, 7, 2], start: 2)],
                            pins: [F.pin(0, 2, 6), F.pin(0, 5, 7), F.pin(2, 3, 2)])
        case "gl-s19-many":
            // Start (0, 0, 0, 0); 6 opening free value vector(s) (1, 0, 1), (1, 0, 3), (1, 2, 1), (1, 2, 3), (1, 3, 0),
            // (1, 3, 2); target (0, 1, 0, 1): 2 turn(s), 2 changed wheel(s).
            return try make(id, sectors: 4,
                            wheels: [F.fixed([10, 0, 4, 7]),
                                     F.free([4, 11, 2, 8]),
                                     F.free([7, 11, 7, 8]),
                                     F.free([7, 11, 3, 11])],
                            pins: [F.pin(0, 3, 7)])
        case "gl-s20-fixed-middle":
            // Start (0, 0, 0, 1); 1 opening free value vector(s) (2, 3); target (0, 2, 0, 3): 4 turn(s), 2 changed
            // wheel(s).
            return try make(id, sectors: 5,
                            wheels: [F.fixed([8, 7, 2, 6, 2]),
                                     F.free([7, 5, 7, 6, 3]),
                                     F.fixed([7, 8, 4, 7, 8]),
                                     F.free([9, 6, 10, 2, 0], start: 1)],
                            pins: [F.pin(0, 3, 11), F.pin(1, 3, 2), F.pin(2, 0, 3), F.pin(2, 4, 10)])
        case "gl-s21-starts":
            // Start (0, 5, 3); 3 opening free value vector(s) (0, 6), (2, 1), (2, 5); target (0, 2, 1): 5 turn(s), 2
            // changed wheel(s).
            return try make(id, sectors: 8,
                            wheels: [F.fixed([6, 4, 9, 4, 11, 9, 7, 1]),
                                     F.free([2, 7, 4, 8, 5, 2, 1, 10], start: 5),
                                     F.free([3, 7, 0, 10, 2, 7, 9, 0], start: 3)],
                            pins: [F.pin(1, 6, 2)])
        case "gl-s22-none-gear":
            // Start (0, 0, 0); none of the 5 settings opens.
            return try make(id, sectors: 5,
                            wheels: [F.fixed([1, 9, 3, 0, 7]),
                                     F.free([2, 4, 10, 11, 6]),
                                     F.geared([2, 1, 9, 3, 0], on: 1, sign: 1)],
                            pins: [F.pin(0, 1, 10), F.pin(0, 3, 5), F.pin(0, 4, 2)])
        case "gl-s23-seven-pair":
            // Start (0, 0, 0); 12 opening free value vector(s) (1, 1), (1, 2), (1, 3), (1, 5), (3, 0), (3, 3), (3, 4),
            // (3, 5), (6, 0), (6, 1), (6, 3), (6, 6); target (0, 6, 0): 1 turn(s), 1 changed wheel(s).
            return try make(id, sectors: 7,
                            wheels: [F.fixed([5, 8, 0, 4, 0, 6, 0]),
                                     F.free([7, 3, 2, 6, 2, 11, 2]),
                                     F.free([4, 7, 0, 3, 6, 3, 0])],
                            pins: [F.pin(0, 5, 8)])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct GradientLocksmithSolverTests {
    typealias Level = GradientLocksmithLevel
    typealias Solver = GradientLocksmithSolver
    typealias Lock = GradientLocksmithLock
    typealias Puzzle = GradientLocksmithPuzzle
    typealias F = GradientLocksmithLevelTests
    typealias Small = LockSolverFixtures
    typealias Counter = CounterexampleFixture

    /// The most settings a brute-forced level may have: 4,096.
    static let settingLimit: Int = 4_096

    // MARK: Variables and settings

    /// The number of settings S^F, or nil above ``settingLimit``.
    static func settingCount(_ level: Level) -> Int? {
        var total: Int = 1
        for _ in level.freeWheels {
            total *= level.sectors
            if total > settingLimit { return nil }
        }
        return total
    }

    /// The certificate's domain sizes: S per free wheel.
    static func domainSizes(_ level: Level) -> [Int] {
        Array(repeating: level.sectors, count: level.freeWheels.count)
    }

    /// The free-wheel value vector of setting number `index` (the last free wheel fastest).
    static func values(_ level: Level, index: Int) -> [Int] {
        let count: Int = level.freeWheels.count
        var result: [Int] = Array(repeating: 0, count: count)
        var rest: Int = index
        var position: Int = count - 1
        while position >= 0 {
            result[position] = rest % level.sectors
            rest /= level.sectors
            position -= 1
        }
        return result
    }

    /// The offsets of the free-wheel values `values` (fixed wheels at their start, geared wheels where their root
    /// puts them).
    static func board(_ level: Level, values: [Int]) -> LockOffsets {
        Lock.prefixOffsets(level, free: values).offsets
    }

    /// Every reachable setting, in odometer order of the free values.
    static func boards(_ level: Level) -> [LockOffsets] {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var result: [LockOffsets] = []
        for index in 0..<total { result.append(board(level, values: values(level, index: index))) }
        return result
    }

    /// The free wheels' entries of `offsets`, in wheel order.
    static func freeValues(_ level: Level, _ offsets: LockOffsets) -> [Int] {
        var result: [Int] = []
        for wheel in level.freeWheels { result.append(offsets.wheels[wheel]) }
        return result
    }

    // MARK: Brute force

    /// What the brute force found from one start.
    struct Brute {
        /// The best opening setting, nil when none opens.
        let target: LockOffsets?
        /// Σ `RingTurns.distance` from the start to the target over the free wheels.
        let turns: Int
        /// The free wheels whose value differs between the start and the target.
        let changed: Int
        /// Every opening value vector, in odometer order.
        let opening: [[Int]]
    }

    /// Every setting of `level` judged with `GradientLocksmithPuzzle.isSolved` only; the best is the least (turns,
    /// changed wheels), the first met (the least value vector) on a tie.
    static func brute(_ level: Level, start: LockOffsets) -> Brute {
        let puzzle: Puzzle = Puzzle(level: level)
        let free: [Int] = level.freeWheels
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var target: LockOffsets? = nil
        var bestTurns: Int = 0
        var bestChanged: Int = 0
        var opening: [[Int]] = []
        for index in 0..<total {
            let vector: [Int] = values(level, index: index)
            let offsets: LockOffsets = board(level, values: vector)
            guard puzzle.isSolved(offsets) else { continue }
            opening.append(vector)
            var turns: Int = 0
            var changed: Int = 0
            for position in 0..<free.count {
                let from: Int = start.wheels[free[position]]
                turns += RingTurns.distance(from: from, to: vector[position], count: level.sectors)
                if from != vector[position] { changed += 1 }
            }
            if target == nil || turns < bestTurns || (turns == bestTurns && changed < bestChanged) {
                target = offsets
                bestTurns = turns
                bestChanged = changed
            }
        }
        return Brute(target: target, turns: bestTurns, changed: bestChanged, opening: opening)
    }

    /// The turns from `start` to `target`: free wheel by free wheel in wheel order, `RingTurns.plan`'s delta repeated
    /// its count.
    static func expectedTurns(_ level: Level, from start: LockOffsets, to target: LockOffsets) -> [LockMove] {
        var result: [LockMove] = []
        for wheel in level.freeWheels {
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: start.wheels[wheel], to: target.wheels[wheel],
                                                                 count: level.sectors)
            for _ in 0..<plan.count { result.append(LockMove(wheel: wheel, direction: plan.delta)) }
        }
        return result
    }

    /// `count` turns of `wheel` by `direction`.
    static func run(_ wheel: Int, _ direction: Int, _ count: Int) -> [LockMove] {
        Array(repeating: LockMove(wheel: wheel, direction: direction), count: count)
    }

    /// The first puzzle move from `target` (`moves(in:)` order) whose setting does not open, with the judgement's
    /// reason; nil when every single turn still opens.
    static func expectedContrast(_ level: Level, target: LockOffsets) -> LockContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            guard let reason = Lock.judge(level, offsets: next).reason else { continue }
            return LockContrast(move: move, reason: reason)
        }
        return nil
    }

    /// The moves applied one by one through the puzzle from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: LockOffsets, _ moves: [LockMove]) -> LockOffsets? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: LockOffsets = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Decomposition

    /// Whether constraint `c` fails in `judgement`: pin c unmet for c < P; seam place ((c − P) / S, (c − P) mod S)
    /// listed in `conflicts` otherwise (a pinned place is never listed, so it always holds).
    static func fails(_ level: Level, _ judgement: LockJudgement, constraint c: Int) -> Bool {
        let pinCount: Int = level.pins.count
        if c < pinCount { return !judgement.pins[c].holds }
        let place: Int = c - pinCount
        let conflict: LockReason = .conflict(seam: place / level.sectors, spoke: place % level.sectors)
        return judgement.conflicts.contains(conflict)
    }

    /// The lowest-numbered failing constraint of `offsets` among those of decision depth at most `depth`, or nil.
    static func firstFailing(_ level: Level, offsets: LockOffsets, depth: Int) -> Int? {
        let judgement: LockJudgement = Lock.judge(level, offsets: offsets)
        let depths: [Int] = Solver.decisionDepths(level)
        for c in 0..<depths.count where depths[c] <= depth && fails(level, judgement, constraint: c) { return c }
        return nil
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: LockSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: LockSolverResult) -> LockWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: LockSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: LockSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not work, not the certificate).
    struct Summary: Equatable {
        let kind: String
        let target: LockOffsets?
        let turns: [LockMove]
        let changed: Int
        let opening: Int
        let contrast: LockContrast?
    }

    /// The summary of `result`.
    static func summary(_ result: LockSolverResult) -> Summary {
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: nil, turns: [], changed: -1, opening: 0, contrast: nil)
        }
        return Summary(kind: kind(result), target: w.target, turns: w.turns, changed: w.changedWheels,
                       opening: w.openingSettings, contrast: w.contrast)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: LockOffsets?, budget: Int) -> LockSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Levels

    /// The R03-G06-01 fixtures with at most 4,096 settings, then the three counterexample levels.
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where settingCount(level) != nil { result.append(level) }
        result.append(try Counter.first())
        result.append(try Counter.second())
        result.append(try Counter.third())
        return result
    }

    /// The fixtures, the counterexample levels and the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + Small.smallLevels()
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
        let expected: [String] = [
            "gl-01-wrap", "r03-g06-fx-small", "gl-03-gear-with", "gl-04-gear-against", "gl-05-chain",
            "gl-06-fixed-middle", "gl-07-fixed-pair", "gl-08-long-chain", "gl-09-eleven", "gl-10-twelve",
            "r03-g06-cx-exclusion", "r03-g06-cx-handedness", "r03-g06-cx-gear",
        ]
        #expect(fixtureIDs == expected)
        let small: [Level] = try Small.smallLevels()
        #expect(small.count == 23)
        var seen: Set<String> = []
        var sectors: Set<Int> = []
        var wheelCounts: Set<Int> = []
        var geared: Int = 0
        var innerFixed: Int = 0
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        for level in small {
            #expect(Self.settingCount(level) != nil, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            sectors.insert(level.sectors)
            wheelCounts.insert(level.wheels.count)
            for index in 1..<level.wheels.count {
                if level.wheels[index].kind == .geared { geared += 1 }
                if level.wheels[index].kind == .fixed { innerFixed += 1 }
            }
            let opening: Int = Self.brute(level, start: level.startOffsets).opening.count
            if opening == 0 { unsolvable += 1 }
            if opening == 1 { unique += 1 }
            if opening >= 2 { several += 1 }
        }
        #expect(sectors == Set(3...12))
        #expect(wheelCounts == Set(2...4))
        #expect(geared >= 6)
        #expect(innerFixed >= 3)
        #expect(unsolvable == 3)
        #expect(unique >= 10)
        #expect(several >= 6)
    }

    // MARK: Decomposition and the board rule

    @Test func decompositionEqualsTheJudgement() throws {
        for level in try Self.allLevels() {
            let puzzle: Puzzle = Puzzle(level: level)
            let free: Int = level.freeWheels.count
            let last: Int = level.wheels.count - 1
            #expect(Solver.constraintCount(level) == level.pins.count + last * level.sectors, "\(level.id)")
            #expect(Solver.decisionDepths(level).count == Solver.constraintCount(level), "\(level.id)")
            for offsets in Self.boards(level) {
                let judgement: LockJudgement = Lock.judge(level, offsets: offsets)
                var pinsHold: Bool = true
                for state in judgement.pins where !state.holds { pinsHold = false }
                let open: Bool = pinsHold && judgement.conflicts.isEmpty
                #expect(puzzle.isSolved(offsets) == open, "\(level.id) \(offsets.wheels)")
                // Every constraint holds exactly when the lock opens; the lowest failing one is the full-depth
                // violation of the lock's prefix judgement.
                let lowest: Int? = Self.firstFailing(level, offsets: offsets, depth: free)
                #expect((lowest == nil) == open, "\(level.id) \(offsets.wheels)")
                let full: LockViolation? = Lock.firstViolation(level, offsets: offsets, throughWheel: last)
                #expect(full?.constraint == lowest, "\(level.id) \(offsets.wheels)")
                // At every prefix length L the prefix judgement names the lowest failing constraint of depth ≤ L.
                let vector: [Int] = Self.freeValues(level, offsets)
                for length in 0...free {
                    let prefix: (offsets: LockOffsets, throughWheel: Int) =
                        Lock.prefixOffsets(level, free: Array(vector[0..<length]))
                    let named: Int? = Lock.firstViolation(level, offsets: prefix.offsets,
                                                          throughWheel: prefix.throughWheel)?.constraint
                    let expected: Int? = Self.firstFailing(level, offsets: prefix.offsets, depth: length)
                    #expect(named == expected, "\(level.id) \(vector) L \(length)")
                }
            }
        }
    }

    @Test func boardRuleAcceptsReachableSettingsOnly() throws {
        for level in try Self.allLevels() {
            let puzzle: Puzzle = Puzzle(level: level)
            let s: Int = level.sectors
            let boards: [LockOffsets] = Self.boards(level)
            #expect(Set(boards).count == Self.settingCount(level), "\(level.id)")
            for offsets in boards { #expect(puzzle.isBoard(offsets), "\(level.id) \(offsets.wheels)") }
            #expect(puzzle.isBoard(level.startOffsets), "\(level.id)")
            let start: [Int] = level.startOffsets.wheels
            let firstFree: Int = level.freeWheels[0]
            var probes: [[Int]] = []
            var moved: [Int] = start
            moved[0] = 1                                         // the core moved
            probes.append(moved)
            var wide: [Int] = start
            wide[firstFree] = s                                  // an offset of S
            probes.append(wide)
            var negative: [Int] = start
            negative[firstFree] = -1                             // a negative offset
            probes.append(negative)
            probes.append(Array(start.dropLast()))               // one offset too few
            probes.append(start + [0])                           // one offset too many
            probes.append([])
            for index in 1..<level.wheels.count where level.wheels[index].kind != .free {
                var shifted: [Int] = start
                shifted[index] = (start[index] + 1) % s          // a fixed wheel moved or a geared wheel out of step
                probes.append(shifted)
            }
            for probe in probes {
                #expect(!puzzle.isBoard(LockOffsets(wheels: probe)), "\(level.id) \(probe)")
            }
        }
    }

    @Test func gearedFollowerOutOfStepIsNotABoard() throws {
        // gl-04-gear-against: wheel 3 follows wheel 1 with sign −1, so at (0, 3, 0, 3) it sits at (0 − 3) mod 6 = 3.
        let level: Level = try F.gearAgainst()
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.isBoard(LockOffsets(wheels: [0, 3, 0, 3])))
        #expect(!puzzle.isBoard(LockOffsets(wheels: [0, 3, 0, 0])))
        #expect(!puzzle.isBoard(LockOffsets(wheels: [0, 3, 0, 4])))
        // gl-06-fixed-middle: the non-core fixed wheel 2 stays at 0.
        let middle: Level = try F.fixedMiddle()
        var moved: [Int] = middle.startOffsets.wheels
        moved[2] = 5
        #expect(!Puzzle(level: middle).isBoard(LockOffsets(wheels: moved)))
        #expect(Puzzle(level: middle).isBoard(middle.startOffsets))
    }

    // MARK: Witness against the brute force

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try Self.allLevels() {
            let start: LockOffsets = level.startOffsets
            let brute: Brute = Self.brute(level, start: start)
            let result: LockSolverResult = try Solver.solve(level)
            #expect(Self.work(result) >= 1 && Self.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            // A valid level never starts open, so a solvable one is solved, never trivial.
            #expect(Self.kind(result) == "solved", "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(w.turnCount == brute.turns, "\(level.id)")
            #expect(w.turns.count == w.turnCount, "\(level.id)")
            #expect(w.changedWheels == brute.changed, "\(level.id)")
            #expect(w.openingSettings == brute.opening.count, "\(level.id)")
            #expect(w.isUnique == (brute.opening.count == 1), "\(level.id)")
            #expect(w.work == Self.work(result), "\(level.id)")
            #expect(w.turns == Self.expectedTurns(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == Self.expectedContrast(level, target: target), "\(level.id)")
            if let contrast = w.contrast {
                let next: LockOffsets? = Puzzle(level: level).apply(contrast.move, to: target)
                #expect(next != nil, "\(level.id)")
                if let next { #expect(Lock.judge(level, offsets: next).reason == contrast.reason, "\(level.id)") }
            }
            // Every turn is accepted one by one by the puzzle contract and the last setting is the target.
            #expect(Self.replay(level, from: start, w.turns) == target, "\(level.id)")
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try Self.allLevels() {
            let result: LockSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.domainSizes == Self.domainSizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == Self.brute(level, start: level.startOffsets).opening, "\(level.id)")
        }
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from any board of a small level: an opening board is trivial with 0 turns; otherwise the witness
        // is the brute force's from that board. The search does not depend on the start, so the opening count does
        // not either.
        for level in try Small.smallLevels() {
            for start in Self.boards(level) {
                let brute: Brute = Self.brute(level, start: start)
                let result: LockSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.wheels)"
                guard let target = brute.target else {
                    #expect(Self.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(Self.kind(result) == (brute.turns == 0 ? "trivial" : "solved"), "\(label)")
                let w: LockWitness? = Self.witness(result)
                #expect(w?.target == target, "\(label)")
                #expect(w?.turnCount == brute.turns, "\(label)")
                #expect(w?.changedWheels == brute.changed, "\(label)")
                #expect(w?.openingSettings == brute.opening.count, "\(label)")
                #expect(w?.turns == Self.expectedTurns(level, from: start, to: target), "\(label)")
                #expect(Self.replay(level, from: start, w?.turns ?? []) == target, "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try Self.allLevels() {
            let first: LockSolverResult = try Solver.solve(level)
            let second: LockSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes

    /// A hand-worked solved outcome from the level's start.
    struct Outcome {
        let id: String
        let target: [Int]
        let turns: [LockMove]
        let opening: Int
        let changed: Int
    }

    /// The outcomes of the small levels (see their comments in `LockSolverFixtures`).
    static func outcomes() -> [Outcome] {
        var result: [Outcome] = []
        result.append(Outcome(id: "gl-s01-three", target: [0, 2], turns: run(1, 1, 1), opening: 1, changed: 1))
        result.append(Outcome(id: "gl-s02-backward", target: [0, 0], turns: run(1, -1, 1), opening: 1, changed: 1))
        result.append(Outcome(id: "gl-s03-half", target: [0, 2], turns: run(1, 1, 2), opening: 1, changed: 1))
        result.append(Outcome(id: "gl-s04-value-tie", target: [0, 0, 1], turns: run(2, 1, 1), opening: 2,
                              changed: 1))
        result.append(Outcome(id: "gl-s05-changed-tie", target: [0, 2, 0], turns: run(1, 1, 2), opening: 3,
                              changed: 1))
        result.append(Outcome(id: "gl-s06-gear-with", target: [0, 3, 1], turns: run(1, -1, 1), opening: 1,
                              changed: 1))
        result.append(Outcome(id: "gl-s07-gear-against", target: [0, 4, 4], turns: run(1, 1, 2), opening: 1,
                              changed: 1))
        result.append(Outcome(id: "gl-s08-chain", target: [0, 2, 1, 0], turns: run(1, -1, 1), opening: 1,
                              changed: 1))
        result.append(Outcome(id: "gl-s09-fixed-pair", target: [0, 0, 3], turns: run(2, 1, 3), opening: 1,
                              changed: 1))
        result.append(Outcome(id: "gl-s10-late-free", target: [0, 0, 1, 1], turns: run(2, 1, 1), opening: 1,
                              changed: 1))
        result.append(Outcome(id: "gl-s13-three-free", target: [0, 1, 2, 0], turns: run(1, 1, 1) + run(2, -1, 1),
                              opening: 3, changed: 2))
        result.append(Outcome(id: "gl-s14-twelve", target: [0, 11], turns: run(1, 1, 6), opening: 1, changed: 1))
        result.append(Outcome(id: "gl-s15-nine", target: [0, 1, 4], turns: run(1, -1, 2) + run(2, -1, 3),
                              opening: 1, changed: 2))
        result.append(Outcome(id: "gl-s16-ten-gear", target: [0, 7, 7], turns: run(1, -1, 3), opening: 1,
                              changed: 1))
        result.append(Outcome(id: "gl-s17-eleven", target: [0, 9], turns: run(1, 1, 3), opening: 2, changed: 1))
        result.append(Outcome(id: "gl-s18-mixed", target: [0, 4, 4, 5], turns: run(1, -1, 2) + run(3, 1, 3),
                              opening: 1, changed: 2))
        result.append(Outcome(id: "gl-s19-many", target: [0, 1, 0, 1], turns: run(1, 1, 1) + run(3, 1, 1),
                              opening: 6, changed: 2))
        result.append(Outcome(id: "gl-s20-fixed-middle", target: [0, 2, 0, 3], turns: run(1, 1, 2) + run(3, 1, 2),
                              opening: 1, changed: 2))
        result.append(Outcome(id: "gl-s21-starts", target: [0, 2, 1], turns: run(1, -1, 3) + run(2, -1, 2),
                              opening: 3, changed: 2))
        result.append(Outcome(id: "gl-s23-seven-pair", target: [0, 6, 0], turns: run(1, -1, 1), opening: 12,
                              changed: 1))
        return result
    }

    @Test func namedLevelsHaveTheirOutcomes() throws {
        for outcome in Self.outcomes() {
            let level: Level = try Small.small(outcome.id)
            let result: LockSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved", "\(outcome.id)")
            let w: LockWitness? = Self.witness(result)
            #expect(w?.target == LockOffsets(wheels: outcome.target), "\(outcome.id)")
            #expect(w?.turns == outcome.turns, "\(outcome.id)")
            #expect(w?.turnCount == outcome.turns.count, "\(outcome.id)")
            #expect(w?.openingSettings == outcome.opening, "\(outcome.id)")
            #expect(w?.isUnique == (outcome.opening == 1), "\(outcome.id)")
            #expect(w?.changedWheels == outcome.changed, "\(outcome.id)")
        }
        for id in ["gl-s11-none", "gl-s12-none-two", "gl-s22-none-gear"] {
            #expect(Self.kind(try Solver.solve(try Small.small(id))) == "unsolvable", "\(id)")
        }
    }

    @Test func tiesGoToFewerChangedWheelsThenSmallerValues() throws {
        // gl-s05: from (0, 0, 0) the openings (1, 1) and (2, 0) both cost 2 turns; (1, 1) is the smaller vector but
        // changes 2 wheels, so the target is (0, 2, 0). (5, 3) costs 1 + 3 = 4.
        let changed: Level = try Small.small("gl-s05-changed-tie")
        let puzzle: Puzzle = Puzzle(level: changed)
        #expect(puzzle.isSolved(Self.board(changed, values: [1, 1])))
        #expect(puzzle.isSolved(Self.board(changed, values: [2, 0])))
        let w: LockWitness? = Self.witness(try Solver.solve(changed))
        #expect(w?.target == LockOffsets(wheels: [0, 2, 0]))
        #expect(w?.turnCount == 2)
        #expect(w?.changedWheels == 1)
        // gl-s04: (0, 1) and (1, 0) both cost 1 turn and change 1 wheel: the smaller vector (0, 1) wins.
        let values: Level = try Small.small("gl-s04-value-tie")
        #expect(Self.witness(try Solver.solve(values))?.target == LockOffsets(wheels: [0, 0, 1]))
        // gl-s21: from (5, 3) at S 8, (2, 1) and (2, 5) both cost 3 + 2 = 5 and change 2 wheels; (0, 6) costs 6.
        let starts: Level = try Small.small("gl-s21-starts")
        let sw: LockWitness? = Self.witness(try Solver.solve(starts))
        #expect(sw?.target == LockOffsets(wheels: [0, 2, 1]))
        #expect(sw?.turnCount == 5)
        #expect(Puzzle(level: starts).isSolved(Self.board(starts, values: [2, 5])))
    }

    @Test func halfTheRingTurnsForward() throws {
        // gl-s03: 0 → 2 at S 4 is 2 either way; gl-s14: 5 → 11 at S 12 is 6 either way. RingTurns.plan turns +1.
        let half: Level = try Small.small("gl-s03-half")
        #expect(Self.witness(try Solver.solve(half))?.turns == Self.run(1, 1, 2))
        let twelve: Level = try Small.small("gl-s14-twelve")
        #expect(Self.witness(try Solver.solve(twelve))?.turns == Self.run(1, 1, 6))
    }

    // MARK: Counterexamples

    @Test func gearedFollowersAreNotSearched() throws {
        // Counterexample 1. gl-04-gear-against: wheel 3 follows wheel 1 against it; the variables are wheels 1 and 2
        // only (36 settings, not 216). Leaving wheel 3 at its start misses the one opening (0, 3, 0, 3).
        let against: Level = try F.gearAgainst()
        #expect(against.freeWheels == [1, 2])
        let result: LockSolverResult = try Solver.solve(against)
        #expect(Self.certificate(result)?.domainSizes == [6, 6])
        let w: LockWitness? = Self.witness(result)
        #expect(w?.target == LockOffsets(wheels: [0, 3, 0, 3]))
        #expect(w?.turns == Self.run(1, 1, 3))
        #expect(w?.isUnique == true)
        #expect(!Puzzle(level: against).isSolved(LockOffsets(wheels: [0, 3, 0, 0])))
        #expect(Self.replay(against, from: against.startOffsets, w?.turns ?? []) == w?.target)
        // gl-05-chain: wheel 2 follows wheel 1 (−1) and wheel 3 follows wheel 2 (−1). Starts (0, 4, 2, 5); two turns
        // +1 of wheel 1 give (0, 6, 0, 0): wheel 2 at 2 − 2 = 0, wheel 3 at 5 + 2 = 7 ≡ 0.
        let chain: Level = try F.chain()
        let cw: LockWitness? = Self.witness(try Solver.solve(chain))
        #expect(cw?.target == LockOffsets(wheels: [0, 6, 0, 0]))
        #expect(cw?.turns == Self.run(1, 1, 2))
        #expect(cw?.openingSettings == 1)
        #expect(!Puzzle(level: chain).isSolved(LockOffsets(wheels: [0, 6, 2, 5])))
        #expect(Self.replay(chain, from: chain.startOffsets, cw?.turns ?? []) == cw?.target)
    }

    @Test func onlyOpeningOneTurnBackward() throws {
        // Counterexample 2. gl-s02-backward: S 8, free wheel 1 at 1, the only opening at 0: one turn −1. A
        // forward-only count would give (0 − 1) mod 8 = 7.
        let level: Level = try Small.small("gl-s02-backward")
        let w: LockWitness? = Self.witness(try Solver.solve(level))
        #expect(w?.target == LockOffsets(wheels: [0, 0]))
        #expect(w?.turns == [LockMove(wheel: 1, direction: -1)])
        #expect(w?.turnCount == 1)
        let forwardOnly: Int = ((0 - 1) % 8 + 8) % 8
        #expect(forwardOnly == 7)
        #expect(w?.turnCount != forwardOnly)
        // gl-01-wrap: S 3, start 1, open only at 0: one turn −1 as well.
        let wrap: Level = try F.wrap()
        #expect(Self.witness(try Solver.solve(wrap))?.turns == [LockMove(wheel: 1, direction: -1)])
    }

    @Test func longChainFollowsWheelOne() throws {
        // Counterexample 3. gl-08-long-chain: free wheel 1 drives 2 … 5 in one chain; every constraint has depth 1
        // (wheel 1 is the only free wheel and every seam s has s + 1 ≥ 1). Start (0, 9, 0, 7, 2, 6); 9 → 4 at S 10 is
        // 5 either way, so 5 turns +1 reach (0, 4, 5, 2, 7, 1). Reading the followers at their start would see
        // (0, 4, 0, 7, 2, 6), which does not open.
        let level: Level = try F.longChain()
        #expect(Solver.constraintCount(level) == 8 + 5 * 10)
        #expect(Solver.decisionDepths(level) == Array(repeating: 1, count: 58))
        let result: LockSolverResult = try Solver.solve(level)
        let w: LockWitness? = Self.witness(result)
        #expect(w?.target == LockOffsets(wheels: [0, 4, 5, 2, 7, 1]))
        #expect(w?.turns == Self.run(1, 1, 5))
        #expect(w?.isUnique == true)
        #expect(Self.certificate(result)?.domainSizes == [10])
        #expect(!Puzzle(level: level).isSolved(LockOffsets(wheels: [0, 4, 0, 7, 2, 6])))
        #expect(Self.replay(level, from: level.startOffsets, w?.turns ?? []) == w?.target)
        let plain: LockSolverResult = try Solver.solve(level, start: nil, budget: 100, checkAtFullDepth: true)
        #expect(Self.summary(plain) == Self.summary(result))
    }

    // MARK: Early deciding

    @Test func earlyDecidingEqualsPlainEnumeration() throws {
        for level in try Self.allLevels() {
            let early: LockSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                           checkAtFullDepth: false)
            let plain: LockSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                           checkAtFullDepth: true)
            #expect(Self.summary(early) == Self.summary(plain), "\(level.id)")
            #expect(Self.kind(early) == Self.kind(plain), "\(level.id)")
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
            #expect(Self.certificate(plain)?.domainSizes == Self.certificate(early)?.domainSizes, "\(level.id)")
        }
    }

    @Test func decisionDepthsHandWorked() throws {
        // Constraint numbers: pins 0 … P − 1, then seam place (s, p) at P + s · S + p. The depth of a constraint on
        // seam s is |{free wheels w : w ≤ s + 1}|; a pinned seam place keeps its seam's depth. The count is
        // P + (W − 1) · S.
        // r03-g06-fx-small: S 4, free {1, 2}, P 2 (seams 0, 1). Count 2 + 2 · 4 = 10. Seam 0: |{1}| = 1; seam 1:
        //   |{1, 2}| = 2. Depths: pins 1, 2; seam 0 places 1 × 4; seam 1 places 2 × 4.
        // gl-06-fixed-middle: S 8, free {1, 3} (wheels 0, 2 fixed, 4 geared), P 6 (seams 0, 1, 1, 2, 2, 3). Count
        //   6 + 4 · 8 = 38. Seams 0, 1: |{1}| = 1; seams 2, 3: |{1, 3}| = 2. Depths: pins 1, 1, 1, 2, 2, 2; 8 × 1,
        //   8 × 1, 8 × 2, 8 × 2.
        // gl-07-fixed-pair: S 9, free {2, 4} (wheels 0, 1 fixed, 3 geared), P 7 (seams 0, 0, 1, 2, 2, 3, 3). Count
        //   7 + 4 · 9 = 43. Seam 0: |{}| = 0; seams 1, 2: |{2}| = 1; seam 3: |{2, 4}| = 2. Depths: pins 0, 0, 1, 1,
        //   1, 2, 2; 9 × 0, 9 × 1, 9 × 1, 9 × 2.
        // gl-s10-late-free: S 4, free {2} (wheels 0, 1 fixed, 3 geared), P 4 (seams 0, 1, 2, 2). Count 4 + 3 · 4
        //   = 16. Seam 0: 0; seams 1, 2: 1. Depths: pins 0, 1, 1, 1; 4 × 0, 4 × 1, 4 × 1.
        let levels: [Level] = [try F.fxSmall(), try F.fixedMiddle(), try F.fixedPair(),
                               try Small.small("gl-s10-late-free")]
        var expected: [[Int]] = []
        expected.append([1, 2] + Array(repeating: 1, count: 4) + Array(repeating: 2, count: 4))
        expected.append([1, 1, 1, 2, 2, 2] + Array(repeating: 1, count: 16) + Array(repeating: 2, count: 16))
        expected.append([0, 0, 1, 1, 1, 2, 2] + Array(repeating: 0, count: 9) + Array(repeating: 1, count: 18)
                        + Array(repeating: 2, count: 9))
        expected.append([0, 1, 1, 1] + Array(repeating: 0, count: 4) + Array(repeating: 1, count: 8))
        let counts: [Int] = [10, 38, 43, 16]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Solver.constraintCount(level) == counts[index], "\(level.id)")
            #expect(Solver.decisionDepths(level) == expected[index], "\(level.id)")
            #expect(expected[index].count == counts[index], "\(level.id)")
        }
    }

    @Test func fixedSeamsAreDecidedAtTheRoot() throws {
        // gl-s09-fixed-pair: wheels 0 and 1 fixed, free wheel 2. Seam 0 is decided at depth 0 and holds (the level
        // checks it), so the root is not a dead end: the search visits the root and the 6 values of wheel 2.
        let level: Level = try Small.small("gl-s09-fixed-pair")
        let depths: [Int] = Solver.decisionDepths(level)
        #expect(depths[0] == 0)
        #expect(depths[level.pins.count] == 0)
        let result: LockSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        #expect(Self.work(result) == 1 + 6)
    }

    // MARK: Budget, impossibility and trivial starts

    @Test func budgetIsHonoured() throws {
        // gl-s05: the root, the 6 values of wheel 1 (0, 3 and 4 fail seam 0 at depth 1), then 6 values of wheel 2
        // under each of 1, 2 and 5: work 1 + 6 + 3 · 6 = 25.
        let level: Level = try Small.small("gl-s05-changed-tie")
        let ample: LockSolverResult = try Solver.solve(level, budget: 10_000)
        #expect(ample == (try Solver.solve(level)))
        #expect(Self.kind(ample) == "solved")
        let needed: Int = Self.work(ample)
        #expect(needed == 25)
        for budget in 1..<needed {
            #expect(try Solver.solve(level, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(level, budget: needed) == ample)
        #expect(try Solver.solve(level, budget: Solver.maxBudget) == ample)
        // An unsolvable level is never reported as such on partial work.
        let twelve: Level = try F.twelve()
        #expect(try Solver.solve(twelve, budget: 12) == .undecided(work: 12))
        #expect(Self.kind(try Solver.solve(twelve, budget: 13)) == "unsolvable")
    }

    @Test func impossibleLevelsAreUnsolvableWithACertificate() throws {
        // gl-10-twelve: S 12, free wheels 1 and 2; the six pins of seam 0 (depth 1) refute every value of wheel 1, so
        // the search visits the root and 12 nodes: work 13, 12 dead ends, no solution.
        let twelve: Level = try F.twelve()
        #expect(twelve.certifiedImpossible)
        let result: LockSolverResult = try Solver.solve(twelve)
        #expect(Self.kind(result) == "unsolvable")
        #expect(Self.work(result) == 13)
        let certificate: ProductRefutation? = Self.certificate(result)
        #expect(certificate != nil)
        #expect(certificate?.domainSizes == [12, 12])
        #expect(certificate?.entries.count == 12)
        #expect(certificate?.solutions.isEmpty == true)
        // r03-g06-cx-handedness: pins (0, 0, δ 1) and (0, 1, δ 2), both depth 1. Wheel 1's offsets 0, 1, 2 fail pin 0
        // and offset 3 fails pin 1: four dead ends tile all 16 settings; work 1 + 4 = 5.
        let handedness: Level = try Counter.second()
        #expect(handedness.id == "r03-g06-cx-handedness")
        let entries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 0),
            .deadEnd(prefix: [1], constraint: 0),
            .deadEnd(prefix: [2], constraint: 0),
            .deadEnd(prefix: [3], constraint: 1),
        ]
        let expected: ProductRefutation = ProductRefutation(domainSizes: [4, 4], entries: entries)
        #expect(try Solver.solve(handedness) == .unsolvable(work: 5, certificate: expected))
        let plain: LockSolverResult = try Solver.solve(handedness, start: nil, budget: 100, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 1 + 4 + 16)
    }

    @Test func openingStartIsTrivial() throws {
        // r03-g06-fx-small from its only opening (0, 1, 2): trivial, 0 turns, unique.
        let small: Level = try F.fxSmall()
        let opening: LockOffsets = LockOffsets(wheels: [0, 1, 2])
        #expect(Puzzle(level: small).isSolved(opening))
        let result: LockSolverResult = try Solver.solve(small, start: opening)
        #expect(Self.kind(result) == "trivial")
        let w: LockWitness? = Self.witness(result)
        #expect(w?.target == opening)
        #expect(w?.turns.isEmpty == true)
        #expect(w?.turnCount == 0)
        #expect(w?.changedWheels == 0)
        #expect(w?.openingSettings == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[1, 2]])
        // gl-s17-eleven from (0, 2), one of its 2 openings: trivial, not unique.
        let eleven: Level = try Small.small("gl-s17-eleven")
        let other: LockOffsets = LockOffsets(wheels: [0, 2])
        let fromOther: LockSolverResult = try Solver.solve(eleven, start: other)
        #expect(Self.kind(fromOther) == "trivial")
        #expect(Self.witness(fromOther)?.target == other)
        #expect(Self.witness(fromOther)?.turnCount == 0)
        #expect(Self.witness(fromOther)?.openingSettings == 2)
        #expect(Self.witness(fromOther)?.isUnique == false)
    }

    // MARK: Refusals

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        let against: Level = try F.gearAgainst()
        let levels: [Level] = [small, small, small, small, small, small, small, small, against, small]
        let starts: [LockOffsets?] = [
            nil, nil, nil,
            LockOffsets(wheels: [0, 1]),                         // two offsets for three wheels
            LockOffsets(wheels: [0, 1, 2, 0]),                   // four offsets for three wheels
            LockOffsets(wheels: [1, 0, 0]),                      // the core moved
            LockOffsets(wheels: [0, 4, 0]),                      // an offset of S
            LockOffsets(wheels: [0, -1, 0]),                     // a negative offset
            LockOffsets(wheels: [0, 1, 0, 0]),                   // geared wheel 3 out of step (it belongs at 5)
            LockOffsets(wheels: []),                             // no offsets
        ]
        let budgets: [Int] = [0, -1, Solver.maxBudget + 1, 100, 100, 100, 100, 100, 100, 100]
        let errors: [LockSolverError] = [
            .budget(0), .budget(-1), .budget(100_000_001), .start("board"), .start("board"), .start("board"),
            .start("board"), .start("board"), .start("board"), .start("board"),
        ]
        for index in 0..<errors.count {
            let error: LockSolverError? = Self.refusal(levels[index], start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g06.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: LockOffsets(wheels: [0, 1]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: LockOffsets(wheels: [1, 0, 0]), budget: Solver.maxBudget + 1)
            == .budget(100_000_001))
        // The extreme budgets and valid starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: LockOffsets(wheels: [0, 3, 1]), budget: 1) == nil)
        #expect(Self.refusal(against, start: LockOffsets(wheels: [0, 1, 0, 5]), budget: 100) == nil)
    }
}
