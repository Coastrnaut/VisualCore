// StandingWaveGardenSolverTests — feature R03-G10-02 T-R03G1002-005 (agent C) (FR-R03G1002-001 … 004, 006 … 008,
// 011; SC-R03G1002-001 … 003, 008; clarifications 1 … 9, clarify session; spec §Counterexamples 1 … 3, acceptance
// scenarios 1 … 3, §Edge Cases; contracts/standing-wave-garden-solver.md). The solver against one in-test brute force
// (`GardenSolverFixtures.brute`) over every domain index vector of `StandingWaveGardenField.variables` (odometer order,
// the last variable fastest), each vector turned into a setting by `StandingWaveGardenField.setting(_:values:)` and
// judged with `physicalJudge == .solved` only, costed by `StandingWaveGardenField.dialSteps` from the start (checked
// against Σ of the ring distance of a mode and the line distance of a wall on the domain indices, on every setting),
// ties by the changed variables, then by the first vector met (the lexicographically least). Every R03-G10-01 fixture
// with at most 4,096 settings, the start of counterexample 2 and the 22 small levels of `GardenSolverFixtures` give the
// same result kind, target, move count, changed variables and solution count; the moves follow clarification 4
// (variables order; a mode by `RingTurns.plan`, +1 on a tie; a wall all +1 or all −1 along its line) and are accepted
// one by one by `StandingWaveGardenPuzzle.apply` from the start, ending at the target. `isBoard` accepts every start
// and every brute-forced setting and refuses a wrong count of walls or modes, a moved fixed dial and a wall position
// or mode outside its list; the pruning search equals plain enumeration (the internal `checkAtFullDepth` variant, whose
// work is 1 + Π₁ + Π₂ + …); budgets 1 … 16 below the need give `undecided(work: budget)`; a solved start gives
// `trivial` with 0 moves; a level failing at the root is `unsolvable` after 1 node; refusals carry "r3-g10.solver",
// the budget checked first; `contradictsFlag` is true exactly for a witness on a `certifiedImpossible` level.
//
// The table of SC-R03G1002-001 and the three counterexamples are asserted exactly as the spec writes them. The small
// levels (budget 20; 1 … 3 walls, fixed and adjustable walls and modes, 0 … 2 thorns; 2 … 288 settings each) were
// chosen on 2026-12-24 from a seeded pool (seed 20261224) by an independent exact model of the R03-G10-01 rules (the
// pinned sine table, the bed and wall places, the swept rise, the prefix rule of `firstViolation` and the shared
// search's node count), checked first against every value of the SC-R03G1002-001 table and the three counterexamples
// (targets, moves, counts; fx-small's work 58 of 964 plain nodes, swg-four's work 61). Classes: a root dead end,
// unsolvable after pruning, a solved start (two and 96 solutions), a mode half-way round an even ring (+1 ×2), a mode
// turning backward across the wrap, a target wall at an end of its list, a changed-variable tie, a vector tie, several
// and unique solutions, a seed resting on a wall at the target and every setting solving (no contrast). The model's
// notes (start judgement, solution count, target, moves, changed variables, pruned and plain work) are written per
// level and the counts pinned in ``GardenSolverFixtures/notes``; every other expectation is derived from the brute
// force. The replay tests (StandingWaveGardenReplayTests) reuse ``GardenSolverFixtures``. Explicit types, plain loops,
// fixed values; no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

/// The shared solver-test fixtures: the brute force, the move builders, the setting enumeration and the small levels
/// (budget 20) with the independent model's notes. Internal so that the replay tests reuse them.
enum GardenSolverFixtures {
    typealias Level = StandingWaveGardenLevel
    typealias E = StandingWaveGardenError
    typealias F = GardenFixtures
    typealias LT = StandingWaveGardenLevelTests
    typealias Field = StandingWaveGardenField
    typealias Puzzle = StandingWaveGardenPuzzle
    typealias Move = StandingWaveGardenPuzzle.Move

    /// The most settings a brute-forced level may have: 4,096.
    static let settingLimit: Int = 4_096

    // MARK: Moves, dials and settings

    /// The puzzle move of bed `bed`'s mode dial by `direction` (+1 or −1).
    static func mode(_ bed: Int, _ direction: Int) -> Move {
        Move(dial: .mode(bed: bed), direction: direction)
    }

    /// The puzzle move of wall `index`'s position dial by `direction` (+1 or −1).
    static func wall(_ index: Int, _ direction: Int) -> Move {
        Move(dial: .wall(index: index), direction: direction)
    }

    /// The setting of wall positions `walls` and bed modes `modes`.
    static func board(_ walls: [Int], _ modes: [Int]) -> GardenSetting {
        GardenSetting(walls: walls, modes: modes)
    }

    /// Whether `dial` wraps (a mode, on the ring of its allowed list); a wall stops at its ends.
    static func wraps(_ dial: GardenDial) -> Bool {
        switch dial {
        case .mode: return true
        case .wall: return false
        }
    }

    /// The domain size of each variable, in `variables` order (the certificate's domain sizes).
    static func domainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in Field.variables(level) { result.append(Field.domain(level, dial).count) }
        return result
    }

    /// The number of domain index vectors, or nil above ``settingLimit``.
    static func settingCount(_ level: Level) -> Int? {
        var total: Int = 1
        for size in domainSizes(level) {
            total *= size
            if total > settingLimit { return nil }
        }
        return total
    }

    /// The domain index vector number `index` in odometer order (the last variable fastest).
    static func values(_ level: Level, index: Int) -> [Int] {
        let sizes: [Int] = domainSizes(level)
        var result: [Int] = Array(repeating: 0, count: sizes.count)
        var rest: Int = index
        var position: Int = sizes.count - 1
        while position >= 0 {
            result[position] = rest % sizes[position]
            rest /= sizes[position]
            position -= 1
        }
        return result
    }

    /// The setting of a full domain index vector (`StandingWaveGardenField.setting`; fixed dials at their start).
    static func setting(_ level: Level, values: [Int]) -> GardenSetting {
        guard let result = Field.setting(level, values: values) else {
            preconditionFailure("\(level.id): \(values) is not a full domain index vector")
        }
        return result
    }

    /// Every setting of `level` in odometer order.
    static func settings(_ level: Level) -> [GardenSetting] {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var result: [GardenSetting] = []
        for index in 0..<total { result.append(setting(level, values: values(level, index: index))) }
        return result
    }

    /// The value of `dial` in `board`.
    static func value(_ dial: GardenDial, in board: GardenSetting) -> Int {
        switch dial {
        case let .mode(bed): return board.modes[bed]
        case let .wall(index): return board.walls[index]
        }
    }

    /// The domain index of each variable's value in `board` (a board of the level).
    static func indices(_ level: Level, _ board: GardenSetting) -> [Int] {
        var result: [Int] = []
        for dial in Field.variables(level) {
            let options: [Int] = Field.domain(level, dial)
            guard let position = options.firstIndex(of: value(dial, in: board)) else {
                preconditionFailure("\(level.id): \(board.line) is not a board")
            }
            result.append(position)
        }
        return result
    }

    /// The step count and changed variables from start indices `from` to the vector `to`: per variable
    /// `RingTurns.distance` for a mode and |to − from| for a wall (equal to `dialSteps`, checked by
    /// ``brute(_:start:)``).
    static func cost(_ level: Level, from: [Int], to: [Int]) -> (steps: Int, changed: Int) {
        let variables: [GardenDial] = Field.variables(level)
        let sizes: [Int] = domainSizes(level)
        var steps: Int = 0
        var changed: Int = 0
        for index in 0..<variables.count {
            if wraps(variables[index]) {
                steps += RingTurns.distance(from: from[index], to: to[index], count: sizes[index])
            } else {
                steps += abs(to[index] - from[index])
            }
            if from[index] != to[index] { changed += 1 }
        }
        return (steps, changed)
    }

    // MARK: Brute force

    /// What the brute force found from one start.
    struct Brute: Equatable {
        /// The number of solving settings.
        let count: Int
        /// The cheapest solving setting, nil when none solves.
        let target: GardenSetting?
        /// Its domain index vector (empty when there is none).
        let vector: [Int]
        /// Its step count `dialSteps(level, from: start, to: target)` (0 when there is none).
        let cost: Int
        /// Its variables whose index differs from the start's (0 when there is none).
        let changed: Int
        /// Every solving domain index vector, in odometer order.
        let solutions: [[Int]]
    }

    /// Every setting of `level` (at most ``settingLimit``) judged with `physicalJudge == .solved` only; the best is the
    /// least (dialSteps from `start`, changed variables), the first met (the least vector) on a tie. Also checks on
    /// every setting that `dialSteps` equals the summed ring and line distances on the domain indices, both ways.
    static func brute(_ level: Level, start: GardenSetting) -> Brute {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        let origin: [Int] = indices(level, start)
        var target: GardenSetting? = nil
        var vector: [Int] = []
        var bestCost: Int = 0
        var bestChanged: Int = 0
        var solutions: [[Int]] = []
        for index in 0..<total {
            let candidate: [Int] = values(level, index: index)
            let board: GardenSetting = setting(level, values: candidate)
            let summed: (steps: Int, changed: Int) = cost(level, from: origin, to: candidate)
            let steps: Int? = Field.dialSteps(level, from: start, to: board)
            #expect(steps == summed.steps, "\(level.id) \(candidate)")
            #expect(Field.dialSteps(level, from: board, to: start) == summed.steps, "\(level.id) \(candidate)")
            guard Field.physicalJudge(level, board) == .solved else { continue }
            solutions.append(candidate)
            let c: Int = steps ?? summed.steps
            let better: Bool = c < bestCost || (c == bestCost && summed.changed < bestChanged)
            if target == nil || better {
                target = board
                vector = candidate
                bestCost = c
                bestChanged = summed.changed
            }
        }
        return Brute(count: solutions.count, target: target, vector: vector, cost: bestCost, changed: bestChanged,
                     solutions: solutions)
    }

    /// The moves of clarification 4 from `start` to `target`: variable by variable in `variables` order; a mode by
    /// `RingTurns.plan` on the domain indices, its delta repeated its count (+1 on a tie); a wall +1 repeated when the
    /// target index is larger, −1 repeated when smaller.
    static func expectedMoves(_ level: Level, from start: GardenSetting, to target: GardenSetting) -> [Move] {
        let variables: [GardenDial] = Field.variables(level)
        let sizes: [Int] = domainSizes(level)
        let from: [Int] = indices(level, start)
        let to: [Int] = indices(level, target)
        var result: [Move] = []
        for index in 0..<variables.count {
            var delta: Int = 1
            var count: Int = 0
            if wraps(variables[index]) {
                let plan: (delta: Int, count: Int) = RingTurns.plan(from: from[index], to: to[index],
                                                                    count: sizes[index])
                delta = plan.delta
                count = plan.count
            } else {
                delta = to[index] >= from[index] ? 1 : -1
                count = abs(to[index] - from[index])
            }
            for _ in 0..<count { result.append(Move(dial: variables[index], direction: delta)) }
        }
        return result
    }

    /// The first puzzle move from `target` (`moves(in:)` order) that the puzzle accepts and whose setting does not
    /// solve physically, with that judgement; nil when every accepted move still solves.
    static func expectedContrast(_ level: Level, target: GardenSetting) -> GardenContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: GardenJudgement = Field.physicalJudge(level, next)
            if judgement != .solved { return GardenContrast(move: move, reason: judgement) }
        }
        return nil
    }

    /// The moves applied one by one through `StandingWaveGardenPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: GardenSetting, _ moves: [Move]) -> GardenSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: GardenSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Levels

    /// Counterexample 2: r03-g10-fx-small's walls, beds and seeds started at both ends of the wall lists (walls 6 and
    /// 18, modes 1, 1, 1), budget 12. 675 settings; the same unique solution, 6 moves away.
    static func wallEnds() throws(E) -> Level {
        let walls: [Level.Wall] = [F.wall(6, [6, 7, 8, 9, 10]), F.wall(18, [14, 15, 16, 17, 18])]
        return try Level(id: "r03-g10-cx-wall-ends", width: 24, walls: walls, beds: F.smallBeds, seeds: F.smallSeeds,
                         budget: 12)
    }

    /// The board counterexample 2 starts from: walls 6 and 18, modes 1, 1, 1.
    static let wallEndsBoard: GardenSetting = GardenSetting(walls: [6, 18], modes: [1, 1, 1])

    /// A level failing at the root (edge case; tasks.md T-005, built with `StandingWaveGardenLevelTests.base`):
    /// r03-g10-fx-small with both walls fixed (8 and 16) and bed 1's mode fixed at 1, so seed 1 (cell 11, socket
    /// 20 … 24) is judged before any variable, at height 30. Variables bed0.mode and bed2.mode (3 × 3); plain
    /// enumeration visits 13 nodes.
    static func rootFailure() throws(E) -> Level {
        try LT.base(id: "swg-root-fail", walls: [F.wall(8, [8]), F.wall(16, [16])],
                    beds: [F.bed(1, [1, 2, 3], 3), F.bed(1, [1], 2), F.bed(1, [1, 2, 3], 4)])
    }

    /// The R03-G10-01 fixtures with at most 4,096 settings (every fixture but swg-four) and counterexample 2's level.
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where settingCount(level) != nil { result.append(level) }
        result.append(try wallEnds())
        return result
    }

    /// The fixtures, counterexample 2's level, the root failure and the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + [try rootFailure()] + smallLevels()
    }

    /// One pinned note of the independent model (file header): result kind, solution count, move count, pruned work
    /// and plain-enumeration work.
    struct SmallNote {
        let id: String
        let kind: String
        let solutions: Int
        let moves: Int
        let work: Int
        let plain: Int
    }

    /// The model's notes on the small levels, in ``ids`` order.
    static let notes: [SmallNote] = [
        SmallNote(id: "swg-s01-root-dead", kind: "unsolvable", solutions: 0, moves: 0, work: 1, plain: 5),
        SmallNote(id: "swg-s02-root-dead", kind: "unsolvable", solutions: 0, moves: 0, work: 1, plain: 16),
        SmallNote(id: "swg-s03-none", kind: "unsolvable", solutions: 0, moves: 0, work: 3, plain: 3),
        SmallNote(id: "swg-s04-none", kind: "unsolvable", solutions: 0, moves: 0, work: 10, plain: 10),
        SmallNote(id: "swg-s05-trivial", kind: "trivial", solutions: 2, moves: 0, work: 7, plain: 7),
        SmallNote(id: "swg-s06-trivial", kind: "trivial", solutions: 96, moves: 0, work: 425, plain: 425),
        SmallNote(id: "swg-s07-mode-half", kind: "solved", solutions: 12, moves: 3, work: 46, plain: 130),
        SmallNote(id: "swg-s08-mode-half", kind: "solved", solutions: 8, moves: 3, work: 77, plain: 165),
        SmallNote(id: "swg-s09-back-wrap", kind: "solved", solutions: 2, moves: 1, work: 6, plain: 10),
        SmallNote(id: "swg-s10-back-wrap", kind: "solved", solutions: 2, moves: 1, work: 7, plain: 13),
        SmallNote(id: "swg-s11-wall-end", kind: "solved", solutions: 6, moves: 2, work: 19, plain: 75),
        SmallNote(id: "swg-s12-wall-end", kind: "solved", solutions: 12, moves: 1, work: 25, plain: 67),
        SmallNote(id: "swg-s13-changed-tie", kind: "solved", solutions: 12, moves: 3, work: 59, plain: 227),
        SmallNote(id: "swg-s14-changed-tie", kind: "solved", solutions: 4, moves: 2, work: 23, plain: 35),
        SmallNote(id: "swg-s15-vector-tie", kind: "solved", solutions: 64, moves: 1, work: 149, plain: 149),
        SmallNote(id: "swg-s16-vector-tie", kind: "solved", solutions: 6, moves: 1, work: 13, plain: 13),
        SmallNote(id: "swg-s17-several", kind: "solved", solutions: 9, moves: 2, work: 42, plain: 69),
        SmallNote(id: "swg-s18-several", kind: "solved", solutions: 4, moves: 1, work: 65, plain: 65),
        SmallNote(id: "swg-s19-unique", kind: "solved", solutions: 1, moves: 1, work: 3, plain: 3),
        SmallNote(id: "swg-s20-unique", kind: "solved", solutions: 1, moves: 3, work: 14, plain: 34),
        SmallNote(id: "swg-s21-seed-on-wall", kind: "solved", solutions: 2, moves: 1, work: 7, plain: 7),
        SmallNote(id: "swg-s22-no-contrast", kind: "trivial", solutions: 3, moves: 0, work: 4, plain: 4),
    ]

    /// The ids of the small levels, in test order; the suffix names the class (file header).
    static let ids: [String] = [
        "swg-s01-root-dead", "swg-s02-root-dead", "swg-s03-none", "swg-s04-none", "swg-s05-trivial",
        "swg-s06-trivial", "swg-s07-mode-half", "swg-s08-mode-half", "swg-s09-back-wrap", "swg-s10-back-wrap",
        "swg-s11-wall-end", "swg-s12-wall-end", "swg-s13-changed-tie", "swg-s14-changed-tie", "swg-s15-vector-tie",
        "swg-s16-vector-tie", "swg-s17-several", "swg-s18-several", "swg-s19-unique", "swg-s20-unique",
        "swg-s21-seed-on-wall", "swg-s22-no-contrast",
    ]

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// A level with budget 20 through the level initializer.
    static func make(_ id: String, width: Int, walls: [Level.Wall], beds: [Level.Bed], seeds: [Level.Seed],
                     thorns: [Level.Thorn]) throws(E) -> Level {
        try Level(id: id, width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns, budget: 20)
    }

    /// The small level `id` (see the file header); every note is from the independent model.
    static func small(_ id: String) throws(E) -> Level {
        switch id {
        case "swg-s01-root-dead":
            // 4 settings; start seedOutsideSocket(1, 10); unsolvable, 0 solving; work 1, plain 5.
            return try make(id, width: 16,
                            walls: [F.wall(14, [14])],
                            beds: [F.bed(3, [3], 1), F.bed(4, [1, 2, 4, 6], 3)],
                            seeds: [F.seed(11, 6, 26), F.seed(13, -33, -29)],
                            thorns: [F.thorn(1, -24, -22), F.thorn(1, 39, 47)])
        case "swg-s02-root-dead":
            // 12 settings; start seedOutsideSocket(0, −10); unsolvable, 0 solving; work 1, plain 16.
            return try make(id, width: 10,
                            walls: [F.wall(5, [5]), F.wall(7, [7])],
                            beds: [F.bed(2, [1, 2, 4], 1), F.bed(3, [3], 2), F.bed(4, [1, 3, 4, 5], 2)],
                            seeds: [F.seed(3, 37, 41), F.seed(7, 29, 49), F.seed(9, 26, 38)],
                            thorns: [F.thorn(2, 25, 27), F.thorn(2, 1, 3)])
        case "swg-s03-none":
            // 2 settings; start seedOutsideSocket(0, 40); unsolvable, 0 solving; work 3, plain 3.
            return try make(id, width: 12,
                            walls: [F.wall(10, [10])],
                            beds: [F.bed(6, [5, 6], 4), F.bed(2, [2], 2)],
                            seeds: [F.seed(7, -58, -54)],
                            thorns: [F.thorn(0, 32, 38)])
        case "swg-s04-none":
            // 6 settings; start seedOutsideSocket(0, −26); unsolvable, 0 solving; work 10, plain 10.
            return try make(id, width: 10,
                            walls: [F.wall(7, [7, 8])],
                            beds: [F.bed(4, [2, 4, 6], 2), F.bed(4, [4], 1)],
                            seeds: [F.seed(3, -24, -16), F.seed(8, -30, -22), F.seed(9, -43, -43)],
                            thorns: [F.thorn(2, -31, -23)])
        case "swg-s05-trivial":
            // 4 settings; start solved; trivial, 2 solving; work 7, plain 7.
            return try make(id, width: 8,
                            walls: [F.wall(3, [3])],
                            beds: [F.bed(1, [1, 6], 1), F.bed(5, [3, 5], 3)],
                            seeds: [F.seed(5, -1, 3)],
                            thorns: [F.thorn(0, 16, 18), F.thorn(0, 16, 17)])
        case "swg-s06-trivial":
            // 288 settings; start solved; trivial, 96 solving; work 425, plain 425.
            return try make(id, width: 20,
                            walls: [F.wall(4, [4, 5, 6]), F.wall(9, [8, 9, 10, 11]), F.wall(18, [18])],
                            beds: [F.bed(3, [1, 2, 3, 4], 2), F.bed(4, [1, 4], 4), F.bed(3, [3, 5, 6], 2),
                                   F.bed(3, [3], 2)],
                            seeds: [F.seed(12, -4, 16)],
                            thorns: [F.thorn(0, -6, -6), F.thorn(0, 20, 26)])
        case "swg-s07-mode-half":
            // 96 settings; start seedOutsideSocket(0, −10); solved, 12 solving; target w=7,11 m=3,6,6; 3 move(s):
            // wall0.position +1, bed1.mode +1 ×2; 2 changed; work 46, plain 130.
            return try make(id, width: 20,
                            walls: [F.wall(6, [6, 7]), F.wall(11, [11])],
                            beds: [F.bed(3, [3, 5, 6], 1), F.bed(4, [3, 4, 5, 6], 1), F.bed(6, [1, 3, 5, 6], 4)],
                            seeds: [F.seed(10, 16, 28)],
                            thorns: [])
        case "swg-s08-mode-half":
            // 96 settings; start seedOutsideSocket(0, 33); solved, 8 solving; target w=3,12 m=1,3,4; 3 move(s):
            // bed1.mode +1 ×2, wall1.position +1; 2 changed; work 77, plain 165.
            return try make(id, width: 20,
                            walls: [F.wall(3, [3]), F.wall(11, [11, 12, 13])],
                            beds: [F.bed(1, [1, 2, 4, 5], 4), F.bed(1, [1, 2, 3, 4], 3), F.bed(4, [4, 5], 4)],
                            seeds: [F.seed(5, 34, 42)],
                            thorns: [F.thorn(0, -39, -32), F.thorn(0, -19, -14)])
        case "swg-s09-back-wrap":
            // 6 settings; start seedOutsideSocket(0, −30); solved, 2 solving; target w=10 m=6,3; 1 move(s): bed0.mode
            // −1; 1 changed; work 6, plain 10.
            return try make(id, width: 12,
                            walls: [F.wall(10, [10])],
                            beds: [F.bed(2, [2, 3, 6], 2), F.bed(3, [3, 6], 3)],
                            seeds: [F.seed(8, 16, 28)],
                            thorns: [])
        case "swg-s10-back-wrap":
            // 8 settings; start seedOutsideSocket(0, 24); solved, 2 solving; target w=22 m=6,1; 1 move(s): bed0.mode
            // −1; 1 changed; work 7, plain 13.
            return try make(id, width: 24,
                            walls: [F.wall(22, [22])],
                            beds: [F.bed(1, [1, 3, 4, 6], 3), F.bed(1, [1, 3], 1)],
                            seeds: [F.seed(18, 10, 14)],
                            thorns: [])
        case "swg-s11-wall-end":
            // 48 settings; start thornSnagged(1, −14, 0); solved, 6 solving; target w=7,10 m=4,5,1; 2 move(s):
            // bed0.mode +1, wall0.position +1; 2 changed; work 19, plain 75.
            return try make(id, width: 12,
                            walls: [F.wall(6, [4, 5, 6, 7]), F.wall(10, [10])],
                            beds: [F.bed(5, [4, 5], 1), F.bed(5, [2, 5], 3), F.bed(1, [1, 2, 6], 3)],
                            seeds: [F.seed(2, -23, -3)],
                            thorns: [F.thorn(0, 36, 39), F.thorn(0, -19, -11)])
        case "swg-s12-wall-end":
            // 36 settings; start seedOutsideSocket(0, 0); solved, 12 solving; target w=5,14 m=3,1,1; 1 move(s):
            // wall0.position −1; 1 changed; work 25, plain 67.
            return try make(id, width: 20,
                            walls: [F.wall(6, [5, 6, 7]), F.wall(14, [13, 14])],
                            beds: [F.bed(3, [3], 4), F.bed(1, [1, 4, 6], 3), F.bed(1, [1, 3], 2)],
                            seeds: [F.seed(2, -44, -36)],
                            thorns: [])
        case "swg-s13-changed-tie":
            // 144 settings; start seedOutsideSocket(0, −45); solved, 12 solving; target w=2,12 m=4,2,1; 3 move(s):
            // wall0.position −1 ×3; 1 changed; work 59, plain 227.
            return try make(id, width: 16,
                            walls: [F.wall(5, [2, 3, 4, 5]), F.wall(12, [12, 13])],
                            beds: [F.bed(4, [2, 4], 3), F.bed(2, [2, 4, 5], 3), F.bed(1, [1, 2, 5], 1)],
                            seeds: [F.seed(2, -4, 8), F.seed(8, -41, -29)],
                            thorns: [])
        case "swg-s14-changed-tie":
            // 24 settings; start seedOutsideSocket(0, 0); solved, 4 solving; target w=2 m=5,1; 2 move(s):
            // wall0.position −1 ×2; 1 changed; work 23, plain 35.
            return try make(id, width: 10,
                            walls: [F.wall(4, [2, 3, 4, 5])],
                            beds: [F.bed(5, [2, 5], 3), F.bed(1, [1, 2, 4], 4)],
                            seeds: [F.seed(4, 41, 53)],
                            thorns: [F.thorn(0, -5, -3), F.thorn(0, -12, -7)])
        case "swg-s15-vector-tie":
            // 96 settings; start seedOutsideSocket(0, −64); solved, 64 solving; target w=2,5,8 m=2,1,1,2; 1 move(s):
            // bed3.mode −1; 1 changed; work 149, plain 149.
            return try make(id, width: 10,
                            walls: [F.wall(2, [2]), F.wall(5, [5]), F.wall(8, [8])],
                            beds: [F.bed(2, [2, 4, 5, 6], 1), F.bed(1, [1, 3, 4, 5], 1), F.bed(1, [1, 4], 4),
                                   F.bed(3, [2, 3, 4], 4)],
                            seeds: [F.seed(9, -6, 6)],
                            thorns: [F.thorn(0, 6, 8), F.thorn(0, 26, 33)])
        case "swg-s16-vector-tie":
            // 9 settings; start seedOutsideSocket(0, 24); solved, 6 solving; target w=10 m=4,3; 1 move(s): bed1.mode
            // +1; 1 changed; work 13, plain 13.
            return try make(id, width: 24,
                            walls: [F.wall(10, [10])],
                            beds: [F.bed(4, [2, 4, 5], 4), F.bed(1, [1, 3, 4], 4)],
                            seeds: [F.seed(12, 46, 64)],
                            thorns: [])
        case "swg-s17-several":
            // 48 settings; start seedOutsideSocket(0, 44); solved, 9 solving; target w=18 m=6,6; 2 move(s):
            // wall0.position +1 ×2; 1 changed; work 42, plain 69.
            return try make(id, width: 24,
                            walls: [F.wall(16, [16, 17, 18, 19])],
                            beds: [F.bed(6, [2, 4, 5, 6], 2), F.bed(6, [3, 5, 6], 4)],
                            seeds: [F.seed(17, -32, -24)],
                            thorns: [])
        case "swg-s18-several":
            // 48 settings; start seedOutsideSocket(0, −56); solved, 4 solving; target w=5,14 m=4,5,2; 1 move(s):
            // bed1.mode +1; 1 changed; work 65, plain 65.
            return try make(id, width: 16,
                            walls: [F.wall(5, [3, 4, 5]), F.wall(14, [14])],
                            beds: [F.bed(4, [1, 3, 4, 6], 2), F.bed(3, [2, 3, 5, 6], 4), F.bed(2, [2], 3)],
                            seeds: [F.seed(10, 37, 45)],
                            thorns: [])
        case "swg-s19-unique":
            // 2 settings; start seedOutsideSocket(0, −48); solved, 1 solving; target w=4 m=3,3; 1 move(s): bed0.mode
            // +1; 1 changed; work 3, plain 3.
            return try make(id, width: 8,
                            walls: [F.wall(4, [4])],
                            beds: [F.bed(2, [2, 3], 3), F.bed(3, [3], 3)],
                            seeds: [F.seed(3, 26, 34)],
                            thorns: [F.thorn(0, -4, -3)])
        case "swg-s20-unique":
            // 24 settings; start seedOutsideSocket(0, 24); solved, 1 solving; target w=5 m=6,3; 3 move(s): bed0.mode
            // −1, wall0.position −1, bed1.mode +1; 3 changed; work 14, plain 34.
            return try make(id, width: 10,
                            walls: [F.wall(6, [5, 6])],
                            beds: [F.bed(1, [1, 2, 6], 3), F.bed(1, [1, 3, 4, 5], 3)],
                            seeds: [F.seed(1, -48, -28), F.seed(6, 45, 53)],
                            thorns: [])
        case "swg-s21-seed-on-wall":
            // 4 settings; start seedOutsideSocket(0, −48); solved, 2 solving; target w=3,6 m=1,6,6; 1 move(s):
            // wall0.position +1; 1 changed; work 7, plain 7.
            return try make(id, width: 8,
                            walls: [F.wall(2, [2, 3]), F.wall(6, [6])],
                            beds: [F.bed(1, [1, 5], 4), F.bed(6, [6], 3), F.bed(6, [6], 4)],
                            seeds: [F.seed(3, -1, 19)],
                            thorns: [])
        case "swg-s22-no-contrast":
            // 3 settings; start solved; trivial, 3 solving; work 4, plain 4.
            return try make(id, width: 8,
                            walls: [F.wall(4, [4])],
                            beds: [F.bed(2, [2, 4, 6], 1), F.bed(1, [1], 1)],
                            seeds: [F.seed(2, 0, 0)],
                            thorns: [])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct StandingWaveGardenSolverTests {
    typealias Level = StandingWaveGardenLevel
    typealias Solver = StandingWaveGardenSolver
    typealias Field = StandingWaveGardenField
    typealias Puzzle = StandingWaveGardenPuzzle
    typealias Move = StandingWaveGardenPuzzle.Move
    typealias F = GardenFixtures
    typealias LT = StandingWaveGardenLevelTests
    typealias X = GardenSolverFixtures

    /// The most settings a level may have for the every-board-as-start test: 64.
    static let startLimit: Int = 64

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: GardenSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: GardenSolverResult) -> GardenWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: GardenSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: GardenSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not the work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let target: GardenSetting?
        let moves: [Move]
        let changed: Int
        let solutions: Int
        let contrast: GardenContrast?
        let contradictsFlag: Bool
        let listed: [[Int]]?
        let sizes: [Int]?
    }

    /// The summary of `result`.
    static func summary(_ result: GardenSolverResult) -> Summary {
        let proof: ProductRefutation? = certificate(result)
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: nil, moves: [], changed: -1, solutions: 0, contrast: nil,
                           contradictsFlag: false, listed: proof?.solutions, sizes: proof?.domainSizes)
        }
        return Summary(kind: kind(result), target: w.target, moves: w.moves, changed: w.changedVariables,
                       solutions: w.solutionCount, contrast: w.contrast, contradictsFlag: w.contradictsFlag,
                       listed: proof?.solutions, sizes: proof?.domainSizes)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: GardenSetting?, budget: Int) -> GardenSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The nodes of plain enumeration: the root plus, per depth d, the product of the first d domain sizes.
    static func plainNodes(_ level: Level) -> Int {
        var nodes: Int = 1
        var layer: Int = 1
        for size in X.domainSizes(level) {
            layer *= size
            nodes += layer
        }
        return nodes
    }

    /// The count `RefutationChecker.verify` gives `certificate` with the field's public judgements (clarify session).
    static func checkedCount(_ level: Level, _ certificate: ProductRefutation) throws -> Int {
        let variables: Int = Field.variables(level).count
        return try RefutationChecker.verify(certificate, violates: { prefix, constraint in
            prefix.count <= variables && Field.violates(level, prefix: prefix, constraint: constraint)
        }, solves: { values in
            values.count == variables && Field.setting(level, values: values) != nil
                && Field.firstViolation(level, prefix: values) == nil
        })
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(GardenSolverError.budget(0).reasonCode == "r3-g10.solver")
        #expect(GardenSolverError.start("board").reasonCode == "r3-g10.solver")
    }

    @Test func levelCountsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try X.fixtureLevels() { fixtureIDs.append(level.id) }
        let expected: [String] = [
            "r03-g10-fx-small", "r03-g10-cx-one-mode", "r03-g10-cx-one-mode-tuned", "r03-g10-cx-thorn", "swg-still",
            "swg-trough", "swg-narrow", "swg-three", "swg-rest", "r03-g10-cx-wall-ends",
        ]
        #expect(fixtureIDs == expected)
        #expect(X.settingCount(try F.four()) == nil)
        let small: [Level] = try X.smallLevels()
        #expect(small.count == 22)
        #expect(small.count >= 20)
        #expect(X.notes.count == X.ids.count)
        var seen: Set<String> = []
        var wallCounts: Set<Int> = []
        var fixedWall: Int = 0
        var fixedMode: Int = 0
        var thorned: Int = 0
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var trivial: Int = 0
        for index in 0..<small.count {
            let level: Level = small[index]
            #expect(level.id == X.ids[index])
            #expect(X.notes[index].id == level.id)
            #expect(X.settingCount(level) != nil, "\(level.id)")
            #expect(level.settingCount == X.settingCount(level), "\(level.id)")
            #expect(level.settingCount <= X.settingLimit, "\(level.id)")
            #expect(level.budget == 20, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            wallCounts.insert(level.walls.count)
            var hasFixedWall: Bool = false
            for wall in level.walls where !wall.isAdjustable { hasFixedWall = true }
            if hasFixedWall { fixedWall += 1 }
            var hasFixedMode: Bool = false
            for bed in level.beds where !bed.isAdjustable { hasFixedMode = true }
            if hasFixedMode { fixedMode += 1 }
            if !level.thorns.isEmpty { thorned += 1 }
            let brute: X.Brute = X.brute(level, start: level.startSetting)
            if brute.count == 0 { unsolvable += 1 }
            if brute.count == 1 { unique += 1 }
            if brute.count >= 2 { several += 1 }
            if brute.target != nil && brute.cost == 0 { trivial += 1 }
        }
        #expect(wallCounts == [1, 2, 3])
        #expect(fixedWall >= 4)
        #expect(fixedMode >= 4)
        #expect(thorned >= 8)
        #expect(unsolvable == 4)
        #expect(unique == 2)
        #expect(several == 16)
        #expect(trivial == 3)
    }

    @Test func smallLevelsShowTheirClass() throws {
        // Each level's suffix names the property it was chosen for; every check here is derived from the brute force.
        for level in try X.smallLevels() {
            let start: GardenSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let sizes: [Int] = X.domainSizes(level)
            let variables: [GardenDial] = Field.variables(level)
            let from: [Int] = X.indices(level, start)
            let label: String = level.id
            if label.hasSuffix("root-dead") {
                #expect(Field.firstViolation(level, prefix: []) != nil, "\(label)")
                #expect(brute.count == 0, "\(label)")
            } else if label.hasSuffix("none") {
                #expect(Field.firstViolation(level, prefix: []) == nil, "\(label)")
                #expect(brute.count == 0, "\(label)")
            } else if label.hasSuffix("trivial") {
                #expect(Field.physicalJudge(level, start) == .solved, "\(label)")
                #expect(brute.target == start && brute.cost == 0, "\(label)")
            } else if label.hasSuffix("no-contrast") {
                #expect(brute.count == level.settingCount, "\(label)")
                #expect(brute.target == start, "\(label)")
                #expect(X.expectedContrast(level, target: start) == nil, "\(label)")
            } else if label.hasSuffix("mode-half") || label.hasSuffix("back-wrap") || label.hasSuffix("wall-end") {
                guard brute.target != nil else {
                    Issue.record("\(label): no solution")
                    continue
                }
                var found: Bool = false
                for index in 0..<variables.count {
                    let n: Int = sizes[index]
                    let a: Int = from[index]
                    let b: Int = brute.vector[index]
                    let isMode: Bool = X.wraps(variables[index])
                    let forward: Int = RingTurns.wrapped(b - a, count: n)
                    let plan: (delta: Int, count: Int) = RingTurns.plan(from: a, to: b, count: n)
                    if label.hasSuffix("mode-half") && isMode && n % 2 == 0 && n >= 4 && forward == n / 2 {
                        found = found || (plan.delta == 1 && plan.count == n / 2)
                    }
                    if label.hasSuffix("back-wrap") && isMode && b > a && plan.delta == -1 { found = true }
                    if label.hasSuffix("wall-end") && !isMode && b != a && (b == 0 || b == n - 1) { found = true }
                }
                #expect(found, "\(label)")
            } else if label.hasSuffix("changed-tie") || label.hasSuffix("vector-tie") {
                var tied: Bool = false
                for vector in brute.solutions where vector != brute.vector {
                    let c: (steps: Int, changed: Int) = X.cost(level, from: from, to: vector)
                    if c.steps != brute.cost { continue }
                    if label.hasSuffix("changed-tie") && c.changed > brute.changed { tied = true }
                    if label.hasSuffix("vector-tie") && c.changed == brute.changed {
                        #expect(vector.lexicographicallyPrecedes(brute.vector) == false, "\(label)")
                        tied = true
                    }
                }
                #expect(tied, "\(label)")
            } else if label.hasSuffix("several") {
                #expect(brute.count >= 2 && brute.cost > 0, "\(label)")
            } else if label.hasSuffix("unique") {
                #expect(brute.count == 1 && brute.cost > 0, "\(label)")
            } else if label.hasSuffix("seed-on-wall") {
                // At the target a seed stands exactly on a wall (height 0), and at the start it does not.
                guard let target = brute.target else {
                    Issue.record("\(label): no solution")
                    continue
                }
                var onWallAtTarget: Bool = false
                var onWallAtStart: Bool = false
                for seed in level.seeds {
                    if target.walls.contains(seed.position) { onWallAtTarget = true }
                    if start.walls.contains(seed.position) { onWallAtStart = true }
                }
                #expect(onWallAtTarget && !onWallAtStart, "\(label)")
                #expect(brute.cost > 0, "\(label)")
            } else {
                Issue.record("\(label): unknown class")
            }
        }
    }

    // MARK: The board rule (FR-R03G1002-007)

    /// Settings that are not boards of `level`: one entry too few or too many in each of the two lists, nothing, a
    /// moved fixed wall or fixed mode, a wall position just outside either end of its list or in a gap of it, and every
    /// mode of 0 … 7 outside a bed's list.
    static func nonBoards(_ level: Level) -> [GardenSetting] {
        let start: GardenSetting = level.startSetting
        var probes: [GardenSetting] = []
        probes.append(X.board(Array(start.walls.dropLast()), start.modes))
        probes.append(X.board(start.walls + [level.width - 2], start.modes))
        probes.append(X.board(start.walls, Array(start.modes.dropLast())))
        probes.append(X.board(start.walls, start.modes + [1]))
        probes.append(X.board([], []))
        for index in 0..<level.walls.count {
            let allowed: [Int] = level.walls[index].allowedPositions
            guard let first = allowed.first, let last = allowed.last else { continue }
            var outside: [Int] = [first - 1, last + 1]
            for position in first...last where !allowed.contains(position) { outside.append(position) }
            if !level.walls[index].isAdjustable { outside.append(level.walls[index].position + 1) }
            for position in outside {
                var probe: GardenSetting = start
                probe.walls[index] = position
                probes.append(probe)
            }
        }
        for index in 0..<level.beds.count {
            let bed: Level.Bed = level.beds[index]
            for mode in 0...7 where !bed.allowedModes.contains(mode) {
                var probe: GardenSetting = start
                probe.modes[index] = mode
                probes.append(probe)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        for level in try X.allLevels() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            for candidate in X.settings(level) {
                #expect(puzzle.isBoard(candidate), "\(level.id) \(candidate.line)")
            }
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.line)")
                #expect(Field.dialSteps(level, from: level.startSetting, to: probe) == nil, "\(level.id) \(probe.line)")
            }
        }
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g10-fx-small: wall 0 over 6 … 10, wall 1 over 14 … 18, every bed over modes 1, 2, 3.
        let small: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(puzzle.isBoard(X.board([8, 16], [1, 1, 1])))           // the start
        #expect(puzzle.isBoard(F.fxSolution))                          // the solution
        #expect(puzzle.isBoard(X.wallEndsBoard))                       // both list ends
        #expect(puzzle.isBoard(X.board([10, 14], [3, 3, 3])))
        #expect(!puzzle.isBoard(X.board([5, 16], [1, 1, 1])))          // wall 0 below its list
        #expect(!puzzle.isBoard(X.board([11, 16], [1, 1, 1])))         // wall 0 above its list
        #expect(!puzzle.isBoard(X.board([8, 19], [1, 1, 1])))          // wall 1 above its list
        #expect(!puzzle.isBoard(X.board([8, 13], [1, 1, 1])))          // wall 1 below its list
        #expect(!puzzle.isBoard(X.board([8, 16], [4, 1, 1])))          // mode 4 not in 1, 2, 3
        #expect(!puzzle.isBoard(X.board([8, 16], [1, 0, 1])))          // mode 0
        #expect(!puzzle.isBoard(X.board([8], [1, 1, 1])))             // one wall entry for two walls
        #expect(!puzzle.isBoard(X.board([8, 16, 20], [1, 1, 1])))      // three wall entries
        #expect(!puzzle.isBoard(X.board([8, 16], [1, 1])))             // two mode entries for three beds
        #expect(!puzzle.isBoard(X.board([8, 16], [1, 1, 1, 1])))       // four mode entries
        // Fixed dials: r03-g10-cx-one-mode's bed 0 (mode 1 only) and swg-still's wall (4 only) and beds.
        let oneMode: Puzzle = Puzzle(level: try F.cxOneMode())
        #expect(oneMode.isBoard(X.board([6], [1, 1])))
        #expect(oneMode.isBoard(X.board([4], [1, 2])))
        #expect(!oneMode.isBoard(X.board([6], [2, 1])))                // fixed mode moved
        let still: Puzzle = Puzzle(level: try F.still())
        #expect(still.isBoard(X.board([4], [1, 1])))
        #expect(!still.isBoard(X.board([5], [1, 1])))                  // fixed wall moved
        #expect(!still.isBoard(X.board([4], [1, 2])))                  // fixed mode moved
    }

    // MARK: Witness against the brute force (FR-R03G1002-001 … 004, SC-R03G1002-001)

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try X.allLevels() {
            let start: GardenSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let result: GardenSolverResult = try Solver.solve(level)
            #expect(Self.work(result) >= 1 && Self.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                #expect(Self.certificate(result) != nil, "\(level.id)")
                continue
            }
            #expect(Self.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(w.moveCount == brute.cost, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedVariables == brute.changed, "\(level.id)")
            #expect(w.solutionCount == brute.count, "\(level.id)")
            #expect(w.isUnique == (brute.count == 1), "\(level.id)")
            #expect(w.work == Self.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == X.expectedMoves(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == X.expectedContrast(level, target: target), "\(level.id)")
            #expect(Field.firstViolation(level, prefix: X.indices(level, w.target)) == nil, "\(level.id)")
            if let contrast = w.contrast {
                let puzzle: Puzzle = Puzzle(level: level)
                let next: GardenSetting? = puzzle.apply(contrast.move, to: target)
                #expect(next.map { Field.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    @Test func smallLevelsMatchTheModelNotes() throws {
        for note in X.notes {
            let level: Level = try X.small(note.id)
            let result: GardenSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == note.kind, "\(note.id)")
            #expect(Self.work(result) == note.work, "\(note.id)")
            #expect(Self.plainNodes(level) == note.plain, "\(note.id)")
            #expect(X.brute(level, start: level.startSetting).count == note.solutions, "\(note.id)")
            if let w = Self.witness(result) {
                #expect(w.solutionCount == note.solutions, "\(note.id)")
                #expect(w.moveCount == note.moves, "\(note.id)")
            } else {
                #expect(note.solutions == 0, "\(note.id)")
            }
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try X.allLevels() {
            let result: GardenSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let brute: X.Brute = X.brute(level, start: level.startSetting)
            #expect(certificate.domainSizes == X.domainSizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == brute.solutions, "\(level.id)")
            #expect(try Self.checkedCount(level, certificate) == brute.count, "\(level.id)")
        }
    }

    @Test func costsSumToDialSteps() throws {
        // Σ over the variables of the ring distance of a mode and the line distance of a wall on the domain indices
        // equals `dialSteps` for every witness, in both directions (the brute force checks it on every setting too).
        for level in try X.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let from: [Int] = X.indices(level, level.startSetting)
            let to: [Int] = X.indices(level, w.target)
            let forward: (steps: Int, changed: Int) = X.cost(level, from: from, to: to)
            let backward: (steps: Int, changed: Int) = X.cost(level, from: to, to: from)
            #expect(Field.dialSteps(level, from: level.startSetting, to: w.target) == forward.steps, "\(level.id)")
            #expect(Field.dialSteps(level, from: w.target, to: level.startSetting) == backward.steps, "\(level.id)")
            #expect(forward.steps == w.moveCount, "\(level.id)")
            #expect(forward.changed == w.changedVariables, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOneInTheClarifiedOrder() throws {
        // FR-R03G1002-004: each move is accepted by the puzzle from the setting before it, the last setting is the
        // target, and the moves run variable by variable in `variables` order with one direction per variable; a wall
        // never steps past an end (the puzzle refuses it).
        for level in try X.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let variables: [GardenDial] = Field.variables(level)
            var state: GardenSetting = level.startSetting
            var accepted: Int = 0
            var lastPosition: Int = -1
            var lastDirection: Int = 0
            for move in w.moves {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id): \(move.dial.controlID) \(move.direction) refused")
                    break
                }
                state = next
                accepted += 1
                guard let position = variables.firstIndex(of: move.dial) else {
                    Issue.record("\(level.id): \(move.dial.controlID) is no variable")
                    break
                }
                #expect(move.direction == 1 || move.direction == -1, "\(level.id)")
                #expect(position >= lastPosition, "\(level.id)")
                if position == lastPosition { #expect(move.direction == lastDirection, "\(level.id)") }
                lastPosition = position
                lastDirection = move.direction
            }
            #expect(accepted == w.moves.count, "\(level.id)")
            #expect(state == w.target, "\(level.id)")
            #expect(X.replay(level, from: level.startSetting, w.moves) == w.target, "\(level.id)")
        }
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from any board of a small enough level: a solving board is trivial with 0 moves; otherwise the
        // witness is the brute force's from that board. The search does not depend on the start, so the solution
        // count does not either.
        var levels: [Level] = []
        for level in try X.allLevels() {
            if let count = X.settingCount(level), count <= Self.startLimit { levels.append(level) }
        }
        #expect(levels.count >= 10)
        for level in levels {
            for start in X.settings(level) {
                let brute: X.Brute = X.brute(level, start: start)
                let result: GardenSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.line)"
                guard let target = brute.target else {
                    #expect(Self.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(Self.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(label)")
                let w: GardenWitness? = Self.witness(result)
                #expect(w?.target == target, "\(label)")
                #expect(w?.moveCount == brute.cost, "\(label)")
                #expect(w?.changedVariables == brute.changed, "\(label)")
                #expect(w?.solutionCount == brute.count, "\(label)")
                #expect(w?.moves == X.expectedMoves(level, from: start, to: target), "\(label)")
                #expect(X.replay(level, from: start, w?.moves ?? []) == target, "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try X.allLevels() {
            let first: GardenSolverResult = try Solver.solve(level)
            let second: GardenSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: The fixed levels (SC-R03G1002-001 table)

    @Test func fixedLevelsGiveTheTable() throws {
        // Level, settings, verdict, steps, solutions, exactly as the spec's table (independent model, 2026-12-24).
        let kinds: [String] = ["solved", "unsolvable", "solved", "unsolvable", "trivial", "solved", "solved", "solved",
                               "solved", "unsolvable"]
        let steps: [Int] = [4, 0, 3, 0, 0, 1, 3, 5, 2, 0]
        let solutions: [Int] = [1, 0, 1, 0, 1, 1, 1, 1, 2, 0]
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.settingCount == F.settingCounts[index], "\(level.id)")
            let result: GardenSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == kinds[index], "\(level.id)")
            if let w = Self.witness(result) {
                #expect(w.moveCount == steps[index], "\(level.id)")
                #expect(w.solutionCount == solutions[index], "\(level.id)")
            } else {
                #expect(solutions[index] == 0, "\(level.id)")
            }
        }
    }

    @Test func fixedLevelsMatchTheModelWork() throws {
        // The node counts of the independent model (pruned search, odometer order) for the ten fixed levels and
        // counterexample 2's level; plain enumeration visits 1 + Π₁ + Π₂ + … nodes.
        var levels: [Level] = try F.fixtures()
        levels.append(try X.wallEnds())
        let work: [Int] = [58, 8, 17, 55, 1, 19, 18, 37, 29, 61, 58]
        let plain: [Int] = [964, 16, 33, 964, 1, 19, 46, 253, 65, -1, 964]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Self.work(try Solver.solve(level)) == work[index], "\(level.id)")
            if plain[index] >= 0 { #expect(Self.plainNodes(level) == plain[index], "\(level.id)") }
        }
    }

    // MARK: Named outcomes (acceptance scenarios 1 … 3, counterexamples 1 … 3)

    @Test func acceptanceScenarioOneGivesFourSteps() throws {
        // r03-g10-fx-small (walls 8 and 16, modes 1, 1, 1): the only solution is walls 9 and 17 with modes 3, 1, 2:
        // bed0.mode −1 (1 wraps to 3), wall0.position +1, wall1.position +1, bed2.mode +1.
        let level: Level = try F.fxSmall()
        #expect(Field.variables(level) == [.mode(bed: 0), .wall(index: 0), .mode(bed: 1), .wall(index: 1),
                                           .mode(bed: 2)])
        let expectedMoves: [Move] = [X.mode(0, -1), X.wall(0, 1), X.wall(1, 1), X.mode(2, 1)]
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: GardenWitness? = Self.witness(result)
        #expect(w?.target == X.board([9, 17], [3, 1, 2]))
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves == expectedMoves)
        #expect(w?.moveCount == 4)
        #expect(w?.changedVariables == 4)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.domainSizes == [3, 5, 3, 5, 3])
        #expect(w?.certificate?.solutions == [[2, 3, 0, 3, 1]])
        // The first move from the solution, bed0.mode +1 (mode 3 wraps to 1), drops seed 0 to height 18.
        #expect(w?.contrast == GardenContrast(move: X.mode(0, 1), reason: .seedOutsideSocket(seed: 0, height: 18)))
        #expect(w?.work == 58)
        #expect(X.replay(level, from: level.startSetting, expectedMoves) == F.fxSolution)
        #expect(Field.dialSteps(level, from: level.startSetting, to: F.fxSolution) == 4)
    }

    @Test func acceptanceScenarioTwoBreaksTheTieByTheVector() throws {
        // swg-rest: wall 10 with modes 2, 2 and wall 10 with modes 4, 2 both solve, both 2 moves and 2 changed
        // variables from modes 1, 1; the vector [1, 2, 1] precedes [3, 2, 1].
        let level: Level = try F.rest()
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: GardenWitness? = Self.witness(result)
        #expect(w?.target == X.board([10], [2, 2]))
        #expect(w?.moves == [X.mode(0, 1), X.mode(1, 1)])
        #expect(w?.moveCount == 2)
        #expect(w?.changedVariables == 2)
        #expect(w?.solutionCount == 2)
        #expect(w?.isUnique == false)
        #expect(w?.certificate?.solutions == [[1, 2, 1], [3, 2, 1]])
        let other: GardenSetting = X.board([10], [4, 2])
        #expect(Field.physicalJudge(level, other) == .solved)
        #expect(Field.dialSteps(level, from: level.startSetting, to: other) == 2)
    }

    @Test func oneModeIsUnsolvableWithACertificate() throws {
        // Counterexample 1 (r03-g10-cx-one-mode, certifiedImpossible): one ringing mode cannot crest at both ends, so
        // none of the 10 settings solves; the certificate is accepted with count 0, proving the flag honest.
        let level: Level = try F.cxOneMode()
        #expect(level.certifiedImpossible)
        #expect(level.settingCount == 10)
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "unsolvable")
        guard let certificate = Self.certificate(result) else {
            Issue.record("no certificate")
            return
        }
        #expect(certificate.domainSizes == [5, 2])
        #expect(certificate.solutions.isEmpty)
        #expect(try Self.checkedCount(level, certificate) == 0)
    }

    @Test func oneModeTunedIsUniqueThreeStepsAway() throws {
        // Counterexample 1 with bed 0's modes 1, 2: the unique solution is wall 8 with modes 2 and 1
        // (bed0.mode +1, wall0.position +1 twice).
        let level: Level = try F.cxOneModeTuned()
        #expect(Field.variables(level) == [.mode(bed: 0), .wall(index: 0), .mode(bed: 1)])
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: GardenWitness? = Self.witness(result)
        #expect(w?.target == X.board([8], [2, 1]))
        #expect(w?.target == F.tunedSolution)
        #expect(w?.moves == [X.mode(0, 1), X.wall(0, 1), X.wall(0, 1)])
        #expect(w?.moveCount == 3)
        #expect(w?.changedVariables == 2)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[1, 4, 0]])
    }

    @Test func wallsDoNotWrap() throws {
        // Counterexample 2: fx-small from walls 6 and 18 (both list ends), budget 12. The same unique solution, 6 moves
        // away: bed0.mode −1, wall0.position +1 three times, wall1.position −1, bed2.mode +1. A solver treating walls
        // as rings would claim 5 (wall 0 from index 0 to 3 by two −1 steps past the stop, which the puzzle refuses).
        let level: Level = try X.wallEnds()
        #expect(level.startSetting == X.wallEndsBoard)
        #expect(level.budget == 12)
        let expectedMoves: [Move] = [X.mode(0, -1), X.wall(0, 1), X.wall(0, 1), X.wall(0, 1), X.wall(1, -1),
                                     X.mode(2, 1)]
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: GardenWitness? = Self.witness(result)
        #expect(w?.target == X.board([9, 17], [3, 1, 2]))
        #expect(w?.moves == expectedMoves)
        #expect(w?.moveCount == 6)
        #expect(w?.changedVariables == 4)
        #expect(w?.solutionCount == 1)
        #expect(Field.dialSteps(level, from: X.wallEndsBoard, to: F.fxSolution) == 6)
        #expect(X.replay(level, from: X.wallEndsBoard, expectedMoves) == F.fxSolution)
        // The ring claim: two −1 steps from wall 0's first position are refused by the puzzle.
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.apply(X.wall(0, -1), to: X.wallEndsBoard) == nil)
        #expect(puzzle.apply(X.wall(1, 1), to: X.wallEndsBoard) == nil)
        // The same solve from that board on fx-small itself: the search does not depend on the start or the budget.
        #expect(try Solver.solve(try F.fxSmall(), start: X.wallEndsBoard) == result)
    }

    @Test func thornIsUnsolvable() throws {
        // Counterexample 3: r03-g10-cx-thorn; at the fixture's solution seed 1 rises to 22 through the band 8 … 12, so
        // a final-height test would pass it; none of the 675 settings solves and the certificate proves it.
        let level: Level = try F.cxThorn()
        #expect(level.settingCount == 675)
        #expect(Field.physicalJudge(level, F.fxSolution) == .thornSnagged(thorn: 0, low: 0, high: 22))
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "unsolvable")
        guard let certificate = Self.certificate(result) else {
            Issue.record("no certificate")
            return
        }
        #expect(certificate.solutions.isEmpty)
        #expect(try Self.checkedCount(level, certificate) == 0)
    }

    @Test func otherFixedLevelsGiveTheirWitnesses() throws {
        // swg-trough: 1 move to wall 8 with modes 3, 2.
        let trough: GardenWitness? = Self.witness(try Solver.solve(try F.trough()))
        #expect(trough?.target == X.board([8], [3, 2]))
        #expect(trough?.moves == [X.mode(0, 1)])
        // swg-narrow: 3 moves to walls 3, 6 with modes 3, 1, 2.
        let narrow: GardenWitness? = Self.witness(try Solver.solve(try F.narrow()))
        #expect(narrow?.target == X.board([3, 6], [3, 1, 2]))
        #expect(narrow?.moves == [X.mode(0, -1), X.wall(1, 1), X.mode(2, 1)])
        // swg-three: 5 moves to walls 9, 20, 31 with modes 2, 3, 4, 1 (bed 2's mode two steps forward).
        let three: GardenWitness? = Self.witness(try Solver.solve(try F.three()))
        #expect(three?.target == X.board([9, 20, 31], [2, 3, 4, 1]))
        #expect(three?.moves == [X.mode(0, 1), X.wall(0, -1), X.mode(2, 1), X.mode(2, 1), X.wall(2, 1)])
        #expect(three?.solutionCount == 1)
    }

    @Test func fourIsUnsolvable() throws {
        // swg-four: 118,098 settings, above the brute-force limit; only its verdict is asserted, at the default budget.
        let level: Level = try F.four()
        #expect(level.settingCount == 118_098)
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "unsolvable")
        #expect(Self.work(result) <= Solver.defaultBudget)
    }

    // MARK: Pruning against plain enumeration (SC-R03G1002-002)

    @Test func pruningEqualsPlainEnumeration() throws {
        for level in try X.allLevels() {
            let pruned: GardenSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                              checkAtFullDepth: false)
            let plain: GardenSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                             checkAtFullDepth: true)
            #expect(Self.summary(pruned) == Self.summary(plain), "\(level.id)")
            #expect(pruned == (try Solver.solve(level)), "\(level.id)")
            #expect(Self.work(plain) == Self.plainNodes(level), "\(level.id)")
            #expect(Self.work(pruned) <= Self.work(plain), "\(level.id)")
        }
        // The pruning cuts work on some small levels (12 of 22 in the model's notes).
        var cut: Int = 0
        for level in try X.smallLevels() {
            if Self.work(try Solver.solve(level)) < Self.plainNodes(level) { cut += 1 }
        }
        var noted: Int = 0
        for note in X.notes where note.work < note.plain { noted += 1 }
        #expect(cut == noted)
        #expect(cut >= 1)
    }

    @Test func rootFailureIsOneDeadEnd() throws {
        // Edge case: a fixed-mode bed between fixed walls whose seed lies outside its socket is judged at the root:
        // `unsolvable` after 1 node with a one-entry certificate; plain enumeration refutes every full setting instead.
        let level: Level = try X.rootFailure()
        #expect(Field.variables(level) == [.mode(bed: 0), .mode(bed: 2)])
        #expect(Field.firstViolation(level, prefix: []) == 1)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [3, 3],
                                                            entries: [.deadEnd(prefix: [], constraint: 1)])
        #expect(try Solver.solve(level) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: GardenSolverResult = try Solver.solve(level, start: nil, budget: 1_000, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 13)
        #expect(Self.certificate(plain)?.entries.count == 9)
        // The small root-dead levels behave the same way.
        for id in ["swg-s01-root-dead", "swg-s02-root-dead"] {
            let small: Level = try X.small(id)
            guard let constraint = Field.firstViolation(small, prefix: []) else {
                Issue.record("\(id): the root is not a dead end")
                continue
            }
            let one: ProductRefutation = ProductRefutation(domainSizes: X.domainSizes(small),
                                                           entries: [.deadEnd(prefix: [], constraint: constraint)])
            #expect(try Solver.solve(small) == .unsolvable(work: 1, certificate: one), "\(id)")
            #expect(try Self.checkedCount(small, one) == 0, "\(id)")
        }
    }

    // MARK: Budget, trivial starts and no adjustable dial (SC-R03G1002-003)

    @Test func budgetIsHonoured() throws {
        // A level needing `need` nodes gives undecided(work: budget) for every budget below `need`, never a verdict,
        // and its result from `need` up.
        let levels: [Level] = [try F.fxSmall(), try F.cxThorn(), try F.cxOneModeTuned()]
        for level in levels {
            let ample: GardenSolverResult = try Solver.solve(level)
            let need: Int = Self.work(ample)
            #expect(need > 16, "\(level.id)")
            #expect(Self.kind(ample) != "undecided", "\(level.id)")
            for budget in 1...16 {
                #expect(try Solver.solve(level, budget: budget) == .undecided(work: budget), "\(level.id) \(budget)")
            }
            #expect(try Solver.solve(level, budget: need - 1) == .undecided(work: need - 1), "\(level.id)")
            #expect(try Solver.solve(level, budget: need) == ample, "\(level.id)")
            #expect(try Solver.solve(level, budget: Solver.maxBudget) == ample, "\(level.id)")
            let plain: GardenSolverResult = try Solver.solve(level, start: nil, budget: 16, checkAtFullDepth: true)
            #expect(plain == .undecided(work: 16), "\(level.id)")
        }
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g10-fx-small from its only solving setting: trivial, 0 moves, unique, the same certificate.
        let small: Level = try F.fxSmall()
        let result: GardenSolverResult = try Solver.solve(small, start: F.fxSolution)
        #expect(Self.kind(result) == "trivial")
        let w: GardenWitness? = Self.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedVariables == 0)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[2, 3, 0, 3, 1]])
        #expect(w?.contrast == X.expectedContrast(small, target: F.fxSolution))
        // swg-s22-no-contrast: every mode of bed 0 leaves the seed at a node (height 0), so no step breaks it.
        let everywhere: Level = try X.small("swg-s22-no-contrast")
        let openResult: GardenSolverResult = try Solver.solve(everywhere)
        #expect(Self.kind(openResult) == "trivial")
        #expect(Self.witness(openResult)?.moveCount == 0)
        #expect(Self.witness(openResult)?.solutionCount == everywhere.settingCount)
        #expect(Self.witness(openResult)?.isUnique == false)
        #expect(Self.witness(openResult)?.contrast == nil)
    }

    @Test func levelWithoutAdjustableDialIsDecidedAtOneNode() throws {
        // swg-still: no variable and its one setting solves: trivial at the root (work 1), no contrast (no move).
        let still: Level = try F.still()
        #expect(Field.variables(still).isEmpty)
        let solved: GardenSolverResult = try Solver.solve(still)
        #expect(Self.kind(solved) == "trivial")
        #expect(Self.witness(solved)?.moves.isEmpty == true)
        #expect(Self.witness(solved)?.moveCount == 0)
        #expect(Self.witness(solved)?.work == 1)
        #expect(Self.witness(solved)?.solutionCount == 1)
        #expect(Self.witness(solved)?.contrast == nil)
        #expect(Self.witness(solved)?.certificate == ProductRefutation(domainSizes: [], entries: [.solution([])]))
        // The same garden with a socket its one seed (height 16) misses: unsolvable at the root, one dead end.
        let dead: Level = try Level(id: "swg-still-dead", width: 8, walls: [F.wall(4, [4])],
                                    beds: [F.bed(1, [1], 1), F.bed(1, [1], 1)], seeds: [F.seed(2, 20, 30)], budget: 1)
        #expect(Field.physicalJudge(dead, dead.startSetting) == .seedOutsideSocket(seed: 0, height: 16))
        #expect(Field.firstViolation(dead, prefix: []) == 0)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(try Solver.solve(dead) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(dead, expected) == 0)
    }

    // MARK: Refusals (FR-R03G1002-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        var starts: [GardenSetting?] = [nil, nil, nil]
        var budgets: [Int] = [0, -1, Solver.maxBudget + 1]
        var errors: [GardenSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        let badStarts: [GardenSetting] = [
            X.board([8], [1, 1, 1]),               // one wall entry for two walls (wrong count)
            X.board([8, 16, 20], [1, 1, 1]),       // three wall entries (wrong count)
            X.board([8, 16], [1, 1]),              // two mode entries for three beds (wrong count)
            X.board([], []),                       // nothing (wrong count)
            X.board([5, 16], [1, 1, 1]),           // wall 0 below its list
            X.board([8, 19], [1, 1, 1]),           // wall 1 above its list
            X.board([8, 16], [4, 1, 1]),           // mode 4 outside 1, 2, 3
            X.board([8, 16], [1, 0, 1]),           // mode 0
        ]
        for start in badStarts {
            starts.append(start)
            budgets.append(100)
            errors.append(.start("board"))
        }
        #expect(errors.count >= 4)
        for index in 0..<errors.count {
            let error: GardenSolverError? = Self.refusal(small, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g10.solver", "refusal \(index)")
        }
        // A moved fixed dial is not a board either.
        #expect(Self.refusal(try F.cxOneMode(), start: X.board([6], [2, 1]), budget: 100) == .start("board"))
        #expect(Self.refusal(try F.still(), start: X.board([5], [1, 1]), budget: 100) == .start("board"))
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: X.board([8], [1, 1, 1]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: X.board([5, 16], [1, 1, 1]), budget: Solver.maxBudget + 1)
                == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: X.wallEndsBoard, budget: 1) == nil)
        #expect(Self.refusal(small, start: small.startSetting, budget: 100) == nil)
    }

    // MARK: The impossibility flag (clarification 9)

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        // fx-small's garden flagged certifiedImpossible (swg-base): the physical search still finds the witness, and
        // the witness says it contradicts the flag, from the start (solved) and from the solution (trivial).
        let flagged: Level = try LT.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible)
        let solved: GardenSolverResult = try Solver.solve(flagged)
        #expect(Self.kind(solved) == "solved")
        #expect(Self.witness(solved)?.contradictsFlag == true)
        #expect(Self.witness(solved)?.target == F.fxSolution)
        let trivial: GardenSolverResult = try Solver.solve(flagged, start: F.fxSolution)
        #expect(Self.kind(trivial) == "trivial")
        #expect(Self.witness(trivial)?.contradictsFlag == true)
        // The same garden unflagged, and every unflagged level with a witness, gives false.
        #expect(Self.witness(try Solver.solve(try LT.base()))?.contradictsFlag == false)
        for level in try X.allLevels() where !level.certifiedImpossible {
            if let w = Self.witness(try Solver.solve(level)) {
                #expect(w.contradictsFlag == false, "\(level.id)")
            }
        }
        // A flagged level with no solving setting is unsolvable: the flag is honest and nothing contradicts it.
        #expect(Self.kind(try Solver.solve(try F.cxOneMode())) == "unsolvable")
        #expect(Self.kind(try Solver.solve(try F.cxThorn())) == "unsolvable")
    }
}
