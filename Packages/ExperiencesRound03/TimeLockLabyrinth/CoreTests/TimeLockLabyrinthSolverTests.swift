// TimeLockLabyrinthSolverTests — feature R03-G20-02 T-R03G2002-009 and T-R03G2002-010 (agent C) (FR-R03G2002-001 …
// 008, 011; SC-R03G2002-001, 002, 003, 005 (solver side), 008, 009; spec clarifications of 2026-12-25, §Model
// predictions, §Counterexamples 1 … 3 and Edge Cases; plan §Reasons that cannot fire, rows 1 … 5, 7, 10; research S4 …
// S7, S10; contracts/solver.md). The solver against the independent model's table and against in-test oracles written
// without the solver: a plain enumeration (`LabyrinthSolverFixtures.plainCount`) of every pattern set of
// `LabyrinthFixtures.plainAllPatterns` whose plain physical judgement reads "escaped:<tick>", and the plain
// breadth-first depth of the nearest escaping board (`LabyrinthFixtures.plainDepths`). The nine R03-G20-01 fixed levels
// but r03-g20-wide, the two data-only levels of this feature (r03-g20-cx-flag, r03-g20-fx-b2) and the 20 seeded levels
// r03-g20-sf-01 … 20 give the model's result kind, witness toggles, solution count, work, timeline runs, certificate
// entries and contrast; the dead ends per constraint and the target's physical judgement are asserted on the eleven
// fixed and data-only rows only. Also: the board rule (T-R03G2002-008, `TimeLockLabyrinthPuzzle.isBoard`), the witness
// toggles played one by one through `TimeLockLabyrinthPuzzle.apply`, the acceptance scenarios, the three
// counterexamples with two wrong judges built here from the public run, an escaping start (trivial), the budget
// boundaries, the refusals with "r3-g20.solver" (the budget checked first), the whole-gate judgement memo (run counts,
// equality with the plain closure, at most F kept judgements) and the reasons that cannot fire.
//
// Expected values: spec §Model predictions, §Counterexamples and the seeded table, from the independent Python model
// (lead scripts g2002, `python3 run_all.py`, prediction digest 4a3e66fd81eb…). The table gives no timeline runs for the
// four unsolvable seeded levels; agent C read them from the same model on 2026-12-25 (`solver.solve(...)['runs']`:
// sf-02 1, sf-03 17, sf-06 17, sf-11 17), and r03-g20-fx-b2's fingerprint (1576d67c…) from its cx.py run. A value
// that differs is traced to its cause in the model or the code (research §Tuning), never re-pinned to Swift output.
// Traced difference (agent C, 2026-12-25): the model's cx-flag fingerprint c73ff271… is the hash of cx-flag's data
// with `certifiedImpossible` false: the g2001 `pins.level_json` writes the flag as `id in CERT` (cx-swap and cx-hold
// only) and ignores the `imp=True` that cxlevels.py sets. The same model encoding with the flag true hashes to
// e39f33b3…, cx-flag's fingerprint (the spec states it since the T-032 reconcile); both are asserted below (c73ff271…
// on an unflagged copy), so the cause stays visible.
//
// Fixture API (contracts/solver.md §Tests, binding for agent D's replay and probe tests): the file-scope
// ``LabyrinthModelRow`` and ``LabyrinthSolverFixtures`` `cxFlag()`, `fxB2()`, `sf(_:)`, `smallLevels()` (each
// `throws(TimeLockLabyrinthError)`), `plainCount(_:)` and `rows()`. Explicit types, plain loops, fixed values; every
// throwing call inside `do { … } catch { Issue.record(…) }`; no random source, no clock, no floating point.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

/// One row of the independent model's table (spec §Model predictions), solved from the level's start with the default
/// budget.
struct LabyrinthModelRow: Sendable {
    /// The level id.
    let id: String
    /// The result kind: "solved", "trivial" or "unsolvable".
    let kind: String
    /// The witness toggles, "g<k> s<slot>", in entry order; empty without a witness.
    let toggles: [String]
    /// The number of escaping pattern sets.
    let solutions: Int
    /// The visited search nodes.
    let work: Int
    /// The timeline runs of the whole-gate memo (``TimeLockLabyrinthSolver/searched(_:start:budget:)``).
    let runs: Int
    /// The certificate entries.
    let entries: Int
    /// The dead ends of constraint 0 and of constraint 1; nil except on the fixed and data-only levels.
    let deadEnds: [Int]?
    /// The canonical text of the target's physical judgement; nil except on the fixed and data-only levels with a
    /// witness.
    let target: String?
    /// The contrast as "g<k> s<slot> <judgement>"; nil for none.
    let contrast: String?
}

/// The shared solver-test fixtures: the data-only and seeded levels, the plain count and the independent model's
/// table. Internal so that the replay and probe tests reuse them.
enum LabyrinthSolverFixtures {
    typealias Level = TimeLockLabyrinthLevel
    typealias E = TimeLockLabyrinthError
    typealias F = LabyrinthFixtures

    // MARK: Data-only levels (spec §Counterexamples 2; Edge Cases)

    /// r03-g20-cx-flag (counterexample 2): r03-g20-cx-after's data with `certifiedImpossible` true (fingerprint
    /// e39f33b3…; the model's c73ff271… is the same data with the flag false, file header). The play's commit after
    /// the witness says `impossible`, but the physical search solves it in one toggle (g0 s2) with `contradictsFlag`
    /// true.
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g20-cx-flag", columns: 6, rows: 5, route: [12, 13, 14, 15, 16, 17], gateIndices: [1],
                  gatePatterns: [[0, 0, 0]], loop: 3, sentinelPivots: [17], sentinelAxes: [1],
                  sentinelAmplitudes: [2], sentinelOffsets: [2], sentinelDirections: [-1], hold: 2, horizon: 10,
                  budget: 4, certifiedImpossible: true)
    }

    /// r03-g20-fx-b2 (a witness longer than the budget): r03-g20-fx-small's data with budget 2 (model fingerprint
    /// 1576d67c…). The solver still reports the true minimum of 3 toggles.
    static func fxB2() throws(E) -> Level {
        try Level(id: "r03-g20-fx-b2", columns: 6, rows: 6, route: [6, 7, 8, 9, 10, 16, 22, 28, 29],
                  gateIndices: [1, 3, 4], gatePatterns: [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], loop: 4,
                  sentinelPivots: [15, 23], sentinelAxes: [1, 1], sentinelAmplitudes: [2, 1],
                  sentinelOffsets: [-1, -1], sentinelDirections: [1, 1], hold: 2, horizon: 17, budget: 2)
    }

    // MARK: Seeded small levels (spec §Model predictions, seed 2002)

    /// "r03-g20-sf-" and the two-digit `number`.
    static func sfID(_ number: Int) -> String {
        "r03-g20-sf-" + (number < 10 ? "0" : "") + String(number)
    }

    /// Seeded level `number` through the level initializer: `sentinels` as rows (pivot cell, axis, A, offset,
    /// direction); every free gate starts all closed, the locked gate (if any) holds `lockedPattern`.
    static func make(_ number: Int, columns: Int, rows: Int, route: [Int], gates: [Int], loop: Int,
                     locked: Int? = nil, lockedPattern: [Int] = [], sentinels: [[Int]], hold: Int, horizon: Int,
                     budget: Int) throws(E) -> Level {
        var patterns: [[Int]] = []
        for gate in 0..<gates.count {
            patterns.append(gate == locked ? lockedPattern : Array(repeating: 0, count: loop))
        }
        var pivots: [Int] = []
        var axes: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        for row in sentinels {
            pivots.append(row[0])
            axes.append(row[1])
            amplitudes.append(row[2])
            offsets.append(row[3])
            directions.append(row[4])
        }
        var lockedList: [Int] = []
        if let locked { lockedList.append(locked) }
        return try Level(id: sfID(number), columns: columns, rows: rows, route: route, gateIndices: gates,
                         gatePatterns: patterns, loop: loop, locked: lockedList, sentinelPivots: pivots,
                         sentinelAxes: axes, sentinelAmplitudes: amplitudes, sentinelOffsets: offsets,
                         sentinelDirections: directions, hold: hold, horizon: horizon, budget: budget)
    }

    /// Seeded level r03-g20-sf-`n` (n in 1 … 20; any other n is a test bug), the literals of spec §Model predictions.
    static func sf(_ n: Int) throws(E) -> Level {
        switch n {
        case 1:
            return try make(1, columns: 6, rows: 5, route: [3, 9, 10, 11, 17, 16, 22, 23, 29, 28], gates: [1, 5, 6],
                            loop: 4, locked: 0, lockedPattern: [0, 1, 1, 1],
                            sentinels: [[1, 0, 1, 1, -1], [27, 0, 2, 1, -1]], hold: 3, horizon: 19, budget: 3)
        case 2:
            return try make(2, columns: 5, rows: 2, route: [1, 0, 5, 6, 7, 2, 3, 4, 9, 8], gates: [4], loop: 2,
                            sentinels: [[7, 0, 2, 1, -1]], hold: 1, horizon: 16, budget: 6)
        case 3:
            return try make(3, columns: 4, rows: 4, route: [3, 7, 6, 5, 4, 8, 9], gates: [1, 3], loop: 4, locked: 1,
                            lockedPattern: [0, 1, 0, 1], sentinels: [[10, 0, 1, 1, -1], [5, 0, 1, -1, 1]], hold: 0,
                            horizon: 14, budget: 4)
        case 4:
            return try make(4, columns: 4, rows: 4, route: [0, 1, 5, 4], gates: [2], loop: 4,
                            sentinels: [[5, 0, 1, 1, -1]], hold: 0, horizon: 10, budget: 2)
        case 5:
            return try make(5, columns: 5, rows: 3, route: [12, 13, 8, 7], gates: [1, 2], loop: 2,
                            sentinels: [[5, 1, 1, 1, -1], [2, 0, 1, -1, 1]], hold: 3, horizon: 12, budget: 2)
        case 6:
            return try make(6, columns: 5, rows: 5, route: [17, 22, 21, 16, 11, 10], gates: [2, 3], loop: 4,
                            locked: 1, lockedPattern: [1, 1, 1, 1], sentinels: [[10, 1, 2, 1, -1]], hold: 3,
                            horizon: 12, budget: 4)
        case 7:
            return try make(7, columns: 4, rows: 5, route: [1, 2, 3, 7], gates: [1, 2, 3], loop: 4,
                            sentinels: [[8, 1, 1, -1, 1]], hold: 1, horizon: 5, budget: 5)
        case 8:
            return try make(8, columns: 5, rows: 2, route: [2, 1, 0, 5], gates: [1, 2, 3], loop: 3,
                            sentinels: [[7, 0, 2, -1, 1], [2, 0, 1, 1, -1]], hold: 3, horizon: 8, budget: 5)
        case 9:
            return try make(9, columns: 4, rows: 3, route: [11, 7, 6, 10, 9, 8], gates: [3, 4, 5], loop: 2,
                            locked: 0, lockedPattern: [0, 1], sentinels: [[5, 1, 1, 1, -1]], hold: 1, horizon: 8,
                            budget: 4)
        case 10:
            return try make(10, columns: 6, rows: 5, route: [14, 8, 2, 1, 0, 6], gates: [2], loop: 4,
                            sentinels: [[9, 0, 2, 1, -1]], hold: 3, horizon: 17, budget: 3)
        case 11:
            return try make(11, columns: 6, rows: 3, route: [9, 15, 16, 10, 11, 17], gates: [1], loop: 4,
                            sentinels: [[15, 0, 2, 2, -1], [8, 0, 1, -1, 1]], hold: 3, horizon: 14, budget: 2)
        case 12:
            return try make(12, columns: 5, rows: 4, route: [17, 18, 19, 14, 13, 12, 7, 8], gates: [6], loop: 3,
                            sentinels: [[10, 1, 1, -1, 1]], hold: 3, horizon: 20, budget: 2)
        case 13:
            return try make(13, columns: 6, rows: 4, route: [22, 23, 17, 11], gates: [1, 2], loop: 3,
                            sentinels: [[21, 0, 1, 0, -1]], hold: 3, horizon: 15, budget: 2)
        case 14:
            return try make(14, columns: 5, rows: 4, route: [11, 6, 5, 10, 15], gates: [1, 2, 3], loop: 2,
                            sentinels: [[7, 0, 2, -1, 1]], hold: 0, horizon: 11, budget: 3)
        case 15:
            return try make(15, columns: 3, rows: 2, route: [1, 0, 3, 4, 5, 2], gates: [2, 4], loop: 4,
                            sentinels: [[1, 0, 1, 1, -1]], hold: 1, horizon: 15, budget: 4)
        case 16:
            return try make(16, columns: 5, rows: 5, route: [5, 0, 1, 6], gates: [2], loop: 3,
                            sentinels: [[12, 0, 1, -1, 1]], hold: 2, horizon: 11, budget: 3)
        case 17:
            return try make(17, columns: 6, rows: 5, route: [20, 26, 25, 24, 18], gates: [2], loop: 2,
                            sentinels: [[16, 1, 2, 0, -1], [12, 1, 1, 1, -1]], hold: 1, horizon: 9, budget: 2)
        case 18:
            return try make(18, columns: 5, rows: 3, route: [14, 9, 4, 3, 2, 7, 6, 5, 10, 11], gates: [2], loop: 2,
                            sentinels: [[7, 0, 2, 1, -1]], hold: 2, horizon: 20, budget: 3)
        case 19:
            return try make(19, columns: 5, rows: 3, route: [4, 3, 2, 7, 6, 5], gates: [3], loop: 4,
                            sentinels: [[7, 0, 1, -1, 1]], hold: 3, horizon: 14, budget: 1)
        case 20:
            return try make(20, columns: 3, rows: 3, route: [0, 1, 2], gates: [1, 2], loop: 2, locked: 1,
                            lockedPattern: [1, 1], sentinels: [[4, 1, 1, 0, -1]], hold: 3, horizon: 8, budget: 2)
        default:
            preconditionFailure("no seeded level \(n)")
        }
    }

    /// The 31 levels of the model table, in its order: the nine fixed levels but r03-g20-wide, cx-flag, fx-b2 and
    /// sf-01 … 20.
    static func smallLevels() throws(E) -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where level.id != "r03-g20-wide" { result.append(level) }
        result.append(try cxFlag())
        result.append(try fxB2())
        for number in 1...20 { result.append(try sf(number)) }
        return result
    }

    // MARK: Plain oracle

    /// The number of pattern sets of ``LabyrinthFixtures/plainAllPatterns(_:)`` (every slot vector of the free gates)
    /// whose plain physical judgement (``LabyrinthFixtures/plainJudge(_:_:swaps:hold:wholeHorizon:firstPassOnly:)``,
    /// the certified flag ignored) reads "escaped:<tick>". Meant for levels of at most 4,096 pattern sets.
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for patterns in F.plainAllPatterns(level) where F.plainJudge(level, patterns).hasPrefix("escaped:") {
            count += 1
        }
        return count
    }

    // MARK: The model's table

    /// The 31 rows of the model table, in ``smallLevels()`` order (spec §Model predictions and §Counterexamples), one
    /// line each: id; kind; toggles ("," between, "-" for none); solutions; work; timeline runs; certificate entries;
    /// dead ends of constraints 0 and 1 ("-" for nil); target judgement ("-" for nil); contrast ("-" for nil).
    static let table: [String] = [
        "r03-g20-fx-small;solved;g0 s3,g1 s0,g2 s2;4;6151;3281;3076;19,3053;escaped:15;g0 s0 caught:6:0",
        "r03-g20-cx-swap;unsolvable;-;0;1;1;1;0,1;-;-",
        "r03-g20-cx-hold;unsolvable;-;0;7;5;4;1,3;-;-",
        "r03-g20-cx-after;solved;g0 s2;1;15;9;8;1,6;escaped:7;g0 s0 caught:6:0",
        "r03-g20-solo;solved;g0 s2;3;15;9;8;1,4;escaped:5;g0 s1 caught:3:0",
        "r03-g20-pair;solved;g0 s1,g1 s0;5;25;17;13;4,4;escaped:9;g0 s1 stranded",
        "r03-g20-locked;solved;g0 s2,g2 s1;4;43;25;22;3,15;escaped:9;g0 s1 caught:3:0",
        "r03-g20-trio;solved;g0 s2,g1 s2;16;91;49;46;1,29;escaped:10;g0 s0 caught:2:0",
        "r03-g20-tight;solved;g0 s0;2;7;5;4;1,1;escaped:3;g0 s0 stranded",
        "r03-g20-cx-flag;solved;g0 s2;1;15;9;8;1,6;escaped:7;g0 s0 caught:6:0",
        "r03-g20-fx-b2;solved;g0 s3,g1 s0,g2 s2;4;6151;3281;3076;19,3053;escaped:15;g0 s0 caught:6:0",
        "r03-g20-sf-01;solved;g1 s1,g2 s2;64;481;257;241;-;-;g1 s1 stranded",
        "r03-g20-sf-02;unsolvable;-;0;1;1;1;-;-;-",
        "r03-g20-sf-03;unsolvable;-;0;31;17;16;-;-;-",
        "r03-g20-sf-04;solved;g0 s3;2;31;17;16;-;-;g0 s1 caught:3:0",
        "r03-g20-sf-05;solved;g0 s1,g1 s1;9;25;17;13;-;-;g0 s1 stranded",
        "r03-g20-sf-06;unsolvable;-;0;31;17;16;-;-;-",
        "r03-g20-sf-07;solved;g0 s1,g1 s2,g2 s3;1280;4231;2257;2116;-;-;g0 s1 stranded",
        "r03-g20-sf-08;solved;g0 s0,g1 s1,g2 s2;64;295;169;148;-;-;g0 s0 caught:1:1",
        "r03-g20-sf-09;solved;g1 s1,g2 s0;8;25;17;13;-;-;g1 s1 stranded",
        "r03-g20-sf-10;solved;g0 s1;8;31;17;16;-;-;g0 s1 caught:2:0",
        "r03-g20-sf-11;unsolvable;-;0;31;17;16;-;-;-",
        "r03-g20-sf-12;solved;g0 s2;7;15;9;8;-;-;g0 s2 stranded",
        "r03-g20-sf-13;solved;g0 s2,g1 s2;49;113;65;57;-;-;g0 s2 caught:3:0",
        "r03-g20-sf-14;solved;g0 s1,g1 s1,g2 s1;27;79;53;40;-;-;g0 s1 stranded",
        "r03-g20-sf-15;solved;g0 s1,g1 s3;96;271;145;136;-;-;g0 s1 caught:2:0",
        "r03-g20-sf-16;solved;g0 s2;7;15;9;8;-;-;g0 s2 stranded",
        "r03-g20-sf-17;solved;g0 s0;1;7;5;4;-;-;g0 s0 stranded",
        "r03-g20-sf-18;solved;g0 s0;1;7;5;4;-;-;g0 s0 caught:7:0",
        "r03-g20-sf-19;solved;g0 s1;1;31;17;16;-;-;g0 s0 caught:5:0",
        "r03-g20-sf-20;solved;g0 s1;1;7;5;4;-;-;g0 s0 caught:1:0",
    ]

    /// The 31 rows of ``table``, built in a loop (an unreadable number reads as −1, so a typo fails the table test).
    static func rows() -> [LabyrinthModelRow] {
        var result: [LabyrinthModelRow] = []
        for line in table {
            let fields: [String] = line.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 10 else {
                preconditionFailure("table line \(line) has \(fields.count) fields")
            }
            var toggles: [String] = []
            if fields[2] != "-" {
                for part in fields[2].split(separator: ",") { toggles.append(String(part)) }
            }
            var deadEnds: [Int]? = nil
            if fields[7] != "-" {
                var counts: [Int] = []
                for part in fields[7].split(separator: ",") { counts.append(Int(String(part)) ?? -1) }
                deadEnds = counts
            }
            result.append(LabyrinthModelRow(
                id: fields[0], kind: fields[1], toggles: toggles, solutions: Int(fields[3]) ?? -1,
                work: Int(fields[4]) ?? -1, runs: Int(fields[5]) ?? -1, entries: Int(fields[6]) ?? -1,
                deadEnds: deadEnds, target: fields[8] == "-" ? nil : fields[8],
                contrast: fields[9] == "-" ? nil : fields[9]))
        }
        return result
    }
}

/// The Time-Lock Labyrinth solver against the independent model's table, the plain enumeration and breadth-first
/// oracles, the board rule, the counterexamples, the budget, the refusals, the impossibility flag, the whole-gate memo
/// and the reasons that cannot fire (T-R03G2002-009, T-R03G2002-010).
@Suite struct TimeLockLabyrinthSolverTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias Solver = TimeLockLabyrinthSolver
    typealias Run = TimeLockLabyrinthRun
    typealias Puzzle = TimeLockLabyrinthPuzzle
    typealias F = LabyrinthFixtures
    typealias X = LabyrinthSolverFixtures

    // MARK: Helpers

    /// r03-g20-wide solved at the test budget of 100,000 nodes (`searched`), computed once and shared by the budget and
    /// memo tests (the largest search of this suite; wide is never searched at a larger budget, clarify C4); nil when
    /// the level or the solve throws (the tests then record an Issue).
    static let wideAtTestBudget: (result: LabyrinthSolverResult, timelineRuns: Int)? = {
        do {
            return try Solver.searched(try F.wide(), start: nil, budget: 100_000)
        } catch {
            return nil
        }
    }()

    /// The shared step on r03-g20-wide as the solver calls it (its sizes, its start, the whole-gate memo over
    /// `firstViolation`) at 100,000 nodes, computed once: whether it answered (non-nil, no refusal), the work and the
    /// memo's runs; nil when the level throws or the shared search refuses.
    static let wideSharedStep: (answered: Bool, work: Int, runs: Int)? = {
        do {
            let level: Level = try F.wide()
            var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: level.loop, blocks: level.freeGates.count)
            func plain(_ prefix: [Int]) -> Int? { Run.firstViolation(level, prefix: prefix) }
            let outcome: BinaryBlockOutcome? = try BinaryBlockSearch.run(
                blockSize: level.loop, blocks: level.freeGates.count, start: values(level, level.startPatterns),
                budget: 100_000, keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in memo.judge(prefix, using: plain) })
            return (outcome != nil, outcome?.dial.search.work ?? 0, memo.runs)
        } catch {
            return nil
        }
    }()

    /// The toggle of gate `gate` in slot `slot`.
    static func t(_ gate: Int, _ slot: Int) -> LabyrinthToggle {
        LabyrinthToggle(gate: gate, slot: slot)
    }

    /// The model's text of a toggle: "g<k> s<slot>".
    static func text(_ toggle: LabyrinthToggle) -> String {
        "g" + String(toggle.gate) + " s" + String(toggle.slot)
    }

    /// The texts of `toggles`, in order.
    static func texts(_ toggles: [LabyrinthToggle]) -> [String] {
        var result: [String] = []
        for toggle in toggles { result.append(text(toggle)) }
        return result
    }

    /// The contrast as "g<k> s<slot> <judgement>"; nil for none.
    static func contrastText(_ contrast: LabyrinthContrast?) -> String? {
        guard let contrast else { return nil }
        return text(contrast.move) + " " + contrast.reason.canonicalText
    }

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: LabyrinthSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: LabyrinthSolverResult) -> LabyrinthWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: LabyrinthSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: LabyrinthSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The dead ends of constraint 0 and of constraint 1 in `certificate` (other constraints are not counted).
    static func deadEnds(_ certificate: ProductRefutation?) -> [Int]? {
        guard let certificate else { return nil }
        var counts: [Int] = [0, 0]
        for entry in certificate.entries {
            if case let .deadEnd(_, constraint) = entry, constraint >= 0, constraint < 2 { counts[constraint] += 1 }
        }
        return counts
    }

    /// The slot vector of `patterns` in entry order (``LabyrinthFixtures/plainToggles(_:)``: free gate ascending, slot
    /// ascending), by plain loops; a missing slot reads 0.
    static func values(_ level: Level, _ patterns: LabyrinthPatterns) -> [Int] {
        var result: [Int] = []
        for toggle in F.plainToggles(level) {
            var value: Int = 0
            if toggle.gate < patterns.gates.count, toggle.slot < patterns.gates[toggle.gate].count {
                value = patterns.gates[toggle.gate][toggle.slot]
            }
            result.append(value)
        }
        return result
    }

    /// The number of search entries of the level: free gates · loop, by plain counting.
    static func entryCount(_ level: Level) -> Int {
        F.plainToggles(level).count
    }

    /// The plain breadth-first depth (``LabyrinthFixtures/plainDepths(_:)``) of the nearest pattern set whose plain
    /// physical judgement escapes; nil when none does. Meant for levels of at most 4,096 pattern sets.
    static func plainNearestDepth(_ level: Level) -> Int? {
        var best: Int? = nil
        for (patterns, depth) in F.plainDepths(level) where F.plainJudge(level, patterns).hasPrefix("escaped:") {
            if best == nil || depth < (best ?? 0) { best = depth }
        }
        return best
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: LabyrinthPatterns?, budget: Int) -> LabyrinthSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The five non-board starts of SC-R03G2002-003: fx-small with 2 gate lists, with a 3-slot list, with a value 2,
    /// with a value −1, and r03-g20-locked with g1 `111` (the locked gate's stored `011` changed).
    static func nonBoards(fxSmall: Level, locked: Level) -> [(level: Level, start: LabyrinthPatterns)] {
        var result: [(level: Level, start: LabyrinthPatterns)] = []
        result.append((fxSmall, LabyrinthPatterns(gates: [[0, 0, 0, 0], [0, 0, 0, 0]])))
        result.append((fxSmall, LabyrinthPatterns(gates: [[0, 0, 0, 0], [0, 0, 0], [0, 0, 0, 0]])))
        result.append((fxSmall, LabyrinthPatterns(gates: [[0, 0, 0, 0], [0, 2, 0, 0], [0, 0, 0, 0]])))
        result.append((fxSmall, LabyrinthPatterns(gates: [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, -1, 0]])))
        result.append((locked, F.patterns("000|111|000")))
        return result
    }

    /// A `ProductSearch` over the level's entries with a substitute judgement `violated`: the work, whether it
    /// finished and the solution count; nil (an Issue recorded) when the search refuses.
    static func variantSearch(_ level: Level, _ violated: (_ prefix: [Int]) -> Int?)
        -> (work: Int, finished: Bool, solutions: Int)? {
        do {
            let outcome: ProductSearchOutcome = try ProductSearch.run(
                domainSizes: Run.domainSizes(level), budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                violated: violated, onSolution: { (_: [Int]) -> Void in })
            return (outcome.work, outcome.finished, outcome.solutionCount)
        } catch {
            Issue.record("\(level.id): variant search refused \(error)")
            return nil
        }
    }

    /// Checks one level's default solve against one model row: kind, work, timeline runs, certificate size, domain
    /// sizes and solutions, the dead ends where given, and for a witness its toggles, counts, contrast and target
    /// judgement.
    static func check(_ level: Level, _ row: LabyrinthModelRow) throws {
        #expect(level.id == row.id)
        let observed: (result: LabyrinthSolverResult, timelineRuns: Int) = try Solver.searched(
            level, start: nil, budget: Solver.defaultBudget)
        let result: LabyrinthSolverResult = observed.result
        #expect(kind(result) == row.kind, "\(row.id)")
        #expect(work(result) == row.work, "\(row.id)")
        #expect(observed.timelineRuns == row.runs, "\(row.id)")
        let proof: ProductRefutation? = certificate(result)
        #expect(proof?.entries.count == row.entries, "\(row.id)")
        #expect(proof?.domainSizes == Run.domainSizes(level), "\(row.id)")
        #expect(proof?.solutions.count == row.solutions, "\(row.id)")
        if let expected = row.deadEnds { #expect(deadEnds(proof) == expected, "\(row.id)") }
        guard let w = witness(result) else {
            #expect(row.toggles.isEmpty && row.target == nil && row.contrast == nil, "\(row.id)")
            return
        }
        #expect(texts(w.moves) == row.toggles, "\(row.id)")
        #expect(w.moveCount == row.toggles.count, "\(row.id)")
        #expect(w.solutionCount == row.solutions, "\(row.id)")
        #expect(w.work == row.work, "\(row.id)")
        #expect(w.certificate == proof, "\(row.id)")
        #expect(contrastText(w.contrast) == row.contrast, "\(row.id)")
        if let target = row.target {
            #expect(Run.physicalJudge(level, w.target).canonicalText == target, "\(row.id)")
        }
    }

    // MARK: Fixtures

    @Test func fixturesLoadWithTheModelFingerprints() {
        do {
            let flag: Level = try X.cxFlag()
            let budgetTwo: Level = try X.fxB2()
            print("TimeLockLabyrinthSolverTests cx-flag fingerprint \(flag.fingerprint)")
            print("TimeLockLabyrinthSolverTests fx-b2 fingerprint \(budgetTwo.fingerprint)")
            #expect(flag.fingerprint == "e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99")
            // The model's c73ff271… is the hash of the same data with the flag false (file header).
            let unflagged: Level = try Level(
                id: "r03-g20-cx-flag", columns: 6, rows: 5, route: [12, 13, 14, 15, 16, 17], gateIndices: [1],
                gatePatterns: [[0, 0, 0]], loop: 3, sentinelPivots: [17], sentinelAxes: [1], sentinelAmplitudes: [2],
                sentinelOffsets: [2], sentinelDirections: [-1], hold: 2, horizon: 10, budget: 4)
            #expect(unflagged.fingerprint == "c73ff2714a0ee337b90ed981e13d048086b2f5ba5b889260e243e165d0b73a51")
            #expect(budgetTwo.fingerprint == "1576d67cb25693352e8ab6d888a6751a9c70471db5953d0c896969af751a70ac")
            // cx-flag is cx-after's data with the flag set; fx-b2 is fx-small's data with budget 2.
            let after: Level = try F.cxAfter()
            #expect(flag.certifiedImpossible && !after.certifiedImpossible)
            #expect(flag.route == after.route && flag.gateIndices == after.gateIndices && flag.loop == after.loop)
            #expect(flag.gatePatterns == after.gatePatterns && flag.sentinelPivots == after.sentinelPivots)
            #expect(flag.sentinelOffsets == after.sentinelOffsets && flag.hold == after.hold)
            #expect(flag.horizon == after.horizon && flag.budget == after.budget && flag.columns == after.columns)
            let small: Level = try F.fxSmall()
            #expect(budgetTwo.budget == 2 && small.budget == 6 && !budgetTwo.certifiedImpossible)
            #expect(budgetTwo.route == small.route && budgetTwo.gateIndices == small.gateIndices)
            #expect(budgetTwo.gatePatterns == small.gatePatterns && budgetTwo.sentinelPivots == small.sentinelPivots)
            #expect(budgetTwo.horizon == small.horizon && budgetTwo.hold == small.hold)
            // The 31 levels of the table, in its order, each at most 4,096 pattern sets (12 entries).
            let levels: [Level] = try X.smallLevels()
            let rows: [LabyrinthModelRow] = X.rows()
            #expect(levels.count == 31)
            #expect(rows.count == 31)
            var ids: [String] = []
            for level in levels { ids.append(level.id) }
            var expected: [String] = ["r03-g20-fx-small", "r03-g20-cx-swap", "r03-g20-cx-hold", "r03-g20-cx-after",
                                      "r03-g20-solo", "r03-g20-pair", "r03-g20-locked", "r03-g20-trio",
                                      "r03-g20-tight", "r03-g20-cx-flag", "r03-g20-fx-b2"]
            for number in 1...20 { expected.append(X.sfID(number)) }
            #expect(ids == expected)
            #expect(Set(ids).count == 31)
            for index in 0..<min(rows.count, levels.count) { #expect(rows[index].id == levels[index].id) }
            for level in levels { #expect(Self.entryCount(level) <= 12, "\(level.id)") }
            // Every seeded level is valid, not flagged, its free gates start closed; budget = toggles + 0 … 2, or
            // 1 … 6 for an unsolvable level.
            for index in 0..<min(rows.count, levels.count) where rows[index].id.hasPrefix("r03-g20-sf-") {
                let level: Level = levels[index]
                #expect(!level.certifiedImpossible, "\(level.id)")
                for gate in level.freeGates { #expect(!level.gatePatterns[gate].contains(1), "\(level.id)") }
                let toggles: Int = rows[index].toggles.count
                if rows[index].kind == "unsolvable" {
                    #expect(level.budget >= 1 && level.budget <= 6, "\(level.id)")
                } else {
                    #expect(level.budget >= max(1, toggles) && level.budget <= toggles + 2, "\(level.id)")
                }
            }
            // Seeded totals: 4 unsolvable (sf-02, -03, -06, -11), 4 unique (sf-17 … -20), 12 several.
            var unsolvable: [String] = []
            var unique: [String] = []
            var several: Int = 0
            for row in rows where row.id.hasPrefix("r03-g20-sf-") {
                if row.solutions == 0 {
                    unsolvable.append(row.id)
                } else if row.solutions == 1 {
                    unique.append(row.id)
                } else {
                    several += 1
                }
            }
            #expect(unsolvable == [X.sfID(2), X.sfID(3), X.sfID(6), X.sfID(11)])
            #expect(unique == [X.sfID(17), X.sfID(18), X.sfID(19), X.sfID(20)])
            #expect(several == 12)
        } catch {
            Issue.record("fixtures: \(error)")
        }
    }

    // MARK: The board rule (T-R03G2002-008; SC-R03G2002-003)

    @Test func boardRuleAcceptsEveryReachablePatternSet() {
        do {
            let level: Level = try F.fxSmall()
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startPatterns))
            #expect(puzzle.isBoard(F.patterns("0001|1000|0010")))
            guard let reached = F.plainReachable(level, limit: 4_096) else {
                Issue.record("fx-small: more than 4,096 pattern sets reached")
                return
            }
            #expect(reached.count == 4_096)
            var refused: Int = 0
            for patterns in reached where !puzzle.isBoard(patterns) { refused += 1 }
            #expect(refused == 0)
            let locked: Level = try F.locked()
            #expect(Puzzle(level: locked).isBoard(locked.startPatterns))
            #expect(Puzzle(level: locked).isBoard(F.patterns("000|011|000")))
        } catch {
            Issue.record("board rule: \(error)")
        }
    }

    @Test func boardRuleRefusesTheFiveNonBoardStarts() {
        do {
            let cases: [(level: Level, start: LabyrinthPatterns)] = Self.nonBoards(fxSmall: try F.fxSmall(),
                                                                                   locked: try F.locked())
            #expect(cases.count == 5)
            for item in cases {
                #expect(!Puzzle(level: item.level).isBoard(item.start), "\(item.level.id) \(item.start.gates)")
            }
        } catch {
            Issue.record("board rule: \(error)")
        }
    }

    // MARK: The model's table and the oracles (SC-R03G2002-001, -002)

    @Test func everyLevelGivesTheModelRow() {
        do {
            let levels: [Level] = try X.smallLevels()
            let rows: [LabyrinthModelRow] = X.rows()
            #expect(levels.count == rows.count)
            for index in 0..<min(levels.count, rows.count) { try Self.check(levels[index], rows[index]) }
        } catch {
            Issue.record("model table: \(error)")
        }
    }

    @Test func solutionCountEqualsThePlainCountOnEveryLevel() {
        do {
            var checked: Int = 0
            for level in try X.smallLevels() {
                let result: LabyrinthSolverResult = try Solver.solve(level)
                let plain: Int = X.plainCount(level)
                switch result {
                case .solved(let w), .trivial(let w):
                    #expect(w.solutionCount == plain, "\(level.id)")
                    #expect(w.certificate?.solutions.count == plain, "\(level.id)")
                case let .unsolvable(_, certificate):
                    #expect(plain == 0, "\(level.id)")
                    #expect(certificate?.solutions.count == 0, "\(level.id)")
                case .undecided:
                    Issue.record("\(level.id): undecided at the default budget")
                }
                checked += 1
            }
            #expect(checked == 31)
        } catch {
            Issue.record("plain count: \(error)")
        }
    }

    @Test func toggleCountEqualsTheBreadthFirstDepth() {
        do {
            var checked: Int = 0
            for level in try X.smallLevels() {
                let w: LabyrinthWitness? = Self.witness(try Solver.solve(level))
                #expect(w?.moveCount == Self.plainNearestDepth(level), "\(level.id)")
                checked += 1
            }
            #expect(checked == 31)
        } catch {
            Issue.record("breadth-first depth: \(error)")
        }
    }

    // MARK: Witnesses (FR-R03G2002-003, -004, -006)

    @Test func witnessTogglesAreAcceptedInEntryOrderAndEndEscaped() {
        do {
            var witnesses: Int = 0
            var flagged: [String] = []
            for level in try X.smallLevels() {
                guard let w = Self.witness(try Solver.solve(level)) else { continue }
                let puzzle: Puzzle = Puzzle(level: level)
                var state: LabyrinthPatterns = level.startPatterns
                var accepted: Int = 0
                for index in 0..<w.moves.count {
                    let move: LabyrinthToggle = w.moves[index]
                    if index > 0 {
                        let previous: LabyrinthToggle = w.moves[index - 1]
                        let ascending: Bool = previous.gate < move.gate
                            || (previous.gate == move.gate && previous.slot < move.slot)
                        #expect(ascending, "\(level.id) toggle \(index)")
                    }
                    guard let next = puzzle.apply(move, to: state) else { break }
                    state = next
                    accepted += 1
                }
                #expect(accepted == w.moves.count, "\(level.id)")
                #expect(state == w.target, "\(level.id)")
                #expect(puzzle.isBoard(w.target), "\(level.id)")
                #expect(puzzle.isSolved(w.target), "\(level.id)")
                if case .escaped = Run.physicalJudge(level, w.target) {} else {
                    Issue.record("\(level.id): target does not escape")
                }
                #expect(F.plainJudge(level, w.target).hasPrefix("escaped:"), "\(level.id)")
                #expect(w.moveCount == w.changedEntries, "\(level.id)")
                #expect(w.isUnique == (w.solutionCount == 1), "\(level.id)")
                #expect(w.moveCount > 0, "\(level.id)")
                #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
                if w.contradictsFlag { flagged.append(level.id) }
                witnesses += 1
            }
            // 31 levels less the 6 unsolvable ones (cx-swap, cx-hold, sf-02, sf-03, sf-06, sf-11).
            #expect(witnesses == 25)
            #expect(flagged == ["r03-g20-cx-flag"])
        } catch {
            Issue.record("witnesses: \(error)")
        }
    }

    @Test func contrastIsTheFirstToggleThatBreaksTheEscape() {
        do {
            for level in try X.smallLevels() {
                guard let w = Self.witness(try Solver.solve(level)) else { continue }
                let puzzle: Puzzle = Puzzle(level: level)
                let listed: [LabyrinthToggle] = puzzle.moves(in: w.target)
                guard let contrast = w.contrast else {
                    Issue.record("\(level.id): no contrast")
                    continue
                }
                var position: Int = -1
                for index in 0..<listed.count where listed[index] == contrast.move && position < 0 { position = index }
                #expect(position >= 0, "\(level.id)")
                // Every toggle listed before the contrast still escapes.
                for index in 0..<max(position, 0) {
                    guard let moved = puzzle.apply(listed[index], to: w.target) else { continue }
                    #expect(puzzle.isSolved(moved), "\(level.id) toggle \(index)")
                }
                guard let moved = puzzle.apply(contrast.move, to: w.target) else {
                    Issue.record("\(level.id): contrast toggle refused")
                    continue
                }
                #expect(Run.physicalJudge(level, moved) == contrast.reason, "\(level.id)")
                #expect(F.plainJudge(level, moved) == contrast.reason.canonicalText, "\(level.id)")
                // Plan §Reasons row 4: a contrast reason is never `escaped` or `impossible`.
                #expect(!contrast.reason.canonicalText.hasPrefix("escaped"), "\(level.id)")
                #expect(contrast.reason != .impossible, "\(level.id)")
            }
        } catch {
            Issue.record("contrast: \(error)")
        }
    }

    // MARK: Acceptance scenarios (User Stories 1 and 2)

    @Test func acceptanceScenarioFxSmall() {
        do {
            let level: Level = try F.fxSmall()
            let result: LabyrinthSolverResult = try Solver.solve(level)
            guard case let .solved(w) = result else {
                Issue.record("fx-small: \(Self.kind(result))")
                return
            }
            #expect(w.moves == [Self.t(0, 3), Self.t(1, 0), Self.t(2, 2)])
            #expect(w.target == F.patterns("0001|1000|0010"))
            #expect(w.target.line == "0001|1000|0010")
            #expect(Run.physicalJudge(level, w.target) == .escaped(tick: 15))
            #expect(w.solutionCount == 4)
            #expect(!w.isUnique)
            #expect(w.work == 6_151)
            #expect(w.changedEntries == 3)
            #expect(w.certificate?.entries.count == 3_076)
            #expect(Self.deadEnds(w.certificate) == [19, 3_053])
            #expect(w.contrast == LabyrinthContrast(move: Self.t(0, 0), reason: .caught(tick: 6, sentinel: 0)))
            #expect(!w.contradictsFlag)
        } catch {
            Issue.record("fx-small: \(error)")
        }
    }

    @Test func acceptanceScenarioLocked() {
        do {
            let level: Level = try F.locked()
            let result: LabyrinthSolverResult = try Solver.solve(level)
            guard case let .solved(w) = result else {
                Issue.record("locked: \(Self.kind(result))")
                return
            }
            #expect(w.moves == [Self.t(0, 2), Self.t(2, 1)])
            #expect(w.target.line == "001|011|010")
            #expect(Run.physicalJudge(level, w.target) == .escaped(tick: 9))
            #expect(w.solutionCount == 4)
            #expect(w.work == 43)
            // The locked g1 keeps its stored 011 and is never toggled.
            #expect(w.target.gates[1] == [0, 1, 1])
            for move in w.moves { #expect(move.gate != 1) }
        } catch {
            Issue.record("locked: \(error)")
        }
    }

    @Test func acceptanceScenarioTiesAndUnsolvableLevels() {
        do {
            // pair: 5 solutions; the kept one is the first vector in odometer order among the 2-toggle ones.
            let pair: Level = try F.pair()
            let w: LabyrinthWitness? = Self.witness(try Solver.solve(pair))
            #expect(w?.moves == [Self.t(0, 1), Self.t(1, 0)])
            #expect(w?.solutionCount == 5)
            let start: [Int] = Self.values(pair, pair.startPatterns)
            var firstNearest: [Int]? = nil
            var nearest: Int = Int.max
            for patterns in F.plainAllPatterns(pair) where F.plainJudge(pair, patterns).hasPrefix("escaped:") {
                let bits: [Int] = Self.values(pair, patterns)
                var differing: Int = 0
                for index in 0..<bits.count where bits[index] != start[index] { differing += 1 }
                if differing < nearest {
                    nearest = differing
                    firstNearest = bits
                }
            }
            #expect(nearest == 2)
            if let target = w?.target { #expect(firstNearest == Self.values(pair, target)) }
            // cx-swap and cx-hold: unsolvable with work 1 and 7 and 1- and 4-entry certificates.
            let swap: LabyrinthSolverResult = try Solver.solve(try F.cxSwap())
            let hold: LabyrinthSolverResult = try Solver.solve(try F.cxHold())
            #expect(Self.kind(swap) == "unsolvable")
            #expect(Self.kind(hold) == "unsolvable")
            #expect(Self.work(swap) == 1)
            #expect(Self.work(hold) == 7)
            #expect(Self.certificate(swap)?.entries.count == 1)
            #expect(Self.certificate(hold)?.entries.count == 4)
            // The root of cx-swap is a dead end of constraint 1 (the swap at tick 3).
            #expect(Self.certificate(swap)?.entries == [.deadEnd(prefix: [], constraint: 1)])
        } catch {
            Issue.record("ties: \(error)")
        }
    }

    // MARK: Counterexamples (SC-R03G2002-008)

    @Test func pruningWaitsForTheGateTheTravelerStandsBefore() {
        // Counterexample 1: fx-small's start run is stranded, yet the root is no dead end.
        do {
            let level: Level = try F.fxSmall()
            #expect(Run.physicalJudge(level, level.startPatterns) == .stranded)
            #expect(Run.firstViolation(level, prefix: []) == nil)
            #expect(F.plainFirstViolation(level, prefix: []) == nil)
            let result: LabyrinthSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved")
            #expect(Self.texts(Self.witness(result)?.moves ?? []) == ["g0 s3", "g1 s0", "g2 s2"])
            #expect(Self.witness(result)?.solutionCount == 4)
            #expect(Self.work(result) == 6_151)
            #expect(Self.certificate(result)?.entries.count == 3_076)
            #expect(Self.contrastText(Self.witness(result)?.contrast) == "g0 s0 caught:6:0")
            // Wrong judge A: the run with undecided gates read closed at every prefix (the start run at the root):
            // unsolvable after one node, on every solvable fixed level too.
            let entries: Int = Self.entryCount(level)
            let startRun: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
                var filled: [Int] = prefix
                while filled.count < entries { filled.append(0) }
                guard let patterns = Run.patterns(level, values: filled) else { return 0 }
                switch Run.physicalJudge(level, patterns) {
                case .escaped: return nil
                case .caught: return 1
                case .stranded, .impossible: return 0
                }
            }
            let wrongA: (work: Int, finished: Bool, solutions: Int)? = Self.variantSearch(level, startRun)
            #expect(wrongA?.work == 1)
            #expect(wrongA?.finished == true)
            #expect(wrongA?.solutions == 0)
            // Wrong judge B: a gate judged once any of its slots is set, the rest read closed: 0 solutions in 273
            // nodes.
            let loop: Int = level.loop
            let partialGate: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
                var filled: [Int] = prefix
                while filled.count % loop != 0 { filled.append(0) }
                return Run.firstViolation(level, prefix: filled)
            }
            let wrongB: (work: Int, finished: Bool, solutions: Int)? = Self.variantSearch(level, partialGate)
            #expect(wrongB?.work == 273)
            #expect(wrongB?.finished == true)
            #expect(wrongB?.solutions == 0)
        } catch {
            Issue.record("counterexample 1: \(error)")
        }
    }

    @Test func wrongStartRunJudgeFailsEverySolvableFixedLevel() {
        // Counterexample 1 (model cx.py "rule A"): one node and no solution on every solvable fixed level.
        do {
            var checked: Int = 0
            for level in try F.fixtures() where level.id != "r03-g20-wide" && !level.certifiedImpossible {
                let entries: Int = Self.entryCount(level)
                let startRun: (_ prefix: [Int]) -> Int? = { (prefix: [Int]) -> Int? in
                    var filled: [Int] = prefix
                    while filled.count < entries { filled.append(0) }
                    guard let patterns = Run.patterns(level, values: filled) else { return 0 }
                    if case .escaped = Run.physicalJudge(level, patterns) { return nil }
                    return 0
                }
                let wrong: (work: Int, finished: Bool, solutions: Int)? = Self.variantSearch(level, startRun)
                #expect(wrong?.work == 1, "\(level.id)")
                #expect(wrong?.solutions == 0, "\(level.id)")
                #expect(X.plainCount(level) > 0, "\(level.id)")
                checked += 1
            }
            // fx-small, cx-after, solo, pair, locked, trio, tight.
            #expect(checked == 7)
        } catch {
            Issue.record("rule A: \(error)")
        }
    }

    @Test func dishonestFlagIsContradicted() {
        // Counterexample 2: cx-flag escapes physically; the play's judgement says impossible.
        do {
            let level: Level = try X.cxFlag()
            #expect(level.certifiedImpossible)
            let result: LabyrinthSolverResult = try Solver.solve(level)
            guard case let .solved(w) = result else {
                Issue.record("cx-flag: \(Self.kind(result))")
                return
            }
            #expect(w.moves == [Self.t(0, 2)])
            #expect(w.target.line == "001")
            #expect(Run.physicalJudge(level, w.target) == .escaped(tick: 7))
            #expect(Run.judge(level, w.target) == .impossible)
            #expect(w.solutionCount == 1)
            #expect(w.isUnique)
            #expect(w.work == 15)
            #expect(w.certificate?.entries.count == 8)
            #expect(w.contradictsFlag)
            // The same data without the flag (cx-after) gives the same witness with the flag false.
            let after: LabyrinthWitness? = Self.witness(try Solver.solve(try F.cxAfter()))
            #expect(after?.moves == w.moves)
            #expect(after?.target == w.target)
            #expect(after?.certificate == w.certificate)
            #expect(after?.contrast == w.contrast)
            #expect(after?.contradictsFlag == false)
        } catch {
            Issue.record("counterexample 2: \(error)")
        }
    }

    @Test func contrastSkipsAToggleThatStillEscapes() {
        // Counterexample 3: solo, pair and locked skip g0 s0 (still escaping) and report g0 s1; sf-04 reports its
        // contrast past the first listed toggle (FR-R03G2002-008).
        do {
            let solo: Level = try F.solo()
            let soloWitness: LabyrinthWitness? = Self.witness(try Solver.solve(solo))
            #expect(soloWitness?.moves == [Self.t(0, 2)])
            #expect(soloWitness?.target.line == "001")
            #expect(soloWitness?.solutionCount == 3)
            #expect(soloWitness?.work == 15)
            #expect(soloWitness?.certificate?.entries.count == 8)
            #expect(Run.physicalJudge(solo, F.patterns("101")) == .escaped(tick: 5))
            #expect(soloWitness?.contrast
                        == LabyrinthContrast(move: Self.t(0, 1), reason: .caught(tick: 3, sentinel: 0)))
            let pair: Level = try F.pair()
            #expect(Run.physicalJudge(pair, F.patterns("11|10")) == .escaped(tick: 9))
            let pairWitness: LabyrinthWitness? = Self.witness(try Solver.solve(pair))
            #expect(pairWitness?.contrast == LabyrinthContrast(move: Self.t(0, 1), reason: .stranded))
            let locked: Level = try F.locked()
            #expect(Run.physicalJudge(locked, F.patterns("101|011|010")) == .escaped(tick: 9))
            let lockedWitness: LabyrinthWitness? = Self.witness(try Solver.solve(locked))
            #expect(lockedWitness?.contrast
                        == LabyrinthContrast(move: Self.t(0, 1), reason: .caught(tick: 3, sentinel: 0)))
            let sf04: Level = try X.sf(4)
            guard let w = Self.witness(try Solver.solve(sf04)), let contrast = w.contrast else {
                Issue.record("sf-04: no witness or no contrast")
                return
            }
            #expect(w.target.line == "0001")
            let listed: [LabyrinthToggle] = Puzzle(level: sf04).moves(in: w.target)
            #expect(listed.count == 4)
            #expect(listed.first != contrast.move)
            #expect(listed.count > 1 && listed[1] == contrast.move)
            #expect(Run.physicalJudge(sf04, F.patterns("1001")).canonicalText.hasPrefix("escaped:"))
            #expect(Self.contrastText(contrast) == "g0 s1 caught:3:0")
        } catch {
            Issue.record("counterexample 3: \(error)")
        }
    }

    // MARK: Budget (SC-R03G2002-003, FR-R03G2002-005)

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(LabyrinthSolverError.budget(0).reasonCode == "r3-g20.solver")
        #expect(LabyrinthSolverError.start("board").reasonCode == "r3-g20.solver")
    }

    @Test func budgetBoundariesOfFxSmall() {
        do {
            let level: Level = try F.fxSmall()
            #expect(try Solver.solve(level, budget: 1) == .undecided(work: 1))
            #expect(try Solver.solve(level, budget: 6_150) == .undecided(work: 6_150))
            let atNeed: LabyrinthSolverResult = try Solver.solve(level, budget: 6_151)
            let full: LabyrinthSolverResult = try Solver.solve(level)
            let atDefault: LabyrinthSolverResult = try Solver.solve(level, budget: 4_000_000)
            #expect(Self.kind(atNeed) == "solved")
            #expect(Self.work(atNeed) == 6_151)
            #expect(atNeed == full)
            #expect(full == atDefault)
            #expect(Self.work(full) == 6_151)
        } catch {
            Issue.record("fx-small budgets: \(error)")
        }
    }

    @Test func budgetBoundariesOfTrioLockedCxHoldCxSwapAndWide() {
        do {
            let trio: Level = try F.trio()
            #expect(try Solver.solve(trio, budget: 90) == .undecided(work: 90))
            let trioAtNeed: LabyrinthSolverResult = try Solver.solve(trio, budget: 91)
            #expect(Self.kind(trioAtNeed) == "solved")
            #expect(Self.witness(trioAtNeed)?.moveCount == 2)
            #expect(Self.witness(trioAtNeed)?.solutionCount == 16)
            #expect(Self.work(trioAtNeed) == 91)
            let locked: Level = try F.locked()
            #expect(try Solver.solve(locked, budget: 42) == .undecided(work: 42))
            let lockedAtNeed: LabyrinthSolverResult = try Solver.solve(locked, budget: 43)
            #expect(Self.kind(lockedAtNeed) == "solved")
            #expect(Self.work(lockedAtNeed) == 43)
            let hold: Level = try F.cxHold()
            #expect(try Solver.solve(hold, budget: 6) == .undecided(work: 6))
            let holdAtNeed: LabyrinthSolverResult = try Solver.solve(hold, budget: 7)
            #expect(Self.kind(holdAtNeed) == "unsolvable")
            #expect(Self.work(holdAtNeed) == 7)
            #expect(Self.certificate(holdAtNeed)?.entries.count == 4)
            let swap: LabyrinthSolverResult = try Solver.solve(try F.cxSwap(), budget: 1)
            #expect(Self.kind(swap) == "unsolvable")
            #expect(Self.work(swap) == 1)
            // r03-g20-wide is never searched at a larger budget in the tests (clarify C4).
            guard let wide = Self.wideAtTestBudget else {
                Issue.record("wide at 100,000: refused")
                return
            }
            #expect(wide.result == .undecided(work: 100_000))
        } catch {
            Issue.record("budgets: \(error)")
        }
    }

    // MARK: Refusals (FR-R03G2002-011)

    @Test func refusalsCarryTheReasonCode() {
        do {
            let level: Level = try F.fxSmall()
            let locked: Level = try F.locked()
            let budget: Int = Solver.defaultBudget
            #expect(Self.refusal(level, start: nil, budget: 0) == .budget(0))
            #expect(Self.refusal(level, start: nil, budget: 100_000_001) == .budget(100_000_001))
            var refusals: [LabyrinthSolverError] = []
            for wrong in [0, 100_000_001] {
                if let error = Self.refusal(level, start: nil, budget: wrong) { refusals.append(error) }
            }
            for item in Self.nonBoards(fxSmall: level, locked: locked) {
                let error: LabyrinthSolverError? = Self.refusal(item.level, start: item.start, budget: budget)
                #expect(error == .start("board"), "\(item.level.id) \(item.start.gates)")
                if let error { refusals.append(error) }
                // The budget is checked first.
                #expect(Self.refusal(item.level, start: item.start, budget: 0) == .budget(0))
            }
            #expect(refusals.count == 7)
            for error in refusals { #expect(error.reasonCode == "r3-g20.solver") }
            // Accepted: the ends of the range and a board that differs from the start in free gates only.
            #expect(Self.refusal(level, start: nil, budget: 1) == nil)
            #expect(Self.refusal(try F.cxHold(), start: nil, budget: Solver.maxBudget) == nil)
            #expect(Self.refusal(locked, start: F.patterns("100|011|001"), budget: budget) == nil)
        } catch {
            Issue.record("refusals: \(error)")
        }
    }

    // MARK: Trivial starts, a witness past the budget (Edge Cases)

    @Test func escapingStartIsTrivial() {
        do {
            let solo: Level = try F.solo()
            let fromStart: LabyrinthWitness? = Self.witness(try Solver.solve(solo))
            let result: LabyrinthSolverResult = try Solver.solve(solo, start: F.patterns("101"))
            guard case let .trivial(w) = result else {
                Issue.record("solo from 101: \(Self.kind(result))")
                return
            }
            #expect(w.moves.isEmpty)
            #expect(w.moveCount == 0)
            #expect(w.changedEntries == 0)
            #expect(w.target.line == "101")
            #expect(w.solutionCount == 3)
            #expect(Self.contrastText(w.contrast) == "g0 s1 caught:3:0")
            // The search tree does not depend on the start: the same work and certificate.
            #expect(w.work == 15)
            #expect(w.work == fromStart?.work)
            #expect(w.certificate == fromStart?.certificate)
            let sf12: Level = try X.sf(12)
            let sf12FromStart: LabyrinthWitness? = Self.witness(try Solver.solve(sf12))
            let all: LabyrinthSolverResult = try Solver.solve(sf12, start: F.patterns("111"))
            guard case let .trivial(open) = all else {
                Issue.record("sf-12 from 111: \(Self.kind(all))")
                return
            }
            #expect(open.moves.isEmpty)
            #expect(open.target.line == "111")
            #expect(open.contrast == nil)
            #expect(open.solutionCount == 7)
            #expect(open.work == 15)
            #expect(open.work == sf12FromStart?.work)
            #expect(open.certificate == sf12FromStart?.certificate)
        } catch {
            Issue.record("trivial: \(error)")
        }
    }

    @Test func witnessPastTheLevelBudgetAndTightLevel() {
        do {
            let budgetTwo: Level = try X.fxB2()
            let result: LabyrinthSolverResult = try Solver.solve(budgetTwo)
            #expect(Self.kind(result) == "solved")
            let w: LabyrinthWitness? = Self.witness(result)
            #expect(w?.moveCount == 3)
            #expect((w?.moveCount ?? 0) > budgetTwo.budget)
            #expect(w?.moves == [Self.t(0, 3), Self.t(1, 0), Self.t(2, 2)])
            let tight: Level = try F.tight()
            let tightWitness: LabyrinthWitness? = Self.witness(try Solver.solve(tight))
            #expect(tightWitness?.moves == [Self.t(0, 0)])
            #expect((tightWitness?.moveCount ?? 99) <= tight.budget)
            #expect(tightWitness?.contrast == LabyrinthContrast(move: Self.t(0, 0), reason: .stranded))
        } catch {
            Issue.record("past the budget: \(error)")
        }
    }

    @Test func solvesAreDeterministic() {
        do {
            for level in [try F.fxSmall(), try F.locked(), try X.sf(7), try X.cxFlag()] {
                let first: LabyrinthSolverResult = try Solver.solve(level)
                let second: LabyrinthSolverResult = try Solver.solve(level)
                #expect(first == second, "\(level.id)")
            }
        } catch {
            Issue.record("determinism: \(error)")
        }
    }

    // MARK: The whole-gate judgement memo (SC-R03G2002-009, FR-R03G2002-002)

    @Test func memoTimelineRunsAndResultEqualTheSolve() {
        do {
            let levels: [Level] = [try F.fxSmall(), try F.locked(), try F.trio()]
            let runs: [Int] = [3_281, 25, 49]
            for index in 0..<levels.count {
                let level: Level = levels[index]
                let observed: (result: LabyrinthSolverResult, timelineRuns: Int) = try Solver.searched(
                    level, start: nil, budget: Solver.defaultBudget)
                #expect(observed.timelineRuns == runs[index], "\(level.id)")
                let solved: LabyrinthSolverResult = try Solver.solve(level)
                #expect(observed.result == solved, "\(level.id)")
            }
            // r03-g20-wide at the test budget of 100,000 nodes: 50,183 timeline runs, undecided.
            guard let wide = Self.wideAtTestBudget else {
                Issue.record("wide at 100,000: refused")
                return
            }
            #expect(wide.timelineRuns == 50_183)
            #expect(wide.result == .undecided(work: 100_000))
        } catch {
            Issue.record("memo runs: \(error)")
        }
    }

    @Test func memoEqualsThePlainClosure() {
        // BinaryBlockSearch.run with firstViolation at every node (no memo) gives the same work, count, best vector,
        // toggles and certificate.
        do {
            for level in [try F.fxSmall(), try F.locked(), try F.trio()] {
                let start: [Int] = Self.values(level, level.startPatterns)
                let plain: BinaryBlockOutcome? = try BinaryBlockSearch.run(
                    blockSize: level.loop, blocks: level.freeGates.count, start: start,
                    budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) })
                guard let outcome = plain, let w = Self.witness(try Solver.solve(level)) else {
                    Issue.record("\(level.id): no plain outcome or no witness")
                    continue
                }
                #expect(outcome.dial.search.finished, "\(level.id)")
                #expect(outcome.dial.search.work == w.work, "\(level.id)")
                #expect(outcome.dial.search.solutionCount == w.solutionCount, "\(level.id)")
                #expect(outcome.dial.best == Self.values(level, w.target), "\(level.id)")
                #expect(outcome.dial.bestChanged == w.changedEntries, "\(level.id)")
                #expect(outcome.dial.search.refutation == w.certificate, "\(level.id)")
                var toggles: [LabyrinthToggle] = []
                for toggle in outcome.toggles ?? [] {
                    toggles.append(LabyrinthToggle(gate: level.freeGates[toggle.block], slot: toggle.slot))
                }
                #expect(outcome.toggles != nil, "\(level.id)")
                #expect(toggles == w.moves, "\(level.id)")
            }
        } catch {
            Issue.record("memo vs plain: \(error)")
        }
    }

    @Test func memoJudgesLikeTheRunAndKeepsAtMostOnePerDepth() {
        do {
            for level in [try F.fxSmall(), try F.locked(), try F.trio()] {
                let start: [Int] = Self.values(level, level.startPatterns)
                let freeCount: Int = level.freeGates.count
                var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: level.loop, blocks: freeCount)
                var calls: Int = 0
                var mismatches: Int = 0
                var overKept: Int = 0
                func plain(_ prefix: [Int]) -> Int? { Run.firstViolation(level, prefix: prefix) }
                let found: BinaryBlockOutcome? = try BinaryBlockSearch.run(
                    blockSize: level.loop, blocks: freeCount, start: start, budget: Solver.defaultBudget,
                    keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in
                        let kept: Int? = memo.judge(prefix, using: plain)
                        if kept != plain(prefix) { mismatches += 1 }
                        if memo.keptCount > freeCount { overKept += 1 }
                        calls += 1
                        return kept
                    })
                #expect(mismatches == 0, "\(level.id)")
                #expect(overKept == 0, "\(level.id)")
                #expect(calls == found?.dial.search.work, "\(level.id)")
                #expect(memo.runs < calls, "\(level.id)")
                #expect(memo.keptCount <= freeCount, "\(level.id)")
                let observed: (result: LabyrinthSolverResult, timelineRuns: Int) = try Solver.searched(
                    level, start: nil, budget: Solver.defaultBudget)
                #expect(memo.runs == observed.timelineRuns, "\(level.id)")
            }
        } catch {
            Issue.record("memo judgements: \(error)")
        }
    }

    // MARK: Reasons that cannot fire (plan §Reasons, rows 1 … 5, 7, 10)

    @Test func everyBoardIsReachableSoNoStrandedResult() {
        // Row 1: every board reaches every other by single toggles (2^entries boards from the start).
        do {
            var checked: Int = 0
            for level in try F.fixtures() where level.id != "r03-g20-wide" {
                let boards: Int = 1 << Self.entryCount(level)
                let reached: [LabyrinthPatterns]? = F.plainReachable(level, limit: boards)
                #expect(reached?.count == boards, "\(level.id)")
                checked += 1
            }
            #expect(checked == 9)
        } catch {
            Issue.record("reach: \(error)")
        }
    }

    @Test func fullVectorJudgementAgreesWithThePhysicalRun() {
        // Row 2: on every pattern set of the 31 levels, firstViolation of the full vector is nil exactly when
        // physicalJudge escapes (no failed re-judgement).
        do {
            var vectors: Int = 0
            var disagreements: [String] = []
            for level in try X.smallLevels() {
                let entries: Int = Self.entryCount(level)
                for code in 0..<(1 << entries) {
                    var values: [Int] = []
                    for bit in 0..<entries { values.append((code >> (entries - 1 - bit)) & 1) }
                    guard let patterns = Run.patterns(level, values: values) else {
                        disagreements.append("\(level.id) \(values): no patterns")
                        continue
                    }
                    var escapes: Bool = false
                    if case .escaped = Run.physicalJudge(level, patterns) { escapes = true }
                    if (Run.firstViolation(level, prefix: values) == nil) != escapes {
                        disagreements.append("\(level.id) \(patterns.line)")
                    }
                    vectors += 1
                }
            }
            #expect(disagreements.isEmpty, "\(disagreements.prefix(5))")
            print("TimeLockLabyrinthSolverTests full-vector agreement over \(vectors) pattern sets")
        } catch {
            Issue.record("full vectors: \(error)")
        }
    }

    @Test func sharedSearchNeverRefusesOrReturnsNil() {
        // Rows 3 and 5: BinaryBlockSearch.run with the solver's sizes and start answers (non-nil, no refusal) on wide
        // at 100,000 and on all 31; no result of these tests is undecided(work: 0).
        do {
            var answered: Int = 0
            for level in try X.smallLevels() {
                let start: [Int] = Self.values(level, level.startPatterns)
                let outcome: BinaryBlockOutcome? = try BinaryBlockSearch.run(
                    blockSize: level.loop, blocks: level.freeGates.count, start: start, budget: Solver.defaultBudget,
                    keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) })
                #expect(outcome != nil, "\(level.id)")
                if outcome != nil { answered += 1 }
                let result: LabyrinthSolverResult = try Solver.solve(level)
                #expect(result != .undecided(work: 0), "\(level.id)")
            }
            #expect(answered == 31)
            // r03-g20-wide (48 entries, the most a board gives) at 100,000 nodes: the shared step answers, stops at the
            // budget, and the solver's result is not undecided(work: 0).
            guard let step = Self.wideSharedStep, let wide = Self.wideAtTestBudget else {
                Issue.record("wide at 100,000: refused")
                return
            }
            #expect(step.answered)
            #expect(step.work == 100_000)
            #expect(step.runs == wide.timelineRuns)
            #expect(wide.result != .undecided(work: 0))
        } catch {
            Issue.record("shared search: \(error)")
        }
    }

    @Test func witnessesNeverNameALockedGateAndAlwaysCarryTheirToggles() {
        // Rows 7 and 10: every solved or trivial witness has moves.count == changedEntries; no witness toggle names a
        // locked gate (locked, sf-01, sf-09, sf-20; sf-03 and sf-06 are unsolvable).
        do {
            var lockedWitnesses: [String] = []
            for level in try X.smallLevels() {
                guard let w = Self.witness(try Solver.solve(level)) else { continue }
                #expect(w.moves.count == w.changedEntries, "\(level.id)")
                for move in w.moves { #expect(!level.locked.contains(move.gate), "\(level.id)") }
                if !level.locked.isEmpty { lockedWitnesses.append(level.id) }
            }
            #expect(lockedWitnesses == ["r03-g20-locked", X.sfID(1), X.sfID(9), X.sfID(20)])
        } catch {
            Issue.record("locked gates: \(error)")
        }
    }
}
