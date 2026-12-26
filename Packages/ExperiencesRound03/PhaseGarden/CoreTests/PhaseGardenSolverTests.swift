// PhaseGardenSolverTests — feature R03-G21-02 T-R03G2102-006, -008 and -011 (agent C) (User Stories 1, 2 and 4;
// FR-R03G2102-001 … 008, 011; SC-R03G2102-001 … 003, 005, 008; contracts/solver.md §Tests). The solver side of
// Phase Garden's deterministic solver, written before the solver from the contract and the independent model's
// predictions (spec §Model predictions; prediction digest f346dcd0…):
// - part 1: the data-only fixtures and the twelve seeded levels; the 24-row model table (verdict, witness edits,
//   solution count, work, certificate entries, dead ends per constraint, target and its physical judgement, contrast);
//   the plain-count and plain-reach oracles; witnesses applied edit by edit; the acceptance scenarios of User Story 1;
//   the three counterexamples (wrong judges stop after one node; a dishonest flag; an edit is one slot change);
// - part 2: the 12 budget boundaries, the defaults and the tree bound, the refusals, the board rule, one decision per
//   loop slot and the reasons that cannot fire (plan §Reasons that cannot fire, rows 1 … 4, 9, 10);
// - part 3: the contrast of every level, the skip cases, the trivial starts and the locked-slot rule.
//
// Shared fixture API (used by PhaseGardenReplayTests and PhaseGardenSolverProbeTests): `BloomModelRow`,
// `BloomSolverFixtures` (`fxB2()`, `cxFlag()`, `cxLine()`, `sfID(_:)`, `make(…)`, `sf(_:)`, `smallLevels()`,
// `plainCount(_:)`, `plainReach(_:from:)`, `table`, `rows()`, `wideAt20k`). `r03-g21-wide` is searched only at budget
// 20,000, once per process in `wideAt20k`; a reader records an Issue when it is nil. Expected values are the model's;
// a mismatch is traced in research §Tuning, never re-pinned to the Swift output. No seed at run time, no clock, no
// floating point. Explicit types, plain loops, flat literals.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// One row of spec §Model predictions: a level's result from its own start, as the independent model gives it.
struct BloomModelRow: Sendable {
    /// The level id ("r03-g21-…").
    let id: String
    /// "solved" or "unsolvable" (from the level's start).
    let kind: String
    /// The witness edits, "s<k> <flower>" (`calm` or `f<i>`), free slot ascending; [] when unsolvable.
    let edits: [String]
    /// The number of syncing loops.
    let solutions: Int
    /// The search work (nodes visited, equal to the timeline runs).
    let work: Int
    /// The certificate entries.
    let entries: Int
    /// The dead ends per constraint, [constraint 0, constraint 1].
    let deadEnds: [Int]
    /// The target loop line; nil when unsolvable.
    let target: String?
    /// The target's physical judgement ("synced:<T>"); nil when unsolvable.
    let judgement: String?
    /// The contrast, "s<k> <flower> <judgement>"; nil for none.
    let contrast: String?
}

/// The solver's test levels and the plain oracles, shared by the solver, replay and probe suites.
enum BloomSolverFixtures {
    typealias Level = PhaseGardenLevel
    typealias E = PhaseGardenError
    typealias F = PhaseGardenFixtures

    // MARK: Data-only levels

    /// r03-g21-fx-b2 (data-only): fx-small's data with budget 2 (model fingerprint d36bdda3…). The witness needs 3
    /// edits, so the play refuses its third edit with `budgetExhausted`.
    static func fxB2() throws(E) -> Level {
        try Level(id: "r03-g21-fx-b2", periods: [8, 12, 9], phases: [0, 0, 1], stamina: [1, 1, 0], linkFrom: [1],
                  linkTo: [2], linkNudge: [1], loop: 6, gusts: [0, 1, 0, 1, 0, 1], locked: [], hold: 4, horizon: 24,
                  budget: 2)
    }

    /// r03-g21-cx-flag (data-only, counterexample 2): cx-cascade's data with `certifiedImpossible` true (model
    /// fingerprint 23528a0f…). The physical search still finds "22" (synced:3).
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g21-cx-flag", periods: [6, 5], phases: [3, 4], stamina: [0, 1], linkFrom: [0], linkTo: [1],
                  linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 1, horizon: 6, budget: 3,
                  certifiedImpossible: true)
    }

    /// r03-g21-cx-line (data-only, counterexample 3): cycles 4, 8, 4, phases 1, 0, 1, stamina 2, 1, 2, links (0, 2, 1)
    /// and (1, 0, 1), loop 4, start "3012", hold 3, horizon 17, budget 2 (model fingerprint b3c0ab02…).
    static func cxLine() throws(E) -> Level {
        try Level(id: "r03-g21-cx-line", periods: [4, 8, 4], phases: [1, 0, 1], stamina: [2, 1, 2], linkFrom: [0, 1],
                  linkTo: [2, 0], linkNudge: [1, 1], loop: 4, gusts: [3, 0, 1, 2], locked: [], hold: 3, horizon: 17,
                  budget: 2)
    }

    // MARK: Seeded levels

    /// The id of seeded level `number`: "r03-g21-sf-<nn>" (two digits). Cost O(1).
    static func sfID(_ number: Int) -> String {
        number < 10 ? "r03-g21-sf-0\(number)" : "r03-g21-sf-\(number)"
    }

    /// A seeded level through the level initializer: id ``sfID(_:)``, links as `[from, to, nudge]`, `flagged` as
    /// `certifiedImpossible`. Cost: the initializer's.
    static func make(_ number: Int, periods: [Int], phases: [Int], stamina: [Int], links: [[Int]], loop: Int,
                     start: [Int], locked: [Int], hold: Int, horizon: Int, budget: Int,
                     flagged: Bool) throws(E) -> Level {
        var from: [Int] = []
        var to: [Int] = []
        var nudge: [Int] = []
        for link in links where link.count == 3 {
            from.append(link[0])
            to.append(link[1])
            nudge.append(link[2])
        }
        return try Level(id: sfID(number), periods: periods, phases: phases, stamina: stamina, linkFrom: from,
                         linkTo: to, linkNudge: nudge, loop: loop, gusts: start, locked: locked, hold: hold,
                         horizon: horizon, budget: budget, certifiedImpossible: flagged)
    }

    /// Links from a flat list of (from, to, nudge) triples.
    private static func triples(_ flat: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        var index: Int = 0
        while index + 2 < flat.count {
            result.append([flat[index], flat[index + 1], flat[index + 2]])
            index += 3
        }
        return result
    }

    /// Seeded level r03-g21-sf-<n> for n in 1 … 12, the literals of spec §Model predictions (drawn once by the model
    /// with seed 2102; no seed at run time). Any other n is a precondition failure.
    static func sf(_ n: Int) throws(E) -> Level {
        switch n {
        case 1:
            return try make(1, periods: [5, 5, 8], phases: [4, 3, 1], stamina: [1, 2, 0], links: triples([0, 2, 1]),
                            loop: 2, start: [1, 2], locked: [], hold: 0, horizon: 16, budget: 1, flagged: false)
        case 2:
            return try make(2, periods: [10, 5, 9], phases: [4, 1, 2], stamina: [0, 1, 1], links: triples([2, 1, 3]),
                            loop: 5, start: [2, 1, 0, 3, 2], locked: [], hold: 1, horizon: 9, budget: 1,
                            flagged: false)
        case 3:
            return try make(3, periods: [8, 9, 7], phases: [3, 7, 0], stamina: [1, 2, 0],
                            links: triples([1, 2, 1, 2, 0, 1]), loop: 2, start: [1, 0], locked: [], hold: 0,
                            horizon: 30, budget: 2, flagged: true)
        case 4:
            return try make(4, periods: [5, 10, 10], phases: [1, 3, 0], stamina: [0, 0, 1], links: triples([1, 0, 1]),
                            loop: 2, start: [0, 2], locked: [1], hold: 1, horizon: 10, budget: 6, flagged: true)
        case 5:
            return try make(5, periods: [9, 8, 3], phases: [7, 1, 1], stamina: [1, 0, 0], links: triples([2, 1, 1]),
                            loop: 3, start: [1, 2, 1], locked: [], hold: 1, horizon: 15, budget: 5, flagged: true)
        case 6:
            return try make(6, periods: [6, 4], phases: [2, 0], stamina: [0, 1], links: triples([]), loop: 4,
                            start: [2, 2, 1, 1], locked: [], hold: 2, horizon: 37, budget: 3, flagged: false)
        case 7:
            return try make(7, periods: [4, 7], phases: [3, 3], stamina: [2, 0], links: triples([0, 1, 2]), loop: 5,
                            start: [1, 1, 0, 0, 1], locked: [2], hold: 2, horizon: 19, budget: 1, flagged: false)
        case 8:
            return try make(8, periods: [6, 7, 6], phases: [2, 1, 0], stamina: [0, 1, 0],
                            links: triples([1, 0, 1, 1, 2, 3]), loop: 5, start: [1, 0, 0, 3, 2], locked: [3],
                            hold: 1, horizon: 20, budget: 4, flagged: false)
        case 9:
            return try make(9, periods: [3, 7], phases: [2, 1], stamina: [2, 2], links: triples([]), loop: 3,
                            start: [0, 1, 1], locked: [], hold: 2, horizon: 16, budget: 1, flagged: false)
        case 10:
            return try make(10, periods: [9, 7, 8], phases: [3, 3, 5], stamina: [0, 0, 0], links: triples([2, 0, 3]),
                            loop: 2, start: [3, 0], locked: [1], hold: 3, horizon: 20, budget: 3, flagged: false)
        case 11:
            return try make(11, periods: [6, 8, 4], phases: [4, 4, 2], stamina: [1, 1, 1],
                            links: triples([1, 2, 2, 2, 1, 1]), loop: 2, start: [3, 2], locked: [], hold: 3,
                            horizon: 26, budget: 1, flagged: false)
        case 12:
            return try make(12, periods: [10, 6, 9], phases: [6, 4, 5], stamina: [2, 2, 1], links: triples([2, 1, 1]),
                            loop: 2, start: [2, 1], locked: [], hold: 2, horizon: 26, budget: 1, flagged: false)
        default:
            preconditionFailure("no seeded level \(n)")
        }
    }

    /// The 24 small levels in the table's order: the nine fixed levels but `wide`, fx-b2, cx-flag, cx-line,
    /// sf-01 … 12. Cost: 24 initializers.
    static func smallLevels() throws(E) -> [Level] {
        var result: [Level] = [try F.fxSmall(), try F.cxCascade(), try F.cxWilt(), try F.cxLate(), try F.pair(),
                               try F.trio(), try F.quad(), try F.locked(), try F.tight(), try fxB2(), try cxFlag(),
                               try cxLine()]
        for number in 1...12 { result.append(try sf(number)) }
        return result
    }

    // MARK: Plain oracles

    /// The number of loops of `IndependentGarden.allLoops` whose plain run judges "synced:…" (physical; the flag is
    /// ignored). Cost: one plain run per loop ((n + 1)^free runs).
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for values in IndependentGarden.allLoops(level)
        where IndependentGarden.run(level, values).judgement.hasPrefix("synced:") {
            count += 1
        }
        return count
    }

    /// The fewest single edits (one free slot set to any other value 0 … n) from the full loop `start` to every loop
    /// it reaches, keyed by `IndependentGarden.line`, breadth-first. Cost O(loops × free × n).
    static func plainReach(_ level: Level, from start: [Int]) -> [String: Int] {
        let n: Int = level.periods.count
        var free: [Int] = []
        for slot in 0..<level.loop where !level.locked.contains(slot) { free.append(slot) }
        var distance: [String: Int] = [IndependentGarden.line(start): 0]
        var queue: [[Int]] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: [Int] = queue[head]
            head += 1
            let here: Int = distance[IndependentGarden.line(current)] ?? 0
            for slot in free {
                for value in 0...n where value != current[slot] {
                    var next: [Int] = current
                    next[slot] = value
                    let key: String = IndependentGarden.line(next)
                    if distance[key] == nil {
                        distance[key] = here + 1
                        queue.append(next)
                    }
                }
            }
        }
        return distance
    }

    // MARK: Model table

    /// The 24 rows of spec §Model predictions in ``smallLevels()`` order, one ";"-separated line each: id; kind;
    /// edits (","-separated); solutions; work; entries; dead ends "c0,c1"; target; judgement; contrast (empty for
    /// none).
    static let table: [String] = [
        "r03-g21-fx-small;solved;s1 f1,s3 f1,s5 f1;68;5033;3775;0,3707;020202;synced:8;s0 f0 wilted:8:2",
        "r03-g21-cx-cascade;solved;s0 f1,s1 f1;1;13;9;0,8;22;synced:3;s0 calm wilted:3:0",
        "r03-g21-cx-wilt;unsolvable;;0;4;3;0,3;;;",
        "r03-g21-cx-late;unsolvable;;0;13;9;3,6;;;",
        "r03-g21-pair;solved;s1 f1,s2 calm;2;40;27;0,25;220;synced:5;s0 calm wilted:5:0",
        "r03-g21-trio;solved;s1 f0,s2 f0;3;337;253;0,250;1110;synced:6;s0 calm wilted:6:1",
        "r03-g21-quad;solved;s0 calm,s1 f1,s3 f1;9;781;625;0,616;0202;synced:8;s0 f0 wilted:6:2",
        "r03-g21-locked;solved;s0 calm;16;25;19;0,3;02102;synced:2;s0 f0 wilted:1:0",
        "r03-g21-tight;solved;s2 calm;5;40;27;6,16;100;synced:4;s0 calm unsynced",
        "r03-g21-fx-b2;solved;s1 f1,s3 f1,s5 f1;68;5033;3775;0,3707;020202;synced:8;s0 f0 wilted:8:2",
        "r03-g21-cx-flag;solved;s0 f1,s1 f1;1;13;9;0,8;22;synced:3;s0 calm wilted:3:0",
        "r03-g21-cx-line;solved;s0 calm;45;341;256;0,211;0012;synced:7;s0 f0 wilted:7:0",
        "r03-g21-sf-01;solved;s0 calm;1;21;16;0,15;02;synced:6;s0 f0 wilted:5:0",
        "r03-g21-sf-02;solved;s1 calm;173;1093;820;0,647;20032;synced:6;s0 f0 wilted:5:0",
        "r03-g21-sf-03;unsolvable;;0;21;16;0,16;;;",
        "r03-g21-sf-04;unsolvable;;0;5;4;0,4;;;",
        "r03-g21-sf-05;unsolvable;;0;17;13;0,13;;;",
        "r03-g21-sf-06;solved;s0 calm;33;91;61;0,28;0211;synced:3;s0 f1 wilted:3:0",
        "r03-g21-sf-07;solved;s0 f1;27;49;33;0,6;21001;synced:1;s0 calm wilted:2:1",
        "r03-g21-sf-08;solved;s0 f1,s2 f1;28;109;82;0,54;20232;synced:4;s0 calm wilted:4:0",
        "r03-g21-sf-09;solved;s1 calm;8;40;27;0,19;001;synced:6;s0 f0 wilted:5:0",
        "r03-g21-sf-10;solved;s0 f1;1;5;4;0,3;20;synced:3;s0 calm wilted:3:0",
        "r03-g21-sf-11;solved;s0 calm;5;21;16;0,11;02;synced:2;s0 f0 wilted:5:0",
        "r03-g21-sf-12;solved;s1 f1;1;21;16;0,15;22;synced:4;s0 calm wilted:10:1",
    ]

    /// The rows of ``table``, parsed in a loop. A malformed line gives a row whose id is "malformed".
    static func rows() -> [BloomModelRow] {
        var result: [BloomModelRow] = []
        for line in table {
            let parts: [String] = line.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 10 else {
                result.append(BloomModelRow(id: "malformed", kind: "", edits: [], solutions: -1, work: -1,
                                            entries: -1, deadEnds: [], target: nil, judgement: nil, contrast: nil))
                continue
            }
            var edits: [String] = []
            for edit in parts[2].split(separator: ",") { edits.append(String(edit)) }
            var deadEnds: [Int] = []
            for count in parts[6].split(separator: ",") { deadEnds.append(Int(count) ?? -1) }
            result.append(BloomModelRow(id: parts[0], kind: parts[1], edits: edits, solutions: Int(parts[3]) ?? -1,
                                        work: Int(parts[4]) ?? -1, entries: Int(parts[5]) ?? -1, deadEnds: deadEnds,
                                        target: parts[7].isEmpty ? nil : parts[7],
                                        judgement: parts[8].isEmpty ? nil : parts[8],
                                        contrast: parts[9].isEmpty ? nil : parts[9]))
        }
        return result
    }

    /// `r03-g21-wide` searched once per process at budget 20,000 (never at a larger budget; clarify C4); nil when the
    /// level or the search throws, and every reader records an Issue then.
    static let wideAt20k: (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)? =
        try? PhaseGardenSolver.searched(try PhaseGardenFixtures.wide(), start: nil, budget: 20_000)
}

@Suite struct PhaseGardenSolverTests {
    typealias Level = PhaseGardenLevel
    typealias Run = PhaseGardenRun
    typealias Solver = PhaseGardenSolver
    typealias Fixture = PhaseGardenFixtures
    typealias Bloom = BloomSolverFixtures
    typealias Searched = (result: BloomSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)

    // MARK: Helpers

    /// The play's flower id of `value`: "calm" for 0, "f<k>" for value k + 1.
    static func flowerText(_ value: Int) -> String {
        value == 0 ? "calm" : "f\(value - 1)"
    }

    /// "s<k> <flower>".
    static func editText(_ edit: GustEdit) -> String {
        "s\(edit.slot) " + flowerText(edit.value)
    }

    /// "s<k> <flower> <judgement>", or nil.
    static func contrastText(_ contrast: BloomContrast?) -> String? {
        guard let found = contrast else { return nil }
        return editText(found.move) + " " + found.reason.canonicalText
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: BloomSolverResult) -> BloomWitness? {
        switch result {
        case let .solved(found), let .trivial(found):
            return found
        case .unsolvable, .undecided:
            return nil
        }
    }

    /// "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: BloomSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The work of any result.
    static func work(_ result: BloomSolverResult) -> Int {
        switch result {
        case let .solved(found), let .trivial(found):
            return found.work
        case let .unsolvable(work, _), let .undecided(work):
            return work
        }
    }

    /// The certificate of a decided result.
    static func certificate(_ result: BloomSolverResult) -> ProductRefutation? {
        switch result {
        case let .solved(found), let .trivial(found):
            return found.certificate
        case let .unsolvable(_, certificate):
            return certificate
        case .undecided:
            return nil
        }
    }

    /// The dead ends of `certificate` per constraint, [c0, c1].
    static func deadEnds(_ certificate: ProductRefutation?) -> [Int] {
        var counts: [Int] = [0, 0]
        for entry in certificate?.entries ?? [] {
            if case let .deadEnd(_, constraint) = entry, constraint >= 0, constraint < 2 { counts[constraint] += 1 }
        }
        return counts
    }

    /// Whether `judgement` is `synced`.
    static func isSynced(_ judgement: BloomJudgement) -> Bool {
        if case .synced = judgement { return true }
        return false
    }

    /// The whole tree of `sizes`: Σ over k = 0 … F of the product of the first k sizes.
    static func tree(_ sizes: [Int]) -> Int {
        var total: Int = 1
        var layer: Int = 1
        for size in sizes {
            layer *= size
            total += layer
        }
        return total
    }

    /// The free-slot values of a full loop.
    static func freeValues(_ level: Level, _ values: [Int]) -> [Int] {
        var result: [Int] = []
        for slot in level.freeSlots { result.append(values[slot]) }
        return result
    }

    /// A wrong judge of counterexample 1: every prefix judged by the whole physical run, undecided free slots read
    /// calm (`calm` true) or as the level's start values; unsynced violates 0, wilted 1, synced nothing.
    static func wrongJudge(_ level: Level, calm: Bool, prefix: [Int]) -> Int? {
        var values: [Int] = level.gusts
        let free: [Int] = level.freeSlots
        for position in 0..<free.count {
            if position < prefix.count {
                values[free[position]] = prefix[position]
            } else if calm {
                values[free[position]] = 0
            }
        }
        switch Run.physicalJudge(level, GustLoop(values: values)) {
        case .synced: return nil
        case .wilted: return 1
        case .unsynced, .impossible: return 0
        }
    }

    /// The five non-board starts: fx-small with 5 values, with 7, with a value 4, with −1; locked with s1 changed.
    static func nonBoardStarts() throws(PhaseGardenError) -> [(level: Level, start: GustLoop)] {
        let small: Level = try Fixture.fxSmall()
        let locked: Level = try Fixture.locked()
        var result: [(level: Level, start: GustLoop)] = []
        result.append((small, GustLoop(values: [0, 1, 0, 1, 0])))
        result.append((small, GustLoop(values: [0, 1, 0, 1, 0, 1, 0])))
        result.append((small, GustLoop(values: [0, 1, 0, 1, 0, 4])))
        result.append((small, GustLoop(values: [0, 1, 0, 1, 0, -1])))
        result.append((locked, GustLoop(values: [2, 1, 1, 0, 2])))
        return result
    }

    // MARK: Part 1 — fixtures, model table, oracles, witnesses (T-R03G2102-006)

    @Test func dataOnlyFixturesMatchTheModel() {
        do {
            let b2: Level = try Bloom.fxB2()
            let flag: Level = try Bloom.cxFlag()
            let line: Level = try Bloom.cxLine()
            print("PhaseGardenSolverTests fingerprint fx-b2 \(b2.fingerprint)")
            print("PhaseGardenSolverTests fingerprint cx-flag \(flag.fingerprint)")
            print("PhaseGardenSolverTests fingerprint cx-line \(line.fingerprint)")
            #expect(b2.fingerprint == "d36bdda38f8e4acb608d342f8b016336e6c05d4345655609687d9ad94f8c65a5")
            #expect(flag.fingerprint == "23528a0f4ecec147e207c20969761fc0681bbf372b3e68a1d69efc8ec4afb9e8")
            #expect(flag.certifiedImpossible)
            #expect(line.fingerprint == "b3c0ab02f77e39e2bb66743c99322bb7fd104bfd651589e9a24d1bcdaad86eea")
        } catch {
            Issue.record("data-only fixture refused: \(error)")
        }
        let seeded: [String] = [
            "f5ee94d879735fa61cdd179ca5188d6c9a9d5c02cac20466f1c825a03ad59c66",
            "43f26935099f1c347a18ccbb08db688e8660d16601e45a62003e38e43ad32f79",
            "3a51485f2f40ab26904e1bacfdfca24197ea40a117351f189af46f9cee7e601e",
            "81b4d50b823013d8ebb0a258bfaee9dd64a7854adbc7d08aacdf28891bc741a9",
            "730c2f8e505c8b16e17f6a5bae46da206194f5233c9f29970cb364b11c1f88d0",
            "8e6815b8edbbbab8f37160d284e07af0d4e3998c4631d267dcf16e4ab0f76460",
            "29ed0ceed1fe7363f37916b4c72983da3a9864d8bd2285e515d91f93d9d9c733",
            "ec5e4007b139e23511a0202907f1181c8e00ad6b0bb758ee1f13d3a41019f25b",
            "7e707c5405b65e7eca40b650efb9f337cb0ab83350ff65dd9435b0c9e40fb78a",
            "6a9e31eb976aa6dc488e5bf0f7a4c1462bd9b405e494afad0737c477ec98b17f",
            "da2be62769db058bb40464e3ac36e9bc2e540a86bc7c9f07f40722776091b37b",
            "39bd7fe2df94ead8964b90a35a0aebad76c66e5f9353f16a2d44f5f6e5a5b9ef",
        ]
        for number in 1...12 {
            do {
                let level: Level = try Bloom.sf(number)
                #expect(level.id == Bloom.sfID(number))
                #expect(level.fingerprint == seeded[number - 1], "fingerprint \(level.id)")
                #expect(level.certifiedImpossible == (number >= 3 && number <= 5), "flag \(level.id)")
            } catch {
                Issue.record("seeded level \(number) refused: \(error)")
            }
        }
        #expect(Bloom.sfID(1) == "r03-g21-sf-01")
        #expect(Bloom.sfID(12) == "r03-g21-sf-12")
    }

    @Test func modelTableHoldsOnEveryLevel() {
        let rows: [BloomModelRow] = Bloom.rows()
        #expect(rows.count == 24)
        do {
            let levels: [Level] = try Bloom.smallLevels()
            #expect(levels.count == 24)
            for index in 0..<min(levels.count, rows.count) {
                let level: Level = levels[index]
                let row: BloomModelRow = rows[index]
                #expect(level.id == row.id)
                let result: BloomSolverResult = try Solver.solve(level)
                #expect(Self.kind(result) == row.kind, "kind \(row.id)")
                #expect(Self.work(result) == row.work, "work \(row.id)")
                let certificate: ProductRefutation? = Self.certificate(result)
                #expect(certificate?.entries.count == row.entries, "entries \(row.id)")
                #expect(Self.deadEnds(certificate) == row.deadEnds, "dead ends \(row.id)")
                #expect((certificate?.solutions.count ?? -1) == row.solutions, "certificate solutions \(row.id)")
                if let found = Self.witness(result) {
                    var edits: [String] = []
                    for move in found.moves { edits.append(Self.editText(move)) }
                    #expect(edits == row.edits, "edits \(row.id)")
                    #expect(found.solutionCount == row.solutions, "solutions \(row.id)")
                    #expect(found.target.line == row.target, "target \(row.id)")
                    #expect(Run.physicalJudge(level, found.target).canonicalText == row.judgement,
                            "judgement \(row.id)")
                    #expect(Self.contrastText(found.contrast) == row.contrast, "contrast \(row.id)")
                } else {
                    #expect(row.target == nil, "no witness \(row.id)")
                    #expect(row.solutions == 0, "no witness \(row.id)")
                }
            }
        } catch {
            Issue.record("model table: \(error)")
        }
    }

    @Test func seededLevelsSplitThreeThreeSix() {
        var unsolvable: [String] = []
        var unique: [String] = []
        var several: [String] = []
        for number in 1...12 {
            do {
                let level: Level = try Bloom.sf(number)
                let result: BloomSolverResult = try Solver.solve(level)
                if let found = Self.witness(result) {
                    if found.isUnique { unique.append(level.id) } else { several.append(level.id) }
                } else if case .unsolvable = result {
                    unsolvable.append(level.id)
                } else {
                    Issue.record("seeded level \(level.id) undecided")
                }
            } catch {
                Issue.record("seeded level \(number): \(error)")
            }
        }
        #expect(unsolvable == [Bloom.sfID(3), Bloom.sfID(4), Bloom.sfID(5)])
        #expect(unique == [Bloom.sfID(1), Bloom.sfID(10), Bloom.sfID(12)])
        #expect(several.count == 6)
    }

    @Test func solutionCountEqualsThePlainCount() {
        do {
            var total: Int = 0
            for level in try Bloom.smallLevels() {
                let result: BloomSolverResult = try Solver.solve(level)
                let plain: Int = Bloom.plainCount(level)
                total += plain
                if let found = Self.witness(result) {
                    #expect(found.solutionCount == plain, "count \(level.id)")
                } else {
                    #expect(plain == 0, "count \(level.id)")
                }
            }
            print("PhaseGardenSolverTests plain syncing loops on the 24: \(total)")
        } catch {
            Issue.record("plain count: \(error)")
        }
    }

    @Test func editCountEqualsThePlainReach() {
        do {
            for level in try Bloom.smallLevels() {
                let result: BloomSolverResult = try Solver.solve(level)
                let reach: [String: Int] = Bloom.plainReach(level, from: level.gusts)
                var nearest: Int? = nil
                for values in IndependentGarden.allLoops(level)
                where IndependentGarden.run(level, values).judgement.hasPrefix("synced:") {
                    let edits: Int = reach[IndependentGarden.line(values)] ?? Int.max
                    nearest = min(nearest ?? Int.max, edits)
                }
                #expect(Self.witness(result)?.moveCount == nearest, "fewest edits \(level.id)")
            }
        } catch {
            Issue.record("plain reach: \(error)")
        }
    }

    @Test func witnessesApplyEditByEditToTheirTarget() {
        do {
            for level in try Bloom.smallLevels() {
                let result: BloomSolverResult = try Solver.solve(level)
                guard let found = Self.witness(result) else { continue }
                let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: level)
                var state: GustLoop = level.startGusts
                var lastSlot: Int = -1
                for move in found.moves {
                    #expect(move.slot > lastSlot, "slot order \(level.id)")
                    lastSlot = move.slot
                    guard let next = puzzle.apply(move, to: state) else {
                        Issue.record("edit \(Self.editText(move)) refused on \(level.id)")
                        break
                    }
                    state = next
                }
                #expect(state == found.target, "target \(level.id)")
                #expect(Self.isSynced(Run.physicalJudge(level, found.target)), "synced \(level.id)")
                #expect(found.moveCount == found.changedEntries, "changed \(level.id)")
                #expect(found.moveCount == found.moves.count)
                #expect(found.isUnique == (found.solutionCount == 1), "unique \(level.id)")
                #expect(found.contradictsFlag == (level.id == "r03-g21-cx-flag"), "flag \(level.id)")
            }
        } catch {
            Issue.record("witnesses: \(error)")
        }
    }

    @Test func fxSmallIsSolvedInThreeEdits() {
        do {
            let level: Level = try Fixture.fxSmall()
            let result: BloomSolverResult = try Solver.solve(level)
            guard case let .solved(found) = result else {
                Issue.record("fx-small: \(result)")
                return
            }
            #expect(found.moves == [GustEdit(slot: 1, value: 2), GustEdit(slot: 3, value: 2),
                                    GustEdit(slot: 5, value: 2)])
            #expect(found.target.line == "020202")
            #expect(Run.physicalJudge(level, found.target).canonicalText == "synced:8")
            #expect(found.solutionCount == 68)
            #expect(found.work == 5_033)
            #expect(found.certificate?.entries.count == 3_775)
            #expect(Self.deadEnds(found.certificate) == [0, 3_707])
            #expect(Self.contrastText(found.contrast) == "s0 f0 wilted:8:2")
        } catch {
            Issue.record("fx-small: \(error)")
        }
    }

    @Test func lockedKeepsItsLockedSlots() {
        do {
            let level: Level = try Fixture.locked()
            guard case let .solved(found) = try Solver.solve(level) else {
                Issue.record("locked not solved")
                return
            }
            #expect(found.moves == [GustEdit(slot: 0, value: 0)])
            #expect(found.target.line == "02102")
            #expect(Run.physicalJudge(level, found.target).canonicalText == "synced:2")
            #expect(found.target.values[1] == level.gusts[1])
            #expect(found.target.values[3] == level.gusts[3])
        } catch {
            Issue.record("locked: \(error)")
        }
    }

    @Test func honestImpossibleLevelsAreUnsolvable() {
        do {
            let wilt: BloomSolverResult = try Solver.solve(try Fixture.cxWilt())
            let late: BloomSolverResult = try Solver.solve(try Fixture.cxLate())
            guard case let .unsolvable(wiltWork, wiltCertificate) = wilt,
                  case let .unsolvable(lateWork, lateCertificate) = late else {
                Issue.record("cx-wilt \(wilt), cx-late \(late)")
                return
            }
            #expect(wiltWork == 4)
            #expect(lateWork == 13)
            #expect(wiltCertificate?.entries.count == 3)
            #expect(lateCertificate?.entries.count == 9)
        } catch {
            Issue.record("honest impossible levels: \(error)")
        }
    }

    @Test func tiesKeepTheFirstVectorInOdometerOrder() {
        do {
            let pair: Level = try Fixture.pair()
            let tight: Level = try Fixture.tight()
            for level in [pair, tight] {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                guard let witness = Self.witness(found.result),
                      let solutions = witness.certificate?.solutions else {
                    Issue.record("no witness on \(level.id)")
                    continue
                }
                let begin: [Int] = Solver.startValues(level, level.startGusts)
                var first: [Int]? = nil
                var fewest: Int = Int.max
                for setting in solutions {
                    var changed: Int = 0
                    for index in 0..<setting.count where setting[index] != begin[index] { changed += 1 }
                    if changed < fewest {
                        fewest = changed
                        first = setting
                    }
                }
                #expect(found.outcome?.best == first, "first tied vector \(level.id)")
                #expect(witness.changedEntries == fewest, "fewest \(level.id)")
            }
            guard case let .solved(kept) = try Solver.solve(tight) else {
                Issue.record("tight not solved")
                return
            }
            #expect(kept.target.line == "100")
            #expect(Self.isSynced(Run.physicalJudge(tight, GustLoop(values: [1, 0, 1]))), "101 also syncs")
        } catch {
            Issue.record("ties: \(error)")
        }
    }

    @Test func counterexampleOneWrongJudgesStopAfterOneNode() {
        var calmStops: Int = 0
        var startStops: Int = 0
        do {
            let fixed: [Level] = try Fixture.all()
            var small: [Level] = []
            for level in fixed where level.id != "r03-g21-wide" { small.append(level) }
            #expect(small.count == 9)
            for level in small {
                let sizes: [Int] = Run.domainSizes(level)
                let calm: ProductSearchOutcome = try ProductSearch.run(
                    domainSizes: sizes, budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in Self.wrongJudge(level, calm: true, prefix: prefix) },
                    onSolution: { (_: [Int]) -> Void in })
                let start: ProductSearchOutcome = try ProductSearch.run(
                    domainSizes: sizes, budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in Self.wrongJudge(level, calm: false, prefix: prefix) },
                    onSolution: { (_: [Int]) -> Void in })
                if calm.finished && calm.work == 1 && calm.solutionCount == 0 { calmStops += 1 }
                if start.finished && start.work == 1 && start.solutionCount == 0 { startStops += 1 }
                let right: BloomSolverResult = try Solver.solve(level)
                if level.id == "r03-g21-cx-wilt" || level.id == "r03-g21-cx-late" {
                    #expect(Self.kind(right) == "unsolvable", "\(level.id)")
                } else {
                    #expect(Self.kind(right) == "solved", "\(level.id)")
                }
            }
            let fxSmall: Level = try Fixture.fxSmall()
            #expect(Run.physicalJudge(fxSmall, GustLoop(values: [0, 0, 0, 0, 0, 0])).canonicalText == "wilted:8:2")
            #expect(Run.physicalJudge(fxSmall, fxSmall.startGusts).canonicalText == "wilted:8:2")
            #expect(Run.firstViolation(fxSmall, prefix: []) == nil)
        } catch {
            Issue.record("counterexample 1: \(error)")
        }
        print("PhaseGardenSolverTests wrong judges stop after one node: calm-read \(calmStops),"
              + " start-read \(startStops)")
        #expect(calmStops == 8)
        #expect(startStops == 9)
    }

    @Test func counterexampleTwoFlagIsContradicted() {
        do {
            let level: Level = try Bloom.cxFlag()
            guard case let .solved(found) = try Solver.solve(level) else {
                Issue.record("cx-flag not solved")
                return
            }
            #expect(found.moves == [GustEdit(slot: 0, value: 2), GustEdit(slot: 1, value: 2)])
            #expect(Run.physicalJudge(level, found.target).canonicalText == "synced:3")
            #expect(found.solutionCount == 1)
            #expect(found.work == 13)
            #expect(found.certificate?.entries.count == 9)
            #expect(found.contradictsFlag)
        } catch {
            Issue.record("counterexample 2: \(error)")
        }
    }

    @Test func counterexampleThreeAnEditIsOneSlotChange() {
        do {
            let level: Level = try Bloom.cxLine()
            guard case let .solved(found) = try Solver.solve(level) else {
                Issue.record("cx-line not solved")
                return
            }
            #expect(found.moves == [GustEdit(slot: 0, value: 0)])
            #expect(found.target.line == "0012")
            #expect(Run.physicalJudge(level, found.target).canonicalText == "synced:7")
            #expect(found.solutionCount == 45)
            #expect(found.work == 341)
            #expect(found.certificate?.entries.count == 256)
            let sizes: [Int] = Run.domainSizes(level)
            let wraps: [Bool] = Array(repeating: false, count: sizes.count)
            let line: CheapestDialOutcome? = try CheapestDialSearch.run(
                sizes: sizes, start: Solver.startValues(level, level.startGusts), wraps: wraps,
                budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) })
            #expect(line?.best == [2, 0, 1, 1], "the line dial keeps 2011")
            #expect(line?.bestChanged == 2)
            #expect(line?.bestCost == 2)
            #expect(line?.search.work == 341)
        } catch {
            Issue.record("counterexample 3: \(error)")
        }
    }

    // MARK: Part 2 — budgets, refusals, board, branching, reasons that cannot fire (T-R03G2102-008)

    @Test func budgetBoundaries() {
        do {
            let small: Level = try Fixture.fxSmall()
            #expect(try Solver.solve(small, budget: 1) == .undecided(work: 1))
            #expect(try Solver.solve(small, budget: 5_032) == .undecided(work: 5_032))
            let enough: BloomSolverResult = try Solver.solve(small, budget: 5_033)
            #expect(Self.kind(enough) == "solved" && Self.work(enough) == 5_033)
            let quad: Level = try Fixture.quad()
            #expect(try Solver.solve(quad, budget: 780) == .undecided(work: 780))
            let quadDone: BloomSolverResult = try Solver.solve(quad, budget: 781)
            #expect(Self.kind(quadDone) == "solved" && Self.work(quadDone) == 781)
            #expect(Self.witness(quadDone)?.moveCount == 3)
            #expect(Self.witness(quadDone)?.solutionCount == 9)
            let trio: Level = try Fixture.trio()
            #expect(try Solver.solve(trio, budget: 336) == .undecided(work: 336))
            let trioDone: BloomSolverResult = try Solver.solve(trio, budget: 337)
            #expect(Self.kind(trioDone) == "solved" && Self.work(trioDone) == 337)
            let late: Level = try Fixture.cxLate()
            #expect(try Solver.solve(late, budget: 12) == .undecided(work: 12))
            let lateDone: BloomSolverResult = try Solver.solve(late, budget: 13)
            #expect(Self.kind(lateDone) == "unsolvable" && Self.work(lateDone) == 13)
            #expect(Self.certificate(lateDone)?.entries.count == 9)
            let wilt: Level = try Fixture.cxWilt()
            #expect(try Solver.solve(wilt, budget: 3) == .undecided(work: 3))
            let wiltDone: BloomSolverResult = try Solver.solve(wilt, budget: 4)
            #expect(Self.kind(wiltDone) == "unsolvable" && Self.work(wiltDone) == 4)
        } catch {
            Issue.record("budget boundaries: \(error)")
        }
        guard let wide = Bloom.wideAt20k else {
            Issue.record("wideAt20k is nil")
            return
        }
        #expect(wide.result == .undecided(work: 20_000))
        #expect(wide.outcome?.search.solutionCount == 2_480)
        #expect(wide.outcome?.best.map { IndependentGarden.line($0) } == "00000001")
    }

    @Test func defaultsCoverTheWholeTree() {
        #expect(Solver.defaultBudget == 500_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        var bound: Int = 0
        var layer: Int = 1
        for _ in 0...Level.maxLoop {
            bound += layer
            layer *= Level.maxFlowers + 1
        }
        print("PhaseGardenSolverTests whole-tree bound: \(bound)")
        #expect(bound == 488_281)
        #expect(Solver.defaultBudget >= bound)
        do {
            let small: Level = try Fixture.fxSmall()
            let byDefault: BloomSolverResult = try Solver.solve(small)
            let atDefault: BloomSolverResult = try Solver.solve(small, budget: 500_000)
            #expect(byDefault == atDefault)
            #expect(Self.work(byDefault) == 5_033)
        } catch {
            Issue.record("defaults: \(error)")
        }
    }

    @Test func refusalsCarryTheSolverReason() {
        do {
            let small: Level = try Fixture.fxSmall()
            var budgets: [Int] = [0, 100_000_001]
            budgets.append(-1)
            for budget in budgets {
                do {
                    _ = try Solver.solve(small, budget: budget)
                    Issue.record("budget \(budget) accepted")
                } catch {
                    #expect(error == .budget(budget))
                    #expect(error.reasonCode == "r3-g21.solver")
                }
            }
            for refused in try Self.nonBoardStarts() {
                do {
                    _ = try Solver.solve(refused.level, start: refused.start)
                    Issue.record("start \(refused.start.values) accepted on \(refused.level.id)")
                } catch {
                    #expect(error == .start("board"))
                    #expect(error.reasonCode == "r3-g21.solver")
                }
            }
            do {
                _ = try Solver.solve(small, start: GustLoop(values: [9]), budget: 0)
                Issue.record("budget 0 with a non-board start accepted")
            } catch {
                #expect(error == .budget(0))
            }
        } catch {
            Issue.record("refusals: \(error)")
        }
    }

    @Test func boardRuleAcceptsBoardsAndRefusesTheRest() {
        do {
            var levels: [Level] = try Bloom.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: level)
                #expect(puzzle.isBoard(level.startGusts), "start \(level.id)")
                if level.id != "r03-g21-wide", let found = Self.witness(try Solver.solve(level)) {
                    #expect(puzzle.isBoard(found.target), "target \(level.id)")
                }
            }
            let small: Level = try Fixture.fxSmall()
            let smallPuzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: small)
            var boards: Int = 0
            for values in IndependentGarden.allLoops(small) where smallPuzzle.isBoard(GustLoop(values: values)) {
                boards += 1
            }
            #expect(boards == 4_096)
            let locked: Level = try Fixture.locked()
            #expect(PhaseGardenPuzzle(level: locked).isBoard(GustLoop(values: [0, 2, 3, 0, 0])))
            for refused in try Self.nonBoardStarts() {
                #expect(!PhaseGardenPuzzle(level: refused.level).isBoard(refused.start),
                        "non-board \(refused.start.values)")
            }
        } catch {
            Issue.record("board rule: \(error)")
        }
    }

    @Test func searchBranchesOncePerLoopSlot() {
        var full: [String] = []
        do {
            for level in try Bloom.smallLevels() {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                #expect(found.sizes == Run.domainSizes(level), "sizes \(level.id)")
                #expect(found.sizes.count == level.freeSlots.count)
                #expect(found.sizes.count >= 1 && found.sizes.count <= 6, "variables \(level.id)")
                for size in found.sizes { #expect(size == level.flowerCount + 1) }
                let whole: Int = Self.tree(found.sizes)
                let work: Int = Self.work(found.result)
                #expect(work <= whole, "work \(level.id)")
                if work == whole { full.append(level.id) }
            }
        } catch {
            Issue.record("branching: \(error)")
        }
        print("PhaseGardenSolverTests work equals the whole tree on \(full.count): \(full.joined(separator: ", "))")
        let expected: [String] = [
            "r03-g21-cx-cascade", "r03-g21-cx-late", "r03-g21-pair", "r03-g21-quad", "r03-g21-tight",
            "r03-g21-cx-flag", "r03-g21-cx-line", Bloom.sfID(1), Bloom.sfID(3), Bloom.sfID(4), Bloom.sfID(9),
            Bloom.sfID(10), Bloom.sfID(11), Bloom.sfID(12),
        ]
        #expect(full.count == 14)
        #expect(full == expected)
        guard let wide = Bloom.wideAt20k else {
            Issue.record("wideAt20k is nil")
            return
        }
        do {
            let level: Level = try Fixture.wide()
            #expect(wide.sizes == Run.domainSizes(level))
            #expect(wide.sizes.count == 8)
            for size in wide.sizes { #expect(size == level.flowerCount + 1) }
            #expect(Self.work(wide.result) < Self.tree(wide.sizes))
        } catch {
            Issue.record("wide: \(error)")
        }
    }

    @Test func everyLoopIsReachableSoNoStrandedResult() {
        var total: Int = 0
        do {
            for level in try Bloom.smallLevels() {
                let reach: [String: Int] = Bloom.plainReach(level, from: level.gusts)
                var expected: Int = 1
                for _ in level.freeSlots { expected *= level.flowerCount + 1 }
                #expect(reach.count == expected, "reach \(level.id)")
                total += reach.count
            }
        } catch {
            Issue.record("reach: \(error)")
        }
        print("PhaseGardenSolverTests reachable loops on the 24: \(total)")
        #expect(total == 11_088)
    }

    @Test func fullVectorJudgementAgreesWithThePhysicalRun() {
        var total: Int = 0
        do {
            for level in try Bloom.smallLevels() {
                for values in IndependentGarden.allLoops(level) {
                    let violation: Int? = Run.firstViolation(level, prefix: Self.freeValues(level, values))
                    let synced: Bool = Self.isSynced(Run.physicalJudge(level, GustLoop(values: values)))
                    #expect((violation == nil) == synced, "\(level.id) \(IndependentGarden.line(values))")
                    total += 1
                }
            }
        } catch {
            Issue.record("full vectors: \(error)")
        }
        #expect(total == 11_088)
    }

    @Test func sharedSearchNeverRefusesBeyondTheBudget() {
        do {
            for level in try Bloom.smallLevels() {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                guard let outcome = found.outcome else {
                    Issue.record("nil outcome on \(level.id)")
                    continue
                }
                #expect((outcome.best != nil) == (outcome.search.solutionCount > 0), "best \(level.id)")
                #expect(found.result != .undecided(work: 0), "\(level.id)")
            }
        } catch {
            Issue.record("shared search: \(error)")
        }
        guard let wide = Bloom.wideAt20k else {
            Issue.record("wideAt20k is nil")
            return
        }
        guard let outcome = wide.outcome else {
            Issue.record("nil outcome on wide")
            return
        }
        #expect((outcome.best != nil) == (outcome.search.solutionCount > 0))
        #expect(wide.result != .undecided(work: 0))
    }

    @Test func certificateEntriesStayInsideTheDomains() {
        do {
            for level in try Bloom.smallLevels() {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                guard let refutation = found.outcome?.search.refutation else {
                    Issue.record("no certificate on \(level.id)")
                    continue
                }
                #expect(refutation.domainSizes == found.sizes)
                for entry in refutation.entries {
                    let setting: [Int]
                    switch entry {
                    case let .deadEnd(prefix, _):
                        setting = prefix
                    case let .solution(values):
                        setting = values
                        #expect(values.count == found.sizes.count)
                    }
                    #expect(setting.count <= found.sizes.count, "length \(level.id)")
                    for index in 0..<min(setting.count, found.sizes.count) {
                        #expect(setting[index] >= 0 && setting[index] < found.sizes[index], "value \(level.id)")
                    }
                }
            }
        } catch {
            Issue.record("certificate entries: \(error)")
        }
    }

    @Test func levelStartsAreNeverTrivial() {
        do {
            for level in try Bloom.smallLevels() {
                #expect(Self.kind(try Solver.solve(level)) != "trivial", "\(level.id)")
            }
        } catch {
            Issue.record("trivial starts: \(error)")
        }
        guard let wide = Bloom.wideAt20k else {
            Issue.record("wideAt20k is nil")
            return
        }
        #expect(Self.kind(wide.result) != "trivial")
    }

    // MARK: Part 3 — the solver side of the contrast (T-R03G2102-011)

    @Test func everyContrastEqualsItsRow() {
        let rows: [BloomModelRow] = Bloom.rows()
        do {
            let levels: [Level] = try Bloom.smallLevels()
            for index in 0..<min(levels.count, rows.count) {
                let level: Level = levels[index]
                let found: BloomWitness? = Self.witness(try Solver.solve(level))
                #expect(Self.contrastText(found?.contrast) == rows[index].contrast, "contrast \(level.id)")
                if let contrast = found?.contrast, let target = found?.target {
                    let moved: GustLoop? = PhaseGardenPuzzle(level: level).apply(contrast.move, to: target)
                    #expect(moved.map { Run.physicalJudge(level, $0) } == contrast.reason, "reason \(level.id)")
                }
            }
            let small: BloomWitness? = Self.witness(try Solver.solve(try Fixture.fxSmall()))
            #expect(Self.contrastText(small?.contrast) == "s0 f0 wilted:8:2")
            let tight: BloomWitness? = Self.witness(try Solver.solve(try Fixture.tight()))
            #expect(Self.contrastText(tight?.contrast) == "s0 calm unsynced")
            let line: BloomWitness? = Self.witness(try Solver.solve(try Bloom.cxLine()))
            #expect(Self.contrastText(line?.contrast) == "s0 f0 wilted:7:0")
        } catch {
            Issue.record("contrasts: \(error)")
        }
    }

    @Test func contrastSkipsASyncingNeighbour() {
        do {
            let six: Level = try Bloom.sf(6)
            let sixFound: BloomWitness? = Self.witness(try Solver.solve(six))
            #expect(sixFound?.target.line == "0211")
            #expect(Self.isSynced(Run.physicalJudge(six, GustLoop(values: [1, 2, 1, 1]))), "1211 still syncs")
            #expect(Self.contrastText(sixFound?.contrast) == "s0 f1 wilted:3:0")
            let tight: Level = try Fixture.tight()
            let fromSynced: BloomSolverResult = try Solver.solve(tight, start: GustLoop(values: [0, 1, 1]))
            guard case let .trivial(found) = fromSynced else {
                Issue.record("tight from 011: \(fromSynced)")
                return
            }
            #expect(found.moves.isEmpty)
            #expect(found.target.line == "011")
            #expect(Run.physicalJudge(tight, GustLoop(values: [1, 1, 1])).canonicalText == "synced:4")
            #expect(Self.contrastText(found.contrast) == "s0 f1 wilted:7:1")
        } catch {
            Issue.record("contrast skips: \(error)")
        }
    }

    @Test func trivialStartsKeepTheTree() {
        do {
            let tight: Level = try Fixture.tight()
            let locked: Level = try Fixture.locked()
            let tightBase: BloomSolverResult = try Solver.solve(tight)
            let lockedBase: BloomSolverResult = try Solver.solve(locked)
            let fromHundred: BloomSolverResult = try Solver.solve(tight, start: GustLoop(values: [1, 0, 0]))
            let fromTarget: BloomSolverResult = try Solver.solve(locked, start: GustLoop(values: [0, 2, 1, 0, 2]))
            let fromEleven: BloomSolverResult = try Solver.solve(tight, start: GustLoop(values: [0, 1, 1]))
            guard case let .trivial(hundred) = fromHundred, case let .trivial(target) = fromTarget,
                  case let .trivial(eleven) = fromEleven else {
                Issue.record("not trivial: \(fromHundred), \(fromTarget), \(fromEleven)")
                return
            }
            #expect(Self.contrastText(hundred.contrast) == "s0 calm unsynced")
            #expect(Self.contrastText(target.contrast) == "s0 f0 wilted:1:0")
            #expect(hundred.moves.isEmpty && target.moves.isEmpty && eleven.moves.isEmpty)
            #expect(hundred.work == Self.work(tightBase) && hundred.work == 40)
            #expect(eleven.work == Self.work(tightBase))
            #expect(target.work == Self.work(lockedBase) && target.work == 25)
            #expect(hundred.certificate == Self.certificate(tightBase))
            #expect(eleven.certificate == Self.certificate(tightBase))
            #expect(target.certificate == Self.certificate(lockedBase))
        } catch {
            Issue.record("trivial starts: \(error)")
        }
    }

    @Test func witnessesNeverEditALockedSlotAndCountTheirChanges() {
        do {
            var lockedSolved: [String] = []
            for level in try Bloom.smallLevels() {
                let result: BloomSolverResult = try Solver.solve(level)
                if level.id == Bloom.sfID(4) {
                    #expect(Self.kind(result) == "unsolvable", "sf-04")
                }
                guard let found = Self.witness(result) else { continue }
                for move in found.moves {
                    #expect(!level.locked.contains(move.slot), "locked edit \(level.id)")
                }
                var changed: Int = 0
                for slot in 0..<level.loop where found.target.values[slot] != level.gusts[slot] { changed += 1 }
                #expect(found.moves.count == found.changedEntries, "moves \(level.id)")
                #expect(found.changedEntries == changed, "changed \(level.id)")
                if !level.locked.isEmpty { lockedSolved.append(level.id) }
            }
            #expect(lockedSolved == ["r03-g21-locked", Bloom.sfID(7), Bloom.sfID(8), Bloom.sfID(10)])
        } catch {
            Issue.record("locked slots: \(error)")
        }
    }
}
