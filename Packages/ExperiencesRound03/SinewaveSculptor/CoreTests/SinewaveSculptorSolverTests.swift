// SinewaveSculptorSolverTests — feature R03-G11-02 T-R03G1102-006 (agent D) (FR-R03G1102-001 … 004, 011;
// SC-R03G1102-001 … 003, 008; clarifications 3 and 4; spec §Model predictions, §Counterexamples 1 … 3 and the fourth
// case, §Edge Cases; contracts/sinewave-sculptor-solver.md). The solver against one in-test brute force
// (`SculptorSolverFixtures.brute`) over every domain index vector of `SinewaveSculptorLoop.variables` (odometer order,
// the last variable fastest), each vector turned into a setting by `SinewaveSculptorLoop.setting(_:values:)` and judged
// with `physicalJudge == .solved` only, costed by `SinewaveSculptorLoop.dialSteps` from the start (checked against Σ of
// the ring distance of a phase and the line distance of an amplitude on the domain indices, on every setting), ties by
// the changed variables, then by the first vector met (the lexicographically least). Every R03-G11-01 fixture with at
// most 4,096 settings (all but ss-six), the four counterexample levels (r03-g11-cx-nowrap, -cx-edge-cut, -cx-blocked
// and a level without an adjustable dial that fails at the root) and the 19 small levels sf-01 … sf-19 give the same
// result kind, target, move count, changed variables and solution count; the moves follow clarification 4 (variables
// order; a phase by `RingTurns.plan`, +1 on a tie; an amplitude all +1 or all −1 along its line) and are accepted one
// by one by `SinewaveSculptorPuzzle.apply` from the start, ending at the target. `isBoard` accepts every start and
// every brute-forced setting and refuses a wrong count of harmonics, a moved fixed dial and an amplitude or phase
// outside its list; the pruning search equals plain enumeration (the internal `checkAtFullDepth` variant, whose work is
// 1 + Π₁ + Π₂ + …); budgets below the need give `undecided(work: budget)`; a solved start gives `trivial` with 0 moves;
// a level without an adjustable dial is decided after 1 node; refusals carry "r3-g11.solver", the budget checked
// first; `contradictsFlag` is true exactly for a witness on a `certifiedImpossible` level.
//
// Expected values: the §Model predictions table (verdict, steps, solutions, work, certificate entries) for the ten
// fixed levels, the counterexamples' results, work and certificates, and the notes of the 19 small levels (result,
// solutions, steps, changed variables, pruned and plain work, certificate entries, best vector, target, domain sizes,
// start indices, moves, contrast and the count of settings only an edge rejects) all come from the independent exact
// model of the R03-G11-01 rules and the shared search (scratchpad g1102/model, 2026-12-25: report.md,
// solver_fixtures.json, counterexamples.out), which reproduces every R03-G11-01 pin. The 19 small levels (2 … 216
// settings) were drawn by that model from a seeded pool and transcribed field for field. Every other expectation is
// derived from the brute force. The replay tests (SinewaveSculptorReplayTests) reuse ``SculptorSolverFixtures``.
// Explicit types, plain loops, fixed values; no random source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

/// The shared solver-test fixtures: the brute force, the move builders, the setting enumeration, the counterexample
/// levels and the small levels with the independent model's notes. Internal so that the replay tests reuse them.
enum SculptorSolverFixtures {
    typealias Level = SinewaveSculptorLevel
    typealias E = SinewaveSculptorError
    typealias F = SculptorFixtures
    typealias Loop = SinewaveSculptorLoop
    typealias Puzzle = SinewaveSculptorPuzzle
    typealias Move = SinewaveSculptorPuzzle.Move

    /// The most settings a brute-forced level may have: 4,096.
    static let settingLimit: Int = 4_096

    // MARK: Moves, dials and settings

    /// The puzzle move of harmonic `harmonic`'s amplitude dial by `direction` (+1 or −1).
    static func amp(_ harmonic: Int, _ direction: Int) -> Move {
        Move(dial: .amplitude(harmonic: harmonic), direction: direction)
    }

    /// The puzzle move of harmonic `harmonic`'s phase dial by `direction` (+1 or −1).
    static func phase(_ harmonic: Int, _ direction: Int) -> Move {
        Move(dial: .phase(harmonic: harmonic), direction: direction)
    }

    /// The setting of amplitudes `amplitudes` and phases `phases`.
    static func board(_ amplitudes: [Int], _ phases: [Int]) -> LoopSetting {
        LoopSetting(amplitudes: amplitudes, phases: phases)
    }

    /// The model's text of a move: the control id, a space and "+1" or "-1" (for example "harmonic1.amplitude +1").
    static func text(_ move: Move) -> String {
        let sign: String = move.direction > 0 ? "+" : ""
        return move.dial.controlID + " " + sign + String(move.direction)
    }

    /// The model's text of a contrast: the move's text, " -> " and the reason's canonical text; nil for none.
    static func contrastText(_ contrast: SculptorContrast?) -> String? {
        guard let contrast = contrast else { return nil }
        return text(contrast.move) + " -> " + contrast.reason.canonicalText
    }

    /// Whether `dial` wraps (a phase, on the ring of its allowed list); an amplitude stops at its ends.
    static func wraps(_ dial: LoopDial) -> Bool {
        switch dial {
        case .phase: return true
        case .amplitude: return false
        }
    }

    /// The domain size of each variable, in `variables` order (the certificate's domain sizes).
    static func domainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in Loop.variables(level) { result.append(Loop.domain(level, dial).count) }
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

    /// The setting of a full domain index vector (`SinewaveSculptorLoop.setting`; fixed dials at their start).
    static func setting(_ level: Level, values: [Int]) -> LoopSetting {
        guard let result = Loop.setting(level, values: values) else {
            preconditionFailure("\(level.id): \(values) is not a full domain index vector")
        }
        return result
    }

    /// Every setting of `level` in odometer order.
    static func settings(_ level: Level) -> [LoopSetting] {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var result: [LoopSetting] = []
        for index in 0..<total { result.append(setting(level, values: values(level, index: index))) }
        return result
    }

    /// The value of `dial` in `board`.
    static func value(_ dial: LoopDial, in board: LoopSetting) -> Int {
        switch dial {
        case let .amplitude(harmonic): return board.amplitudes[harmonic]
        case let .phase(harmonic): return board.phases[harmonic]
        }
    }

    /// The domain index of each variable's value in `board` (a board of the level).
    static func indices(_ level: Level, _ board: LoopSetting) -> [Int] {
        var result: [Int] = []
        for dial in Loop.variables(level) {
            let options: [Int] = Loop.domain(level, dial)
            guard let position = options.firstIndex(of: value(dial, in: board)) else {
                preconditionFailure("\(level.id): \(board.line) is not a board")
            }
            result.append(position)
        }
        return result
    }

    /// The step count and changed variables from start indices `from` to the vector `to`: per variable
    /// `RingTurns.distance` for a phase and |to − from| for an amplitude (equal to `dialSteps`, checked by
    /// ``brute(_:start:)``). With `ringAmplitudes` the amplitudes are costed as rings too (the wrong rule the
    /// counterexamples expose).
    static func cost(_ level: Level, from: [Int], to: [Int],
                     ringAmplitudes: Bool = false) -> (steps: Int, changed: Int) {
        let variables: [LoopDial] = Loop.variables(level)
        let sizes: [Int] = domainSizes(level)
        var steps: Int = 0
        var changed: Int = 0
        for index in 0..<variables.count {
            if wraps(variables[index]) || ringAmplitudes {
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
        let target: LoopSetting?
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
    static func brute(_ level: Level, start: LoopSetting) -> Brute {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        let origin: [Int] = indices(level, start)
        var target: LoopSetting? = nil
        var vector: [Int] = []
        var bestCost: Int = 0
        var bestChanged: Int = 0
        var solutions: [[Int]] = []
        for index in 0..<total {
            let candidate: [Int] = values(level, index: index)
            let board: LoopSetting = setting(level, values: candidate)
            let summed: (steps: Int, changed: Int) = cost(level, from: origin, to: candidate)
            let steps: Int? = Loop.dialSteps(level, from: start, to: board)
            #expect(steps == summed.steps, "\(level.id) \(candidate)")
            #expect(Loop.dialSteps(level, from: board, to: start) == summed.steps, "\(level.id) \(candidate)")
            guard Loop.physicalJudge(level, board) == .solved else { continue }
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

    /// The moves of clarification 4 from `start` to `target`: variable by variable in `variables` order; a phase by
    /// `RingTurns.plan` on the domain indices, its delta repeated its count (+1 on a tie); an amplitude +1 repeated
    /// when the target index is larger, −1 repeated when smaller.
    static func expectedMoves(_ level: Level, from start: LoopSetting, to target: LoopSetting) -> [Move] {
        let variables: [LoopDial] = Loop.variables(level)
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
    /// solve physically, with that judgement; nil when every accepted move still solves (or there is no move).
    static func expectedContrast(_ level: Level, target: LoopSetting) -> SculptorContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: LoopJudgement = Loop.physicalJudge(level, next)
            if judgement != .solved { return SculptorContrast(move: move, reason: judgement) }
        }
        return nil
    }

    /// The moves applied one by one through `SinewaveSculptorPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: LoopSetting, _ moves: [Move]) -> LoopSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: LoopSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    /// Whether some sample of `board` lies inside some void (bounds included).
    static func sampleInVoid(_ level: Level, _ board: LoopSetting) -> Bool {
        let points: [LoopPoint] = Loop.samples(level, board)
        for void in level.voids {
            for point in points where point.x >= void.xLo && point.x <= void.xHi && point.y >= void.yLo
                && point.y <= void.yHi {
                return true
            }
        }
        return false
    }

    /// The settings that meet the windows and touch a void only along an edge (no sample inside a void): the
    /// settings a sample-only judgement would wrongly accept.
    static func edgeOnlyCount(_ level: Level) -> Int {
        var count: Int = 0
        for board in settings(level) {
            guard case .voidTouched = Loop.physicalJudge(level, board) else { continue }
            if !sampleInVoid(level, board) { count += 1 }
        }
        return count
    }

    // MARK: Level building

    /// The harmonic of `frequency` starting at `amplitude` over `amplitudes` and at `phase` over `phases`.
    static func harmonic(_ frequency: Int, _ amplitude: Int, _ amplitudes: [Int], _ phase: Int,
                         _ phases: [Int]) -> Level.Harmonic {
        F.harmonic(frequency, amplitude, amplitudes, phase, phases)
    }

    /// The box `xLo` … `xHi` × `yLo` … `yHi`.
    static func box(_ xLo: Int, _ xHi: Int, _ yLo: Int, _ yHi: Int) -> Level.Box {
        F.box(xLo, xHi, yLo, yHi)
    }

    /// A level through the level initializer.
    static func make(_ id: String, _ harmonics: [Level.Harmonic], _ windows: [Level.Box], _ voids: [Level.Box],
                     budget: Int, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(id: id, harmonics: harmonics, windows: windows, voids: voids, budget: budget,
                  certifiedImpossible: certifiedImpossible)
    }

    // MARK: Counterexample levels (spec §Counterexamples)

    /// The two harmonics of the counterexamples: frequency 1 fixed at amplitude 6 and phase 0; frequency −1 over
    /// amplitudes 0 … 4 (start 0) and `phases` (start 0). At phase 0 the loop is the ellipse x = 32(6 + a) cos,
    /// y = 32(6 − a) sin.
    static func ellipseHarmonics(_ phases: [Int]) -> [Level.Harmonic] {
        [harmonic(1, 6, [6], 0, [0]), harmonic(-1, 0, [0, 1, 2, 3, 4], 0, phases)]
    }

    /// r03-g11-cx-nowrap (counterexample 2, 5 settings): one window x 250 … 330, y −4 … 4, one void x −4 … 4,
    /// y 90 … 100, budget 6. Amplitudes 2 and 4 solve; amplitude 3 puts sample 6 at (0, 96) inside the void.
    static func cxNowrap() throws(E) -> Level {
        try make("r03-g11-cx-nowrap", ellipseHarmonics([0]), [box(250, 330, -4, 4)], [box(-4, 4, 90, 100)],
                 budget: 6)
    }

    /// r03-g11-cx-edge-cut (counterexample 3, 10 settings): phases 0, 12 on the second harmonic, one window
    /// x 224 … 256, y −4 … 4, one void x 219 … 222, y 18 … 22, budget 6. At amplitude 1, phase 0, edge 0 from (224, 0)
    /// to (217, 40) passes (220.5, 20) inside the void although no sample does.
    static func cxEdgeCut() throws(E) -> Level {
        try make("r03-g11-cx-edge-cut", ellipseHarmonics([0, 12]), [box(224, 256, -4, 4)], [box(219, 222, 18, 22)],
                 budget: 6)
    }

    /// r03-g11-cx-blocked (the fourth case, 10 settings, `certifiedImpossible`): r03-g11-cx-edge-cut with a second
    /// void x 251 … 253, y 14 … 18 that cuts edge 0 at amplitude 2; only amplitudes 1 and 2 meet the window.
    static func cxBlocked() throws(E) -> Level {
        try make("r03-g11-cx-blocked", ellipseHarmonics([0, 12]), [box(224, 256, -4, 4)],
                 [box(219, 222, 18, 22), box(251, 253, 14, 18)], budget: 6, certifiedImpossible: true)
    }

    /// ss-still-dead: ss-still's one fixed harmonic (sample 0 at (128, 0)) with a point window at (300, 0) it never
    /// meets, budget 1. No variable; the root is the full setting and reads missedWindow(0).
    static func stillDead() throws(E) -> Level {
        try make("ss-still-dead", [harmonic(1, 4, [4], 0, [0])], [box(300, 300, 0, 0)], [], budget: 1)
    }

    /// r03-g11-fx-flagged: r03-g11-fx-small flagged `certifiedImpossible` (its one solution makes the flag false).
    static func flaggedSmall() throws(E) -> Level {
        try make("r03-g11-fx-flagged", F.smallHarmonics, F.smallWindows, [F.smallVoid], budget: 6,
                 certifiedImpossible: true)
    }

    /// The R03-G11-01 fixtures with at most ``settingLimit`` settings (every fixture but ss-six).
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where settingCount(level) != nil { result.append(level) }
        return result
    }

    /// The counterexample levels of this feature: r03-g11-cx-nowrap, -cx-edge-cut, -cx-blocked and ss-still-dead.
    static func counterexamples() throws -> [Level] {
        [try cxNowrap(), try cxEdgeCut(), try cxBlocked(), try stillDead()]
    }

    /// The 19 small levels, in ``sfIDs`` order.
    static func sfLevels() throws -> [Level] {
        var levels: [Level] = []
        for id in sfIDs { levels.append(try sf(id)) }
        return levels
    }

    /// Every level with at most ``settingLimit`` settings: the fixtures, the counterexamples and the small levels.
    static func small() throws -> [Level] {
        try fixtureLevels() + counterexamples() + sfLevels()
    }

    // MARK: The small levels and the model's notes

    /// One note of the independent model on a small level (default start and budget): result kind, solution count,
    /// move count, changed variables, pruned and plain work, certificate entries, settings only an edge rejects, the
    /// best vector (empty for none), the target's line (nil for none), the domain sizes, the start indices, the moves'
    /// texts and the contrast's text (nil for none).
    struct SolverNote {
        let id: String
        let kind: String
        let solutions: Int
        let moves: Int
        let changed: Int
        let work: Int
        let plain: Int
        let entries: Int
        let edgeOnly: Int
        let best: [Int]
        let target: String?
        let sizes: [Int]
        let start: [Int]
        let steps: [String]
        let contrast: String?
    }

    /// The small level `id` (file header); every note is from the independent model.
    static func sf(_ id: String) throws(E) -> Level {
        switch id {
        case "sf-01-1h-trivial-unique":
            // 2 settings; start solved; trivial, 1 solving; work 3, plain 3.
            let harmonics: [Level.Harmonic] = [harmonic(4, 3, [3, 4], 0, [0])]
            let windows: [Level.Box] = [box(-97, -89, -8, 0)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 8)
        case "sf-02-1h-solved-unique":
            // 6 settings; start missedWindow:0; solved, 1 solving; work 9, plain 9.
            let harmonics: [Level.Harmonic] = [harmonic(4, 5, [3, 5], 6, [6, 12, 18])]
            let windows: [Level.Box] = [box(-52, -28, -86, -62), box(24, 48, 61, 85), box(74, 98, -17, 7),
                                        box(-111, -87, -23, 1)]
            let voids: [Level.Box] = [box(-163, -153, 166, 176), box(3, 7, 172, 176)]
            return try make(id, harmonics, windows, voids, budget: 8)
        case "sf-03-1h-solved-several":
            // 8 settings; start missedWindow:0; solved, 4 solving; work 9, plain 9.
            let harmonics: [Level.Harmonic] = [harmonic(-2, 4, [4], 0, [0, 3, 6, 9, 12, 15, 18, 21])]
            let windows: [Level.Box] = [box(-124, -120, -32, -28), box(-128, -124, -33, -29)]
            let voids: [Level.Box] = [box(-177, -167, 172, 182), box(67, 87, -90, -70)]
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-04-2h-unique-void":
            // 9 settings; start missedWindow:0; solved, 1 solving; work 10, plain 13.
            let harmonics: [Level.Harmonic] = [harmonic(4, 4, [4], 0, [0]), harmonic(2, 1, [0, 1, 3], 16, [0, 8, 16])]
            let windows: [Level.Box] = [box(83, 99, -16, 0), box(-87, -71, 77, 93), box(-56, -40, -145, -129)]
            let voids: [Level.Box] = [box(20, 24, -155, -151), box(6, 10, 40, 44)]
            return try make(id, harmonics, windows, voids, budget: 8)
        case "sf-05-2h-tie-changed":
            // 48 settings; start missedWindow:0; solved, 4 solving; work 33, plain 65.
            let harmonics: [Level.Harmonic] = [harmonic(5, 5, [5], 0, [0, 6, 12, 18]),
                                               harmonic(-3, 4, [0, 2, 4], 12, [0, 6, 12, 18])]
            let windows: [Level.Box] = [box(124, 132, 60, 68), box(-207, -199, 203, 211)]
            let voids: [Level.Box] = [box(-6, 6, -6, 6)]
            return try make(id, harmonics, windows, voids, budget: 8)
        case "sf-06-2h-tie-lexicographic":
            // 24 settings; start missedWindow:0; solved, 3 solving; work 31, plain 31.
            let harmonics: [Level.Harmonic] = [harmonic(1, 6, [6], 20, [0, 4, 8, 12, 16, 20]),
                                               harmonic(3, 4, [0, 1, 3, 4], 0, [0])]
            let windows: [Level.Box] = [box(-88, -64, 159, 183), box(-174, -150, 113, 137), box(148, 172, 127, 151)]
            let voids: [Level.Box] = [box(92, 96, 24, 28), box(191, 211, -146, -126)]
            return try make(id, harmonics, windows, voids, budget: 12)
        case "sf-07-2h-wrapdiff":
            // 24 settings; start missedWindow:0; solved, 9 solving; work 33, plain 33.
            let harmonics: [Level.Harmonic] = [harmonic(1, 4, [4], 0, [0, 16]),
                                               harmonic(2, 3, [0, 1, 3], 18, [0, 6, 12, 18])]
            let windows: [Level.Box] = [box(121, 129, -32, -24), box(108, 116, -67, -59)]
            let voids: [Level.Box] = [box(-8, 12, 45, 65)]
            return try make(id, harmonics, windows, voids, budget: 12)
        case "sf-08-3h-unique-fixed":
            // 27 settings; start missedWindow:0; solved, 1 solving; work 22, plain 40.
            let harmonics: [Level.Harmonic] = [harmonic(-3, 5, [5], 8, [0, 8, 16]),
                                               harmonic(4, 4, [4], 6, [6, 12, 18]), harmonic(-2, 0, [0, 1, 2], 0, [0])]
            let windows: [Level.Box] = [box(-40, -16, -53, -29), box(-168, -144, -113, -89), box(98, 122, 60, 84),
                                        box(-213, -189, -21, 3)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 8)
        case "sf-09-3h-several":
            // 144 settings; start missedWindow:0; solved, 6 solving; work 83, plain 187.
            let harmonics: [Level.Harmonic] = [harmonic(1, 4, [4], 4, [0, 4, 8, 12, 16, 20]),
                                               harmonic(2, 0, [0, 2], 0, [0]),
                                               harmonic(-3, 1, [0, 1], 20, [0, 4, 8, 12, 16, 20])]
            let windows: [Level.Box] = [box(-42, -38, -159, -155), box(59, 63, 100, 104)]
            let voids: [Level.Box] = [box(26, 30, -161, -157)]
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-10-3h-tie-changed":
            // 216 settings; start missedWindow:0; solved, 2 solving; work 109, plain 349.
            let harmonics: [Level.Harmonic] = [harmonic(1, 5, [5], 4, [0, 4, 8, 12, 16, 20]),
                                               harmonic(-2, 0, [0, 1, 3], 20, [0, 4, 8, 12, 16, 20]),
                                               harmonic(5, 1, [1], 0, [0, 12])]
            let windows: [Level.Box] = [box(199, 203, -64, -60), box(149, 153, 34, 38), box(32, 36, 166, 170),
                                        box(-11, -7, 175, 179)]
            let voids: [Level.Box] = [box(39, 49, -43, -33)]
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-11-none-edge-only":
            // 24 settings; start missedWindow:0; unsolvable, 0 solving; work 33, plain 33.
            let harmonics: [Level.Harmonic] = [harmonic(1, 4, [4], 6, [0, 3, 6, 9, 12, 15, 18, 21]),
                                               harmonic(-2, 1, [0, 1, 2], 0, [0])]
            let windows: [Level.Box] = [box(26, 30, -95, -91)]
            let voids: [Level.Box] = [box(-147, -127, 80, 100)]
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-12-trivial-several":
            // 24 settings; start solved; trivial, 8 solving; work 31, plain 31.
            let harmonics: [Level.Harmonic] = [harmonic(-2, 3, [2, 3], 12, [0, 12]),
                                               harmonic(1, 3, [3], 12, [0, 4, 8, 12, 16, 20])]
            let windows: [Level.Box] = [box(-23, 1, -24, 0)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 12)
        case "sf-13-solved-edge-only":
            // 96 settings; start missedWindow:0; solved, 2 solving; work 95, plain 119.
            let harmonics: [Level.Harmonic] = [harmonic(1, 4, [2, 4], 0, [0, 12]),
                                               harmonic(-3, 2, [0, 1, 2, 3], 16, [0, 4, 8, 12, 16, 20]),
                                               harmonic(-2, 3, [3], 0, [0])]
            let windows: [Level.Box] = [box(-73, -69, 86, 90)]
            let voids: [Level.Box] = [box(-151, -141, -162, -152)]
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-14-4-windows":
            // 24 settings; start missedWindow:0; solved, 1 solving; work 21, plain 43.
            let harmonics: [Level.Harmonic] = [harmonic(-1, 4, [4], 0, [0, 12]), harmonic(1, 1, [1, 3], 0, [0, 8, 16]),
                                               harmonic(2, 1, [1], 0, [0, 12])]
            let windows: [Level.Box] = [box(124, 148, 23, 47), box(-119, -95, -176, -152), box(-52, -28, 128, 152),
                                        box(-18, 6, 134, 158)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 12)
        case "sf-15-3h-none":
            // 64 settings; start missedWindow:0; unsolvable, 0 solving; work 95, plain 95.
            let harmonics: [Level.Harmonic] = [harmonic(2, 4, [4], 12, [0, 12]), harmonic(3, 0, [0, 1], 12, [0, 12]),
                                               harmonic(5, 3, [1, 3], 0, [0, 6, 12, 18])]
            let windows: [Level.Box] = [box(100, 104, 49, 53)]
            let voids: [Level.Box] = [box(-92, -82, 54, 64), box(-93, -73, -67, -47), box(-6, 6, -6, 6)]
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-16-contrast-none":
            // 6 settings; start solved; trivial, 6 solving; work 7, plain 7.
            let harmonics: [Level.Harmonic] = [harmonic(1, 6, [6], 8, [0, 4, 8, 12, 16, 20])]
            let windows: [Level.Box] = [box(-170, -166, 95, 99), box(-52, -48, -190, -186), box(167, 171, 94, 98),
                                        box(0, 4, 192, 196)]
            let voids: [Level.Box] = [box(-6, 6, -6, 6)]
            return try make(id, harmonics, windows, voids, budget: 12)
        case "sf-17-3h-wrapdiff":
            // 108 settings; start missedWindow:0; solved, 5 solving; work 141, plain 189.
            let harmonics: [Level.Harmonic] = [harmonic(4, 2, [2, 4], 0, [0]),
                                               harmonic(2, 1, [0, 1, 2], 0, [0, 8, 16]),
                                               harmonic(-2, 0, [0, 1, 2], 16, [0, 16])]
            let windows: [Level.Box] = [box(63, 67, -48, -44)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 20)
        case "sf-18-none-windows-only":
            // 12 settings; start missedWindow:0; unsolvable, 0 solving; work 8, plain 16.
            let harmonics: [Level.Harmonic] = [harmonic(1, 5, [5], 0, [0]),
                                               harmonic(-2, 0, [0, 1, 2], 0, [0, 6, 12, 18])]
            let windows: [Level.Box] = [box(-72, -56, -120, -104), box(-204, -188, -120, -104)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 8)
        case "sf-19-none-root":
            // 12 settings; start missedWindow:0; unsolvable, 0 solving; work 1, plain 16.
            let harmonics: [Level.Harmonic] = [harmonic(1, 1, [1, 2, 3], 0, [0, 6, 12, 18])]
            let windows: [Level.Box] = [box(400, 420, 0, 10)]
            let voids: [Level.Box] = []
            return try make(id, harmonics, windows, voids, budget: 4)
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }

    /// The model's notes on the small levels, in ``sfIDs`` order.
    static let notes: [SolverNote] = [
        SolverNote(id: "sf-01-1h-trivial-unique", kind: "trivial", solutions: 1,
                   moves: 0, changed: 0, work: 3, plain: 3, entries: 2, edgeOnly: 0,
                   best: [0], target: "a=3;p=0", sizes: [2], start: [0],
                   steps: [],
                   contrast: "harmonic0.amplitude +1 -> missedWindow:0"),
        SolverNote(id: "sf-02-1h-solved-unique", kind: "solved", solutions: 1,
                   moves: 2, changed: 2, work: 9, plain: 9, entries: 6, edgeOnly: 0,
                   best: [0, 1], target: "a=3;p=12", sizes: [2, 3], start: [1, 0],
                   steps: ["harmonic0.amplitude -1", "harmonic0.phase +1"],
                   contrast: "harmonic0.amplitude +1 -> missedWindow:0"),
        SolverNote(id: "sf-03-1h-solved-several", kind: "solved", solutions: 4,
                   moves: 1, changed: 1, work: 9, plain: 9, entries: 8, edgeOnly: 0,
                   best: [1], target: "a=4;p=3", sizes: [8], start: [0],
                   steps: ["harmonic0.phase +1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-04-2h-unique-void", kind: "solved", solutions: 1,
                   moves: 1, changed: 1, work: 10, plain: 13, entries: 7, edgeOnly: 0,
                   best: [1, 0], target: "a=4,1;p=0,0", sizes: [3, 3], start: [1, 2],
                   steps: ["harmonic1.phase +1"],
                   contrast: "harmonic1.amplitude +1 -> missedWindow:0"),
        SolverNote(id: "sf-05-2h-tie-changed", kind: "solved", solutions: 4,
                   moves: 2, changed: 1, work: 33, plain: 65, entries: 24, edgeOnly: 0,
                   best: [0, 2, 0], target: "a=5,4;p=0,0", sizes: [4, 3, 4], start: [0, 2, 2],
                   steps: ["harmonic1.phase +1", "harmonic1.phase +1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-06-2h-tie-lexicographic", kind: "solved", solutions: 3,
                   moves: 3, changed: 2, work: 31, plain: 31, entries: 24, edgeOnly: 0,
                   best: [0, 1], target: "a=6,1;p=0,0", sizes: [6, 4], start: [5, 3],
                   steps: ["harmonic0.phase +1", "harmonic1.amplitude -1", "harmonic1.amplitude -1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-07-2h-wrapdiff", kind: "solved", solutions: 9,
                   moves: 1, changed: 1, work: 33, plain: 33, entries: 24, edgeOnly: 0,
                   best: [0, 1, 3], target: "a=4,1;p=0,18", sizes: [2, 3, 4], start: [0, 2, 3],
                   steps: ["harmonic1.amplitude -1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-08-3h-unique-fixed", kind: "solved", solutions: 1,
                   moves: 3, changed: 2, work: 22, plain: 40, entries: 15, edgeOnly: 0,
                   best: [2, 0, 2], target: "a=5,4,2;p=16,6,0", sizes: [3, 3, 3], start: [1, 0, 0],
                   steps: ["harmonic0.phase +1", "harmonic2.amplitude +1", "harmonic2.amplitude +1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-09-3h-several", kind: "solved", solutions: 6,
                   moves: 1, changed: 1, work: 83, plain: 187, entries: 60, edgeOnly: 0,
                   best: [0, 0, 1, 5], target: "a=4,0,1;p=0,0,20", sizes: [6, 2, 2, 6], start: [1, 0, 1, 5],
                   steps: ["harmonic0.phase -1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-10-3h-tie-changed", kind: "solved", solutions: 2,
                   moves: 3, changed: 2, work: 109, plain: 349, entries: 84, edgeOnly: 0,
                   best: [3, 1, 5, 0], target: "a=5,1,1;p=12,20,0", sizes: [6, 3, 6, 2], start: [1, 0, 5, 0],
                   steps: ["harmonic0.phase +1", "harmonic0.phase +1", "harmonic1.amplitude +1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-11-none-edge-only", kind: "unsolvable", solutions: 0,
                   moves: 0, changed: 0, work: 33, plain: 33, entries: 24, edgeOnly: 2,
                   best: [], target: nil, sizes: [8, 3], start: [2, 1],
                   steps: [],
                   contrast: nil),
        SolverNote(id: "sf-12-trivial-several", kind: "trivial", solutions: 8,
                   moves: 0, changed: 0, work: 31, plain: 31, entries: 24, edgeOnly: 0,
                   best: [1, 1, 3], target: "a=3,3;p=12,12", sizes: [2, 2, 6], start: [1, 1, 3],
                   steps: [],
                   contrast: "harmonic0.amplitude -1 -> missedWindow:0"),
        SolverNote(id: "sf-13-solved-edge-only", kind: "solved", solutions: 2,
                   moves: 2, changed: 2, work: 95, plain: 119, entries: 76, edgeOnly: 2,
                   best: [1, 0, 1, 5], target: "a=4,1,3;p=0,20,0", sizes: [2, 2, 4, 6], start: [1, 0, 2, 4],
                   steps: ["harmonic1.amplitude -1", "harmonic1.phase +1"],
                   contrast: "harmonic0.amplitude -1 -> missedWindow:0"),
        SolverNote(id: "sf-14-4-windows", kind: "solved", solutions: 1,
                   moves: 1, changed: 1, work: 21, plain: 43, entries: 13, edgeOnly: 0,
                   best: [0, 0, 1, 0], target: "a=4,1,1;p=0,8,0", sizes: [2, 2, 3, 2], start: [0, 0, 0, 0],
                   steps: ["harmonic1.phase +1"],
                   contrast: "harmonic0.phase +1 -> missedWindow:0"),
        SolverNote(id: "sf-15-3h-none", kind: "unsolvable", solutions: 0,
                   moves: 0, changed: 0, work: 95, plain: 95, entries: 64, edgeOnly: 0,
                   best: [], target: nil, sizes: [2, 2, 2, 2, 4], start: [1, 0, 1, 1, 0],
                   steps: [],
                   contrast: nil),
        SolverNote(id: "sf-16-contrast-none", kind: "trivial", solutions: 6,
                   moves: 0, changed: 0, work: 7, plain: 7, entries: 6, edgeOnly: 0,
                   best: [2], target: "a=6;p=8", sizes: [6], start: [2],
                   steps: [],
                   contrast: nil),
        SolverNote(id: "sf-17-3h-wrapdiff", kind: "solved", solutions: 5,
                   moves: 3, changed: 3, work: 141, plain: 189, entries: 84, edgeOnly: 0,
                   best: [1, 2, 1, 0, 1], target: "a=4,2,0;p=0,8,16", sizes: [2, 3, 3, 3, 2], start: [0, 1, 0, 0, 1],
                   steps: ["harmonic0.amplitude +1", "harmonic1.amplitude +1", "harmonic1.phase +1"],
                   contrast: "harmonic0.amplitude -1 -> missedWindow:0"),
        SolverNote(id: "sf-18-none-windows-only", kind: "unsolvable", solutions: 0,
                   moves: 0, changed: 0, work: 8, plain: 16, entries: 6, edgeOnly: 0,
                   best: [], target: nil, sizes: [3, 4], start: [0, 0],
                   steps: [],
                   contrast: nil),
        SolverNote(id: "sf-19-none-root", kind: "unsolvable", solutions: 0,
                   moves: 0, changed: 0, work: 1, plain: 16, entries: 1, edgeOnly: 0,
                   best: [], target: nil, sizes: [3, 4], start: [0, 0],
                   steps: [],
                   contrast: nil),
    ]

    /// The ids of the small levels, in test order; the suffix names the class (file header).
    static let sfIDs: [String] = [
        "sf-01-1h-trivial-unique", "sf-02-1h-solved-unique", "sf-03-1h-solved-several", "sf-04-2h-unique-void",
        "sf-05-2h-tie-changed", "sf-06-2h-tie-lexicographic", "sf-07-2h-wrapdiff", "sf-08-3h-unique-fixed",
        "sf-09-3h-several", "sf-10-3h-tie-changed", "sf-11-none-edge-only", "sf-12-trivial-several",
        "sf-13-solved-edge-only", "sf-14-4-windows", "sf-15-3h-none", "sf-16-contrast-none", "sf-17-3h-wrapdiff",
        "sf-18-none-windows-only", "sf-19-none-root",
    ]

    // MARK: The fixed levels (spec §Model predictions)

    /// The model's result kind for each of ``SculptorFixtures/fixtures()``, in fixture order.
    static let fixedKinds: [String] = ["solved", "unsolvable", "trivial", "unsolvable", "trivial", "solved", "solved",
                                       "solved", "solved", "unsolvable"]
    /// The model's step count (0 without a witness).
    static let fixedSteps: [Int] = [4, 0, 0, 0, 0, 13, 4, 8, 2, 0]
    /// The model's solution count.
    static let fixedSolutions: [Int] = [1, 0, 17, 0, 1, 3, 1, 1, 4, 0]
    /// The model's work (nodes of the pruned search).
    static let fixedWork: [Int] = [358, 1, 28, 292, 1, 56, 315, 608, 37, 9]
    /// The model's certificate entry count.
    static let fixedEntries: [Int] = [287, 1, 24, 234, 1, 43, 195, 419, 24, 5]
}

@Suite struct SinewaveSculptorSolverTests {
    typealias Level = SinewaveSculptorLevel
    typealias Solver = SinewaveSculptorSolver
    typealias Loop = SinewaveSculptorLoop
    typealias Puzzle = SinewaveSculptorPuzzle
    typealias Move = SinewaveSculptorPuzzle.Move
    typealias F = SculptorFixtures
    typealias X = SculptorSolverFixtures

    /// The most settings a level may have for the every-board-as-start test: 64.
    static let startLimit: Int = 64

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: SculptorSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: SculptorSolverResult) -> SculptorWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: SculptorSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: SculptorSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not the work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let target: LoopSetting?
        let moves: [Move]
        let changed: Int
        let solutions: Int
        let contrast: SculptorContrast?
        let contradictsFlag: Bool
        let listed: [[Int]]?
        let sizes: [Int]?
    }

    /// The summary of `result`.
    static func summary(_ result: SculptorSolverResult) -> Summary {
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
    static func refusal(_ level: Level, start: LoopSetting?, budget: Int) -> SculptorSolverError? {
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

    /// The count `RefutationChecker.verify` gives `certificate` with the loop's public judgements (`violates` per
    /// named constraint, a solution through `setting(_:values:)` and the full `firstViolation`).
    static func checkedCount(_ level: Level, _ certificate: ProductRefutation) throws -> Int {
        let variables: Int = Loop.variables(level).count
        return try RefutationChecker.verify(certificate, violates: { (prefix: [Int], constraint: Int) -> Bool in
            prefix.count <= variables && Loop.violates(level, prefix: prefix, constraint: constraint)
        }, solves: { (values: [Int]) -> Bool in
            guard values.count == variables, Loop.setting(level, values: values) != nil else { return false }
            return Loop.firstViolation(level, prefix: values) == nil
        })
    }

    /// The moves' texts in the model's form.
    static func texts(_ moves: [Move]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(X.text(move)) }
        return result
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(SculptorSolverError.budget(0).reasonCode == "r3-g11.solver")
        #expect(SculptorSolverError.start("board").reasonCode == "r3-g11.solver")
    }

    @Test func levelCountsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try X.fixtureLevels() { fixtureIDs.append(level.id) }
        let expected: [String] = ["r03-g11-fx-small", "r03-g11-cx-order", "r03-g11-cx-order-own",
                                  "r03-g11-cx-extra-windows", "ss-still", "ss-quad", "ss-five", "ss-negative",
                                  "ss-zero"]
        #expect(fixtureIDs == expected)
        #expect(X.settingCount(try F.six()) == nil)
        var counterIDs: [String] = []
        for level in try X.counterexamples() { counterIDs.append(level.id) }
        #expect(counterIDs == ["r03-g11-cx-nowrap", "r03-g11-cx-edge-cut", "r03-g11-cx-blocked", "ss-still-dead"])
        let settingCounts: [Int] = [5, 10, 10, 1]
        let counters: [Level] = try X.counterexamples()
        for index in 0..<counters.count {
            #expect(counters[index].settingCount == settingCounts[index], "\(counters[index].id)")
        }
        let small: [Level] = try X.sfLevels()
        #expect(small.count == 19)
        #expect(X.notes.count == X.sfIDs.count)
        var seen: Set<String> = []
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var trivial: Int = 0
        var smallest: Int = Int.max
        var largest: Int = 0
        for index in 0..<small.count {
            let level: Level = small[index]
            let note: X.SolverNote = X.notes[index]
            #expect(level.id == X.sfIDs[index])
            #expect(note.id == level.id)
            #expect(X.settingCount(level) == level.settingCount, "\(level.id)")
            #expect(level.settingCount <= X.settingLimit, "\(level.id)")
            #expect(X.domainSizes(level) == note.sizes, "\(level.id)")
            #expect(X.indices(level, level.startSetting) == note.start, "\(level.id)")
            #expect(!level.certifiedImpossible, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            smallest = min(smallest, level.settingCount)
            largest = max(largest, level.settingCount)
            let brute: X.Brute = X.brute(level, start: level.startSetting)
            if brute.count == 0 { unsolvable += 1 }
            if brute.count == 1 { unique += 1 }
            if brute.count >= 2 { several += 1 }
            if brute.target != nil && brute.cost == 0 { trivial += 1 }
        }
        #expect(smallest == 2)
        #expect(largest == 216)
        #expect(unsolvable == 4)
        #expect(unique == 5)
        #expect(several == 10)
        #expect(trivial == 3)
    }

    @Test func smallLevelsShowTheirClass() throws {
        // Each level's name after "sf-NN-" names the property it was chosen for; every check is derived from the
        // brute force and the loop, and the edge-only counts are the model's.
        for index in 0..<X.sfIDs.count {
            let level: Level = try X.sf(X.sfIDs[index])
            let note: X.SolverNote = X.notes[index]
            let label: String = level.id
            let bucket: String = String(label.dropFirst(6))
            let start: LoopSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let from: [Int] = X.indices(level, start)
            #expect(X.edgeOnlyCount(level) == note.edgeOnly, "\(label)")
            switch bucket {
            case "1h-trivial-unique":
                #expect(Loop.physicalJudge(level, start) == .solved, "\(label)")
                #expect(brute.count == 1 && brute.cost == 0, "\(label)")
            case "1h-solved-unique", "2h-unique-void", "3h-unique-fixed", "4-windows":
                #expect(brute.count == 1 && brute.cost > 0, "\(label)")
            case "1h-solved-several", "3h-several":
                #expect(brute.count >= 2 && brute.cost > 0, "\(label)")
            case "2h-tie-changed", "3h-tie-changed":
                var tied: Bool = false
                for vector in brute.solutions where vector != brute.vector {
                    let c: (steps: Int, changed: Int) = X.cost(level, from: from, to: vector)
                    if c.steps == brute.cost && c.changed > brute.changed { tied = true }
                }
                #expect(tied, "\(label)")
            case "2h-tie-lexicographic":
                var tied: Bool = false
                for vector in brute.solutions where vector != brute.vector {
                    let c: (steps: Int, changed: Int) = X.cost(level, from: from, to: vector)
                    if c.steps == brute.cost && c.changed == brute.changed {
                        #expect(brute.vector.lexicographicallyPrecedes(vector), "\(label)")
                        tied = true
                    }
                }
                #expect(tied, "\(label)")
            case "2h-wrapdiff", "3h-wrapdiff":
                // A solver costing amplitudes as rings would pick another solution whose true cost is higher.
                var ringBest: [Int] = []
                var ringCost: Int = Int.max
                var ringChanged: Int = Int.max
                for vector in brute.solutions {
                    let c: (steps: Int, changed: Int) = X.cost(level, from: from, to: vector, ringAmplitudes: true)
                    if c.steps < ringCost || (c.steps == ringCost && c.changed < ringChanged) {
                        ringBest = vector
                        ringCost = c.steps
                        ringChanged = c.changed
                    }
                }
                #expect(ringBest != brute.vector, "\(label)")
                #expect(X.cost(level, from: from, to: ringBest).steps > ringCost, "\(label)")
            case "none-edge-only":
                #expect(brute.count == 0, "\(label)")
                #expect(note.edgeOnly > 0, "\(label)")
            case "trivial-several":
                #expect(Loop.physicalJudge(level, start) == .solved, "\(label)")
                #expect(brute.count >= 2 && brute.cost == 0, "\(label)")
            case "solved-edge-only":
                #expect(brute.count >= 1 && brute.cost > 0, "\(label)")
                #expect(note.edgeOnly > 0, "\(label)")
            case "3h-none":
                #expect(Loop.firstViolation(level, prefix: []) == nil, "\(label)")
                #expect(brute.count == 0, "\(label)")
                #expect(level.harmonics.count == 3, "\(label)")
            case "contrast-none":
                #expect(brute.count == level.settingCount, "\(label)")
                #expect(brute.target == start, "\(label)")
                #expect(X.expectedContrast(level, target: start) == nil, "\(label)")
            case "none-windows-only":
                #expect(level.voids.isEmpty, "\(label)")
                #expect(brute.count == 0, "\(label)")
            case "none-root":
                #expect(Loop.firstViolation(level, prefix: []) == 0, "\(label)")
                #expect(brute.count == 0, "\(label)")
            default:
                Issue.record("\(label): unknown class")
            }
        }
    }

    // MARK: The board rule

    /// Settings that are not boards of `level`: one entry too few or too many in either list or both, nothing, and
    /// for each harmonic every amplitude of −1 … 9 and every phase of −1 … 24 outside its allowed list (a fixed dial
    /// moved among them).
    static func nonBoards(_ level: Level) -> [LoopSetting] {
        let start: LoopSetting = level.startSetting
        var probes: [LoopSetting] = []
        probes.append(X.board(Array(start.amplitudes.dropLast()), Array(start.phases.dropLast())))
        probes.append(X.board(start.amplitudes + [0], start.phases + [0]))
        probes.append(X.board(Array(start.amplitudes.dropLast()), start.phases))
        probes.append(X.board(start.amplitudes, Array(start.phases.dropLast())))
        probes.append(X.board(start.amplitudes + [0], start.phases))
        probes.append(X.board([], []))
        for index in 0..<level.harmonics.count {
            let harmonic: Level.Harmonic = level.harmonics[index]
            for amplitude in -1...9 where !harmonic.allowedAmplitudes.contains(amplitude) {
                var probe: LoopSetting = start
                probe.amplitudes[index] = amplitude
                probes.append(probe)
            }
            for phase in -1...24 where !harmonic.allowedPhases.contains(phase) {
                var probe: LoopSetting = start
                probe.phases[index] = phase
                probes.append(probe)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        for level in try X.small() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            for candidate in X.settings(level) {
                #expect(puzzle.isBoard(candidate), "\(level.id) \(candidate.line)")
            }
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.line)")
                #expect(Loop.dialSteps(level, from: level.startSetting, to: probe) == nil, "\(level.id) \(probe.line)")
            }
        }
        #expect(Puzzle(level: try F.six()).isBoard(try F.six().startSetting))
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g11-fx-small: harmonic 0 fixed at amplitude 6 and phase 0; harmonic 1 over amplitudes 0 … 3 and phases
        // 0, 3, … 21; harmonic 2 over amplitudes 0 … 2 and phases 0, 4, … 20.
        let puzzle: Puzzle = Puzzle(level: try F.fxSmall())
        #expect(puzzle.isBoard(X.board([6, 0, 0], [0, 0, 0])))             // the start
        #expect(puzzle.isBoard(F.fxSolution))                              // the solution
        #expect(puzzle.isBoard(F.voidCutSetting))                          // counterexample 2's setting
        #expect(puzzle.isBoard(X.board([6, 3, 2], [0, 21, 20])))           // every list's last entry
        #expect(!puzzle.isBoard(X.board([5, 0, 0], [0, 0, 0])))            // fixed amplitude moved
        #expect(!puzzle.isBoard(X.board([6, 0, 0], [3, 0, 0])))            // fixed phase moved
        #expect(!puzzle.isBoard(X.board([6, 4, 0], [0, 0, 0])))            // amplitude 4 past 0 … 3
        #expect(!puzzle.isBoard(X.board([6, -1, 0], [0, 0, 0])))           // amplitude −1
        #expect(!puzzle.isBoard(X.board([6, 0, 3], [0, 0, 0])))            // amplitude 3 past 0 … 2
        #expect(!puzzle.isBoard(X.board([6, 0, 0], [0, 1, 0])))            // phase 1 not in 0, 3, … 21
        #expect(!puzzle.isBoard(X.board([6, 0, 0], [0, 0, 3])))            // phase 3 not in 0, 4, … 20
        #expect(!puzzle.isBoard(X.board([6, 0, 0], [0, 0, 24])))           // phase 24
        #expect(!puzzle.isBoard(X.board([6, 0], [0, 0])))                  // two harmonics for three
        #expect(!puzzle.isBoard(X.board([6, 0, 0, 0], [0, 0, 0, 0])))      // four harmonics for three
        #expect(!puzzle.isBoard(X.board([6, 0, 0], [0, 0])))               // phases one short
        #expect(!puzzle.isBoard(X.board([], [])))                          // nothing
        // A level without an adjustable dial has one board.
        let still: Puzzle = Puzzle(level: try F.still())
        #expect(still.isBoard(X.board([4], [0])))
        #expect(!still.isBoard(X.board([5], [0])))
        #expect(!still.isBoard(X.board([4], [1])))
    }

    // MARK: Witness against the brute force (FR-R03G1102-001 … 004, SC-R03G1102-001)

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try X.small() {
            let start: LoopSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let result: SculptorSolverResult = try Solver.solve(level)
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
            #expect(X.indices(level, w.target) == brute.vector, "\(level.id)")
            #expect(w.moveCount == brute.cost, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedVariables == brute.changed, "\(level.id)")
            #expect(w.solutionCount == brute.count, "\(level.id)")
            #expect(w.isUnique == (brute.count == 1), "\(level.id)")
            #expect(w.work == Self.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == X.expectedMoves(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == X.expectedContrast(level, target: target), "\(level.id)")
            #expect(Loop.firstViolation(level, prefix: X.indices(level, w.target)) == nil, "\(level.id)")
            if let contrast = w.contrast {
                let puzzle: Puzzle = Puzzle(level: level)
                let next: LoopSetting? = puzzle.apply(contrast.move, to: target)
                #expect(next.map { Loop.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    @Test func smallLevelsMatchTheModelNotes() throws {
        for note in X.notes {
            let level: Level = try X.sf(note.id)
            let result: SculptorSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == note.kind, "\(note.id)")
            #expect(Self.work(result) == note.work, "\(note.id)")
            #expect(Self.plainNodes(level) == note.plain, "\(note.id)")
            #expect(Self.certificate(result)?.entries.count == note.entries, "\(note.id)")
            #expect(Self.certificate(result)?.domainSizes == note.sizes, "\(note.id)")
            #expect(X.brute(level, start: level.startSetting).count == note.solutions, "\(note.id)")
            guard let w = Self.witness(result) else {
                #expect(note.solutions == 0, "\(note.id)")
                #expect(note.target == nil && note.best.isEmpty && note.steps.isEmpty, "\(note.id)")
                continue
            }
            #expect(w.solutionCount == note.solutions, "\(note.id)")
            #expect(w.moveCount == note.moves, "\(note.id)")
            #expect(w.changedVariables == note.changed, "\(note.id)")
            #expect(X.indices(level, w.target) == note.best, "\(note.id)")
            #expect(w.target.line == note.target, "\(note.id)")
            #expect(Self.texts(w.moves) == note.steps, "\(note.id)")
            #expect(X.contrastText(w.contrast) == note.contrast, "\(note.id)")
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try X.small() {
            let result: SculptorSolverResult = try Solver.solve(level)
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
        // Σ over the variables of the ring distance of a phase and the line distance of an amplitude on the domain
        // indices equals `dialSteps` for every witness, in both directions (the brute force checks every setting).
        for level in try X.small() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let from: [Int] = X.indices(level, level.startSetting)
            let to: [Int] = X.indices(level, w.target)
            let forward: (steps: Int, changed: Int) = X.cost(level, from: from, to: to)
            let backward: (steps: Int, changed: Int) = X.cost(level, from: to, to: from)
            #expect(Loop.dialSteps(level, from: level.startSetting, to: w.target) == forward.steps, "\(level.id)")
            #expect(Loop.dialSteps(level, from: w.target, to: level.startSetting) == backward.steps, "\(level.id)")
            #expect(forward.steps == w.moveCount, "\(level.id)")
            #expect(forward.changed == w.changedVariables, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOneInTheClarifiedOrder() throws {
        // FR-R03G1102-004: each move is accepted by the puzzle from the setting before it, the last setting is the
        // target, and the moves run variable by variable in `variables` order with one direction per variable; an
        // amplitude never steps past an end (the puzzle refuses it).
        for level in try X.small() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let variables: [LoopDial] = Loop.variables(level)
            var state: LoopSetting = level.startSetting
            var accepted: Int = 0
            var lastPosition: Int = -1
            var lastDirection: Int = 0
            for move in w.moves {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id): \(X.text(move)) refused")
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
        for level in try X.small() {
            if let count = X.settingCount(level), count <= Self.startLimit { levels.append(level) }
        }
        #expect(levels.count >= 10)
        for level in levels {
            for start in X.settings(level) {
                let brute: X.Brute = X.brute(level, start: start)
                let result: SculptorSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.line)"
                guard let target = brute.target else {
                    #expect(Self.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(Self.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(label)")
                let w: SculptorWitness? = Self.witness(result)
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
        for level in try X.small() {
            let first: SculptorSolverResult = try Solver.solve(level)
            let second: SculptorSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: The fixed levels (spec §Model predictions)

    @Test func fixedLevelsGiveTheModelTable() throws {
        // Level, verdict, steps, solutions, work and certificate entries, exactly as the spec's table (independent
        // model, 2026-12-25); ss-six (15,552 settings) is checked here only.
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            let result: SculptorSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == X.fixedKinds[index], "\(level.id)")
            #expect(Self.work(result) == X.fixedWork[index], "\(level.id)")
            #expect(Self.certificate(result)?.entries.count == X.fixedEntries[index], "\(level.id)")
            if let w = Self.witness(result) {
                #expect(w.moveCount == X.fixedSteps[index], "\(level.id)")
                #expect(w.solutionCount == X.fixedSolutions[index], "\(level.id)")
                #expect(w.certificate?.solutions.count == X.fixedSolutions[index], "\(level.id)")
            } else {
                #expect(X.fixedSolutions[index] == 0, "\(level.id)")
                #expect(Self.certificate(result)?.solutions.isEmpty == true, "\(level.id)")
            }
        }
    }

    @Test func otherFixedLevelsGiveTheirWitnesses() throws {
        // ss-quad: 13 moves to amplitudes 5, 1, 1, 1 and phases 0, 6, 0, 9 (harmonic 3's phase 9 steps forward).
        let quad: SculptorWitness? = Self.witness(try Solver.solve(try F.quad()))
        var quadMoves: [Move] = [X.amp(1, 1), X.phase(1, 1), X.amp(2, 1), X.amp(3, 1)]
        for _ in 0..<9 { quadMoves.append(X.phase(3, 1)) }
        #expect(quad?.target == X.board([5, 1, 1, 1], [0, 6, 0, 9]))
        #expect(quad?.moves == quadMoves)
        #expect(quad?.changedVariables == 5)
        #expect(quad?.solutionCount == 3)
        #expect(quad?.contrast == SculptorContrast(move: X.amp(1, 1), reason: .missedWindow(window: 0)))
        // ss-five: 4 moves; harmonic 0 starts at the top of 6, 7, 8, so the contrast is its −1 step.
        let five: SculptorWitness? = Self.witness(try Solver.solve(try F.five()))
        #expect(five?.target == X.board([8, 2, 1, 0, 2], [0, 12, 8, 0, 6]))
        #expect(five?.moves == [X.amp(1, 1), X.phase(1, 1), X.phase(2, 1), X.phase(4, 1)])
        #expect(five?.changedVariables == 4)
        #expect(five?.isUnique == true)
        #expect(five?.contrast == SculptorContrast(move: X.amp(0, -1), reason: .missedWindow(window: 0)))
        // ss-six: the one solving setting of 15,552, 8 moves, one +1 step on each of eight dials.
        let six: SculptorWitness? = Self.witness(try Solver.solve(try F.six()))
        #expect(six?.target == X.board([6, 1, 2, 1, 1, 2], [0, 12, 8, 0, 6, 4]))
        let sixMoves: [Move] = [X.amp(1, 1), X.phase(1, 1), X.amp(2, 1), X.phase(2, 1), X.amp(3, 1), X.phase(4, 1),
                                X.amp(5, 1), X.phase(5, 1)]
        #expect(six?.moves == sixMoves)
        #expect(six?.changedVariables == 8)
        #expect(six?.isUnique == true)
        #expect(six?.certificate?.solutions == [[2, 1, 1, 1, 1, 1, 1, 1, 1]])
        #expect(six?.contrast == SculptorContrast(move: X.amp(0, -1), reason: .missedWindow(window: 0)))
        // ss-negative: 2 moves to amplitudes 5, 2 and phases 0, 12; 4 settings solve.
        let negative: SculptorWitness? = Self.witness(try Solver.solve(try F.negative()))
        #expect(negative?.target == X.board([5, 2], [0, 12]))
        #expect(negative?.moves == [X.amp(1, 1), X.phase(1, 1)])
        #expect(negative?.changedVariables == 2)
        #expect(negative?.solutionCount == 4)
        #expect(negative?.isUnique == false)
        #expect(negative?.contrast == SculptorContrast(move: X.amp(1, 1), reason: .missedWindow(window: 0)))
        // ss-zero: unsolvable after 9 nodes.
        let zero: SculptorSolverResult = try Solver.solve(try F.zero())
        #expect(Self.kind(zero) == "unsolvable")
        #expect(Self.work(zero) == 9)
    }

    // MARK: Named outcomes (acceptance scenario, counterexamples 1 … 3, the fourth case; SC-R03G1102-008)

    @Test func acceptanceScenarioFxSmall() throws {
        // r03-g11-fx-small: harmonic1.amplitude +1, harmonic2.amplitude +1, harmonic2.phase −1 twice (index 0 to 4 of
        // 6 entries is shorter backward), unique, work 358.
        let level: Level = try F.fxSmall()
        #expect(Loop.variables(level) == [.amplitude(harmonic: 1), .phase(harmonic: 1), .amplitude(harmonic: 2),
                                          .phase(harmonic: 2)])
        let expectedMoves: [Move] = [X.amp(1, 1), X.amp(2, 1), X.phase(2, -1), X.phase(2, -1)]
        let result: SculptorSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: SculptorWitness? = Self.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.target == X.board([6, 1, 1], [0, 0, 16]))
        #expect(w?.moves == expectedMoves)
        #expect(w?.moveCount == 4)
        #expect(w?.changedVariables == 3)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 358)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.domainSizes == [4, 8, 3, 6])
        #expect(w?.certificate?.solutions == [[1, 0, 1, 4]])
        #expect(w?.certificate?.entries.count == 287)
        #expect(w?.contrast == SculptorContrast(move: X.amp(1, 1), reason: .missedWindow(window: 0)))
        #expect(X.replay(level, from: level.startSetting, expectedMoves) == F.fxSolution)
        #expect(Loop.dialSteps(level, from: level.startSetting, to: F.fxSolution) == 4)
    }

    @Test func orderIsUnsolvableAtTheRoot() throws {
        // Counterexample 1 (r03-g11-cx-order, certifiedImpossible): the empty prefix is refuted, so the result is
        // unsolvable after 1 node with a one-entry certificate the checker accepts with count 0.
        let level: Level = try F.cxOrder()
        #expect(level.certifiedImpossible)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [3, 8],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(try Solver.solve(level) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        // r03-g11-cx-order-own (the windows in the loop's own order): the start solves, 17 of 24 settings do.
        let own: Level = try F.cxOrderOwn()
        let result: SculptorSolverResult = try Solver.solve(own)
        #expect(Self.kind(result) == "trivial")
        let w: SculptorWitness? = Self.witness(result)
        #expect(w?.target == own.startSetting)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.solutionCount == 17)
        #expect(w?.work == 28)
        #expect(w?.certificate?.entries.count == 24)
        #expect(w?.contrast == SculptorContrast(move: X.amp(1, 1), reason: .missedWindow(window: 1)))
    }

    @Test func amplitudesDoNotWrap() throws {
        // Counterexample 2 (r03-g11-cx-nowrap): amplitudes 2 and 4 solve. The witness is amplitude 2 by two +1 steps
        // (work 6); a solver treating amplitudes as rings would claim amplitude 4 by one −1 step from 0, which the
        // puzzle refuses; amplitude 4 truly costs 4.
        let level: Level = try X.cxNowrap()
        #expect(Loop.variables(level) == [.amplitude(harmonic: 1)])
        let target: LoopSetting = X.board([6, 2], [0, 0])
        let far: LoopSetting = X.board([6, 4], [0, 0])
        let certificate: ProductRefutation = ProductRefutation(domainSizes: [5], entries: [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0), .solution([2]),
            .deadEnd(prefix: [3], constraint: 1), .solution([4]),
        ])
        let result: SculptorSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: SculptorWitness? = Self.witness(result)
        #expect(w?.target == target)
        #expect(w?.moves == [X.amp(1, 1), X.amp(1, 1)])
        #expect(w?.moveCount == 2)
        #expect(w?.changedVariables == 1)
        #expect(w?.solutionCount == 2)
        #expect(w?.work == 6)
        #expect(w?.certificate == certificate)
        #expect(w?.contrast == SculptorContrast(move: X.amp(1, 1), reason: .voidTouched(void: 0, edge: 5)))
        #expect(try Self.checkedCount(level, certificate) == 2)
        // The loop's judgements per amplitude 0 … 4.
        let judgements: [LoopJudgement] = [.missedWindow(window: 0), .missedWindow(window: 0), .solved,
                                           .voidTouched(void: 0, edge: 5), .solved]
        for amplitude in 0...4 {
            let board: LoopSetting = X.board([6, amplitude], [0, 0])
            #expect(Loop.physicalJudge(level, board) == judgements[amplitude], "amplitude \(amplitude)")
        }
        // The ring claim: amplitude 0 has no −1 step; amplitude 4 costs 4, amplitude 2 costs 2.
        #expect(Puzzle(level: level).apply(X.amp(1, -1), to: level.startSetting) == nil)
        #expect(Loop.dialSteps(level, from: level.startSetting, to: far) == 4)
        #expect(Loop.dialSteps(level, from: level.startSetting, to: target) == 2)
        #expect(X.cost(level, from: [0], to: [4], ringAmplitudes: true).steps == 1)
    }

    @Test func edgeThatCutsAVoidIsNoSolution() throws {
        // Counterexample 3 (r03-g11-cx-edge-cut): at amplitude 1, phase 0 no sample lies in the void, but edge 0 cuts
        // it; the unique solution is amplitude 2 by two +1 steps (work 14).
        let level: Level = try X.cxEdgeCut()
        let cut: LoopSetting = X.board([6, 1], [0, 0])
        #expect(Loop.physicalJudge(level, cut) == .voidTouched(void: 0, edge: 0))
        #expect(!X.sampleInVoid(level, cut))
        #expect(Loop.dialSteps(level, from: level.startSetting, to: cut) == 1)
        let certificate: ProductRefutation = ProductRefutation(domainSizes: [5, 2], entries: [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1, 0], constraint: 1),
            .deadEnd(prefix: [1, 1], constraint: 0), .solution([2, 0]), .deadEnd(prefix: [2, 1], constraint: 0),
            .deadEnd(prefix: [3, 0], constraint: 0), .deadEnd(prefix: [3, 1], constraint: 0),
            .deadEnd(prefix: [4, 0], constraint: 0), .deadEnd(prefix: [4, 1], constraint: 0),
        ])
        let result: SculptorSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: SculptorWitness? = Self.witness(result)
        #expect(w?.target == X.board([6, 2], [0, 0]))
        #expect(w?.moves == [X.amp(1, 1), X.amp(1, 1)])
        #expect(w?.moveCount == 2)
        #expect(w?.changedVariables == 1)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 14)
        #expect(w?.certificate == certificate)
        #expect(w?.contrast == SculptorContrast(move: X.amp(1, 1), reason: .missedWindow(window: 0)))
        #expect(X.edgeOnlyCount(level) == 1)
        let plain: SculptorSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                           checkAtFullDepth: true)
        #expect(Self.work(plain) == 16)
    }

    @Test func blockedIsUnsolvableWithACertificate() throws {
        // The fourth case (r03-g11-cx-blocked, certifiedImpossible): amplitudes 1 and 2 meet the window and each is
        // cut on edge 0 by another void, so nothing solves: unsolvable, work 14, 9 certificate entries.
        let level: Level = try X.cxBlocked()
        #expect(level.certifiedImpossible)
        #expect(Loop.physicalJudge(level, X.board([6, 1], [0, 0])) == .voidTouched(void: 0, edge: 0))
        #expect(Loop.physicalJudge(level, X.board([6, 2], [0, 0])) == .voidTouched(void: 1, edge: 0))
        #expect(X.edgeOnlyCount(level) == 2)
        let certificate: ProductRefutation = ProductRefutation(domainSizes: [5, 2], entries: [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1, 0], constraint: 1),
            .deadEnd(prefix: [1, 1], constraint: 0), .deadEnd(prefix: [2, 0], constraint: 2),
            .deadEnd(prefix: [2, 1], constraint: 0), .deadEnd(prefix: [3, 0], constraint: 0),
            .deadEnd(prefix: [3, 1], constraint: 0), .deadEnd(prefix: [4, 0], constraint: 0),
            .deadEnd(prefix: [4, 1], constraint: 0),
        ])
        #expect(try Solver.solve(level) == .unsolvable(work: 14, certificate: certificate))
        #expect(try Self.checkedCount(level, certificate) == 0)
        let plain: SculptorSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                           checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 16)
    }

    @Test func wrapTrapsOnSmallLevels() throws {
        // sf-07: a ring rule on amplitudes would choose [0, 0, 3] at "cost 1"; it truly costs 2. sf-17: a ring rule
        // would choose [1, 0, 0, 2, 1] at "cost 3"; it truly costs 4. Both settings solve.
        let seven: Level = try X.sf("sf-07-2h-wrapdiff")
        let sevenFrom: [Int] = X.indices(seven, seven.startSetting)
        #expect(Loop.physicalJudge(seven, X.setting(seven, values: [0, 0, 3])) == .solved)
        #expect(X.cost(seven, from: sevenFrom, to: [0, 0, 3], ringAmplitudes: true).steps == 1)
        #expect(Loop.dialSteps(seven, from: seven.startSetting, to: X.setting(seven, values: [0, 0, 3])) == 2)
        #expect(Self.witness(try Solver.solve(seven))?.moveCount == 1)
        let seventeen: Level = try X.sf("sf-17-3h-wrapdiff")
        let wrapped: LoopSetting = X.setting(seventeen, values: [1, 0, 0, 2, 1])
        let seventeenFrom: [Int] = X.indices(seventeen, seventeen.startSetting)
        #expect(Loop.physicalJudge(seventeen, wrapped) == .solved)
        #expect(X.cost(seventeen, from: seventeenFrom, to: [1, 0, 0, 2, 1], ringAmplitudes: true).steps == 3)
        #expect(Loop.dialSteps(seventeen, from: seventeen.startSetting, to: wrapped) == 4)
        #expect(Self.witness(try Solver.solve(seventeen))?.moveCount == 3)
    }

    // MARK: Pruning against plain enumeration (SC-R03G1102-002)

    @Test func pruningEqualsPlainEnumeration() throws {
        for level in try X.small() {
            let pruned: SculptorSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                                checkAtFullDepth: false)
            let plain: SculptorSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                               checkAtFullDepth: true)
            #expect(Self.summary(pruned) == Self.summary(plain), "\(level.id)")
            #expect(pruned == (try Solver.solve(level)), "\(level.id)")
            #expect(Self.work(plain) == Self.plainNodes(level), "\(level.id)")
            #expect(Self.work(pruned) <= Self.work(plain), "\(level.id)")
        }
        // The pruning cuts work on the small levels where the model's pruned work is below its plain work.
        var cut: Int = 0
        for level in try X.sfLevels() {
            if Self.work(try Solver.solve(level)) < Self.plainNodes(level) { cut += 1 }
        }
        var noted: Int = 0
        for note in X.notes where note.work < note.plain { noted += 1 }
        #expect(cut == noted)
        #expect(cut >= 1)
    }

    @Test func rootFailureIsOneDeadEnd() throws {
        // Edge case: sf-19's window lies at x ≥ 400, beyond the reach (radius 96), so the empty prefix is refuted:
        // unsolvable after 1 node with a one-entry certificate; plain enumeration judges all 12 settings instead.
        let level: Level = try X.sf("sf-19-none-root")
        #expect(Loop.firstViolation(level, prefix: []) == 0)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [3, 4],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(try Solver.solve(level) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: SculptorSolverResult = try Solver.solve(level, start: nil, budget: 1_000, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 16)
        #expect(Self.certificate(plain)?.entries.count == 12)
    }

    // MARK: Budget, trivial starts and no adjustable dial (SC-R03G1102-003)

    @Test func budgetIsHonoured() throws {
        // r03-g11-fx-small needs 358 nodes: every budget of 1 … 357 (sampled) gives undecided(work: budget), 358 and
        // the default give the result.
        let small: Level = try F.fxSmall()
        let ample: SculptorSolverResult = try Solver.solve(small)
        #expect(Self.work(ample) == 358)
        for budget in [1, 2, 100, 357] {
            #expect(try Solver.solve(small, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(small, budget: 358) == ample)
        #expect(try Solver.solve(small, budget: Solver.defaultBudget) == ample)
        #expect(try Solver.solve(small, budget: Solver.maxBudget) == ample)
        let plain: SculptorSolverResult = try Solver.solve(small, start: nil, budget: 16, checkAtFullDepth: true)
        #expect(plain == .undecided(work: 16))
        // Every small level: one node short of its need is undecided, its need gives the result.
        for level in try X.small() {
            let result: SculptorSolverResult = try Solver.solve(level)
            let need: Int = Self.work(result)
            #expect(Self.kind(result) != "undecided", "\(level.id)")
            #expect(try Solver.solve(level, budget: need) == result, "\(level.id)")
            if need > 1 {
                #expect(try Solver.solve(level, budget: need - 1) == .undecided(work: need - 1), "\(level.id)")
            }
        }
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g11-fx-small from its only solving setting: trivial, 0 moves, unique, the same certificate.
        let small: Level = try F.fxSmall()
        let result: SculptorSolverResult = try Solver.solve(small, start: F.fxSolution)
        #expect(Self.kind(result) == "trivial")
        let w: SculptorWitness? = Self.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedVariables == 0)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 358)
        #expect(w?.certificate?.solutions == [[1, 0, 1, 4]])
        #expect(w?.contrast == X.expectedContrast(small, target: F.fxSolution))
        // sf-16-contrast-none: every phase solves, so no step breaks the start.
        let everywhere: Level = try X.sf("sf-16-contrast-none")
        let openResult: SculptorSolverResult = try Solver.solve(everywhere)
        #expect(Self.kind(openResult) == "trivial")
        #expect(Self.witness(openResult)?.moveCount == 0)
        #expect(Self.witness(openResult)?.solutionCount == everywhere.settingCount)
        #expect(Self.witness(openResult)?.isUnique == false)
        #expect(Self.witness(openResult)?.contrast == nil)
    }

    @Test func levelWithoutAdjustableDialIsDecidedAtOneNode() throws {
        // ss-still: no variable and its one setting solves: trivial at the root (work 1), no contrast (no move).
        let still: Level = try F.still()
        #expect(Loop.variables(still).isEmpty)
        let solved: SculptorSolverResult = try Solver.solve(still)
        #expect(Self.kind(solved) == "trivial")
        #expect(Self.witness(solved)?.moves.isEmpty == true)
        #expect(Self.witness(solved)?.moveCount == 0)
        #expect(Self.witness(solved)?.work == 1)
        #expect(Self.witness(solved)?.solutionCount == 1)
        #expect(Self.witness(solved)?.contrast == nil)
        #expect(Self.witness(solved)?.certificate == ProductRefutation(domainSizes: [], entries: [.solution([])]))
        // ss-still-dead: the same harmonic with a window it never meets: unsolvable at the root, one dead end.
        let dead: Level = try X.stillDead()
        #expect(Loop.variables(dead).isEmpty)
        #expect(Loop.physicalJudge(dead, dead.startSetting) == .missedWindow(window: 0))
        #expect(Loop.firstViolation(dead, prefix: []) == 0)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(try Solver.solve(dead) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(dead, expected) == 0)
    }

    // MARK: Refusals (FR-R03G1102-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        var starts: [LoopSetting?] = [nil, nil, nil]
        var budgets: [Int] = [0, -1, Solver.maxBudget + 1]
        var errors: [SculptorSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        let badStarts: [LoopSetting] = [
            X.board([6, 0], [0, 0]),                     // two harmonics for three (wrong count)
            X.board([6, 0, 0, 0], [0, 0, 0, 0]),         // four harmonics for three (wrong count)
            X.board([6, 0, 0], [0, 0]),                  // phases one short
            X.board([], []),                             // nothing
            X.board([6, 4, 0], [0, 0, 0]),               // amplitude 4 past 0 … 3
            X.board([6, 0, 0], [0, 1, 0]),               // phase 1 not in 0, 3, … 21
            X.board([5, 0, 0], [0, 0, 0]),               // fixed amplitude moved
            X.board([6, 0, 0], [3, 0, 0]),               // fixed phase moved
            X.board([6, 0, 0], [0, 0, 24]),              // phase 24
        ]
        for start in badStarts {
            starts.append(start)
            budgets.append(100)
            errors.append(.start("board"))
        }
        #expect(errors.count >= 4)
        for index in 0..<errors.count {
            let error: SculptorSolverError? = Self.refusal(small, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g11.solver", "refusal \(index)")
        }
        // A moved dial of a level without variables is not a board either.
        #expect(Self.refusal(try F.still(), start: X.board([5], [0]), budget: 100) == .start("board"))
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: X.board([6, 0], [0, 0]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: X.board([6, 4, 0], [0, 0, 0]), budget: Solver.maxBudget + 1)
                == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: F.voidCutSetting, budget: 1) == nil)
        #expect(Self.refusal(small, start: small.startSetting, budget: 100) == nil)
    }

    // MARK: The impossibility flag

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        // r03-g11-fx-small flagged certifiedImpossible: the physical search still finds the witness, and the witness
        // says it contradicts the flag, from the start (solved) and from the solution (trivial).
        let flagged: Level = try X.flaggedSmall()
        #expect(flagged.certifiedImpossible)
        let solved: SculptorSolverResult = try Solver.solve(flagged)
        #expect(Self.kind(solved) == "solved")
        #expect(Self.witness(solved)?.contradictsFlag == true)
        #expect(Self.witness(solved)?.target == F.fxSolution)
        let trivial: SculptorSolverResult = try Solver.solve(flagged, start: F.fxSolution)
        #expect(Self.kind(trivial) == "trivial")
        #expect(Self.witness(trivial)?.contradictsFlag == true)
        // The same level unflagged, and every unflagged level with a witness, gives false.
        #expect(Self.witness(try Solver.solve(try F.fxSmall()))?.contradictsFlag == false)
        for level in try X.small() where !level.certifiedImpossible {
            if let w = Self.witness(try Solver.solve(level)) {
                #expect(w.contradictsFlag == false, "\(level.id)")
            }
        }
        // A flagged level with no solving setting is unsolvable: the flag is honest and nothing contradicts it.
        #expect(Self.kind(try Solver.solve(try F.cxOrder())) == "unsolvable")
        #expect(Self.kind(try Solver.solve(try X.cxBlocked())) == "unsolvable")
    }
}
