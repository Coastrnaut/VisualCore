// PolarWaveglassSolverTests — feature R03-G09-02 T-R03G0902-005 (agent C) (FR-R03G0902-001 … 004, 006 … 008, 011;
// SC-R03G0902-001 … 003, 008; clarifications 1 … 10, clarify session; spec §Counterexamples 1 … 3, acceptance
// scenario 1, §Edge cases; research W3, W4, W10, W12; contracts/polar-waveglass-solver.md). The solver against one
// in-test brute force (`PolarSolverFixtures.brute`) over every domain index vector of `PolarWaveglassRim.variables`
// (odometer order, the last variable fastest), each vector turned into a setting by `PolarWaveglassRim.setting(_:
// values:)` and judged with `physicalJudge == .solved` only, costed by `PolarWaveglassRim.dialSteps` from the start
// (checked against Σ `RingTurns.distance` on the domain indices on every setting), ties by the changed variables, then
// by the first vector met (the lexicographically least). Every R03-G09-01 fixture with at most 4,096 settings, the
// counterexample levels of `PolarWaveglassCounterexampleFixture` and the 22 small levels of `PolarSolverFixtures`
// give the same result kind, target, move count, changed variables and solution count; the moves follow
// clarification 4 (variables order, `RingTurns.plan` per variable, +1 on a tie, so a twist half-way round turns +1)
// and are accepted one by one by `PolarWaveglassPuzzle.apply` from the start, ending at the target. `isBoard` accepts
// every start and every brute-forced setting and refuses a wrong lens count in each list, a moved fixed twist, twists
// 24 and −1 and petal counts or amplitudes outside their lists; the pruning search equals plain enumeration (the
// internal `checkAtFullDepth` variant, whose work is 1 + Π₁ + Π₂ + …); budgets 1 … 16 below the need give
// `undecided(work: budget)`; a solved start gives `trivial` with 0 moves; a level with no adjustable dial is decided
// at its one node; refusals carry "r3-g09.solver", the budget checked first; `contradictsFlag` is true exactly for a
// witness on a `certifiedImpossible` level.
//
// The small levels (budget 20; 1 … 3 lenses, fixed and adjustable dials, 0 … 2 shards; 4 … 384 settings each) were
// chosen on 2026-12-11 from a seeded pool (seed 20261211) by an independent exact model of the R03-G09-01 rules (the
// pinned cosine table, strict crests, the swept segment of each shard, the interval rule of `firstViolation` and the
// shared search's node count), checked first against every R03-G09-01 fact it could reproduce (fx-small's one
// solution and 229 nodes, cx-two-modes' unique twist 3, cx-swept-shard's 0 of 216, pw-ring's 2 of 144). Classes: a
// root dead end (a gate no completion reaches), unsolvable after pruning, a solved start (one and two solutions), a
// twist half-way round (+1 ×12), an allowed list of even length at half its length, a twist turning backward across
// the wrap, a changed-variable tie, a vector tie, several and unique solutions with fixed lenses and shards, every
// setting solving (no contrast; SC-R03G0902-005's level) and two equal lenses that swap. The model's notes (start
// judgement, solution count, target moves, changed variables, pruned and plain work) are written per level and the
// counts pinned in ``PolarSolverFixtures/notes``; every other expectation is derived from the brute force.
// The replay tests (PolarWaveglassReplayTests) reuse ``PolarSolverFixtures``. Explicit types, plain loops, fixed
// values; no random source, no clock.
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

/// The shared solver-test fixtures: the brute force, the move builder, the setting enumeration and the small levels
/// (budget 20) with the independent model's notes. Internal so that the replay tests reuse them.
enum PolarSolverFixtures {
    typealias Level = PolarWaveglassLevel
    typealias E = PolarWaveglassError
    typealias F = PolarWaveglassLevelTests
    typealias Rim = PolarWaveglassRim
    typealias Move = PolarWaveglassPuzzle.Move
    typealias Counter = PolarWaveglassCounterexampleFixture

    /// The most settings a brute-forced level may have: 4,096.
    static let settingLimit: Int = 4_096

    // MARK: Moves, variables and settings

    /// The puzzle move of lens `lens`'s dial `dial` by `direction` (+1 or −1).
    static func m(_ lens: Int, _ dial: PolarDial, _ direction: Int) -> Move {
        Move(variable: PolarVariable(lens: lens, dial: dial), direction: direction)
    }

    /// The search variable of lens `lens`'s dial `dial`.
    static func v(_ lens: Int, _ dial: PolarDial) -> PolarVariable {
        PolarVariable(lens: lens, dial: dial)
    }

    /// The setting of `petals`, `amplitudes` and `twists` (one entry per lens each).
    static func board(_ petals: [Int], _ amplitudes: [Int], _ twists: [Int]) -> PolarSetting {
        PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }

    /// The domain size of each variable, in `variables` order (the certificate's domain sizes).
    static func domainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for variable in Rim.variables(level) { result.append(Rim.domain(level, variable).count) }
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

    /// The setting of a full domain index vector (`PolarWaveglassRim.setting`; fixed dials at their start).
    static func setting(_ level: Level, values: [Int]) -> PolarSetting {
        guard let result = Rim.setting(level, values: values) else {
            preconditionFailure("\(level.id): \(values) is not a full domain index vector")
        }
        return result
    }

    /// Every setting of `level` in odometer order.
    static func settings(_ level: Level) -> [PolarSetting] {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var result: [PolarSetting] = []
        for index in 0..<total { result.append(setting(level, values: values(level, index: index))) }
        return result
    }

    /// The value of `variable` in `board`.
    static func value(_ variable: PolarVariable, in board: PolarSetting) -> Int {
        switch variable.dial {
        case .petals: return board.petals[variable.lens]
        case .amplitude: return board.amplitudes[variable.lens]
        case .twist: return board.twists[variable.lens]
        }
    }

    /// The domain index of each variable's value in `board` (a board of the level).
    static func indices(_ level: Level, _ board: PolarSetting) -> [Int] {
        var result: [Int] = []
        for variable in Rim.variables(level) {
            let options: [Int] = Rim.domain(level, variable)
            guard let position = options.firstIndex(of: value(variable, in: board)) else {
                preconditionFailure("\(level.id): \(board.line) is not a board")
            }
            result.append(position)
        }
        return result
    }

    /// The step count and changed variables from start indices `from` to the vector `to`: Σ `RingTurns.distance` per
    /// domain index (equal to `dialSteps`, checked by ``brute(_:start:)``).
    static func cost(_ sizes: [Int], from: [Int], to: [Int]) -> (steps: Int, changed: Int) {
        var steps: Int = 0
        var changed: Int = 0
        for index in 0..<sizes.count {
            steps += RingTurns.distance(from: from[index], to: to[index], count: sizes[index])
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
        let target: PolarSetting?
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
    /// every setting that `dialSteps` equals Σ `RingTurns.distance` on the domain indices, both ways.
    static func brute(_ level: Level, start: PolarSetting) -> Brute {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        let sizes: [Int] = domainSizes(level)
        let origin: [Int] = indices(level, start)
        var target: PolarSetting? = nil
        var vector: [Int] = []
        var bestCost: Int = 0
        var bestChanged: Int = 0
        var solutions: [[Int]] = []
        for index in 0..<total {
            let candidate: [Int] = values(level, index: index)
            let board: PolarSetting = setting(level, values: candidate)
            let summed: (steps: Int, changed: Int) = cost(sizes, from: origin, to: candidate)
            let steps: Int? = Rim.dialSteps(level, from: start, to: board)
            #expect(steps == summed.steps, "\(level.id) \(candidate)")
            #expect(Rim.dialSteps(level, from: board, to: start) == summed.steps, "\(level.id) \(candidate)")
            guard Rim.physicalJudge(level, board) == .solved else { continue }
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

    /// The moves of clarification 4 from `start` to `target`: variable by variable in `variables` order,
    /// `RingTurns.plan` on the domain indices, its delta repeated its count (+1 on a tie).
    static func expectedMoves(_ level: Level, from start: PolarSetting, to target: PolarSetting) -> [Move] {
        let variables: [PolarVariable] = Rim.variables(level)
        let sizes: [Int] = domainSizes(level)
        let from: [Int] = indices(level, start)
        let to: [Int] = indices(level, target)
        var result: [Move] = []
        for index in 0..<variables.count {
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: from[index], to: to[index], count: sizes[index])
            for _ in 0..<plan.count { result.append(Move(variable: variables[index], direction: plan.delta)) }
        }
        return result
    }

    /// The first puzzle move from `target` (`moves(in:)` order) that the puzzle accepts and whose setting does not
    /// solve physically, with that judgement; nil when every accepted move still solves.
    static func expectedContrast(_ level: Level, target: PolarSetting) -> PolarContrast? {
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: PolarJudgement = Rim.physicalJudge(level, next)
            if judgement != .solved { return PolarContrast(move: move, reason: judgement) }
        }
        return nil
    }

    /// The moves applied one by one through `PolarWaveglassPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: PolarSetting, _ moves: [Move]) -> PolarSetting? {
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: level)
        var state: PolarSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Levels

    /// The R03-G09-01 fixtures with at most 4,096 settings (fx-small, cx-single-lens, cx-two-modes, cx-long-petal,
    /// cx-swept-shard, pw-still, pw-ring, pw-trio) and the counterexample levels of
    /// `PolarWaveglassCounterexampleFixture` (fx-small, fx-small started at the long-petal board, fx-small with the
    /// swept shard, counterexample 1 unflagged and flagged, and with its second lens).
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where settingCount(level) != nil { result.append(level) }
        result.append(try Counter.small())
        result.append(try Counter.small(petals: 3, amplitude: 2, twist: 9))
        result.append(try Counter.small(sweptShard: true))
        result.append(try Counter.oneLens())
        result.append(try Counter.oneLens(certifiedImpossible: true))
        result.append(try Counter.oneLens(secondLens: true))
        return result
    }

    /// The fixtures, the counterexample levels and the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + smallLevels()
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
        SmallNote(id: "pw-s01-root-dead", kind: "unsolvable", solutions: 0, moves: 0, work: 1, plain: 154),
        SmallNote(id: "pw-s02-root-dead", kind: "unsolvable", solutions: 0, moves: 0, work: 1, plain: 205),
        SmallNote(id: "pw-s03-none", kind: "unsolvable", solutions: 0, moves: 0, work: 81, plain: 195),
        SmallNote(id: "pw-s04-none", kind: "unsolvable", solutions: 0, moves: 0, work: 144, plain: 195),
        SmallNote(id: "pw-s05-trivial", kind: "trivial", solutions: 1, moves: 0, work: 205, plain: 205),
        SmallNote(id: "pw-s06-trivial", kind: "trivial", solutions: 2, moves: 0, work: 154, plain: 154),
        SmallNote(id: "pw-s07-twist-half", kind: "solved", solutions: 1, moves: 13, work: 154, plain: 154),
        SmallNote(id: "pw-s08-twist-half", kind: "solved", solutions: 1, moves: 14, work: 279, plain: 339),
        SmallNote(id: "pw-s09-list-half", kind: "solved", solutions: 1, moves: 11, work: 153, plain: 153),
        SmallNote(id: "pw-s10-list-half", kind: "solved", solutions: 1, moves: 7, work: 73, plain: 217),
        SmallNote(id: "pw-s11-back-wrap", kind: "solved", solutions: 1, moves: 11, work: 88, plain: 220),
        SmallNote(id: "pw-s12-back-wrap", kind: "solved", solutions: 1, moves: 5, work: 154, plain: 154),
        SmallNote(id: "pw-s13-changed-tie", kind: "solved", solutions: 2, moves: 12, work: 321, plain: 483),
        SmallNote(id: "pw-s14-changed-tie", kind: "solved", solutions: 2, moves: 8, work: 219, plain: 589),
        SmallNote(id: "pw-s15-vector-tie", kind: "solved", solutions: 2, moves: 13, work: 63, plain: 195),
        SmallNote(id: "pw-s16-vector-tie", kind: "solved", solutions: 2, moves: 4, work: 203, plain: 203),
        SmallNote(id: "pw-s17-several", kind: "solved", solutions: 2, moves: 7, work: 168, plain: 195),
        SmallNote(id: "pw-s18-several", kind: "solved", solutions: 2, moves: 11, work: 154, plain: 154),
        SmallNote(id: "pw-s19-unique", kind: "solved", solutions: 1, moves: 12, work: 153, plain: 153),
        SmallNote(id: "pw-s20-unique", kind: "solved", solutions: 1, moves: 9, work: 57, plain: 195),
        SmallNote(id: "pw-s21-no-contrast", kind: "trivial", solutions: 4, moves: 0, work: 5, plain: 5),
        SmallNote(id: "pw-s22-swap", kind: "solved", solutions: 2, moves: 1, work: 7, plain: 7),
    ]

    /// The ids of the small levels, in test order; the suffix names the class (file header).
    static let ids: [String] = [
        "pw-s01-root-dead", "pw-s02-root-dead", "pw-s03-none", "pw-s04-none", "pw-s05-trivial", "pw-s06-trivial",
        "pw-s07-twist-half", "pw-s08-twist-half", "pw-s09-list-half", "pw-s10-list-half", "pw-s11-back-wrap",
        "pw-s12-back-wrap", "pw-s13-changed-tie", "pw-s14-changed-tie", "pw-s15-vector-tie", "pw-s16-vector-tie",
        "pw-s17-several", "pw-s18-several", "pw-s19-unique", "pw-s20-unique", "pw-s21-no-contrast", "pw-s22-swap",
    ]

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// A level with budget 20.
    static func make(_ id: String, base: Int, lenses: [Level.Lens], gates: [Level.Gate],
                     shards: [Level.Shard]) throws(E) -> Level {
        try Level(id: id, base: base, lenses: lenses, gates: gates, shards: shards, budget: 20)
    }

    /// The small level `id` (see the file header); every note is from the independent model.
    static func small(_ id: String) throws(E) -> Level {
        switch id {
        case "pw-s01-root-dead":
            // 144 settings; start gateMissed(0); unsolvable, 0 solving; work 1, plain 154.
            return try make(id, base: 94,
                            lenses: [F.lens(5, [2, 4, 5], 2, [2, 4], 22, turns: true)],
                            gates: [F.gate(5, 150, 154), F.gate(11, 154, 157), F.gate(17, 154, 157),
                                    F.gate(23, 160, 166)],
                            shards: [])
        case "pw-s02-root-dead":
            // 192 settings; start gateMissed(0); unsolvable, 0 solving; work 1, plain 205.
            return try make(id, base: 73,
                            lenses: [F.lens(5, [1, 2, 3, 5], 4, [3, 4], 12, turns: true)],
                            gates: [F.gate(0, 133, 139), F.gate(12, 138, 156)],
                            shards: [F.shard(23, 128, 128)])
        case "pw-s03-none":
            // 144 settings; start gateMissed(0); unsolvable, 0 solving; work 81, plain 195.
            return try make(id, base: 118,
                            lenses: [F.lens(5, [5], 4, [3, 4], 19, turns: true),
                                     F.lens(2, [2], 2, [1, 2, 3], 21, turns: false)],
                            gates: [F.gate(0, 184, 184), F.gate(6, 116, 118), F.gate(10, 205, 211),
                                    F.gate(15, 132, 135), F.gate(20, 180, 186)],
                            shards: [F.shard(8, 156, 156), F.shard(17, 57, 61)])
        case "pw-s04-none":
            // 144 settings; start crestOutsideWindow(0, 212); unsolvable, 0 solving; work 144, plain 195.
            return try make(id, base: 139,
                            lenses: [F.lens(1, [1], 3, [1, 3], 4, turns: true),
                                     F.lens(4, [4], 2, [1, 2, 4], 10, turns: false)],
                            gates: [F.gate(3, 182, 183), F.gate(8, 175, 180), F.gate(14, 152, 157),
                                    F.gate(21, 165, 172)],
                            shards: [F.shard(17, 103, 103), F.shard(17, 106, 112)])
        case "pw-s05-trivial":
            // 192 settings; start solved; trivial, 1 solving; work 205, plain 205.
            return try make(id, base: 97,
                            lenses: [F.lens(6, [1, 4, 5, 6], 1, [1, 4], 6, turns: true)],
                            gates: [F.gate(1, 112, 118), F.gate(5, 110, 115), F.gate(9, 109, 116),
                                    F.gate(13, 110, 115), F.gate(17, 113, 113), F.gate(21, 108, 113)],
                            shards: [F.shard(7, 80, 80), F.shard(4, 90, 90)])
        case "pw-s06-trivial":
            // 144 settings; start solved; trivial, 2 solving; work 154, plain 154.
            return try make(id, base: 76,
                            lenses: [F.lens(4, [4, 5, 6], 3, [1, 3], 7, turns: true)],
                            gates: [F.gate(2, 121, 123), F.gate(8, 118, 125), F.gate(14, 118, 124),
                                    F.gate(20, 116, 121)],
                            shards: [])
        case "pw-s07-twist-half":
            // 144 settings; start gateMissed(0); solved, 1 solving; 13 move(s): lens0.petals +1, lens0.twist +1 ×12; 2
            // changed; work 154, plain 154.
            return try make(id, base: 115,
                            lenses: [F.lens(1, [1, 4, 5], 4, [1, 4], 20, turns: true)],
                            gates: [F.gate(2, 175, 179), F.gate(8, 174, 183), F.gate(14, 178, 183),
                                    F.gate(20, 178, 184)],
                            shards: [F.shard(8, 180, 186)])
        case "pw-s08-twist-half":
            // 192 settings; start gateMissed(0); solved, 1 solving; 14 move(s): lens1.amplitude +1, lens1.twist +1
            // ×12, lens2.amplitude +1; 3 changed; work 279, plain 339.
            return try make(id, base: 214,
                            lenses: [F.lens(3, [3], 4, [4], 11, turns: false),
                                     F.lens(4, [4], 3, [1, 3], 20, turns: true),
                                     F.lens(2, [2, 3], 4, [3, 4], 1, turns: false)],
                            gates: [F.gate(3, 290, 291), F.gate(12, 307, 314), F.gate(20, 253, 262)],
                            shards: [F.shard(14, 254, 261)])
        case "pw-s09-list-half":
            // 144 settings; start crestOutsideWindow(0, 215); solved, 1 solving; 11 move(s): lens2.petals +1,
            // lens2.amplitude +1, lens2.twist +1 ×9; 3 changed; work 153, plain 153.
            return try make(id, base: 117,
                            lenses: [F.lens(4, [4], 3, [3], 5, turns: false), F.lens(2, [2], 1, [1], 6, turns: false),
                                     F.lens(6, [2, 6], 3, [1, 2, 3], 7, turns: true)],
                            gates: [F.gate(1, 156, 159), F.gate(7, 166, 171), F.gate(13, 153, 159),
                                    F.gate(19, 167, 173)],
                            shards: [])
        case "pw-s10-list-half":
            // 144 settings; start gateMissed(0); solved, 1 solving; 7 move(s): lens0.twist +1 ×5, lens1.amplitude +1,
            // lens2.petals +1; 3 changed; work 73, plain 217.
            return try make(id, base: 167,
                            lenses: [F.lens(1, [1], 3, [3], 19, turns: true),
                                     F.lens(5, [5], 4, [1, 4], 15, turns: false),
                                     F.lens(3, [3, 4, 5], 1, [1], 0, turns: false)],
                            gates: [F.gate(12, 145, 151), F.gate(18, 194, 197), F.gate(23, 224, 233)],
                            shards: [F.shard(4, 195, 198), F.shard(0, 228, 229)])
        case "pw-s11-back-wrap":
            // 144 settings; start crestOutsideWindow(0, 136); solved, 1 solving; 11 move(s): lens0.twist −1 ×11; 1
            // changed; work 88, plain 220.
            return try make(id, base: 92,
                            lenses: [F.lens(5, [3, 4, 5], 1, [1], 3, turns: true),
                                     F.lens(4, [2, 4], 2, [2], 3, turns: false)],
                            gates: [F.gate(1, 104, 111), F.gate(7, 126, 130), F.gate(13, 136, 139),
                                    F.gate(18, 128, 133)],
                            shards: [])
        case "pw-s12-back-wrap":
            // 144 settings; start crestOutsideWindow(0, 226); solved, 1 solving; 5 move(s): lens1.amplitude +1,
            // lens1.twist −1 ×4; 2 changed; work 154, plain 154.
            return try make(id, base: 149,
                            lenses: [F.lens(4, [4], 2, [2], 16, turns: false),
                                     F.lens(6, [3, 4, 6], 3, [3, 4], 1, turns: true)],
                            gates: [F.gate(4, 224, 225), F.gate(8, 177, 178), F.gate(11, 205, 212),
                                    F.gate(16, 223, 227), F.gate(20, 174, 179), F.gate(23, 205, 212)],
                            shards: [])
        case "pw-s13-changed-tie":
            // 288 settings; start gateMissed(0); solved, 2 solving; 12 move(s): lens0.twist +1 ×11, lens1.amplitude
            // +1; 2 changed; work 321, plain 483.
            return try make(id, base: 91,
                            lenses: [F.lens(3, [3, 6], 1, [1], 21, turns: true),
                                     F.lens(3, [2, 3, 4], 3, [3, 4], 1, turns: false)],
                            gates: [F.gate(1, 151, 151), F.gate(9, 151, 155), F.gate(17, 150, 151)],
                            shards: [])
        case "pw-s14-changed-tie":
            // 384 settings; start crestOutsideWindow(0, 276); solved, 2 solving; 8 move(s): lens0.petals +1 ×2,
            // lens0.twist +1 ×6; 2 changed; work 219, plain 589.
            return try make(id, base: 179,
                            lenses: [F.lens(3, [2, 3, 4, 5], 4, [1, 4], 12, turns: true),
                                     F.lens(5, [5], 3, [3, 4], 23, turns: false)],
                            gates: [F.gate(4, 263, 269), F.gate(9, 264, 268), F.gate(14, 255, 260),
                                    F.gate(18, 250, 257), F.gate(23, 259, 268)],
                            shards: [])
        case "pw-s15-vector-tie":
            // 144 settings; start gateMissed(0); solved, 2 solving; 13 move(s): lens0.amplitude +1, lens0.twist +1
            // ×11, lens1.amplitude −1; 3 changed; work 63, plain 195.
            return try make(id, base: 126,
                            lenses: [F.lens(6, [6], 1, [1, 4], 18, turns: true),
                                     F.lens(1, [1], 1, [1, 2, 3], 9, turns: false)],
                            gates: [F.gate(1, 157, 162), F.gate(5, 207, 213), F.gate(9, 230, 238),
                                    F.gate(13, 205, 211), F.gate(17, 157, 162), F.gate(21, 136, 140)],
                            shards: [])
        case "pw-s16-vector-tie":
            // 192 settings; start gateMissed(0); solved, 2 solving; 4 move(s): lens0.petals +1, lens0.amplitude +1 ×2,
            // lens0.twist −1; 3 changed; work 203, plain 203.
            return try make(id, base: 103,
                            lenses: [F.lens(2, [2, 4], 2, [1, 2, 3, 4], 20, turns: true)],
                            gates: [F.gate(5, 159, 165), F.gate(11, 159, 165), F.gate(17, 162, 167),
                                    F.gate(23, 163, 163)],
                            shards: [F.shard(5, 169, 173), F.shard(10, 169, 175)])
        case "pw-s17-several":
            // 144 settings; start crestOutsideWindow(0, 319); solved, 2 solving; 7 move(s): lens0.twist +1 ×7; 1
            // changed; work 168, plain 195.
            return try make(id, base: 231,
                            lenses: [F.lens(6, [6], 1, [1, 3], 6, turns: true),
                                     F.lens(6, [6], 4, [4], 10, turns: false),
                                     F.lens(5, [5], 2, [2, 3, 4], 10, turns: false)],
                            gates: [F.gate(2, 331, 334), F.gate(6, 312, 318), F.gate(10, 285, 287),
                                    F.gate(14, 269, 273), F.gate(18, 281, 289), F.gate(22, 313, 322)],
                            shards: [])
        case "pw-s18-several":
            // 144 settings; start gateMissed(0); solved, 2 solving; 11 move(s): lens1.amplitude +1, lens1.twist +1
            // ×10; 2 changed; work 154, plain 154.
            return try make(id, base: 122,
                            lenses: [F.lens(3, [3], 1, [1, 2, 3], 1, turns: false),
                                     F.lens(3, [3], 2, [1, 2], 19, turns: true)],
                            gates: [F.gate(1, 145, 150), F.gate(9, 146, 152), F.gate(17, 150, 152)],
                            shards: [F.shard(19, 127, 132)])
        case "pw-s19-unique":
            // 144 settings; start gateMissed(0); solved, 1 solving; 12 move(s): lens0.amplitude +1, lens0.twist −1
            // ×11; 2 changed; work 153, plain 153.
            return try make(id, base: 118,
                            lenses: [F.lens(4, [3, 4], 3, [1, 3, 4], 15, turns: true),
                                     F.lens(1, [1], 2, [2], 0, turns: false)],
                            gates: [F.gate(1, 210, 214), F.gate(7, 173, 179), F.gate(13, 150, 152),
                                    F.gate(19, 188, 191)],
                            shards: [F.shard(0, 219, 224), F.shard(12, 160, 163)])
        case "pw-s20-unique":
            // 144 settings; start crestOutsideWindow(0, 144); solved, 1 solving; 9 move(s): lens0.twist +1 ×8,
            // lens1.petals +1; 2 changed; work 57, plain 195.
            return try make(id, base: 113,
                            lenses: [F.lens(1, [1, 5], 1, [1], 15, turns: true),
                                     F.lens(5, [2, 5, 6], 3, [3], 6, turns: false)],
                            gates: [F.gate(1, 175, 178), F.gate(5, 158, 165), F.gate(9, 144, 147),
                                    F.gate(13, 146, 149), F.gate(17, 157, 162), F.gate(21, 173, 179)],
                            shards: [F.shard(8, 155, 161), F.shard(11, 105, 108)])
        case "pw-s21-no-contrast":
            // 4 settings; start solved; trivial, 4 solving; work 5, plain 5.
            return try make(id, base: 80,
                            lenses: [F.lens(1, [1], 2, [1, 2, 3, 4], 5, turns: false)],
                            gates: [F.gate(5, 90, 150)],
                            shards: [])
        case "pw-s22-swap":
            // 4 settings; start gateMissed(1); solved, 2 solving; 1 move(s): lens1.petals +1; 1 changed; work 7, plain
            // 7.
            return try make(id, base: 60,
                            lenses: [F.lens(1, [1, 2], 1, [1], 0, turns: false),
                                     F.lens(1, [1, 2], 1, [1], 0, turns: false)],
                            gates: [F.gate(0, 90, 94), F.gate(12, 58, 62)],
                            shards: [])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct PolarWaveglassSolverTests {
    typealias Level = PolarWaveglassLevel
    typealias Solver = PolarWaveglassSolver
    typealias Rim = PolarWaveglassRim
    typealias Puzzle = PolarWaveglassPuzzle
    typealias Move = PolarWaveglassPuzzle.Move
    typealias F = PolarWaveglassLevelTests
    typealias X = PolarSolverFixtures
    typealias Counter = PolarWaveglassCounterexampleFixture

    /// The most settings a level may have for the every-board-as-start test: 64 (r03-g09-fx-small, 216, is added).
    static let startLimit: Int = 64

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: PolarSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: PolarSolverResult) -> PolarWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: PolarSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: PolarSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not the work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let target: PolarSetting?
        let moves: [Move]
        let changed: Int
        let solutions: Int
        let contrast: PolarContrast?
        let contradictsFlag: Bool
        let listed: [[Int]]?
        let sizes: [Int]?
    }

    /// The summary of `result`.
    static func summary(_ result: PolarSolverResult) -> Summary {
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
    static func refusal(_ level: Level, start: PolarSetting?, budget: Int) -> PolarSolverError? {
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

    /// The count `RefutationChecker.verify` gives `certificate` with the rim's public judgements (research W6).
    static func checkedCount(_ level: Level, _ certificate: ProductRefutation) throws -> Int {
        let variables: Int = Rim.variables(level).count
        return try RefutationChecker.verify(certificate, violates: { prefix, constraint in
            Rim.violates(level, prefix: prefix, constraint: constraint)
        }, solves: { values in
            values.count == variables && Rim.setting(level, values: values) != nil
                && Rim.firstViolation(level, prefix: values) == nil
        })
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
    }

    @Test func levelCountsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try X.fixtureLevels() { fixtureIDs.append(level.id) }
        let expected: [String] = [
            "r03-g09-fx-small", "r03-g09-cx-single-lens", "r03-g09-cx-two-modes", "r03-g09-cx-long-petal",
            "r03-g09-cx-swept-shard", "pw-still", "pw-ring", "pw-trio", "r03-g09-fx-small", "r03-g09-fx-small",
            "r03-g09-cx-swept-shard", "r03-g09-cx-one-lens", "r03-g09-cx-one-lens", "r03-g09-cx-two-lenses",
        ]
        #expect(fixtureIDs == expected)
        let small: [Level] = try X.smallLevels()
        #expect(small.count == 22)
        #expect(small.count >= 20)
        #expect(X.notes.count == X.ids.count)
        var seen: Set<String> = []
        var lensCounts: Set<Int> = []
        var fixedLens: Int = 0
        var sharded: Int = 0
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
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            lensCounts.insert(level.lenses.count)
            var hasFixed: Bool = false
            for lens in level.lenses where !lens.isAdjustable { hasFixed = true }
            if hasFixed { fixedLens += 1 }
            if !level.shards.isEmpty { sharded += 1 }
            let brute: X.Brute = X.brute(level, start: level.startSetting)
            if brute.count == 0 { unsolvable += 1 }
            if brute.count == 1 { unique += 1 }
            if brute.count >= 2 { several += 1 }
            if brute.target != nil && brute.cost == 0 { trivial += 1 }
        }
        #expect(lensCounts == [1, 2, 3])
        #expect(fixedLens >= 4)
        #expect(sharded >= 8)
        #expect(unsolvable == 4)
        #expect(unique == 9)
        #expect(several == 9)
        #expect(trivial == 3)
    }

    @Test func smallLevelsShowTheirClass() throws {
        // Each level's suffix names the property it was chosen for; every check here is derived from the brute force.
        for level in try X.smallLevels() {
            let start: PolarSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let sizes: [Int] = X.domainSizes(level)
            let variables: [PolarVariable] = Rim.variables(level)
            let from: [Int] = X.indices(level, start)
            let label: String = level.id
            if label.hasSuffix("root-dead") {
                #expect(Rim.firstViolation(level, prefix: []) != nil, "\(label)")
                #expect(brute.count == 0, "\(label)")
            } else if label.hasSuffix("none") {
                #expect(Rim.firstViolation(level, prefix: []) == nil, "\(label)")
                #expect(brute.count == 0, "\(label)")
            } else if label.hasSuffix("trivial") {
                #expect(Rim.physicalJudge(level, start) == .solved, "\(label)")
                #expect(brute.target == start && brute.cost == 0, "\(label)")
            } else if label.hasSuffix("no-contrast") {
                #expect(brute.count == level.settingCount, "\(label)")
                #expect(brute.target == start, "\(label)")
                #expect(X.expectedContrast(level, target: start) == nil, "\(label)")
                #expect(variables == [X.v(0, .amplitude)], "\(label)")
                #expect(level.lenses.count == 1 && level.lenses[0].petals == 1, "\(label)")
            } else if label.hasSuffix("twist-half") || label.hasSuffix("list-half") || label.hasSuffix("back-wrap") {
                guard brute.target != nil else {
                    Issue.record("\(label): no solution")
                    continue
                }
                var found: Bool = false
                for index in 0..<variables.count {
                    let n: Int = sizes[index]
                    let a: Int = from[index]
                    let b: Int = brute.vector[index]
                    let isTwist: Bool = variables[index].dial == .twist
                    let forward: Int = RingTurns.wrapped(b - a, count: n)
                    let plan: (delta: Int, count: Int) = RingTurns.plan(from: a, to: b, count: n)
                    if label.hasSuffix("twist-half") && isTwist && forward == 12 {
                        found = found || (plan.delta == 1 && plan.count == 12)
                    }
                    if label.hasSuffix("list-half") && !isTwist && n % 2 == 0 && forward == n / 2 {
                        found = found || (plan.delta == 1 && plan.count == n / 2)
                    }
                    if label.hasSuffix("back-wrap") && b > a && plan.delta == -1 { found = true }
                }
                #expect(found, "\(label)")
            } else if label.hasSuffix("changed-tie") || label.hasSuffix("vector-tie") {
                var tied: Bool = false
                for vector in brute.solutions where vector != brute.vector {
                    let c: (steps: Int, changed: Int) = X.cost(sizes, from: from, to: vector)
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
            } else if label.hasSuffix("swap") {
                // Two equal lenses: the solving rim is reached with their petal counts in either order.
                #expect(brute.count == 2, "\(label)")
                guard let target = brute.target else { continue }
                let swapped: PolarSetting = X.board([target.petals[1], target.petals[0]], target.amplitudes,
                                                    target.twists)
                #expect(swapped != target, "\(label)")
                #expect(Rim.physicalJudge(level, swapped) == .solved, "\(label)")
            } else {
                Issue.record("\(label): unknown class")
            }
        }
    }

    // MARK: The board rule (FR-R03G0902-007)

    /// Settings that are not boards of `level`: one entry too few or too many in each of the three lists, a moved
    /// fixed twist, twists 24 and −1, and every petal count of 0 … 7 and amplitude of 0 … 5 outside a lens's list.
    static func nonBoards(_ level: Level) -> [PolarSetting] {
        let start: PolarSetting = level.startSetting
        var probes: [PolarSetting] = []
        probes.append(X.board(Array(start.petals.dropLast()), start.amplitudes, start.twists))
        probes.append(X.board(start.petals + [1], start.amplitudes, start.twists))
        probes.append(X.board(start.petals, Array(start.amplitudes.dropLast()), start.twists))
        probes.append(X.board(start.petals, start.amplitudes + [1], start.twists))
        probes.append(X.board(start.petals, start.amplitudes, Array(start.twists.dropLast())))
        probes.append(X.board(start.petals, start.amplitudes, start.twists + [0]))
        probes.append(X.board([], [], []))
        for index in 0..<level.lenses.count {
            let lens: Level.Lens = level.lenses[index]
            if !lens.twistAdjustable {
                var moved: PolarSetting = start
                moved.twists[index] = (lens.twist + 1) % 24
                probes.append(moved)
            }
            for twist in [24, -1] {
                var outside: PolarSetting = start
                outside.twists[index] = twist
                probes.append(outside)
            }
            for petals in 0...7 where !lens.allowedPetals.contains(petals) {
                var outside: PolarSetting = start
                outside.petals[index] = petals
                probes.append(outside)
            }
            for amplitude in 0...5 where !lens.allowedAmplitudes.contains(amplitude) {
                var outside: PolarSetting = start
                outside.amplitudes[index] = amplitude
                probes.append(outside)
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
            }
        }
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g09-fx-small: lens 0 petals of 2, 3, 4, amplitude of 1, 2, 3, twist turning; lens 1 fixed (1, 1, 23).
        let small: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(puzzle.isBoard(X.board([4, 1], [2, 1], [10, 23])))       // the start
        #expect(puzzle.isBoard(X.board([3, 1], [1, 1], [9, 23])))        // the solution
        #expect(puzzle.isBoard(X.board([2, 1], [3, 1], [0, 23])))
        #expect(puzzle.isBoard(X.board([4, 1], [3, 1], [23, 23])))
        #expect(!puzzle.isBoard(X.board([4, 1], [2, 1], [10, 22])))      // fixed twist moved
        #expect(!puzzle.isBoard(X.board([4, 1], [2, 1], [24, 23])))      // twist 24
        #expect(!puzzle.isBoard(X.board([4, 1], [2, 1], [-1, 23])))      // twist −1
        #expect(!puzzle.isBoard(X.board([5, 1], [2, 1], [10, 23])))      // petals 5 not in 2, 3, 4
        #expect(!puzzle.isBoard(X.board([4, 2], [2, 1], [10, 23])))      // lens 1's one petal count moved
        #expect(!puzzle.isBoard(X.board([4, 1], [4, 1], [10, 23])))      // amplitude 4 not in 1, 2, 3
        #expect(!puzzle.isBoard(X.board([4, 1], [2, 2], [10, 23])))      // lens 1's one amplitude moved
        #expect(!puzzle.isBoard(X.board([4], [2, 1], [10, 23])))         // one petal entry for two lenses
        #expect(!puzzle.isBoard(X.board([4, 1], [2, 1, 1], [10, 23])))   // three amplitude entries
        #expect(!puzzle.isBoard(X.board([4, 1], [2, 1], [10])))          // one twist entry
    }

    // MARK: Witness against the brute force (FR-R03G0902-001 … 004, SC-R03G0902-001)

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try X.allLevels() {
            let start: PolarSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let result: PolarSolverResult = try Solver.solve(level)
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
            if let contrast = w.contrast {
                let puzzle: Puzzle = Puzzle(level: level)
                let next: PolarSetting? = puzzle.apply(contrast.move, to: target)
                #expect(next.map { Rim.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    @Test func smallLevelsMatchTheModelNotes() throws {
        for note in X.notes {
            let level: Level = try X.small(note.id)
            let result: PolarSolverResult = try Solver.solve(level)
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
            let result: PolarSolverResult = try Solver.solve(level)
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
        // Σ over the variables of `RingTurns.distance` on the domain indices equals `dialSteps` for every witness, in
        // both directions (the brute force checks it on every setting as well).
        for level in try X.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let sizes: [Int] = X.domainSizes(level)
            let from: [Int] = X.indices(level, level.startSetting)
            let to: [Int] = X.indices(level, w.target)
            let forward: (steps: Int, changed: Int) = X.cost(sizes, from: from, to: to)
            let backward: (steps: Int, changed: Int) = X.cost(sizes, from: to, to: from)
            #expect(Rim.dialSteps(level, from: level.startSetting, to: w.target) == forward.steps, "\(level.id)")
            #expect(Rim.dialSteps(level, from: w.target, to: level.startSetting) == backward.steps, "\(level.id)")
            #expect(forward.steps == w.moveCount, "\(level.id)")
            #expect(forward.changed == w.changedVariables, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOneInTheClarifiedOrder() throws {
        // FR-R03G0902-004: each move is accepted by the puzzle from the setting before it, the last setting is the
        // target, and the moves run variable by variable in `variables` order with one direction per variable.
        for level in try X.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let variables: [PolarVariable] = Rim.variables(level)
            var state: PolarSetting = level.startSetting
            var accepted: Int = 0
            var lastPosition: Int = -1
            var lastDirection: Int = 0
            for move in w.moves {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id): \(move.variable.controlID) \(move.direction) refused")
                    break
                }
                state = next
                accepted += 1
                guard let position = variables.firstIndex(of: move.variable) else {
                    Issue.record("\(level.id): \(move.variable.controlID) is no variable")
                    break
                }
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
        var levels: [Level] = [try F.fxSmall()]
        for level in try X.allLevels() {
            if let count = X.settingCount(level), count <= Self.startLimit { levels.append(level) }
        }
        #expect(levels.count >= 6)
        for level in levels {
            for start in X.settings(level) {
                let brute: X.Brute = X.brute(level, start: start)
                let result: PolarSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.line)"
                guard let target = brute.target else {
                    #expect(Self.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(Self.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(label)")
                let w: PolarWitness? = Self.witness(result)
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
            let first: PolarSolverResult = try Solver.solve(level)
            let second: PolarSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes (acceptance scenario 1, counterexamples 1 … 3)

    @Test func acceptanceScenarioOneGivesThreeSteps() throws {
        // r03-g09-fx-small: lens 0 at petals 4 (index 2 of 2, 3, 4), amplitude 2 (index 1 of 1, 2, 3), twist 10. The
        // only solution is petals 3, amplitude 1, twist 9: lens0.petals −1, lens0.amplitude −1, lens0.twist −1.
        let solution: PolarSetting = X.board([3, 1], [1, 1], [9, 23])
        let expectedMoves: [Move] = [X.m(0, .petals, -1), X.m(0, .amplitude, -1), X.m(0, .twist, -1)]
        for level in [try F.fxSmall(), try Counter.small()] {
            #expect(Rim.variables(level) == [X.v(0, .petals), X.v(0, .amplitude), X.v(0, .twist)], "\(level.id)")
            let result: PolarSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved", "\(level.id)")
            let w: PolarWitness? = Self.witness(result)
            #expect(w?.target == solution, "\(level.id)")
            #expect(w?.moves == expectedMoves, "\(level.id)")
            #expect(w?.moveCount == 3, "\(level.id)")
            #expect(w?.changedVariables == 3, "\(level.id)")
            #expect(w?.solutionCount == 1, "\(level.id)")
            #expect(w?.isUnique == true, "\(level.id)")
            #expect(w?.contradictsFlag == false, "\(level.id)")
            #expect(w?.certificate?.solutions == [[1, 0, 9]], "\(level.id)")
            // The first move from the solution, lens0.petals +1 (petals 4), misses gate 0 (spoke 3).
            #expect(w?.contrast == PolarContrast(move: X.m(0, .petals, 1), reason: .gateMissed(gate: 0)), "\(level.id)")
            // No node is pruned before the full depth (lens 0 is undecided until its twist is set): 1 + 3 + 9 + 216.
            #expect(w?.work == 229, "\(level.id)")
            #expect(w?.work == Self.plainNodes(level), "\(level.id)")
            #expect(X.replay(level, from: level.startSetting, expectedMoves) == solution, "\(level.id)")
        }
    }

    @Test func singleLensIsUnsolvableWithACertificate() throws {
        // Counterexample 1 (r03-g09-cx-single-lens, certifiedImpossible): a 2-petal lens has its crests 12 spokes
        // apart or none, so none of the 48 settings reaches gates 150° apart; the certificate is accepted with count 0.
        let level: Level = try F.cxSingleLens()
        #expect(level.certifiedImpossible)
        #expect(level.settingCount == 48)
        let result: PolarSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "unsolvable")
        guard let certificate = Self.certificate(result) else {
            Issue.record("no certificate")
            return
        }
        #expect(certificate.domainSizes == [2, 24])
        #expect(certificate.solutions.isEmpty)
        #expect(try Self.checkedCount(level, certificate) == 0)
        // The unflagged disk gives the same result: the search judges physically.
        #expect(try Solver.solve(try Counter.oneLens()) == result)
        #expect(try Solver.solve(try Counter.oneLens(certifiedImpossible: true)) == result)
    }

    @Test func twoModesIsUniqueThreeStepsAway() throws {
        // Counterexample 1 with the second lens (petals 1, amplitude 1, twist turning from 0): the first lens stays at
        // its start and the new lens turns to twist 3 (lens1.twist +1 three times).
        for level in [try F.cxTwoModes(), try Counter.oneLens(secondLens: true)] {
            #expect(Rim.variables(level) == [X.v(0, .amplitude), X.v(0, .twist), X.v(1, .twist)], "\(level.id)")
            let result: PolarSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved", "\(level.id)")
            let w: PolarWitness? = Self.witness(result)
            #expect(w?.target == X.board([2, 1], [1, 1], [0, 3]), "\(level.id)")
            #expect(w?.moves == [X.m(1, .twist, 1), X.m(1, .twist, 1), X.m(1, .twist, 1)], "\(level.id)")
            #expect(w?.moveCount == 3, "\(level.id)")
            #expect(w?.changedVariables == 1, "\(level.id)")
            #expect(w?.solutionCount == 1, "\(level.id)")
            #expect(w?.isUnique == true, "\(level.id)")
            #expect(w?.certificate?.solutions == [[0, 0, 3]], "\(level.id)")
        }
    }

    @Test func longPetalStartIsNotTrivial() throws {
        // Counterexample 2: from the board lens 0 = (3, 2, 9) the crests lie at the gate spokes 3, 11, 19 but gate 0's
        // radius is 112, outside 94 … 98. The solve from that board, and the levels that start there, give the
        // fixture's target, 1 step away: lens0.amplitude −1.
        let small: Level = try F.fxSmall()
        let board: PolarSetting = X.board([3, 1], [2, 1], [9, 23])
        #expect(Rim.physicalJudge(small, board) == .crestOutsideWindow(gate: 0, radius: 112))
        let results: [PolarSolverResult] = [
            try Solver.solve(small, start: board), try Solver.solve(try F.cxLongPetal()),
            try Solver.solve(try Counter.small(petals: 3, amplitude: 2, twist: 9)),
        ]
        for result in results {
            #expect(Self.kind(result) == "solved")
            #expect(Self.kind(result) != "trivial")
            let w: PolarWitness? = Self.witness(result)
            #expect(w?.target == X.board([3, 1], [1, 1], [9, 23]))
            #expect(w?.moves == [X.m(0, .amplitude, -1)])
            #expect(w?.moveCount == 1)
            #expect(w?.changedVariables == 1)
            #expect(w?.solutionCount == 1)
        }
    }

    @Test func sweptShardIsUnsolvable() throws {
        // Counterexample 3: the second shard (sector 1, 88 … 92) lies between spoke radii 86 and 94 at fx-small's
        // solution, so a spoke-only test would pass it; none of the 216 settings solves and the certificate proves it.
        for level in [try F.cxSweptShard(), try Counter.small(sweptShard: true)] {
            #expect(level.settingCount == 216, "\(level.id)")
            let fixtureSolution: PolarSetting = X.board([3, 1], [1, 1], [9, 23])
            #expect(Rim.physicalJudge(level, fixtureSolution) == .shardCrossed(shard: 1, low: 86, high: 94))
            let result: PolarSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "unsolvable", "\(level.id)")
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.solutions.isEmpty, "\(level.id)")
            #expect(try Self.checkedCount(level, certificate) == 0, "\(level.id)")
        }
    }

    // MARK: Pruning against plain enumeration (SC-R03G0902-002)

    @Test func pruningEqualsPlainEnumeration() throws {
        for level in try X.allLevels() {
            let pruned: PolarSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                             checkAtFullDepth: false)
            let plain: PolarSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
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

    @Test func unreachableGateIsOneDeadEndAtTheRoot() throws {
        // The root-dead levels: a gate's window lies beyond base ± 16 · Σ largest amplitude, so the root is the one
        // dead end covering every setting (work 1); plain enumeration refutes every full setting instead.
        for id in ["pw-s01-root-dead", "pw-s02-root-dead"] {
            let level: Level = try X.small(id)
            guard let constraint = Rim.firstViolation(level, prefix: []) else {
                Issue.record("\(id): the root is not a dead end")
                continue
            }
            #expect(constraint < level.gates.count, "\(id)")
            let expected: ProductRefutation = ProductRefutation(domainSizes: X.domainSizes(level),
                                                                entries: [.deadEnd(prefix: [], constraint: constraint)])
            #expect(try Solver.solve(level) == .unsolvable(work: 1, certificate: expected), "\(id)")
            #expect(try Self.checkedCount(level, expected) == 0, "\(id)")
            let plain: PolarSolverResult = try Solver.solve(level, start: nil, budget: 10_000, checkAtFullDepth: true)
            #expect(Self.kind(plain) == "unsolvable", "\(id)")
            #expect(Self.work(plain) == Self.plainNodes(level), "\(id)")
            #expect(Self.certificate(plain)?.entries.count == level.settingCount, "\(id)")
        }
    }

    // MARK: Budget, trivial starts and no adjustable dial (SC-R03G0902-003)

    @Test func budgetIsHonoured() throws {
        // A level needing `need` nodes gives undecided(work: budget) for every budget below `need`, never a verdict,
        // and its result from `need` up.
        let levels: [Level] = [try F.fxSmall(), try F.cxSweptShard(), try F.cxTwoModes()]
        for level in levels {
            let ample: PolarSolverResult = try Solver.solve(level)
            let need: Int = Self.work(ample)
            #expect(need > 16, "\(level.id)")
            #expect(Self.kind(ample) != "undecided", "\(level.id)")
            for budget in 1...16 {
                #expect(try Solver.solve(level, budget: budget) == .undecided(work: budget), "\(level.id) \(budget)")
            }
            #expect(try Solver.solve(level, budget: need - 1) == .undecided(work: need - 1), "\(level.id)")
            #expect(try Solver.solve(level, budget: need) == ample, "\(level.id)")
            #expect(try Solver.solve(level, budget: Solver.maxBudget) == ample, "\(level.id)")
            let plain: PolarSolverResult = try Solver.solve(level, start: nil, budget: 16, checkAtFullDepth: true)
            #expect(plain == .undecided(work: 16), "\(level.id)")
        }
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g09-fx-small from its only solving setting: trivial, 0 moves, unique, the same certificate.
        let small: Level = try F.fxSmall()
        let solution: PolarSetting = X.board([3, 1], [1, 1], [9, 23])
        let result: PolarSolverResult = try Solver.solve(small, start: solution)
        #expect(Self.kind(result) == "trivial")
        let w: PolarWitness? = Self.witness(result)
        #expect(w?.target == solution)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedVariables == 0)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[1, 0, 9]])
        #expect(w?.contrast == X.expectedContrast(small, target: solution))
        // pw-s21-no-contrast (SC-R03G0902-005): every amplitude of the one-petal lens solves, so no step breaks it.
        let everywhere: Level = try X.small("pw-s21-no-contrast")
        let openResult: PolarSolverResult = try Solver.solve(everywhere)
        #expect(Self.kind(openResult) == "trivial")
        #expect(Self.witness(openResult)?.moveCount == 0)
        #expect(Self.witness(openResult)?.solutionCount == everywhere.settingCount)
        #expect(Self.witness(openResult)?.isUnique == false)
        #expect(Self.witness(openResult)?.contrast == nil)
    }

    @Test func levelWithoutAdjustableDialIsDecidedAtOneNode() throws {
        // pw-still: no variable and its one setting solves: trivial at the root (work 1), no contrast (no move).
        let still: Level = try F.still()
        #expect(Rim.variables(still).isEmpty)
        let solved: PolarSolverResult = try Solver.solve(still)
        #expect(Self.kind(solved) == "trivial")
        #expect(Self.witness(solved)?.moveCount == 0)
        #expect(Self.witness(solved)?.work == 1)
        #expect(Self.witness(solved)?.solutionCount == 1)
        #expect(Self.witness(solved)?.contrast == nil)
        #expect(Self.witness(solved)?.certificate == ProductRefutation(domainSizes: [], entries: [.solution([])]))
        // The same disk with a window its one crest (radius 116) misses: unsolvable at the root, one dead end.
        let lens: Level.Lens = F.lens(1, [1], 1, [1], 0, turns: false)
        let dead: Level = try Level(id: "pw-still-dead", base: 100, lenses: [lens], gates: [F.gate(0, 200, 210)],
                                    shards: [], budget: 1)
        #expect(Rim.physicalJudge(dead, dead.startSetting) == .crestOutsideWindow(gate: 0, radius: 116))
        #expect(Rim.firstViolation(dead, prefix: []) == 0)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(try Solver.solve(dead) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(dead, expected) == 0)
    }

    // MARK: Refusals (FR-R03G0902-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        var starts: [PolarSetting?] = [nil, nil, nil]
        var budgets: [Int] = [0, -1, Solver.maxBudget + 1]
        var errors: [PolarSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        let badStarts: [PolarSetting] = [
            X.board([4], [2, 1], [10, 23]),             // one petal entry for two lenses (wrong shape)
            X.board([4, 1], [2, 1, 1], [10, 23]),       // three amplitude entries (wrong shape)
            X.board([4, 1], [2, 1], [10]),              // one twist entry (wrong shape)
            X.board([], [], []),                        // nothing (wrong shape)
            X.board([4, 1], [2, 1], [24, 23]),          // twist 24
            X.board([4, 1], [2, 1], [-1, 23]),          // twist −1
            X.board([4, 1], [2, 1], [10, 22]),          // fixed twist moved
            X.board([5, 1], [2, 1], [10, 23]),          // petals outside 2, 3, 4
            X.board([4, 1], [4, 1], [10, 23]),          // amplitude outside 1, 2, 3
            X.board([4, 2], [2, 1], [10, 23]),          // lens 1's one petal count moved
        ]
        for start in badStarts {
            starts.append(start)
            budgets.append(100)
            errors.append(.start("board"))
        }
        #expect(errors.count >= 4)
        for index in 0..<errors.count {
            let error: PolarSolverError? = Self.refusal(small, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g09.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: X.board([4], [2, 1], [10, 23]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: X.board([4, 1], [2, 1], [24, 23]), budget: Solver.maxBudget + 1)
                == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: X.board([2, 1], [3, 1], [0, 23]), budget: 1) == nil)
        #expect(Self.refusal(small, start: small.startSetting, budget: 100) == nil)
    }

    // MARK: The impossibility flag (research W12)

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        // fx-small's disk flagged certifiedImpossible (pw-base): the physical search still finds the witness, and
        // the witness says it contradicts the flag, from the start (solved) and from the solution (trivial).
        let flagged: Level = try F.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible)
        let solution: PolarSetting = X.board([3, 1], [1, 1], [9, 23])
        let solved: PolarSolverResult = try Solver.solve(flagged)
        #expect(Self.kind(solved) == "solved")
        #expect(Self.witness(solved)?.contradictsFlag == true)
        #expect(Self.witness(solved)?.target == solution)
        let trivial: PolarSolverResult = try Solver.solve(flagged, start: solution)
        #expect(Self.kind(trivial) == "trivial")
        #expect(Self.witness(trivial)?.contradictsFlag == true)
        // The same disk unflagged, and every unflagged level with a witness, gives false.
        #expect(Self.witness(try Solver.solve(try F.base()))?.contradictsFlag == false)
        for level in try X.allLevels() where !level.certifiedImpossible {
            if let w = Self.witness(try Solver.solve(level)) {
                #expect(w.contradictsFlag == false, "\(level.id)")
            }
        }
        // A flagged level with no solving setting is unsolvable: the flag is honest and nothing contradicts it.
        #expect(Self.kind(try Solver.solve(try F.cxSingleLens())) == "unsolvable")
    }
}
