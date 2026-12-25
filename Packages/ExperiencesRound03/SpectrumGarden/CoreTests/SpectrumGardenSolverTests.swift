// SpectrumGardenSolverTests — feature R03-G13-02 T-R03G1302-003 (agent C) (FR-R03G1302-001 … 004, 007, 011;
// SC-R03G1302-001 … 003, 008; clarifications Q1 … Q5; spec §Model predictions, §Counterexamples 1 … 3, §Edge Cases;
// contracts/spectrum-garden-solver.md). The solver against one in-test brute force (`GardenSolverFixtures.brute`) over
// every hue vector of `SpectrumGardenLight.variables` (odometer order, the last variable fastest), each vector turned
// into a setting by `SpectrumGardenLight.setting(_:values:)` and judged with `physicalJudge == .solved` only, costed by
// Σ of the ring distance min(d, 12 − d) from the start hues, ties by the changed variables, then by the first vector
// met (the lexicographically least). Every R03-G13-01 fixture (`GardenFixtures`), the four counterexample levels of
// this feature (r03-g13-cx-turn-down, -cx-together, -cx-root and -cx-still) and the 20 small levels sf-* give the same
// result kind, target, turn count, changed variables and solution count; the turns run variable by variable in
// `variables` order with the ring plan of each lamp (+1 on a tie at 6) and are accepted one by one by
// `SpectrumGardenPuzzle.apply` from the start, ending at the target. `isBoard` accepts every start and every
// brute-forced setting and refuses a wrong hue count, a hue of −1 or 12 and a moved pinned lamp; the pruning search
// equals plain enumeration (the internal `checkAtFullDepth` variant, whose work is 1 + 12 + 12² + …); budgets below
// the need give `undecided(work: budget)`; a solving start gives `trivial` with 0 turns; refusals carry
// "r3-g13.solver", the budget checked first; `contradictsFlag` is true exactly for a witness on a
// `certifiedImpossible` level.
//
// Expected values: the §Model predictions table (verdict, turns, solutions, work, certificate entries, target hues,
// turns and contrast) for the ten fixed levels, the counterexamples and the 20 small levels (field for field, with
// their dead ends per constraint) all come from the independent model of the R03-G13-01 rules and the shared search
// (lead scripts g1302: model.py, predictions.md, 2026-12-25), which reproduces 192 R03-G13-01 pins. r03-g13-cx-still
// is the clarify session's level (Q5); its two dead ends at constraint 1 (hues 6 and 7 open an unmarked flower) are
// derived from the rules, the rest is the model's. Every other expectation is derived from the brute force. `tall()`
// and `wide()` (248,832 settings each) are enumerated once (`tallEnumeration`, `wideEnumeration`). The replay tests
// (SpectrumGardenReplayTests) reuse ``GardenSolverFixtures``. Explicit types, plain loops, fixed values; no random
// source, no clock.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

/// The shared solver-test fixtures: the brute force (with the one-time enumeration of the two largest fixtures), the
/// turn builders, the result accessors, the counterexample levels and the small levels with the independent model's
/// notes. Internal so that the replay tests reuse them.
enum GardenSolverFixtures {
    typealias Level = SpectrumGardenLevel
    typealias E = SpectrumGardenError
    typealias F = GardenFixtures
    typealias Light = SpectrumGardenLight
    typealias Puzzle = SpectrumGardenPuzzle
    typealias Solver = SpectrumGardenSolver

    /// The hues of the ring: 12.
    static let hues: Int = 12

    /// The most settings of a "small" level (each sf-* level, the counterexamples and most fixtures): 1,728.
    static let smallLimit: Int = 1_728

    // MARK: Turns

    /// The turn of the lamp on bed `bed` by `direction` (+1 or −1).
    static func turn(_ bed: Int, _ direction: Int) -> DialTurn {
        guard let result = DialTurn(control: bed, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return result
    }

    /// `count` turns of the lamp on bed `bed` by `direction`.
    static func turns(_ bed: Int, _ direction: Int, _ count: Int) -> [DialTurn] {
        var result: [DialTurn] = []
        for _ in 0..<count { result.append(turn(bed, direction)) }
        return result
    }

    /// The model's text of a turn: "b" + the bed, a space and "+1" or "-1" (for example "b0 +1").
    static func text(_ move: DialTurn) -> String {
        "b" + String(move.control) + (move.direction > 0 ? " +1" : " -1")
    }

    /// The model's run form of turns: each run of equal turns as its text, with " x<count>" when longer than one
    /// (for example ["b0 +1 x3", "b2 -1 x2"]).
    static func runs(_ moves: [DialTurn]) -> [String] {
        var result: [String] = []
        var index: Int = 0
        while index < moves.count {
            var count: Int = 1
            while index + count < moves.count && moves[index + count] == moves[index] { count += 1 }
            result.append(text(moves[index]) + (count > 1 ? " x" + String(count) : ""))
            index += count
        }
        return result
    }

    /// The model's text of a contrast: the turn's text, " -> " and the reason's canonical text; nil for none.
    static func contrastText(_ contrast: GardenContrast?) -> String? {
        guard let contrast = contrast else { return nil }
        return text(contrast.move) + " -> " + contrast.reason.canonicalText
    }

    // MARK: Settings and costs

    /// The setting of hues `hues`.
    static func board(_ hues: [Int]) -> GardenSetting {
        GardenSetting(hues: hues)
    }

    /// The hue of each variable (turnable lamp, `variables` order) in `board`, a board of the level.
    static func values(_ level: Level, _ board: GardenSetting) -> [Int] {
        var result: [Int] = []
        for lamp in Light.variables(level) {
            guard let index = level.lamps.firstIndex(of: lamp), index < board.hues.count else {
                preconditionFailure("\(level.id): \(board.line) is not a board")
            }
            result.append(board.hues[index])
        }
        return result
    }

    /// The setting of a full hue vector (`SpectrumGardenLight.setting`; pinned lamps at their level hue).
    static func setting(_ level: Level, values: [Int]) -> GardenSetting {
        guard let result = Light.setting(level, values: values) else {
            preconditionFailure("\(level.id): \(values) is not a full hue vector")
        }
        return result
    }

    /// The number of hue vectors: 12 to the power of the variable count.
    static func settingCount(_ level: Level) -> Int {
        var total: Int = 1
        for _ in Light.variables(level) { total *= hues }
        return total
    }

    /// The hue vector number `index` in odometer order (the last variable fastest).
    static func vector(_ level: Level, index: Int) -> [Int] {
        let count: Int = Light.variables(level).count
        var result: [Int] = Array(repeating: 0, count: count)
        var rest: Int = index
        var position: Int = count - 1
        while position >= 0 {
            result[position] = rest % hues
            rest /= hues
            position -= 1
        }
        return result
    }

    /// Every setting of `level` in odometer order.
    static func settings(_ level: Level) -> [GardenSetting] {
        var result: [GardenSetting] = []
        for index in 0..<settingCount(level) { result.append(setting(level, values: vector(level, index: index))) }
        return result
    }

    /// The forward distance ((to − from) mod 12 + 12) mod 12, written here without `RingTurns`.
    static func forward(_ from: Int, _ to: Int) -> Int {
        ((to - from) % hues + hues) % hues
    }

    /// The ring cost min(d, 12 − d) of one lamp, d the forward distance.
    static func ring(_ from: Int, _ to: Int) -> Int {
        let d: Int = forward(from, to)
        return min(d, hues - d)
    }

    /// The summed ring cost and the changed variables from hue vector `from` to `to`.
    static func cost(from: [Int], to: [Int]) -> (turns: Int, changed: Int) {
        var turns: Int = 0
        var changed: Int = 0
        for index in 0..<min(from.count, to.count) {
            turns += ring(from[index], to[index])
            if from[index] != to[index] { changed += 1 }
        }
        return (turns, changed)
    }

    // MARK: Enumeration and brute force

    /// One enumeration of every hue vector of a level: the solving vectors in odometer order, the number of vectors
    /// and the number whose setting `isBoard` refused (or `setting(_:values:)` did not build; 0 when correct).
    struct Enumeration: Sendable {
        let level: Level
        let settings: Int
        let solutions: [[Int]]
        let nonBoards: Int
    }

    /// Every hue vector of `level` through `setting(_:values:)`, judged with `physicalJudge == .solved` only, each
    /// setting also checked with `isBoard`.
    static func enumerate(_ level: Level) -> Enumeration {
        let count: Int = Light.variables(level).count
        let puzzle: Puzzle = Puzzle(level: level)
        let total: Int = settingCount(level)
        var current: [Int] = Array(repeating: 0, count: count)
        var solutions: [[Int]] = []
        var nonBoards: Int = 0
        for _ in 0..<total {
            if let candidate = Light.setting(level, values: current) {
                if !puzzle.isBoard(candidate) { nonBoards += 1 }
                if Light.physicalJudge(level, candidate) == .solved { solutions.append(current) }
            } else {
                nonBoards += 1
            }
            var slot: Int = count - 1
            while slot >= 0 {
                current[slot] += 1
                if current[slot] < hues { break }
                current[slot] = 0
                slot -= 1
            }
        }
        return Enumeration(level: level, settings: total, solutions: solutions, nonBoards: nonBoards)
    }

    /// The enumeration of fixture `id` (precondition: it loads).
    static func enumerateFixture(_ id: String) -> Enumeration {
        do {
            return enumerate(try fixture(id))
        } catch {
            preconditionFailure("\(id) does not load: \(error)")
        }
    }

    /// r03-g13-tall's enumeration (248,832 settings), computed once per test process.
    static let tallEnumeration: Enumeration = enumerateFixture("r03-g13-tall")

    /// r03-g13-wide's enumeration (248,832 settings), computed once per test process.
    static let wideEnumeration: Enumeration = enumerateFixture("r03-g13-wide")

    /// The enumeration of `level`: the cached one for tall and wide, a fresh one otherwise.
    static func enumeration(_ level: Level) -> Enumeration {
        if level.id == "r03-g13-tall" && level == tallEnumeration.level { return tallEnumeration }
        if level.id == "r03-g13-wide" && level == wideEnumeration.level { return wideEnumeration }
        return enumerate(level)
    }

    /// What the brute force found from one start.
    struct Brute: Equatable, Sendable {
        /// The number of solving settings.
        let count: Int
        /// The cheapest solving setting, nil when none solves.
        let target: GardenSetting?
        /// Its hue vector (empty when there is none).
        let values: [Int]
        /// Its summed ring cost from the start (0 when there is none).
        let cost: Int
        /// Its variables whose hue differs from the start's (0 when there is none).
        let changed: Int
        /// Every solving hue vector, in odometer order.
        let solutions: [[Int]]
    }

    /// Every setting of `level` judged with `physicalJudge == .solved` only; the best is the least (summed ring cost
    /// from `start` (default the level's start), changed variables), the first met (the least vector) on a tie.
    static func brute(_ level: Level, start: GardenSetting? = nil) -> Brute {
        let origin: [Int] = values(level, start ?? level.startSetting)
        let found: Enumeration = enumeration(level)
        var best: [Int]? = nil
        var bestCost: Int = 0
        var bestChanged: Int = 0
        for candidate in found.solutions {
            let c: (turns: Int, changed: Int) = cost(from: origin, to: candidate)
            let better: Bool = c.turns < bestCost || (c.turns == bestCost && c.changed < bestChanged)
            if best == nil || better {
                best = candidate
                bestCost = c.turns
                bestChanged = c.changed
            }
        }
        guard let chosen = best else {
            return Brute(count: 0, target: nil, values: [], cost: 0, changed: 0, solutions: [])
        }
        return Brute(count: found.solutions.count, target: setting(level, values: chosen), values: chosen,
                     cost: bestCost, changed: bestChanged, solutions: found.solutions)
    }

    /// The turns of clarification 3 from `start` to `target`: lamp by lamp in `variables` order, +1 repeated d times
    /// when the forward distance d ≤ 12 − d (a tie at 6 turns +1), otherwise −1 repeated 12 − d times.
    static func expectedMoves(_ level: Level, from start: GardenSetting, to target: GardenSetting) -> [DialTurn] {
        let lamps: [Int] = Light.variables(level)
        let from: [Int] = values(level, start)
        let to: [Int] = values(level, target)
        var result: [DialTurn] = []
        for index in 0..<lamps.count {
            let d: Int = forward(from[index], to[index])
            if d <= hues - d {
                result += turns(lamps[index], 1, d)
            } else {
                result += turns(lamps[index], -1, hues - d)
            }
        }
        return result
    }

    /// The first puzzle move from `target` (`moves(in:)` order) that the puzzle accepts and whose setting does not
    /// solve physically, with that judgement; nil when every accepted move still solves.
    static func expectedContrast(_ level: Level, target: GardenSetting) -> GardenContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: GardenJudgement = Light.physicalJudge(level, next)
            if judgement != .solved { return GardenContrast(move: move, reason: judgement) }
        }
        return nil
    }

    /// The moves applied one by one through `SpectrumGardenPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: GardenSetting, _ moves: [DialTurn]) -> GardenSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: GardenSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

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

    /// The dead ends of `certificate` per constraint: [constraint 0, constraint 1].
    static func deadEnds(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 2 { result[constraint] += 1 }
        }
        return result
    }

    // MARK: Level building

    /// A level through the level initializer (`pattern` the marked flower beds, `panes` one transfer per lamp–flower
    /// pair in `CellGrid.pairs` order, as in the model).
    static func make(_ id: String, _ rows: Int, _ columns: Int, lamps: [Int], flowers: [Int], hues: [Int],
                     pinned: [Int], blooms: [Int], pattern: [Int], panes: [Int], budget: Int,
                     flagged: Bool = false) throws(E) -> Level {
        try Level(id: id, rows: rows, columns: columns, lamps: lamps, flowers: flowers, lampHues: hues,
                  pinned: pinned, blooms: blooms, pattern: pattern, panes: panes, budget: budget,
                  certifiedImpossible: flagged)
    }

    /// The R03-G13-01 fixture `id` (``GardenFixtures``).
    static func fixture(_ id: String) throws(E) -> Level {
        switch id {
        case "r03-g13-fx-small": return try F.fxSmall()
        case "r03-g13-cx-twins": return try F.cxTwins()
        case "r03-g13-cx-shadow": return try F.cxShadow()
        case "r03-g13-cx-wrap": return try F.cxWrap()
        case "r03-g13-pair": return try F.pair()
        case "r03-g13-belt": return try F.belt()
        case "r03-g13-quad": return try F.quad()
        case "r03-g13-star": return try F.star()
        case "r03-g13-tall": return try F.tall()
        case "r03-g13-wide": return try F.wide()
        default: preconditionFailure("unknown fixture \(id)")
        }
    }

    // MARK: Counterexample levels (spec §Counterexamples, clarify Q5)

    /// r03-g13-cx-turn-down (counterexample 1, 12 settings): 2 × 2, lamps r0c0 (hue 1) and r1c1 (hue 5, pinned), one
    /// marked flower r0c1 with bloom 3, panes 0, 0, budget 6. Only hue 10 on r0c0 solves: r0c0 −1 three times.
    static func cxTurnDown() throws(E) -> Level {
        try make("r03-g13-cx-turn-down", 2, 2, lamps: [0, 3], flowers: [1], hues: [1, 5], pinned: [3], blooms: [3],
                 pattern: [1], panes: [0, 0], budget: 6)
    }

    /// r03-g13-cx-together (counterexample 2, 144 settings): 2 × 3, lamps r0c0 and r0c2 (hues 0, 0), flowers r0c1
    /// (marked), r1c0 and r1c2, every bloom 2, every pane 0, budget 6. Only hues 1, 1 cost 2 without a stray flower.
    static func cxTogether() throws(E) -> Level {
        try make("r03-g13-cx-together", 2, 3, lamps: [0, 2], flowers: [1, 3, 5], hues: [0, 0], pinned: [],
                 blooms: [2, 2, 2], pattern: [1], panes: [0, 0, 0, 0], budget: 6)
    }

    /// r03-g13-cx-root (counterexample 3, 12 settings, `certifiedImpossible`): 2 × 3, lamps r0c0 (hue 4, pinned) and
    /// r0c2 (hue 0), marked flowers r1c0 (bloom 7) and r1c2 (bloom 0), panes 0, 0, budget 6. The empty prefix is
    /// refuted by constraint 0 (r1c0 lit by the pinned lamp alone, mix 4).
    static func cxRoot() throws(E) -> Level {
        try make("r03-g13-cx-root", 2, 3, lamps: [0, 2], flowers: [3, 5], hues: [4, 0], pinned: [0], blooms: [7, 0],
                 pattern: [3, 5], panes: [0, 0], budget: 6, flagged: true)
    }

    /// r03-g13-cx-still (clarify Q5, 12 settings): 2 × 3, lamps r0c0 (hue 6) and r0c2 (hue 0, pinned), flowers r0c1,
    /// r1c0 and r1c2 with blooms 7, 6, 0, only r1c2 marked, four panes 0, budget 6. Every r0c0 hue but 6 and 7 solves;
    /// from hues 0, 0 both turns still solve, so there is no contrast.
    static func cxStill() throws(E) -> Level {
        try make("r03-g13-cx-still", 2, 3, lamps: [0, 2], flowers: [1, 3, 5], hues: [6, 0], pinned: [2],
                 blooms: [7, 6, 0], pattern: [5], panes: [0, 0, 0, 0], budget: 6)
    }

    // MARK: Level sets

    /// The R03-G13-01 fixtures, in ``GardenFixtures/ids`` order.
    static func fixtureLevels() throws(E) -> [Level] {
        try F.fixtures()
    }

    /// The counterexample levels of this feature, in ``counterNotes`` order.
    static func counterexamples() throws(E) -> [Level] {
        [try cxTurnDown(), try cxTogether(), try cxRoot(), try cxStill()]
    }

    /// The 20 small levels, in ``sfIDs`` order.
    static func sfLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in sfIDs { levels.append(try sf(id)) }
        return levels
    }

    /// Every level of the solver tests: the fixtures, the counterexamples and the small levels.
    static func all() throws(E) -> [Level] {
        try fixtureLevels() + counterexamples() + sfLevels()
    }

    /// The levels with at most `limit` settings (default ``smallLimit``), in ``all()`` order.
    static func small(limit: Int = smallLimit) throws(E) -> [Level] {
        var result: [Level] = []
        for level in try all() where settingCount(level) <= limit { result.append(level) }
        return result
    }

    // MARK: The small levels and the model's notes

    /// The ids of the 20 small levels, in the model's order; the name gives the class it was chosen for.
    static let sfIDs: [String] = [
        "sf-one-unique", "sf-wrap-down", "sf-wrap-up", "sf-tie-six", "sf-tie-six-wrap", "sf-over-budget", "sf-trivial",
        "sf-lex-tie", "sf-flag-false", "sf-shared-together", "sf-fewer-changed", "sf-twins-open", "sf-twins-flagged",
        "sf-shadow-open", "sf-root-closed", "sf-root-stray", "sf-e3-unique", "sf-e3-several", "sf-e3-none",
        "sf-e3-tie-wrap",
    ]

    /// The small level `id`, transcribed field for field from the model (predictions.md).
    static func sf(_ id: String) throws(E) -> Level {
        let one: [Int] = [0, 3]
        let wide: [Int] = [0, 2]
        let nine: [Int] = [0, 2, 4, 6, 8]
        let petals: [Int] = [1, 3, 5, 7]
        switch id {
        case "sf-one-unique":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [4, 2], pinned: [3], blooms: [9], pattern: [1],
                            panes: [0, 0], budget: 6)
        case "sf-wrap-down":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [0, 5], pinned: [3], blooms: [4], pattern: [1],
                            panes: [0, 0], budget: 6)
        case "sf-wrap-up":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [11, 5], pinned: [3], blooms: [6], pattern: [1],
                            panes: [0, 0], budget: 6)
        case "sf-tie-six":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [0, 5], pinned: [3], blooms: [11], pattern: [1],
                            panes: [0, 0], budget: 6)
        case "sf-tie-six-wrap":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [9, 5], pinned: [3], blooms: [8], pattern: [1],
                            panes: [0, 0], budget: 6)
        case "sf-over-budget":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [0, 5], pinned: [3], blooms: [11], pattern: [1],
                            panes: [0, 0], budget: 3)
        case "sf-trivial":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [4, 2], pinned: [3], blooms: [9], pattern: [1],
                            panes: [0, 0], budget: 6)
        case "sf-lex-tie":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [2, 3], pinned: [], blooms: [9], pattern: [1],
                            panes: [1, 2], budget: 6)
        case "sf-flag-false":
            return try make(id, 2, 2, lamps: one, flowers: [1], hues: [2, 3], pinned: [], blooms: [9], pattern: [1],
                            panes: [1, 2], budget: 6, flagged: true)
        case "sf-shared-together":
            return try make(id, 2, 3, lamps: wide, flowers: [1, 3, 5], hues: [0, 0], pinned: [], blooms: [2, 2, 2],
                            pattern: [1], panes: [0, 0, 0, 0], budget: 6)
        case "sf-fewer-changed":
            return try make(id, 2, 3, lamps: wide, flowers: [1, 3, 5], hues: [0, 0], pinned: [], blooms: [2, 7, 2],
                            pattern: [1], panes: [0, 0, 0, 0], budget: 6)
        case "sf-twins-open":
            return try make(id, 2, 2, lamps: one, flowers: [1, 2], hues: [1, 2], pinned: [], blooms: [5, 9],
                            pattern: [1, 2], panes: [0, 0, 0, 0], budget: 6)
        case "sf-twins-flagged":
            return try make(id, 2, 2, lamps: one, flowers: [1, 2], hues: [1, 2], pinned: [], blooms: [5, 9],
                            pattern: [1, 2], panes: [0, 0, 0, 0], budget: 6, flagged: true)
        case "sf-shadow-open":
            return try make(id, 2, 2, lamps: one, flowers: [1, 2], hues: [1, 2], pinned: [], blooms: [5, 5],
                            pattern: [1], panes: [0, 0, 0, 0], budget: 6)
        case "sf-root-closed":
            return try make(id, 2, 3, lamps: wide, flowers: [3, 5], hues: [4, 0], pinned: [0], blooms: [7, 0],
                            pattern: [3, 5], panes: [0, 0], budget: 6, flagged: true)
        case "sf-root-stray":
            return try make(id, 2, 3, lamps: wide, flowers: [3, 5], hues: [4, 0], pinned: [0], blooms: [4, 3],
                            pattern: [5], panes: [0, 0], budget: 6)
        case "sf-e3-unique":
            return try make(id, 3, 3, lamps: nine, flowers: petals, hues: [7, 1, 5, 3, 3], pinned: [4, 8],
                            blooms: [9, 3, 10, 9], pattern: [1, 3, 7], panes: [1, 11, 9, 5, 11, 3, 10, 7, 1, 3, 10, 8],
                            budget: 30)
        case "sf-e3-several":
            return try make(id, 3, 3, lamps: nine, flowers: petals, hues: [11, 7, 7, 2, 6], pinned: [4, 8],
                            blooms: [7, 2, 0, 5], pattern: [1, 3], panes: [5, 4, 4, 3, 1, 0, 10, 3, 5, 7, 6, 8],
                            budget: 30)
        case "sf-e3-none":
            return try make(id, 3, 3, lamps: nine, flowers: petals, hues: [11, 2, 11, 10, 4], pinned: [4, 8],
                            blooms: [7, 1, 2, 8], pattern: [1, 3, 5, 7], panes: [6, 6, 4, 4, 3, 1, 1, 2, 4, 1, 3, 0],
                            budget: 30)
        case "sf-e3-tie-wrap":
            return try make(id, 3, 3, lamps: nine, flowers: petals, hues: [10, 4, 11, 1, 4], pinned: [4, 8],
                            blooms: [9, 3, 0, 1], pattern: [3, 5, 7], panes: [5, 6, 8, 10, 9, 6, 8, 1, 2, 2, 11, 2],
                            budget: 30)
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }

    /// sf-no-turnable (the model's 21st case): both lamps pinned, refused at load with "r3-g13.arrangements".
    static func sfNoTurnable() throws(E) -> Level {
        try make("sf-no-turnable", 2, 2, lamps: [0, 3], flowers: [1], hues: [4, 2], pinned: [0, 3], blooms: [9],
                 pattern: [1], panes: [0, 0], budget: 6)
    }

    /// One note of the independent model on a level (default budget): the solver start's hues (nil: the level's
    /// start), result kind, solution count, turn count, changed variables, work, certificate entries, dead ends per
    /// constraint [0, 1], target hues (nil for none), the turns in run form, the contrast's text (nil for none) and
    /// `contradictsFlag`.
    struct SolverNote: Sendable {
        let id: String
        let start: [Int]?
        let kind: String
        let solutions: Int
        let moves: Int
        let changed: Int
        let work: Int
        let entries: Int
        let deadEnds: [Int]
        let target: [Int]?
        let steps: [String]
        let contrast: String?
        let flag: Bool
    }

    /// A note with a witness.
    static func solvedNote(_ id: String, start: [Int]? = nil, kind: String = "solved", solutions: Int, moves: Int,
                           changed: Int, work: Int, entries: Int, deadEnds: [Int], target: [Int], steps: [String],
                           contrast: String?, flag: Bool = false) -> SolverNote {
        SolverNote(id: id, start: start, kind: kind, solutions: solutions, moves: moves, changed: changed, work: work,
                   entries: entries, deadEnds: deadEnds, target: target, steps: steps, contrast: contrast, flag: flag)
    }

    /// A note without a witness (unsolvable).
    static func unsolvableNote(_ id: String, work: Int, entries: Int, deadEnds: [Int]) -> SolverNote {
        SolverNote(id: id, start: nil, kind: "unsolvable", solutions: 0, moves: 0, changed: 0, work: work,
                   entries: entries, deadEnds: deadEnds, target: nil, steps: [], contrast: nil, flag: false)
    }

    /// The contrast text "b0 +1 -> mismatched:1:", the most common one.
    static let b0Closes1: String = "b0 +1 -> mismatched:1:"

    /// The model's notes on the ten fixed levels (spec §Model predictions), in ``GardenFixtures/ids`` order.
    static let fixedNotes: [SolverNote] = [
        solvedNote("r03-g13-fx-small", solutions: 1, moves: 5, changed: 2, work: 169, entries: 155,
                   deadEnds: [154, 0], target: [1, 0, 1, 7, 5], steps: ["b0 +1 x3", "b2 -1 x2"], contrast: b0Closes1),
        unsolvableNote("r03-g13-cx-twins", work: 157, entries: 144, deadEnds: [144, 0]),
        unsolvableNote("r03-g13-cx-shadow", work: 157, entries: 144, deadEnds: [132, 12]),
        solvedNote("r03-g13-cx-wrap", solutions: 12, moves: 1, changed: 1, work: 157, entries: 144,
                   deadEnds: [132, 0], target: [7, 9], steps: ["b3 +1"], contrast: b0Closes1),
        solvedNote("r03-g13-pair", solutions: 1, moves: 6, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [1, 7], steps: ["b0 +1 x6"], contrast: b0Closes1),
        solvedNote("r03-g13-belt", solutions: 1, moves: 11, changed: 2, work: 25, entries: 23, deadEnds: [22, 0],
                   target: [10, 6, 11, 8, 5, 8], steps: ["b2 +1 x6", "b8 +1 x5"], contrast: "b2 +1 -> mismatched:3:"),
        solvedNote("r03-g13-quad", solutions: 11, moves: 11, changed: 3, work: 289, entries: 265, deadEnds: [252, 2],
                   target: [9, 1, 2, 7, 7], steps: ["b0 +1 x6", "b2 -1 x2", "b9 +1 x3"], contrast: b0Closes1),
        solvedNote("r03-g13-star", solutions: 1, moves: 10, changed: 3, work: 37, entries: 34, deadEnds: [33, 0],
                   target: [3, 8, 8, 5, 4], steps: ["b6 -1", "b8 +1 x5", "b18 +1 x4"],
                   contrast: "b6 +1 -> mismatched:7,11:"),
        solvedNote("r03-g13-tall", solutions: 12, moves: 11, changed: 4, work: 313, entries: 287, deadEnds: [274, 1],
                   target: [2, 1, 5, 7, 3, 3, 11], steps: ["b0 -1", "b2 +1", "b11 +1 x4", "b17 +1 x5"],
                   contrast: b0Closes1),
        solvedNote("r03-g13-wide", solutions: 11, moves: 10, changed: 4, work: 61, entries: 56, deadEnds: [44, 1],
                   target: [7, 3, 11, 6, 8, 8, 5, 1], steps: ["b0 -1 x2", "b8 +1", "b21 -1 x5", "b27 +1 x2"],
                   contrast: b0Closes1),
    ]

    /// The model's notes on the counterexample levels, in ``counterexamples()`` order (cx-still from the clarify
    /// session; its dead ends derived, see the file header).
    static let counterNotes: [SolverNote] = [
        solvedNote("r03-g13-cx-turn-down", solutions: 1, moves: 3, changed: 1, work: 13, entries: 12,
                   deadEnds: [11, 0], target: [10, 5], steps: ["b0 -1 x3"], contrast: b0Closes1),
        solvedNote("r03-g13-cx-together", solutions: 10, moves: 2, changed: 2, work: 145, entries: 133,
                   deadEnds: [121, 2], target: [1, 1], steps: ["b0 +1", "b2 +1"], contrast: "b0 +1 -> mismatched:1:3"),
        unsolvableNote("r03-g13-cx-root", work: 1, entries: 1, deadEnds: [1, 0]),
        solvedNote("r03-g13-cx-still", solutions: 10, moves: 1, changed: 1, work: 13, entries: 12, deadEnds: [0, 2],
                   target: [5, 0], steps: ["b0 -1"], contrast: "b0 +1 -> mismatched::3"),
    ]

    /// The model's notes on the small levels, in ``sfIDs`` order.
    static let sfNotes: [SolverNote] = [
        solvedNote("sf-one-unique", solutions: 1, moves: 3, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [7, 2], steps: ["b0 +1 x3"], contrast: b0Closes1),
        solvedNote("sf-wrap-down", solutions: 1, moves: 1, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [11, 5], steps: ["b0 -1"], contrast: b0Closes1),
        solvedNote("sf-wrap-up", solutions: 1, moves: 2, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [1, 5], steps: ["b0 +1 x2"], contrast: b0Closes1),
        solvedNote("sf-tie-six", solutions: 1, moves: 6, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [6, 5], steps: ["b0 +1 x6"], contrast: b0Closes1),
        solvedNote("sf-tie-six-wrap", solutions: 1, moves: 6, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [3, 5], steps: ["b0 +1 x6"], contrast: b0Closes1),
        solvedNote("sf-over-budget", solutions: 1, moves: 6, changed: 1, work: 13, entries: 12, deadEnds: [11, 0],
                   target: [6, 5], steps: ["b0 +1 x6"], contrast: b0Closes1),
        solvedNote("sf-trivial", start: [7, 2], kind: "trivial", solutions: 1, moves: 0, changed: 0, work: 13,
                   entries: 12, deadEnds: [11, 0], target: [7, 2], steps: [], contrast: b0Closes1),
        solvedNote("sf-lex-tie", solutions: 12, moves: 1, changed: 1, work: 157, entries: 144, deadEnds: [132, 0],
                   target: [2, 4], steps: ["b3 +1"], contrast: b0Closes1),
        solvedNote("sf-flag-false", solutions: 12, moves: 1, changed: 1, work: 157, entries: 144, deadEnds: [132, 0],
                   target: [2, 4], steps: ["b3 +1"], contrast: b0Closes1, flag: true),
        solvedNote("sf-shared-together", solutions: 10, moves: 2, changed: 2, work: 145, entries: 133,
                   deadEnds: [121, 2], target: [1, 1], steps: ["b0 +1", "b2 +1"], contrast: "b0 +1 -> mismatched:1:3"),
        solvedNote("sf-fewer-changed", solutions: 10, moves: 2, changed: 1, work: 145, entries: 133,
                   deadEnds: [121, 2], target: [2, 0], steps: ["b0 +1 x2"], contrast: b0Closes1),
        unsolvableNote("sf-twins-open", work: 157, entries: 144, deadEnds: [144, 0]),
        unsolvableNote("sf-twins-flagged", work: 157, entries: 144, deadEnds: [144, 0]),
        unsolvableNote("sf-shadow-open", work: 157, entries: 144, deadEnds: [132, 12]),
        unsolvableNote("sf-root-closed", work: 1, entries: 1, deadEnds: [1, 0]),
        unsolvableNote("sf-root-stray", work: 1, entries: 1, deadEnds: [0, 1]),
        solvedNote("sf-e3-unique", solutions: 1, moves: 10, changed: 3, work: 289, entries: 265, deadEnds: [263, 1],
                   target: [4, 9, 5, 6, 3], steps: ["b0 -1 x3", "b2 -1 x4", "b6 +1 x3"],
                   contrast: "b0 +1 -> mismatched:1,3:"),
        solvedNote("sf-e3-several", solutions: 10, moves: 6, changed: 2, work: 289, entries: 265, deadEnds: [253, 2],
                   target: [3, 9, 7, 2, 6], steps: ["b0 +1 x4", "b2 +1 x2"], contrast: "b0 +1 -> mismatched:1,3:"),
        unsolvableNote("sf-e3-none", work: 169, entries: 155, deadEnds: [155, 0]),
        solvedNote("sf-e3-tie-wrap", solutions: 1, moves: 14, changed: 3, work: 289, entries: 265, deadEnds: [263, 1],
                   target: [1, 9, 11, 7, 4], steps: ["b0 +1 x3", "b2 +1 x5", "b6 +1 x6"],
                   contrast: "b0 +1 -> mismatched:3:1"),
    ]

    /// The solver start of `note` on `level`: the note's hues, or the level's start.
    static func start(_ note: SolverNote, _ level: Level) -> GardenSetting {
        guard let hues = note.start else { return level.startSetting }
        return GardenSetting(hues: hues)
    }
}

/// The Spectrum Garden solver against the brute force, the independent model's notes, the counterexamples, the
/// pruning-free enumeration, the budget, the refusals and the impossibility flag (T-R03G1302-003).
@Suite struct SpectrumGardenSolverTests {
    typealias Level = SpectrumGardenLevel
    typealias Solver = SpectrumGardenSolver
    typealias Light = SpectrumGardenLight
    typealias Puzzle = SpectrumGardenPuzzle
    typealias F = GardenFixtures
    typealias X = GardenSolverFixtures

    /// The most settings a level may have for the every-board-as-start test: 144.
    static let startLimit: Int = 144

    /// The most settings a level may have for the plain-enumeration comparison: 20,736 (r03-g13-quad).
    static let plainLimit: Int = 20_736

    // MARK: Helpers

    /// The parts both search modes must agree on (not the work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let target: GardenSetting?
        let moves: [DialTurn]
        let changed: Int
        let solutions: Int
        let contrast: GardenContrast?
        let contradictsFlag: Bool
        let listed: [[Int]]?
        let sizes: [Int]?
    }

    /// The summary of `result`.
    static func summary(_ result: GardenSolverResult) -> Summary {
        let proof: ProductRefutation? = X.certificate(result)
        guard let w = X.witness(result) else {
            return Summary(kind: X.kind(result), target: nil, moves: [], changed: -1, solutions: 0, contrast: nil,
                           contradictsFlag: false, listed: proof?.solutions, sizes: proof?.domainSizes)
        }
        return Summary(kind: X.kind(result), target: w.target, moves: w.moves, changed: w.changedVariables,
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

    /// The nodes of plain enumeration: the root plus, per depth d, 12 to the power d.
    static func plainNodes(_ level: Level) -> Int {
        var nodes: Int = 1
        var layer: Int = 1
        for _ in Light.variables(level) {
            layer *= X.hues
            nodes += layer
        }
        return nodes
    }

    /// The count `RefutationChecker.verify` gives `certificate` with the light's public judgements (`violates` per
    /// named constraint, a solution through `setting(_:values:)` and the full `firstViolation`).
    static func checkedCount(_ level: Level, _ certificate: ProductRefutation) throws -> Int {
        let variables: Int = Light.variables(level).count
        return try RefutationChecker.verify(certificate, violates: { (prefix: [Int], constraint: Int) -> Bool in
            prefix.count <= variables && Light.violates(level, prefix: prefix, constraint: constraint)
        }, solves: { (values: [Int]) -> Bool in
            guard values.count == variables, Light.setting(level, values: values) != nil else { return false }
            return Light.firstViolation(level, prefix: values) == nil
        })
    }

    /// The domain sizes of `level`'s certificate: 12 per variable.
    static func sizes(_ level: Level) -> [Int] {
        Array(repeating: X.hues, count: Light.variables(level).count)
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(GardenSolverError.budget(0).reasonCode == "r3-g13.solver")
        #expect(GardenSolverError.start("board").reasonCode == "r3-g13.solver")
    }

    @Test func levelsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try X.fixtureLevels() { fixtureIDs.append(level.id) }
        #expect(fixtureIDs == F.ids)
        var counterIDs: [String] = []
        for level in try X.counterexamples() { counterIDs.append(level.id) }
        #expect(counterIDs == ["r03-g13-cx-turn-down", "r03-g13-cx-together", "r03-g13-cx-root", "r03-g13-cx-still"])
        let counterSettings: [Int] = [12, 144, 12, 12]
        let counters: [Level] = try X.counterexamples()
        for index in 0..<counters.count {
            #expect(counters[index].settingCount == counterSettings[index], "\(counters[index].id)")
            #expect(X.counterNotes[index].id == counters[index].id)
        }
        let small: [Level] = try X.sfLevels()
        #expect(small.count == 20)
        #expect(X.sfNotes.count == X.sfIDs.count)
        #expect(X.fixedNotes.count == F.ids.count)
        var seen: Set<String> = []
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var trivial: Int = 0
        var largest: Int = 0
        for index in 0..<small.count {
            let level: Level = small[index]
            let note: X.SolverNote = X.sfNotes[index]
            #expect(level.id == X.sfIDs[index])
            #expect(note.id == level.id)
            #expect(X.settingCount(level) == level.settingCount, "\(level.id)")
            #expect(level.settingCount <= X.smallLimit, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            largest = max(largest, level.settingCount)
            let brute: X.Brute = X.brute(level, start: X.start(note, level))
            if brute.count == 0 { unsolvable += 1 }
            if brute.count == 1 { unique += 1 }
            if brute.count >= 2 { several += 1 }
            if brute.target != nil && brute.cost == 0 { trivial += 1 }
        }
        #expect(largest == 1_728)
        #expect(unsolvable == 6)
        #expect(unique == 9)
        #expect(several == 5)
        #expect(trivial == 1)
    }

    @Test func levelWithoutTurnableLampIsRefusedAtLoad() {
        // The model's 21st small case never reaches the solver: R03-G13-01 refuses it at load.
        do {
            _ = try X.sfNoTurnable()
            Issue.record("sf-no-turnable loaded")
        } catch {
            #expect(error.reasonCode == "r3-g13.arrangements")
            #expect(error.detail == "turnable lamps 0")
        }
    }

    @Test func smallLevelsShowTheirClass() throws {
        // Each name gives the property the level was chosen for; every check is derived from the brute force.
        for index in 0..<X.sfIDs.count {
            let level: Level = try X.sf(X.sfIDs[index])
            let note: X.SolverNote = X.sfNotes[index]
            let label: String = level.id
            let start: GardenSetting = X.start(note, level)
            let from: [Int] = X.values(level, start)
            let brute: X.Brute = X.brute(level, start: start)
            switch label {
            case "sf-one-unique", "sf-e3-unique":
                #expect(brute.count == 1 && brute.cost > 0, "\(label)")
            case "sf-wrap-down":
                // 0 → 11: one −1 turn through the ring; a line count would be 11.
                #expect(from == [0] && brute.values == [11] && brute.cost == 1, "\(label)")
                #expect(abs(brute.values[0] - from[0]) == 11, "\(label)")
            case "sf-wrap-up":
                // 11 → 1: two +1 turns through 0; a line count would be 10.
                #expect(from == [11] && brute.values == [1] && brute.cost == 2, "\(label)")
                #expect(abs(brute.values[0] - from[0]) == 10, "\(label)")
            case "sf-tie-six", "sf-tie-six-wrap":
                // Half way round: both ways cost 6, the plan turns +1.
                #expect(X.forward(from[0], brute.values[0]) == 6, "\(label)")
                #expect(X.expectedMoves(level, from: start, to: X.setting(level, values: brute.values))
                        == X.turns(level.turnableLamps[0], 1, 6), "\(label)")
            case "sf-over-budget":
                #expect(brute.cost > level.budget, "\(label)")
            case "sf-trivial":
                #expect(Light.physicalJudge(level, start) == .solved, "\(label)")
                #expect(Light.physicalJudge(level, level.startSetting) != .solved, "\(label)")
                #expect(brute.count == 1 && brute.cost == 0, "\(label)")
            case "sf-lex-tie", "sf-flag-false":
                var tied: Bool = false
                for vector in brute.solutions where vector != brute.values {
                    let c: (turns: Int, changed: Int) = X.cost(from: from, to: vector)
                    if c.turns == brute.cost && c.changed == brute.changed {
                        #expect(brute.values.lexicographicallyPrecedes(vector), "\(label)")
                        tied = true
                    }
                }
                #expect(tied, "\(label)")
                #expect(level.certifiedImpossible == (label == "sf-flag-false"), "\(label)")
            case "sf-shared-together":
                // The one-lamp moves of the same cost open a stray flower.
                #expect(brute.changed == 2 && brute.cost == 2, "\(label)")
                #expect(!brute.solutions.contains([0, 2]) && !brute.solutions.contains([2, 0]), "\(label)")
            case "sf-fewer-changed":
                // A solution of equal cost changing more lamps comes first in odometer order and loses.
                var earlier: Bool = false
                for vector in brute.solutions where vector.lexicographicallyPrecedes(brute.values) {
                    let c: (turns: Int, changed: Int) = X.cost(from: from, to: vector)
                    if c.turns == brute.cost && c.changed > brute.changed { earlier = true }
                }
                #expect(earlier, "\(label)")
            case "sf-twins-open", "sf-twins-flagged", "sf-shadow-open", "sf-e3-none":
                #expect(brute.count == 0, "\(label)")
                #expect(level.certifiedImpossible == (label == "sf-twins-flagged"), "\(label)")
            case "sf-root-closed":
                #expect(Light.firstViolation(level, prefix: []) == 0, "\(label)")
                #expect(brute.count == 0, "\(label)")
            case "sf-root-stray":
                #expect(Light.firstViolation(level, prefix: []) == 1, "\(label)")
                #expect(brute.count == 0, "\(label)")
            case "sf-e3-several":
                #expect(brute.count >= 2 && brute.cost > 0, "\(label)")
            case "sf-e3-tie-wrap":
                var tie: Bool = false
                var wraps: Bool = false
                for position in 0..<from.count {
                    let d: Int = X.forward(from[position], brute.values[position])
                    if d == 6 { tie = true }
                    if d <= 6 && from[position] + d >= X.hues { wraps = true }
                    if d > 6 && from[position] - (X.hues - d) < 0 { wraps = true }
                }
                #expect(tie && wraps, "\(label)")
            default:
                Issue.record("\(label): unknown class")
            }
            if label.hasPrefix("sf-e3-") { #expect(Light.variables(level).count == 3, "\(label)") }
        }
    }

    // MARK: The board rule

    /// Settings that are not boards of `level`: one hue too few or too many, nothing, every lamp at −1 and at 12, and
    /// every pinned lamp moved one hue up.
    static func nonBoards(_ level: Level) -> [GardenSetting] {
        let start: GardenSetting = level.startSetting
        var probes: [GardenSetting] = []
        probes.append(X.board(Array(start.hues.dropLast())))
        probes.append(X.board(start.hues + [0]))
        probes.append(X.board([]))
        for index in 0..<level.lamps.count {
            var low: GardenSetting = start
            low.hues[index] = -1
            probes.append(low)
            var high: GardenSetting = start
            high.hues[index] = 12
            probes.append(high)
            if level.pinned.contains(level.lamps[index]) {
                var moved: GardenSetting = start
                moved.hues[index] = (start.hues[index] + 1) % X.hues
                probes.append(moved)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        // Every hue vector's setting is a board (the enumeration counts refusals; tall and wide once, cached).
        for level in try X.all() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            let found: X.Enumeration = X.enumeration(level)
            #expect(found.settings == level.settingCount, "\(level.id)")
            #expect(found.nonBoards == 0, "\(level.id)")
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.line)")
            }
        }
        // The solver starts of the notes are boards.
        for note in X.sfNotes {
            let level: Level = try X.sf(note.id)
            #expect(Puzzle(level: level).isBoard(X.start(note, level)), "\(note.id)")
        }
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g13-fx-small: lamps r0c0, r0c2, r1c1 (pinned, hue 1), r2c0, r2c2 (pinned, hue 5).
        let puzzle: Puzzle = Puzzle(level: try F.fxSmall())
        #expect(puzzle.isBoard(X.board([10, 2, 1, 7, 5])))        // the start
        #expect(puzzle.isBoard(F.fxSolution))                     // the solution
        #expect(puzzle.isBoard(X.board([0, 11, 1, 0, 5])))        // turnable lamps at both ends of the ring
        #expect(!puzzle.isBoard(X.board([10, 2, 2, 7, 5])))       // pinned r1c1 moved
        #expect(!puzzle.isBoard(X.board([10, 2, 1, 7, 4])))       // pinned r2c2 moved
        #expect(!puzzle.isBoard(X.board([-1, 2, 1, 7, 5])))       // hue −1
        #expect(!puzzle.isBoard(X.board([10, 12, 1, 7, 5])))      // hue 12
        #expect(!puzzle.isBoard(X.board([10, 2, 1, 7])))          // four hues for five lamps
        #expect(!puzzle.isBoard(X.board([10, 2, 1, 7, 5, 0])))    // six hues for five lamps
        #expect(!puzzle.isBoard(X.board([])))                     // nothing
    }

    // MARK: Witness against the brute force (FR-R03G1302-001 … 004, SC-R03G1302-001)

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try X.all() {
            let start: GardenSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let result: GardenSolverResult = try Solver.solve(level)
            #expect(X.work(result) >= 1 && X.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let target = brute.target else {
                #expect(X.kind(result) == "unsolvable", "\(level.id)")
                #expect(X.certificate(result) != nil, "\(level.id)")
                continue
            }
            #expect(X.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(level.id)")
            guard let w = X.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(X.values(level, w.target) == brute.values, "\(level.id)")
            #expect(w.moveCount == brute.cost, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedVariables == brute.changed, "\(level.id)")
            #expect(w.solutionCount == brute.count, "\(level.id)")
            #expect(w.isUnique == (brute.count == 1), "\(level.id)")
            #expect(w.work == X.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == X.expectedMoves(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == X.expectedContrast(level, target: target), "\(level.id)")
            #expect(Light.firstViolation(level, prefix: X.values(level, w.target)) == nil, "\(level.id)")
            #expect(Light.physicalJudge(level, w.target) == .solved, "\(level.id)")
            if let contrast = w.contrast {
                let next: GardenSetting? = Puzzle(level: level).apply(contrast.move, to: target)
                #expect(next.map { Light.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    /// Checks one level against one model note: kind, work, certificate size, dead ends and domain sizes, the brute
    /// force's count, and for a witness its target, turns, changed lamps, contrast and flag.
    static func check(_ level: Level, _ note: X.SolverNote) throws {
        #expect(level.id == note.id)
        let start: GardenSetting = X.start(note, level)
        let result: GardenSolverResult = try Solver.solve(level, start: note.start == nil ? nil : start)
        #expect(X.kind(result) == note.kind, "\(note.id)")
        #expect(X.work(result) == note.work, "\(note.id)")
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == note.entries, "\(note.id)")
        #expect(proof?.domainSizes == Self.sizes(level), "\(note.id)")
        #expect(proof.map { X.deadEnds($0) } == note.deadEnds, "\(note.id)")
        #expect(proof?.solutions.count == note.solutions, "\(note.id)")
        #expect(X.brute(level, start: start).count == note.solutions, "\(note.id)")
        guard let w = X.witness(result) else {
            #expect(note.solutions == 0 && note.target == nil && note.steps.isEmpty, "\(note.id)")
            return
        }
        #expect(w.solutionCount == note.solutions, "\(note.id)")
        #expect(w.moveCount == note.moves, "\(note.id)")
        #expect(w.changedVariables == note.changed, "\(note.id)")
        #expect(w.target.hues == note.target, "\(note.id)")
        #expect(X.runs(w.moves) == note.steps, "\(note.id)")
        #expect(X.contrastText(w.contrast) == note.contrast, "\(note.id)")
        #expect(w.contradictsFlag == note.flag, "\(note.id)")
    }

    @Test func fixedLevelsGiveTheModelTable() throws {
        // Spec §Model predictions: verdict, turns, solutions, work, certificate entries, target hues, turns and
        // contrast for the ten R03-G13-01 fixtures (default start and budget).
        let levels: [Level] = try X.fixtureLevels()
        #expect(levels.count == X.fixedNotes.count)
        for index in 0..<min(levels.count, X.fixedNotes.count) {
            try Self.check(levels[index], X.fixedNotes[index])
        }
        // Every witness fits its level budget (pair exactly).
        for level in levels {
            if let w = X.witness(try Solver.solve(level)) { #expect(w.moveCount <= level.budget, "\(level.id)") }
        }
        let pair: Level = try F.pair()
        #expect(X.witness(try Solver.solve(pair))?.moveCount == pair.budget)
    }

    @Test func counterexamplesAndSmallLevelsGiveTheModelNotes() throws {
        let counters: [Level] = try X.counterexamples()
        for index in 0..<min(counters.count, X.counterNotes.count) {
            try Self.check(counters[index], X.counterNotes[index])
        }
        for note in X.sfNotes {
            try Self.check(try X.sf(note.id), note)
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try X.all() {
            let result: GardenSolverResult = try Solver.solve(level)
            guard let certificate = X.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let brute: X.Brute = X.brute(level)
            #expect(certificate.domainSizes == Self.sizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == brute.solutions, "\(level.id)")
            #expect(try Self.checkedCount(level, certificate) == brute.count, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOneInVariablesOrder() throws {
        // FR-R03G1302-004: each turn is accepted from the setting before it, the last setting is the target, and the
        // turns run lamp by lamp in `variables` order with one direction per lamp, each lamp's count its ring cost.
        for level in try X.all() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let lamps: [Int] = Light.variables(level)
            var state: GardenSetting = level.startSetting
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
                guard let position = lamps.firstIndex(of: move.control) else {
                    Issue.record("\(level.id): bed \(move.control) is no variable")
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
            let from: [Int] = X.values(level, level.startSetting)
            let to: [Int] = X.values(level, w.target)
            for position in 0..<lamps.count {
                var count: Int = 0
                for move in w.moves where move.control == lamps[position] { count += 1 }
                #expect(count == X.ring(from[position], to[position]), "\(level.id) bed \(lamps[position])")
            }
        }
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from any board of a small enough level: a solving board is trivial with 0 turns; otherwise the
        // witness is the brute force's from that board. The search does not depend on the start, so neither do the
        // solution count and the work.
        var levels: [Level] = []
        for level in try X.small(limit: Self.startLimit) { levels.append(level) }
        #expect(levels.count >= 20)
        for level in levels {
            let need: Int = X.work(try Solver.solve(level))
            for start in X.settings(level) {
                let brute: X.Brute = X.brute(level, start: start)
                let result: GardenSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.line)"
                #expect(X.work(result) == need, "\(label)")
                guard let target = brute.target else {
                    #expect(X.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(X.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(label)")
                let w: GardenWitness? = X.witness(result)
                #expect(w?.target == target, "\(label)")
                #expect(w?.moveCount == brute.cost, "\(label)")
                #expect(w?.changedVariables == brute.changed, "\(label)")
                #expect(w?.solutionCount == brute.count, "\(label)")
                #expect(w?.moves == X.expectedMoves(level, from: start, to: target), "\(label)")
                #expect(X.replay(level, from: start, w?.moves ?? []) == target, "\(label)")
                #expect(w?.contrast == X.expectedContrast(level, target: target), "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try X.all() {
            let first: GardenSolverResult = try Solver.solve(level)
            let second: GardenSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes (acceptance scenario, counterexamples 1 … 3, cx-still; SC-R03G1302-008)

    @Test func acceptanceScenarioFxSmall() throws {
        // r03-g13-fx-small: r0c0 +1 ×3 (10 → 1 through 0), r0c2 −1 ×2, unique, work 169, 155 entries.
        let level: Level = try F.fxSmall()
        #expect(Light.variables(level) == [0, 2, 6])
        let expectedMoves: [DialTurn] = X.turns(0, 1, 3) + X.turns(2, -1, 2)
        #expect(expectedMoves == F.fxWitness)
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: GardenWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves == expectedMoves)
        #expect(w?.moveCount == 5)
        #expect(w?.changedVariables == 2)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 169)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.domainSizes == [12, 12, 12])
        #expect(w?.certificate?.solutions == [[1, 0, 7]])
        #expect(w?.certificate?.entries.count == 155)
        #expect(w?.contrast == GardenContrast(move: X.turn(0, 1), reason: .mismatched(closed: [1], stray: [])))
        #expect(X.replay(level, from: level.startSetting, expectedMoves) == F.fxSolution)
    }

    @Test func turnDownWrapsThroughZero() throws {
        // Counterexample 1 (r03-g13-cx-turn-down): only hue 10 solves; 1 → 0 → 11 → 10 is 3 turns, a line count 9.
        let level: Level = try X.cxTurnDown()
        #expect(Light.variables(level) == [0])
        var entries: [RefutationEntry] = []
        for hue in 0..<X.hues {
            entries.append(hue == 10 ? .solution([10]) : .deadEnd(prefix: [hue], constraint: 0))
        }
        let certificate: ProductRefutation = ProductRefutation(domainSizes: [12], entries: entries)
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: GardenWitness? = X.witness(result)
        #expect(w?.target == X.board([10, 5]))
        #expect(w?.moves == X.turns(0, -1, 3))
        #expect(w?.moveCount == 3)
        #expect(w?.changedVariables == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 13)
        #expect(w?.certificate == certificate)
        #expect(w?.contrast == GardenContrast(move: X.turn(0, 1), reason: .mismatched(closed: [1], stray: [])))
        #expect(try Self.checkedCount(level, certificate) == 1)
        #expect(X.forward(1, 10) == 9)
        #expect(X.ring(1, 10) == 3)
    }

    @Test func togetherNeedsBothLamps() throws {
        // Counterexample 2 (r03-g13-cx-together): one lamp turned by 2 opens the marked flower and a stray one; the
        // witness turns both lamps once (hues 1, 1), 10 solutions, work 145, 133 entries.
        let level: Level = try X.cxTogether()
        #expect(Light.physicalJudge(level, X.board([0, 2])) == .mismatched(closed: [], stray: [5]))
        #expect(Light.physicalJudge(level, X.board([2, 0])) == .mismatched(closed: [], stray: [3]))
        #expect(Light.physicalJudge(level, X.board([1, 1])) == .solved)
        // The one-lamp targets cost as much as the witness and change fewer lamps, so only the strays exclude them.
        #expect(X.cost(from: [0, 0], to: [0, 2]).turns == 2 && X.cost(from: [0, 0], to: [0, 2]).changed == 1)
        #expect(X.cost(from: [0, 0], to: [1, 1]).turns == 2 && X.cost(from: [0, 0], to: [1, 1]).changed == 2)
        let result: GardenSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: GardenWitness? = X.witness(result)
        #expect(w?.target == X.board([1, 1]))
        #expect(w?.moves == [X.turn(0, 1), X.turn(2, 1)])
        #expect(w?.moveCount == 2)
        #expect(w?.changedVariables == 2)
        #expect(w?.solutionCount == 10)
        #expect(w?.work == 145)
        #expect(w?.certificate?.entries.count == 133)
        #expect(w?.contrast == GardenContrast(move: X.turn(0, 1), reason: .mismatched(closed: [1], stray: [3])))
    }

    @Test func rootIsRefutedAtOneNode() throws {
        // Counterexample 3 (r03-g13-cx-root, certifiedImpossible): r1c0 is lit by the pinned lamp alone (mix 4,
        // bloom 7), so the empty prefix is refuted: unsolvable after 1 node, one entry, the checker's count 0; plain
        // enumeration spends 13 nodes and keeps 12 entries.
        let level: Level = try X.cxRoot()
        #expect(level.certifiedImpossible)
        #expect(Light.firstViolation(level, prefix: []) == 0)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [12],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(try Solver.solve(level) == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: GardenSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                         checkAtFullDepth: true)
        #expect(X.kind(plain) == "unsolvable")
        #expect(X.work(plain) == 13)
        #expect(X.certificate(plain)?.entries.count == 12)
        // sf-root-stray: the pinned lamp opens an unmarked flower, refuted by constraint 1 at the root.
        let stray: Level = try X.sf("sf-root-stray")
        let strayProof: ProductRefutation = ProductRefutation(domainSizes: [12],
                                                              entries: [.deadEnd(prefix: [], constraint: 1)])
        #expect(try Solver.solve(stray) == .unsolvable(work: 1, certificate: strayProof))
        #expect(try Self.checkedCount(stray, strayProof) == 0)
    }

    @Test func twinsAndShadowAreUnsolvable() throws {
        // R03-G13-01's counterexamples (certifiedImpossible, 144 settings): unsolvable, work 157, 144 entries the
        // checker accepts with count 0.
        for level in [try F.cxTwins(), try F.cxShadow()] {
            let result: GardenSolverResult = try Solver.solve(level)
            #expect(X.kind(result) == "unsolvable", "\(level.id)")
            #expect(X.work(result) == 157, "\(level.id)")
            let proof: ProductRefutation? = X.certificate(result)
            #expect(proof?.entries.count == 144, "\(level.id)")
            if let proof = proof { #expect(try Self.checkedCount(level, proof) == 0, "\(level.id)") }
        }
    }

    @Test func stillHasNoContrastFromItsSolvingStart() throws {
        // r03-g13-cx-still (clarify Q5): from its start (hues 6, 0) 1 turn r0c0 −1 with contrast r0c0 +1,
        // mismatched::3; from hues 0, 0 trivial, no turn and no contrast (hues 11 and 1 also solve).
        let level: Level = try X.cxStill()
        #expect(Light.variables(level) == [0])
        let solved: GardenSolverResult = try Solver.solve(level)
        #expect(X.kind(solved) == "solved")
        #expect(X.witness(solved)?.moves == [X.turn(0, -1)])
        #expect(X.witness(solved)?.target == X.board([5, 0]))
        #expect(X.witness(solved)?.contrast == GardenContrast(move: X.turn(0, 1),
                                                              reason: .mismatched(closed: [], stray: [3])))
        let still: GardenSetting = X.board([0, 0])
        #expect(Light.physicalJudge(level, X.board([11, 0])) == .solved)
        #expect(Light.physicalJudge(level, X.board([1, 0])) == .solved)
        let trivial: GardenSolverResult = try Solver.solve(level, start: still)
        #expect(X.kind(trivial) == "trivial")
        let w: GardenWitness? = X.witness(trivial)
        #expect(w?.target == still)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedVariables == 0)
        #expect(w?.solutionCount == 10)
        #expect(w?.work == 13)
        #expect(w?.contrast == nil)
        #expect(X.expectedContrast(level, target: still) == nil)
    }

    // MARK: Pruning against plain enumeration (SC-R03G1302-002)

    @Test func pruningEqualsPlainEnumeration() throws {
        for level in try X.small(limit: Self.plainLimit) {
            let pruned: GardenSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                              checkAtFullDepth: false)
            let plain: GardenSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                             checkAtFullDepth: true)
            #expect(Self.summary(pruned) == Self.summary(plain), "\(level.id)")
            #expect(pruned == (try Solver.solve(level)), "\(level.id)")
            #expect(X.work(plain) == Self.plainNodes(level), "\(level.id)")
            #expect(X.certificate(plain)?.entries.count == level.settingCount, "\(level.id)")
            #expect(X.work(pruned) <= X.work(plain), "\(level.id)")
        }
        // The pruning cuts work on the small levels where the model's work is below plain enumeration: 8 of 20
        // (sf-shared-together, sf-fewer-changed, both root refutations and the four three-lamp levels).
        var cut: Int = 0
        var noted: Int = 0
        for note in X.sfNotes {
            let level: Level = try X.sf(note.id)
            if X.work(try Solver.solve(level)) < Self.plainNodes(level) { cut += 1 }
            if note.work < Self.plainNodes(level) { noted += 1 }
        }
        #expect(cut == noted)
        #expect(noted == 8)
    }

    // MARK: Budget and trivial starts (SC-R03G1302-003)

    @Test func budgetIsHonoured() throws {
        // r03-g13-fx-small needs 169 nodes: budgets 1, 2, 100 and 168 give undecided(work: budget); 169, the default
        // and the maximum give the result.
        let small: Level = try F.fxSmall()
        let ample: GardenSolverResult = try Solver.solve(small)
        #expect(X.work(ample) == 169)
        for budget in [1, 2, 100, 168] {
            #expect(try Solver.solve(small, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(small, budget: 169) == ample)
        #expect(try Solver.solve(small, budget: Solver.defaultBudget) == ample)
        #expect(try Solver.solve(small, budget: Solver.maxBudget) == ample)
        let plain: GardenSolverResult = try Solver.solve(small, start: nil, budget: 16, checkAtFullDepth: true)
        #expect(plain == .undecided(work: 16))
        // Every level: one node short of its need is undecided, its need gives the result.
        for level in try X.all() {
            let result: GardenSolverResult = try Solver.solve(level)
            let need: Int = X.work(result)
            #expect(X.kind(result) != "undecided", "\(level.id)")
            #expect(try Solver.solve(level, budget: need) == result, "\(level.id)")
            if need > 1 {
                #expect(try Solver.solve(level, budget: need - 1) == .undecided(work: need - 1), "\(level.id)")
            }
        }
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g13-fx-small from its only solving setting: trivial, 0 turns, unique, the same work and certificate.
        let small: Level = try F.fxSmall()
        let result: GardenSolverResult = try Solver.solve(small, start: F.fxSolution)
        #expect(X.kind(result) == "trivial")
        let w: GardenWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedVariables == 0)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 169)
        #expect(w?.certificate?.solutions == [[1, 0, 7]])
        #expect(w?.contrast == X.expectedContrast(small, target: F.fxSolution))
        #expect(w?.contrast != nil)
    }

    // MARK: Refusals (FR-R03G1302-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        var starts: [GardenSetting?] = [nil, nil, nil]
        var budgets: [Int] = [0, -1, Solver.maxBudget + 1]
        var errors: [GardenSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        let badStarts: [GardenSetting] = [
            X.board([10, 2, 1, 7]),          // four hues for five lamps
            X.board([10, 2, 1, 7, 5, 0]),    // six hues for five lamps
            X.board([]),                     // nothing
            X.board([10, 2, 2, 7, 5]),       // pinned r1c1 moved
            X.board([10, 2, 1, 7, 6]),       // pinned r2c2 moved
            X.board([-1, 2, 1, 7, 5]),       // hue −1
            X.board([10, 12, 1, 7, 5]),      // hue 12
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
            #expect(error?.reasonCode == "r3-g13.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: X.board([10, 2, 1, 7]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: X.board([10, 2, 2, 7, 5]), budget: Solver.maxBudget + 1)
                == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: F.fxSolution, budget: 1) == nil)
        #expect(Self.refusal(small, start: small.startSetting, budget: 100) == nil)
        #expect(Self.refusal(small, start: X.board([0, 11, 1, 0, 5]), budget: 100) == nil)
    }

    // MARK: The impossibility flag

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        // sf-flag-false (certifiedImpossible, 12 settings solve): the physical search still finds the witness, and it
        // says it contradicts the flag, from the start (solved) and from its target (trivial).
        let flagged: Level = try X.sf("sf-flag-false")
        #expect(flagged.certifiedImpossible)
        let solved: GardenSolverResult = try Solver.solve(flagged)
        #expect(X.kind(solved) == "solved")
        #expect(X.witness(solved)?.contradictsFlag == true)
        #expect(X.witness(solved)?.target == X.board([2, 4]))
        let trivial: GardenSolverResult = try Solver.solve(flagged, start: X.board([2, 4]))
        #expect(X.kind(trivial) == "trivial")
        #expect(X.witness(trivial)?.contradictsFlag == true)
        // r03-g13-fx-small flagged: the same witness, contradicting the flag.
        let fx: Level = try F.fxSmall()
        let fxFlagged: Level = try X.make("r03-g13-fx-flagged", 3, 3, lamps: fx.lamps, flowers: fx.flowers,
                                          hues: fx.lampHues, pinned: fx.pinned, blooms: fx.blooms,
                                          pattern: fx.pattern, panes: fx.panes, budget: fx.budget, flagged: true)
        let fxWitness: GardenWitness? = X.witness(try Solver.solve(fxFlagged))
        #expect(fxWitness?.contradictsFlag == true)
        #expect(fxWitness?.target == F.fxSolution)
        #expect(X.witness(try Solver.solve(fx))?.contradictsFlag == false)
        // Every unflagged level with a witness gives false.
        for level in try X.all() where !level.certifiedImpossible {
            if let w = X.witness(try Solver.solve(level)) { #expect(w.contradictsFlag == false, "\(level.id)") }
        }
        // A flagged level with no solving setting is unsolvable: the flag is honest and nothing contradicts it.
        for level in [try F.cxTwins(), try F.cxShadow(), try X.cxRoot(), try X.sf("sf-twins-flagged"),
                      try X.sf("sf-root-closed")] {
            #expect(level.certifiedImpossible, "\(level.id)")
            #expect(X.kind(try Solver.solve(level)) == "unsolvable", "\(level.id)")
        }
    }
}
