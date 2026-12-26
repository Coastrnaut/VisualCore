// GeodeLocksmithSolverTests — feature R03-G25-02 T-R03G2502-004, -006, -010, -011, -014 (agent C;
// contracts/solver.md §Tests, data-model.md §Test fixtures and §Model rows; spec §Model predictions, §Seeded small
// levels, §Refusals, §Unit cost against ring-and-line cost, §Counterexamples). The shared fixture API of the solver
// and replay suites (the file-scope `GeodeLocksmithModelRow` with the frozen line format of analyze A2, the internal
// `GeodeLocksmithSolverFixtures`) and the 30 tests of `GeodeLocksmithSolverTests`: the model table on the 26 model
// levels, the plain count, the breadth-first oracle, the reach, the board rule, the budget boundaries and refusals,
// the node bound, the full-vector and prefix sweeps, the certificates, the counterexamples, the unit-cost contrast,
// the offset line and the contrasts.
//
// Every expected value is copied from the g2502 model's output as the spec and data-model.md record it (prediction
// digest `b0d6decd…`); none is re-derived here. A first-run difference is traced against the model's data, never
// re-pinned. Deterministic: no seed, clock or random source at run time; loops, not nested literals; every throwing
// call inside a do-catch with a plain `catch` that records an issue.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// One row of spec §Model predictions and the model's solver table, parsed from one `;`-separated line.
struct GeodeLocksmithModelRow: Sendable {
    /// The full level id.
    let id: String
    /// "solved" or "unsolvable" (from the level's start).
    let kind: String
    /// "cut±", "shift±", "g<k>±" in the shared steps' order; [] unsolvable (written `-`).
    let edits: [String]
    /// The level's edit budget.
    let budget: Int
    /// Changed entries (0 when unsolvable).
    let changed: Int
    /// The solving states over the free coordinates.
    let solutions: Int
    /// The visited search nodes.
    let work: Int
    /// The certificate entries.
    let entries: Int
    /// The dead ends per constraint [c0, c1] (written `c0,c1`).
    let deadEnds: [Int]
    /// The start state line.
    let start: String
    /// The canonical text of the start's physical judgement.
    let startJudgement: String
    /// The target state line; nil when unsolvable.
    let target: String?
    /// "<edit> <judgement>"; nil when unsolvable.
    let contrast: String?
    /// The breadth-first states discovered up to the target; nil when unsolvable.
    let explored: Int?
    /// 6 · (2R + 1) · 6^free states over the free coordinates.
    let reach: Int
    /// `GeodeLocksmithReplay.verify` of the witness (false when unsolvable).
    let verifies: Bool
    /// The level's `certifiedImpossible` flag.
    let flagged: Bool

    /// The row of `line`; nil unless the line has 17 fields and every number parses. Cost: O(line). Deterministic.
    init?(line: String) {
        let parts: [String] = line.split(separator: ";", omittingEmptySubsequences: false).map { String($0) }
        guard parts.count == 17 else { return nil }
        guard let budget = Int(parts[3]), let changed = Int(parts[4]), let solutions = Int(parts[5]),
              let work = Int(parts[6]), let entries = Int(parts[7]), let reach = Int(parts[14]) else { return nil }
        var dead: [Int] = []
        for piece in parts[8].split(separator: ",") {
            guard let value = Int(piece) else { return nil }
            dead.append(value)
        }
        var explored: Int?
        if parts[13] != "-" {
            guard let value = Int(parts[13]) else { return nil }
            explored = value
        }
        id = parts[0]
        kind = parts[1]
        edits = parts[2] == "-" ? [] : parts[2].split(separator: ",").map { String($0) }
        self.budget = budget
        self.changed = changed
        self.solutions = solutions
        self.work = work
        self.entries = entries
        deadEnds = dead
        start = parts[9]
        startJudgement = parts[10]
        target = parts[11] == "-" ? nil : parts[11]
        contrast = parts[12] == "-" ? nil : parts[12]
        self.explored = explored
        self.reach = reach
        verifies = parts[15] == "true"
        flagged = parts[16] == "true"
    }
}

/// The data-only and seeded levels, the model table and the test oracles of the solver tests.
enum GeodeLocksmithSolverFixtures {
    typealias Level = GeodeLocksmithLevel
    typealias E = GeodeLocksmithError
    typealias F = GeodeLocksmithFixtures

    /// r03-g25-cx-pinned: locked's data with both rings locked, flagged (`74f00464…`).
    static func cxPinned() throws(E) -> Level {
        try F.level("cx-pinned", rings: 2, crystals: "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2", start: "00/2/0",
                    locked: [0, 1], target: "2.-2 1.-1 -2.2 0.2", budget: 5, certified: true)
    }

    /// r03-g25-cx-short: fx-small's data with budget 3 (`b249cc15…`).
    static func cxShort() throws(E) -> Level {
        try F.level("cx-short", rings: 2, crystals: "2.-2 0.-1 1.-1 2.0 -2.1", start: "51/1/1",
                    target: "2.-1 -2.0 -1.0 -1.1", budget: 3)
    }

    /// r03-g25-cx-flag: locked's data, flagged (`4beb07fb…`).
    static func cxFlag() throws(E) -> Level {
        try F.level("cx-flag", rings: 2, crystals: "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2", start: "00/2/0",
                    locked: [1], target: "2.-2 1.-1 -2.2 0.2", budget: 5, certified: true)
    }

    /// r03-g25-worst: R 3, 30 crystals, start `000/0/-3`, the 18-cell target of rings 1 and 2, budget 40, flagged
    /// (`539d8d2e…`).
    static func worst() throws(E) -> Level {
        try F.level("worst", rings: 3,
                    crystals: "1.-3 3.-3 0.-2 1.-2 2.-2 3.-2 -1.-1 0.-1 1.-1 2.-1 3.-1 -3.0 -2.0 -1.0 1.0 2.0 3.0 "
                        + "-3.1 -2.1 -1.1 0.1 1.1 2.1 -3.2 -2.2 -1.2 0.2 1.2 -3.3 -2.3",
                    start: "000/0/-3",
                    target: "0.-2 1.-2 2.-2 -1.-1 0.-1 1.-1 2.-1 -2.0 -1.0 1.0 2.0 -2.1 -1.1 0.1 1.1 -2.2 -1.2 0.2",
                    budget: 40, certified: true)
    }

    /// "r03-g25-sd-<nn>" (two digits).
    static func sdID(_ number: Int) -> String {
        "r03-g25-sd-" + (number < 10 ? "0" : "") + String(number)
    }

    /// Seeded level `number` through `GeodeLocksmithFixtures.level` (id ``sdID(_:)``).
    static func make(_ number: Int, rings: Int, crystals: String, start: String, locked: [Int], budget: Int,
                     flagged: Bool, target: String) throws(E) -> Level {
        let name: String = String(sdID(number).dropFirst("r03-g25-".count))
        return try F.level(name, rings: rings, crystals: crystals, start: start, locked: locked, target: target,
                           budget: budget, certified: flagged)
    }

    /// The seeded level `n` (1 … 12) of spec §Seeded small levels; any other n: preconditionFailure.
    static func sd(_ n: Int) throws(E) -> Level {
        switch n {
        case 1:
            return try make(1, rings: 2, crystals: "0.-2 1.-2 -1.-1 2.0 0.1 1.1 -1.2", start: "53/4/2", locked: [],
                            budget: 4, flagged: false, target: "1.-1 2.-1 2.0 1.1 -2.2")
        case 2:
            return try make(2, rings: 2, crystals: "2.-2 -1.-1 0.-1 2.-1 -2.0 -1.0 1.0 2.0 0.1 1.1 -1.2 0.2",
                            start: "22/3/2", locked: [], budget: 5, flagged: false,
                            target: "0.-2 1.-2 2.-2 0.-1 2.-1 1.0 0.1 0.2")
        case 3:
            return try make(3, rings: 3,
                            crystals: "1.-2 -2.-1 -1.-1 0.-1 1.-1 -2.0 -1.0 2.0 3.0 -3.1 1.1 -2.2 1.2 -3.3 -2.3 -1.3",
                            start: "140/0/0", locked: [], budget: 10, flagged: false,
                            target: "1.-3 2.-3 3.-3 -1.-2 0.-2 1.-2 0.-1 1.-1 2.-1 3.-1 -3.0 -2.0 -1.0 2.1")
        case 4:
            return try make(4, rings: 3, crystals: "1.-3 0.-2 1.-1 3.-1 -2.0 -2.3 0.3", start: "550/4/-3",
                            locked: [2], budget: 7, flagged: false, target: "-2.0 -1.1 -2.2 -2.3 0.3")
        case 5:
            return try make(5, rings: 2, crystals: "1.0 1.1 0.2", start: "25/0/0", locked: [], budget: 6,
                            flagged: false, target: "1.-1 1.1 0.2")
        case 6:
            return try make(6, rings: 3, crystals: "0.-3 1.-3 2.-3 -2.-1 2.-1 -3.0 -1.1 0.1 -3.3 -1.3 0.3",
                            start: "153/2/3", locked: [], budget: 3, flagged: false,
                            target: "0.-3 1.-3 3.-3 2.-1 3.0 -1.1 0.1 2.1 -2.3 -1.3 0.3")
        case 7:
            return try make(7, rings: 3, crystals: "2.-3 0.-1 2.-1 -1.0 1.0 2.0 0.1 -1.2 1.2 -3.3 -1.3",
                            start: "053/1/-3", locked: [], budget: 12, flagged: false,
                            target: "0.-1 1.-1 -1.1 0.1 -1.2 1.2 -3.3 -1.3")
        case 8:
            return try make(8, rings: 2, crystals: "2.-2 -1.-1 2.-1 1.0 -2.1 -1.1 1.1", start: "03/3/0", locked: [0],
                            budget: 3, flagged: false, target: "1.-2 -1.-1")
        case 9:
            return try make(9, rings: 2, crystals: "0.-2 1.-2 0.-1 1.-1 2.-1 -1.0 1.1 -2.2", start: "52/4/0",
                            locked: [], budget: 2, flagged: true, target: "1.-1 -1.0 1.1 -2.2")
        case 10:
            return try make(10, rings: 2, crystals: "2.-1 -2.0 1.0 2.0 -2.1 -1.1 1.1", start: "01/5/-1", locked: [],
                            budget: 1, flagged: true, target: "-1.1")
        case 11:
            return try make(11, rings: 2, crystals: "0.-2 2.-2 -1.-1 2.-1 -1.1 0.2", start: "30/0/0", locked: [],
                            budget: 3, flagged: true, target: "1.0")
        case 12:
            return try make(12, rings: 3, crystals: "0.-3 -1.-2 0.-2 -1.-1 0.-1 2.-1 3.0 -3.1 -2.1 -1.1 1.2 -2.3",
                            start: "520/2/3", locked: [], budget: 11, flagged: false,
                            target: "2.-1 3.-1 -1.1 1.1 0.2 1.2 -3.3 -2.3")
        default:
            preconditionFailure("sd(\(n)): seeded levels are 1 … 12")
        }
    }

    /// The 26 model levels in table order: the ten fixed, cx-pinned, cx-short, cx-flag, worst, sd-01 … sd-12.
    static func modelLevels() throws(E) -> [Level] {
        var result: [Level] = try F.all()
        result.append(try cxPinned())
        result.append(try cxShort())
        result.append(try cxFlag())
        result.append(try worst())
        for number in 1...12 { result.append(try sd(number)) }
        return result
    }

    /// The states of `GeodeLocksmithFixtures.allStates` whose plain judgement is "solved" (physical, flag ignored).
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for state in F.allStates(level) where GeodeLocksmithPlain.judgeText(level, state) == "solved" { count += 1 }
        return count
    }

    /// `PuzzleShortestPath.search` over `GeodeLocksmithPuzzle` from the start, budget 9,072, goal `isSolved`; nil
    /// when exhausted, unfinished or refused.
    static func breadthFirst(_ level: Level) -> (length: Int, target: GeodeLocksmithState, explored: Int)? {
        let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: level)
        let outcome: ShortestPathOutcome<GeodeLocksmithPuzzle>
        do {
            outcome = try PuzzleShortestPath.search(puzzle, from: level.startState, budget: 9_072,
                                                    isGoal: { (state: GeodeLocksmithState) -> Bool in
                                                        puzzle.isSolved(state)
                                                    })
        } catch {
            return nil
        }
        guard case let .found(moves, target, explored) = outcome else { return nil }
        return (length: moves.count, target: target, explored: explored)
    }

    /// 1 + Σ_k Π_(j < k) sizes[j] over `domainSizes` (1,297 or 10,885 at most).
    static func wholeTree(_ level: Level) -> Int {
        var total: Int = 1
        var product: Int = 1
        for size in GeodeLocksmithGeode.domainSizes(level) {
            product *= size
            total += product
        }
        return total
    }

    /// "cut+", "cut-", "shift+", "shift-", "g<ring + 1>+", "g<ring + 1>-".
    static func editText(_ edit: GeodeLocksmithEdit) -> String {
        switch edit {
        case let .turnCut(step): return "cut" + (step > 0 ? "+" : "-")
        case let .shiftCut(step): return "shift" + (step > 0 ? "+" : "-")
        case let .turnRing(ring, step): return "g" + String(ring + 1) + (step > 0 ? "+" : "-")
        }
    }

    /// The 26 rows, one `;`-separated line each (data-model.md §Model rows).
    static let table: [String] = tableText.split(separator: "\n").map { String($0) }

    /// The 26 lines of data-model.md §Model rows (a trailing backslash continues a line).
    private static let tableText: String = """
        r03-g25-fx-small;solved;cut+,g1-,g2+,g2+;6;3;1;145;120;111,8;51/1/1;missing:2.-1;43/2/1;g1+ missing:-1.1;191;\
        1080;true;false
        r03-g25-cx-mass;unsolvable;-;4;0;0;121;100;100,0;51/1/1;missing:1.0;-;-;-;1080;false;true
        r03-g25-cx-shape;unsolvable;-;4;0;0;121;100;44,56;00/0/0;missing:2.-2;-;-;-;1080;false;true
        r03-g25-cx-cleave;unsolvable;-;6;0;0;97;80;20,60;01/0/0;missing:2.-2;-;-;-;1080;false;true
        r03-g25-solo;solved;cut-,cut-,shift+;5;2;1;55;45;31,13;20/5/-1;missing:2.0;20/3/0;g2+ missing:2.0;52;180;true;\
        false
        r03-g25-locked;solved;cut+,cut+,g1+;5;2;1;49;40;28,11;00/2/0;missing:1.-1;10/4/0;g1+ excess:1.0;31;180;true;\
        false
        r03-g25-plain;solved;cut-,cut-,shift+,g1+,g1+;8;3;1;97;80;62,17;04/3/-1;missing:0.-2;24/1/0;g1+ excess:0.-1;\
        305;1080;true;false
        r03-g25-deep;solved;cut-,cut-,shift+,g2+,g2+;8;3;1;211;177;151,25;315/5/0;missing:2.-1;335/3/1;g1+ missing:0.1;\
        1218;9072;true;false
        r03-g25-wide;solved;cut-,cut-,shift-,shift-,g1+,g3-;12;4;1;175;147;137,9;341/5/3;missing:0.-3;440/3/1;\
        g1+ missing:1.-1;1294;9072;true;false
        r03-g25-tight;solved;g2-;1;1;2;169;140;129,9;13/0/1;missing:0.-2;12/0/1;g1+ missing:0.-1;5;1080;true;false
        r03-g25-cx-pinned;unsolvable;-;5;0;0;37;30;30,0;00/2/0;missing:1.-1;-;-;-;30;false;true
        r03-g25-cx-short;solved;cut+,g1-,g2+,g2+;3;3;1;145;120;111,8;51/1/1;missing:2.-1;43/2/1;g1+ missing:-1.1;191;\
        1080;false;false
        r03-g25-cx-flag;solved;cut+,cut+,g1+;5;2;1;49;40;28,11;00/2/0;missing:1.-1;10/4/0;g1+ excess:1.0;31;180;false;\
        true
        r03-g25-worst;unsolvable;-;40;0;0;3145;2622;30,2592;000/0/-3;missing:0.-2;-;-;-;9072;false;true
        r03-g25-sd-01;solved;shift-,shift-,g1-,g2-;4;3;1;145;120;111,8;53/4/2;missing:1.-1;42/4/0;g1+ missing:1.-1;164;\
        1080;true;false
        r03-g25-sd-02;solved;shift-,shift-,g1+,g2+,g2+;5;3;2;97;80;64,14;22/3/2;missing:0.-2;34/3/0;g1+ missing:1.0;\
        245;1080;true;false
        r03-g25-sd-03;solved;cut+,cut+,shift+,g1-,g2+,g2+,g2+,g3+,g3+,g3+;10;5;1;151;127;119,7;140/0/0;missing:1.-3;\
        013/2/1;g1+ missing:-1.0;7994;9072;true;false
        r03-g25-sd-04;solved;cut+,shift+,shift+,shift+,g1-,g1-;7;3;2;73;62;48,12;550/4/-3;missing:-2.0;350/5/0;\
        g1+ missing:-1.1;474;1512;true;false
        r03-g25-sd-05;solved;shift+,g1+,g1+,g1+,g2+;6;3;12;181;150;138,0;25/0/0;missing:1.-1;50/0/1;g1+ missing:1.-1;\
        282;1080;true;false
        r03-g25-sd-06;solved;g1-,g2+;3;2;7;175;147;140,0;153/2/3;missing:2.-1;003/2/3;g1+ missing:0.1;20;9072;true;false
        r03-g25-sd-07;solved;cut-,shift+,shift+,shift+,shift+,g1+,g2+,g3+,g3+,g3+;12;5;2;277;232;184,46;053/1/-3;\
        missing:0.-1;100/0/1;g1+ missing:0.-1;5635;9072;true;false
        r03-g25-sd-08;solved;cut-,shift-,g2+;3;3;3;49;40;24,13;03/3/0;missing:1.-2;04/2/-1;g2+ missing:-1.-1;36;180;\
        true;false
        r03-g25-sd-09;unsolvable;-;2;0;0;91;75;66,9;52/4/0;missing:1.-1;-;-;-;1080;false;true
        r03-g25-sd-10;unsolvable;-;1;0;0;193;160;84,76;01/5/-1;excess:1.1;-;-;-;1080;false;true
        r03-g25-sd-11;unsolvable;-;3;0;0;253;210;102,108;30/0/0;missing:1.0;-;-;-;1080;false;true
        r03-g25-sd-12;solved;cut+,cut+,shift-,shift-,shift-,g1+,g2+,g3-,g3-;11;5;1;127;107;85,21;520/2/3;missing:3.-1;\
        034/4/0;g1+ missing:-1.1;4419;9072;true;false
        """

    /// The parsed rows of ``table``, built in a loop (an unparsable line is skipped).
    static func rows() -> [GeodeLocksmithModelRow] {
        var result: [GeodeLocksmithModelRow] = []
        for line in table {
            if let row = GeodeLocksmithModelRow(line: line) { result.append(row) }
        }
        return result
    }
}

@Suite struct GeodeLocksmithSolverTests {
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Edit = GeodeLocksmithEdit
    typealias Geode = GeodeLocksmithGeode
    typealias Puzzle = GeodeLocksmithPuzzle
    typealias Solver = GeodeLocksmithSolver
    typealias Outcome = GeodeLocksmithSolverResult
    typealias Witness = GeodeLocksmithWitness
    typealias Row = GeodeLocksmithModelRow
    typealias Fx = GeodeLocksmithSolverFixtures
    typealias Fixed = GeodeLocksmithFixtures
    typealias Plain = GeodeLocksmithPlain

    /// One model level with its row and its result at the default budget.
    struct Case {
        /// The level.
        let level: Level
        /// Its row of ``GeodeLocksmithSolverFixtures/table``.
        let row: Row
        /// `solve(level)` at ``GeodeLocksmithSolver/defaultBudget``; nil when the call threw (an issue is recorded).
        let result: Outcome?
    }

    // MARK: - Model values (copied from spec §Model predictions and data-model.md §Model rows)

    /// The full fingerprints of the four data-only and the twelve seeded levels ("id fingerprint"), data-model.md
    /// §Model rows; the ten fixed levels are pinned by R03-G25-01.
    static let fingerprints: [String] = [
        "r03-g25-cx-pinned 74f004640b102d1f1d22d20e40226a3832e83afd0362a46d31ce6dbf6cb4704a",
        "r03-g25-cx-short b249cc15ccd19516d81d5f743810a9a00806b1b7e47a86eb24140b7f5811c218",
        "r03-g25-cx-flag 4beb07fb6b6136a0d9495a209cbb05413291aaa4370d24f74f4ac54ba89d50c7",
        "r03-g25-worst 539d8d2e566e7618e407ba30237fc3214ae473326ed3eabf094bf471b0642385",
        "r03-g25-sd-01 76778d49293f5ea4f38fd9793b3ae24a39841f3ca8bd63151f3ffeb82798b2d7",
        "r03-g25-sd-02 4b85c6a5afa8fe6a270a0af88f0f4c2b32c47e8f758106f45b4f30d2c5fdbf9e",
        "r03-g25-sd-03 3986a9fc54e3cf3946f24b750e95d3a50b2ec0553c32a694123f94e16b361d5c",
        "r03-g25-sd-04 170c350646f627c229a8fda8657a9e67d267129d0eb776d608e3a91aed6e2f46",
        "r03-g25-sd-05 6f721e769a8aee9822e7a375755b174a6f0d7520542f3dcf5674e74c7e5a6de1",
        "r03-g25-sd-06 0cb2f2f327743dce49781569b810977702aaacaaf41997a8b54ea48068871124",
        "r03-g25-sd-07 cf0c9314d219bc47f1984dc29bdbc82370fd57881dcdbfe9942928dccdbbcd7d",
        "r03-g25-sd-08 eb276b3dd4ab34a178470add7bf6f40213cc3465bcd9674cf4deea026f059ab0",
        "r03-g25-sd-09 6b1595f43f8ff866146539db94f9685bdf75b18e7b06848c1acbe26bbe93be46",
        "r03-g25-sd-10 1339c0f9e9e17891ab320849d935b6acee7bde4bd6d4a34283b5161f8805d209",
        "r03-g25-sd-11 fe7127174e7a09737cfd60ba89ac8292f1f6e1137d6679f5c5eec50db504596b",
        "r03-g25-sd-12 0ba990a9127493730420b767934e40a0cfe00d0ffee95c4532716c7a427c76f4",
    ]

    /// The breadth-first states discovered up to the target on the 18 solvable levels ("id count"; clarify Q14).
    static let breadthFirstExplored: [String] = [
        "r03-g25-fx-small 191", "r03-g25-solo 52", "r03-g25-locked 31", "r03-g25-plain 305", "r03-g25-deep 1218",
        "r03-g25-wide 1294", "r03-g25-tight 5", "r03-g25-cx-short 191", "r03-g25-cx-flag 31", "r03-g25-sd-01 164",
        "r03-g25-sd-02 245", "r03-g25-sd-03 7994", "r03-g25-sd-04 474", "r03-g25-sd-05 282", "r03-g25-sd-06 20",
        "r03-g25-sd-07 5635", "r03-g25-sd-08 36", "r03-g25-sd-12 4419",
    ]

    /// The honest impossible levels of User Story 3 scenario 1: "id work entries c0 c1".
    static let impossibleRows: [String] = [
        "r03-g25-cx-mass 121 100 100 0", "r03-g25-cx-shape 121 100 44 56", "r03-g25-cx-cleave 97 80 20 60",
        "r03-g25-sd-09 91 75 66 9", "r03-g25-sd-10 193 160 84 76", "r03-g25-sd-11 253 210 102 108",
        "r03-g25-worst 3145 2622 30 2592",
    ]

    /// Spec §Unit cost against ring-and-line cost: "seeded unit-target unit-distance solver-target solver-distance".
    static let unitCostRows: [String] = [
        "2 04/3/0 6 34/3/0 5", "4 350/0/0 7 350/5/0 6", "8 01/1/-1 5 04/2/-1 3",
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

    /// The 26 cases solved at the default budget. Cost: 26 searches, 6,428 nodes in all. Deterministic.
    static func cases() -> [Case] {
        var result: [Case] = []
        for pair in model() { result.append(Case(level: pair.level, row: pair.row, result: solve(pair.level))) }
        return result
    }

    /// `solve(level, start:, budget:)`; nil with a recorded issue when it throws. Cost: one search.
    static func solve(_ level: Level, start: State? = nil, budget: Int = Solver.defaultBudget) -> Outcome? {
        do {
            return try Solver.solve(level, start: start, budget: budget)
        } catch {
            Issue.record("solve \(level.id) budget \(budget): \(error)")
            return nil
        }
    }

    /// The refusal of `solve(level, start:, budget:)`; nil when it returns. Cost: at most one search.
    static func refusal(_ level: Level, start: State?, budget: Int) -> GeodeLocksmithSolverError? {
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

    /// The edit texts "cut±", "shift±", "g<k>±" of `moves`, in order. O(moves).
    static func texts(_ moves: [Edit]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(Fx.editText(move)) }
        return result
    }

    /// The contrast text "<edit> <judgement>"; nil for no contrast. O(1).
    static func contrastText(_ contrast: GeodeLocksmithContrast?) -> String? {
        guard let contrast else { return nil }
        return Fx.editText(contrast.move) + " " + contrast.reason.canonicalText
    }

    /// The search vector of `state` written here: [normal, offset + R, then each free ring's turn inside out].
    /// O(R).
    static func values(_ level: Level, _ state: State) -> [Int] {
        var result: [Int] = [state.cutNormal, state.cutOffset + level.rings]
        for ring in level.freeRings { result.append(ring < state.turns.count ? state.turns[ring] : -1) }
        return result
    }

    /// The search variable an edit changes: 0 the normal, 1 the offset, 2 + i free ring i; −1 for a locked ring.
    static func variable(_ level: Level, _ edit: Edit) -> Int {
        switch edit {
        case .turnCut: return 0
        case .shiftCut: return 1
        case .turnRing(let ring, _): return level.freeRings.firstIndex(of: ring).map { 2 + $0 } ?? -1
        }
    }

    /// The step of an edit. O(1).
    static func step(_ edit: Edit) -> Int {
        switch edit {
        case .turnCut(let step), .shiftCut(let step), .turnRing(_, let step): step
        }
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

    /// Whether `moves` replayed from `start` under the level's puzzle reach `target`, recording the reached state.
    static func replays(_ level: Level, _ moves: [Edit], from start: State, to target: State,
                        sourceLocation: SourceLocation = #_sourceLocation) -> Bool {
        let reached: State? = PuzzleReplay.replayed(Puzzle(level: level), moves: moves, from: start)
        #expect(reached == target, "\(level.id) replay ends at \(reached?.line ?? "nil")",
                sourceLocation: sourceLocation)
        return reached == target
    }

    /// Loads one level, recording an issue and returning nil when the loader throws.
    static func load(_ name: String, _ loader: () throws(GeodeLocksmithError) -> Level) -> Level? {
        do {
            return try loader()
        } catch {
            Issue.record("\(name): \(error)")
            return nil
        }
    }

    // MARK: - Test 1 (T-004)

    /// Contract test 1: the four data-only and twelve seeded fixtures equal the model's levels by full fingerprint
    /// (a mismatch is traced against the model's data, never re-pinned).
    @Test func dataOnlyFixturesMatchTheModel() {
        var levels: [Level] = []
        do {
            levels.append(try Fx.cxPinned())
            levels.append(try Fx.cxShort())
            levels.append(try Fx.cxFlag())
            levels.append(try Fx.worst())
            for number in 1...12 { levels.append(try Fx.sd(number)) }
        } catch {
            Issue.record("data-only or seeded level refused: \(error)")
            return
        }
        #expect(levels.count == Self.fingerprints.count)
        for index in 0..<min(levels.count, Self.fingerprints.count) {
            #expect(levels[index].id + " " + levels[index].fingerprint == Self.fingerprints[index])
        }
        #expect(levels.first?.locked == [0, 1])
        #expect(levels.first?.certifiedImpossible == true)
        #expect(levels.count > 3 && levels[1].budget == 3 && !levels[1].certifiedImpossible)
        #expect(levels.count > 3 && levels[2].certifiedImpossible && levels[2].locked == [1])
        #expect(levels.count > 3 && levels[3].crystals.count == 30 && levels[3].target.count == 18)
        #expect(Fx.sdID(1) == "r03-g25-sd-01")
        #expect(Fx.sdID(12) == "r03-g25-sd-12")
        #expect(Fx.table.count == 26)
        #expect(Fx.rows().count == 26)
    }

    // MARK: - Tests part 1 (T-006)

    /// Contract test 2 (SC-001): on the 26, verdict, edits in order, changed entries, solutions, work, certificate
    /// entries, dead ends per constraint, start line, start judgement, target and contrast equal the row; entries =
    /// dead ends + solutions per row. Sums of the rows: works 6,428, solutions 41, entries 5,351, reach 79,806.
    @Test func modelTableHoldsOnEveryLevel() {
        let all: [Case] = Self.cases()
        #expect(all.count == 26)
        var works: Int = 0
        var solutions: Int = 0
        var entries: Int = 0
        var reach: Int = 0
        var solved: Int = 0
        var verifying: Int = 0
        for item in all {
            let row: Row = item.row
            let level: Level = item.level
            works += row.work
            solutions += row.solutions
            entries += row.entries
            reach += row.reach
            if row.verifies { verifying += 1 }
            #expect(row.entries == row.deadEnds.reduce(0, +) + row.solutions, "\(row.id) entries")
            #expect(row.deadEnds.count == 2, "\(row.id) dead-end fields")
            #expect(level.budget == row.budget, "\(row.id) budget")
            #expect(level.certifiedImpossible == row.flagged, "\(row.id) flag")
            #expect(level.startState.line == row.start, "\(row.id) start")
            #expect(Geode.physicalJudge(level, level.startState).canonicalText == row.startJudgement,
                    "\(row.id) start judgement")
            #expect(Self.work(item.result) == row.work, "\(row.id) work")
            let certificate: ProductRefutation? = Self.certificate(item.result)
            #expect(certificate?.entries.count == row.entries, "\(row.id) entries")
            #expect(Self.deadEnds(certificate) == row.deadEnds, "\(row.id) dead ends")
            #expect((certificate?.solutions.count ?? -1) == row.solutions, "\(row.id) certificate solutions")
            switch item.result {
            case .solved(let witness)?:
                solved += 1
                #expect(row.kind == "solved", "\(row.id) verdict")
                #expect(Self.texts(witness.moves) == row.edits, "\(row.id) edits")
                #expect(witness.changedEntries == row.changed, "\(row.id) changed")
                #expect(witness.solutionCount == row.solutions, "\(row.id) solutions")
                #expect(witness.target.line == row.target, "\(row.id) target")
                #expect(Self.contrastText(witness.contrast) == row.contrast, "\(row.id) contrast")
                #expect(witness.contradictsFlag == row.flagged, "\(row.id) contradicts flag")
                #expect(Self.replays(level, witness.moves, from: level.startState, to: witness.target))
            case .unsolvable?:
                #expect(row.kind == "unsolvable", "\(row.id) verdict")
                #expect(row.edits.isEmpty && row.target == nil && row.contrast == nil && row.explored == nil)
                #expect(row.solutions == 0 && row.changed == 0)
            default:
                Issue.record("\(row.id): \(String(describing: item.result))")
            }
        }
        #expect(works == 6_428)
        #expect(solutions == 41)
        #expect(entries == 5_351)
        #expect(reach == 79_806)
        #expect(solved == 18)
        #expect(verifying == 16)
    }

    /// Contract test 3: unsolvable sd-09, -10, -11; unique sd-01, -03, -12; several solutions on the other six.
    @Test func seededLevelsSplitThreeThreeSix() {
        var unsolvable: [String] = []
        var unique: [String] = []
        var several: [String] = []
        for number in 1...12 {
            guard let level = Self.load("sd \(number)", { () throws(GeodeLocksmithError) -> Level in
                try Fx.sd(number)
            }) else { continue }
            switch Self.solve(level) {
            case .unsolvable?: unsolvable.append(level.id)
            case .solved(let witness)?:
                if witness.isUnique { unique.append(level.id) } else { several.append(level.id) }
                #expect(witness.isUnique == (witness.solutionCount == 1))
            case let other: Issue.record("\(level.id): \(String(describing: other))")
            }
        }
        #expect(unsolvable == ["r03-g25-sd-09", "r03-g25-sd-10", "r03-g25-sd-11"])
        #expect(unique == ["r03-g25-sd-01", "r03-g25-sd-03", "r03-g25-sd-12"])
        #expect(several == ["r03-g25-sd-02", "r03-g25-sd-04", "r03-g25-sd-05", "r03-g25-sd-06", "r03-g25-sd-07",
                            "r03-g25-sd-08"])
        #expect(unsolvable.count == 3 && unique.count == 3 && several.count == 6)
    }

    /// Contract test 4 (SC-002): the solution count (0 when unsolvable) equals the plain count on the 26; 41 in all.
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
        #expect(total == 41)
    }

    /// Contract test 5 (cannot-fire row 11; clarify Q14; FR-003; SC-001): on the 18 solvable levels the breadth-first
    /// oracle gives the witness's edit count, with the stated discovered counts. Equal targets are asserted for these
    /// 18 levels only, as an observation (tie rules differ in general; FR-003); on the 8 unsolvable levels the oracle
    /// finds no target.
    @Test func witnessEditsEqualTheBreadthFirstDistance() {
        var solvable: [String] = []
        for item in Self.cases() {
            let found: (length: Int, target: State, explored: Int)? = Fx.breadthFirst(item.level)
            guard let witness = Self.witness(item.result) else {
                #expect(found == nil, "\(item.row.id) oracle on an unsolvable level")
                continue
            }
            let explored: Int = found?.explored ?? -1
            solvable.append(item.row.id + " " + String(explored))
            #expect(found?.length == witness.moveCount, "\(item.row.id) length")
            #expect(found?.target == witness.target, "\(item.row.id) target")
            #expect(found?.explored == item.row.explored, "\(item.row.id) explored")
            #expect(Solver.editDistance(item.level, from: item.level.startState, to: witness.target)
                        == witness.moveCount, "\(item.row.id) edit distance")
        }
        #expect(solvable == Self.breadthFirstExplored)
        #expect(solvable.count == 18)
    }

    /// Contract test 7 (cannot-fire row 8; FR-004): every witness's edits come in the shared order (normal, offset,
    /// free rings inside out), each ±1 and one direction per variable, each among `moves(in:)` of the state it is
    /// applied to (no locked ring, the offset inside −R … R), and `PuzzleReplay.replayed` from the start reaches the
    /// target.
    @Test func witnessesAreLegalEditsAndReplay() {
        var witnesses: Int = 0
        for item in Self.cases() {
            guard let witness = Self.witness(item.result) else { continue }
            witnesses += 1
            let level: Level = item.level
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(witness.moveCount == witness.moves.count)
            var previous: Int = -1
            var direction: [Int: Int] = [:]
            var changed: Set<Int> = []
            var state: State = level.startState
            for move in witness.moves {
                let index: Int = Self.variable(level, move)
                let step: Int = Self.step(move)
                #expect(index >= 0, "\(level.id) locked ring edited")
                #expect(index >= previous, "\(level.id) shared order")
                #expect(step == 1 || step == -1, "\(level.id) step \(step)")
                #expect(direction[index, default: step] == step, "\(level.id) one direction per variable")
                #expect(puzzle.moves(in: state).contains(move), "\(level.id) listed \(Fx.editText(move))")
                if case .turnRing(let ring, _) = move { #expect(!level.locked.contains(ring)) }
                direction[index] = step
                changed.insert(index)
                previous = index
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id) \(Fx.editText(move)) not applicable at \(state.line)")
                    break
                }
                #expect(next.cutOffset >= -level.rings && next.cutOffset <= level.rings, "\(level.id) offset")
                state = next
            }
            #expect(state == witness.target, "\(level.id) applied")
            #expect(changed.count == witness.changedEntries, "\(level.id) changed entries")
            #expect(Self.replays(level, witness.moves, from: level.startState, to: witness.target))
        }
        #expect(witnesses == 18)
    }

    /// Contract test 8 (User Story 1 scenario 1): fx-small from `51/1/1` (`missing:2.-1`) is solved at `43/2/1` by
    /// cut+ g1− g2+ g2+; 3 changed entries, 1 solution, work 145, 120 entries (111, 8); `verify` true; the edits
    /// replayed reach the target.
    @Test func fxSmallIsSolvedInFourEdits() {
        guard let level = Self.load("fx-small", Fixed.fxSmall) else { return }
        #expect(level.startState.line == "51/1/1")
        #expect(Geode.physicalJudge(level, level.startState).canonicalText == "missing:2.-1")
        guard case .solved(let witness)? = Self.solve(level) else {
            Issue.record("fx-small not solved")
            return
        }
        #expect(witness.target.line == "43/2/1")
        #expect(Self.texts(witness.moves) == ["cut+", "g1-", "g2+", "g2+"])
        #expect(witness.moveCount == 4)
        #expect(witness.changedEntries == 3)
        #expect(witness.solutionCount == 1 && witness.isUnique)
        #expect(witness.work == 145)
        #expect(witness.certificate?.entries.count == 120)
        #expect(Self.deadEnds(witness.certificate) == [111, 8])
        #expect(!witness.contradictsFlag)
        #expect(GeodeLocksmithReplay.verify(level, witness: witness))
        #expect(Self.replays(level, witness.moves, from: level.startState, to: Fixed.state("43/2/1")))
    }

    /// Contract test 9 (User Story 1 scenario 2): tight from `13/0/1` keeps `12/0/1` by g2− (2 solutions, work 169),
    /// although `12/0/0` is judged solved too and lies farther away.
    @Test func tightKeepsTheNearerOfTwoSolutions() {
        guard let level = Self.load("tight", Fixed.tight) else { return }
        #expect(level.startState.line == "13/0/1")
        guard case .solved(let witness)? = Self.solve(level) else {
            Issue.record("tight not solved")
            return
        }
        #expect(witness.target.line == "12/0/1")
        #expect(Self.texts(witness.moves) == ["g2-"])
        #expect(witness.solutionCount == 2 && !witness.isUnique)
        #expect(witness.work == 169)
        let other: State = Fixed.state("12/0/0")
        #expect(Geode.physicalJudge(level, other) == .solved)
        let near: Int? = Solver.editDistance(level, from: level.startState, to: witness.target)
        let far: Int? = Solver.editDistance(level, from: level.startState, to: other)
        #expect(near == 1)
        #expect((far ?? 0) > (near ?? Int.max), "12/0/0 at \(String(describing: far))")
        #expect(Self.replays(level, witness.moves, from: level.startState, to: Fixed.state("12/0/1")))
    }

    /// Contract test 10 (User Story 1 scenario 3): locked from `10/4/0` is `trivial` with 0 edits, work 49 and the
    /// contrast g1+ `excess:1.0`; locked from `10/2/0` is `solved` by cut+ cut+ (work 49), the edits played.
    @Test func trivialStartsKeepTheWholeSearch() {
        guard let level = Self.load("locked", Fixed.locked) else { return }
        let target: State = Fixed.state("10/4/0")
        if case .trivial(let witness)? = Self.solve(level, start: target) {
            #expect(witness.moves.isEmpty && witness.moveCount == 0)
            #expect(witness.changedEntries == 0)
            #expect(witness.target == target)
            #expect(witness.work == 49)
            #expect(Self.contrastText(witness.contrast) == "g1+ excess:1.0")
        } else {
            Issue.record("locked from 10/4/0 not trivial")
        }
        let start: State = Fixed.state("10/2/0")
        if case .solved(let witness)? = Self.solve(level, start: start) {
            #expect(Self.texts(witness.moves) == ["cut+", "cut+"])
            #expect(witness.target == target)
            #expect(witness.work == 49)
            #expect(Self.replays(level, witness.moves, from: start, to: target))
        } else {
            Issue.record("locked from 10/2/0 not solved")
        }
    }

    /// Contract test 30 (edge cases): wide starts at offset 3 = R, its moves list no shift+, and its witness slides
    /// −1 twice; sd-04 starts at −3 = −R and slides +1 three times; sd-05 turns g1 three times +1 (a tie at half a
    /// ring); each witness replayed to its target.
    @Test func theOffsetIsALine() {
        guard let wide = Self.load("wide", Fixed.wide),
              let sd04 = Self.load("sd-04", { () throws(GeodeLocksmithError) -> Level in try Fx.sd(4) }),
              let sd05 = Self.load("sd-05", { () throws(GeodeLocksmithError) -> Level in try Fx.sd(5) }) else {
            return
        }
        #expect(wide.rings == 3 && wide.startState.cutOffset == 3)
        let wideMoves: [Edit] = Puzzle(level: wide).moves(in: wide.startState)
        #expect(!wideMoves.contains(.shiftCut(step: 1)))
        #expect(wideMoves.contains(.shiftCut(step: -1)))
        if let witness = Self.witness(Self.solve(wide)) {
            var shifts: [Edit] = []
            for move in witness.moves { if case .shiftCut = move { shifts.append(move) } }
            #expect(shifts == [.shiftCut(step: -1), .shiftCut(step: -1)])
            #expect(witness.target.cutOffset == 1)
            #expect(Self.replays(wide, witness.moves, from: wide.startState, to: Fixed.state("440/3/1")))
        } else {
            Issue.record("wide not solved")
        }
        #expect(sd04.rings == 3 && sd04.startState.cutOffset == -3)
        #expect(!Puzzle(level: sd04).moves(in: sd04.startState).contains(.shiftCut(step: -1)))
        if let witness = Self.witness(Self.solve(sd04)) {
            var shifts: [Edit] = []
            for move in witness.moves { if case .shiftCut = move { shifts.append(move) } }
            #expect(shifts == [.shiftCut(step: 1), .shiftCut(step: 1), .shiftCut(step: 1)])
            #expect(witness.target.cutOffset == 0)
            #expect(Self.replays(sd04, witness.moves, from: sd04.startState, to: Fixed.state("350/5/0")))
        } else {
            Issue.record("sd-04 not solved")
        }
        #expect(sd05.startState.turns.first == 2)
        if let witness = Self.witness(Self.solve(sd05)) {
            var ringOne: [Edit] = []
            for move in witness.moves { if case .turnRing(0, _) = move { ringOne.append(move) } }
            #expect(ringOne == [.turnRing(ring: 0, step: 1), .turnRing(ring: 0, step: 1), .turnRing(ring: 0, step: 1)])
            #expect(witness.target.turns.first == 5)
            #expect(Self.replays(sd05, witness.moves, from: sd05.startState, to: Fixed.state("50/0/1")))
        } else {
            Issue.record("sd-05 not solved")
        }
    }

    // MARK: - Tests part 2 (T-010)

    /// Contract test 17 (SC-003, FR-005; User Story 2 scenario 1): 52 boundaries: on all 26 levels budget W − 1
    /// gives `undecided(work: W − 1)` and budget W the default result (fx-small 144 / 145).
    @Test func budgetBoundaries() {
        var boundaries: Int = 0
        for item in Self.cases() {
            let full: Int = item.row.work
            #expect(Self.work(item.result) == full, "\(item.row.id) default work")
            #expect(full > 1, "\(item.row.id) work")
            #expect(Self.solve(item.level, budget: full - 1) == .undecided(work: full - 1), "\(item.row.id) W-1")
            boundaries += 1
            #expect(Self.solve(item.level, budget: full) == item.result, "\(item.row.id) W")
            boundaries += 1
        }
        if let fxSmall = Self.model().first?.level {
            #expect(fxSmall.id == "r03-g25-fx-small")
            #expect(Self.solve(fxSmall, budget: 144) == .undecided(work: 144))
            #expect(Self.work(Self.solve(fxSmall, budget: 145)) == 145)
        }
        #expect(boundaries == 52)
    }

    /// Contract test 18 (cannot-fire row 4; clarify Q15): the constants, the node bound 10,885 computed in a loop
    /// from `maxRings`, `turnCount` and `normalCount` and below the default budget; fx-small without a budget equals
    /// fx-small at 20,000 (work 145); worst decided at the default with work 3,145; every model level decided.
    @Test func defaultBudgetDecidesEveryLevel() {
        #expect(Solver.defaultBudget == 20_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.maxBudget != Level.maxBudget)
        #expect(Level.maxBudget == 40)
        #expect(Solver.certificateLimit == 65_536)
        var sizes: [Int] = [Level.normalCount, 2 * Level.maxRings + 1]
        for _ in 0..<Level.maxRings { sizes.append(Level.turnCount) }
        var bound: Int = 1
        var layer: Int = 1
        for size in sizes {
            layer *= size
            bound += layer
        }
        #expect(bound == 10_885)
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
            #expect(defaulted == Self.solve(fxSmall, budget: 20_000))
            #expect(Self.work(defaulted) == 145)
        }
        if let worst {
            let result: Outcome? = Self.solve(worst)
            if case .unsolvable(let work, _)? = result {
                #expect(work == 3_145)
                #expect(work <= bound)
            } else {
                Issue.record("worst not unsolvable: \(String(describing: result))")
            }
        }
        for item in Self.cases() {
            if case .undecided? = item.result { Issue.record("\(item.row.id) undecided at the default") }
            #expect(Self.work(item.result) <= Fx.wholeTree(item.level), "\(item.row.id) within the tree")
        }
    }

    /// Contract test 19 (FR-011, SC-003 with spec amendment A1; User Story 2 scenario 2): the 10 refused requests
    /// (budget before board) and the 3 accepted ones of spec §Refusals; every refusal carries `r3-g25.solver`.
    @Test func refusalsCarryTheSolverReason() {
        guard let fxSmall = Self.load("fx-small", Fixed.fxSmall),
              let locked = Self.load("locked", Fixed.locked) else { return }
        let oneTurn: State = State(turns: [5], cutNormal: 1, cutOffset: 1)
        let refused: [(level: Level, start: State?, budget: Int, error: GeodeLocksmithSolverError)] = [
            (level: fxSmall, start: nil, budget: 0, error: .budget(0)),
            (level: fxSmall, start: nil, budget: 100_000_001, error: .budget(100_000_001)),
            (level: fxSmall, start: oneTurn, budget: 0, error: .budget(0)),
            (level: fxSmall, start: oneTurn, budget: 20_000, error: .start("board")),
            (level: fxSmall, start: State(turns: [5, 1, 1], cutNormal: 1, cutOffset: 1), budget: 20_000,
             error: .start("board")),
            (level: fxSmall, start: State(turns: [6, 1], cutNormal: 1, cutOffset: 1), budget: 20_000,
             error: .start("board")),
            (level: fxSmall, start: State(turns: [-1, 1], cutNormal: 1, cutOffset: 1), budget: 20_000,
             error: .start("board")),
            (level: fxSmall, start: State(turns: [5, 1], cutNormal: 6, cutOffset: 1), budget: 20_000,
             error: .start("board")),
            (level: fxSmall, start: State(turns: [5, 1], cutNormal: 1, cutOffset: 3), budget: 20_000,
             error: .start("board")),
            (level: locked, start: Fixed.state("01/2/0"), budget: 20_000, error: .start("board")),
        ]
        var count: Int = 0
        for request in refused {
            let error: GeodeLocksmithSolverError? = Self.refusal(request.level, start: request.start,
                                                                  budget: request.budget)
            #expect(error == request.error, "\(request.level.id) \(request.start?.line ?? "-") \(request.budget)")
            #expect(error?.reasonCode == "r3-g25.solver")
            if error != nil { count += 1 }
        }
        #expect(count == 10)
        let start: State = Fixed.state("10/2/0")
        if case .solved(let witness)? = Self.solve(locked, start: start) {
            #expect(Self.texts(witness.moves) == ["cut+", "cut+"])
            #expect(witness.moveCount == 2 && witness.work == 49)
            #expect(Self.replays(locked, witness.moves, from: start, to: Fixed.state("10/4/0")))
        } else {
            Issue.record("locked from 10/2/0 not solved")
        }
        #expect(Self.solve(fxSmall, budget: 1) == .undecided(work: 1))
        if case .solved(let witness)? = Self.solve(fxSmall, budget: 100_000_000) {
            #expect(witness.work == 145)
        } else {
            Issue.record("fx-small at 100,000,000 not solved")
        }
    }

    /// Contract test 20 (FR-007): every start and target of the 26 is a board; all 1,080 states of fx-small are
    /// boards; `10/2/0` on locked is a board; the 7 non-board starts of the refusal test are not.
    @Test func boardRuleAcceptsBoardsAndRefusesTheRest() {
        var targets: Int = 0
        for item in Self.cases() {
            let puzzle: Puzzle = Puzzle(level: item.level)
            #expect(puzzle.isBoard(item.level.startState), "\(item.row.id) start")
            if let witness = Self.witness(item.result) {
                #expect(puzzle.isBoard(witness.target), "\(item.row.id) target")
                targets += 1
            }
        }
        #expect(targets == 18)
        guard let fxSmallLevel = Self.load("fx-small", Fixed.fxSmall),
              let lockedLevel = Self.load("locked", Fixed.locked) else { return }
        let fxSmall: Puzzle = Puzzle(level: fxSmallLevel)
        let locked: Puzzle = Puzzle(level: lockedLevel)
        var boards: Int = 0
        let states: [State] = Fixed.allStates(fxSmallLevel)
        for state in states where fxSmall.isBoard(state) { boards += 1 }
        #expect(states.count == 1_080)
        #expect(boards == 1_080)
        #expect(locked.isBoard(Fixed.state("10/2/0")))
        let nonBoards: [State] = [
            State(turns: [5], cutNormal: 1, cutOffset: 1), State(turns: [5, 1, 1], cutNormal: 1, cutOffset: 1),
            State(turns: [6, 1], cutNormal: 1, cutOffset: 1), State(turns: [-1, 1], cutNormal: 1, cutOffset: 1),
            State(turns: [5, 1], cutNormal: 6, cutOffset: 1), State(turns: [5, 1], cutNormal: 1, cutOffset: 3),
        ]
        for state in nonBoards { #expect(!fxSmall.isBoard(state), "fx-small \(state.line)") }
        #expect(!locked.isBoard(Fixed.state("01/2/0")))
        #expect(nonBoards.count + 1 == 7)
    }

    /// Contract test 21 (FR-002): the search sizes equal `domainSizes` (2 … 5 entries); work = 1 + Σ next size over
    /// the live proper prefixes (counted here with `firstViolation`) ≤ `wholeTree` ≤ 10,885 on the 26.
    @Test func workNeverExceedsTheNodeBound() {
        for item in Self.cases() {
            let level: Level = item.level
            guard let searched = Self.searched(level) else { continue }
            let sizes: [Int] = Geode.domainSizes(level)
            #expect(searched.sizes == sizes, "\(item.row.id) sizes")
            #expect(sizes.count >= 2 && sizes.count <= 5)
            #expect(searched.result == item.result, "\(item.row.id) searched equals solve")
            var frontier: [[Int]] = [[]]
            var counted: Int = 1
            for depth in 0..<sizes.count {
                var next: [[Int]] = []
                for prefix in frontier where Geode.firstViolation(level, prefix: prefix) == nil {
                    counted += sizes[depth]
                    for value in 0..<sizes[depth] { next.append(prefix + [value]) }
                }
                frontier = next
            }
            let work: Int = Self.work(item.result)
            #expect(work == counted, "\(item.row.id) work \(work) counted \(counted)")
            #expect(work <= Fx.wholeTree(level))
            #expect(Fx.wholeTree(level) <= 10_885)
        }
    }

    /// Contract test 22 (cannot-fire row 6, with test 28): on all 79,806 full vectors of the 26, `firstViolation` is
    /// nil exactly when `physicalJudge` is solved, 0 for missing and 1 for excess, and the plain judgement text equals
    /// the canonical text. One vector at a time; disagreements counted per level.
    @Test func fullVectorJudgementAgreesWithThePhysicalJudge() {
        var vectors: Int = 0
        for item in Self.model() {
            let level: Level = item.level
            var disagreements: Int = 0
            for state in Fixed.allStates(level) {
                vectors += 1
                let violation: Int? = Geode.firstViolation(level, prefix: Self.values(level, state))
                let judgement: GeodeLocksmithJudgement = Geode.physicalJudge(level, state)
                let expected: Int?
                switch judgement {
                case .solved: expected = nil
                case .missing: expected = 0
                case .excess: expected = 1
                case .impossible: expected = -1
                }
                if violation != expected { disagreements += 1 }
                if Plain.judgeText(level, state) != judgement.canonicalText { disagreements += 1 }
            }
            #expect(disagreements == 0, "\(level.id) disagreements")
        }
        #expect(vectors == 79_806)
    }

    /// Contract test 23 (User Story 2 scenario 3): on all 15,968 proper prefixes of the 26 (the empty one included),
    /// every refuted prefix has no solving completion in the plain list; 0 disagreements.
    @Test func prefixJudgementIsSoundOnEveryProperPrefix() {
        var prefixes: Int = 0
        var disagreements: Int = 0
        for item in Self.model() {
            let level: Level = item.level
            let sizes: [Int] = Geode.domainSizes(level)
            var solving: [[Int]] = []
            for state in Fixed.allStates(level) where Plain.judgeText(level, state) == "solved" {
                solving.append(Self.values(level, state))
            }
            var layer: [[Int]] = [[]]
            for depth in 0..<sizes.count {
                var next: [[Int]] = []
                for prefix in layer {
                    prefixes += 1
                    if Geode.firstViolation(level, prefix: prefix) != nil {
                        for setting in solving where Array(setting.prefix(prefix.count)) == prefix {
                            disagreements += 1
                            Issue.record("\(level.id) prefix \(prefix) refuted but \(setting) solves")
                        }
                    }
                    for value in 0..<sizes[depth] { next.append(prefix + [value]) }
                }
                layer = next
            }
        }
        #expect(prefixes == 15_968)
        #expect(disagreements == 0)
    }

    /// Contract test 24 (cannot-fire row 1): on the 26 at the default budget the shared step's raw outcome is non-nil
    /// and finished, and keeps a best exactly when the solution count is above 0.
    @Test func sharedSearchNeverRefusesBeyondTheBudget() {
        var outcomes: Int = 0
        for item in Self.model() {
            guard let searched = Self.searched(item.level) else { continue }
            guard let outcome = searched.outcome else {
                Issue.record("\(item.row.id) shared outcome nil")
                continue
            }
            outcomes += 1
            #expect(outcome.search.finished, "\(item.row.id) finished")
            #expect(outcome.search.solutionCount == item.row.solutions, "\(item.row.id) solutions")
            #expect((outcome.best != nil) == (outcome.search.solutionCount > 0), "\(item.row.id) best")
            #expect((outcome.steps != nil) == (outcome.best != nil), "\(item.row.id) steps")
        }
        #expect(outcomes == 26)
    }

    /// Contract test 27 (cannot-fire row 5): no default result of the 26 is `trivial`, and no start judges solved.
    @Test func levelStartsAreNeverTrivial() {
        for item in Self.cases() {
            if case .trivial? = item.result { Issue.record("\(item.row.id) trivial from its own start") }
            #expect(Geode.physicalJudge(item.level, item.level.startState) != .solved, "\(item.row.id) start")
        }
    }

    /// Contract test 28 (cannot-fire row 6): the 18 targets judge solved, physically and by the plain evaluation.
    @Test func everyTargetIsSolvedPhysically() {
        var targets: Int = 0
        for item in Self.cases() {
            guard let witness = Self.witness(item.result) else { continue }
            targets += 1
            #expect(Geode.physicalJudge(item.level, witness.target) == .solved, "\(item.row.id) target")
            #expect(Plain.judgeText(item.level, witness.target) == "solved", "\(item.row.id) plain")
        }
        #expect(targets == 18)
    }

    // MARK: - Tests part 3 (T-011)

    /// Contract test 6 (cannot-fire row 2; SC-002): a walk with no goal ends `exhausted(6 · (2R + 1) · 6^free)` on
    /// each of the 26; 79,806 states in all (13 levels of 1,080, 4 of 180, 7 of 9,072, 1 of 1,512, 1 of 30).
    @Test func everyStateIsReachable() {
        var total: Int = 0
        var bySize: [Int: Int] = [:]
        for item in Self.model() {
            var expected: Int = Level.normalCount * (2 * item.level.rings + 1)
            for _ in item.level.freeRings { expected *= Level.turnCount }
            #expect(expected == item.row.reach, "\(item.row.id) reach")
            do {
                let outcome: ShortestPathOutcome<Puzzle> = try PuzzleShortestPath.search(
                    Puzzle(level: item.level), from: item.level.startState, budget: 9_072, isGoal: { _ in false })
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
        #expect(total == 79_806)
        #expect(bySize[1_080] == 13 && bySize[180] == 4 && bySize[9_072] == 7)
        #expect(bySize[1_512] == 1 && bySize[30] == 1)
    }

    /// Contract test 11 (User Story 3 scenario 1): the honest impossible levels are `unsolvable` with the stated work
    /// and certificate entries (dead ends per constraint).
    @Test func honestImpossibleLevelsAreUnsolvable() {
        let all: [Case] = Self.cases()
        var checked: Int = 0
        for line in Self.impossibleRows {
            let parts: [String] = Self.fields(line)
            guard parts.count == 5, let item = Self.find(parts[0], in: all) else { continue }
            guard case .unsolvable(let work, let certificate)? = item.result else {
                Issue.record("\(parts[0]) not unsolvable")
                continue
            }
            checked += 1
            #expect(String(work) == parts[1], "\(parts[0]) work")
            #expect(String(certificate?.entries.count ?? -1) == parts[2], "\(parts[0]) entries")
            #expect(Self.deadEnds(certificate) == [Int(parts[3]) ?? -1, Int(parts[4]) ?? -1], "\(parts[0]) dead ends")
            #expect(certificate?.solutions.isEmpty == true, "\(parts[0]) no solution entry")
        }
        #expect(checked == 7)
    }

    /// Contract test 12 (counterexample 1): cx-cleave is `unsolvable(work: 97)` with 80 entries (20, 60), while the
    /// plain count visits all 1,080 states to say 0, and 120 of them read `excess`.
    @Test func counterexampleOneCleaveNeedsACertificate() {
        guard let level = Self.load("cx-cleave", Fixed.cxCleave) else { return }
        guard case .unsolvable(let work, let certificate)? = Self.solve(level) else {
            Issue.record("cx-cleave not unsolvable")
            return
        }
        #expect(work == 97)
        #expect(certificate?.entries.count == 80)
        #expect(Self.deadEnds(certificate) == [20, 60])
        let states: [State] = Fixed.allStates(level)
        var excess: Int = 0
        for state in states where Plain.judgeText(level, state).hasPrefix("excess:") { excess += 1 }
        #expect(states.count == 1_080)
        #expect(Fx.plainCount(level) == 0)
        #expect(excess == 120)
    }

    /// Contract test 13 (counterexample 2): cx-short is `solved` with fx-small's 4 edits (work 145) though its budget
    /// is 3; at search budget 144 `undecided(work: 144)`, at 145 `solved`. The play side is replay test 8.
    @Test func counterexampleTwoWitnessFitsTheSearchNotTheLevel() {
        guard let short = Self.load("cx-short", Fx.cxShort),
              let fxSmall = Self.load("fx-small", Fixed.fxSmall) else { return }
        guard case .solved(let witness)? = Self.solve(short), case .solved(let original)? = Self.solve(fxSmall) else {
            Issue.record("cx-short or fx-small not solved")
            return
        }
        #expect(witness.moves == original.moves)
        #expect(Self.texts(witness.moves) == ["cut+", "g1-", "g2+", "g2+"])
        #expect(witness.work == 145)
        #expect(short.budget == 3)
        #expect(witness.moveCount > short.budget)
        #expect(Self.solve(short, budget: 144) == .undecided(work: 144))
        #expect(Self.solve(short, budget: 145) == .solved(witness))
        #expect(Self.replays(short, witness.moves, from: short.startState, to: Fixed.state("43/2/1")))
    }

    /// Contract test 14 (counterexample 3): the lock-free copy of locked's data (`r03-g25-locked-free`, analyze A4)
    /// is solved at `10/4/0` by cut+ cut+ g1+ (work 91, 1 solution), the edits played; cx-pinned is
    /// `unsolvable(work: 37)` with 30 entries (30, 0) over 30 states, sizes [6, 5]; it refuses the start `10/4/0` as
    /// no board though that state judges solved, and its play refuses g1+ with `lockedRing`.
    @Test func counterexampleThreeALockedRingIsNoVariable() {
        guard let free = Self.load("locked-free", { () throws(GeodeLocksmithError) -> Level in
            try Fixed.level("locked-free", rings: 2, crystals: "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2", start: "00/2/0",
                            target: "2.-2 1.-1 -2.2 0.2", budget: 5)
        }), let pinned = Self.load("cx-pinned", Fx.cxPinned) else { return }
        #expect(free.id == "r03-g25-locked-free")
        #expect(free.locked.isEmpty && !free.certifiedImpossible)
        let solving: State = Fixed.state("10/4/0")
        if case .solved(let witness)? = Self.solve(free) {
            #expect(Self.texts(witness.moves) == ["cut+", "cut+", "g1+"])
            #expect(witness.target == solving)
            #expect(witness.work == 91 && witness.solutionCount == 1)
            #expect(Self.replays(free, witness.moves, from: free.startState, to: solving))
        } else {
            Issue.record("locked-free not solved")
        }
        guard case .unsolvable(let work, let certificate)? = Self.solve(pinned) else {
            Issue.record("cx-pinned not unsolvable")
            return
        }
        #expect(work == 37)
        #expect(certificate?.entries.count == 30)
        #expect(Self.deadEnds(certificate) == [30, 0])
        #expect(Fixed.allStates(pinned).count == 30)
        #expect(Geode.domainSizes(pinned) == [6, 5])
        #expect(certificate?.domainSizes == [6, 5])
        #expect(Self.refusal(pinned, start: solving, budget: Solver.defaultBudget) == .start("board"))
        #expect(Geode.physicalJudge(pinned, solving) == .solved)
        var play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: pinned)
        switch play.apply(.turnRing(ring: "g1", step: 1, tick: 1)) {
        case .success(let outcome): Issue.record("g1+ accepted: \(outcome)")
        case .failure(let rejection): #expect(rejection.reason == .lockedRing)
        }
        #expect(play.state == pinned.startState && play.edits == 0)
    }

    /// Contract test 15 (counterexample 3, its opposite): cx-flag is solved in 3 edits with `contradictsFlag`, the
    /// edits played; a search written here through the shared ring-and-line overload, judging full vectors with
    /// `judge` instead of `physicalJudge`, finds 0 solutions (the physical form finds the one).
    @Test func counterexampleFlagIsContradicted() {
        guard let level = Self.load("cx-flag", Fx.cxFlag) else { return }
        guard case .solved(let witness)? = Self.solve(level) else {
            Issue.record("cx-flag not solved")
            return
        }
        #expect(Self.texts(witness.moves) == ["cut+", "cut+", "g1+"])
        #expect(witness.moveCount == 3)
        #expect(witness.contradictsFlag)
        #expect(Self.replays(level, witness.moves, from: level.startState, to: Fixed.state("10/4/0")))
        #expect(Geode.physicalJudge(level, witness.target) == .solved)
        #expect(Geode.judge(level, witness.target) == .impossible)
        let sizes: [Int] = Geode.domainSizes(level)
        var wraps: [Bool] = []
        for index in 0..<sizes.count { wraps.append(index != 1) }
        let start: [Int] = Self.values(level, level.startState)
        var judged: CheapestDialOutcome?
        var physical: CheapestDialOutcome?
        do {
            judged = try CheapestDialSearch.run(
                sizes: sizes, start: start, wraps: wraps, budget: Solver.defaultBudget,
                keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    guard prefix.count == sizes.count else { return nil }
                    guard let state = Geode.state(level, values: prefix) else { return 0 }
                    return Geode.judge(level, state) == .solved ? nil : 0
                })
            physical = try CheapestDialSearch.run(
                sizes: sizes, start: start, wraps: wraps, budget: Solver.defaultBudget,
                keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    guard prefix.count == sizes.count else { return nil }
                    guard let state = Geode.state(level, values: prefix) else { return 0 }
                    return Geode.physicalJudge(level, state) == .solved ? nil : 0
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

    /// Contract test 16 (counterexample 2; spec §Unit cost against ring-and-line cost): the unit-cost overload with
    /// the same `violated` keeps sd-02 `04/3/0`, sd-04 `350/0/0`, sd-08 `01/1/-1` (edit distances 6, 7, 5; 3 changed
    /// entries each) where the solver keeps `34/3/0`, `350/5/0`, `04/2/-1` (5, 6, 3).
    @Test func unitCostKeepsAFartherTarget() {
        var checked: Int = 0
        for line in Self.unitCostRows {
            let parts: [String] = Self.fields(line)
            guard parts.count == 5, let number = Int(parts[0]) else {
                Issue.record("row \(line)")
                continue
            }
            guard let level = Self.load("sd \(number)", { () throws(GeodeLocksmithError) -> Level in
                try Fx.sd(number)
            }) else { continue }
            var unit: CheapestDialOutcome?
            do {
                unit = try CheapestDialSearch.run(
                    sizes: Geode.domainSizes(level), start: Self.values(level, level.startState),
                    budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in Geode.firstViolation(level, prefix: prefix) })
            } catch {
                Issue.record("\(level.id) unit-cost search refused: \(error)")
            }
            let unitState: State? = unit?.best.flatMap { Geode.state(level, values: $0) }
            #expect(unitState?.line == parts[1], "\(level.id) unit target \(unitState?.line ?? "nil")")
            #expect(unit?.bestChanged == 3, "\(level.id) unit changed")
            if let unitState {
                let distance: Int? = Solver.editDistance(level, from: level.startState, to: unitState)
                #expect(distance.map { String($0) } == parts[2], "\(level.id) unit distance")
                #expect(Geode.physicalJudge(level, unitState) == .solved, "\(level.id) unit target solves")
            }
            guard let witness = Self.witness(Self.solve(level)) else {
                Issue.record("\(level.id) not solved")
                continue
            }
            checked += 1
            #expect(witness.target.line == parts[3], "\(level.id) solver target")
            #expect(String(witness.moveCount) == parts[4], "\(level.id) solver edits")
            #expect(witness.changedEntries == 3, "\(level.id) solver changed")
            #expect(witness.target != unitState, "\(level.id) targets differ")
        }
        #expect(checked == 3)
    }

    /// Contract test 25 (cannot-fire row 3): every finished search of the 26 keeps its certificate; 6³ · 6 · 7 =
    /// 9,072 entries at most (computed from the public constants), below `certificateLimit`.
    @Test func certificatesAreAlwaysKept() {
        var most: Int = Level.normalCount * (2 * Level.maxRings + 1)
        for _ in 0..<Level.maxRings { most *= Level.turnCount }
        #expect(most == 9_072)
        #expect(most < Solver.certificateLimit)
        var kept: Int = 0
        for item in Self.cases() {
            let certificate: ProductRefutation? = Self.certificate(item.result)
            #expect(certificate != nil, "\(item.row.id) certificate kept")
            if certificate != nil { kept += 1 }
            #expect((certificate?.entries.count ?? Int.max) <= most, "\(item.row.id) entries")
            guard let searched = Self.searched(item.level) else { continue }
            #expect(searched.outcome?.search.finished == true, "\(item.row.id) finished")
            #expect(searched.outcome?.search.refutation == certificate, "\(item.row.id) same certificate")
        }
        #expect(kept == 26)
    }

    /// Contract test 26 (cannot-fire row 10): every kept entry holds at most as many values as variables (a solution
    /// exactly as many), each inside its domain; every dead end carries constraint 0 or 1 and a prefix of length ≥ 2;
    /// the certificate's sizes are the level's domain sizes.
    @Test func certificateEntriesStayInsideTheDomains() {
        for item in Self.cases() {
            guard let certificate = Self.certificate(item.result) else {
                Issue.record("\(item.row.id) no certificate")
                continue
            }
            let sizes: [Int] = Geode.domainSizes(item.level)
            #expect(certificate.domainSizes == sizes, "\(item.row.id) sizes")
            var outside: Int = 0
            for entry in certificate.entries {
                let values: [Int]
                switch entry {
                case .deadEnd(let prefix, let constraint):
                    if prefix.count > sizes.count || prefix.count < 2 || constraint < 0 || constraint > 1 {
                        outside += 1
                    }
                    values = prefix
                case .solution(let setting):
                    if setting.count != sizes.count { outside += 1 }
                    values = setting
                }
                for index in 0..<min(values.count, sizes.count)
                    where values[index] < 0 || values[index] >= sizes[index] { outside += 1 }
            }
            #expect(outside == 0, "\(item.row.id) entries outside the domains")
        }
    }

    // MARK: - Tests part 4 (T-014)

    /// Contract test 29 (FR-008; User Story 4 scenario 1): on the 18 solvable levels the contrast is the first move of
    /// `moves(in: target)` (the first free ring turned +1) with `physicalJudge` of the edited state, neither solved
    /// nor impossible, and its text equals the row; fx-small g1+ `missing:-1.1`, locked g1+ `excess:1.0`, sd-08 g2+
    /// `missing:-1.-1` (g1 locked).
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
            #expect(contrast.move == puzzle.moves(in: witness.target).first, "\(item.row.id) first listed move")
            if let free = level.freeRings.first {
                #expect(contrast.move == .turnRing(ring: free, step: 1), "\(item.row.id) first free ring +1")
            }
            if let state = puzzle.apply(contrast.move, to: witness.target) {
                #expect(contrast.reason == Geode.physicalJudge(level, state), "\(item.row.id) reason")
            } else {
                Issue.record("\(item.row.id) contrast move not applicable")
            }
            #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(item.row.id) reason kind")
            #expect(Self.contrastText(contrast) == item.row.contrast, "\(item.row.id) text")
            #expect(Solver.contrast(level, target: witness.target) == contrast, "\(item.row.id) internal contrast")
            named[item.row.id] = Self.contrastText(contrast)
        }
        #expect(contrasts == 18)
        #expect(named["r03-g25-fx-small"] == "g1+ missing:-1.1")
        #expect(named["r03-g25-locked"] == "g1+ excess:1.0")
        #expect(named["r03-g25-sd-08"] == "g2+ missing:-1.-1")
    }
}
