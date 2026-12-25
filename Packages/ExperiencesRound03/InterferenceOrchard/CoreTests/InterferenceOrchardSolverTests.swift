// InterferenceOrchardSolverTests — feature R03-G15-02 T-R03G1502-003 (agent A) (FR-R03G1502-001 … 008, 011;
// SC-R03G1502-001 … 003, 005, 007, 008; clarifications of the specify and clarify sessions; spec §Model predictions,
// §Counterexamples 1 … 3, Edge Cases (cx-tight); research S2, S4, S6, S7, S8, S9;
// contracts/interference-orchard-solver.md). The solver against one in-test brute force (`OrchardSolverFixtures.brute`)
// over every 48-value vector of `InterferenceOrchardField.variables` (odometer order, the last variable fastest), each
// vector turned into a setting by `InterferenceOrchardField.setting(_:values:)` and judged with
// `physicalJudge == .solved` only, costed by Σ |Δpower| + ring Δphase min(d, 12 − d) over the entries [power, phase] of
// every turnable emitter, ties by the changed entries, then by the first entry vector met (odometer order: the power
// entry before the phase entry, emitters ascending). Every R03-G15-01 fixture but `grove`, the model levels of this
// feature (r03-g15-cx-flag, -cx-stop, -cx-tight, -cx-keep, -cx-cheap, -cx-still) and the 20 seeded small levels
// r03-g15-sf-01 … 20 give the same result kind, target, move count, changed entries and solution count; the move count
// also equals a breadth-first count over `InterferenceOrchardPuzzle.moves(in:)` / `apply`; the turns run emitter by
// emitter, power turns (a line) before phase turns (a ring, +1 on the tie at 6), and are accepted one by one by
// `InterferenceOrchardPuzzle.apply` from the start, ending at the target. `isBoard` accepts every start and every
// brute-forced setting and refuses a moved pinned emitter, a power of −1 or 4, a phase of −1 or 12 and a wrong power
// or phase count; budgets below the need give `undecided(work: budget)`; a solving start gives `trivial` with 0 turns;
// refusals carry "r3-g15.solver", the budget checked first; `contradictsFlag` is true exactly for a witness on a
// `certifiedImpossible` level.
//
// Expected values: the §Model predictions table (verdict, turns, solutions, work, certificate entries, target, turns
// and contrast) for the ten fixed levels, the counterexamples, the keeper levels, r03-g15-cx-tight, r03-g15-cx-still
// (from its start and from its solving start power 2 phase 11) and research S7's 20 seeded levels (seed 1502: verdict,
// moves, solutions, work, certificate entries) come from the independent model of the R03-G15-01 rules and the shared
// search (lead scripts g1502: model.py, sf.py, 2026-12-25). The changed entries, the dead ends per constraint
// [0 scorched, 1 unlit, 2 woken] (cx-scorch's {0: 3, 1: 45} is the spec's), and the seeded levels' targets, turns and
// contrasts were reproduced by a second plain model written for this task (agent A, 2026-12-25), which agrees with
// every value of the lead's model above. Every other expectation is derived from the brute force. `r03-g15-grove`
// (110,592 settings, 122,357 nodes) is solved once per test process (`groveResult`) and never brute forced (research
// S8; its 980 solutions are R03-G15-01's model fact). Explicit types, plain loops, fixed values; no random source, no
// clock.
//
// Names the replay tests (InterferenceOrchardReplayTests) may use, all in ``OrchardSolverFixtures`` (typealias X):
// - constants `ring` (12), `line` (4), `domain` (48), `smallLimit` (2,304);
// - turns `turn(_ control: Int, _ direction: Int) -> DialTurn`, `turns(_:_:_:)`, `a(_ emitter: Int, _ direction: Int,
//   _ count: Int = 1) -> [DialTurn]` (power, control 2k), `p(_:_:_:)` (phase, control 2k + 1), `text(_:)` ("a0+1"),
//   `runs(_:)`, `contrastText(_:)`;
// - settings `board(_ powers: [Int], _ phases: [Int]) -> OrchardSetting`, `entries(_:_:)`, `entries(values:)`,
//   `values(entries:)`, `setting(_:values:)`, `setting(_:entries:)`, `settingCount(_:)`, `settings(_:)`,
//   `forward(_:_:)`, `ringCost(_:_:)`, `cost(from:to:)`;
// - brute force `Enumeration`, `enumerate(_:)`, `enumeration(_:)`, `Brute`, `brute(_ level: Level, start:
//   OrchardSetting? = nil) -> Brute`;
// - breadth first `distances(_:from:)`, `bfsMoveCount(_:from:to:) -> Int?`, `bfsFewest(_:from:) -> Int?`;
// - expectations `expectedMoves(_:from:to:)`, `expectedContrast(_:target:)`, `replay(_:from:_:) -> OrchardSetting?`;
// - result access `kind(_:)`, `witness(_:)`, `certificate(_:)`, `work(_:)`, `deadEnds(_:)`, `sizes(_:)`,
//   `groveResult`;
// - levels `make(_:_:_:emitters:powers:phases:pinned:spots:growth:wave:light:cap:budget:flagged:)`, `cxFlag()`,
//   `cxStop()`, `cxTight()`, `cxKeep()`, `cxCheap()`, `cxStill()`, `stillStart`, `LevelSpec`, `sfSpecs`, `sfIDs`,
//   `sf(_ id: String)`, `sf01()` … `sf20()`, `sfLevels()`, `seeded()`, `fixtureLevels()`, `smallFixtures()`,
//   `counterexamples()`, `all()`, `smallLevels()` (= `all()`);
// - model notes `SolverNote`, `fixedNotes`, `counterNotes`, `sfNotes`, `level(_:)`, `start(_:_:)`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

/// The shared solver-test fixtures: the brute force (each level enumerated once per test process), the breadth-first
/// count, the turn builders, the result accessors, the counterexample and keeper levels, the 20 seeded small levels
/// and the independent model's notes. Internal so that the replay tests reuse them.
enum OrchardSolverFixtures {
    typealias Level = InterferenceOrchardLevel
    typealias E = InterferenceOrchardError
    typealias F = OrchardFixtures
    typealias Field = InterferenceOrchardField
    typealias Puzzle = InterferenceOrchardPuzzle
    typealias Solver = InterferenceOrchardSolver

    /// The phases of the ring: 12.
    static let ring: Int = 12

    /// The powers of the line: 4 (0 … 3).
    static let line: Int = 4

    /// The domain of one turnable emitter in the field's value form: 48 (12 · power + phase).
    static let domain: Int = 48

    /// The most settings of a "small" level (two turnable emitters): 2,304.
    static let smallLimit: Int = 2_304

    // MARK: Turns

    /// The turn of dial `control` (2k: emitter k's power, 2k + 1: its phase) by `direction` (+1 or −1).
    static func turn(_ control: Int, _ direction: Int) -> DialTurn {
        guard let result = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return result
    }

    /// `count` turns of dial `control` by `direction`.
    static func turns(_ control: Int, _ direction: Int, _ count: Int) -> [DialTurn] {
        var result: [DialTurn] = []
        for _ in 0..<max(0, count) { result.append(turn(control, direction)) }
        return result
    }

    /// `count` (default 1) power turns of emitter `emitter` by `direction` (control 2 · emitter).
    static func a(_ emitter: Int, _ direction: Int, _ count: Int = 1) -> [DialTurn] {
        turns(2 * emitter, direction, count)
    }

    /// `count` (default 1) phase turns of emitter `emitter` by `direction` (control 2 · emitter + 1).
    static func p(_ emitter: Int, _ direction: Int, _ count: Int = 1) -> [DialTurn] {
        turns(2 * emitter + 1, direction, count)
    }

    /// The model's text of a turn: "a" or "p", the emitter and "+1" or "-1" (for example "p0-1").
    static func text(_ move: DialTurn) -> String {
        (move.control % 2 == 0 ? "a" : "p") + String(move.control / 2) + (move.direction > 0 ? "+1" : "-1")
    }

    /// The model's run form of turns: each run of equal turns as its text, with " x<count>" when longer than one
    /// (for example ["a0+1", "a1-1", "p1+1 x2"]).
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
    static func contrastText(_ contrast: OrchardContrast?) -> String? {
        guard let contrast = contrast else { return nil }
        return text(contrast.move) + " -> " + contrast.reason.canonicalText
    }

    // MARK: Settings, entries and costs

    /// The setting of `powers` and `phases`.
    static func board(_ powers: [Int], _ phases: [Int]) -> OrchardSetting {
        OrchardSetting(powers: powers, phases: phases)
    }

    /// The solver entries of `setting` on `level`: [power, phase] per turnable emitter, ascending emitter order.
    static func entries(_ level: Level, _ setting: OrchardSetting) -> [Int] {
        var result: [Int] = []
        for emitter in Field.variables(level) {
            guard emitter < setting.powers.count, emitter < setting.phases.count else {
                preconditionFailure("\(level.id): \(setting.line) is not a board")
            }
            result.append(setting.powers[emitter])
            result.append(setting.phases[emitter])
        }
        return result
    }

    /// The entries of a field value vector: [value / 12, value % 12] per variable.
    static func entries(values: [Int]) -> [Int] {
        var result: [Int] = []
        for value in values {
            result.append(value / ring)
            result.append(value % ring)
        }
        return result
    }

    /// The setting of a full field value vector (`InterferenceOrchardField.setting`; pinned emitters at their level
    /// values).
    static func setting(_ level: Level, values: [Int]) -> OrchardSetting {
        guard let result = Field.setting(level, values: values) else {
            preconditionFailure("\(level.id): \(values) is not a full value vector")
        }
        return result
    }

    /// The field value vector of an entry vector [power, phase, …]: 12 · power + phase per variable.
    static func values(entries: [Int]) -> [Int] {
        var result: [Int] = []
        var index: Int = 0
        while index + 1 < entries.count {
            result.append(ring * entries[index] + entries[index + 1])
            index += 2
        }
        return result
    }

    /// The setting of a full entry vector [power, phase, …].
    static func setting(_ level: Level, entries: [Int]) -> OrchardSetting {
        setting(level, values: values(entries: entries))
    }

    /// The number of settings: 48 to the power of the turnable emitter count.
    static func settingCount(_ level: Level) -> Int {
        var total: Int = 1
        for _ in Field.variables(level) { total *= domain }
        return total
    }

    /// Every setting of `level` in odometer order of the value vector (the last variable fastest).
    static func settings(_ level: Level) -> [OrchardSetting] {
        let count: Int = Field.variables(level).count
        var current: [Int] = Array(repeating: 0, count: count)
        var result: [OrchardSetting] = []
        for _ in 0..<settingCount(level) {
            result.append(setting(level, values: current))
            var slot: Int = count - 1
            while slot >= 0 {
                current[slot] += 1
                if current[slot] < domain { break }
                current[slot] = 0
                slot -= 1
            }
        }
        return result
    }

    /// The forward ring distance ((to − from) mod 12 + 12) mod 12, written here without `RingTurns`.
    static func forward(_ from: Int, _ to: Int) -> Int {
        ((to - from) % ring + ring) % ring
    }

    /// The ring cost min(d, 12 − d) of one phase entry, d the forward distance.
    static func ringCost(_ from: Int, _ to: Int) -> Int {
        let d: Int = forward(from, to)
        return min(d, ring - d)
    }

    /// The dial cost and the changed entries from entry vector `from` to `to`: |Δ| on each power entry (even index, a
    /// line) and the ring cost on each phase entry (odd index).
    static func cost(from: [Int], to: [Int]) -> (turns: Int, changed: Int) {
        var turns: Int = 0
        var changed: Int = 0
        for index in 0..<min(from.count, to.count) {
            turns += index % 2 == 0 ? abs(to[index] - from[index]) : ringCost(from[index], to[index])
            if from[index] != to[index] { changed += 1 }
        }
        return (turns, changed)
    }

    // MARK: Enumeration and brute force

    /// One enumeration of every value vector of a level: the solving entry vectors in odometer order, the number of
    /// vectors and the number whose setting `isBoard` refused (or `setting(_:values:)` did not build; 0 when correct).
    struct Enumeration: Sendable {
        let level: Level
        let settings: Int
        let solutions: [[Int]]
        let nonBoards: Int
    }

    /// Every value vector of `level` through `setting(_:values:)`, judged with `physicalJudge == .solved` only, each
    /// setting also checked with `isBoard`. At most 2,304 judgements for a small level.
    static func enumerate(_ level: Level) -> Enumeration {
        let count: Int = Field.variables(level).count
        let puzzle: Puzzle = Puzzle(level: level)
        let total: Int = settingCount(level)
        var current: [Int] = Array(repeating: 0, count: count)
        var solutions: [[Int]] = []
        var nonBoards: Int = 0
        for _ in 0..<total {
            if let candidate = Field.setting(level, values: current) {
                if !puzzle.isBoard(candidate) { nonBoards += 1 }
                if Field.physicalJudge(level, candidate) == .solved { solutions.append(entries(values: current)) }
            } else {
                nonBoards += 1
            }
            var slot: Int = count - 1
            while slot >= 0 {
                current[slot] += 1
                if current[slot] < domain { break }
                current[slot] = 0
                slot -= 1
            }
        }
        return Enumeration(level: level, settings: total, solutions: solutions, nonBoards: nonBoards)
    }

    /// The enumerations of every level of ``all()`` (never grove), keyed by id, computed once per test process.
    static let enumerations: [String: Enumeration] = {
        var result: [String: Enumeration] = [:]
        do {
            for level in try all() { result[level.id] = enumerate(level) }
        } catch {
            preconditionFailure("a solver fixture does not load: \(error)")
        }
        return result
    }()

    /// The enumeration of `level`: the cached one when the same level is cached, a fresh one otherwise (precondition:
    /// at most 2,304 settings, so grove is never enumerated).
    static func enumeration(_ level: Level) -> Enumeration {
        if let cached = enumerations[level.id], cached.level == level { return cached }
        precondition(settingCount(level) <= smallLimit, "\(level.id) is too large to enumerate")
        return enumerate(level)
    }

    /// What the brute force found from one start.
    struct Brute: Equatable, Sendable {
        /// The number of solving settings.
        let count: Int
        /// The cheapest solving setting, nil when none solves.
        let target: OrchardSetting?
        /// Its entry vector [power, phase, …] (empty when there is none).
        let entries: [Int]
        /// Its dial cost from the start (0 when there is none).
        let cost: Int
        /// Its entries that differ from the start's (0 when there is none).
        let changed: Int
        /// Every solving entry vector, in odometer order.
        let solutions: [[Int]]
    }

    /// Every setting of `level` judged with `physicalJudge == .solved` only; the best is the least (dial cost from
    /// `start` (default the level's start), changed entries), the first met (odometer order) on a tie.
    static func brute(_ level: Level, start: OrchardSetting? = nil) -> Brute {
        let origin: [Int] = entries(level, start ?? level.startSetting)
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
            return Brute(count: 0, target: nil, entries: [], cost: 0, changed: 0, solutions: [])
        }
        return Brute(count: found.solutions.count, target: setting(level, entries: chosen), entries: chosen,
                     cost: bestCost, changed: bestChanged, solutions: found.solutions)
    }

    // MARK: Breadth-first count

    /// The breadth-first distance of every setting reachable from `start` over `InterferenceOrchardPuzzle.moves(in:)`
    /// and `apply` (at most 2,304 settings for a small level).
    static func distances(_ level: Level, from start: OrchardSetting) -> [OrchardSetting: Int] {
        let puzzle: Puzzle = Puzzle(level: level)
        var seen: [OrchardSetting: Int] = [start: 0]
        var queue: [OrchardSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: OrchardSetting = queue[head]
            head += 1
            let depth: Int = seen[current] ?? 0
            for move in puzzle.moves(in: current) {
                guard let next = puzzle.apply(move, to: current), seen[next] == nil else { continue }
                seen[next] = depth + 1
                queue.append(next)
            }
        }
        return seen
    }

    /// The breadth-first move count from `start` to `target`; nil when the target is unreachable.
    static func bfsMoveCount(_ level: Level, from start: OrchardSetting, to target: OrchardSetting) -> Int? {
        distances(level, from: start)[target]
    }

    /// The fewest puzzle moves from `start` to any setting that solves physically; nil when none is reachable.
    static func bfsFewest(_ level: Level, from start: OrchardSetting) -> Int? {
        var fewest: Int? = nil
        for (state, depth) in distances(level, from: start) where Field.physicalJudge(level, state) == .solved {
            if fewest == nil || depth < (fewest ?? 0) { fewest = depth }
        }
        return fewest
    }

    // MARK: Expected turns and contrast

    /// The turns of clarification 3 from `start` to `target`: emitter by emitter in `variables` order, the power turns
    /// first (+1 or −1 repeated |Δpower| times, a line), then the phase turns (+1 repeated d times when the forward
    /// distance d ≤ 12 − d, a tie at 6 turning +1, otherwise −1 repeated 12 − d times).
    static func expectedMoves(_ level: Level, from start: OrchardSetting, to target: OrchardSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for emitter in Field.variables(level) {
            let da: Int = target.powers[emitter] - start.powers[emitter]
            result += a(emitter, da >= 0 ? 1 : -1, abs(da))
            let d: Int = forward(start.phases[emitter], target.phases[emitter])
            if d <= ring - d {
                result += p(emitter, 1, d)
            } else {
                result += p(emitter, -1, ring - d)
            }
        }
        return result
    }

    /// The first puzzle move from `target` (`moves(in:)` order) that the puzzle accepts and whose setting does not
    /// solve physically, with that judgement; nil when every accepted move still solves.
    static func expectedContrast(_ level: Level, target: OrchardSetting) -> OrchardContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: OrchardJudgement = Field.physicalJudge(level, next)
            if judgement != .solved { return OrchardContrast(move: move, reason: judgement) }
        }
        return nil
    }

    /// The moves applied one by one through `InterferenceOrchardPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: OrchardSetting, _ moves: [DialTurn]) -> OrchardSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: OrchardSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: OrchardSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: OrchardSolverResult) -> OrchardWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: OrchardSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: OrchardSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The dead ends of `certificate` per constraint: [0 scorched, 1 unlit, 2 woken].
    static func deadEnds(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 3 { result[constraint] += 1 }
        }
        return result
    }

    /// The certificate's domain sizes for `level`: 4, 12 once per turnable emitter.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for _ in Field.variables(level) { result += [line, ring] }
        return result
    }

    /// r03-g15-grove's result at the default start and budget (122,357 nodes), solved once per test process.
    static let groveResult: OrchardSolverResult = {
        do {
            let level: Level = try F.grove()
            return try Solver.solve(level)
        } catch {
            preconditionFailure("r03-g15-grove does not solve: \(error)")
        }
    }()

    // MARK: Level building

    /// A level through the level initializer, field for field as the model writes it (grid width × height, emitter
    /// cells, powers, phases, pinned, spot cells, growth flags, wave number, light threshold, scorch cap, budget and
    /// the `certifiedImpossible` flag).
    static func make(_ id: String, _ width: Int, _ height: Int, emitters: [[Int]], powers: [Int], phases: [Int],
                     pinned: [Int], spots: [[Int]], growth: [Bool], wave: Int, light: Int, cap: Int, budget: Int,
                     flagged: Bool = false) throws(E) -> Level {
        try Level(id: id, width: width, height: height, emitterCells: emitters, powers: powers, phases: phases,
                  pinned: pinned, spotCells: spots, growth: growth, waveNumber: wave, lightThreshold: light,
                  scorchCap: cap, budget: budget, certifiedImpossible: flagged)
    }

    /// r03-g15-cx-delay's data under another id, budget and flag: 4 × 4, emitters (3, 1) power 3 phase 2 and (3, 2)
    /// power 3 phase 5 (pinned), growth spots (0, 2) and (0, 3), wave number 2, light threshold 16, scorch cap 28.
    static func delayData(_ id: String, budget: Int, flagged: Bool) throws(E) -> Level {
        try make(id, 4, 4, emitters: [[3, 1], [3, 2]], powers: [3, 3], phases: [2, 5], pinned: [1],
                 spots: [[0, 2], [0, 3]], growth: [true, true], wave: 2, light: 16, cap: 28, budget: budget,
                 flagged: flagged)
    }

    // MARK: Counterexample and keeper levels (spec §Counterexamples, §Model predictions, Edge Cases)

    /// r03-g15-cx-flag (counterexample 2, 48 settings): r03-g15-cx-delay's data (budget 6) with `certifiedImpossible`
    /// true; physically solved by p0 −1 ×5, so the witness contradicts the flag.
    static func cxFlag() throws(E) -> Level {
        try delayData("r03-g15-cx-flag", budget: 6, flagged: true)
    }

    /// r03-g15-cx-stop (counterexample 3, 48 settings): 2 × 3, one emitter on (1, 1) power 3 phase 4, nothing pinned,
    /// one growth spot on (0, 2), wave number 4, light threshold 27, scorch cap 43, budget 8. At the target (power 3
    /// phase 7) a0 +1 is left out and a0 −1 still solves, so the contrast is p0 +1.
    static func cxStop() throws(E) -> Level {
        try make("r03-g15-cx-stop", 2, 3, emitters: [[1, 1]], powers: [3], phases: [4], pinned: [], spots: [[0, 2]],
                 growth: [true], wave: 4, light: 27, cap: 43, budget: 8)
    }

    /// r03-g15-cx-tight (Edge Cases, 48 settings): r03-g15-cx-delay's data with budget 4; the witness (p0 −1 ×5) is
    /// one turn over the level budget.
    static func cxTight() throws(E) -> Level {
        try delayData("r03-g15-cx-tight", budget: 4, flagged: false)
    }

    /// r03-g15-cx-keep (keeper order, 48 settings): 2 × 2, one emitter on (1, 1) power 2 phase 10, nothing pinned,
    /// growth spot (1, 0), dormant spot (0, 0), wave number 3, light threshold 6, scorch cap 18, budget 8. Three
    /// solutions; power 2 phase 1 (3 turns, 1 changed entry) is kept over power 1 phase 0 (3 turns, 2 changed).
    static func cxKeep() throws(E) -> Level {
        try make("r03-g15-cx-keep", 2, 2, emitters: [[1, 1]], powers: [2], phases: [10], pinned: [],
                 spots: [[1, 0], [0, 0]], growth: [true, false], wave: 3, light: 6, cap: 18, budget: 8)
    }

    /// r03-g15-cx-cheap (keeper order, 48 settings): 4 × 4, one emitter on (1, 3) power 3 phase 5, nothing pinned,
    /// growth spot (2, 2), dormant spot (1, 0), wave number 4, light threshold 23, scorch cap 35, budget 8. Three
    /// solutions; 4 turns changing 2 entries (power 2 phase 8) beat 5 turns changing 1 (power 3 phase 10).
    static func cxCheap() throws(E) -> Level {
        try make("r03-g15-cx-cheap", 4, 4, emitters: [[1, 3]], powers: [3], phases: [5], pinned: [],
                 spots: [[2, 2], [1, 0]], growth: [true, false], wave: 4, light: 23, cap: 35, budget: 8)
    }

    /// r03-g15-cx-still (clarify, 48 settings, 11 solve): 1 × 2, one emitter on (0, 0) power 0 phase 11, nothing
    /// pinned, one growth spot on (0, 1), wave number 2, light threshold 16, scorch cap 48, budget 8; the start reads
    /// unripe::0:. From ``stillStart`` every turn still solves.
    static func cxStill() throws(E) -> Level {
        try make("r03-g15-cx-still", 1, 2, emitters: [[0, 0]], powers: [0], phases: [11], pinned: [],
                 spots: [[0, 1]], growth: [true], wave: 2, light: 16, cap: 48, budget: 8)
    }

    /// r03-g15-cx-still's solving start: power 2 phase 11 (trivial, no contrast).
    static let stillStart: OrchardSetting = OrchardSetting(powers: [2], phases: [11])

    // MARK: The seeded small levels (research S7, seed 1502)

    /// One level of research S7's table, field for field (growth flags as 1 growth, 0 dormant).
    struct LevelSpec: Sendable {
        let id: String
        let width: Int
        let height: Int
        let emitters: [[Int]]
        let powers: [Int]
        let phases: [Int]
        let pinned: [Int]
        let spots: [[Int]]
        let growth: [Int]
        let wave: Int
        let light: Int
        let cap: Int
        let budget: Int
    }

    /// The spec of r03-g15-sf-`number` (two digits): grid, emitter cells, powers, phases, pinned, spot cells, growth
    /// flags, wave number, light threshold, scorch cap and budget.
    static func spec(_ number: Int, _ width: Int, _ height: Int, _ emitters: [[Int]], _ powers: [Int], _ phases: [Int],
                     _ pinned: [Int], _ spots: [[Int]], _ growth: [Int], _ wave: Int, _ light: Int, _ cap: Int,
                     _ budget: Int) -> LevelSpec {
        LevelSpec(id: sfID(number), width: width, height: height, emitters: emitters, powers: powers, phases: phases,
                  pinned: pinned, spots: spots, growth: growth, wave: wave, light: light, cap: cap, budget: budget)
    }

    /// The id "r03-g15-sf-NN" of small level `number` (1 … 20).
    static func sfID(_ number: Int) -> String {
        "r03-g15-sf-" + (number < 10 ? "0" : "") + String(number)
    }

    /// Research S7's 20 small levels, in order.
    static let sfSpecs: [LevelSpec] = [
        spec(1, 2, 5, [[0, 2], [1, 2], [0, 1]], [3, 3, 0], [9, 1, 1], [0], [[0, 3], [1, 3], [0, 0], [1, 4]],
             [1, 0, 1, 1], 6, 11, 36, 15),
        spec(2, 4, 3, [[2, 0]], [1], [2], [], [[1, 0], [3, 0]], [1, 1], 5, 17, 22, 20),
        spec(3, 2, 4, [[1, 3], [0, 3]], [1, 3], [8, 0], [], [[0, 1]], [1], 5, 28, 53, 20),
        spec(4, 3, 2, [[2, 1], [0, 1], [1, 0]], [1, 3, 0], [1, 8, 1], [2], [[0, 0], [1, 1]], [1, 0], 1, 7, 56, 18),
        spec(5, 4, 4, [[1, 1]], [0], [11], [], [[1, 2]], [1], 3, 33, 52, 12),
        spec(6, 1, 2, [[0, 1]], [0], [6], [], [[0, 0]], [1], 5, 1, 8, 13),
        spec(7, 1, 3, [[0, 0]], [1], [6], [], [[0, 2], [0, 1]], [0, 1], 1, 37, 51, 20),
        spec(8, 4, 4, [[2, 0], [2, 2]], [3, 0], [6, 3], [0], [[2, 1], [3, 1], [0, 0], [0, 1]], [1, 0, 0, 0], 4, 21,
             58, 11),
        spec(9, 1, 2, [[0, 0]], [0], [5], [], [[0, 1]], [1], 6, 38, 42, 10),
        spec(10, 4, 2, [[0, 0]], [3], [6], [], [[0, 1], [1, 1], [3, 0], [2, 1]], [0, 1, 1, 0], 2, 20, 55, 6),
        spec(11, 4, 2, [[0, 0], [2, 1], [3, 0]], [3, 3, 1], [2, 6, 0], [1, 2], [[3, 1], [1, 0], [1, 1]], [1, 1, 0], 2,
             7, 26, 12),
        spec(12, 5, 5, [[1, 1], [0, 4]], [3, 1], [11, 4], [0], [[1, 3], [0, 0]], [1, 1], 4, 28, 38, 6),
        spec(13, 2, 5, [[1, 0], [1, 2]], [3, 2], [11, 2], [], [[0, 3], [1, 4], [0, 1], [0, 4]], [0, 1, 1, 0], 4, 40,
             57, 4),
        spec(14, 2, 4, [[1, 3], [1, 0], [1, 2]], [2, 3, 3], [5, 1, 8], [0, 1], [[0, 3], [0, 2], [0, 0]], [0, 1, 1], 3,
             7, 39, 13),
        spec(15, 1, 2, [[0, 1]], [0], [5], [], [[0, 0]], [1], 2, 19, 45, 19),
        spec(16, 2, 5, [[1, 2], [0, 0]], [3, 1], [4, 11], [1], [[0, 1], [0, 4], [1, 4], [1, 0]], [1, 1, 1, 0], 6, 19,
             35, 18),
        spec(17, 4, 5, [[3, 4], [3, 1]], [3, 0], [10, 9], [0], [[2, 2], [0, 3]], [1, 1], 6, 4, 43, 19),
        spec(18, 3, 2, [[0, 1]], [0], [11], [], [[2, 1], [0, 0]], [0, 1], 3, 40, 59, 14),
        spec(19, 2, 3, [[0, 0]], [0], [3], [], [[0, 2], [1, 2], [1, 1]], [1, 0, 1], 5, 31, 41, 6),
        spec(20, 3, 4, [[0, 1], [2, 2]], [1, 1], [4, 8], [0], [[0, 3], [1, 3]], [1, 1], 6, 27, 39, 17),
    ]

    /// The ids of the 20 small levels, in order.
    static var sfIDs: [String] {
        var result: [String] = []
        for spec in sfSpecs { result.append(spec.id) }
        return result
    }

    /// The small level `id` (precondition: one of ``sfIDs``).
    static func sf(_ id: String) throws(E) -> Level {
        for spec in sfSpecs where spec.id == id {
            var growth: [Bool] = []
            for flag in spec.growth { growth.append(flag == 1) }
            return try make(spec.id, spec.width, spec.height, emitters: spec.emitters, powers: spec.powers,
                            phases: spec.phases, pinned: spec.pinned, spots: spec.spots, growth: growth,
                            wave: spec.wave, light: spec.light, cap: spec.cap, budget: spec.budget)
        }
        preconditionFailure("unknown small level \(id)")
    }

    /// r03-g15-sf-01 of research S7.
    static func sf01() throws(E) -> Level { try sf(sfID(1)) }
    /// r03-g15-sf-02 of research S7.
    static func sf02() throws(E) -> Level { try sf(sfID(2)) }
    /// r03-g15-sf-03 of research S7.
    static func sf03() throws(E) -> Level { try sf(sfID(3)) }
    /// r03-g15-sf-04 of research S7.
    static func sf04() throws(E) -> Level { try sf(sfID(4)) }
    /// r03-g15-sf-05 of research S7.
    static func sf05() throws(E) -> Level { try sf(sfID(5)) }
    /// r03-g15-sf-06 of research S7.
    static func sf06() throws(E) -> Level { try sf(sfID(6)) }
    /// r03-g15-sf-07 of research S7.
    static func sf07() throws(E) -> Level { try sf(sfID(7)) }
    /// r03-g15-sf-08 of research S7.
    static func sf08() throws(E) -> Level { try sf(sfID(8)) }
    /// r03-g15-sf-09 of research S7.
    static func sf09() throws(E) -> Level { try sf(sfID(9)) }
    /// r03-g15-sf-10 of research S7.
    static func sf10() throws(E) -> Level { try sf(sfID(10)) }
    /// r03-g15-sf-11 of research S7.
    static func sf11() throws(E) -> Level { try sf(sfID(11)) }
    /// r03-g15-sf-12 of research S7.
    static func sf12() throws(E) -> Level { try sf(sfID(12)) }
    /// r03-g15-sf-13 of research S7.
    static func sf13() throws(E) -> Level { try sf(sfID(13)) }
    /// r03-g15-sf-14 of research S7.
    static func sf14() throws(E) -> Level { try sf(sfID(14)) }
    /// r03-g15-sf-15 of research S7.
    static func sf15() throws(E) -> Level { try sf(sfID(15)) }
    /// r03-g15-sf-16 of research S7.
    static func sf16() throws(E) -> Level { try sf(sfID(16)) }
    /// r03-g15-sf-17 of research S7.
    static func sf17() throws(E) -> Level { try sf(sfID(17)) }
    /// r03-g15-sf-18 of research S7.
    static func sf18() throws(E) -> Level { try sf(sfID(18)) }
    /// r03-g15-sf-19 of research S7.
    static func sf19() throws(E) -> Level { try sf(sfID(19)) }
    /// r03-g15-sf-20 of research S7.
    static func sf20() throws(E) -> Level { try sf(sfID(20)) }

    // MARK: Level sets

    /// The ten R03-G15-01 fixtures, in ``OrchardFixtures/ids`` order (grove last).
    static func fixtureLevels() throws(E) -> [Level] {
        try F.fixtures()
    }

    /// The nine R03-G15-01 fixtures without grove.
    static func smallFixtures() throws(E) -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where level.id != "r03-g15-grove" { result.append(level) }
        return result
    }

    /// The model levels of this feature: cx-flag, cx-stop, cx-tight, cx-keep, cx-cheap, cx-still.
    static func counterexamples() throws(E) -> [Level] {
        [try cxFlag(), try cxStop(), try cxTight(), try cxKeep(), try cxCheap(), try cxStill()]
    }

    /// The 20 small levels, in ``sfIDs`` order.
    static func sfLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for spec in sfSpecs { levels.append(try sf(spec.id)) }
        return levels
    }

    /// The 20 small levels (the same as ``sfLevels()``).
    static func seeded() throws(E) -> [Level] {
        try sfLevels()
    }

    /// Every brute-forced level of the solver tests (each at most 2,304 settings): the fixtures without grove, the
    /// model levels and the small levels (35 levels).
    static func all() throws(E) -> [Level] {
        try smallFixtures() + counterexamples() + sfLevels()
    }

    /// Every level of at most 2,304 settings (the same as ``all()``).
    static func smallLevels() throws(E) -> [Level] {
        try all()
    }

    // MARK: The model's notes

    /// One note of the independent model on a level (default budget): the solver start (nil: the level's start),
    /// result kind, solution count, move count, changed entries, work, certificate entries, dead ends per constraint
    /// [0, 1, 2], target (nil for none), the turns in run form, the contrast's text (nil for none) and
    /// `contradictsFlag`.
    struct SolverNote: Sendable {
        let id: String
        let start: OrchardSetting?
        let kind: String
        let solutions: Int
        let moves: Int
        let changed: Int
        let work: Int
        let entries: Int
        let deadEnds: [Int]
        let target: OrchardSetting?
        let steps: [String]
        let contrast: String?
        let flag: Bool
    }

    /// A note with a witness.
    static func solvedNote(_ id: String, start: OrchardSetting? = nil, kind: String = "solved", solutions: Int,
                           moves: Int, changed: Int, work: Int, entries: Int, deadEnds: [Int],
                           target: OrchardSetting, steps: [String], contrast: String?,
                           flag: Bool = false) -> SolverNote {
        SolverNote(id: id, start: start, kind: kind, solutions: solutions, moves: moves, changed: changed, work: work,
                   entries: entries, deadEnds: deadEnds, target: target, steps: steps, contrast: contrast, flag: flag)
    }

    /// A note without a witness (unsolvable).
    static func unsolvableNote(_ id: String, work: Int, entries: Int, deadEnds: [Int]) -> SolverNote {
        SolverNote(id: id, start: nil, kind: "unsolvable", solutions: 0, moves: 0, changed: 0, work: work,
                   entries: entries, deadEnds: deadEnds, target: nil, steps: [], contrast: nil, flag: false)
    }

    /// The contrast text "a0-1 -> unripe::0:", the most common one.
    static let a0DownUnlit: String = "a0-1 -> unripe::0:"

    /// The model's notes on the ten fixed levels (spec §Model predictions), in ``OrchardFixtures/ids`` order.
    static let fixedNotes: [SolverNote] = [
        solvedNote("r03-g15-fx-small", solutions: 1, moves: 4, changed: 3, work: 2_549, entries: 2_304,
                   deadEnds: [1_485, 640, 178], target: board([2, 2, 2], [3, 6, 8]),
                   steps: ["a0+1", "a1-1", "p1+1 x2"], contrast: "a0+1 -> unripe::1:"),
        unsolvableNote("r03-g15-cx-scorch", work: 53, entries: 48, deadEnds: [3, 45, 0]),
        solvedNote("r03-g15-cx-delay", solutions: 1, moves: 5, changed: 1, work: 53, entries: 48,
                   deadEnds: [4, 43, 0], target: board([3, 3], [9, 5]), steps: ["p0-1 x5"], contrast: a0DownUnlit),
        solvedNote("r03-g15-cx-off", solutions: 12, moves: 3, changed: 1, work: 53, entries: 48,
                   deadEnds: [19, 17, 0], target: board([0, 2], [8, 0]), steps: ["a0-1 x3"],
                   contrast: "a0+1 -> unripe:1::2"),
        solvedNote("r03-g15-strip", solutions: 2, moves: 1, changed: 1, work: 53, entries: 48, deadEnds: [6, 40, 0],
                   target: board([2], [0]), steps: ["p0-1"], contrast: "a0+1 -> unripe:0::"),
        solvedNote("r03-g15-duo", solutions: 4, moves: 4, changed: 3, work: 2_549, entries: 2_304,
                   deadEnds: [940, 1_342, 18], target: board([1, 2], [0, 2]), steps: ["p0+1", "a1+1", "p1+1 x2"],
                   contrast: "a0+1 -> unripe:0,1,2::"),
        solvedNote("r03-g15-quad", solutions: 3, moves: 8, changed: 3, work: 2_549, entries: 2_304,
                   deadEnds: [827, 1_465, 9], target: board([2, 3, 2, 3], [8, 5, 11, 2]),
                   steps: ["a0-1", "p0+1 x3", "p2+1 x4"], contrast: "a0+1 -> unripe:0,5::3,4"),
        solvedNote("r03-g15-tall", solutions: 1, moves: 6, changed: 2, work: 53, entries: 48, deadEnds: [21, 26, 0],
                   target: board([1, 2, 1], [0, 9, 5]), steps: ["a1+1", "p1-1 x5"],
                   contrast: "a1+1 -> unripe:0,3::1"),
        solvedNote("r03-g15-even", solutions: 1, moves: 5, changed: 2, work: 53, entries: 48, deadEnds: [35, 12, 0],
                   target: board([1, 1], [3, 7]), steps: ["a1-1 x2", "p1-1 x3"], contrast: "a1+1 -> unripe:5::1"),
        solvedNote("r03-g15-grove", solutions: 980, moves: 8, changed: 3, work: 122_357, entries: 110_592,
                   deadEnds: [93_019, 16_591, 2], target: board([3, 0, 3, 0], [5, 1, 3, 8]),
                   steps: ["p0+1 x2", "a1-1 x3", "a3-1 x3"], contrast: "p0+1 -> unripe:0,1,2,3,4::"),
    ]

    /// The model's notes on the model levels, in ``counterexamples()`` order, then cx-still from ``stillStart``.
    static let counterNotes: [SolverNote] = [
        solvedNote("r03-g15-cx-flag", solutions: 1, moves: 5, changed: 1, work: 53, entries: 48, deadEnds: [4, 43, 0],
                   target: board([3, 3], [9, 5]), steps: ["p0-1 x5"], contrast: a0DownUnlit, flag: true),
        solvedNote("r03-g15-cx-stop", solutions: 5, moves: 3, changed: 1, work: 53, entries: 48, deadEnds: [1, 42, 0],
                   target: board([3], [7]), steps: ["p0+1 x3"], contrast: "p0+1 -> unripe:0::"),
        solvedNote("r03-g15-cx-tight", solutions: 1, moves: 5, changed: 1, work: 53, entries: 48,
                   deadEnds: [4, 43, 0], target: board([3, 3], [9, 5]), steps: ["p0-1 x5"], contrast: a0DownUnlit),
        solvedNote("r03-g15-cx-keep", solutions: 3, moves: 3, changed: 1, work: 53, entries: 48, deadEnds: [11, 31, 3],
                   target: board([2], [1]), steps: ["p0+1 x3"], contrast: a0DownUnlit),
        solvedNote("r03-g15-cx-cheap", solutions: 3, moves: 4, changed: 2, work: 53, entries: 48, deadEnds: [5, 39, 1],
                   target: board([2], [8]), steps: ["a0-1", "p0+1 x3"], contrast: "a0+1 -> unripe:0::1"),
        solvedNote("r03-g15-cx-still", solutions: 11, moves: 1, changed: 1, work: 53, entries: 48,
                   deadEnds: [0, 37, 0], target: board([1], [11]), steps: ["a0+1"], contrast: a0DownUnlit),
        solvedNote("r03-g15-cx-still", start: stillStart, kind: "trivial", solutions: 11, moves: 0, changed: 0,
                   work: 53, entries: 48, deadEnds: [0, 37, 0], target: board([2], [11]), steps: [], contrast: nil),
    ]

    /// The model's notes on the small levels, in ``sfIDs`` order (research S7).
    static let sfNotes: [SolverNote] = [
        solvedNote("r03-g15-sf-01", solutions: 3, moves: 6, changed: 2, work: 2_549, entries: 2_304,
                   deadEnds: [1_695, 606, 0], target: board([3, 3, 3], [9, 4, 1]), steps: ["p1+1 x3", "a2+1 x3"],
                   contrast: "a1-1 -> unripe::2,3:"),
        solvedNote("r03-g15-sf-02", solutions: 2, moves: 4, changed: 2, work: 53, entries: 48, deadEnds: [6, 40, 0],
                   target: board([2], [11]), steps: ["a0+1", "p0-1 x3"], contrast: "a0+1 -> unripe:0,1::"),
        solvedNote("r03-g15-sf-03", solutions: 356, moves: 4, changed: 1, work: 2_549, entries: 2_304,
                   deadEnds: [82, 1_866, 0], target: board([1, 3], [8, 8]), steps: ["p1-1 x4"],
                   contrast: "a1-1 -> unripe::0:"),
        solvedNote("r03-g15-sf-04", solutions: 112, moves: 4, changed: 2, work: 2_549, entries: 2_304,
                   deadEnds: [80, 1_364, 748], target: board([1, 2, 0], [10, 8, 1]), steps: ["p0-1 x3", "a1-1"],
                   contrast: "a0+1 -> unripe:::1"),
        solvedNote("r03-g15-sf-05", solutions: 4, moves: 3, changed: 1, work: 53, entries: 48, deadEnds: [0, 44, 0],
                   target: board([3], [11]), steps: ["a0+1 x3"], contrast: a0DownUnlit),
        solvedNote("r03-g15-sf-06", solutions: 4, moves: 2, changed: 2, work: 53, entries: 48, deadEnds: [14, 30, 0],
                   target: board([1], [7]), steps: ["a0+1", "p0+1"], contrast: a0DownUnlit),
        unsolvableNote("r03-g15-sf-07", work: 53, entries: 48, deadEnds: [0, 46, 2]),
        unsolvableNote("r03-g15-sf-08", work: 53, entries: 48, deadEnds: [15, 32, 1]),
        solvedNote("r03-g15-sf-09", solutions: 2, moves: 6, changed: 2, work: 53, entries: 48, deadEnds: [1, 45, 0],
                   target: board([3], [8]), steps: ["a0+1 x3", "p0+1 x3"], contrast: a0DownUnlit),
        unsolvableNote("r03-g15-sf-10", work: 53, entries: 48, deadEnds: [0, 42, 6]),
        solvedNote("r03-g15-sf-11", solutions: 1, moves: 5, changed: 1, work: 53, entries: 48, deadEnds: [1, 46, 0],
                   target: board([3, 3, 1], [9, 6, 0]), steps: ["p0-1 x5"], contrast: "a0-1 -> unripe::0,1:"),
        unsolvableNote("r03-g15-sf-12", work: 53, entries: 48, deadEnds: [6, 42, 0]),
        unsolvableNote("r03-g15-sf-13", work: 2_549, entries: 2_304, deadEnds: [179, 2_067, 58]),
        unsolvableNote("r03-g15-sf-14", work: 53, entries: 48, deadEnds: [30, 18, 0]),
        solvedNote("r03-g15-sf-15", solutions: 7, moves: 7, changed: 2, work: 53, entries: 48, deadEnds: [1, 40, 0],
                   target: board([2], [0]), steps: ["a0+1 x2", "p0-1 x5"], contrast: a0DownUnlit),
        unsolvableNote("r03-g15-sf-16", work: 53, entries: 48, deadEnds: [13, 34, 1]),
        solvedNote("r03-g15-sf-17", solutions: 1, moves: 6, changed: 2, work: 53, entries: 48, deadEnds: [8, 39, 0],
                   target: board([3, 3], [10, 6]), steps: ["a1+1 x3", "p1-1 x3"], contrast: "a1-1 -> unripe::0:"),
        solvedNote("r03-g15-sf-18", solutions: 1, moves: 3, changed: 1, work: 53, entries: 48, deadEnds: [0, 46, 1],
                   target: board([3], [11]), steps: ["a0+1 x3"], contrast: "a0-1 -> unripe::1:"),
        solvedNote("r03-g15-sf-19", solutions: 1, moves: 6, changed: 2, work: 53, entries: 48, deadEnds: [5, 42, 0],
                   target: board([2], [7]), steps: ["a0+1 x2", "p0+1 x4"], contrast: "a0+1 -> unripe:0,2::"),
        solvedNote("r03-g15-sf-20", solutions: 1, moves: 5, changed: 2, work: 53, entries: 48, deadEnds: [10, 37, 0],
                   target: board([1, 2], [4, 4]), steps: ["a1+1", "p1-1 x4"], contrast: "a1+1 -> unripe:0::"),
    ]

    /// The level of `note`: a fixture, a model level, or a small level.
    static func level(_ note: SolverNote) throws(E) -> Level {
        for level in try fixtureLevels() + counterexamples() where level.id == note.id { return level }
        return try sf(note.id)
    }

    /// The solver start of `note` on `level`: the note's setting, or the level's start.
    static func start(_ note: SolverNote, _ level: Level) -> OrchardSetting {
        note.start ?? level.startSetting
    }
}

/// The Interference Orchard solver against the brute force, the breadth-first count, the independent model's notes,
/// the counterexamples, the budget, the refusals and the impossibility flag (T-R03G1502-003).
@Suite struct InterferenceOrchardSolverTests {
    typealias Level = InterferenceOrchardLevel
    typealias Solver = InterferenceOrchardSolver
    typealias Field = InterferenceOrchardField
    typealias Puzzle = InterferenceOrchardPuzzle
    typealias F = OrchardFixtures
    typealias X = OrchardSolverFixtures

    // MARK: Helpers

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: OrchardSetting?, budget: Int) -> OrchardSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The result of `level` from `note`'s start: the cached grove result, or a fresh solve.
    static func result(_ level: Level, _ note: X.SolverNote) throws -> OrchardSolverResult {
        if level.id == "r03-g15-grove" && note.start == nil { return X.groveResult }
        return try Solver.solve(level, start: note.start)
    }

    /// Checks one level against one model note: kind, work, certificate size, dead ends and domain sizes, the brute
    /// force's count (not for grove), and for a witness its target, turns, changed entries, contrast and flag.
    static func check(_ level: Level, _ note: X.SolverNote) throws {
        #expect(level.id == note.id)
        let start: OrchardSetting = X.start(note, level)
        let result: OrchardSolverResult = try Self.result(level, note)
        #expect(X.kind(result) == note.kind, "\(note.id)")
        #expect(X.work(result) == note.work, "\(note.id)")
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == note.entries, "\(note.id)")
        #expect(proof?.domainSizes == X.sizes(level), "\(note.id)")
        #expect(proof.map { X.deadEnds($0) } == note.deadEnds, "\(note.id)")
        #expect(proof?.solutions.count == note.solutions, "\(note.id)")
        if level.settingCount <= X.smallLimit {
            #expect(X.brute(level, start: start).count == note.solutions, "\(note.id)")
        }
        guard let w = X.witness(result) else {
            #expect(note.solutions == 0 && note.target == nil && note.steps.isEmpty, "\(note.id)")
            return
        }
        #expect(w.solutionCount == note.solutions, "\(note.id)")
        #expect(w.isUnique == (note.solutions == 1), "\(note.id)")
        #expect(w.moveCount == note.moves, "\(note.id)")
        #expect(w.moves.count == note.moves, "\(note.id)")
        #expect(w.changedEntries == note.changed, "\(note.id)")
        #expect(w.target == note.target, "\(note.id)")
        #expect(w.work == note.work, "\(note.id)")
        #expect(X.runs(w.moves) == note.steps, "\(note.id)")
        #expect(X.contrastText(w.contrast) == note.contrast, "\(note.id)")
        #expect(w.contradictsFlag == note.flag, "\(note.id)")
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 131_072)
        #expect(OrchardSolverError.budget(0).reasonCode == "r3-g15.solver")
        #expect(OrchardSolverError.start("board").reasonCode == "r3-g15.solver")
    }

    @Test func levelsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try X.fixtureLevels() { fixtureIDs.append(level.id) }
        #expect(fixtureIDs == F.ids)
        #expect(X.fixedNotes.count == F.ids.count)
        for index in 0..<min(fixtureIDs.count, X.fixedNotes.count) {
            #expect(X.fixedNotes[index].id == fixtureIDs[index])
        }
        let counters: [Level] = try X.counterexamples()
        var counterIDs: [String] = []
        for level in counters { counterIDs.append(level.id) }
        #expect(counterIDs == ["r03-g15-cx-flag", "r03-g15-cx-stop", "r03-g15-cx-tight", "r03-g15-cx-keep",
                               "r03-g15-cx-cheap", "r03-g15-cx-still"])
        for index in 0..<counters.count {
            #expect(counters[index].settingCount == X.domain, "\(counters[index].id)")
            #expect(X.counterNotes[index].id == counters[index].id)
        }
        #expect(X.counterNotes.count == counters.count + 1)
        #expect(try X.all().count == 35)
        #expect(try X.smallLevels().count == 35)
        // Research S7: 7 unsolvable, 5 unique, 8 with several solutions; every witness fits its budget.
        let small: [Level] = try X.sfLevels()
        #expect(small.count == 20)
        #expect(try X.seeded().count == 20)
        #expect(X.sfNotes.count == 20)
        #expect(try X.sf01().id == "r03-g15-sf-01")
        #expect(try X.sf20().id == "r03-g15-sf-20")
        var seen: Set<String> = []
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var over: [String] = []
        for index in 0..<small.count {
            let level: Level = small[index]
            #expect(level.id == X.sfIDs[index])
            #expect(X.sfNotes[index].id == level.id)
            #expect(X.settingCount(level) == level.settingCount, "\(level.id)")
            #expect(level.settingCount <= X.smallLimit, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            let brute: X.Brute = X.brute(level)
            if brute.count == 0 { unsolvable += 1 }
            if brute.count == 1 { unique += 1 }
            if brute.count >= 2 { several += 1 }
            if brute.target != nil && brute.cost > level.budget { over.append(level.id) }
        }
        #expect(unsolvable == 7)
        #expect(unique == 5)
        #expect(several == 8)
        #expect(over.isEmpty)
    }

    // MARK: The board rule (FR-R03G1502-007)

    /// Settings that are not boards of `level`: a power or a phase too few or too many, nothing, every emitter at
    /// power −1 and 4 and at phase −1 and 12, and every pinned emitter moved by one power or one phase.
    static func nonBoards(_ level: Level) -> [OrchardSetting] {
        let start: OrchardSetting = level.startSetting
        var probes: [OrchardSetting] = []
        probes.append(X.board(Array(start.powers.dropLast()), start.phases))
        probes.append(X.board(start.powers, Array(start.phases.dropLast())))
        probes.append(X.board(start.powers + [1], start.phases))
        probes.append(X.board(start.powers, start.phases + [0]))
        probes.append(X.board([], []))
        for emitter in 0..<level.emitterCells.count {
            for power in [-1, 4] {
                var bad: OrchardSetting = start
                bad.powers[emitter] = power
                probes.append(bad)
            }
            for phase in [-1, 12] {
                var bad: OrchardSetting = start
                bad.phases[emitter] = phase
                probes.append(bad)
            }
            if level.pinned.contains(emitter) {
                var movedPower: OrchardSetting = start
                movedPower.powers[emitter] = (start.powers[emitter] + 1) % X.line
                probes.append(movedPower)
                var movedPhase: OrchardSetting = start
                movedPhase.phases[emitter] = (start.phases[emitter] + 1) % X.ring
                probes.append(movedPhase)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        for level in try X.all() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            let found: X.Enumeration = X.enumeration(level)
            #expect(found.settings == level.settingCount, "\(level.id)")
            #expect(found.nonBoards == 0, "\(level.id)")
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.powers) \(probe.phases)")
            }
        }
        // grove: its start is a board and its probes are not (no enumeration).
        let grove: Level = try F.grove()
        #expect(Puzzle(level: grove).isBoard(grove.startSetting))
        for probe in Self.nonBoards(grove) { #expect(!Puzzle(level: grove).isBoard(probe)) }
        #expect(Puzzle(level: try X.cxStill()).isBoard(X.stillStart))
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g15-fx-small: powers 1, 3, 2, phases 3, 4, 8, emitter 2 pinned (power 2 phase 8).
        let puzzle: Puzzle = Puzzle(level: try F.fxSmall())
        #expect(puzzle.isBoard(X.board([1, 3, 2], [3, 4, 8])))       // the start
        #expect(puzzle.isBoard(F.fxSolution))                         // the solution
        #expect(puzzle.isBoard(X.board([0, 3, 2], [0, 11, 8])))      // turnable emitters at the ends
        #expect(!puzzle.isBoard(X.board([1, 3, 3], [3, 4, 8])))      // pinned power moved
        #expect(!puzzle.isBoard(X.board([1, 3, 2], [3, 4, 9])))      // pinned phase moved
        #expect(!puzzle.isBoard(X.board([-1, 3, 2], [3, 4, 8])))     // power −1
        #expect(!puzzle.isBoard(X.board([1, 4, 2], [3, 4, 8])))      // power 4
        #expect(!puzzle.isBoard(X.board([1, 3, 2], [-1, 4, 8])))     // phase −1
        #expect(!puzzle.isBoard(X.board([1, 3, 2], [3, 12, 8])))     // phase 12
        #expect(!puzzle.isBoard(X.board([1, 3], [3, 4, 8])))         // two powers for three emitters
        #expect(!puzzle.isBoard(X.board([1, 3, 2], [3, 4])))         // two phases for three emitters
        #expect(!puzzle.isBoard(X.board([1, 3, 2, 0], [3, 4, 8])))   // four powers
        #expect(!puzzle.isBoard(X.board([1, 3, 2], [3, 4, 8, 0])))   // four phases
        #expect(!puzzle.isBoard(X.board([], [])))                    // nothing
    }

    // MARK: Witness against the brute force (FR-R03G1502-001 … 004, SC-R03G1502-001, -002, -007)

    @Test func everyLevelMatchesBruteForceAndBreadthFirstCount() throws {
        for level in try X.all() {
            let start: OrchardSetting = level.startSetting
            let brute: X.Brute = X.brute(level, start: start)
            let result: OrchardSolverResult = try Solver.solve(level)
            #expect(X.work(result) >= 1 && X.work(result) <= Solver.defaultBudget, "\(level.id)")
            let reach: [OrchardSetting: Int] = X.distances(level, from: start)
            guard let target = brute.target else {
                #expect(X.kind(result) == "unsolvable", "\(level.id)")
                #expect(X.certificate(result) != nil, "\(level.id)")
                #expect(X.bfsFewest(level, from: start) == nil, "\(level.id)")
                continue
            }
            #expect(X.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(level.id)")
            guard let w = X.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(X.entries(level, w.target) == brute.entries, "\(level.id)")
            #expect(w.moveCount == brute.cost, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedEntries == brute.changed, "\(level.id)")
            #expect(w.solutionCount == brute.count, "\(level.id)")
            #expect(w.isUnique == (brute.count == 1), "\(level.id)")
            #expect(w.work == X.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == X.expectedMoves(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == X.expectedContrast(level, target: target), "\(level.id)")
            // The dial cost is the breadth-first distance, and no solving setting is nearer.
            #expect(reach[target] == w.moveCount, "\(level.id)")
            #expect(X.bfsFewest(level, from: start) == w.moveCount, "\(level.id)")
            #expect(Field.firstViolation(level, prefix: X.values(entries: brute.entries)) == nil, "\(level.id)")
            #expect(Field.physicalJudge(level, w.target) == .solved, "\(level.id)")
            if let contrast = w.contrast {
                let next: OrchardSetting? = Puzzle(level: level).apply(contrast.move, to: target)
                #expect(next.map { Field.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    @Test func fixedLevelsGiveTheModelTable() throws {
        // Spec §Model predictions: verdict, turns, solutions, work, certificate entries, target, turns and contrast
        // for the ten R03-G15-01 fixtures (default start and budget; grove from the one cached solve).
        let levels: [Level] = try X.fixtureLevels()
        #expect(levels.count == X.fixedNotes.count)
        for index in 0..<min(levels.count, X.fixedNotes.count) {
            try Self.check(levels[index], X.fixedNotes[index])
        }
        // Every witness fits its level budget.
        for index in 0..<min(levels.count, X.fixedNotes.count) {
            if let w = X.witness(try Self.result(levels[index], X.fixedNotes[index])) {
                #expect(w.moveCount <= levels[index].budget, "\(levels[index].id)")
            }
        }
    }

    @Test func counterexamplesAndSmallLevelsGiveTheModelNotes() throws {
        for note in X.counterNotes {
            try Self.check(try X.level(note), note)
        }
        for note in X.sfNotes {
            try Self.check(try X.sf(note.id), note)
        }
    }

    @Test func groveIsSolvedOnceWithItsFullCertificate() throws {
        // Three turnable emitters, 110,592 settings: work 1 + 4 + 48 + 192 + 2,304 + 9,216 + 110,592, every setting
        // kept in the certificate (110,592 ≤ 131,072).
        let grove: Level = try F.grove()
        #expect(Field.variables(grove) == [0, 1, 3])
        #expect(X.kind(X.groveResult) == "solved")
        #expect(X.work(X.groveResult) == 1 + 4 + 48 + 192 + 2_304 + 9_216 + 110_592)
        let proof: ProductRefutation? = X.certificate(X.groveResult)
        #expect(proof?.entries.count == 110_592)
        #expect((proof?.entries.count ?? Int.max) <= Solver.certificateLimit)
        #expect(proof?.domainSizes == [4, 12, 4, 12, 4, 12])
        #expect(proof?.solutions.count == 980)
        let w: OrchardWitness? = X.witness(X.groveResult)
        #expect(w?.moves == X.p(0, 1, 2) + X.a(1, -1, 3) + X.a(3, -1, 3))
        #expect(w?.solutionCount == 980)
        #expect(w?.isUnique == false)
        #expect(w?.contradictsFlag == false)
        #expect(w.flatMap { X.replay(grove, from: grove.startSetting, $0.moves) } == w?.target)
        #expect(w?.contrast == X.expectedContrast(grove, target: X.board([3, 0, 3, 0], [5, 1, 3, 8])))
        #expect(w.map { Field.physicalJudge(grove, $0.target) } == .solved)
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try X.all() {
            let result: OrchardSolverResult = try Solver.solve(level)
            guard let certificate = X.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let brute: X.Brute = X.brute(level)
            #expect(certificate.domainSizes == X.sizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            // No prefix is refuted before it is full: every setting is one entry.
            #expect(certificate.entries.count == level.settingCount, "\(level.id)")
            #expect(certificate.solutions == brute.solutions, "\(level.id)")
            var deadEndTotal: Int = 0
            for count in X.deadEnds(certificate) { deadEndTotal += count }
            #expect(deadEndTotal + brute.count == level.settingCount, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOneEmitterByEmitter() throws {
        // FR-R03G1502-004: each turn is accepted from the setting before it, the last setting is the target, and the
        // turns run emitter by emitter in `variables` order, power turns before phase turns, one direction per dial,
        // each dial's count its line or ring cost.
        for level in try X.all() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let emitters: [Int] = Field.variables(level)
            var state: OrchardSetting = level.startSetting
            var accepted: Int = 0
            var lastControl: Int = -1
            var lastDirection: Int = 0
            for move in w.moves {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id): \(X.text(move)) refused")
                    break
                }
                state = next
                accepted += 1
                #expect(emitters.contains(move.control / 2), "\(level.id)")
                #expect(move.control >= lastControl, "\(level.id)")
                if move.control == lastControl { #expect(move.direction == lastDirection, "\(level.id)") }
                lastControl = move.control
                lastDirection = move.direction
            }
            #expect(accepted == w.moves.count, "\(level.id)")
            #expect(state == w.target, "\(level.id)")
            #expect(X.replay(level, from: level.startSetting, w.moves) == w.target, "\(level.id)")
            let from: [Int] = X.entries(level, level.startSetting)
            let to: [Int] = X.entries(level, w.target)
            for slot in 0..<from.count {
                let control: Int = 2 * emitters[slot / 2] + slot % 2
                var count: Int = 0
                for move in w.moves where move.control == control { count += 1 }
                let expected: Int = slot % 2 == 0 ? abs(to[slot] - from[slot]) : X.ringCost(from[slot], to[slot])
                #expect(count == expected, "\(level.id) control \(control)")
            }
        }
        // The tie at 6 turns +1: r03-g15-cx-delay from power 3 phase 3 reaches its only solution (phase 9) by p0 +1 ×6.
        let delay: Level = try F.cxDelay()
        let tieStart: OrchardSetting = X.board([3, 3], [3, 5])
        #expect(X.forward(3, 9) == 6)
        let tie: OrchardWitness? = X.witness(try Solver.solve(delay, start: tieStart))
        #expect(tie?.moves == X.p(0, 1, 6))
        #expect(tie?.target == F.cxDelaySolution)
        #expect(X.replay(delay, from: tieStart, tie?.moves ?? []) == F.cxDelaySolution)
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from every board of each 48-setting level: a solving board is trivial with 0 turns; otherwise the
        // witness is the brute force's from that board. The search does not depend on the start (research S2), so
        // neither do the solution count, the work and the certificate.
        var levels: [Level] = []
        for level in try X.all() where level.settingCount == X.domain { levels.append(level) }
        #expect(levels.count == 28)
        for level in levels {
            let base: OrchardSolverResult = try Solver.solve(level)
            for start in X.settings(level) {
                let brute: X.Brute = X.brute(level, start: start)
                let result: OrchardSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.powers) \(start.phases)"
                #expect(X.work(result) == X.work(base), "\(label)")
                #expect(X.certificate(result) == X.certificate(base), "\(label)")
                guard let target = brute.target else {
                    #expect(X.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(X.kind(result) == (brute.cost == 0 ? "trivial" : "solved"), "\(label)")
                let w: OrchardWitness? = X.witness(result)
                #expect(w?.target == target, "\(label)")
                #expect(w?.moveCount == brute.cost, "\(label)")
                #expect(w?.changedEntries == brute.changed, "\(label)")
                #expect(w?.solutionCount == brute.count, "\(label)")
                #expect(w?.moves == X.expectedMoves(level, from: start, to: target), "\(label)")
                #expect(X.replay(level, from: start, w?.moves ?? []) == target, "\(label)")
                #expect(w?.contrast == X.expectedContrast(level, target: target), "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try X.all() {
            let first: OrchardSolverResult = try Solver.solve(level)
            let second: OrchardSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes (acceptance scenarios, counterexamples 1 … 3, keeper levels; SC-R03G1502-008)

    @Test func acceptanceScenarioFxSmall() throws {
        // r03-g15-fx-small: a0 +1, a1 −1, p1 +1 ×2 (R03-G15-01's fxWitness), unique, work 2,549, 2,304 entries.
        let level: Level = try F.fxSmall()
        #expect(Field.variables(level) == [0, 1])
        let expectedMoves: [DialTurn] = X.a(0, 1) + X.a(1, -1) + X.p(1, 1, 2)
        #expect(expectedMoves == F.fxWitness)
        let result: OrchardSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: OrchardWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves == F.fxWitness)
        #expect(w?.moveCount == 4)
        #expect(w?.changedEntries == 3)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 2_549)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.domainSizes == [4, 12, 4, 12])
        #expect(w?.certificate?.solutions == [[2, 3, 2, 6]])
        #expect(w?.certificate?.entries.count == 2_304)
        let reason: OrchardJudgement = .unripe(scorched: [], unlit: [1], woken: [])
        #expect(w?.contrast == OrchardContrast(move: X.turn(0, 1), reason: reason))
        #expect(w?.contrast?.reason.canonicalText == "unripe::1:")
        #expect(X.replay(level, from: level.startSetting, F.fxWitness) == F.fxSolution)
    }

    @Test func powerIsALine() throws {
        // Counterexample 1 (r03-g15-cx-off): a0 −1 ×3 to power 0 phase 8, 12 solutions, not unique; a ring would
        // claim 1 turn (a0 +1, 3 → 0), which the puzzle refuses at the stop.
        let level: Level = try F.cxOff()
        let result: OrchardSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: OrchardWitness? = X.witness(result)
        #expect(w?.moves == X.a(0, -1, 3))
        #expect(w?.target == F.cxOffNearest)
        #expect(w?.changedEntries == 1)
        #expect(w?.solutionCount == 12)
        #expect(w?.isUnique == false)
        #expect(w?.work == 53)
        #expect(w?.certificate?.entries.count == 48)
        #expect(w?.contrast == OrchardContrast(move: X.turn(0, 1),
                                               reason: .unripe(scorched: [1], unlit: [], woken: [2])))
        // The ring reading: 3 → 0 is 1 step forward on a 4-ring; the puzzle refuses a0 +1 at power 3.
        let ringForward: Int = ((0 - 3) % 4 + 4) % 4
        #expect(min(ringForward, 4 - ringForward) == 1)
        #expect(Puzzle(level: level).apply(X.turn(0, 1), to: level.startSetting) == nil)
        #expect(X.bfsMoveCount(level, from: level.startSetting, to: F.cxOffNearest) == 3)
        // With budget 2 the line answer (3 turns) is over the budget; a ring claim (1) would not be.
        #expect((w?.moveCount ?? 0) > 2)
    }

    @Test func dishonestFlagIsContradicted() throws {
        // Counterexample 2 (r03-g15-cx-flag): cx-delay's data flagged impossible; the physical search solves it by
        // p0 −1 ×5 (power 3 phase 9) and says the witness contradicts the flag; the honest twin cx-scorch is
        // unsolvable.
        let level: Level = try X.cxFlag()
        #expect(level.certifiedImpossible)
        #expect(Field.judge(level, level.startSetting) == .impossible)
        let result: OrchardSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: OrchardWitness? = X.witness(result)
        #expect(w?.moves == X.p(0, -1, 5))
        #expect(w?.target == F.cxDelaySolution)
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 53)
        #expect(w?.contradictsFlag == true)
        let delay: OrchardWitness? = X.witness(try Solver.solve(try F.cxDelay()))
        #expect(delay?.target == w?.target)
        #expect(delay?.moves == w?.moves)
        #expect(delay?.contradictsFlag == false)
        let honest: OrchardSolverResult = try Solver.solve(try F.cxScorch())
        #expect(X.kind(honest) == "unsolvable")
        #expect(X.work(honest) == 53)
        #expect(X.certificate(honest)?.entries.count == 48)
        #expect(X.certificate(honest)?.solutions.isEmpty == true)
        #expect(X.certificate(honest).map { X.deadEnds($0) } == [3, 45, 0])
    }

    @Test func contrastSkipsTheStopAndAStillSolvingTurn() throws {
        // Counterexample 3 (r03-g15-cx-stop): p0 +1 ×3 to power 3 phase 7, 5 solutions; at the target the puzzle
        // offers a0 −1, p0 +1, p0 −1 (a0 +1 left out), a0 −1 still solves, so the contrast is p0 +1 (the spot
        // scorches).
        let level: Level = try X.cxStop()
        #expect(Field.judge(level, level.startSetting).canonicalText == "unripe::0:")
        let w: OrchardWitness? = X.witness(try Solver.solve(level))
        let target: OrchardSetting = X.board([3], [7])
        #expect(w?.target == target)
        #expect(w?.moves == X.p(0, 1, 3))
        #expect(w?.solutionCount == 5)
        let offered: [DialTurn] = Puzzle(level: level).moves(in: target)
        #expect(offered == [X.turn(0, -1), X.turn(1, 1), X.turn(1, -1)])
        #expect(Field.physicalJudge(level, X.board([2], [7])) == .solved)
        #expect(w?.contrast == OrchardContrast(move: X.turn(1, 1),
                                               reason: .unripe(scorched: [0], unlit: [], woken: [])))
    }

    @Test func witnessOverTheLevelBudgetIsStillReported() throws {
        // Edge Cases (r03-g15-cx-tight): cx-delay's data with budget 4; the solver reports the true minimum, 5 turns
        // p0 −1, one over the level budget, and the puzzle still accepts every turn.
        let level: Level = try X.cxTight()
        #expect(level.budget == 4)
        let result: OrchardSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: OrchardWitness? = X.witness(result)
        #expect(w?.moves == X.p(0, -1, 5))
        #expect(w?.moveCount == 5)
        #expect((w?.moveCount ?? 0) > level.budget)
        #expect(w?.solutionCount == 1)
        #expect(w?.target == F.cxDelaySolution)
        #expect(w?.contradictsFlag == false)
        #expect(X.replay(level, from: level.startSetting, w?.moves ?? []) == F.cxDelaySolution)
    }

    @Test func keeperPrefersFewerChangedEntriesOnACostTie() throws {
        // r03-g15-cx-keep: three solutions; power 1 phase 0 (entries [1, 0]) and power 2 phase 1 ([2, 1]) both cost 3
        // turns from power 2 phase 10, changing 2 and 1 entries; the keeper keeps the later [2, 1].
        let level: Level = try X.cxKeep()
        let brute: X.Brute = X.brute(level)
        #expect(brute.count == 3)
        #expect(brute.solutions.contains([1, 0]))
        #expect(brute.solutions.contains([2, 1]))
        let origin: [Int] = X.entries(level, level.startSetting)
        #expect(origin == [2, 10])
        let early: (turns: Int, changed: Int) = X.cost(from: origin, to: [1, 0])
        let kept: (turns: Int, changed: Int) = X.cost(from: origin, to: [2, 1])
        #expect(early.turns == 3 && early.changed == 2)
        #expect(kept.turns == 3 && kept.changed == 1)
        let w: OrchardWitness? = X.witness(try Solver.solve(level))
        #expect(w?.target == X.board([2], [1]))
        #expect(w?.moves == X.p(0, 1, 3))
        #expect(w?.changedEntries == 1)
        #expect(w?.solutionCount == 3)
        #expect(w?.contrast == OrchardContrast(move: X.turn(0, -1),
                                               reason: .unripe(scorched: [], unlit: [0], woken: [])))
    }

    @Test func keeperPrefersFewerTurnsOverFewerChangedEntries() throws {
        // r03-g15-cx-cheap: the kept target costs 4 turns and changes 2 entries (a0 3 → 2, p0 5 → 8); power 3 phase
        // 10 also solves, costing 5 turns and changing 1 entry.
        let level: Level = try X.cxCheap()
        let w: OrchardWitness? = X.witness(try Solver.solve(level))
        #expect(w?.target == X.board([2], [8]))
        #expect(w?.moves == X.a(0, -1) + X.p(0, 1, 3))
        #expect(w?.moveCount == 4)
        #expect(w?.changedEntries == 2)
        #expect(w?.solutionCount == 3)
        let costlier: OrchardSetting = X.board([3], [10])
        #expect(Field.physicalJudge(level, costlier) == .solved)
        let c: (turns: Int, changed: Int) = X.cost(from: X.entries(level, level.startSetting),
                                                   to: X.entries(level, costlier))
        #expect(c.turns == 5 && c.changed == 1)
        #expect(w?.contrast == OrchardContrast(move: X.turn(0, 1),
                                               reason: .unripe(scorched: [0], unlit: [], woken: [1])))
    }

    // MARK: Budget and trivial starts (FR-R03G1502-005, SC-R03G1502-003, -005)

    @Test func budgetIsHonoured() throws {
        // r03-g15-fx-small needs 2,549 nodes: budgets 1, 2, 100 and 2,548 give undecided(work: budget); 2,549 and the
        // default give the result.
        let small: Level = try F.fxSmall()
        let ample: OrchardSolverResult = try Solver.solve(small)
        #expect(X.work(ample) == 2_549)
        for budget in [1, 2, 100, 2_548] {
            #expect(try Solver.solve(small, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(small, budget: 2_549) == ample)
        #expect(try Solver.solve(small, budget: Solver.defaultBudget) == ample)
        // Every brute-forced level: one node short of its need is undecided, its need gives the result.
        for level in try X.all() {
            let result: OrchardSolverResult = try Solver.solve(level)
            let need: Int = X.work(result)
            #expect(X.kind(result) != "undecided", "\(level.id)")
            #expect(need == (level.settingCount == X.domain ? 53 : 2_549), "\(level.id)")
            #expect(try Solver.solve(level, budget: need) == result, "\(level.id)")
            #expect(try Solver.solve(level, budget: need - 1) == .undecided(work: need - 1), "\(level.id)")
        }
    }

    @Test func stillHasNoContrastFromItsSolvingStart() throws {
        // r03-g15-cx-still (clarify): from its start (power 0 phase 11, unripe::0:) 1 turn a0 +1 with contrast a0 −1;
        // from power 2 phase 11 trivial, no turn and no contrast (all four turns still solve).
        let level: Level = try X.cxStill()
        #expect(Field.physicalJudge(level, level.startSetting).canonicalText == "unripe::0:")
        let solved: OrchardSolverResult = try Solver.solve(level)
        #expect(X.kind(solved) == "solved")
        #expect(X.witness(solved)?.moves == X.a(0, 1))
        #expect(X.witness(solved)?.target == X.board([1], [11]))
        #expect(X.witness(solved)?.changedEntries == 1)
        #expect(X.witness(solved)?.solutionCount == 11)
        #expect(X.witness(solved)?.contrast == OrchardContrast(move: X.turn(0, -1),
                                                               reason: .unripe(scorched: [], unlit: [0], woken: [])))
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.moves(in: X.stillStart).count == 4)
        for move in puzzle.moves(in: X.stillStart) {
            let next: OrchardSetting? = puzzle.apply(move, to: X.stillStart)
            #expect(next.map { Field.physicalJudge(level, $0) } == .solved, "\(X.text(move))")
        }
        let trivial: OrchardSolverResult = try Solver.solve(level, start: X.stillStart)
        #expect(X.kind(trivial) == "trivial")
        let w: OrchardWitness? = X.witness(trivial)
        #expect(w?.target == X.stillStart)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedEntries == 0)
        #expect(w?.solutionCount == 11)
        #expect(w?.work == 53)
        #expect(w?.certificate?.entries.count == 48)
        #expect(w?.contrast == nil)
        #expect(X.expectedContrast(level, target: X.stillStart) == nil)
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g15-fx-small from its only solving setting: trivial, 0 turns, unique, the same work and certificate, and
        // the contrast a0 +1, unripe::1: (spec Edge Cases).
        let small: Level = try F.fxSmall()
        let result: OrchardSolverResult = try Solver.solve(small, start: F.fxSolution)
        #expect(X.kind(result) == "trivial")
        let w: OrchardWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.changedEntries == 0)
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 2_549)
        #expect(w?.certificate?.solutions == [[2, 3, 2, 6]])
        #expect(w?.contrast == X.expectedContrast(small, target: F.fxSolution))
        #expect(X.contrastText(w?.contrast) == "a0+1 -> unripe::1:")
    }

    // MARK: Refusals (FR-R03G1502-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        var starts: [OrchardSetting?] = [nil, nil, nil]
        var budgets: [Int] = [0, -1, Solver.maxBudget + 1]
        var errors: [OrchardSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        let badStarts: [OrchardSetting] = [
            X.board([1, 3, 2], [3, 4]),          // two phases for three emitters
            X.board([1, 3], [3, 4, 8]),          // two powers for three emitters
            X.board([1, 3, 3], [3, 4, 8]),       // pinned emitter 2 power moved
            X.board([1, 3, 2], [3, 4, 9]),       // pinned emitter 2 phase moved
            X.board([-1, 3, 2], [3, 4, 8]),      // power −1
            X.board([1, 4, 2], [3, 4, 8]),       // power 4
            X.board([1, 3, 2], [-1, 4, 8]),      // phase −1
            X.board([1, 3, 2], [3, 12, 8]),      // phase 12
            X.board([], []),                     // nothing
        ]
        for start in badStarts {
            starts.append(start)
            budgets.append(100)
            errors.append(.start("board"))
        }
        #expect(errors.count >= 4)
        for index in 0..<errors.count {
            let error: OrchardSolverError? = Self.refusal(small, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g15.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: X.board([1, 3, 2], [3, 4]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: X.board([1, 3, 3], [3, 4, 8]), budget: Solver.maxBudget + 1)
                == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: F.fxSolution, budget: 1) == nil)
        #expect(Self.refusal(small, start: small.startSetting, budget: 100) == nil)
        #expect(Self.refusal(small, start: X.board([0, 3, 2], [0, 11, 8]), budget: 100) == nil)
    }

    // MARK: The impossibility flag (FR-R03G1502-006)

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        // r03-g15-cx-flag: the witness contradicts the flag from the start (solved) and from its target (trivial).
        let flagged: Level = try X.cxFlag()
        let solved: OrchardSolverResult = try Solver.solve(flagged)
        #expect(X.kind(solved) == "solved")
        #expect(X.witness(solved)?.contradictsFlag == true)
        let trivial: OrchardSolverResult = try Solver.solve(flagged, start: F.cxDelaySolution)
        #expect(X.kind(trivial) == "trivial")
        #expect(X.witness(trivial)?.contradictsFlag == true)
        // r03-g15-fx-small flagged: the same witness, contradicting the flag.
        let fx: Level = try F.fxSmall()
        let fxFlagged: Level = try X.make("r03-g15-fx-flagged", fx.width, fx.height, emitters: fx.emitterCells,
                                          powers: fx.powers, phases: fx.phases, pinned: fx.pinned,
                                          spots: fx.spotCells, growth: fx.growth, wave: fx.waveNumber,
                                          light: fx.lightThreshold, cap: fx.scorchCap, budget: fx.budget,
                                          flagged: true)
        let fxWitness: OrchardWitness? = X.witness(try Solver.solve(fxFlagged))
        #expect(fxWitness?.contradictsFlag == true)
        #expect(fxWitness?.target == F.fxSolution)
        #expect(fxWitness?.moves == F.fxWitness)
        // Every unflagged level with a witness gives false (grove from the cached solve).
        for level in try X.all() where !level.certifiedImpossible {
            if let w = X.witness(try Solver.solve(level)) { #expect(w.contradictsFlag == false, "\(level.id)") }
        }
        #expect(X.witness(X.groveResult)?.contradictsFlag == false)
        // A flagged level with no solving setting is unsolvable: the flag is honest and nothing contradicts it.
        let scorch: Level = try F.cxScorch()
        #expect(scorch.certifiedImpossible)
        #expect(X.kind(try Solver.solve(scorch)) == "unsolvable")
    }
}
