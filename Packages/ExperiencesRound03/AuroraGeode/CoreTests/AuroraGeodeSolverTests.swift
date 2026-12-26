// AuroraGeodeSolverTests — feature R03-G23-02 T-R03G2302-005, -006, -008, -010 and -013 (agent C) (User Stories
// 1 … 4; SC-R03G2302-001 … 005, 007, 008; contracts/solver.md §Tests rows 1 … 23; plan §Reasons that cannot fire).
// The fixture API of the gate (`AuroraGeodeModelRow`, `AuroraGeodeSolverFixtures`; read by the replay tests and the
// probe) and the 23 tests of `AuroraGeodeSolver`.
//
// Fixtures (deterministic; no random source, clock or floating point): R03-G23-01's nine small fixed levels
// (`AuroraGeodeFixtures`, read-only), the data-only levels `r03-g23-cx-boxed`, `r03-g23-cx-detour` (budget parameter,
// default 3), `r03-g23-cx-flag` (locked's data with `certifiedImpossible`) and `r03-g23-worst` (data-model.md §Test
// levels), and the twelve seeded levels `r03-g23-sf-01` … `-12` as literals: the model drew them once with seed 2302
// and the fixtures' LCG; no seed is drawn at run time, so every test is a pure function of these literals.
//
// Every expected value is the independent g2302 model's (`report.py`; prediction digest `f5a7c8a3…`): the 24 small
// rows and the worst row of spec §Model predictions in `rowLines`, the budget boundaries, the refusals, the
// fingerprints, the validator counts and the counterexamples. A value that differs is traced to its cause in the
// model or the code, never re-pinned to the Swift output. The two oracles are the committed `AuroraGeodeReference`
// (plain enumeration through `AuroraGeodeFixtures.allSettings`, plain breadth-first `reachable`), never the solver.
//
// Row line: `id;verdict;edits|-;solutions;searchWork;states;entries|-;target|-;witness edits joined by ,|-;contrast|-`
// with edits as `s<k> turn <aim>` / `s<k> step <direction>` and the contrast as `<edit> <canonical judgement>`
// (for example `s0 turn 0 dark:2.0`). `searchWork` is the enumeration's work, `states` the walk's discovered settings
// (0 when no walk ran), so the work is their sum; a stranded row carries the reachable count as `states`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// One row of the model's level table (spec §Model predictions), parsed from one `;`-separated line.
struct AuroraGeodeModelRow: Sendable, Equatable {
    let id: String
    let verdict: String
    let edits: Int?
    let solutions: Int
    let searchWork: Int
    let states: Int
    let entries: Int?
    let target: String?
    let witness: [String]
    let contrast: String?
    init?(line: String) {
        var fields: [String] = []
        var current: String = ""
        for character in line {
            if character == ";" {
                fields.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        fields.append(current)
        guard fields.count == 10, let solutions = Int(fields[3]), let searchWork = Int(fields[4]),
              let states = Int(fields[5]) else { return nil }
        id = fields[0]
        verdict = fields[1]
        edits = fields[2] == "-" ? nil : Int(fields[2])
        self.solutions = solutions
        self.searchWork = searchWork
        self.states = states
        entries = fields[6] == "-" ? nil : Int(fields[6])
        target = fields[7] == "-" ? nil : fields[7]
        var parts: [String] = []
        if fields[8] != "-" {
            var piece: String = ""
            for character in fields[8] {
                if character == "," {
                    parts.append(piece)
                    piece = ""
                } else {
                    piece.append(character)
                }
            }
            parts.append(piece)
        }
        witness = parts
        contrast = fields[9] == "-" ? nil : fields[9]
    }

    /// The model's total work: search work plus discovered settings.
    var work: Int { searchWork + states }
}

/// The shared solver fixtures of R03-G23-02 (see the file header).
enum AuroraGeodeSolverFixtures {
    typealias Level = AuroraGeodeLevel
    typealias E = AuroraGeodeError

    /// r03-g23-cx-boxed (counterexample 1): crystal 4 × 4 without cuts, free s0 `1.1/0` boxed in by the locked
    /// `2.1/0`, `1.2/0`, `2.2/0`; targets E 7, N 7, S 1; budget 3. Stranded: 2 solving settings, 8 reachable.
    static func boxed() throws(E) -> Level {
        try Level(id: "r03-g23-cx-boxed", width: 4, height: 4, cuts: [0, 0, 0, 0], sourceX: [1, 2, 1, 2],
                  sourceY: [1, 1, 2, 2], aims: [0, 0, 0, 0], locked: [1, 2, 3], targets: [7, 0, 7, 0, 0, 0, 1, 0],
                  budget: 3)
    }

    /// r03-g23-cx-detour (counterexample 2): crystal 5 × 4, cut NE 2, free s0 `1.1/1`, locked s1 `2.2/5`, free s2
    /// `3.1/2`; targets NE 7, N 6, W 3, S 6; budget `budget` (3 by default, the witness needs 4).
    static func detour(budget: Int = 3) throws(E) -> Level {
        try Level(id: "r03-g23-cx-detour", width: 5, height: 4, cuts: [2, 0, 0, 0], sourceX: [1, 2, 3],
                  sourceY: [1, 2, 1], aims: [1, 5, 2], locked: [1], targets: [0, 7, 6, 0, 3, 0, 6, 0], budget: budget)
    }

    /// r03-g23-cx-flag (counterexample 3): r03-g23-locked's data with `certifiedImpossible` true.
    static func flag() throws(E) -> Level {
        try Level(id: "r03-g23-cx-flag", width: 6, height: 5, cuts: [0, 2, 0, 0], sourceX: [5, 4], sourceY: [1, 3],
                  aims: [5, 5], locked: [0], targets: [0, 0, 7, 4, 1, 0, 6, 0], budget: 3, certifiedImpossible: true)
    }

    /// r03-g23-worst: crystal 10 × 10 without cuts (81 interior points), free sources `1.1/0` and `2.1/0`, every
    /// side targeted with all three bands, budget 40; the enumeration half of the two-free-source bound.
    static func worst() throws(E) -> Level {
        try Level(id: "r03-g23-worst", width: 10, height: 10, cuts: [0, 0, 0, 0], sourceX: [1, 2], sourceY: [1, 1],
                  aims: [0, 0], targets: [7, 0, 7, 0, 7, 0, 7, 0], budget: 40)
    }

    /// The twelve seeded levels r03-g23-sf-01 … -12 (spec §Seeded small levels; literals, no seed at run time).
    static func seeded() throws(E) -> [Level] {
        var levels: [Level] = []
        levels.append(try seed("01", 4, 5, cuts: [2, 0, 2, 0], start: "2.1/1,2.4/4", locked: [],
                               targets: [6, 1, 1, 0, 6, 5, 2, 0], budget: 4, flagged: true))
        levels.append(try seed("02", 4, 4, cuts: [2, 1, 1, 1], start: "2.2/5,3.1/6", locked: [0],
                               targets: [0, 3, 6, 4, 1, 2, 5, 0], budget: 2, flagged: true))
        levels.append(try seed("03", 5, 6, cuts: [0, 3, 0, 3], start: "4.5/0", locked: [],
                               targets: [0, 0, 1, 6, 0, 0, 0, 0], budget: 3))
        levels.append(try seed("04", 6, 5, cuts: [2, 0, 3, 0], start: "5.3/3", locked: [],
                               targets: [4, 0, 0, 0, 0, 1, 2, 0], budget: 1))
        levels.append(try seed("05", 6, 5, cuts: [0, 3, 1, 0], start: "3.1/6", locked: [],
                               targets: [6, 0, 0, 0, 0, 1, 2, 0], budget: 3, flagged: true))
        levels.append(try seed("06", 5, 4, cuts: [0, 1, 0, 0], start: "3.2/0,2.3/1", locked: [0],
                               targets: [7, 0, 4, 0, 0, 0, 7, 0], budget: 4))
        levels.append(try seed("07", 5, 4, cuts: [2, 1, 2, 0], start: "1.2/4", locked: [],
                               targets: [0, 1, 1, 2, 0, 4, 0, 0], budget: 3))
        levels.append(try seed("08", 5, 4, cuts: [1, 0, 0, 1], start: "4.3/1", locked: [],
                               targets: [4, 0, 0, 0, 0, 0, 3, 4], budget: 3))
        levels.append(try seed("09", 4, 4, cuts: [1, 0, 2, 1], start: "2.3/2,3.3/6,2.1/7", locked: [0],
                               targets: [1, 1, 7, 0, 4, 3, 6, 4], budget: 5))
        levels.append(try seed("10", 5, 4, cuts: [0, 0, 0, 0], start: "4.2/3", locked: [],
                               targets: [7, 0, 0, 0, 0, 0, 1, 0], budget: 2))
        levels.append(try seed("11", 5, 4, cuts: [0, 1, 1, 0], start: "2.2/2,1.2/0", locked: [0],
                               targets: [1, 0, 3, 4, 0, 0, 0, 0], budget: 3))
        levels.append(try seed("12", 6, 6, cuts: [2, 2, 0, 3], start: "3.4/4", locked: [],
                               targets: [0, 0, 0, 0, 3, 0, 4, 0], budget: 2))
        return levels
    }

    /// The 24 small levels in the spec's table order.
    static func small() throws(E) -> [Level] {
        typealias F = AuroraGeodeFixtures
        var levels: [Level] = try [F.fxSmall(), F.cxOpposite(), F.cxSpill(), F.cxCollide(), F.solo(), F.locked(),
                                   F.plain(), F.bevels(), F.tight(), boxed(), detour(), flag()]
        levels.append(contentsOf: try seeded())
        return levels
    }

    /// The model's rows (spec §Model predictions): the 24 small levels in table order, then r03-g23-worst.
    static let rowLines: [String] = [
        "r03-g23-fx-small;solved;4;2;793;1573;712;3.1/3,2.1/5;"
            + "s0 turn 3,s0 step 5,s1 step 4,s0 step 7;s0 turn 0 dark:2.0",
        "r03-g23-cx-opposite;unsolvable;-;0;89;0;80;-;-;-",
        "r03-g23-cx-spill;unsolvable;-;0;89;0;80;-;-;-",
        "r03-g23-cx-collide;unsolvable;-;0;1937;0;1739;-;-;-",
        "r03-g23-solo;solved;3;1;161;59;152;3.2/1;s0 turn 1,s0 step 6,s0 step 7;s0 turn 0 dark:0.0",
        "r03-g23-locked;solved;2;1;161;36;152;5.1/5,3.4/2;s1 turn 2,s1 step 3;s1 turn 0 dark:2.0",
        "r03-g23-plain;solved;4;2;241;1172;214;3.2/0,2.1/2;"
            + "s0 turn 0,s0 step 7,s1 turn 2,s1 step 7;s0 turn 1 dark:0.2",
        "r03-g23-bevels;solved;2;1;193;25;184;4.2/4;s0 turn 4,s0 step 3;s0 turn 0 dark:3.0",
        "r03-g23-tight;solved;1;1;81;3;72;1.2/1;s0 turn 1;s0 turn 0 dark:0.0",
        "r03-g23-cx-boxed;stranded;-;2;81;8;72;-;-;-",
        "r03-g23-cx-detour;solved;4;6;1921;1492;1741;3.3/1,2.2/5,3.2/2;"
            + "s0 step 0,s0 step 1,s0 step 2,s2 step 2;s0 turn 0 stray:0.0",
        "r03-g23-cx-flag;solved;2;1;161;36;152;5.1/5,3.4/2;s1 turn 2,s1 step 3;s1 turn 0 dark:2.0",
        "r03-g23-sf-01;unsolvable;-;0;969;0;870;-;-;-",
        "r03-g23-sf-02;unsolvable;-;0;73;0;64;-;-;-",
        "r03-g23-sf-03;solved;2;3;121;20;112;4.4/3;s0 turn 3,s0 step 6;s0 turn 0 dark:2.0",
        "r03-g23-sf-04;solved;1;4;137;7;128;5.3/6;s0 turn 6;s0 turn 0 dark:0.2",
        "r03-g23-sf-05;unsolvable;-;0;145;0;136;-;-;-",
        "r03-g23-sf-06;solved;3;3;105;74;96;3.2/0,2.1/6;s1 turn 6,s1 step 5,s1 step 7;s1 turn 0 dark:6.1",
        "r03-g23-sf-07;solved;3;1;89;55;80;3.1/3;s0 turn 3,s0 step 0,s0 step 7;s0 turn 0 dark:1.0",
        "r03-g23-sf-08;solved;3;2;105;70;96;2.1/7;s0 turn 7,s0 step 5,s0 step 5;s0 turn 0 dark:0.2",
        "r03-g23-sf-09;solved;4;2;793;1080;694;2.3/2,3.1/5,2.1/2;"
            + "s1 turn 5,s1 step 5,s1 step 7,s2 turn 2;s1 turn 0 dark:5.0",
        "r03-g23-sf-10;solved;2;1;105;18;96;4.1/0;s0 turn 0,s0 step 6;s0 turn 1 dark:0.2",
        "r03-g23-sf-11;solved;3;1;105;49;96;2.2/2,3.1/2;s1 turn 2,s1 step 7,s1 step 0;s1 turn 0 dark:0.0",
        "r03-g23-sf-12;solved;2;4;169;54;160;2.3/5;s0 turn 5,s0 step 5;s0 turn 0 dark:4.0",
        "r03-g23-worst;unsolvable;-;0;425745;0;-;-;-;-",
    ]

    /// Every parsed row, in `rowLines` order (an unreadable line is skipped and caught by the table test's count).
    static func rows() -> [AuroraGeodeModelRow] {
        var result: [AuroraGeodeModelRow] = []
        for line in rowLines {
            if let row = AuroraGeodeModelRow(line: line) { result.append(row) }
        }
        return result
    }

    /// The row of level `id`, or nil.
    static func row(_ id: String) -> AuroraGeodeModelRow? {
        for row in rows() where row.id == id { return row }
        return nil
    }

    /// `s<k> turn <aim>` or `s<k> step <direction>`.
    static func editText(_ level: Level, _ edit: AuroraGeodeEdit) -> String {
        let kind: String = edit.kind == .turn ? "turn" : "step"
        return "s\(edit.source) \(kind) \(edit.direction)"
    }

    /// The plain count: settings of `AuroraGeodeFixtures.allSettings(level)` whose physical reference judgement is
    /// "solved" (the flag ignored).
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for setting in AuroraGeodeFixtures.allSettings(level)
        where AuroraGeodeReference.judgeText(level, setting) == "solved" {
            count += 1
        }
        return count
    }

    /// The witness of `solve(level)` when it is `solved` or `trivial`, else nil.
    static func solved(_ level: Level) throws -> AuroraGeodeWitness? {
        switch try AuroraGeodeSolver.solve(level) {
        case let .solved(witness), let .trivial(witness): witness
        default: nil
        }
    }

    /// One seeded level from its literal data (start line parsed by `AuroraGeodeFixtures.setting`).
    private static func seed(_ number: String, _ width: Int, _ height: Int, cuts: [Int], start: String,
                             locked: [Int], targets: [Int], budget: Int, flagged: Bool = false) throws(E) -> Level {
        var xs: [Int] = []
        var ys: [Int] = []
        var aims: [Int] = []
        for source in AuroraGeodeFixtures.setting(start).sources {
            xs.append(source.x)
            ys.append(source.y)
            aims.append(source.aim)
        }
        return try Level(id: "r03-g23-sf-" + number, width: width, height: height, cuts: cuts, sourceX: xs,
                         sourceY: ys, aims: aims, locked: locked, targets: targets, budget: budget,
                         certifiedImpossible: flagged)
    }
}

@Suite struct AuroraGeodeSolverTests {
    typealias Level = AuroraGeodeLevel
    typealias Fixtures = AuroraGeodeSolverFixtures
    typealias Reference = AuroraGeodeReference
    typealias Solver = AuroraGeodeSolver
    typealias SolverResult = AuroraGeodeSolverResult

    // MARK: - Helpers

    /// The verdict name of a result.
    static func verdict(_ result: SolverResult) -> String {
        switch result {
        case .solved: "solved"
        case .trivial: "trivial"
        case .stranded: "stranded"
        case .unsolvable: "unsolvable"
        case .undecided: "undecided"
        }
    }

    /// The total work of a result.
    static func work(_ result: SolverResult) -> Int {
        switch result {
        case let .solved(witness), let .trivial(witness): witness.work
        case let .stranded(_, _, work, _), let .unsolvable(work, _), let .undecided(work): work
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: SolverResult) -> AuroraGeodeWitness? {
        switch result {
        case let .solved(witness), let .trivial(witness): witness
        default: nil
        }
    }

    /// The kept certificate of a result (nil for undecided).
    static func certificate(_ result: SolverResult) -> ProductRefutation? {
        switch result {
        case let .solved(witness), let .trivial(witness): witness.certificate
        case let .stranded(_, _, _, certificate), let .unsolvable(_, certificate): certificate
        case .undecided: nil
        }
    }

    /// The solution count a result proves (0 for unsolvable and undecided).
    static func solutions(_ result: SolverResult) -> Int {
        switch result {
        case let .solved(witness), let .trivial(witness): witness.solutionCount
        case let .stranded(count, _, _, _): count
        case .unsolvable, .undecided: 0
        }
    }

    /// (search work, discovered settings) of a decided result.
    static func parts(_ result: SolverResult) -> (search: Int, states: Int) {
        switch result {
        case let .solved(witness), let .trivial(witness): (search: witness.searchWork, states: witness.states)
        case let .stranded(_, reachable, work, _): (search: work - reachable, states: reachable)
        case let .unsolvable(work, _), let .undecided(work): (search: work, states: 0)
        }
    }

    /// `<edit> <canonical judgement>` of a contrast.
    static func contrastText(_ level: Level, _ contrast: AuroraGeodeContrast?) -> String? {
        guard let contrast else { return nil }
        return Fixtures.editText(level, contrast.move) + " " + contrast.reason.canonicalText
    }

    /// The edit texts of a move list.
    static func texts(_ level: Level, _ moves: [AuroraGeodeEdit]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(Fixtures.editText(level, move)) }
        return result
    }

    /// The dead-end counts per constraint 0, 1, 2 of a certificate.
    static func deadEnds(_ certificate: ProductRefutation) -> [Int] {
        var counts: [Int] = [0, 0, 0]
        for entry in certificate.entries {
            if case let .deadEnd(_, constraint) = entry, constraint >= 0, constraint < 3 { counts[constraint] += 1 }
        }
        return counts
    }

    /// The small level `id`, or nil.
    static func level(_ id: String) throws -> Level? {
        for level in try Fixtures.small() where level.id == id { return level }
        return nil
    }

    /// The solver's refusal for a request, or nil when it is accepted (plain `catch` on the typed throw).
    static func refusal(_ level: Level, start: AuroraGeodeSetting?, budget: Int) -> AuroraGeodeSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The play actions of an edit list, ticks 1, 2, … (source ids `s<k>`).
    static func actions(_ moves: [AuroraGeodeEdit]) -> [AuroraGeodeAction] {
        var result: [AuroraGeodeAction] = []
        for index in 0..<moves.count {
            let move: AuroraGeodeEdit = moves[index]
            let id: String = "s\(move.source)"
            switch move.kind {
            case .turn: result.append(.turn(source: id, aim: move.direction, tick: index + 1))
            case .step: result.append(.step(source: id, direction: move.direction, tick: index + 1))
            }
        }
        return result
    }

    /// Whether two sources of `setting` share a point.
    static func collides(_ setting: AuroraGeodeSetting) -> Bool {
        let sources: [AuroraGeodeSource] = setting.sources
        for later in 0..<sources.count {
            for earlier in 0..<later where sources[earlier].x == sources[later].x
                && sources[earlier].y == sources[later].y {
                return true
            }
        }
        return false
    }

    // MARK: - Tests

    /// Contract 1 (SC-R03G2302-001): the 24 small levels against the model's rows; the seeded split 3 / 3 / 6.
    @Test func smallLevelTableMatchesTheModel() throws {
        let levels: [Level] = try Fixtures.small()
        #expect(levels.count == 24)
        #expect(Fixtures.rows().count == 25)
        var split: [String: [String]] = ["unsolvable": [], "unique": [], "several": []]
        for level in levels {
            let row: AuroraGeodeModelRow = try #require(Fixtures.row(level.id), "\(level.id): no row")
            let result: SolverResult = try Solver.solve(level)
            let id: String = level.id
            #expect(Self.verdict(result) == row.verdict, "\(id)")
            #expect(Self.solutions(result) == row.solutions, "\(id)")
            #expect(Self.parts(result).search == row.searchWork, "\(id)")
            #expect(Self.parts(result).states == row.states, "\(id)")
            #expect(Self.work(result) == row.work, "\(id)")
            #expect(Self.certificate(result)?.entries.count == row.entries, "\(id)")
            let witness: AuroraGeodeWitness? = Self.witness(result)
            #expect(witness?.moveCount == row.edits, "\(id)")
            #expect(witness.map { Reference.line($0.target) } == row.target, "\(id)")
            #expect(witness.map { Self.texts(level, $0.moves) } ?? [] == row.witness, "\(id)")
            #expect(Self.contrastText(level, witness?.contrast) == row.contrast, "\(id)")
            if id.hasPrefix("r03-g23-sf-") {
                var kind: String = row.solutions == 1 ? "unique" : "several"
                if row.verdict == "unsolvable" { kind = "unsolvable" }
                split[kind, default: []].append(String(id.suffix(2)))
            }
        }
        #expect(split["unsolvable"] == ["01", "02", "05"])
        #expect(split["unique"] == ["07", "10", "11"])
        #expect(split["several"]?.count == 6)
    }

    /// Contract 2 (SC-R03G2302-003; FR-R03G2302-005): the 13 budget boundaries of the shared budget rule.
    @Test func budgetBoundariesFollowTheSharedBudgetRule() throws {
        typealias F = AuroraGeodeFixtures
        let cases: [(level: Level, budget: Int, verdict: String)] = [
            (level: try F.fxSmall(), budget: 1, verdict: "undecided"),
            (level: try F.fxSmall(), budget: 792, verdict: "undecided"),
            (level: try F.fxSmall(), budget: 793, verdict: "undecided"),
            (level: try F.fxSmall(), budget: 2_365, verdict: "undecided"),
            (level: try F.fxSmall(), budget: 2_366, verdict: "solved"),
            (level: try F.cxCollide(), budget: 1_936, verdict: "undecided"),
            (level: try F.cxCollide(), budget: 1_937, verdict: "unsolvable"),
            (level: try F.tight(), budget: 83, verdict: "undecided"),
            (level: try F.tight(), budget: 84, verdict: "solved"),
            (level: try Fixtures.boxed(), budget: 88, verdict: "undecided"),
            (level: try Fixtures.boxed(), budget: 89, verdict: "stranded"),
            (level: try Fixtures.detour(), budget: 3_412, verdict: "undecided"),
            (level: try Fixtures.detour(), budget: 3_413, verdict: "solved"),
        ]
        #expect(cases.count == 13)
        for entry in cases {
            let result: SolverResult = try Solver.solve(entry.level, budget: entry.budget)
            #expect(Self.verdict(result) == entry.verdict, "\(entry.level.id) at \(entry.budget)")
            #expect(Self.work(result) == entry.budget, "\(entry.level.id) at \(entry.budget)")
        }
    }

    /// Contract 3 (FR-R03G2302-011; SC-R03G2302-003): the 11 refusals, each before any work.
    @Test func invalidRequestsAreRefusedBeforeAnyWork() throws {
        let small: Level = try AuroraGeodeFixtures.fxSmall()
        let locked: Level = try AuroraGeodeFixtures.locked()
        let one: AuroraGeodeSetting = AuroraGeodeFixtures.setting("3.3/2")
        var refusals: [AuroraGeodeSolverError?] = []
        refusals.append(Self.refusal(small, start: nil, budget: 0))
        refusals.append(Self.refusal(small, start: nil, budget: 100_000_001))
        refusals.append(Self.refusal(small, start: one, budget: 0))
        let starts: [String] = ["3.3/2", "3.3/2,3.1/5,1.1/0", "3.3/8,3.1/5", "3.3/-1,3.1/5", "3.4/2,3.1/5",
                                "0.2/2,3.1/5", "3.1/2,3.1/5"]
        for line in starts {
            refusals.append(Self.refusal(small, start: AuroraGeodeFixtures.setting(line), budget: 1_000_000))
        }
        refusals.append(Self.refusal(locked, start: AuroraGeodeFixtures.setting("5.1/4,4.3/5"), budget: 1_000_000))
        var expected: [AuroraGeodeSolverError?] = [.budget(0), .budget(100_000_001), .budget(0)]
        for _ in 0..<8 { expected.append(.start("board")) }
        #expect(refusals.count == 11)
        #expect(refusals == expected)
        for refusal in refusals { #expect(refusal?.reasonCode == "r3-g23.solver") }
        #expect(AuroraGeodeSolverError.budget(0).reasonCode == "r3-g23.solver")
        #expect(Self.refusal(small, start: nil, budget: 100_000_000) == nil)
    }

    /// Contract 4: locked from the accepted board `5.1/5,2.2/0` solves in 3 edits, work 161 + 89 = 250.
    @Test func lockedLevelSolvesFromAnAcceptedBoard() throws {
        let level: Level = try AuroraGeodeFixtures.locked()
        let board: AuroraGeodeSetting = AuroraGeodeFixtures.setting("5.1/5,2.2/0")
        #expect(AuroraGeodePuzzle(level: level).isBoard(board))
        let result: SolverResult = try Solver.solve(level, start: board)
        #expect(Self.verdict(result) == "solved")
        let witness: AuroraGeodeWitness = try #require(Self.witness(result))
        #expect(Self.texts(level, witness.moves) == ["s1 turn 2", "s1 step 1", "s1 step 2"])
        #expect(witness.searchWork == 161)
        #expect(witness.states == 89)
        #expect(witness.work == 250)
        #expect(Reference.line(witness.target) == "5.1/5,3.4/2")
        let reached: AuroraGeodeSetting? = PuzzleReplay.replayed(AuroraGeodePuzzle(level: level),
                                                                 moves: witness.moves, from: board)
        #expect(reached == witness.target)
        #expect(AuroraGeodeCrystal.physicalJudge(level, witness.target) == .solved)
    }

    /// Contract 5 (clarify Q12): the constants and the omitted budget.
    @Test func omittedBudgetEqualsTheDefault() throws {
        #expect(Solver.defaultBudget == 1_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(AuroraGeodeLevel.maxBudget == 40)
        #expect(Solver.certificateLimit == 65_536)
        let level: Level = try AuroraGeodeFixtures.fxSmall()
        let omitted: SolverResult = try Solver.solve(level)
        let explicit: SolverResult = try Solver.solve(level, budget: 1_000_000)
        #expect(omitted == explicit)
        #expect(Self.work(omitted) == 2_366)
    }

    /// Contract 6 (US4-3): fx-small from its solving setting `3.1/3,2.1/5` is trivial, work 793 + 1 = 794.
    @Test func solvedStartGivesATrivialWitness() throws {
        let level: Level = try AuroraGeodeFixtures.fxSmall()
        let start: AuroraGeodeSetting = AuroraGeodeFixtures.setting("3.1/3,2.1/5")
        let result: SolverResult = try Solver.solve(level, start: start)
        #expect(Self.verdict(result) == "trivial")
        let witness: AuroraGeodeWitness = try #require(Self.witness(result))
        #expect(witness.moves.isEmpty)
        #expect(witness.moveCount == 0)
        #expect(witness.target == start)
        #expect(witness.searchWork == 793)
        #expect(witness.states == 1)
        #expect(witness.work == 794)
        #expect(Self.contrastText(level, witness.contrast) == "s0 turn 0 dark:2.0")
        let own: AuroraGeodeWitness = try #require(try Fixtures.solved(level))
        #expect(witness.certificate == own.certificate)
        #expect(witness.solutionCount == own.solutionCount)
        #expect(PuzzleReplay.replayed(AuroraGeodePuzzle(level: level), moves: [], from: start) == start)
    }

    /// Contract 7 (SC-R03G2302-002): the solution count equals the plain enumeration on the 24.
    @Test func solutionCountsEqualThePlainEnumeration() throws {
        for level in try Fixtures.small() {
            let result: SolverResult = try Solver.solve(level)
            #expect(Self.solutions(result) == Fixtures.plainCount(level), "\(level.id)")
        }
    }

    /// Contract 8: the witness length equals the least breadth-first depth of a solving setting; every small level
    /// but cx-boxed reaches all its settings (cx-boxed 8 of 48).
    @Test func witnessLengthsEqualTheBreadthFirstReach() throws {
        for level in try Fixtures.small() {
            let reach: [AuroraGeodeSetting: Int] = Reference.reachable(level)
            let all: Int = AuroraGeodeFixtures.allSettings(level).count
            if level.id == "r03-g23-cx-boxed" {
                #expect(reach.count == 8)
                #expect(all == 48)
            } else {
                #expect(reach.count == all, "\(level.id)")
            }
            var least: Int? = nil
            for (setting, depth) in reach where Reference.judgeText(level, setting) == "solved" {
                least = min(least ?? depth, depth)
            }
            let result: SolverResult = try Solver.solve(level)
            #expect(Self.witness(result)?.moveCount == least, "\(level.id)")
        }
    }

    /// Contract 9 (FR-R03G2302-002; analyze A15): on all 38,232 full vectors of the 24, `firstViolation` is 0
    /// exactly for a collision, else nil when solved, 1 when dark, 2 when stray.
    @Test func fullVectorsAgreeWithThePhysicalJudgement() throws {
        var total: Int = 0
        for level in try Fixtures.small() {
            let sizes: [Int] = AuroraGeodeCrystal.domainSizes(level)
            var count: Int = 1
            for size in sizes { count *= size }
            var mismatches: Int = 0
            var values: [Int] = Array(repeating: 0, count: sizes.count)
            for _ in 0..<count {
                let found: Int? = AuroraGeodeCrystal.firstViolation(level, prefix: values)
                if let setting = AuroraGeodeCrystal.setting(level, values: values) {
                    let expected: Int?
                    if Self.collides(setting) {
                        expected = 0
                    } else {
                        switch AuroraGeodeCrystal.physicalJudge(level, setting) {
                        case .solved: expected = nil
                        case .dark: expected = 1
                        case .stray: expected = 2
                        case .impossible: expected = -1
                        }
                    }
                    if found != expected { mismatches += 1 }
                } else {
                    mismatches += 1
                }
                var position: Int = sizes.count - 1
                while position >= 0 {
                    values[position] += 1
                    if values[position] < sizes[position] { break }
                    values[position] = 0
                    position -= 1
                }
            }
            #expect(mismatches == 0, "\(level.id): \(mismatches) of \(count) vectors")
            total += count
        }
        #expect(total == 38_232)
    }

    /// Contract 10 (amendment P3; US4-1, US4-2): on the 17 solved small levels the contrast is the first listed move
    /// of the target (a turn of the first free source to aim 0, or 1 when it holds 0) with the physical judgement.
    @Test func contrastIsTheFirstListedMoveOnEverySolvedLevel() throws {
        var solvedLevels: Int = 0
        for level in try Fixtures.small() {
            guard let witness = try Fixtures.solved(level) else { continue }
            solvedLevels += 1
            let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
            let contrast: AuroraGeodeContrast = try #require(witness.contrast, "\(level.id)")
            #expect(contrast.move == puzzle.moves(in: witness.target).first, "\(level.id)")
            let free: Int = try #require(level.freeSources.first)
            let aim: Int = witness.target.sources[free].aim == 0 ? 1 : 0
            #expect(contrast.move == AuroraGeodeEdit(source: free, kind: .turn, direction: aim), "\(level.id)")
            let edited: AuroraGeodeSetting = try #require(puzzle.apply(contrast.move, to: witness.target))
            #expect(contrast.reason == AuroraGeodeCrystal.physicalJudge(level, edited), "\(level.id)")
            #expect(contrast.reason != .solved, "\(level.id)")
            #expect(contrast.reason != .impossible, "\(level.id)")
        }
        #expect(solvedLevels == 17)
        let small: Level = try AuroraGeodeFixtures.fxSmall()
        let plain: Level = try AuroraGeodeFixtures.plain()
        let detour: Level = try Fixtures.detour()
        #expect(Self.contrastText(small, try Fixtures.solved(small)?.contrast) == "s0 turn 0 dark:2.0")
        #expect(Self.contrastText(plain, try Fixtures.solved(plain)?.contrast) == "s0 turn 1 dark:0.2")
        #expect(Self.contrastText(detour, try Fixtures.solved(detour)?.contrast) == "s0 turn 0 stray:0.0")
    }

    /// Contract 11 (counterexample 1; US3-2; analyze A7): cx-boxed is stranded, not unsolvable and not solved.
    @Test func boxedCounterexampleIsStrandedNotUnsolvable() throws {
        let level: Level = try Fixtures.boxed()
        let result: SolverResult = try Solver.solve(level)
        guard case let .stranded(count, reachable, work, kept) = result else {
            Issue.record("cx-boxed: \(Self.verdict(result))")
            return
        }
        #expect(count == 2)
        #expect(reachable == 8)
        #expect(work == 89)
        let certificate: ProductRefutation = try #require(kept)
        #expect(certificate.entries.count == 72)
        #expect(Self.deadEnds(certificate) == [24, 39, 7])
        #expect(certificate.solutions.count == 2)
        do {
            #expect(try AuroraGeodeReplay.verifyCertificate(level, certificate) == 2)
        } catch {
            Issue.record("cx-boxed certificate refused: \(error)")
        }
        let reach: [AuroraGeodeSetting: Int] = Reference.reachable(level)
        #expect(reach.count == 8)
        #expect(reach[level.startSetting] == 0)
        let start: [AuroraGeodeSource] = level.startSetting.sources
        for (setting, depth) in reach {
            #expect(Reference.judgeText(level, setting) != "solved", "\(Reference.line(setting))")
            #expect(Array(setting.sources.dropFirst()) == Array(start.dropFirst()))
            #expect(setting.sources[0].x == 1 && setting.sources[0].y == 1)
            #expect(depth == (setting == level.startSetting ? 0 : 1))
        }
        var aims: [Int] = []
        for setting in reach.keys { aims.append(setting.sources[0].aim) }
        #expect(aims.sorted() == [0, 1, 2, 3, 4, 5, 6, 7])
        var solving: [String] = []
        for setting in AuroraGeodeFixtures.allSettings(level) where Reference.judgeText(level, setting) == "solved" {
            let source: AuroraGeodeSource = setting.sources[0]
            solving.append("\(source.x).\(source.y)/\(source.aim)")
        }
        #expect(solving.sorted() == ["2.3/2", "3.3/2"])
    }

    /// Contract 12 (counterexample 2; analyze A7): cx-detour needs 4 edits against its budget 3.
    @Test func detourCounterexampleNeedsMoreEditsThanItsBudget() throws {
        let level: Level = try Fixtures.detour()
        let result: SolverResult = try Solver.solve(level)
        #expect(Self.verdict(result) == "solved")
        let witness: AuroraGeodeWitness = try #require(Self.witness(result))
        #expect(Self.texts(level, witness.moves) == ["s0 step 0", "s0 step 1", "s0 step 2", "s2 step 2"])
        #expect(level.budget == 3)
        #expect(witness.moveCount > level.budget)
        #expect(witness.solutionCount == 6)
        #expect(witness.searchWork == 1_921)
        #expect(witness.states == 1_492)
        #expect(witness.work == 3_413)
        #expect(Self.contrastText(level, witness.contrast) == "s0 turn 0 stray:0.0")
        var play: AuroraGeodePlay = AuroraGeodePlay(level: level)
        let actions: [AuroraGeodeAction] = Self.actions(witness.moves)
        for index in 0..<3 {
            if case let .failure(rejection) = play.apply(actions[index]) {
                Issue.record("cx-detour edit \(index + 1) refused: \(rejection.reason)")
            }
        }
        switch play.apply(actions[3]) {
        case let .failure(rejection): #expect(rejection.reason == .budgetExhausted)
        case .success: Issue.record("cx-detour: the fourth edit was accepted")
        }
        var within: Int = 0
        for (setting, depth) in Reference.reachable(level) where depth <= 3 {
            within += 1
            #expect(Reference.judgeText(level, setting) != "solved", "\(Reference.line(setting))")
        }
        #expect(within == 667)
        #expect(!AuroraGeodeReplay.verify(level, witness: witness))
        let roomy: Level = try Fixtures.detour(budget: 4)
        let wider: AuroraGeodeWitness = try #require(try Fixtures.solved(roomy))
        #expect(wider.moves == witness.moves)
        #expect(AuroraGeodeReplay.verify(roomy, witness: wider))
    }

    /// Contract 13 (counterexample 3; analyze A7): cx-flag's flag is contradicted by a witness.
    @Test func flagCounterexampleIsContradictedByAWitness() throws {
        let level: Level = try Fixtures.flag()
        let result: SolverResult = try Solver.solve(level)
        #expect(Self.verdict(result) == "solved")
        let witness: AuroraGeodeWitness = try #require(Self.witness(result))
        #expect(Self.texts(level, witness.moves) == ["s1 turn 2", "s1 step 3"])
        #expect(witness.solutionCount == 1)
        #expect(witness.work == 197)
        #expect(witness.certificate?.entries.count == 152)
        #expect(witness.contradictsFlag)
        var play: AuroraGeodePlay = AuroraGeodePlay(level: level)
        var actions: [AuroraGeodeAction] = Self.actions(witness.moves)
        actions.append(.commit(tick: witness.moves.count + 1))
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("cx-flag action refused: \(rejection.reason)")
            }
        }
        #expect(play.outcome == .impossible)
        #expect(play.setting == witness.target)
        var certifiedSolved: Int = 0
        for setting in AuroraGeodeFixtures.allSettings(level)
        where Reference.judgeText(level, setting, certified: level.certifiedImpossible) == "solved" {
            certifiedSolved += 1
        }
        #expect(certifiedSolved == 0)
        #expect(Fixtures.plainCount(level) == 1)
    }

    /// Contract 14: the data-only and seeded levels load with the model's full fingerprints.
    @Test func testLevelsLoadWithTheModelFingerprints() throws {
        let expected: [(id: String, fingerprint: String)] = [
            (id: "r03-g23-cx-boxed", fingerprint: "4d617598e72e60ce1fa782bf628c23284e0e3588f575c9827497037109cdf853"),
            (id: "r03-g23-cx-detour", fingerprint: "f82980bbb180276c75e962a8d40614b34a20670db251cef88d93a57de4b3dbb9"),
            (id: "r03-g23-cx-flag", fingerprint: "6ee0d60d377010c850bd24a8cd0cd39124a49cb72e84ecf60df942de32b8d88f"),
            (id: "r03-g23-worst", fingerprint: "3f91b0995bcec19be557adb6730486305133064715f1ae52ca677db96ca5b6e7"),
            (id: "r03-g23-sf-01", fingerprint: "41b3e423fabaf436cdc524ab23c46e2d4e81ce498500b1711d6d3a4b6308401b"),
            (id: "r03-g23-sf-02", fingerprint: "9aee25461246651a2e4aab67b0844074db88e0f4ae305fa8ef376dce3dad06b8"),
            (id: "r03-g23-sf-03", fingerprint: "00baf59fe50aba6c79caba01c059f2e884a7437e3574662d157178cbb8b09130"),
            (id: "r03-g23-sf-04", fingerprint: "9abe062c8a43e8b2d493a7fe664c25e5c4dcc2136839b397b5b973a6cfa06651"),
            (id: "r03-g23-sf-05", fingerprint: "8f61353a2a25230f82d151cb7f19d5214460c27c4bfd0ba38fb94bf390dabb50"),
            (id: "r03-g23-sf-06", fingerprint: "c5ececd6cdf0543d5399142109f332bb5065aab5c502b7cfbf2e0f50325bb4df"),
            (id: "r03-g23-sf-07", fingerprint: "2eda49fb3c642886c8dd8d66a6a25d35c6fbf2508ade6bdaa61cdf5935707d92"),
            (id: "r03-g23-sf-08", fingerprint: "508acc27b6c9f6de43afec0432bdc265f7b22c2fb78ef7375806ac4afc480f44"),
            (id: "r03-g23-sf-09", fingerprint: "37ea2e48935ee9615b497c37012671c4d1ae42c8f322cbed045c027265747f7e"),
            (id: "r03-g23-sf-10", fingerprint: "c39cee2484798dc0abe4c6348cf15de63f7caf6cdaebb110adf4d059cd55c574"),
            (id: "r03-g23-sf-11", fingerprint: "805a14ee68399325d66c9628f672b0b329b3bd4c2ba177908de0ea10fd87705f"),
            (id: "r03-g23-sf-12", fingerprint: "2dd5e961e58e7401bff8114c0524bde71c955a6027a303b53d7040cfb13fe576"),
        ]
        var levels: [Level] = []
        do {
            levels.append(try Fixtures.boxed())
            levels.append(try Fixtures.detour())
            levels.append(try Fixtures.flag())
            levels.append(try Fixtures.worst())
            levels.append(contentsOf: try Fixtures.seeded())
        } catch {
            Issue.record("a test level was refused: \(error)")
            return
        }
        #expect(levels.count == expected.count)
        for index in 0..<min(levels.count, expected.count) {
            let level: Level = levels[index]
            print("PROBE fingerprint \(level.id) \(level.fingerprint)")
            #expect(level.id == expected[index].id)
            #expect(level.fingerprint == expected[index].fingerprint, "\(level.id)")
        }
        #expect(levels[2].certifiedImpossible)
        #expect(!levels[0].certifiedImpossible && !levels[1].certifiedImpossible && !levels[3].certifiedImpossible)
    }

    /// Contract 15 (SC-R03G2302-007; FR-R03G2302-012): `PuzzleValidator.certify` (uniqueness `.goal`, the level
    /// budget as maximum length) agrees on the 7 unique, fitting, unflagged witness levels.
    @Test func validatorAgreesOnWitnessLevels() throws {
        let cases: [(id: String, explored: Int)] = [
            (id: "r03-g23-solo", explored: 152), (id: "r03-g23-locked", explored: 123),
            (id: "r03-g23-bevels", explored: 135), (id: "r03-g23-tight", explored: 13),
            (id: "r03-g23-sf-07", explored: 66), (id: "r03-g23-sf-10", explored: 51),
            (id: "r03-g23-sf-11", explored: 67),
        ]
        for entry in cases {
            let level: Level = try #require(try Self.level(entry.id), "\(entry.id)")
            let witness: AuroraGeodeWitness = try #require(try Fixtures.solved(level), "\(entry.id)")
            let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: level.budget, maxBranching: 64,
                                                            nodeBudget: FairnessBudget.maxNodes)
            let stored: PuzzleLevel<AuroraGeodePuzzle> = try PuzzleLevel<AuroraGeodePuzzle>(
                rulesID: puzzle.rulesID, start: puzzle.start, solution: witness.moves, uniqueness: .goal,
                budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: puzzle)
            #expect(certificate.verdict == .valid, "\(entry.id)")
            #expect(certificate.shortest == witness.moveCount, "\(entry.id)")
            #expect(certificate.solvedStates == 1, "\(entry.id)")
            #expect(certificate.explored == entry.explored, "\(entry.id)")
        }
    }

    /// Contract 16 (US2-5): wide is undecided at 10,000; its enumeration needs 397,550,497 nodes > `maxBudget`.
    @Test func wideLevelIsUndecidedAtTenThousand() throws {
        let level: Level = try AuroraGeodeFixtures.wide()
        let sizes: [Int] = AuroraGeodeCrystal.domainSizes(level)
        #expect(sizes.count == 8)
        let interior: Int = sizes.count > 1 ? sizes[1] : 0
        #expect(interior == 73)
        let perPrefix: Int = AuroraGeodeLevel.compassCount + AuroraGeodeLevel.compassCount * interior
        #expect(perPrefix == 592)
        let live: [Int] = [1, 89, 7_764, 663_684]
        var nodes: Int = 1
        for count in live { nodes += count * perPrefix }
        #expect(nodes == 397_550_497)
        #expect(nodes > Solver.maxBudget)
        #expect(try Solver.solve(level, budget: 10_000) == .undecided(work: 10_000))
    }

    /// Contract 17 (cannot-fire rows 1 and 2; analyze A10): the shared steps never refuse beyond the budget.
    @Test func sharedStepsNeverRefuseBeyondTheBudget() throws {
        for level in try Fixtures.small() {
            let observed = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
            let search: ProductSearchOutcome = try #require(observed.search, "\(level.id): no search")
            #expect(search.finished, "\(level.id)")
            #expect(observed.sizes == AuroraGeodeCrystal.domainSizes(level), "\(level.id)")
            if search.solutionCount == 0 {
                #expect(observed.walk == nil && observed.walkBudget == nil, "\(level.id)")
            } else {
                #expect(observed.walk != nil, "\(level.id)")
                #expect(observed.walkBudget == Solver.defaultBudget - search.work, "\(level.id)")
            }
            if case .undecided = observed.result { Issue.record("\(level.id): undecided at the default budget") }
        }
        let small: Level = try AuroraGeodeFixtures.fxSmall()
        let short = try Solver.searched(small, start: nil, budget: 793)
        #expect(short.result == .undecided(work: 793))
        #expect(short.search?.finished == true)
        #expect(short.search?.work == 793)
        #expect(short.walk == nil)
        #expect(short.walkBudget == nil)
        let wide = try Solver.searched(try AuroraGeodeFixtures.wide(), start: nil, budget: 1_000)
        #expect(wide.result == .undecided(work: 1_000))
        let wideSearch: ProductSearchOutcome = try #require(wide.search)
        #expect(!wideSearch.finished)
        #expect(wideSearch.work == 1_000)
        #expect(wide.walk == nil)
        #expect(wide.walkBudget == nil)
    }

    /// Contract 18 (cannot-fire row 3): every target of the 17 solved small levels is solved physically.
    @Test func everyTargetIsSolvedPhysically() throws {
        var solvedLevels: Int = 0
        for level in try Fixtures.small() {
            guard let witness = try Fixtures.solved(level) else { continue }
            solvedLevels += 1
            #expect(AuroraGeodeCrystal.physicalJudge(level, witness.target) == .solved, "\(level.id)")
            #expect(AuroraGeodePuzzle(level: level).isSolved(witness.target), "\(level.id)")
            #expect(Reference.judgeText(level, witness.target) == "solved", "\(level.id)")
        }
        #expect(solvedLevels == 17)
    }

    /// Contract 19 (cannot-fire row 4; analyze A10): no level's own start is trivial; wide judged without a search.
    @Test func levelStartsAreNeverTrivial() throws {
        for level in try Fixtures.small() {
            if case .trivial = try Solver.solve(level) { Issue.record("\(level.id): trivial") }
            #expect(AuroraGeodeCrystal.physicalJudge(level, level.startSetting) != .solved, "\(level.id)")
        }
        let wide: Level = try AuroraGeodeFixtures.wide()
        #expect(AuroraGeodeCrystal.physicalJudge(wide, wide.startSetting) != .solved)
    }

    /// Contract 20 (cannot-fire row 6; FR-R03G2302-004): every witness edit names a free source and a listed move,
    /// and the replay from the origin ends at the target; fx-small and locked (US1-1, US1-2) played end `solved`.
    @Test func witnessesNeverEditALockedSourceAndReplay() throws {
        for level in try Fixtures.small() {
            guard let witness = try Fixtures.solved(level) else { continue }
            let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: level)
            var state: AuroraGeodeSetting = level.startSetting
            for move in witness.moves {
                #expect(level.freeSources.contains(move.source), "\(level.id)")
                #expect(!level.locked.contains(move.source), "\(level.id)")
                #expect(puzzle.moves(in: state).contains(move), "\(level.id)")
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id): a witness edit was refused")
                    break
                }
                state = next
            }
            #expect(state == witness.target, "\(level.id)")
            #expect(PuzzleReplay.replayed(puzzle, moves: witness.moves, from: level.startSetting) == witness.target,
                    "\(level.id)")
        }
        let plays: [(level: Level, target: String, work: Int)] = [
            (level: try AuroraGeodeFixtures.fxSmall(), target: "3.1/3,2.1/5", work: 2_366),
            (level: try AuroraGeodeFixtures.locked(), target: "5.1/5,3.4/2", work: 197),
        ]
        for entry in plays {
            let witness: AuroraGeodeWitness = try #require(try Fixtures.solved(entry.level))
            #expect(Reference.line(witness.target) == entry.target)
            #expect(witness.work == entry.work)
            var play: AuroraGeodePlay = AuroraGeodePlay(level: entry.level)
            var actions: [AuroraGeodeAction] = Self.actions(witness.moves)
            actions.append(.commit(tick: witness.moves.count + 1))
            for action in actions {
                if case let .failure(rejection) = play.apply(action) {
                    Issue.record("\(entry.level.id): \(rejection.reason)")
                }
            }
            #expect(play.outcome == .solved, "\(entry.level.id)")
            #expect(play.setting == witness.target, "\(entry.level.id)")
        }
    }

    /// Contract 21 (cannot-fire rows 8 and 9): every kept certificate entry has at most 2F values, each inside its
    /// domain, and every proper-prefix dead end carries constraint 0 or 2.
    @Test func certificateEntriesStayInsideTheDomains() throws {
        var kept: Int = 0
        for level in try Fixtures.small() {
            let sizes: [Int] = AuroraGeodeCrystal.domainSizes(level)
            #expect(sizes.count == 2 * level.freeSources.count, "\(level.id)")
            let certificate: ProductRefutation = try #require(Self.certificate(try Solver.solve(level)),
                                                              "\(level.id)")
            kept += 1
            #expect(certificate.domainSizes == sizes, "\(level.id)")
            var outside: Int = 0
            var properOne: Int = 0
            for entry in certificate.entries {
                let values: [Int]
                switch entry {
                case let .deadEnd(prefix, constraint):
                    values = prefix
                    if prefix.count < sizes.count && constraint != 0 && constraint != 2 { properOne += 1 }
                    if constraint < 0 || constraint > 2 { outside += 1 }
                case let .solution(setting):
                    values = setting
                    if setting.count != sizes.count { outside += 1 }
                }
                if values.count > sizes.count { outside += 1 }
                for index in 0..<min(values.count, sizes.count)
                where values[index] < 0 || values[index] >= sizes[index] {
                    outside += 1
                }
            }
            #expect(outside == 0, "\(level.id)")
            #expect(properOne == 0, "\(level.id)")
        }
        #expect(kept == 24)
    }

    /// Contract 22 (cannot-fire row 10): 1 + 656 + 648 · 656 + 648 · 640 = 840,465 < 1,000,000 from public constants.
    @Test func defaultBudgetDecidesTwoFreeSources() throws {
        let compass: Int = AuroraGeodeLevel.compassCount
        let side: Int = AuroraGeodeLevel.maxSide - 1
        let interior: Int = side * side
        #expect(interior == 81)
        let sizes: [Int] = [compass, interior, compass, interior]
        var nodes: Int = 1
        var live: Int = 1
        for size in sizes {
            live *= size
            nodes += live
        }
        #expect(nodes == 1 + 656 + 648 * 656)
        #expect(nodes == 425_745)
        var boards: Int = 1
        var free: Int = interior
        for _ in 0..<2 {
            boards *= compass * free
            free -= 1
        }
        #expect(boards == 648 * 640)
        #expect(boards == 414_720)
        #expect(nodes + boards == 840_465)
        #expect(nodes + boards < Solver.defaultBudget)
    }

    /// Contract 23 (cannot-fire row 11): cx-boxed at 88 is undecided (the walk unfinished), at 89 stranded (the walk
    /// exhausted with reachable 8, within its rest of 8); at the default budget reachable 8 lies below the rest.
    @Test func strandedIsNeverABudgetStop() throws {
        let level: Level = try Fixtures.boxed()
        let stopped = try Solver.searched(level, start: nil, budget: 88)
        #expect(stopped.result == .undecided(work: 88))
        #expect(stopped.walkBudget == 7)
        #expect(stopped.walk == .unfinished(explored: 7))
        let done = try Solver.searched(level, start: nil, budget: 89)
        #expect(Self.verdict(done.result) == "stranded")
        #expect(done.walkBudget == 8)
        #expect(done.walk == .exhausted(explored: 8))
        if case let .stranded(_, reachable, work, _) = done.result {
            #expect(reachable == 8)
            #expect(work == 89)
            #expect(reachable <= done.walkBudget ?? 0)
        }
        let roomy = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
        if case let .stranded(_, reachable, _, _) = roomy.result {
            #expect(reachable == 8)
            #expect(reachable < roomy.walkBudget ?? 0)
        } else {
            Issue.record("cx-boxed at the default budget: \(Self.verdict(roomy.result))")
        }
    }
}
