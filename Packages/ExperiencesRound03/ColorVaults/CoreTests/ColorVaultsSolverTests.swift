// ColorVaultsSolverTests — feature R03-G16-02 T-R03G1602-003 (agent A) (FR-R03G1602-001 … 008, 011;
// SC-R03G1602-001 … 003, 008; clarifications of the specify and clarify sessions; spec §Model predictions,
// §Counterexamples 1 … 3, Edge Cases; research S2, S4, S6, S7, S8, S9; contracts/color-vaults-solver.md). The solver
// against one in-test brute force (`VaultSolverFixtures.brute`) over every setting of the turnable gates
// (`VaultFixtures.allSettings`, odometer order with the first turnable gate slowest), judged with R03-G16-01's
// independent plain judgement only (`VaultFixtures.plainJudge == "solved"`, the physical judgement written without the
// kernel) and costed by Σ ring distance min(d, 12 − d) per turnable gate, ties by the changed gates, then by the first
// shift vector met (odometer order). Every R03-G16-01 fixture, the model levels of this feature (r03-g16-cx-flag,
// -cx-still) and the 20 seeded small levels r03-g16-sf-01 … 20 give the same result kind, target, move count, changed
// entries and solution count; the move count also equals a breadth-first count over `ColorVaultsPuzzle.moves(in:)` /
// `apply`; the turns run gate by gate in chamber order, each gate by its ring plan (+1 on the tie at 6), and are
// accepted one by one by `ColorVaultsPuzzle.apply` from the start, ending at the target. `isBoard` accepts every start
// and every brute-forced setting and refuses a moved pinned gate, a shift of −1 or 12, a nonzero outer-vault shift and
// a wrong shift count; budgets below the need give `undecided(work: budget)`; a solving start gives `trivial` with 0
// turns; refusals carry "r3-g16.solver", the budget checked first; `contradictsFlag` is true exactly for a witness on a
// `certifiedImpossible` level.
//
// Expected values: the §Model predictions table (verdict, turns, solutions, work, certificate entries with the dead
// ends per constraint, target, turns and contrast) for the ten fixed levels, §Counterexamples 2 and 3 (r03-g16-cx-flag;
// r03-g16-cx-still from its start and from its solving start shift 2) and research S7's 20 seeded levels (seed 1602:
// verdict, moves, solutions, work, certificate entries) come from the independent model of the R03-G16-01 rules and
// the shared search (lead scripts g1602: model.py, sf2.py, extra.py, 2026-12-25). The seeded levels' changed entries,
// dead ends per constraint [0 astray, 1 leak, 2 clash], targets, turns and contrasts were read from the same model's
// `search` (agent A, 2026-12-25), which agrees with every value of research S7's table. Every other expectation is
// derived from the brute force or the breadth-first count. Every level is at most 20,736 settings (`quad`, research
// S8); each level is enumerated once per test process. Explicit types, plain loops, fixed values; no random source,
// no clock.
//
// Names the replay tests (ColorVaultsReplayTests) may use, all in ``VaultSolverFixtures`` (typealias X there), with
// ``VaultBrute`` at the top level:
// - levels `cxFlag()`, `cxStill()`, `cxStillSolvingStart`, `seeded()` (r03-g16-sf-01 … 20 in order), `sfIDs`,
//   `small()` (`VaultFixtures.fixtures()` + cx-flag + cx-still + seeded: 32 levels);
// - brute force `ringCost(_:_:)`, `forward(_:_:)`, `cost(from:to:)`, `values(_:_:)`, `setting(_:values:)`,
//   `solutions(_:)`, `brute(_:start:) -> VaultBrute` (`solutions`, `minCost`, `best`);
// - breadth first `bfsMoves(_:from:) -> Int?`;
// - turns `turn(_:_:)`, `turns(_:_:_:)`, `text(_:)` ("g2-1"), `runs(_:)`, `contrastText(_:)`;
// - expectations `expectedMoves(_:from:to:)`, `expectedContrastText(_:target:)`, `replay(_:from:_:) -> VaultSetting?`;
// - result access `kind(_:)`, `witness(_:)`, `certificate(_:)`, `work(_:)`, `deadEnds(_:)`, `sizes(_:)`;
// - model notes `Note`, `fixedNotes()`, `modelNotes()`, `sfNotes()`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

/// What the brute force found from one start.
struct VaultBrute: Equatable, Sendable {
    /// The solving value vectors of the turnable gates (their shifts in chamber order), in odometer order.
    let solutions: [[Int]]
    /// The fewest ring moves from the start to a solving setting; nil when none solves.
    let minCost: Int?
    /// The cheapest solving value vector: the least ring cost, then the fewest changed entries, then the first in
    /// odometer order; nil when none solves.
    let best: [Int]?
}

/// The shared solver-test fixtures: the model levels, the 20 seeded small levels, the brute force (each level
/// enumerated once per test process), the breadth-first count, the turn builders, the result accessors and the
/// independent model's notes. Internal so that the replay tests reuse them.
enum VaultSolverFixtures {
    typealias Level = ColorVaultsLevel
    typealias E = ColorVaultsError
    typealias F = VaultFixtures
    typealias Field = ColorVaultsField
    typealias Puzzle = ColorVaultsPuzzle
    typealias Solver = ColorVaultsSolver

    /// The shifts of the ring: 12.
    static let ring: Int = 12

    // MARK: Model levels

    /// r03-g16-cx-flag (§Counterexamples 2): the data of r03-g16-cx-shade with `certifiedImpossible` true. The play's
    /// commit says `impossible` at every setting, but gate 1 shift 2 solves physically.
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g16-cx-flag", parents: [-1, 0, 0, 1, 2], source: 0, shifts: [0, 7, 4, 9, 10],
                  filterStarts: [0, 8, 2, 2, 3], filterWidths: [0, 0, 4, 4, 2], pinned: [2, 3, 4],
                  targets: [-1, -1, -1, 11, 12], budget: 6, certifiedImpossible: true)
    }

    /// r03-g16-cx-still (§Counterexamples 3): 2 chambers, source hue 0, gate 1 turnable at shift 10 behind a filter
    /// (0, 6) (hues 0 … 5 absorbed), chamber 1 a dark target, budget 8. The start reads unmatched::1:; shifts 0 … 5
    /// solve.
    static func cxStill() throws(E) -> Level {
        try Level(id: "r03-g16-cx-still", parents: [-1, 0], source: 0, shifts: [0, 10], filterStarts: [0, 0],
                  filterWidths: [0, 6], pinned: [], targets: [-1, 12], budget: 8)
    }

    /// The solving start of r03-g16-cx-still: gate 1 at shift 2 (shifts 1 and 3 also solve, so no contrast).
    static let cxStillSolvingStart: VaultSetting = VaultSetting(shifts: [0, 2])

    // MARK: Seeded small levels (research S7, seed 1602)

    /// The ids r03-g16-sf-01 … 20, in order.
    static let sfIDs: [String] = makeIDs()

    /// "r03-g16-sf-" and the two-digit `number`.
    static func sfID(_ number: Int) -> String {
        "r03-g16-sf-" + (number < 10 ? "0" : "") + String(number)
    }

    /// The 20 seeded ids.
    static func makeIDs() -> [String] {
        var result: [String] = []
        for number in 1...20 { result.append(sfID(number)) }
        return result
    }

    /// A seeded level through the level initializer, field for field as research S7 writes it (filters as separate
    /// start and width lists).
    static func make(_ number: Int, parents: [Int], source: Int, shifts: [Int], starts: [Int], widths: [Int],
                     pinned: [Int], targets: [Int], budget: Int) throws(E) -> Level {
        try Level(id: sfID(number), parents: parents, source: source, shifts: shifts, filterStarts: starts,
                  filterWidths: widths, pinned: pinned, targets: targets, budget: budget)
    }

    /// The 20 seeded small levels r03-g16-sf-01 … 20 (research S7), in order: 4 unsolvable, 6 with several solutions,
    /// 10 unique; each at most 1,728 settings.
    static func seeded() throws(E) -> [Level] {
        var r: [Level] = []
        r.append(try make(1, parents: [-1, 0], source: 4, shifts: [0, 2], starts: [0, 0], widths: [0, 0],
                          pinned: [], targets: [-1, 0], budget: 9))
        r.append(try make(2, parents: [-1, 0], source: 9, shifts: [0, 2], starts: [0, 0], widths: [0, 0],
                          pinned: [], targets: [-1, 6], budget: 11))
        r.append(try make(3, parents: [-1, 0, 1, 2], source: 11, shifts: [0, 7, 7, 6], starts: [0, 1, 0, 5],
                          widths: [0, 6, 0, 6], pinned: [], targets: [-1, -1, -1, 3], budget: 6))
        r.append(try make(4, parents: [-1, 0, 1, 1, 2, 3], source: 4, shifts: [0, 7, 9, 0, 10, 5],
                          starts: [0, 0, 7, 6, 0, 3], widths: [0, 0, 4, 6, 0, 2], pinned: [1, 2, 5],
                          targets: [-1, 10, 7, -1, 0, 12], budget: 17))
        r.append(try make(5, parents: [-1, 0], source: 10, shifts: [0, 0], starts: [0, 0], widths: [0, 0],
                          pinned: [], targets: [-1, 8], budget: 3))
        r.append(try make(6, parents: [-1, 0], source: 9, shifts: [0, 11], starts: [0, 0], widths: [0, 0],
                          pinned: [], targets: [-1, 0], budget: 5))
        r.append(try make(7, parents: [-1, 0, 1, 1, 1], source: 11, shifts: [0, 9, 3, 10, 7],
                          starts: [0, 2, 7, 0, 0], widths: [0, 2, 3, 0, 0], pinned: [2, 3, 4],
                          targets: [-1, -1, -1, 5, 2], budget: 3))
        r.append(try make(8, parents: [-1, 0, 1], source: 7, shifts: [0, 4, 2], starts: [0, 0, 0], widths: [0, 0, 0],
                          pinned: [2], targets: [-1, 8, 8], budget: 14))
        r.append(try make(9, parents: [-1, 0], source: 7, shifts: [0, 0], starts: [0, 0], widths: [0, 0],
                          pinned: [], targets: [-1, 3], budget: 10))
        r.append(try make(10, parents: [-1, 0], source: 10, shifts: [0, 4], starts: [0, 9], widths: [0, 1],
                          pinned: [], targets: [-1, 11], budget: 3))
        r.append(try make(11, parents: [-1, 0], source: 8, shifts: [0, 9], starts: [0, 8], widths: [0, 6],
                          pinned: [], targets: [-1, 12], budget: 4))
        r.append(try make(12, parents: [-1, 0, 1, 0, 0, 1], source: 1, shifts: [0, 8, 2, 0, 8, 3],
                          starts: [0, 1, 10, 9, 3, 0], widths: [0, 5, 4, 5, 5, 0], pinned: [4, 5],
                          targets: [-1, 11, 6, 2, 2, 12], budget: 12))
        r.append(try make(13, parents: [-1, 0, 1], source: 5, shifts: [0, 0, 8], starts: [0, 0, 0], widths: [0, 0, 0],
                          pinned: [2], targets: [-1, 2, 10], budget: 3))
        r.append(try make(14, parents: [-1, 0, 0], source: 1, shifts: [0, 6, 1], starts: [0, 11, 9],
                          widths: [0, 1, 5], pinned: [], targets: [-1, 0, 12], budget: 10))
        r.append(try make(15, parents: [-1, 0, 0, 2, 2, 3], source: 9, shifts: [0, 9, 7, 7, 1, 5],
                          starts: [0, 0, 0, 0, 0, 6], widths: [0, 0, 0, 0, 0, 1], pinned: [2, 4],
                          targets: [-1, 2, 4, -1, 5, 11], budget: 14))
        r.append(try make(16, parents: [-1, 0], source: 4, shifts: [0, 9], starts: [0, 7], widths: [0, 4],
                          pinned: [], targets: [-1, 0], budget: 1))
        r.append(try make(17, parents: [-1, 0, 0], source: 1, shifts: [0, 11, 0], starts: [0, 8, 0],
                          widths: [0, 4, 0], pinned: [], targets: [-1, 12, -1], budget: 8))
        r.append(try make(18, parents: [-1, 0, 0, 1, 1], source: 1, shifts: [0, 4, 11, 6, 0],
                          starts: [0, 0, 0, 0, 11], widths: [0, 0, 0, 0, 5], pinned: [2],
                          targets: [-1, 5, 0, -1, 9], budget: 5))
        r.append(try make(19, parents: [-1, 0, 0], source: 5, shifts: [0, 6, 11], starts: [0, 7, 1],
                          widths: [0, 2, 1], pinned: [2], targets: [-1, 0, 4], budget: 5))
        r.append(try make(20, parents: [-1, 0, 0, 1, 1, 3], source: 5, shifts: [0, 8, 2, 9, 8, 6],
                          starts: [0, 4, 0, 8, 3, 7], widths: [0, 4, 0, 4, 6, 6], pinned: [1, 2, 3, 5],
                          targets: [-1, 0, -1, 9, 12, -1], budget: 8))
        return r
    }

    /// Every level of the solver tests: R03-G16-01's ten fixtures, cx-flag, cx-still and the 20 seeded levels (32).
    static func small() throws(E) -> [Level] {
        var result: [Level] = try F.fixtures()
        result.append(try cxFlag())
        result.append(try cxStill())
        result.append(contentsOf: try seeded())
        return result
    }

    // MARK: Turns

    /// The turn of gate `control` by `direction` (+1 or −1).
    static func turn(_ control: Int, _ direction: Int) -> DialTurn {
        guard let result = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return result
    }

    /// `count` turns of gate `control` by `direction`.
    static func turns(_ control: Int, _ direction: Int, _ count: Int) -> [DialTurn] {
        var result: [DialTurn] = []
        for _ in 0..<max(0, count) { result.append(turn(control, direction)) }
        return result
    }

    /// The model's text of a turn: "g", the gate and "+1" or "-1" (for example "g2-1").
    static func text(_ move: DialTurn) -> String {
        "g" + String(move.control) + (move.direction > 0 ? "+1" : "-1")
    }

    /// The model's run form of turns: each run of equal turns as its text, with " x<count>" when longer than one
    /// (for example ["g2-1 x2", "g3-1 x3"]).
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
    static func contrastText(_ contrast: VaultContrast?) -> String? {
        guard let contrast = contrast else { return nil }
        return text(contrast.move) + " -> " + contrast.reason.canonicalText
    }

    // MARK: Values, settings and costs

    /// The shifts of the turnable gates of `setting` (``VaultFixtures/plainTurnable(_:)`` order); a missing shift
    /// (never for a board) is left out.
    static func values(_ level: Level, _ setting: VaultSetting) -> [Int] {
        var result: [Int] = []
        for gate in F.plainTurnable(level) where gate < setting.shifts.count { result.append(setting.shifts[gate]) }
        return result
    }

    /// The level's start setting with the turnable gates at `values` (one per turnable gate, in order).
    static func setting(_ level: Level, values: [Int]) -> VaultSetting {
        var result: VaultSetting = VaultSetting(shifts: level.shifts)
        let gates: [Int] = F.plainTurnable(level)
        for slot in 0..<min(gates.count, values.count) { result.shifts[gates[slot]] = values[slot] }
        return result
    }

    /// The forward ring distance ((to − from) mod 12 + 12) mod 12, written here without `RingTurns`.
    static func forward(_ from: Int, _ to: Int) -> Int {
        ((to - from) % ring + ring) % ring
    }

    /// The ring cost min(d, 12 − d) of one gate, d the forward distance.
    static func ringCost(_ from: Int, _ to: Int) -> Int {
        let d: Int = forward(from, to)
        return min(d, ring - d)
    }

    /// The ring cost sum and the changed entries from value vector `from` to `to`.
    static func cost(from: [Int], to: [Int]) -> (turns: Int, changed: Int) {
        var turns: Int = 0
        var changed: Int = 0
        for index in 0..<min(from.count, to.count) {
            turns += ringCost(from[index], to[index])
            if from[index] != to[index] { changed += 1 }
        }
        return (turns, changed)
    }

    // MARK: Enumeration and brute force

    /// One enumeration of every setting of a level: the solving value vectors in odometer order.
    struct Enumerated: Sendable {
        let level: Level
        let solutions: [[Int]]
    }

    /// Every setting of `level` (``VaultFixtures/allSettings(_:)``) judged with ``VaultFixtures/plainJudge(_:_:)``
    /// only. At most 20,736 judgements (quad).
    static func enumerate(_ level: Level) -> Enumerated {
        var solutions: [[Int]] = []
        for candidate in F.allSettings(level) where F.plainJudge(level, candidate) == "solved" {
            solutions.append(values(level, candidate))
        }
        return Enumerated(level: level, solutions: solutions)
    }

    /// The enumerations of every level of ``small()``, keyed by id, computed once per test process.
    static let enumerated: [String: Enumerated] = makeEnumerated()

    /// Builds ``enumerated``.
    static func makeEnumerated() -> [String: Enumerated] {
        var result: [String: Enumerated] = [:]
        do {
            for level in try small() { result[level.id] = enumerate(level) }
        } catch {
            preconditionFailure("a solver fixture does not load: \(error)")
        }
        return result
    }

    /// The solving value vectors of `level` in odometer order: the cached ones when the same level is cached, a fresh
    /// enumeration otherwise.
    static func solutions(_ level: Level) -> [[Int]] {
        if let cached = enumerated[level.id], cached.level == level { return cached.solutions }
        return enumerate(level).solutions
    }

    /// Every setting of `level` judged with the plain judgement only; the best is the least (ring cost from `start`
    /// (default the level's start), changed entries), the first met (odometer order) on a tie.
    static func brute(_ level: Level, start: VaultSetting? = nil) -> VaultBrute {
        let origin: [Int] = values(level, start ?? level.startSetting)
        let found: [[Int]] = solutions(level)
        var best: [Int]? = nil
        var bestCost: Int = 0
        var bestChanged: Int = 0
        for candidate in found {
            let c: (turns: Int, changed: Int) = cost(from: origin, to: candidate)
            let better: Bool = c.turns < bestCost || (c.turns == bestCost && c.changed < bestChanged)
            if best == nil || better {
                best = candidate
                bestCost = c.turns
                bestChanged = c.changed
            }
        }
        return VaultBrute(solutions: found, minCost: best == nil ? nil : bestCost, best: best)
    }

    // MARK: Breadth-first count

    /// The fewest puzzle moves from `from` to a setting the plain judgement solves, by a breadth-first walk over
    /// `ColorVaultsPuzzle.moves(in:)` and `apply` (at most 20,736 settings); nil when none is reachable.
    static func bfsMoves(_ level: Level, from: VaultSetting) -> Int? {
        let puzzle: Puzzle = Puzzle(level: level)
        var depth: [VaultSetting: Int] = [from: 0]
        var queue: [VaultSetting] = [from]
        var head: Int = 0
        while head < queue.count {
            let current: VaultSetting = queue[head]
            head += 1
            let reached: Int = depth[current] ?? 0
            if F.plainJudge(level, current) == "solved" { return reached }
            for move in puzzle.moves(in: current) {
                guard let next = puzzle.apply(move, to: current), depth[next] == nil else { continue }
                depth[next] = reached + 1
                queue.append(next)
            }
        }
        return nil
    }

    // MARK: Expected turns and contrast

    /// The turns of clarification 4 from `start` to `target`: gate by gate in chamber order, +1 repeated d times when
    /// the forward distance d ≤ 12 − d (a tie at 6 turning +1), otherwise −1 repeated 12 − d times.
    static func expectedMoves(_ level: Level, from start: VaultSetting, to target: VaultSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for gate in F.plainTurnable(level) {
            let d: Int = forward(start.shifts[gate], target.shifts[gate])
            if d <= ring - d {
                result.append(contentsOf: turns(gate, 1, d))
            } else {
                result.append(contentsOf: turns(gate, -1, ring - d))
            }
        }
        return result
    }

    /// The text of the first plain turn from `target` (``VaultFixtures/plainTurns(_:_:)`` order) whose setting the
    /// plain judgement does not solve, with that judgement ("g1+1 -> unmatched:3::"); nil when every turn still
    /// solves.
    static func expectedContrastText(_ level: Level, target: VaultSetting) -> String? {
        for pair in F.plainTurns(level, target) {
            let next: VaultSetting = F.plainTurned(target, control: pair.control, direction: pair.direction)
            let judgement: String = F.plainJudge(level, next)
            if judgement != "solved" {
                return "g" + String(pair.control) + (pair.direction > 0 ? "+1" : "-1") + " -> " + judgement
            }
        }
        return nil
    }

    /// The moves applied one by one through `ColorVaultsPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: VaultSetting, _ moves: [DialTurn]) -> VaultSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: VaultSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: VaultSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: VaultSolverResult) -> VaultWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: VaultSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: VaultSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The dead ends of `certificate` per constraint: [0 astray, 1 leak, 2 clash].
    static func deadEnds(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 3 { result[constraint] += 1 }
        }
        return result
    }

    /// The certificate's domain sizes for `level`: 12 once per turnable gate.
    static func sizes(_ level: Level) -> [Int] {
        Array(repeating: ring, count: F.plainTurnable(level).count)
    }

    // MARK: The model's notes

    /// One note of the independent model on a level (default budget): the solver start (nil: the level's start),
    /// result kind, solution count, move count, changed entries, work, certificate entries, dead ends per constraint
    /// [0, 1, 2], target values of the turnable gates (nil for none), the turns in run form, the contrast's text (nil
    /// for none) and `contradictsFlag`.
    struct Note: Sendable {
        let id: String
        let start: VaultSetting?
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
    static func solvedNote(_ id: String, start: VaultSetting? = nil, kind: String = "solved", solutions: Int,
                           moves: Int, changed: Int, work: Int, entries: Int, deadEnds: [Int], target: [Int],
                           steps: [String], contrast: String?, flag: Bool = false) -> Note {
        Note(id: id, start: start, kind: kind, solutions: solutions, moves: moves, changed: changed, work: work,
             entries: entries, deadEnds: deadEnds, target: target, steps: steps, contrast: contrast, flag: flag)
    }

    /// A note without a witness (unsolvable).
    static func unsolvableNote(_ id: String, work: Int, entries: Int, deadEnds: [Int]) -> Note {
        Note(id: id, start: nil, kind: "unsolvable", solutions: 0, moves: 0, changed: 0, work: work, entries: entries,
             deadEnds: deadEnds, target: nil, steps: [], contrast: nil, flag: false)
    }

    /// The model's notes on the ten fixed levels (spec §Model predictions), in ``VaultFixtures/ids`` order.
    static func fixedNotes() -> [Note] {
        var n: [Note] = []
        n.append(solvedNote("r03-g16-fx-small", solutions: 1, moves: 5, changed: 2, work: 37, entries: 34,
                            deadEnds: [33, 0, 0], target: [3, 8, 8], steps: ["g2-1 x2", "g3-1 x3"],
                            contrast: "g2+1 -> unmatched:2::"))
        n.append(unsolvableNote("r03-g16-cx-clash", work: 13, entries: 12, deadEnds: [11, 0, 1]))
        n.append(solvedNote("r03-g16-cx-shade", solutions: 1, moves: 5, changed: 1, work: 13, entries: 12,
                            deadEnds: [11, 0, 0], target: [2], steps: ["g1-1 x5"], contrast: "g1+1 -> unmatched:3::"))
        n.append(solvedNote("r03-g16-cx-nest", solutions: 1, moves: 5, changed: 1, work: 13, entries: 12,
                            deadEnds: [11, 0, 0], target: [1], steps: ["g2-1 x5"],
                            contrast: "g2+1 -> unmatched:2,3::"))
        n.append(solvedNote("r03-g16-duo", solutions: 1, moves: 5, changed: 1, work: 13, entries: 12,
                            deadEnds: [11, 0, 0], target: [2], steps: ["g1-1 x5"], contrast: "g1+1 -> unmatched:1::"))
        n.append(solvedNote("r03-g16-dozen", solutions: 1, moves: 7, changed: 2, work: 25, entries: 23,
                            deadEnds: [22, 0, 0], target: [9, 2], steps: ["g1+1 x2", "g7-1 x5"],
                            contrast: "g1+1 -> unmatched:1::"))
        n.append(solvedNote("r03-g16-quad", solutions: 3, moves: 9, changed: 3, work: 193, entries: 177,
                            deadEnds: [169, 0, 5], target: [2, 4, 5, 11], steps: ["g1+1", "g2+1 x4", "g5+1 x4"],
                            contrast: "g1+1 -> unmatched:2::"))
        n.append(solvedNote("r03-g16-deep", solutions: 1, moves: 9, changed: 2, work: 25, entries: 23,
                            deadEnds: [22, 0, 0], target: [2, 2], steps: ["g1+1 x3", "g3+1 x6"],
                            contrast: "g1+1 -> unmatched:2,3::"))
        n.append(solvedNote("r03-g16-twin", solutions: 9, moves: 3, changed: 2, work: 25, entries: 23,
                            deadEnds: [11, 0, 3], target: [5, 1], steps: ["g2-1 x2", "g3-1"],
                            contrast: "g2+1 -> unmatched:2::"))
        n.append(solvedNote("r03-g16-fan", solutions: 1, moves: 1, changed: 1, work: 25, entries: 23,
                            deadEnds: [22, 0, 0], target: [2, 7], steps: ["g3+1"], contrast: "g1+1 -> unmatched:1::"))
        return n
    }

    /// The model's notes on the model levels: cx-flag, cx-still from its start, then cx-still from
    /// ``cxStillSolvingStart`` (§Counterexamples 2 and 3; extra.py).
    static func modelNotes() -> [Note] {
        var n: [Note] = []
        n.append(solvedNote("r03-g16-cx-flag", solutions: 1, moves: 5, changed: 1, work: 13, entries: 12,
                            deadEnds: [11, 0, 0], target: [2], steps: ["g1-1 x5"], contrast: "g1+1 -> unmatched:3::",
                            flag: true))
        n.append(solvedNote("r03-g16-cx-still", solutions: 6, moves: 2, changed: 1, work: 13, entries: 12,
                            deadEnds: [0, 6, 0], target: [0], steps: ["g1+1 x2"], contrast: "g1-1 -> unmatched::1:"))
        n.append(solvedNote("r03-g16-cx-still", start: cxStillSolvingStart, kind: "trivial", solutions: 6, moves: 0,
                            changed: 0, work: 13, entries: 12, deadEnds: [0, 6, 0], target: [2], steps: [],
                            contrast: nil))
        return n
    }

    /// The model's notes on the 20 seeded levels, in ``sfIDs`` order (research S7; changed entries, dead ends,
    /// targets, turns and contrasts from the model's `search`).
    static func sfNotes() -> [Note] {
        var n: [Note] = []
        let one: String = "g1+1 -> unmatched:1::"
        n.append(solvedNote(sfID(1), solutions: 1, moves: 6, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [8], steps: ["g1+1 x6"], contrast: one))
        n.append(solvedNote(sfID(2), solutions: 1, moves: 5, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [9], steps: ["g1-1 x5"], contrast: one))
        n.append(solvedNote(sfID(3), solutions: 50, moves: 6, changed: 2, work: 1_669, entries: 1_530,
                            deadEnds: [1_469, 0, 11], target: [8, 2, 6], steps: ["g1+1", "g2-1 x5"],
                            contrast: "g1+1 -> unmatched:3::"))
        n.append(unsolvableNote(sfID(4), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(solvedNote(sfID(5), solutions: 1, moves: 2, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [10], steps: ["g1-1 x2"], contrast: one))
        n.append(solvedNote(sfID(6), solutions: 1, moves: 4, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [3], steps: ["g1+1 x4"], contrast: one))
        n.append(solvedNote(sfID(7), solutions: 1, moves: 1, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [8], steps: ["g1-1"], contrast: "g1+1 -> unmatched:3,4::"))
        n.append(unsolvableNote(sfID(8), work: 13, entries: 12, deadEnds: [12, 0, 0]))
        n.append(solvedNote(sfID(9), solutions: 1, moves: 4, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [8], steps: ["g1-1 x4"], contrast: one))
        n.append(solvedNote(sfID(10), solutions: 1, moves: 3, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [1], steps: ["g1-1 x3"], contrast: one))
        n.append(solvedNote(sfID(11), solutions: 6, moves: 3, changed: 1, work: 13, entries: 12, deadEnds: [0, 6, 0],
                            target: [0], steps: ["g1+1 x3"], contrast: "g1-1 -> unmatched::1:"))
        n.append(unsolvableNote(sfID(12), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(solvedNote(sfID(13), solutions: 1, moves: 3, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [9], steps: ["g1-1 x3"], contrast: "g1+1 -> unmatched:1,2::"))
        n.append(solvedNote(sfID(14), solutions: 5, moves: 6, changed: 2, work: 25, entries: 23, deadEnds: [11, 7, 0],
                            target: [11, 0], steps: ["g1+1 x5", "g2-1"], contrast: "g1+1 -> unmatched:1::0-1"))
        n.append(solvedNote(sfID(15), solutions: 9, moves: 9, changed: 2, work: 145, entries: 133,
                            deadEnds: [121, 0, 3], target: [5, 2, 5], steps: ["g1-1 x4", "g3-1 x5"], contrast: one))
        n.append(solvedNote(sfID(16), solutions: 1, moves: 1, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [8], steps: ["g1-1"], contrast: one))
        n.append(solvedNote(sfID(17), solutions: 44, moves: 2, changed: 2, work: 61, entries: 56, deadEnds: [0, 8, 4],
                            target: [10, 1], steps: ["g1-1", "g2+1"], contrast: "g1+1 -> unmatched::1:"))
        n.append(solvedNote(sfID(18), solutions: 10, moves: 4, changed: 1, work: 157, entries: 144,
                            deadEnds: [132, 0, 2], target: [4, 6, 4], steps: ["g4+1 x4"],
                            contrast: "g1+1 -> unmatched:1,4::"))
        n.append(solvedNote(sfID(19), solutions: 1, moves: 1, changed: 1, work: 13, entries: 12, deadEnds: [11, 0, 0],
                            target: [7], steps: ["g1+1"], contrast: one))
        n.append(unsolvableNote(sfID(20), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        return n
    }
}

/// The Color Vaults solver against the brute force, the breadth-first count, the independent model's notes, the
/// counterexamples, the budget, the refusals and the impossibility flag (T-R03G1602-003).
@Suite struct ColorVaultsSolverTests {
    typealias Level = ColorVaultsLevel
    typealias Solver = ColorVaultsSolver
    typealias Field = ColorVaultsField
    typealias Puzzle = ColorVaultsPuzzle
    typealias F = VaultFixtures
    typealias X = VaultSolverFixtures

    // MARK: Helpers

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: VaultSetting?, budget: Int) -> VaultSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// Checks one level against one model note: kind, work, certificate size, dead ends and domain sizes, the brute
    /// force's count, and for a witness its target, turns, changed entries, contrast and flag.
    static func check(_ level: Level, _ note: X.Note) throws {
        #expect(level.id == note.id)
        let start: VaultSetting = note.start ?? level.startSetting
        let result: VaultSolverResult = try Solver.solve(level, start: note.start)
        #expect(X.kind(result) == note.kind, "\(note.id)")
        #expect(X.work(result) == note.work, "\(note.id)")
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == note.entries, "\(note.id)")
        #expect(proof?.domainSizes == X.sizes(level), "\(note.id)")
        #expect(proof.map { X.deadEnds($0) } == note.deadEnds, "\(note.id)")
        #expect(proof?.solutions.count == note.solutions, "\(note.id)")
        #expect(X.brute(level, start: start).solutions.count == note.solutions, "\(note.id)")
        guard let w = X.witness(result) else {
            #expect(note.solutions == 0 && note.target == nil && note.steps.isEmpty, "\(note.id)")
            return
        }
        #expect(w.solutionCount == note.solutions, "\(note.id)")
        #expect(w.isUnique == (note.solutions == 1), "\(note.id)")
        #expect(w.moveCount == note.moves, "\(note.id)")
        #expect(w.moves.count == note.moves, "\(note.id)")
        #expect(w.changedEntries == note.changed, "\(note.id)")
        #expect(X.values(level, w.target) == note.target, "\(note.id)")
        #expect(w.work == note.work, "\(note.id)")
        #expect(X.runs(w.moves) == note.steps, "\(note.id)")
        #expect(X.contrastText(w.contrast) == note.contrast, "\(note.id)")
        #expect(w.contradictsFlag == note.flag, "\(note.id)")
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 32_768)
        #expect(VaultSolverError.budget(0).reasonCode == "r3-g16.solver")
        #expect(VaultSolverError.start("board").reasonCode == "r3-g16.solver")
    }

    @Test func levelsCoverTheTask() throws {
        let levels: [Level] = try X.small()
        #expect(levels.count == 32)
        var ids: [String] = []
        for level in levels { ids.append(level.id) }
        var expected: [String] = F.ids
        expected.append("r03-g16-cx-flag")
        expected.append("r03-g16-cx-still")
        expected.append(contentsOf: X.sfIDs)
        #expect(ids == expected)
        #expect(Set(ids).count == ids.count)
        #expect(X.fixedNotes().count == F.ids.count)
        #expect(X.modelNotes().count == 3)
        #expect(X.sfNotes().count == 20)
        // The brute force reproduces R03-G16-01's pinned solution counts of the ten fixtures.
        let fixtures: [Level] = try F.fixtures()
        for index in 0..<min(fixtures.count, F.solutionCounts.count) {
            #expect(X.brute(fixtures[index]).solutions.count == F.solutionCounts[index], "\(fixtures[index].id)")
            #expect(X.fixedNotes()[index].id == fixtures[index].id)
        }
        #expect(try X.cxFlag().settingCount == 12)
        #expect(try X.cxStill().settingCount == 12)
        // Research S7: 4 unsolvable, 6 with several solutions, 10 unique; every witness fits its budget.
        let small: [Level] = try X.seeded()
        #expect(small.count == 20)
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var over: [String] = []
        for index in 0..<small.count {
            let level: Level = small[index]
            #expect(level.id == X.sfIDs[index])
            #expect(X.sfNotes()[index].id == level.id)
            #expect(level.settingCount <= 1_728, "\(level.id)")
            let brute: VaultBrute = X.brute(level)
            if brute.solutions.isEmpty { unsolvable += 1 }
            if brute.solutions.count == 1 { unique += 1 }
            if brute.solutions.count >= 2 { several += 1 }
            if let cost = brute.minCost, cost > level.budget { over.append(level.id) }
        }
        #expect(unsolvable == 4)
        #expect(unique == 10)
        #expect(several == 6)
        #expect(over.isEmpty)
    }

    // MARK: The board rule (FR-R03G1602-007)

    /// Settings that are not boards of `level`: a shift too few or too many, nothing, every gate at −1 and 12, a
    /// nonzero outer-vault shift and every pinned gate moved by one shift step.
    static func nonBoards(_ level: Level) -> [VaultSetting] {
        let start: VaultSetting = level.startSetting
        var probes: [VaultSetting] = []
        probes.append(VaultSetting(shifts: Array(start.shifts.dropLast())))
        probes.append(VaultSetting(shifts: start.shifts + [0]))
        probes.append(VaultSetting(shifts: []))
        var outer: VaultSetting = start
        outer.shifts[0] = 1
        probes.append(outer)
        for gate in 1..<level.chamberCount {
            for shift in [-1, 12] {
                var bad: VaultSetting = start
                bad.shifts[gate] = shift
                probes.append(bad)
            }
            if level.pinned.contains(gate) {
                var moved: VaultSetting = start
                moved.shifts[gate] = (start.shifts[gate] + 1) % X.ring
                probes.append(moved)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        for level in try X.small() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            var refused: Int = 0
            for setting in F.allSettings(level) where !puzzle.isBoard(setting) { refused += 1 }
            #expect(refused == 0, "\(level.id)")
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.shifts)")
            }
        }
        #expect(Puzzle(level: try X.cxStill()).isBoard(X.cxStillSolvingStart))
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g16-fx-small: shifts 0, 9, 5, 11, 8, 11, 1; gates 1, 5 and 6 pinned.
        let puzzle: Puzzle = Puzzle(level: try F.fxSmall())
        #expect(puzzle.isBoard(VaultSetting(shifts: [0, 9, 5, 11, 8, 11, 1])))     // the start
        #expect(puzzle.isBoard(F.fxSolution))                                       // the solution
        #expect(puzzle.isBoard(VaultSetting(shifts: [0, 9, 0, 0, 0, 11, 1])))      // turnable gates at 0
        #expect(puzzle.isBoard(VaultSetting(shifts: [0, 9, 11, 11, 11, 11, 1])))   // turnable gates at 11
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 10, 5, 11, 8, 11, 1])))   // pinned gate 1 moved
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 9, 5, 11, 8, 0, 1])))     // pinned gate 5 moved
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 9, 5, 11, 8, 11, 2])))    // pinned gate 6 moved
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 9, -1, 11, 8, 11, 1])))   // shift −1
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 9, 5, 12, 8, 11, 1])))    // shift 12
        #expect(!puzzle.isBoard(VaultSetting(shifts: [1, 9, 5, 11, 8, 11, 1])))    // outer vault turned
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 9, 5, 11, 8, 11])))       // six shifts for seven chambers
        #expect(!puzzle.isBoard(VaultSetting(shifts: [0, 9, 5, 11, 8, 11, 1, 0]))) // eight shifts
        #expect(!puzzle.isBoard(VaultSetting(shifts: [])))                          // nothing
    }

    // MARK: Witness against the brute force (FR-R03G1602-001 … 004, SC-R03G1602-001, -002)

    @Test func everyLevelMatchesBruteForceAndBreadthFirstCount() throws {
        for level in try X.small() {
            let start: VaultSetting = level.startSetting
            let brute: VaultBrute = X.brute(level, start: start)
            let result: VaultSolverResult = try Solver.solve(level)
            let fewest: Int? = X.bfsMoves(level, from: start)
            #expect(X.work(result) >= 1 && X.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let best = brute.best, let minCost = brute.minCost else {
                #expect(X.kind(result) == "unsolvable", "\(level.id)")
                #expect(X.certificate(result) != nil, "\(level.id)")
                #expect(fewest == nil, "\(level.id)")
                continue
            }
            #expect(X.kind(result) == (minCost == 0 ? "trivial" : "solved"), "\(level.id)")
            guard let w = X.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            let origin: [Int] = X.values(level, start)
            #expect(X.values(level, w.target) == best, "\(level.id)")
            #expect(w.target == X.setting(level, values: best), "\(level.id)")
            #expect(w.moveCount == minCost, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedEntries == X.cost(from: origin, to: best).changed, "\(level.id)")
            #expect(w.solutionCount == brute.solutions.count, "\(level.id)")
            #expect(w.isUnique == (brute.solutions.count == 1), "\(level.id)")
            #expect(w.work == X.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == X.expectedMoves(level, from: start, to: w.target), "\(level.id)")
            #expect(X.contrastText(w.contrast) == X.expectedContrastText(level, target: w.target), "\(level.id)")
            // The ring cost is the breadth-first distance, and no solving setting is nearer.
            #expect(fewest == w.moveCount, "\(level.id)")
            #expect(Field.firstViolation(level, prefix: best) == nil, "\(level.id)")
            #expect(Field.physicalJudge(level, w.target) == .solved, "\(level.id)")
            if let contrast = w.contrast {
                let next: VaultSetting? = Puzzle(level: level).apply(contrast.move, to: w.target)
                #expect(next.map { Field.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    @Test func fixedLevelsGiveTheModelTable() throws {
        // Spec §Model predictions: verdict, turns, solutions, work, certificate entries and dead ends, target, turns
        // and contrast for the ten R03-G16-01 fixtures (default start and budget).
        let levels: [Level] = try F.fixtures()
        let notes: [X.Note] = X.fixedNotes()
        #expect(levels.count == notes.count)
        for index in 0..<min(levels.count, notes.count) {
            try Self.check(levels[index], notes[index])
        }
        // Every witness but r03-g16-deep's fits its level budget (Edge Cases).
        for level in levels {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            #expect((w.moveCount <= level.budget) == (level.id != "r03-g16-deep"), "\(level.id)")
        }
    }

    @Test func modelAndSeededLevelsGiveTheModelNotes() throws {
        let flag: Level = try X.cxFlag()
        let still: Level = try X.cxStill()
        let models: [X.Note] = X.modelNotes()
        try Self.check(flag, models[0])
        try Self.check(still, models[1])
        try Self.check(still, models[2])
        let seeded: [Level] = try X.seeded()
        let notes: [X.Note] = X.sfNotes()
        #expect(seeded.count == notes.count)
        for index in 0..<min(seeded.count, notes.count) {
            try Self.check(seeded[index], notes[index])
        }
    }

    @Test func certificatesTileTheSpaceAndListTheBruteForceSolutions() throws {
        for level in try X.small() {
            let result: VaultSolverResult = try Solver.solve(level)
            guard let certificate = X.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let gateCount: Int = X.sizes(level).count
            #expect(certificate.domainSizes == X.sizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == X.brute(level).solutions, "\(level.id)")
            // Each dead end covers 12^(gates − prefix length) settings; with the solutions they tile the space. Each
            // dead end's constraint is the plain decided-chamber judgement's first failure of its prefix.
            var covered: Int = 0
            for entry in certificate.entries {
                switch entry {
                case .deadEnd(let prefix, let constraint):
                    var block: Int = 1
                    for _ in prefix.count..<max(gateCount, prefix.count) { block *= X.ring }
                    covered += block
                    #expect(F.plainFirstViolation(level, prefix: prefix) == constraint, "\(level.id) \(prefix)")
                case .solution(let values):
                    covered += 1
                    #expect(F.plainJudge(level, X.setting(level, values: values)) == "solved", "\(level.id)")
                }
            }
            #expect(covered == level.settingCount, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOneGateByGate() throws {
        // FR-R03G1602-004: each turn is accepted from the setting before it, the last setting is the target, and the
        // turns run gate by gate in chamber order, one direction per gate, each gate's count its ring cost.
        for level in try X.small() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let gates: [Int] = F.plainTurnable(level)
            var state: VaultSetting = level.startSetting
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
                #expect(gates.contains(move.control), "\(level.id)")
                #expect(move.control >= lastControl, "\(level.id)")
                if move.control == lastControl { #expect(move.direction == lastDirection, "\(level.id)") }
                lastControl = move.control
                lastDirection = move.direction
            }
            #expect(accepted == w.moves.count, "\(level.id)")
            #expect(state == w.target, "\(level.id)")
            #expect(X.replay(level, from: level.startSetting, w.moves) == w.target, "\(level.id)")
            for gate in gates {
                var count: Int = 0
                for move in w.moves where move.control == gate { count += 1 }
                let expected: Int = X.ringCost(level.startSetting.shifts[gate], w.target.shifts[gate])
                #expect(count == expected, "\(level.id) gate \(gate)")
            }
        }
        // The tie at 6 turns +1: r03-g16-sf-01 from shift 2 to 8 and r03-g16-deep's gate 3 from 8 to 2.
        #expect(X.forward(2, 8) == 6)
        #expect(X.forward(8, 2) == 6)
        let sf01: VaultWitness? = X.witness(try Solver.solve(try X.seeded()[0]))
        #expect(sf01?.moves == X.turns(1, 1, 6))
        let deep: VaultWitness? = X.witness(try Solver.solve(try F.deep()))
        let deepMoves: [DialTurn] = X.turns(1, 1, 3) + X.turns(3, 1, 6)
        #expect(deep?.moves == deepMoves)
        // r03-g16-duo from shift 8 reaches its only solution (shift 2) by g1 +1 ×6; from its start 7 by g1 −1 ×5
        // (the wrap-around of Edge Cases: never +1 seven times).
        let duo: Level = try F.duo()
        let tieStart: VaultSetting = VaultSetting(shifts: [0, 8])
        let tie: VaultWitness? = X.witness(try Solver.solve(duo, start: tieStart))
        #expect(tie?.moves == X.turns(1, 1, 6))
        #expect(tie?.target == VaultSetting(shifts: [0, 2]))
        #expect(X.replay(duo, from: tieStart, tie?.moves ?? []) == VaultSetting(shifts: [0, 2]))
        let fromStart: VaultWitness? = X.witness(try Solver.solve(duo))
        #expect(fromStart?.moves == X.turns(1, -1, 5))
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from every board of each level of at most 144 settings: a solving board is trivial with 0 turns;
        // otherwise the witness is the brute force's from that board. The search does not depend on the start
        // (research S2), so neither do the solution count, the work and the certificate.
        var levels: [Level] = []
        for level in try X.small() where level.settingCount <= 144 { levels.append(level) }
        #expect(levels.count == 26)
        for level in levels {
            let base: VaultSolverResult = try Solver.solve(level)
            for start in F.allSettings(level) {
                let brute: VaultBrute = X.brute(level, start: start)
                let result: VaultSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.shifts)"
                #expect(X.work(result) == X.work(base), "\(label)")
                #expect(X.certificate(result) == X.certificate(base), "\(label)")
                guard let best = brute.best, let minCost = brute.minCost else {
                    #expect(X.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(X.kind(result) == (minCost == 0 ? "trivial" : "solved"), "\(label)")
                let w: VaultWitness? = X.witness(result)
                let target: VaultSetting = X.setting(level, values: best)
                #expect(w?.target == target, "\(label)")
                #expect(w?.moveCount == minCost, "\(label)")
                #expect(w?.changedEntries == X.cost(from: X.values(level, start), to: best).changed, "\(label)")
                #expect(w?.solutionCount == brute.solutions.count, "\(label)")
                #expect(w?.moves == X.expectedMoves(level, from: start, to: target), "\(label)")
                #expect(X.replay(level, from: start, w?.moves ?? []) == target, "\(label)")
                #expect(X.contrastText(w?.contrast) == X.expectedContrastText(level, target: target), "\(label)")
                #expect(X.bfsMoves(level, from: start) == minCost, "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try X.small() {
            let first: VaultSolverResult = try Solver.solve(level)
            let second: VaultSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes (acceptance scenarios, counterexamples 1 … 3; SC-R03G1602-008)

    @Test func acceptanceScenarioFxSmall() throws {
        // r03-g16-fx-small: g2 −1 ×2, g3 −1 ×3 (R03-G16-01's fxWitness) to gates 2, 3, 4 = 3, 8, 8; unique; work 37;
        // 34 certificate entries (33 astray dead ends and the solution).
        let level: Level = try F.fxSmall()
        #expect(Field.variables(level) == [2, 3, 4])
        let expectedMoves: [DialTurn] = X.turns(2, -1, 2) + X.turns(3, -1, 3)
        #expect(expectedMoves == F.fxWitness)
        let result: VaultSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: VaultWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves == F.fxWitness)
        #expect(w?.moveCount == 5)
        #expect(w?.changedEntries == 2)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 37)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.domainSizes == [12, 12, 12])
        #expect(w?.certificate?.solutions == [[3, 8, 8]])
        #expect(w?.certificate?.entries.count == 34)
        let reason: VaultJudgement = .unmatched(astray: [2], leaks: [], clashes: [])
        #expect(w?.contrast == VaultContrast(move: X.turn(2, 1), reason: reason))
        #expect(w?.contrast?.reason.canonicalText == "unmatched:2::")
        #expect(X.replay(level, from: level.startSetting, F.fxWitness) == F.fxSolution)
        #expect(X.bfsMoves(level, from: level.startSetting) == 5)
    }

    @Test func acceptanceScenarioTwin() throws {
        // r03-g16-twin: g2 −1 ×2, g3 −1 to gates 2, 3 = 5, 1; 9 solutions, not unique; the tie with 5, 3 (also 3
        // turns and 2 changed entries) goes to the first in odometer order.
        let level: Level = try F.twin()
        let result: VaultSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: VaultWitness? = X.witness(result)
        let twinMoves: [DialTurn] = X.turns(2, -1, 2) + X.turns(3, -1, 1)
        #expect(w?.moves == twinMoves)
        #expect(w?.target == VaultSetting(shifts: [0, 3, 5, 1, 2]))
        #expect(w?.solutionCount == 9)
        #expect(w?.isUnique == false)
        #expect(w?.changedEntries == 2)
        let origin: [Int] = X.values(level, level.startSetting)
        #expect(origin == [7, 2])
        let rival: (turns: Int, changed: Int) = X.cost(from: origin, to: [5, 3])
        #expect(rival.turns == 3 && rival.changed == 2)
        #expect(F.plainJudge(level, X.setting(level, values: [5, 3])) == "solved")
        #expect(X.brute(level).best == [5, 1])
    }

    @Test func pruningJudgesDecidedChambersOnly() throws {
        // Counterexample 1 (r03-g16-cx-nest): chambers 2 and 3 are dark at the start, both behind turnable gate 2. A
        // root judged at the start shift would end the search; the decided-chamber rule judges nothing at the root.
        let level: Level = try F.cxNest()
        #expect(F.plainJudge(level, level.startSetting) == "unmatched:2,3::")
        #expect(Field.firstViolation(level, prefix: []) == nil)
        #expect(F.plainFirstViolation(level, prefix: []) == nil)
        let result: VaultSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: VaultWitness? = X.witness(result)
        #expect(w?.moves == X.turns(2, -1, 5))
        #expect(w?.target == F.cxNestSolution)
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 13)
        #expect(w?.certificate?.entries.count == 12)
        #expect(X.contrastText(w?.contrast) == "g2+1 -> unmatched:2,3::")
    }

    @Test func dishonestFlagIsContradicted() throws {
        // Counterexample 2 (r03-g16-cx-flag): cx-shade's data flagged impossible. Every commit judgement says
        // impossible, but the physical search solves it by g1 −1 ×5 (shift 2) and says the witness contradicts the
        // flag; the honest twin cx-clash is unsolvable.
        let level: Level = try X.cxFlag()
        #expect(level.certifiedImpossible)
        let puzzle: Puzzle = Puzzle(level: level)
        for setting in F.allSettings(level) {
            #expect(Field.judge(level, setting) == .impossible)
            #expect(!puzzle.isSolved(setting))
        }
        let result: VaultSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: VaultWitness? = X.witness(result)
        #expect(w?.moves == X.turns(1, -1, 5))
        #expect(w?.target == F.cxShadeSolution)
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 13)
        #expect(w?.contradictsFlag == true)
        let shade: VaultWitness? = X.witness(try Solver.solve(try F.cxShade()))
        #expect(shade?.moves == w?.moves)
        #expect(shade?.target == w?.target)
        #expect(shade?.contradictsFlag == false)
        let clash: VaultSolverResult = try Solver.solve(try F.cxClash())
        #expect(X.kind(clash) == "unsolvable")
    }

    @Test func contrastSkipsATurnThatStillSolves() throws {
        // Counterexample 3 (r03-g16-cx-still): g1 +1 ×2 to shift 0 (6 solutions: shifts 0 … 5); at the target g1 +1
        // still solves (hue 1, absorbed), so the contrast is g1 −1 with unmatched::1: (hue 11 leaks).
        let level: Level = try X.cxStill()
        #expect(F.plainJudge(level, level.startSetting) == "unmatched::1:")
        #expect(X.brute(level).solutions == [[0], [1], [2], [3], [4], [5]])
        let result: VaultSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: VaultWitness? = X.witness(result)
        #expect(w?.moves == X.turns(1, 1, 2))
        #expect(w?.target == VaultSetting(shifts: [0, 0]))
        #expect(w?.solutionCount == 6)
        #expect(w?.work == 13)
        let target: VaultSetting = VaultSetting(shifts: [0, 0])
        #expect(Puzzle(level: level).moves(in: target).first == X.turn(1, 1))
        #expect(F.plainJudge(level, VaultSetting(shifts: [0, 1])) == "solved")
        let reason: VaultJudgement = .unmatched(astray: [], leaks: [1], clashes: [])
        #expect(w?.contrast == VaultContrast(move: X.turn(1, -1), reason: reason))
        #expect(w?.contrast?.reason.canonicalText == "unmatched::1:")
    }

    @Test func impossibilityIsProven() throws {
        // r03-g16-cx-clash: none of 12 settings solves; 11 astray dead ends and 1 clash (gate 3 at shift 0, the echo
        // of the outer vault); work 13; a 12-entry certificate with no solution.
        let level: Level = try F.cxClash()
        let result: VaultSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "unsolvable")
        #expect(X.work(result) == 13)
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == 12)
        #expect(proof?.domainSizes == [12])
        #expect(proof?.solutions.isEmpty == true)
        #expect(proof.map { X.deadEnds($0) } == [11, 0, 1])
        #expect(proof?.entries.first == RefutationEntry.deadEnd(prefix: [0], constraint: 2))
        #expect(F.plainJudge(level, F.cxClashEcho) == "unmatched:::0-3")
        #expect(X.brute(level).solutions.isEmpty)
        #expect(X.bfsMoves(level, from: level.startSetting) == nil)
    }

    @Test func deepWitnessExceedsItsLevelBudget() throws {
        // r03-g16-deep (budget 8) needs 9 turns: g1 +1 ×3, g3 +1 ×6, 1 solution. The solver reports the true minimum;
        // the puzzle check of the moves passes.
        let level: Level = try F.deep()
        #expect(level.budget == 8)
        let w: VaultWitness? = X.witness(try Solver.solve(level))
        #expect(w?.moveCount == 9)
        #expect(w?.solutionCount == 1)
        #expect(w?.target == VaultSetting(shifts: [0, 2, 11, 2]))
        #expect(X.replay(level, from: level.startSetting, w?.moves ?? []) == w?.target)
        #expect(w.map { Field.physicalJudge(level, $0.target) } == .solved)
        #expect(X.bfsMoves(level, from: level.startSetting) == 9)
        #expect((w?.moveCount ?? 0) > level.budget)
    }

    @Test func rootDeadEndEndsAfterOneNode() throws {
        // r03-g16-sf-04, -12 and -20: a chamber behind pinned gates only is astray at the root, so the search ends
        // after one node with a one-entry certificate, even at budget 1.
        let seeded: [Level] = try X.seeded()
        for index in [3, 11, 19] {
            let level: Level = seeded[index]
            let proof: ProductRefutation = ProductRefutation(
                domainSizes: X.sizes(level), entries: [RefutationEntry.deadEnd(prefix: [], constraint: 0)])
            let expected: VaultSolverResult = .unsolvable(work: 1, certificate: proof)
            #expect(try Solver.solve(level, budget: 1) == expected, "\(level.id)")
            #expect(try Solver.solve(level) == expected, "\(level.id)")
            #expect(F.plainFirstViolation(level, prefix: []) == 0, "\(level.id)")
        }
    }

    // MARK: Budget (FR-R03G1602-005, SC-R03G1602-003)

    @Test func budgetBelowTheNeedIsUndecided() throws {
        // r03-g16-fx-small needs 37 nodes: budgets 1, 2 and 36 give undecided with the budget's work; 37 and the
        // default give the same result. r03-g16-quad needs 193 nodes.
        let level: Level = try F.fxSmall()
        let full: VaultSolverResult = try Solver.solve(level)
        for budget in [1, 2, 36] {
            #expect(try Solver.solve(level, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(level, budget: 37) == full)
        #expect(X.kind(full) == "solved")
        #expect(X.work(full) == 37)
        let quad: Level = try F.quad()
        let quadFull: VaultSolverResult = try Solver.solve(quad)
        let quadAt193: VaultSolverResult = try Solver.solve(quad, budget: 193)
        #expect(try Solver.solve(quad, budget: 192) == .undecided(work: 192))
        #expect(quadAt193 == quadFull)
        #expect(X.work(quadFull) == 193)
    }

    @Test func solvingStartIsTrivial() throws {
        // r03-g16-cx-still from its solving start shift 2: trivial, 0 turns, no contrast (shifts 1 and 3 solve too);
        // the count, work and certificate are those of the whole space.
        let level: Level = try X.cxStill()
        let result: VaultSolverResult = try Solver.solve(level, start: X.cxStillSolvingStart)
        #expect(X.kind(result) == "trivial")
        let w: VaultWitness? = X.witness(result)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedEntries == 0)
        #expect(w?.target == X.cxStillSolvingStart)
        #expect(w?.contrast == nil)
        #expect(w?.solutionCount == 6)
        #expect(w?.work == 13)
        let base: VaultSolverResult = try Solver.solve(level)
        #expect(X.certificate(result) == X.certificate(base))
        #expect(F.plainJudge(level, VaultSetting(shifts: [0, 1])) == "solved")
        #expect(F.plainJudge(level, VaultSetting(shifts: [0, 3])) == "solved")
    }

    // MARK: Refusals (FR-R03G1602-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try F.fxSmall()
        let short: VaultSetting = VaultSetting(shifts: [0, 9, 5, 11, 8, 11])
        let moved: VaultSetting = VaultSetting(shifts: [0, 10, 5, 11, 8, 11, 1])
        let outer: VaultSetting = VaultSetting(shifts: [1, 9, 5, 11, 8, 11, 1])
        let wide: VaultSetting = VaultSetting(shifts: [0, 9, 12, 11, 8, 11, 1])
        var refusals: [VaultSolverError] = []
        #expect(Self.refusal(level, start: nil, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: nil, budget: -1) == .budget(-1))
        #expect(Self.refusal(level, start: nil, budget: 100_000_001) == .budget(100_000_001))
        #expect(Self.refusal(level, start: short, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: moved, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: outer, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: wide, budget: Solver.defaultBudget) == .start("board"))
        // The budget is checked first when both are wrong.
        #expect(Self.refusal(level, start: moved, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: short, budget: 100_000_001) == .budget(100_000_001))
        for budget in [0, -1, 100_000_001] {
            if let error = Self.refusal(level, start: nil, budget: budget) { refusals.append(error) }
        }
        for start in [short, moved, outer, wide] {
            if let error = Self.refusal(level, start: start, budget: Solver.defaultBudget) { refusals.append(error) }
        }
        #expect(refusals.count == 7)
        for error in refusals { #expect(error.reasonCode == "r3-g16.solver") }
        // The ends of the range are accepted.
        #expect(Self.refusal(level, start: nil, budget: 1) == nil)
        #expect(Self.refusal(level, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(level, start: F.fxSolution, budget: 1) == nil)
    }

    // MARK: The impossibility flag

    @Test func flagContradictionOnlyOnFlaggedLevels() throws {
        // contradictsFlag is false for every witness of a level not flagged certifiedImpossible and true for the
        // witness of the flagged, solvable cx-flag; the flagged cx-clash has no witness.
        var flagged: [String] = []
        for level in try X.small() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            if !level.certifiedImpossible { #expect(!w.contradictsFlag, "\(level.id)") }
            if w.contradictsFlag { flagged.append(level.id) }
        }
        #expect(flagged == ["r03-g16-cx-flag"])
    }
}
