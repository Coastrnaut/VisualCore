// SnowflakeFoundrySolverTests — feature R03-G24-02 T-R03G2402-004, -006, -010, -011, -014 (agent C;
// contracts/solver.md §Tests, data-model.md §Test fixtures and §Model rows; spec §Model predictions, §Seeded small
// levels, §Refusals, §Counterexamples). The shared fixture API of the solver and replay suites (the file-scope
// `SnowflakeFoundryModelRow` with the frozen line format of analyze A4, the internal `SnowflakeFoundrySolverFixtures`)
// and the 28 tests of `SnowflakeFoundrySolverTests`: the model table on the 26 model levels, the plain count, the
// breadth-first oracle, the board rule, the budget boundaries and refusals, the node bound, the full-vector and prefix
// sweeps, the certificates, the counterexamples and the contrasts.
//
// Every expected value is copied from the g2402 model's output as the spec and data-model.md record it (prediction
// digest `a24fe8e1…`); none is re-derived here. A first-run difference is traced against the model's data, never
// re-pinned. Deterministic: no seed, clock or random source at run time; loops, not nested literals; every throwing
// call inside a do-catch with a plain `catch` that records an issue.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

/// One row of spec §Model predictions and the model's solver table, parsed from one `;`-separated line of
/// ``SnowflakeFoundrySolverFixtures/table`` (16 fields in the struct's order; contracts/solver.md §Tests, analyze A4).
/// Cost: O(line length) to parse. Deterministic.
struct SnowflakeFoundryModelRow: Sendable {
    /// The full level id.
    let id: String
    /// "solved" or "unsolvable" (from the level's start).
    let kind: String
    /// The witness edits "k<n>-><v>" in dial order; [] when unsolvable (written `-`).
    let edits: [String]
    /// The level's edit budget.
    let budget: Int
    /// The solving rules over the free dials.
    let solutions: Int
    /// The visited search nodes (three-valued growths).
    let work: Int
    /// The certificate entries.
    let entries: Int
    /// The dead ends per constraint [c0, c1] (written `c0,c1`).
    let deadEnds: [Int]
    /// The start rule line.
    let start: String
    /// The canonical text of the start's physical judgement.
    let startJudgement: String
    /// The target rule line; nil when unsolvable.
    let target: String?
    /// "k<n>-><v> <judgement>"; nil when unsolvable.
    let contrast: String?
    /// The breadth-first rules discovered up to the target; nil when unsolvable.
    let explored: Int?
    /// 3^F rules over the free dials.
    let reach: Int
    /// `SnowflakeFoundryReplay.verify` of the witness (false when unsolvable).
    let verifies: Bool
    /// The level's `certifiedImpossible` flag.
    let flagged: Bool

    /// The row of `line`; nil unless the line has 16 fields and every number parses. Cost: O(line). Deterministic.
    init?(line: String) {
        let parts: [String] = line.split(separator: ";", omittingEmptySubsequences: false).map { String($0) }
        guard parts.count == 16 else { return nil }
        guard let budget = Int(parts[3]), let solutions = Int(parts[4]), let work = Int(parts[5]),
              let entries = Int(parts[6]), let reach = Int(parts[13]) else { return nil }
        var dead: [Int] = []
        for piece in parts[7].split(separator: ",") {
            guard let value = Int(piece) else { return nil }
            dead.append(value)
        }
        var explored: Int?
        if parts[12] != "-" {
            guard let value = Int(parts[12]) else { return nil }
            explored = value
        }
        id = parts[0]
        kind = parts[1]
        edits = parts[2] == "-" ? [] : parts[2].split(separator: ",").map { String($0) }
        self.budget = budget
        self.solutions = solutions
        self.work = work
        self.entries = entries
        deadEnds = dead
        start = parts[8]
        startJudgement = parts[9]
        target = parts[10] == "-" ? nil : parts[10]
        contrast = parts[11] == "-" ? nil : parts[11]
        self.explored = explored
        self.reach = reach
        verifies = parts[14] == "true"
        flagged = parts[15] == "true"
    }
}

/// The solver suite's fixtures: the four data-only levels, the twelve seeded levels as literals, the 26 model levels,
/// the plain count, the breadth-first oracle, the node bound, the edit text and the model table. Deterministic.
enum SnowflakeFoundrySolverFixtures {
    typealias Level = SnowflakeFoundryLevel
    typealias E = SnowflakeFoundryError
    typealias F = SnowflakeFoundryFixtures
    typealias Cell = SnowflakeFoundryCell

    /// r03-g24-cx-pinned: tight's data, dial 5 locked, flagged (fingerprint 95faa7f6…).
    static func cxPinned() throws(E) -> Level {
        let t: Level = try F.tight()
        return try Level(id: "r03-g24-cx-pinned", mould: t.mould, seedQ: t.seedQ, seedR: t.seedR, ticks: t.ticks,
                         dials: t.dials, locked: [5], targetQ: t.targetQ, targetR: t.targetR, budget: t.budget,
                         certifiedImpossible: true)
    }

    /// r03-g24-cx-short: fx-small's data, budget 3 (fingerprint 1fad8986…).
    static func cxShort() throws(E) -> Level {
        let t: Level = try F.fxSmall()
        return try Level(id: "r03-g24-cx-short", mould: t.mould, seedQ: t.seedQ, seedR: t.seedR, ticks: t.ticks,
                         dials: t.dials, locked: t.locked, targetQ: t.targetQ, targetR: t.targetR, budget: 3)
    }

    /// r03-g24-cx-flag: locked's data, flagged (fingerprint 02cbfc86…).
    static func cxFlag() throws(E) -> Level {
        let t: Level = try F.locked()
        return try Level(id: "r03-g24-cx-flag", mould: t.mould, seedQ: t.seedQ, seedR: t.seedR, ticks: t.ticks,
                         dials: t.dials, locked: t.locked, targetQ: t.targetQ, targetR: t.targetR, budget: t.budget,
                         certifiedImpossible: true)
    }

    /// r03-g24-worst: mould 1,1,1,1,1,1, seed 1.0, 7 ticks, start 111111, no lock, target 1.0, budget 40 (2457ce1a…).
    static func worst() throws(E) -> Level {
        try Level(id: "r03-g24-worst", mould: [1, 1, 1, 1, 1, 1], seedQ: [1], seedR: [0], ticks: 7,
                  dials: [1, 1, 1, 1, 1, 1], locked: [], targetQ: [1], targetR: [0], budget: 40)
    }

    /// "r03-g24-sf-<nn>", two digits. Cost O(1).
    static func sfID(_ number: Int) -> String {
        number < 10 ? "r03-g24-sf-0\(number)" : "r03-g24-sf-\(number)"
    }

    /// A seeded level from its literals; seeds and target "q.r q.r …" via `F.cells`, sorted row-major.
    static func make(_ number: Int, mould: [Int], seeds: String, ticks: Int, start: [Int], locked: [Int],
                     budget: Int, flagged: Bool, target: String) throws(E) -> Level {
        let seedLists: (q: [Int], r: [Int]) = F.columns(F.cells(seeds).sorted())
        let targetLists: (q: [Int], r: [Int]) = F.columns(F.cells(target).sorted())
        return try Level(id: sfID(number), mould: mould, seedQ: seedLists.q, seedR: seedLists.r, ticks: ticks,
                         dials: start, locked: locked, targetQ: targetLists.q, targetR: targetLists.r, budget: budget,
                         certifiedImpossible: flagged)
    }

    /// The seeded level `n` (1 … 12) of spec §Seeded small levels; other n: preconditionFailure.
    static func sf(_ n: Int) throws(E) -> Level {
        switch n {
        case 1:
            return try make(1, mould: [1, 1, 3, 3, 1, 2], seeds: "0.1", ticks: 3, start: [1, 1, 0, 1, 1, 1],
                            locked: [2, 5], budget: 1, flagged: false, target: "0.1")
        case 2:
            return try make(2, mould: [2, 1, 2, 1, 2, 1], seeds: "0.1", ticks: 3, start: [0, 1, 1, 1, 2, 1],
                            locked: [2, 5], budget: 4, flagged: true, target: "-1.-1 0.1")
        case 3:
            return try make(3, mould: [1, 2, 1, 2, 3, 1], seeds: "1.-1 1.0", ticks: 3, start: [0, 2, 1, 1, 1, 2],
                            locked: [0, 4], budget: 1, flagged: false,
                            target: "0.-1 1.-1 -1.0 0.0 1.0 -1.1 0.1 1.1")
        case 4:
            return try make(4, mould: [1, 2, 3, 1, 1, 1], seeds: "0.0 -1.1", ticks: 2, start: [0, 0, 0, 1, 0, 2],
                            locked: [3, 4], budget: 3, flagged: false, target: "0.0 -1.1 0.1 1.1 -1.2 0.2 -1.3")
        case 5:
            return try make(5, mould: [1, 3, 2, 2, 2, 3], seeds: "1.1", ticks: 2, start: [1, 2, 0, 1, 1, 2],
                            locked: [0, 2], budget: 2, flagged: false,
                            target: "1.-1 0.0 1.0 -1.1 0.1 1.1 -1.2 0.2 1.2")
        case 6:
            return try make(6, mould: [3, 3, 1, 2, 1, 1], seeds: "-2.1 1.1", ticks: 4, start: [1, 0, 1, 0, 1, 2],
                            locked: [0, 1], budget: 2, flagged: false, target: "0.-1 1.-1 3.-1 -1.0 -2.1 0.1 1.1 2.1")
        case 7:
            return try make(7, mould: [3, 2, 1, 3, 3, 1], seeds: "2.-1 -2.0", ticks: 1, start: [1, 2, 1, 0, 2, 0],
                            locked: [], budget: 6, flagged: true,
                            target: "-2.-1 1.-1 2.-1 3.-1 -3.0 -2.0 -1.0 1.0 2.0 -3.1 -2.1")
        case 8:
            return try make(8, mould: [2, 1, 3, 3, 3, 3], seeds: "2.-2", ticks: 4, start: [1, 1, 0, 0, 2, 2],
                            locked: [0, 5], budget: 2, flagged: false,
                            target: "-1.-2 0.-2 1.-2 2.-2 -1.-1 1.-1 -1.0 0.0 -1.1 -2.2")
        case 9:
            return try make(9, mould: [1, 1, 1, 3, 3, 2], seeds: "0.-2 -3.1", ticks: 3, start: [0, 1, 0, 2, 0, 2],
                            locked: [2, 4], budget: 3, flagged: true, target: "0.-2 -2.-1 -3.1")
        case 10:
            return try make(10, mould: [3, 3, 1, 1, 1, 2], seeds: "3.-2", ticks: 5, start: [1, 1, 1, 0, 1, 0],
                            locked: [], budget: 3, flagged: false,
                            target: "1.-2 3.-2 1.-1 2.-1 -1.0 0.0 1.0 2.0 3.0 -1.1 0.1 1.1 2.1")
        case 11:
            return try make(11, mould: [3, 3, 1, 1, 1, 3], seeds: "1.-2 3.-2", ticks: 5, start: [2, 0, 0, 1, 2, 0],
                            locked: [2, 5], budget: 2, flagged: false,
                            target: "2.-3 3.-3 1.-2 2.-2 3.-2 0.-1 1.-1 2.-1 3.-1 0.0 1.0 2.0")
        case 12:
            return try make(12, mould: [3, 1, 3, 3, 1, 3], seeds: "2.-3 1.-2", ticks: 5, start: [0, 2, 0, 1, 2, 0],
                            locked: [1, 2, 3, 5], budget: 4, flagged: false,
                            target: "2.-3 3.-3 1.-2 2.-2 3.-2 1.-1 2.-1 0.0 1.0 -1.1 -3.2 -1.2 -3.3")
        default:
            preconditionFailure("no seeded level \(n)")
        }
    }

    /// The 26 model levels in table order: the ten fixed, the four data-only, the twelve seeded.
    static func modelLevels() throws(E) -> [Level] {
        var result: [Level] = try F.all()
        result.append(try cxPinned())
        result.append(try cxShort())
        result.append(try cxFlag())
        result.append(try worst())
        for n in 1...12 { result.append(try sf(n)) }
        return result
    }

    /// The rules of `F.allRules` whose `SnowflakeFoundryPlain.judgeText` is "solved" (physical, flag ignored).
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for rule in F.allRules(level) where SnowflakeFoundryPlain.judgeText(level, rule.dials) == "solved" {
            count += 1
        }
        return count
    }

    /// `PuzzleShortestPath.search` from the start, budget 729, goal `isSolved`; nil when exhausted or refused.
    static func breadthFirst(_ level: Level) -> (length: Int, target: SnowflakeFoundryRule, explored: Int)? {
        let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: level)
        let outcome: ShortestPathOutcome<SnowflakeFoundryPuzzle>
        do {
            outcome = try PuzzleShortestPath.search(puzzle, from: level.startRule, budget: 729,
                                                    isGoal: { puzzle.isSolved($0) })
        } catch {
            return nil
        }
        if case let .found(moves, target, explored) = outcome {
            return (length: moves.count, target: target, explored: explored)
        }
        return nil
    }

    /// 1 + Σ 3^k, k = 1 … F (1,093 for six free dials).
    static func wholeTree(_ level: Level) -> Int {
        var total: Int = 1
        var layer: Int = 1
        for _ in level.freeDials {
            layer *= SnowflakeFoundryLevel.dialValues
            total += layer
        }
        return total
    }

    /// "k<dial + 1>-><value>".
    static func editText(_ edit: SnowflakeFoundryEdit) -> String {
        "k\(edit.dial + 1)->\(edit.value)"
    }

    /// The 26 rows, one `;`-separated line each (data-model.md §Model rows), split from one text in a loop.
    static let table: [String] = tableText.split(separator: "\n").map { String($0) }

    /// The 26 lines of data-model.md §Model rows (a trailing backslash continues a line).
    private static let tableText: String = """
        r03-g24-fx-small;solved;k2->1,k3->2,k4->0,k6->1;6;1;25;17;10,6;100220;missing:1.-2;112021;\
        k1->0 missing:1.-3;408;729;true;false
        r03-g24-cx-symmetry;unsolvable;-;4;0;10;7;2,5;100000;excess:0.-2;-;-;-;729;false;true
        r03-g24-cx-reach;unsolvable;-;4;0;1;1;1,0;100220;missing:0.-3;-;-;-;729;false;true
        r03-g24-cx-twins;unsolvable;-;6;0;25;17;8,9;100220;missing:-1.0;-;-;-;729;false;true
        r03-g24-solo;solved;k1->1,k2->0,k3->0;5;1;25;17;9,7;211122;missing:1.-3;100122;k1->0 missing:1.-3;\
        114;729;true;false
        r03-g24-locked;solved;k3->0,k4->1;3;1;13;9;3,5;101202;missing:0.1;100102;k3->1 excess:0.3;11;81;true;false
        r03-g24-plain;solved;k1->1,k2->0,k3->0;6;2;91;61;30,29;211121;missing:0.-3;100121;\
        k1->0 missing:0.-3;114;729;true;false
        r03-g24-thaw;solved;k1->1,k2->0,k3->2;5;1;49;33;21,11;210122;missing:-2.-1;102122;\
        k1->0 missing:-1.-2;115;729;true;false
        r03-g24-wide;solved;k1->1,k2->1,k3->2,k5->2,k6->1;40;1;79;53;47,5;000000;missing:0.-6;112021;\
        k1->0 missing:0.-6;496;729;true;false
        r03-g24-tight;solved;k6->0;1;2;37;25;8,15;110222;missing:-1.0;110220;k1->0 missing:0.-2;12;729;true;false
        r03-g24-cx-pinned;unsolvable;-;1;0;19;13;8,5;110222;missing:-1.0;-;-;-;243;false;true
        r03-g24-cx-short;solved;k2->1,k3->2,k4->0,k6->1;3;1;25;17;10,6;100220;missing:1.-2;112021;\
        k1->0 missing:1.-3;408;729;false;false
        r03-g24-cx-flag;solved;k3->0,k4->1;3;1;13;9;3,5;101202;missing:0.1;100102;k3->1 excess:0.3;11;81;false;true
        r03-g24-worst;solved;k1->0;40;486;898;599;0,113;111111;excess:0.-1;011111;k1->1 excess:0.-1;2;729;true;false
        r03-g24-sf-01;solved;k1->0;1;54;85;57;0,3;110111;excess:1.-2;010111;k1->1 excess:1.-2;2;81;true;false
        r03-g24-sf-02;unsolvable;-;4;0;4;3;2,1;011121;missing:-1.-1;-;-;-;81;false;true
        r03-g24-sf-03;solved;k2->1;1;18;34;23;5,0;021112;missing:0.-1;011112;k2->0 missing:0.-1;3;81;true;false
        r03-g24-sf-04;solved;k1->1,k2->1,k3->2;3;6;19;13;2,5;000102;missing:0.1;112102;k1->0 missing:1.1;35;\
        81;true;false
        r03-g24-sf-05;solved;k2->1;2;27;43;29;2,0;120112;missing:0.0;110112;k2->0 missing:0.0;3;81;true;false
        r03-g24-sf-06;solved;k3->2;2;18;43;29;2,9;101012;excess:1.0;102012;k3->0 excess:1.0;3;81;true;false
        r03-g24-sf-07;unsolvable;-;6;0;4;3;2,1;121020;excess:-1.-1;-;-;-;729;false;true
        r03-g24-sf-08;solved;k2->2;2;5;19;13;4,4;110022;missing:0.-2;120022;k2->0 excess:0.-3;3;81;true;false
        r03-g24-sf-09;unsolvable;-;3;0;7;5;2,3;010202;missing:-2.-1;-;-;-;81;false;true
        r03-g24-sf-10;solved;k4->2,k6->1;3;1;58;39;30,8;111010;excess:2.-2;111211;k1->0 missing:1.-2;68;729;true;false
        r03-g24-sf-11;solved;k1->0,k2->1;2;1;37;25;23,1;200120;missing:2.-3;010120;k1->1 excess:-1.0;10;81;true;false
        r03-g24-sf-12;solved;k1->1,k5->1;4;1;7;5;4,0;020120;missing:3.-3;120110;k1->0 missing:3.-3;7;9;true;false
        """

    /// The rows of ``table``, built in a loop (an unparsable line is skipped; the tests count 26).
    static func rows() -> [SnowflakeFoundryModelRow] {
        var result: [SnowflakeFoundryModelRow] = []
        for line in table {
            if let row = SnowflakeFoundryModelRow(line: line) { result.append(row) }
        }
        return result
    }
}


/// The solver suite (agent C; 28 tests; contracts/solver.md §Tests 1 … 28). Every search is at most 1,093 nodes, so
/// each test runs in well under a second except the two sweeps (tests 21 and 22, 10,620 vectors and 5,297 prefixes).
@Suite struct SnowflakeFoundrySolverTests {
    typealias Level = SnowflakeFoundryLevel
    typealias Rule = SnowflakeFoundryRule
    typealias Edit = SnowflakeFoundryEdit
    typealias Mould = SnowflakeFoundryMould
    typealias Puzzle = SnowflakeFoundryPuzzle
    typealias Solver = SnowflakeFoundrySolver
    typealias Outcome = SnowflakeFoundrySolverResult
    typealias Witness = SnowflakeFoundryWitness
    typealias Row = SnowflakeFoundryModelRow
    typealias Fx = SnowflakeFoundrySolverFixtures
    typealias Fixed = SnowflakeFoundryFixtures
    typealias Plain = SnowflakeFoundryPlain

    /// One model level with its row and its result at the default budget.
    struct Case {
        /// The level.
        let level: Level
        /// Its row of ``SnowflakeFoundrySolverFixtures/table``.
        let row: Row
        /// `solve(level)` at ``SnowflakeFoundrySolver/defaultBudget``; nil when the call threw (an issue is recorded).
        let result: Outcome?
    }

    // MARK: - Model values (copied from spec §Model predictions and data-model.md §Model rows)

    /// The full fingerprints of the four data-only and the twelve seeded levels ("id fingerprint"), data-model.md
    /// §Model rows; the ten fixed levels are pinned by R03-G24-01.
    static let fingerprints: [String] = [
        "r03-g24-cx-pinned 95faa7f6da886ae09f4c971c757fcde8ed9ccea118140fd41668040bbdb6a289",
        "r03-g24-cx-short 1fad8986f727e49b3c73c6221137ea8c4c235f78167d5e8d8825189954fd3749",
        "r03-g24-cx-flag 02cbfc863cbd40bdfcc60c63bd4a93b55c150a69f3037a17f74636f1a8f2e5b3",
        "r03-g24-worst 2457ce1a0164c7f6027dcdf562694e2ee98499deb589b2b1cb06aaecdbcdbe6f",
        "r03-g24-sf-01 f411169b1cd5295ec55e41cfed342d22d41cad60fba6433e2e2c00ecc8200fa3",
        "r03-g24-sf-02 92be94d42f61aba59af7702bdd60f2d3ff0e7c961b00515bbb75146417d17741",
        "r03-g24-sf-03 7f88e38ea4ebee40c74387e2e3aaa5c33983b5334bcfbcffc0b5a84f73d9b844",
        "r03-g24-sf-04 a2142a472b6b657348e0f65a8c3f777b15a5afecfa94dcd2e524428bf3ca3a78",
        "r03-g24-sf-05 16272c90e00439ac5732d6325fe0a700150dbb18dc6b823ca831e95719ad8667",
        "r03-g24-sf-06 119d41b524ce08b8b33462c9434def7a46411763238cd198b584fb1cd42fb222",
        "r03-g24-sf-07 55e9f86367596e453213ca3c15736c74e34a4bdf97e2776dd7dcf5f3d0cd92f4",
        "r03-g24-sf-08 7cb3a5532daaede1ec70683e623f9b30035adebb3331b93b86c164fa8611e5d9",
        "r03-g24-sf-09 bac74d445f6e44128c9a9757252c7227cc5fbef9f5ee157f8ea51ae93b095e8f",
        "r03-g24-sf-10 62e5fc06ff929e49cc7a4c6ee75aa89107bbfbcfe2b9e9018f815aa8e0332fc9",
        "r03-g24-sf-11 8a12418a8ac8b6abfac69cd3b01631e637b179f52976a7af9ca2b7df1f20ee4d",
        "r03-g24-sf-12 c9dbdda8505853d0d2f5c9345c6ebef425b7a711662831ef793c63e2267bf101",
    ]

    /// The breadth-first rules discovered up to the target on the 19 solvable levels ("id count"; clarify Q14).
    static let breadthFirstExplored: [String] = [
        "r03-g24-fx-small 408", "r03-g24-solo 114", "r03-g24-locked 11", "r03-g24-plain 114", "r03-g24-thaw 115",
        "r03-g24-wide 496", "r03-g24-tight 12", "r03-g24-cx-short 408", "r03-g24-cx-flag 11", "r03-g24-worst 2",
        "r03-g24-sf-01 2", "r03-g24-sf-03 3", "r03-g24-sf-04 35", "r03-g24-sf-05 3", "r03-g24-sf-06 3",
        "r03-g24-sf-08 3", "r03-g24-sf-10 68", "r03-g24-sf-11 10", "r03-g24-sf-12 7",
    ]

    /// The honest impossible levels of User Story 3 scenario 1: "id work entries c0 c1".
    static let impossibleRows: [String] = [
        "r03-g24-cx-symmetry 10 7 2 5", "r03-g24-cx-reach 1 1 1 0", "r03-g24-cx-twins 25 17 8 9",
        "r03-g24-sf-02 4 3 2 1", "r03-g24-sf-07 4 3 2 1", "r03-g24-sf-09 7 5 2 3",
    ]

    // MARK: - Helpers

    /// The 26 model levels paired with their rows (ids compared); empty after a recorded issue when a loader throws.
    /// Cost: 26 level validations. Deterministic.
    static func model() -> [(level: Level, row: Row)] {
        let rows: [Row] = Fx.rows()
        #expect(rows.count == 26)
        var levels: [Level] = []
        do {
            levels = try Fx.modelLevels()
        } catch {
            Issue.record("model levels: \(error)")
            return []
        }
        #expect(levels.count == rows.count)
        var result: [(level: Level, row: Row)] = []
        for index in 0..<min(levels.count, rows.count) {
            #expect(levels[index].id == rows[index].id)
            result.append((level: levels[index], row: rows[index]))
        }
        return result
    }

    /// The 26 cases solved at the default budget. Cost: 26 searches, 1,670 nodes in all. Deterministic.
    static func cases() -> [Case] {
        var result: [Case] = []
        for pair in model() { result.append(Case(level: pair.level, row: pair.row, result: solve(pair.level))) }
        return result
    }

    /// `solve(level, start:, budget:)`; nil with a recorded issue when it throws. Cost: one search.
    static func solve(_ level: Level, start: Rule? = nil, budget: Int = Solver.defaultBudget) -> Outcome? {
        do {
            return try Solver.solve(level, start: start, budget: budget)
        } catch {
            Issue.record("solve \(level.id) budget \(budget): \(error)")
            return nil
        }
    }

    /// The refusal of `solve(level, start:, budget:)`; nil when it returns. Cost: at most one search.
    static func refusal(_ level: Level, start: Rule?, budget: Int) -> SnowflakeFoundrySolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// `searched(level, start: nil, budget: defaultBudget)`; nil with a recorded issue when it throws.
    static func searched(_ level: Level)
        -> (result: Outcome, sizes: [Int], outcome: CheapestDialOutcome?)? {
        do {
            return try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
        } catch {
            Issue.record("searched \(level.id): \(error)")
            return nil
        }
    }

    /// The witness of a `solved` or `trivial` result; nil otherwise. O(1).
    static func witness(_ result: Outcome?) -> Witness? {
        switch result {
        case .solved(let witness)?, .trivial(let witness)?: witness
        default: nil
        }
    }

    /// The work of any result kind (−1 for nil). O(1).
    static func work(_ result: Outcome?) -> Int {
        switch result {
        case .solved(let witness)?, .trivial(let witness)?: witness.work
        case .unsolvable(let work, _)?: work
        case .undecided(let work)?: work
        case nil: -1
        }
    }

    /// The certificate of any result kind (nil for `undecided`). O(1).
    static func certificate(_ result: Outcome?) -> ProductRefutation? {
        switch result {
        case .solved(let witness)?, .trivial(let witness)?: witness.certificate
        case .unsolvable(_, let certificate)?: certificate
        default: nil
        }
    }

    /// The dead ends per constraint [c0, c1] of `certificate`. O(entries).
    static func deadEnds(_ certificate: ProductRefutation?) -> [Int] {
        var counts: [Int] = [0, 0]
        for entry in certificate?.entries ?? [] {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 2 { counts[constraint] += 1 }
        }
        return counts
    }

    /// The edit texts "k<n>-><v>" of `moves`, in order. O(moves).
    static func texts(_ moves: [Edit]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(Fx.editText(move)) }
        return result
    }

    /// The contrast text "k<n>-><v> <judgement>"; nil for no contrast. O(1).
    static func contrastText(_ contrast: SnowflakeFoundryContrast?) -> String? {
        guard let contrast else { return nil }
        return Fx.editText(contrast.move) + " " + contrast.reason.canonicalText
    }

    /// The rule of a six-digit line (each character one dial; a non-digit reads as −1). O(6).
    static func rule(_ line: String) -> Rule {
        var dials: [Int] = []
        for character in line { dials.append(character.wholeNumberValue ?? -1) }
        return Rule(dials: dials)
    }

    /// The search vector of `rule` over the free dials of `level`, ascending. O(6).
    static func values(_ level: Level, _ rule: Rule) -> [Int] {
        var result: [Int] = []
        for dial in level.freeDials { result.append(rule.dials[dial]) }
        return result
    }

    /// The level of `id` among `cases`; nil with a recorded issue when absent.
    static func find(_ id: String, in cases: [Case]) -> Case? {
        for item in cases where item.level.id == id { return item }
        Issue.record("no model level \(id)")
        return nil
    }

    /// The fields of a space-separated row.
    static func fields(_ row: String) -> [String] {
        row.split(separator: " ").map { String($0) }
    }

    /// The number of dials in which `a` and `b` differ. O(6).
    static func distance(_ a: Rule, _ b: Rule) -> Int {
        var count: Int = 0
        for index in 0..<min(a.dials.count, b.dials.count) where a.dials[index] != b.dials[index] { count += 1 }
        return count
    }

    /// Whether `moves` replayed from `start` under the level's puzzle reach `target`, recording the reached state.
    static func replays(_ level: Level, _ moves: [Edit], from start: Rule, to target: Rule,
                        sourceLocation: SourceLocation = #_sourceLocation) -> Bool {
        let reached: Rule? = PuzzleReplay.replayed(Puzzle(level: level), moves: moves, from: start)
        #expect(reached == target, "\(level.id) replay ends at \(reached?.line ?? "nil")",
                sourceLocation: sourceLocation)
        return reached == target
    }

    // MARK: - Test 1 (T-004)

    /// Contract test 1: the four data-only and twelve seeded fixtures equal the model's levels by full fingerprint.
    @Test func dataOnlyFixturesMatchTheModel() {
        var levels: [Level] = []
        do {
            levels.append(try Fx.cxPinned())
            levels.append(try Fx.cxShort())
            levels.append(try Fx.cxFlag())
            levels.append(try Fx.worst())
            for number in 1...12 { levels.append(try Fx.sf(number)) }
        } catch {
            Issue.record("data-only or seeded level refused: \(error)")
            return
        }
        #expect(levels.count == Self.fingerprints.count)
        for index in 0..<min(levels.count, Self.fingerprints.count) {
            #expect(levels[index].id + " " + levels[index].fingerprint == Self.fingerprints[index])
        }
        #expect(levels.first?.locked == [5])
        #expect(levels.first?.dials[5] == 2)
        #expect(levels.first?.certifiedImpossible == true)
        #expect(levels.count > 2 && levels[1].budget == 3 && !levels[1].certifiedImpossible)
        #expect(levels.count > 2 && levels[2].certifiedImpossible)
        #expect(Fx.sfID(1) == "r03-g24-sf-01")
        #expect(Fx.sfID(12) == "r03-g24-sf-12")
    }

    // MARK: - Tests part 1 (T-006)

    /// Contract test 2 (SC-001): on the 26, verdict, edits, solutions, work, certificate entries, dead ends per
    /// constraint, start, start judgement, target and contrast equal the row; entries = dead ends + solutions.
    @Test func modelTableHoldsOnEveryLevel() {
        let all: [Case] = Self.cases()
        #expect(all.count == 26)
        var works: Int = 0
        var solutions: Int = 0
        var reach: Int = 0
        var verifying: Int = 0
        for item in all {
            let row: Row = item.row
            let level: Level = item.level
            works += row.work
            solutions += row.solutions
            reach += row.reach
            if row.verifies { verifying += 1 }
            #expect(row.entries == row.deadEnds.reduce(0, +) + row.solutions, "\(row.id) entries")
            #expect(row.deadEnds.count == 2, "\(row.id) dead-end fields")
            #expect(level.budget == row.budget, "\(row.id) budget")
            #expect(level.certifiedImpossible == row.flagged, "\(row.id) flag")
            #expect(level.startRule.line == row.start, "\(row.id) start")
            #expect(Mould.physicalJudge(level, level.startRule).canonicalText == row.startJudgement,
                    "\(row.id) start judgement")
            #expect(Fixed.allRules(level).count == row.reach, "\(row.id) reach")
            #expect(Self.work(item.result) == row.work, "\(row.id) work")
            let certificate: ProductRefutation? = Self.certificate(item.result)
            #expect(certificate?.entries.count == row.entries, "\(row.id) entries")
            #expect(Self.deadEnds(certificate) == row.deadEnds, "\(row.id) dead ends")
            #expect((certificate?.solutions.count ?? -1) == row.solutions, "\(row.id) certificate solutions")
            switch item.result {
            case .solved(let witness)?:
                #expect(row.kind == "solved", "\(row.id) verdict")
                #expect(Self.texts(witness.moves) == row.edits, "\(row.id) edits")
                #expect(witness.solutionCount == row.solutions, "\(row.id) solutions")
                #expect(witness.target.line == row.target, "\(row.id) target")
                #expect(Self.contrastText(witness.contrast) == row.contrast, "\(row.id) contrast")
                #expect(witness.contradictsFlag == row.flagged, "\(row.id) contradicts flag")
                #expect(Self.replays(level, witness.moves, from: level.startRule, to: witness.target))
            case .unsolvable?:
                #expect(row.kind == "unsolvable", "\(row.id) verdict")
                #expect(row.edits.isEmpty && row.target == nil && row.contrast == nil && row.explored == nil)
                #expect(row.solutions == 0)
            default:
                Issue.record("\(row.id): \(String(describing: item.result))")
            }
        }
        #expect(works == 1_670)
        #expect(solutions == 628)
        #expect(reach == 10_620)
        #expect(verifying == 17)
    }

    /// Contract test 3: unsolvable sf-02, -07, -09; unique sf-10, -11, -12; several solutions on the other six.
    @Test func seededLevelsSplitThreeThreeSix() {
        var unsolvable: [String] = []
        var unique: [String] = []
        var several: [String] = []
        for number in 1...12 {
            let level: Level
            do {
                level = try Fx.sf(number)
            } catch {
                Issue.record("sf \(number): \(error)")
                continue
            }
            switch Self.solve(level) {
            case .unsolvable?: unsolvable.append(level.id)
            case .solved(let witness)?:
                if witness.isUnique { unique.append(level.id) } else { several.append(level.id) }
                #expect(witness.isUnique == (witness.solutionCount == 1))
            case let other: Issue.record("\(level.id): \(String(describing: other))")
            }
        }
        #expect(unsolvable == ["r03-g24-sf-02", "r03-g24-sf-07", "r03-g24-sf-09"])
        #expect(unique == ["r03-g24-sf-10", "r03-g24-sf-11", "r03-g24-sf-12"])
        #expect(several == ["r03-g24-sf-01", "r03-g24-sf-03", "r03-g24-sf-04", "r03-g24-sf-05", "r03-g24-sf-06",
                            "r03-g24-sf-08"])
        #expect(unsolvable.count == 3 && unique.count == 3 && several.count == 6)
    }

    /// Contract test 4 (SC-002): the solution count (0 when unsolvable) equals the plain count on the 26; 628 in all.
    @Test func solutionCountEqualsThePlainCount() {
        var total: Int = 0
        for item in Self.cases() {
            let plain: Int = Fx.plainCount(item.level)
            let counted: Int
            switch item.result {
            case .solved(let witness)?: counted = witness.solutionCount
            case .unsolvable?: counted = 0
            default: counted = -1
            }
            #expect(counted == plain, "\(item.row.id) solver \(counted) plain \(plain)")
            #expect(plain == item.row.solutions, "\(item.row.id) plain count")
            total += plain
        }
        #expect(total == 628)
    }

    /// Contract test 5 (clarify Q14; FR-003; SC-001): on the 19 solvable levels the breadth-first oracle gives the
    /// witness's edit count and the same target, with the stated discovered counts. Equal targets are asserted for
    /// these 19 levels only (FR-003); on the 7 unsolvable levels the oracle finds no target.
    @Test func editCountEqualsTheBreadthFirstDistance() {
        var solvable: [String] = []
        for item in Self.cases() {
            let found: (length: Int, target: Rule, explored: Int)? = Fx.breadthFirst(item.level)
            guard let witness = Self.witness(item.result) else {
                #expect(found == nil, "\(item.row.id) oracle on an unsolvable level")
                continue
            }
            let explored: Int = found?.explored ?? -1
            solvable.append(item.row.id + " " + String(explored))
            #expect(found?.length == witness.moveCount, "\(item.row.id) length")
            #expect(found?.target == witness.target, "\(item.row.id) target")
            #expect(found?.explored == item.row.explored, "\(item.row.id) explored")
        }
        #expect(solvable == Self.breadthFirstExplored)
        #expect(solvable.count == 19)
    }

    /// Contract test 7 (cannot-fire row 8; FR-004): every witness edits free dials in ascending order, each once,
    /// none locked, each listed at its rule, and `PuzzleReplay.replayed` from the start ends at the target.
    @Test func witnessesEditFreeDialsOnceAndReplay() {
        var witnesses: Int = 0
        for item in Self.cases() {
            guard let witness = Self.witness(item.result) else { continue }
            witnesses += 1
            let level: Level = item.level
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(witness.moveCount == witness.moves.count)
            #expect(witness.moveCount == witness.changedEntries, "\(level.id) changed entries")
            #expect(Self.distance(level.startRule, witness.target) == witness.moveCount, "\(level.id) distance")
            var previous: Int = -1
            var state: Rule = level.startRule
            for move in witness.moves {
                #expect(move.dial > previous, "\(level.id) ascending")
                #expect(level.freeDials.contains(move.dial), "\(level.id) free dial \(move.dial)")
                #expect(!level.locked.contains(move.dial), "\(level.id) locked dial \(move.dial)")
                #expect(move.value == witness.target.dials[move.dial], "\(level.id) value")
                #expect(puzzle.moves(in: state).contains(move), "\(level.id) listed \(Fx.editText(move))")
                previous = move.dial
                if let next = puzzle.apply(move, to: state) { state = next }
            }
            #expect(state == witness.target, "\(level.id) applied")
            #expect(Self.replays(level, witness.moves, from: level.startRule, to: witness.target))
        }
        #expect(witnesses == 19)
    }

    /// Contract test 8 (User Story 1 scenario 1): fx-small from `100220` (`missing:1.-2`) is solved at `112021` by
    /// k2→1, k3→2, k4→0, k6→1; 1 solution, work 25, 17 entries (10, 6); the edits replayed reach the target.
    @Test func fxSmallIsSolvedInFourEdits() {
        let level: Level
        do {
            level = try Fixed.fxSmall()
        } catch {
            Issue.record("fx-small: \(error)")
            return
        }
        #expect(level.startRule.line == "100220")
        #expect(Mould.physicalJudge(level, level.startRule).canonicalText == "missing:1.-2")
        guard case .solved(let witness)? = Self.solve(level) else {
            Issue.record("fx-small not solved")
            return
        }
        #expect(witness.target.line == "112021")
        #expect(Self.texts(witness.moves) == ["k2->1", "k3->2", "k4->0", "k6->1"])
        #expect(witness.moveCount == 4 && witness.changedEntries == 4)
        #expect(witness.solutionCount == 1 && witness.isUnique)
        #expect(witness.work == 25)
        #expect(witness.certificate?.entries.count == 17)
        #expect(Self.deadEnds(witness.certificate) == [10, 6])
        #expect(!witness.contradictsFlag)
        #expect(Self.replays(level, witness.moves, from: level.startRule, to: Self.rule("112021")))
    }

    /// Contract test 9 (User Story 1 scenario 2): tight keeps `110220` (k6→0 from `110222`) although `111220`
    /// solves too, two edits away; 2 solutions, work 37.
    @Test func tightKeepsTheNearerOfTwoSolutions() {
        let level: Level
        do {
            level = try Fixed.tight()
        } catch {
            Issue.record("tight: \(error)")
            return
        }
        #expect(level.startRule.line == "110222")
        guard case .solved(let witness)? = Self.solve(level) else {
            Issue.record("tight not solved")
            return
        }
        #expect(witness.target.line == "110220")
        #expect(Self.texts(witness.moves) == ["k6->0"])
        #expect(witness.solutionCount == 2 && !witness.isUnique)
        #expect(witness.work == 37)
        let other: Rule = Self.rule("111220")
        #expect(Mould.physicalJudge(level, other) == .solved)
        #expect(Self.distance(level.startRule, other) == 2)
        #expect(Self.distance(level.startRule, witness.target) == 1)
        var solved: [String] = []
        for setting in witness.certificate?.solutions ?? [] {
            solved.append(Mould.rule(level, values: setting)?.line ?? "nil")
        }
        #expect(solved == ["110220", "111220"])
        #expect(Self.replays(level, witness.moves, from: level.startRule, to: Self.rule("110220")))
    }

    /// Contract test 10 (User Story 1 scenario 3): locked from `100102` is `trivial` (0 edits, work 13, contrast
    /// k3→1 `excess:0.3`) and keeps the whole search; from `100202` it is solved by k4→1 (work 13), the edit
    /// played.
    @Test func trivialStartsKeepTheWholeSearch() {
        let level: Level
        do {
            level = try Fixed.locked()
        } catch {
            Issue.record("locked: \(error)")
            return
        }
        let whole: Outcome? = Self.solve(level)
        guard case .trivial(let trivial)? = Self.solve(level, start: Self.rule("100102")) else {
            Issue.record("locked from 100102 not trivial")
            return
        }
        #expect(trivial.moves.isEmpty && trivial.moveCount == 0 && trivial.changedEntries == 0)
        #expect(trivial.target.line == "100102")
        #expect(trivial.work == 13)
        #expect(trivial.solutionCount == 1)
        #expect(Self.contrastText(trivial.contrast) == "k3->1 excess:0.3")
        #expect(trivial.certificate != nil)
        #expect(trivial.certificate == Self.certificate(whole))
        guard case .solved(let witness)? = Self.solve(level, start: Self.rule("100202")) else {
            Issue.record("locked from 100202 not solved")
            return
        }
        #expect(Self.texts(witness.moves) == ["k4->1"])
        #expect(witness.target.line == "100102")
        #expect(witness.work == 13)
        #expect(Self.replays(level, witness.moves, from: Self.rule("100202"), to: Self.rule("100102")))
    }

    // MARK: - Tests part 2 (T-010)

    /// Contract test 16 (SC-003, FR-005; User Story 2 scenario 1): 51 boundaries: on the 25 levels with work W > 1,
    /// budget W − 1 gives `undecided(work: W − 1)` and budget W the default result; cx-reach (W = 1) is decided
    /// `unsolvable(work: 1)` at budget 1.
    @Test func budgetBoundaries() {
        var boundaries: Int = 0
        for item in Self.cases() {
            let full: Int = item.row.work
            #expect(Self.work(item.result) == full, "\(item.row.id) default work")
            if full > 1 {
                #expect(Self.solve(item.level, budget: full - 1) == .undecided(work: full - 1), "\(item.row.id) W-1")
                boundaries += 1
            } else {
                #expect(item.row.id == "r03-g24-cx-reach")
                if case .unsolvable(let work, _)? = Self.solve(item.level, budget: 1) {
                    #expect(work == 1)
                } else {
                    Issue.record("\(item.row.id) at budget 1 not unsolvable")
                }
            }
            #expect(Self.solve(item.level, budget: full) == item.result, "\(item.row.id) W")
            boundaries += 1
        }
        if let fxSmall = Self.model().first?.level {
            #expect(Self.solve(fxSmall, budget: 24) == .undecided(work: 24))
            #expect(Self.work(Self.solve(fxSmall, budget: 25)) == 25)
        }
        #expect(boundaries == 51)
    }

    /// Contract test 17 (cannot-fire row 4; clarify Q13): the constants, the node bound 1,093 computed in a loop and
    /// below the default budget; fx-small without a budget equals fx-small at 2,000 (work 25); worst decided at the
    /// default with work 898; every model level decided at the default.
    @Test func defaultBudgetDecidesEveryLevel() {
        #expect(Solver.defaultBudget == 2_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.maxBudget != Level.maxBudget)
        #expect(Level.maxBudget == 40)
        #expect(Solver.certificateLimit == 65_536)
        var bound: Int = 1
        var layer: Int = 1
        for _ in 0..<Level.dialCount {
            layer *= Level.dialValues
            bound += layer
        }
        #expect(bound == 1_093)
        #expect(bound < Solver.defaultBudget)
        var defaulted: Outcome?
        var fxSmall: Level?
        var worst: Level?
        do {
            fxSmall = try Fixed.fxSmall()
            worst = try Fx.worst()
            if let fxSmall { defaulted = try Solver.solve(fxSmall) }
        } catch {
            Issue.record("default budget: \(error)")
        }
        if let fxSmall {
            #expect(defaulted == Self.solve(fxSmall, budget: 2_000))
            #expect(Self.work(defaulted) == 25)
        }
        if let worst {
            let result: Outcome? = Self.solve(worst)
            if case .solved(let witness)? = result {
                #expect(witness.work == 898)
                #expect(witness.work <= bound)
                #expect(witness.solutionCount == 486)
            } else {
                Issue.record("worst not solved: \(String(describing: result))")
            }
        }
        for item in Self.cases() {
            if case .undecided? = item.result { Issue.record("\(item.row.id) undecided at the default") }
            #expect(Self.work(item.result) <= Fx.wholeTree(item.level), "\(item.row.id) within the tree")
        }
    }

    /// Contract test 18 (FR-011, SC-003; User Story 2 scenario 2): the 9 refused requests (budget before board) and
    /// the 3 accepted ones of spec §Model predictions; every refusal carries the reason code `r3-g24.solver`.
    @Test func refusalsCarryTheSolverReason() {
        let fxSmall: Level
        let locked: Level
        do {
            fxSmall = try Fixed.fxSmall()
            locked = try Fixed.locked()
        } catch {
            Issue.record("levels: \(error)")
            return
        }
        let fiveDials: Rule = Rule(dials: [1, 0, 0, 2, 2])
        let refused: [(level: Level, start: Rule?, budget: Int, error: SnowflakeFoundrySolverError)] = [
            (level: fxSmall, start: nil, budget: 0, error: .budget(0)),
            (level: fxSmall, start: nil, budget: 100_000_001, error: .budget(100_000_001)),
            (level: fxSmall, start: fiveDials, budget: 0, error: .budget(0)),
            (level: fxSmall, start: fiveDials, budget: 2_000, error: .start("board")),
            (level: fxSmall, start: Rule(dials: [1, 0, 0, 2, 2, 0, 0]), budget: 2_000, error: .start("board")),
            (level: fxSmall, start: Rule(dials: [3, 0, 0, 2, 2, 0]), budget: 2_000, error: .start("board")),
            (level: fxSmall, start: Rule(dials: [-1, 0, 0, 2, 2, 0]), budget: 2_000, error: .start("board")),
            (level: locked, start: Self.rule("001202"), budget: 2_000, error: .start("board")),
            (level: locked, start: Self.rule("111202"), budget: 2_000, error: .start("board")),
        ]
        var count: Int = 0
        for request in refused {
            let error: SnowflakeFoundrySolverError? = Self.refusal(request.level, start: request.start,
                                                                    budget: request.budget)
            #expect(error == request.error, "\(request.level.id) \(request.start?.line ?? "-") \(request.budget)")
            #expect(error?.reasonCode == "r3-g24.solver")
            if error != nil { count += 1 }
        }
        #expect(count == 9)
        if case .solved(let witness)? = Self.solve(locked, start: Self.rule("100202")) {
            #expect(Self.texts(witness.moves) == ["k4->1"])
            #expect(Self.replays(locked, witness.moves, from: Self.rule("100202"), to: witness.target))
        } else {
            Issue.record("locked from 100202 not solved")
        }
        #expect(Self.solve(fxSmall, budget: 1) == .undecided(work: 1))
        if case .solved(let witness)? = Self.solve(fxSmall, budget: 100_000_000) {
            #expect(witness.work == 25)
        } else {
            Issue.record("fx-small at 100,000,000 not solved")
        }
    }

    /// Contract test 19 (FR-007): every start and target of the 26 and every rule over their free dials is a board;
    /// `100202` on locked is a board; the 6 non-board starts of the refusal test are not.
    @Test func boardRuleAcceptsBoardsAndRefusesTheRest() {
        var rules: Int = 0
        for item in Self.cases() {
            let puzzle: Puzzle = Puzzle(level: item.level)
            #expect(puzzle.isBoard(item.level.startRule), "\(item.row.id) start")
            if let witness = Self.witness(item.result) {
                #expect(puzzle.isBoard(witness.target), "\(item.row.id) target")
            }
            for rule in Fixed.allRules(item.level) where puzzle.isBoard(rule) { rules += 1 }
        }
        #expect(rules == 10_620)
        do {
            let fxSmall: Puzzle = Puzzle(level: try Fixed.fxSmall())
            let locked: Puzzle = Puzzle(level: try Fixed.locked())
            var boards: Int = 0
            for rule in Fixed.allRules(fxSmall.level) where fxSmall.isBoard(rule) { boards += 1 }
            #expect(boards == 729)
            #expect(locked.isBoard(Self.rule("100202")))
            #expect(!fxSmall.isBoard(Rule(dials: [1, 0, 0, 2, 2])))
            #expect(!fxSmall.isBoard(Rule(dials: [1, 0, 0, 2, 2, 0, 0])))
            #expect(!fxSmall.isBoard(Rule(dials: [3, 0, 0, 2, 2, 0])))
            #expect(!fxSmall.isBoard(Rule(dials: [-1, 0, 0, 2, 2, 0])))
            #expect(!locked.isBoard(Self.rule("001202")))
            #expect(!locked.isBoard(Self.rule("111202")))
        } catch {
            Issue.record("levels: \(error)")
        }
    }

    /// Contract test 20 (FR-002): the search sizes equal `domainSizes` (1 … 6 entries of 3); work = 1 + 3 · L, L the
    /// live proper prefixes counted here with `firstViolation`, and work ≤ `wholeTree` ≤ 1,093 on the 26.
    @Test func workNeverExceedsTheNodeBound() {
        for item in Self.cases() {
            let level: Level = item.level
            guard let searched = Self.searched(level) else { continue }
            #expect(searched.sizes == Mould.domainSizes(level), "\(item.row.id) sizes")
            #expect(searched.sizes.count >= 1 && searched.sizes.count <= 6)
            for size in searched.sizes { #expect(size == 3) }
            #expect(searched.result == item.result, "\(item.row.id) searched equals solve")
            let free: Int = level.freeDials.count
            var frontier: [[Int]] = [[]]
            var live: Int = 0
            for _ in 0..<free {
                var next: [[Int]] = []
                for prefix in frontier where Mould.firstViolation(level, prefix: prefix) == nil {
                    live += 1
                    for value in 0..<Level.dialValues { next.append(prefix + [value]) }
                }
                frontier = next
            }
            let work: Int = Self.work(item.result)
            #expect(work == 1 + 3 * live, "\(item.row.id) work \(work) live \(live)")
            #expect(work <= Fx.wholeTree(level))
            #expect(Fx.wholeTree(level) <= 1_093)
        }
    }

    /// Contract test 21 (cannot-fire row 6, with test 27): on all 10,620 full vectors of the 26, `firstViolation` is
    /// nil exactly when `physicalJudge` is solved, 0 for missing and 1 for excess, and the plain judgement text equals
    /// the canonical text. One vector at a time; disagreements counted per level.
    @Test func fullVectorJudgementAgreesWithThePhysicalJudge() {
        var vectors: Int = 0
        for item in Self.model() {
            let level: Level = item.level
            var disagreements: Int = 0
            for rule in Fixed.allRules(level) {
                vectors += 1
                let violation: Int? = Mould.firstViolation(level, prefix: Self.values(level, rule))
                let judgement: SnowflakeFoundryJudgement = Mould.physicalJudge(level, rule)
                let expected: Int?
                switch judgement {
                case .solved: expected = nil
                case .missing: expected = 0
                case .excess: expected = 1
                case .impossible: expected = -1
                }
                if violation != expected { disagreements += 1 }
                if Plain.judgeText(level, rule.dials) != judgement.canonicalText { disagreements += 1 }
            }
            #expect(disagreements == 0, "\(level.id) disagreements")
        }
        #expect(vectors == 10_620)
    }

    /// Contract test 22 (User Story 2 scenario 3): on all 5,297 proper prefixes of the 26, every refuted prefix has no
    /// solving completion in the plain list; 0 disagreements.
    @Test func prefixJudgementIsSoundOnEveryProperPrefix() {
        var prefixes: Int = 0
        var disagreements: Int = 0
        for item in Self.model() {
            let level: Level = item.level
            var solving: [[Int]] = []
            for rule in Fixed.allRules(level) where Plain.judgeText(level, rule.dials) == "solved" {
                solving.append(Self.values(level, rule))
            }
            var layer: [[Int]] = [[]]
            for _ in 0..<level.freeDials.count {
                var next: [[Int]] = []
                for prefix in layer {
                    prefixes += 1
                    if Mould.firstViolation(level, prefix: prefix) != nil {
                        for setting in solving where Array(setting.prefix(prefix.count)) == prefix {
                            disagreements += 1
                            Issue.record("\(level.id) prefix \(prefix) refuted but \(setting) solves")
                        }
                    }
                    for value in 0..<Level.dialValues { next.append(prefix + [value]) }
                }
                layer = next
            }
        }
        #expect(prefixes == 5_297)
        #expect(disagreements == 0)
    }

    /// Contract test 23 (cannot-fire row 1): on the 26 at the default budget the shared step's raw outcome is non-nil
    /// and finished, and keeps a best exactly when the solution count is above 0.
    @Test func sharedSearchNeverRefusesBeyondTheBudget() {
        for item in Self.model() {
            guard let searched = Self.searched(item.level) else { continue }
            guard let outcome = searched.outcome else {
                Issue.record("\(item.row.id) shared outcome nil")
                continue
            }
            #expect(outcome.search.finished, "\(item.row.id) finished")
            #expect(outcome.search.solutionCount == item.row.solutions, "\(item.row.id) solutions")
            #expect((outcome.best != nil) == (outcome.search.solutionCount > 0), "\(item.row.id) best")
            #expect((outcome.steps != nil) == (outcome.best != nil), "\(item.row.id) steps")
        }
    }

    /// Contract test 26 (cannot-fire row 5): no default result of the 26 is `trivial`, and no start judges solved.
    @Test func levelStartsAreNeverTrivial() {
        for item in Self.cases() {
            if case .trivial? = item.result { Issue.record("\(item.row.id) trivial from its own start") }
            #expect(Mould.physicalJudge(item.level, item.level.startRule) != .solved, "\(item.row.id) start")
        }
    }

    /// Contract test 27 (cannot-fire row 6): the 19 targets judge solved, physically and by the plain evaluation.
    @Test func everyTargetIsSolvedPhysically() {
        var targets: Int = 0
        for item in Self.cases() {
            guard let witness = Self.witness(item.result) else { continue }
            targets += 1
            #expect(Mould.physicalJudge(item.level, witness.target) == .solved, "\(item.row.id) target")
            #expect(Plain.judgeText(item.level, witness.target.dials) == "solved", "\(item.row.id) plain")
        }
        #expect(targets == 19)
    }

    // MARK: - Tests part 3 (T-011)

    /// Contract test 6 (cannot-fire row 2): a walk with no goal ends `exhausted(3^F)` on each of the 26; 10,620
    /// rules in all (13 levels of 729, 11 of 81, 1 of 243, 1 of 9).
    @Test func everyRuleIsReachable() {
        var total: Int = 0
        var bySize: [Int: Int] = [:]
        for item in Self.model() {
            var expected: Int = 1
            for _ in item.level.freeDials { expected *= Level.dialValues }
            #expect(expected == item.row.reach, "\(item.row.id) reach")
            do {
                let outcome: ShortestPathOutcome<Puzzle> = try PuzzleShortestPath.search(
                    Puzzle(level: item.level), from: item.level.startRule, budget: 1_093, isGoal: { _ in false })
                if case .exhausted(let explored) = outcome {
                    #expect(explored == expected, "\(item.row.id) explored")
                    total += explored
                } else {
                    Issue.record("\(item.row.id) walk: \(outcome)")
                }
            } catch {
                Issue.record("\(item.row.id) walk refused: \(error)")
            }
            bySize[expected, default: 0] += 1
        }
        #expect(total == 10_620)
        #expect(bySize[729] == 13 && bySize[81] == 11 && bySize[243] == 1 && bySize[9] == 1)
    }

    /// Contract test 11 (User Story 3 scenario 1): the honest impossible levels are `unsolvable` with the stated work
    /// and certificate (cx-reach: the root alone, constraint 0); each certificate checks to 0 by the shared checker
    /// with the level's constraint form.
    @Test func honestImpossibleLevelsAreUnsolvable() {
        let all: [Case] = Self.cases()
        for line in Self.impossibleRows {
            let parts: [String] = Self.fields(line)
            guard parts.count == 5, let item = Self.find(parts[0], in: all) else { continue }
            guard case .unsolvable(let work, let certificate)? = item.result else {
                Issue.record("\(parts[0]) not unsolvable")
                continue
            }
            #expect(String(work) == parts[1], "\(parts[0]) work")
            #expect(String(certificate?.entries.count ?? -1) == parts[2], "\(parts[0]) entries")
            #expect(Self.deadEnds(certificate) == [Int(parts[3]) ?? -1, Int(parts[4]) ?? -1], "\(parts[0]) dead ends")
            if let certificate {
                let level: Level = item.level
                do {
                    let proven: Int = try RefutationChecker.verify(
                        certificate,
                        violates: { Mould.violates(level, prefix: $0, constraint: $1) },
                        solves: { Mould.rule(level, values: $0).map { Mould.physicalJudge(level, $0) == .solved }
                            ?? false })
                    #expect(proven == 0, "\(parts[0]) proven")
                } catch {
                    Issue.record("\(parts[0]) certificate refused: \(error)")
                }
            }
            if parts[0] == "r03-g24-cx-reach" {
                #expect(certificate?.entries == [.deadEnd(prefix: [], constraint: 0)])
            }
        }
    }

    /// Contract test 12 (counterexample 1): cx-twins is `unsolvable(work: 25)` with 17 entries, while the plain
    /// count judges all 729 rules to say 0.
    @Test func counterexampleOneTwinsNeedACertificate() {
        let level: Level
        do {
            level = try Fixed.cxTwins()
        } catch {
            Issue.record("cx-twins: \(error)")
            return
        }
        guard case .unsolvable(let work, let certificate)? = Self.solve(level) else {
            Issue.record("cx-twins not unsolvable")
            return
        }
        #expect(work == 25)
        #expect(certificate?.entries.count == 17)
        #expect(Self.deadEnds(certificate) == [8, 9])
        #expect(Fixed.allRules(level).count == 729)
        #expect(Fx.plainCount(level) == 0)
    }

    /// Contract test 13 (counterexample 2): cx-short is `solved` with fx-small's 4 edits (work 25) though its budget
    /// is 3; at search budget 24 `undecided(work: 24)`, at 25 `solved`. The play side is replay test 8.
    @Test func counterexampleTwoWitnessFitsTheSearchNotTheLevel() {
        let short: Level
        let fxSmall: Level
        do {
            short = try Fx.cxShort()
            fxSmall = try Fixed.fxSmall()
        } catch {
            Issue.record("levels: \(error)")
            return
        }
        guard case .solved(let witness)? = Self.solve(short), case .solved(let original)? = Self.solve(fxSmall) else {
            Issue.record("cx-short or fx-small not solved")
            return
        }
        #expect(witness.moves == original.moves)
        #expect(Self.texts(witness.moves) == ["k2->1", "k3->2", "k4->0", "k6->1"])
        #expect(witness.work == 25)
        #expect(short.budget == 3)
        #expect(witness.moveCount > short.budget)
        #expect(Self.solve(short, budget: 24) == .undecided(work: 24))
        #expect(Self.solve(short, budget: 25) == .solved(witness))
        #expect(Self.replays(short, witness.moves, from: short.startRule, to: Self.rule("112021")))
    }

    /// Contract test 14 (counterexample 3): tight (no lock) is solved by k6→0 (work 37, 2 solutions); cx-pinned is
    /// `unsolvable(work: 19)` with 13 entries (8, 5) over 243 rules, refuses the start `110220` as no board though it
    /// judges solved, and its play refuses k6→0 with `lockedDial`.
    @Test func counterexampleThreeALockedDialIsNoVariable() {
        let tight: Level
        let pinned: Level
        do {
            tight = try Fixed.tight()
            pinned = try Fx.cxPinned()
        } catch {
            Issue.record("levels: \(error)")
            return
        }
        if case .solved(let witness)? = Self.solve(tight) {
            #expect(Self.texts(witness.moves) == ["k6->0"])
            #expect(witness.work == 37 && witness.solutionCount == 2)
            #expect(Self.replays(tight, witness.moves, from: tight.startRule, to: Self.rule("110220")))
        } else {
            Issue.record("tight not solved")
        }
        guard case .unsolvable(let work, let certificate)? = Self.solve(pinned) else {
            Issue.record("cx-pinned not unsolvable")
            return
        }
        #expect(work == 19)
        #expect(certificate?.entries.count == 13)
        #expect(Self.deadEnds(certificate) == [8, 5])
        #expect(Fixed.allRules(pinned).count == 243)
        #expect(certificate?.domainSizes == [3, 3, 3, 3, 3])
        let solving: Rule = Self.rule("110220")
        #expect(Self.refusal(pinned, start: solving, budget: Solver.defaultBudget) == .start("board"))
        #expect(Mould.physicalJudge(pinned, solving) == .solved)
        var play: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: pinned)
        switch play.apply(.set(dial: "k6", value: 0, tick: 1)) {
        case .success(let outcome): Issue.record("k6->0 accepted: \(outcome)")
        case .failure(let rejection): #expect(rejection.reason == .lockedDial)
        }
        #expect(play.rule == pinned.startRule && play.edits == 0)
    }

    /// Contract test 15 (counterexample 3, its opposite): cx-flag is solved in 2 edits with `contradictsFlag`, the
    /// edits played; a search written here through the shared overload, judging full vectors with `judge` instead of
    /// `physicalJudge`, finds 0 solutions (the physical form finds the one).
    @Test func counterexampleFlagIsContradicted() {
        let level: Level
        do {
            level = try Fx.cxFlag()
        } catch {
            Issue.record("cx-flag: \(error)")
            return
        }
        guard case .solved(let witness)? = Self.solve(level) else {
            Issue.record("cx-flag not solved")
            return
        }
        #expect(Self.texts(witness.moves) == ["k3->0", "k4->1"])
        #expect(witness.contradictsFlag)
        #expect(Self.replays(level, witness.moves, from: level.startRule, to: Self.rule("100102")))
        #expect(Mould.physicalJudge(level, witness.target) == .solved)
        #expect(Mould.judge(level, witness.target) == .impossible)
        let free: Int = level.freeDials.count
        let start: [Int] = Self.values(level, level.startRule)
        var judged: CheapestDialOutcome?
        var physical: CheapestDialOutcome?
        do {
            judged = try CheapestDialSearch.run(
                sizes: Mould.domainSizes(level), start: start, budget: Solver.defaultBudget,
                keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    guard prefix.count == free else { return nil }
                    guard let rule = Mould.rule(level, values: prefix) else { return 0 }
                    return Mould.judge(level, rule) == .solved ? nil : 0
                })
            physical = try CheapestDialSearch.run(
                sizes: Mould.domainSizes(level), start: start, budget: Solver.defaultBudget,
                keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    guard prefix.count == free else { return nil }
                    guard let rule = Mould.rule(level, values: prefix) else { return 0 }
                    return Mould.physicalJudge(level, rule) == .solved ? nil : 0
                })
        } catch {
            Issue.record("shared search refused: \(error)")
        }
        #expect(judged?.search.finished == true)
        #expect(judged?.search.solutionCount == 0)
        #expect(judged != nil && judged?.best == nil)
        #expect(physical?.search.solutionCount == 1)
        #expect(physical?.best == Self.values(level, witness.target))
    }

    /// Contract test 24 (cannot-fire row 3): every finished search of the 26 keeps its certificate; 3^6 = 729 entries
    /// at most, below `certificateLimit` (computed from the public constants).
    @Test func certificatesAreAlwaysKept() {
        var most: Int = 1
        for _ in 0..<Level.dialCount { most *= Level.dialValues }
        #expect(most == 729)
        #expect(most < Solver.certificateLimit)
        for item in Self.cases() {
            let certificate: ProductRefutation? = Self.certificate(item.result)
            #expect(certificate != nil, "\(item.row.id) certificate kept")
            #expect((certificate?.entries.count ?? Int.max) <= most, "\(item.row.id) entries")
            guard let searched = Self.searched(item.level) else { continue }
            #expect(searched.outcome?.search.finished == true, "\(item.row.id) finished")
            #expect(searched.outcome?.search.refutation == certificate, "\(item.row.id) same certificate")
        }
    }

    /// Contract test 25 (cannot-fire row 10): every kept entry holds at most F values (a solution exactly F), each
    /// 0 … 2; every dead end carries constraint 0 or 1; the certificate's sizes are the level's domain sizes.
    @Test func certificateEntriesStayInsideTheDomains() {
        for item in Self.cases() {
            guard let certificate = Self.certificate(item.result) else {
                Issue.record("\(item.row.id) no certificate")
                continue
            }
            let free: Int = item.level.freeDials.count
            #expect(certificate.domainSizes == Mould.domainSizes(item.level), "\(item.row.id) sizes")
            var outside: Int = 0
            for entry in certificate.entries {
                switch entry {
                case .deadEnd(let prefix, let constraint):
                    if prefix.count > free || constraint < 0 || constraint > 1 { outside += 1 }
                    for value in prefix where value < 0 || value >= Level.dialValues { outside += 1 }
                case .solution(let setting):
                    if setting.count != free { outside += 1 }
                    for value in setting where value < 0 || value >= Level.dialValues { outside += 1 }
                }
            }
            #expect(outside == 0, "\(item.row.id) entries outside the domains")
        }
    }

    // MARK: - Tests part 4 (T-014)

    /// Contract test 28 (FR-008; User Story 4 scenario 1): on the 19 solvable levels the contrast is the first move of
    /// `moves(in: target)` (the first free dial at its lowest other value) with `physicalJudge` of the edited rule,
    /// neither solved nor impossible, and its text equals the row.
    @Test func everyContrastEqualsItsRow() {
        var contrasts: Int = 0
        var named: [String: String] = [:]
        for item in Self.cases() {
            guard let witness = Self.witness(item.result) else { continue }
            let level: Level = item.level
            let puzzle: Puzzle = Puzzle(level: level)
            guard let contrast = witness.contrast else {
                Issue.record("\(item.row.id) no contrast")
                continue
            }
            contrasts += 1
            let first: Edit? = puzzle.moves(in: witness.target).first
            #expect(contrast.move == first, "\(item.row.id) first listed move")
            if let free = level.freeDials.first {
                let lowest: Int = witness.target.dials[free] == 0 ? 1 : 0
                #expect(contrast.move == Edit(dial: free, value: lowest), "\(item.row.id) first free dial")
            }
            if let rule = puzzle.apply(contrast.move, to: witness.target) {
                #expect(contrast.reason == Mould.physicalJudge(level, rule), "\(item.row.id) reason")
            } else {
                Issue.record("\(item.row.id) contrast move not applicable")
            }
            #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(item.row.id) reason kind")
            #expect(Self.contrastText(contrast) == item.row.contrast, "\(item.row.id) text")
            #expect(Solver.contrast(level, target: witness.target) == contrast, "\(item.row.id) internal contrast")
            named[item.row.id] = Self.contrastText(contrast)
        }
        #expect(contrasts == 19)
        #expect(named["r03-g24-fx-small"] == "k1->0 missing:1.-3")
        #expect(named["r03-g24-locked"] == "k3->1 excess:0.3")
        #expect(named["r03-g24-worst"] == "k1->1 excess:0.-1")
    }
}
