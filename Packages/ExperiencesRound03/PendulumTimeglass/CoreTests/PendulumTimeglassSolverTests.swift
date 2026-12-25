// PendulumTimeglassSolverTests — feature R03-G19-02 T-R03G1902-003 (agent A) (FR-R03G1902-001 … 008, 011;
// SC-R03G1902-001, 002, 003, 005 (solver side), 008, 009; spec clarifications of 2026-12-25, §Model predictions,
// §Counterexamples 1 … 3 and Edge Cases; research S1 … S7, S10; analyze amendments F1, F2, F4; contracts/solver.md).
// The solver against the independent model's table and against in-test oracles written without the solver: a plain
// enumeration (`TimeglassSolverFixtures.plainCount`) of every schedule of `TimeglassFixtures.plainAllSchedules` whose
// R03-G19-01 plain judgement `TimeglassFixtures.plainJudge` reads "synced:<tick>", the plain breadth-first depth of the
// nearest synchronizing schedule (`TimeglassFixtures.plainDepths`) and, on r03-g19-quad (65,536 schedules), the fewest
// differing hold bits over the plain enumeration. The nine R03-G19-01 fixed levels but r03-g19-wide, the two
// counterexample levels of this feature (r03-g19-cx-flag, r03-g19-cx-still) and the 20 seeded levels r03-g19-sf-01 …
// 20 give the model's result kind, witness toggles, solution count, work, certificate entries and contrast; the dead
// ends per constraint and the target's physical judgement are asserted on the nine fixed levels only (amendment F1).
// Also: the witness toggles played one by one through `PendulumTimeglassPuzzle.apply`, the acceptance scenarios, the
// counterexamples, a synchronizing start (trivial), the budget boundaries of User Story 2, the refusals with
// "r3-g19.solver" (the budget checked first), the flag contradiction and the whole-loop judgement memo (run counts,
// equality with the plain closure, at most F kept judgements).
//
// Expected values: spec §Model predictions, §Counterexamples and the seeded table come from the independent Python
// model (lead scripts g1902: solver.py, gen.py with seed 1902, run_seeded.py, report.py, cx1902.py over the committed
// g1901 model). Agent A re-ran it on 2026-12-25 and transcribed every seeded level below from its printed level objects
// (width, pendulums, loop, horizon, window, locks, start holds and the budget drawn by run_seeded.py); every value of
// the model agrees with the spec tables, and the contrast of r03-g19-cx-flag (p0 s0 contact:2:0,1, as cx-after) and
// the dead-end splits were read from the same run. The memo's run counts (fx-small 721, locked 41, quad 7,841) were
// reproduced by a replica of the memo over the model's search. Every other expectation is derived from the oracles.
// Explicit types, plain loops, fixed values; no random source, no clock, no floating point.
//
// Fixture API (tasks.md, binding for the replay tests of agent B): ``TimeglassSolverFixtures`` `cxFlag()`, `cxStill()`,
// `sf(_:)`, `smallLevels()`, `plainCount(_:)`, `rows()` and the file-scope ``TimeglassModelRow``.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

/// One row of the independent model's table (spec §Model predictions), solved from the level's start with the default
/// budget: the result kind ("solved", "trivial", "unsolvable"), the witness toggles as "p<k> s<slot>" in entry order,
/// the solution count, the work, the certificate entries, the dead ends per constraint and the target's physical
/// judgement (both nil except on the nine fixed levels) and the contrast as "p<k> s<slot> <judgement>" (nil for none).
struct TimeglassModelRow: Sendable {
    /// The level id.
    let id: String
    /// The result kind.
    let kind: String
    /// The witness toggles, "p<k> s<slot>", in entry order; empty without a witness.
    let toggles: [String]
    /// The number of synchronizing schedules.
    let solutions: Int
    /// The visited search nodes.
    let work: Int
    /// The certificate entries.
    let entries: Int
    /// The dead ends of constraint 0 and of constraint 1; nil except on the nine fixed levels.
    let deadEnds: [Int]?
    /// The canonical text of the target's physical judgement; nil except on the nine fixed levels with a witness.
    let target: String?
    /// The contrast as "p<k> s<slot> <judgement>"; nil for none.
    let contrast: String?
}

/// The shared solver-test fixtures: the counterexample and seeded levels, the plain oracles, the texts, the result
/// accessors and the independent model's table. Internal so that the replay tests reuse them.
enum TimeglassSolverFixtures {
    typealias Level = PendulumTimeglassLevel
    typealias E = PendulumTimeglassError
    typealias F = TimeglassFixtures

    // MARK: Counterexample levels (spec §Counterexamples 2 and 3)

    /// r03-g19-cx-flag (counterexample 2): r03-g19-cx-after's data with `certifiedImpossible` true (model fingerprint
    /// 7193158d…). The play's commit after the witness says `impossible`, but the physical search solves it in 2
    /// toggles (p0 s1, p1 s0) with `contradictsFlag` true.
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g19-cx-flag", width: 6, pivots: [3, 2], amplitudes: [1, 1], offsets: [-1, -1],
                  directions: [1, 1], marks: [4, 2], loop: 2, startHolds: [[], []], horizon: 6, window: [3, 6],
                  budget: 4, certifiedImpossible: true)
    }

    /// r03-g19-cx-still (counterexample 3): width 9, loop 2, horizon 9, window 3 … 7, budget 4; one pendulum
    /// (4, 3, −2, −1, 2); empty start holds (model fingerprint c7c62cb2…). Three schedules synchronize (`-|0`, `0|-`,
    /// `0|0`); the contrast from the target `-|0` skips p0 s0 (`0|0` still synchronizes).
    static func cxStill() throws(E) -> Level {
        try Level(id: "r03-g19-cx-still", width: 9, pivots: [4], amplitudes: [3], offsets: [-2], directions: [-1],
                  marks: [2], loop: 2, startHolds: [[], []], horizon: 9, window: [3, 7], budget: 4)
    }

    // MARK: Seeded small levels (spec §Model predictions, seed 1902)

    /// "r03-g19-sf-" and the two-digit `number`.
    static func sfID(_ number: Int) -> String {
        "r03-g19-sf-" + (number < 10 ? "0" : "") + String(number)
    }

    /// Seeded level `number` through the level initializer: `pendulums` as rows (pivot, amplitude, offset, direction,
    /// mark), start holds empty unless given.
    static func make(_ number: Int, width: Int, loop: Int, horizon: Int, window: [Int], pendulums: [[Int]],
                     locked: [Int] = [], startHolds: [[Int]]? = nil, budget: Int) throws(E) -> Level {
        var pivots: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        var marks: [Int] = []
        for row in pendulums {
            pivots.append(row[0])
            amplitudes.append(row[1])
            offsets.append(row[2])
            directions.append(row[3])
            marks.append(row[4])
        }
        let holds: [[Int]] = startHolds ?? Array(repeating: [], count: loop)
        return try Level(id: sfID(number), width: width, pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                         directions: directions, marks: marks, loop: loop, startHolds: holds, locked: locked,
                         horizon: horizon, window: window, budget: budget)
    }

    /// Seeded level r03-g19-sf-`n` (n in 1 … 20; any other n is a test bug).
    static func sf(_ n: Int) throws(E) -> Level {
        switch n {
        case 1:
            return try make(1, width: 12, loop: 2, horizon: 7, window: [6, 7], pendulums: [[6, 3, -2, -1, 4]],
                            budget: 3)
        case 2:
            return try make(2, width: 11, loop: 4, horizon: 4, window: [1, 3],
                            pendulums: [[5, 2, -2, 1, 5], [9, 1, 0, 1, 8]], budget: 1)
        case 3:
            return try make(3, width: 12, loop: 2, horizon: 19, window: [4, 8], pendulums: [[3, 3, -2, -1, 1]],
                            budget: 3)
        case 4:
            return try make(4, width: 12, loop: 3, horizon: 8, window: [6, 8],
                            pendulums: [[6, 2, -1, 1, 6], [7, 2, -1, 1, 9], [7, 1, 1, -1, 7]], budget: 1)
        case 5:
            return try make(5, width: 9, loop: 2, horizon: 16, window: [9, 14],
                            pendulums: [[4, 1, -1, 1, 4], [2, 2, -2, 1, 0], [6, 1, 0, 1, 7]], budget: 5)
        case 6:
            return try make(6, width: 6, loop: 3, horizon: 5, window: [2, 2],
                            pendulums: [[1, 1, 1, -1, 0], [3, 2, 0, -1, 2]], locked: [0], budget: 2)
        case 7:
            return try make(7, width: 10, loop: 3, horizon: 9, window: [7, 9],
                            pendulums: [[1, 1, 0, 1, 1], [4, 2, -2, 1, 2]], locked: [1],
                            startHolds: [[1], [1], [1]], budget: 4)
        case 8:
            return try make(8, width: 11, loop: 4, horizon: 13, window: [4, 4], pendulums: [[3, 3, 1, 1, 6]],
                            budget: 5)
        case 9:
            return try make(9, width: 6, loop: 3, horizon: 4, window: [2, 3],
                            pendulums: [[4, 1, -1, 1, 5], [2, 2, -2, 1, 3], [2, 2, -1, 1, 4]], budget: 4)
        case 10:
            return try make(10, width: 9, loop: 2, horizon: 22, window: [20, 21],
                            pendulums: [[4, 1, 1, -1, 3], [3, 3, -3, 1, 2]], budget: 2)
        case 11:
            return try make(11, width: 9, loop: 3, horizon: 12, window: [6, 6],
                            pendulums: [[5, 3, 0, -1, 5], [5, 3, 3, -1, 4]], budget: 6)
        case 12:
            return try make(12, width: 11, loop: 3, horizon: 10, window: [7, 9],
                            pendulums: [[5, 2, -1, 1, 5], [7, 2, -1, 1, 6]], budget: 1)
        case 13:
            return try make(13, width: 6, loop: 4, horizon: 17, window: [7, 16],
                            pendulums: [[3, 2, -2, 1, 1], [4, 1, 1, -1, 5], [2, 1, 0, 1, 2]], budget: 9)
        case 14:
            return try make(14, width: 10, loop: 2, horizon: 17, window: [1, 2],
                            pendulums: [[3, 3, -3, 1, 0], [5, 2, 1, -1, 6]], locked: [1], startHolds: [[1], [1]],
                            budget: 4)
        case 15:
            return try make(15, width: 8, loop: 4, horizon: 11, window: [5, 8],
                            pendulums: [[4, 3, -3, 1, 2], [6, 1, 1, -1, 5]], budget: 6)
        case 16:
            return try make(16, width: 8, loop: 4, horizon: 10, window: [9, 10], pendulums: [[4, 3, -3, 1, 6]],
                            budget: 1)
        case 17:
            return try make(17, width: 10, loop: 4, horizon: 11, window: [11, 11],
                            pendulums: [[7, 2, 0, -1, 7], [2, 2, -1, -1, 3], [4, 3, 1, -1, 5]], budget: 11)
        case 18:
            return try make(18, width: 9, loop: 4, horizon: 17, window: [6, 16],
                            pendulums: [[4, 3, 0, 1, 3], [4, 2, 1, 1, 4], [5, 3, -2, 1, 6]], budget: 6)
        case 19:
            return try make(19, width: 5, loop: 4, horizon: 5, window: [1, 2],
                            pendulums: [[1, 1, 1, -1, 2], [2, 2, 2, -1, 3], [2, 2, -2, 1, 1]], budget: 2)
        case 20:
            return try make(20, width: 11, loop: 2, horizon: 11, window: [8, 11],
                            pendulums: [[1, 1, -1, 1, 2], [5, 1, -1, 1, 4]], budget: 2)
        default:
            preconditionFailure("no seeded level \(n)")
        }
    }

    /// The 20 seeded levels r03-g19-sf-01 … 20, in order.
    static func seeded() throws(E) -> [Level] {
        var result: [Level] = []
        for number in 1...20 { result.append(try sf(number)) }
        return result
    }

    /// The 31 levels of the model table, in its order: the nine fixed levels but r03-g19-wide, cx-flag, cx-still and
    /// sf-01 … 20.
    static func smallLevels() throws(E) -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where level.id != "r03-g19-wide" { result.append(level) }
        result.append(try cxFlag())
        result.append(try cxStill())
        result.append(contentsOf: try seeded())
        return result
    }

    // MARK: Plain oracles

    /// The number of schedules of `plainAllSchedules` (every hold-bit vector of the free pendulums) whose plain
    /// judgement `plainJudge` reads "synced:<tick>". Meant for levels of at most 65,536 schedules.
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for schedule in F.plainAllSchedules(level) where F.plainJudge(level, schedule).hasPrefix("synced:") {
            count += 1
        }
        return count
    }

    /// The number of schedules of the level: 2^(free pendulums · loop), by plain counting.
    static func scheduleCount(_ level: Level) -> Int {
        1 << F.plainToggles(level).count
    }

    /// The hold-bit vector of `schedule` in entry order (``TimeglassFixtures/plainToggles(_:)``: free pendulum
    /// ascending, slot ascending), 1 when the pendulum is listed in the slot, by plain loops.
    static func values(_ level: Level, _ schedule: TimeglassSchedule) -> [Int] {
        var result: [Int] = []
        for toggle in F.plainToggles(level) {
            var held: Int = 0
            if toggle.slot < schedule.holds.count {
                for listed in schedule.holds[toggle.slot] where listed == toggle.pendulum { held = 1 }
            }
            result.append(held)
        }
        return result
    }

    /// The fewest differing hold bits from the start over every schedule of the plain enumeration that synchronizes
    /// by the plain judgement; nil when none does.
    static func plainNearestBits(_ level: Level) -> Int? {
        let start: [Int] = values(level, level.startSchedule)
        var best: Int? = nil
        for schedule in F.plainAllSchedules(level) where F.plainJudge(level, schedule).hasPrefix("synced:") {
            let bits: [Int] = values(level, schedule)
            var differing: Int = 0
            for index in 0..<bits.count where bits[index] != start[index] { differing += 1 }
            if best == nil || differing < (best ?? 0) { best = differing }
        }
        return best
    }

    /// The plain breadth-first depth (``TimeglassFixtures/plainDepths(_:)``) of the nearest schedule whose plain
    /// judgement synchronizes; nil when none does. Meant for levels of at most 4,096 schedules.
    static func plainNearestDepth(_ level: Level) -> Int? {
        var best: Int? = nil
        for (schedule, depth) in F.plainDepths(level) where F.plainJudge(level, schedule).hasPrefix("synced:") {
            if best == nil || depth < (best ?? 0) { best = depth }
        }
        return best
    }

    // MARK: Texts and result access

    /// The model's text of a toggle: "p<k> s<slot>".
    static func text(_ toggle: TimeglassToggle) -> String {
        "p" + String(toggle.pendulum) + " s" + String(toggle.slot)
    }

    /// The texts of `toggles`, in order.
    static func texts(_ toggles: [TimeglassToggle]) -> [String] {
        var result: [String] = []
        for toggle in toggles { result.append(text(toggle)) }
        return result
    }

    /// The contrast as "p<k> s<slot> <judgement>"; nil for none.
    static func contrastText(_ contrast: TimeglassContrast?) -> String? {
        guard let contrast else { return nil }
        return text(contrast.move) + " " + contrast.reason.canonicalText
    }

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: TimeglassSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: TimeglassSolverResult) -> TimeglassWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: TimeglassSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: TimeglassSolverResult) -> Int {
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

    // MARK: The model's table

    /// A row with a witness.
    static func solvedRow(_ id: String, _ toggles: [String], solutions: Int, work: Int, entries: Int,
                          contrast: String?, deadEnds: [Int]? = nil, target: String? = nil) -> TimeglassModelRow {
        TimeglassModelRow(id: id, kind: "solved", toggles: toggles, solutions: solutions, work: work,
                          entries: entries, deadEnds: deadEnds, target: target, contrast: contrast)
    }

    /// A row without a witness (unsolvable).
    static func unsolvableRow(_ id: String, work: Int, entries: Int, deadEnds: [Int]? = nil) -> TimeglassModelRow {
        TimeglassModelRow(id: id, kind: "unsolvable", toggles: [], solutions: 0, work: work, entries: entries,
                          deadEnds: deadEnds, target: nil, contrast: nil)
    }

    /// The 31 rows of the model table, in ``smallLevels()`` order (spec §Model predictions and §Counterexamples;
    /// re-run by agent A on 2026-12-25).
    static func rows() -> [TimeglassModelRow] {
        var r: [TimeglassModelRow] = []
        // The nine fixed levels of R03-G19-01 but r03-g19-wide (dead ends per constraint and target judgement).
        r.append(solvedRow("r03-g19-fx-small", ["p1 s3", "p2 s2", "p2 s3"], solutions: 1, work: 1_351, entries: 676,
                           contrast: "p0 s0 contact:8:0,1", deadEnds: [87, 588], target: "synced:11"))
        r.append(unsolvableRow("r03-g19-cx-swap", work: 19, entries: 10, deadEnds: [4, 6]))
        r.append(unsolvableRow("r03-g19-cx-repeat", work: 7, entries: 4, deadEnds: [4, 0]))
        r.append(solvedRow("r03-g19-cx-after", ["p0 s1", "p1 s0"], solutions: 1, work: 25, entries: 13,
                           contrast: "p0 s0 contact:2:0,1", deadEnds: [4, 8], target: "synced:3"))
        r.append(solvedRow("r03-g19-solo", ["p0 s0", "p0 s2"], solutions: 2, work: 15, entries: 8,
                           contrast: "p0 s0 unsynced", deadEnds: [6, 0], target: "synced:4"))
        r.append(solvedRow("r03-g19-pair", ["p1 s1"], solutions: 5, work: 25, entries: 13,
                           contrast: "p0 s0 contact:8:0,1", deadEnds: [4, 4], target: "synced:3"))
        r.append(solvedRow("r03-g19-locked", ["p0 s0", "p2 s2"], solutions: 13, work: 71, entries: 36,
                           contrast: "p0 s0 unsynced", deadEnds: [5, 18], target: "synced:10"))
        r.append(solvedRow("r03-g19-quad", ["p2 s0"], solutions: 1_237, work: 14_701, entries: 7_351,
                           contrast: "p0 s0 contact:22:2,3", deadEnds: [1_293, 4_821], target: "synced:18"))
        r.append(solvedRow("r03-g19-tight", ["p0 s0", "p1 s0"], solutions: 1, work: 13, entries: 7,
                           contrast: "p0 s0 unsynced", deadEnds: [6, 0], target: "synced:3"))
        // The counterexamples of this feature (§Counterexamples 2 and 3).
        r.append(solvedRow("r03-g19-cx-flag", ["p0 s1", "p1 s0"], solutions: 1, work: 25, entries: 13,
                           contrast: "p0 s0 contact:2:0,1"))
        r.append(solvedRow("r03-g19-cx-still", ["p0 s1"], solutions: 3, work: 7, entries: 4,
                           contrast: "p0 s1 unsynced"))
        // The seeded levels (seed 1902).
        r.append(solvedRow(sfID(1), ["p0 s0", "p0 s1"], solutions: 1, work: 7, entries: 4,
                           contrast: "p0 s0 unsynced"))
        r.append(solvedRow(sfID(2), ["p0 s2"], solutions: 12, work: 271, entries: 136, contrast: "p0 s0 unsynced"))
        r.append(solvedRow(sfID(3), ["p0 s1"], solutions: 3, work: 7, entries: 4, contrast: "p0 s1 unsynced"))
        r.append(unsolvableRow(sfID(4), work: 57, entries: 29))
        r.append(solvedRow(sfID(5), ["p1 s0", "p1 s1"], solutions: 4, work: 43, entries: 22,
                           contrast: "p0 s0 unsynced"))
        r.append(solvedRow(sfID(6), ["p1 s1"], solutions: 4, work: 15, entries: 8, contrast: "p1 s0 contact:4:0,1"))
        r.append(solvedRow(sfID(7), ["p0 s0", "p0 s1", "p0 s2"], solutions: 1, work: 15, entries: 8,
                           contrast: "p0 s0 contact:1:0,1"))
        r.append(solvedRow(sfID(8), ["p0 s2", "p0 s3"], solutions: 6, work: 31, entries: 16,
                           contrast: "p0 s0 unsynced"))
        r.append(solvedRow(sfID(9), ["p0 s2"], solutions: 3, work: 113, entries: 57, contrast: "p0 s0 contact:3:0,2"))
        r.append(unsolvableRow(sfID(10), work: 19, entries: 10))
        r.append(unsolvableRow(sfID(11), work: 43, entries: 22))
        r.append(solvedRow(sfID(12), ["p1 s2"], solutions: 5, work: 71, entries: 36, contrast: "p0 s2 unsynced"))
        let sf13: [String] = ["p0 s0", "p0 s1", "p0 s2", "p0 s3", "p2 s0", "p2 s1", "p2 s2", "p2 s3"]
        r.append(solvedRow(sfID(13), sf13, solutions: 24, work: 871, entries: 436, contrast: "p0 s0 contact:1:0,2"))
        r.append(solvedRow(sfID(14), ["p0 s0"], solutions: 2, work: 7, entries: 4, contrast: "p0 s0 contact:6:0,1"))
        r.append(solvedRow(sfID(15), ["p0 s0", "p0 s1", "p0 s3"], solutions: 18, work: 121, entries: 61,
                           contrast: "p0 s0 contact:9:0,1"))
        r.append(solvedRow(sfID(16), ["p0 s3"], solutions: 9, work: 31, entries: 16, contrast: "p0 s3 unsynced"))
        let sf17: [String] = ["p0 s0", "p0 s1", "p0 s2", "p0 s3", "p1 s2", "p1 s3", "p2 s0", "p2 s1", "p2 s2",
                              "p2 s3"]
        r.append(solvedRow(sfID(17), sf17, solutions: 3, work: 511, entries: 256, contrast: "p0 s0 contact:5:0,2"))
        r.append(unsolvableRow(sfID(18), work: 361, entries: 181))
        r.append(solvedRow(sfID(19), ["p0 s0"], solutions: 704, work: 2_671, entries: 1_336,
                           contrast: "p0 s0 contact:1:0,2"))
        r.append(solvedRow(sfID(20), ["p1 s0", "p1 s1"], solutions: 2, work: 19, entries: 10,
                           contrast: "p0 s0 unsynced"))
        return r
    }
}

/// The Pendulum Timeglass solver against the independent model's table, the plain enumeration and breadth-first
/// oracles, the counterexamples, the budget, the refusals, the impossibility flag and the whole-loop memo
/// (T-R03G1902-003).
@Suite struct PendulumTimeglassSolverTests {
    typealias Level = PendulumTimeglassLevel
    typealias Solver = PendulumTimeglassSolver
    typealias Run = PendulumTimeglassRun
    typealias Puzzle = PendulumTimeglassPuzzle
    typealias F = TimeglassFixtures
    typealias X = TimeglassSolverFixtures

    // MARK: Helpers

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: TimeglassSchedule?, budget: Int) -> TimeglassSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The toggle of pendulum `pendulum` in slot `slot`.
    static func t(_ pendulum: Int, _ slot: Int) -> TimeglassToggle {
        TimeglassToggle(pendulum: pendulum, slot: slot)
    }

    /// Checks one level's default solve against one model row: kind, work, certificate size, domain sizes and
    /// solutions, the dead ends where given, and for a witness its toggles, counts, contrast and target judgement.
    static func check(_ level: Level, _ row: TimeglassModelRow) throws {
        #expect(level.id == row.id)
        let result: TimeglassSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == row.kind, "\(row.id)")
        #expect(X.work(result) == row.work, "\(row.id)")
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == row.entries, "\(row.id)")
        #expect(proof?.domainSizes == Run.domainSizes(level), "\(row.id)")
        #expect(proof?.solutions.count == row.solutions, "\(row.id)")
        if let deadEnds = row.deadEnds { #expect(X.deadEnds(proof) == deadEnds, "\(row.id)") }
        guard let w = X.witness(result) else {
            #expect(row.toggles.isEmpty && row.target == nil && row.contrast == nil, "\(row.id)")
            return
        }
        #expect(X.texts(w.moves) == row.toggles, "\(row.id)")
        #expect(w.moveCount == row.toggles.count, "\(row.id)")
        #expect(w.solutionCount == row.solutions, "\(row.id)")
        #expect(w.work == row.work, "\(row.id)")
        #expect(w.certificate == proof, "\(row.id)")
        #expect(X.contrastText(w.contrast) == row.contrast, "\(row.id)")
        if let target = row.target {
            #expect(Run.physicalJudge(level, w.target).canonicalText == target, "\(row.id)")
        }
    }

    // MARK: Constants and fixtures

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(TimeglassSolverError.budget(0).reasonCode == "r3-g19.solver")
        #expect(TimeglassSolverError.start("board").reasonCode == "r3-g19.solver")
    }

    @Test func fixturesLoadWithTheModelFingerprints() throws {
        let flag: Level = try X.cxFlag()
        let still: Level = try X.cxStill()
        #expect(flag.fingerprint == "7193158d7af7c1c474829fa262da14f87b571d163bcf52ae50b2946126b6e204")
        #expect(still.fingerprint == "c7c62cb29408f8ddf9be2085068c36925687be918505d62cb1b89553aeea9c05")
        // cx-flag is cx-after's data with the flag set.
        let after: Level = try F.cxAfter()
        #expect(flag.certifiedImpossible && !after.certifiedImpossible)
        #expect(flag.pivots == after.pivots && flag.amplitudes == after.amplitudes && flag.offsets == after.offsets)
        #expect(flag.directions == after.directions && flag.marks == after.marks && flag.loop == after.loop)
        #expect(flag.horizon == after.horizon && flag.window == after.window && flag.budget == after.budget)
        #expect(flag.width == after.width && flag.startHolds == after.startHolds)
        // The 31 levels of the table, in its order, each at most 4,096 schedules but quad (65,536).
        let levels: [Level] = try X.smallLevels()
        let rows: [TimeglassModelRow] = X.rows()
        #expect(levels.count == 31)
        #expect(rows.count == 31)
        var ids: [String] = []
        for level in levels { ids.append(level.id) }
        var expected: [String] = []
        for id in F.ids where id != "r03-g19-wide" { expected.append(id) }
        expected.append("r03-g19-cx-flag")
        expected.append("r03-g19-cx-still")
        for number in 1...20 { expected.append(X.sfID(number)) }
        #expect(ids == expected)
        #expect(Set(ids).count == 31)
        for index in 0..<min(rows.count, levels.count) { #expect(rows[index].id == levels[index].id) }
        for level in levels where level.id != "r03-g19-quad" {
            #expect(X.scheduleCount(level) <= 4_096, "\(level.id)")
        }
        #expect(X.scheduleCount(try F.quad()) == 65_536)
        // Seeded totals: 4 unsolvable, 2 unique (sf-01, sf-07), 14 several; budget = toggles + 0 … 3, or 1 … 6.
        var unsolvable: Int = 0
        var unique: [String] = []
        var several: Int = 0
        for row in rows where row.id.hasPrefix("r03-g19-sf-") {
            if row.solutions == 0 {
                unsolvable += 1
            } else if row.solutions == 1 {
                unique.append(row.id)
            } else {
                several += 1
            }
        }
        #expect(unsolvable == 4)
        #expect(unique == ["r03-g19-sf-01", "r03-g19-sf-07"])
        #expect(several == 14)
        for index in 0..<min(rows.count, levels.count) where rows[index].id.hasPrefix("r03-g19-sf-") {
            let level: Level = levels[index]
            let toggles: Int = rows[index].toggles.count
            #expect(!level.certifiedImpossible, "\(level.id)")
            if rows[index].kind == "unsolvable" {
                #expect(level.budget >= 1 && level.budget <= 6, "\(level.id)")
            } else {
                #expect(level.budget >= max(1, toggles) && level.budget <= toggles + 3, "\(level.id)")
            }
        }
    }

    // MARK: The model's table and the oracles (SC-R03G1902-001, -002)

    @Test func everyLevelGivesTheModelRow() throws {
        let levels: [Level] = try X.smallLevels()
        let rows: [TimeglassModelRow] = X.rows()
        #expect(levels.count == rows.count)
        for index in 0..<min(levels.count, rows.count) { try Self.check(levels[index], rows[index]) }
    }

    @Test func solutionCountEqualsThePlainCountOnEveryLevel() throws {
        var checked: Int = 0
        for level in try X.smallLevels() {
            let result: TimeglassSolverResult = try Solver.solve(level)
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
    }

    @Test func toggleCountEqualsTheBreadthFirstDepth() throws {
        var checked: Int = 0
        for level in try X.smallLevels() where X.scheduleCount(level) <= 4_096 {
            let w: TimeglassWitness? = X.witness(try Solver.solve(level))
            #expect(w?.moveCount == X.plainNearestDepth(level), "\(level.id)")
            checked += 1
        }
        #expect(checked == 30)
        // r03-g19-quad (65,536 schedules): the fewest differing hold bits over the plain enumeration.
        let quad: Level = try F.quad()
        let w: TimeglassWitness? = X.witness(try Solver.solve(quad))
        let nearest: Int? = X.plainNearestBits(quad)
        #expect(nearest == 1)
        #expect(w?.moveCount == nearest)
    }

    @Test func witnessTogglesAreAcceptedInEntryOrderAndEndSynced() throws {
        var witnesses: Int = 0
        for level in try X.smallLevels() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            var state: TimeglassSchedule = level.startSchedule
            var accepted: Int = 0
            for index in 0..<w.moves.count {
                let move: TimeglassToggle = w.moves[index]
                if index > 0 {
                    let previous: TimeglassToggle = w.moves[index - 1]
                    let ascending: Bool = previous.pendulum < move.pendulum
                        || (previous.pendulum == move.pendulum && previous.slot < move.slot)
                    #expect(ascending, "\(level.id) toggle \(index)")
                }
                #expect(puzzle.moves(in: state).contains(move), "\(level.id) toggle \(index)")
                guard let next = puzzle.apply(move, to: state) else { break }
                state = next
                accepted += 1
            }
            #expect(accepted == w.moves.count, "\(level.id)")
            #expect(state == w.target, "\(level.id)")
            #expect(puzzle.isBoard(w.target), "\(level.id)")
            #expect(puzzle.isSolved(w.target), "\(level.id)")
            #expect(F.plainJudge(level, w.target).hasPrefix("synced:"), "\(level.id)")
            #expect(w.moveCount == w.changedEntries, "\(level.id)")
            #expect(w.isUnique == (w.solutionCount == 1), "\(level.id)")
            #expect(w.moveCount > 0, "\(level.id)")
            witnesses += 1
        }
        // 31 levels less the 6 unsolvable ones (cx-swap, cx-repeat, sf-04, sf-10, sf-11, sf-18).
        #expect(witnesses == 25)
    }

    @Test func contrastIsTheFirstToggleThatBreaksTheAlignment() throws {
        for level in try X.smallLevels() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let listed: [TimeglassToggle] = puzzle.moves(in: w.target)
            guard let contrast = w.contrast else {
                Issue.record("\(level.id): no contrast")
                continue
            }
            var position: Int = -1
            for index in 0..<listed.count where listed[index] == contrast.move && position < 0 { position = index }
            #expect(position >= 0, "\(level.id)")
            // Every toggle listed before the contrast still synchronizes.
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
            #expect(!contrast.reason.canonicalText.hasPrefix("synced"), "\(level.id)")
            #expect(contrast.reason != .impossible, "\(level.id)")
        }
    }

    // MARK: Acceptance scenarios (User Stories 1 and 2)

    @Test func acceptanceScenarioFxSmall() throws {
        let level: Level = try F.fxSmall()
        let result: TimeglassSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("fx-small: \(X.kind(result))")
            return
        }
        #expect(w.moves == [Self.t(1, 3), Self.t(2, 2), Self.t(2, 3)])
        #expect(w.target == F.fxSolution)
        #expect(w.target.line == "-|-|2|1,2")
        #expect(Run.physicalJudge(level, w.target) == .synced(tick: 11))
        #expect(w.solutionCount == 1)
        #expect(w.isUnique)
        #expect(w.work == 1_351)
        #expect(w.changedEntries == 3)
        #expect(w.certificate?.entries.count == 676)
        #expect(X.deadEnds(w.certificate) == [87, 588])
        #expect(w.certificate?.solutions == [X.values(level, F.fxSolution)])
        #expect(w.contrast == TimeglassContrast(move: Self.t(0, 0), reason: .contact(tick: 8, first: 0, second: 1)))
        #expect(!w.contradictsFlag)
    }

    @Test func acceptanceScenarioLocked() throws {
        let level: Level = try F.locked()
        let result: TimeglassSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("locked: \(X.kind(result))")
            return
        }
        #expect(w.moves == [Self.t(0, 0), Self.t(2, 2)])
        #expect(w.target.line == "0,1|-|2")
        #expect(Run.physicalJudge(level, w.target) == .synced(tick: 10))
        #expect(w.solutionCount == 13)
        #expect(w.work == 71)
        // The locked p1's slot-0 hold is untouched and p1 is never toggled.
        #expect(w.target.holds[0].contains(1))
        #expect(!w.target.holds[1].contains(1) && !w.target.holds[2].contains(1))
        for move in w.moves { #expect(move.pendulum != 1) }
    }

    @Test func acceptanceScenarioTiesAndUnsolvableLevels() throws {
        // pair: 5 solutions; the kept one is the first vector in odometer order among the 1-toggle ones (p1 s1).
        let pair: Level = try F.pair()
        let w: TimeglassWitness? = X.witness(try Solver.solve(pair))
        #expect(w?.moves == [Self.t(1, 1)])
        #expect(w?.solutionCount == 5)
        let start: [Int] = X.values(pair, pair.startSchedule)
        var firstNearest: [Int]? = nil
        for schedule in F.plainAllSchedules(pair) where F.plainJudge(pair, schedule).hasPrefix("synced:") {
            let bits: [Int] = X.values(pair, schedule)
            var differing: Int = 0
            for index in 0..<bits.count where bits[index] != start[index] { differing += 1 }
            if differing == 1 && firstNearest == nil { firstNearest = bits }
        }
        if let target = w?.target { #expect(firstNearest == X.values(pair, target)) }
        // cx-swap and cx-repeat: unsolvable with 10- and 4-entry certificates and work 19 and 7.
        let swap: TimeglassSolverResult = try Solver.solve(try F.cxSwap())
        let repeated: TimeglassSolverResult = try Solver.solve(try F.cxRepeat())
        #expect(X.kind(swap) == "unsolvable")
        #expect(X.kind(repeated) == "unsolvable")
        #expect(X.work(swap) == 19)
        #expect(X.work(repeated) == 7)
        #expect(X.certificate(swap)?.entries.count == 10)
        #expect(X.certificate(repeated)?.entries.count == 4)
    }

    // MARK: Counterexamples (SC-R03G1902-008)

    @Test func pruningWaitsForAWholeLoop() throws {
        // Counterexample 1: the start run of fx-small is contact:6:0,1, yet neither the root nor a partly decided p1
        // is cut: every prefix of the only solution is judged sound.
        let level: Level = try F.fxSmall()
        #expect(Run.physicalJudge(level, level.startSchedule) == .contact(tick: 6, first: 0, second: 1))
        let solution: [Int] = X.values(level, F.fxSolution)
        #expect(solution == [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1])
        for length in 0...solution.count {
            let prefix: [Int] = Array(solution.prefix(length))
            #expect(Run.firstViolation(level, prefix: prefix) == nil, "prefix \(length)")
            #expect(F.plainFirstViolation(level, prefix: prefix) == nil, "prefix \(length)")
        }
        #expect(Run.firstViolation(level, prefix: [0, 0, 0, 0, 0]) == nil)
        let result: TimeglassSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        #expect(X.witness(result)?.moveCount == 3)
        #expect(X.witness(result)?.solutionCount == 1)
        #expect(X.work(result) == 1_351)
        #expect(X.certificate(result)?.entries.count == 676)
    }

    @Test func dishonestFlagIsContradicted() throws {
        // Counterexample 2: cx-flag solves physically; the play's judgement says impossible.
        let level: Level = try X.cxFlag()
        #expect(level.certifiedImpossible)
        let result: TimeglassSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("cx-flag: \(X.kind(result))")
            return
        }
        #expect(w.moves == [Self.t(0, 1), Self.t(1, 0)])
        #expect(w.target.line == "1|0")
        #expect(Run.physicalJudge(level, w.target) == .synced(tick: 3))
        #expect(Run.judge(level, w.target) == .impossible)
        #expect(w.solutionCount == 1)
        #expect(w.work == 25)
        #expect(w.certificate?.entries.count == 13)
        #expect(w.contradictsFlag)
        // The same data without the flag (cx-after) gives the same witness with the flag false.
        let after: TimeglassWitness? = X.witness(try Solver.solve(try F.cxAfter()))
        #expect(after?.moves == w.moves)
        #expect(after?.target == w.target)
        #expect(after?.certificate == w.certificate)
        #expect(after?.contradictsFlag == false)
    }

    @Test func contrastSkipsAToggleThatStillSynchronizes() throws {
        // Counterexample 3: cx-still synchronizes at -|0, 0|- and 0|0; its start -|- does not.
        let level: Level = try X.cxStill()
        #expect(Run.physicalJudge(level, level.startSchedule) == .unsynced)
        #expect(Run.physicalJudge(level, F.schedule([[], [0]])) == .synced(tick: 3))
        #expect(Run.physicalJudge(level, F.schedule([[0], []])) == .synced(tick: 4))
        #expect(Run.physicalJudge(level, F.schedule([[0], [0]])) == .synced(tick: 3))
        #expect(X.plainCount(level) == 3)
        let result: TimeglassSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("cx-still: \(X.kind(result))")
            return
        }
        #expect(w.moves == [Self.t(0, 1)])
        #expect(w.target.line == "-|0")
        #expect(w.solutionCount == 3)
        #expect(w.work == 7)
        #expect(w.certificate?.entries.count == 4)
        #expect(w.contrast == TimeglassContrast(move: Self.t(0, 1), reason: .unsynced))
        // From the start 0|0 both toggles still synchronize: trivial with no contrast.
        let fromBoth: TimeglassSolverResult = try Solver.solve(level, start: F.schedule([[0], [0]]))
        guard case let .trivial(again) = fromBoth else {
            Issue.record("cx-still from 0|0: \(X.kind(fromBoth))")
            return
        }
        #expect(again.moves.isEmpty)
        #expect(again.moveCount == 0)
        #expect(again.contrast == nil)
        #expect(again.target.line == "0|0")
        #expect(again.solutionCount == 3)
        #expect(again.work == w.work)
        #expect(again.certificate == w.certificate)
    }

    @Test func contrastsPastTheFirstListedToggle() throws {
        // FR-R03G1902-008: sf-03, sf-12 and sf-16 (and cx-still) report their contrast past the first listed toggle;
        // sf-16 skips three toggles that still synchronize.
        let levels: [Level] = [try X.cxStill(), try X.sf(3), try X.sf(12), try X.sf(16)]
        let positions: [Int] = [1, 1, 2, 3]
        var cases: [(level: Level, position: Int)] = []
        for index in 0..<levels.count { cases.append((levels[index], positions[index])) }
        for item in cases {
            guard let w = X.witness(try Solver.solve(item.level)), let contrast = w.contrast else {
                Issue.record("\(item.level.id): no contrast")
                continue
            }
            let listed: [TimeglassToggle] = Puzzle(level: item.level).moves(in: w.target)
            #expect(listed.first != contrast.move, "\(item.level.id)")
            guard item.position < listed.count else {
                Issue.record("\(item.level.id): \(listed.count) toggles listed")
                continue
            }
            #expect(listed[item.position] == contrast.move, "\(item.level.id)")
        }
    }

    @Test func synchronizingStartIsTrivial() throws {
        let level: Level = try F.fxSmall()
        let fromStart: TimeglassWitness? = X.witness(try Solver.solve(level))
        let result: TimeglassSolverResult = try Solver.solve(level, start: F.fxSolution)
        guard case let .trivial(w) = result else {
            Issue.record("fx-small from its solution: \(X.kind(result))")
            return
        }
        #expect(w.moves.isEmpty)
        #expect(w.moveCount == 0)
        #expect(w.changedEntries == 0)
        #expect(w.target == F.fxSolution)
        #expect(w.solutionCount == 1)
        #expect(X.contrastText(w.contrast) == "p0 s0 contact:8:0,1")
        // The search tree does not depend on the start: the same work and certificate.
        #expect(w.work == 1_351)
        #expect(w.work == fromStart?.work)
        #expect(w.certificate == fromStart?.certificate)
        #expect(!w.contradictsFlag)
    }

    // MARK: Budget (SC-R03G1902-003, FR-R03G1902-005)

    @Test func budgetBoundariesOfFxSmall() throws {
        let level: Level = try F.fxSmall()
        #expect(try Solver.solve(level, budget: 1) == .undecided(work: 1))
        #expect(try Solver.solve(level, budget: 1_350) == .undecided(work: 1_350))
        let atNeed: TimeglassSolverResult = try Solver.solve(level, budget: 1_351)
        let full: TimeglassSolverResult = try Solver.solve(level)
        #expect(X.kind(atNeed) == "solved")
        #expect(X.work(atNeed) == 1_351)
        #expect(atNeed == full)
    }

    @Test func budgetBoundariesOfQuadCxSwapAndWide() throws {
        let quad: Level = try F.quad()
        #expect(try Solver.solve(quad, budget: 14_700) == .undecided(work: 14_700))
        let atNeed: TimeglassSolverResult = try Solver.solve(quad, budget: 14_701)
        guard case let .solved(w) = atNeed else {
            Issue.record("quad at 14,701: \(X.kind(atNeed))")
            return
        }
        #expect(w.moves == [Self.t(2, 0)])
        #expect(w.solutionCount == 1_237)
        #expect(w.work == 14_701)
        #expect(w.certificate?.entries.count == 7_351)
        #expect(w.contrast == TimeglassContrast(move: Self.t(0, 0), reason: .contact(tick: 22, first: 2, second: 3)))
        let full: TimeglassSolverResult = try Solver.solve(quad)
        #expect(atNeed == full)
        let swap: Level = try F.cxSwap()
        #expect(try Solver.solve(swap, budget: 18) == .undecided(work: 18))
        let decided: TimeglassSolverResult = try Solver.solve(swap, budget: 19)
        #expect(X.kind(decided) == "unsolvable")
        #expect(X.work(decided) == 19)
        #expect(X.certificate(decided)?.entries.count == 10)
        // r03-g19-wide is never searched at a larger budget in the tests.
        #expect(try Solver.solve(try F.wide(), budget: 100_000) == .undecided(work: 100_000))
    }

    // MARK: Refusals (FR-R03G1902-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try F.fxSmall()
        let locked: Level = try F.locked()
        let budget: Int = Solver.defaultBudget
        #expect(Self.refusal(level, start: nil, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: nil, budget: 100_000_001) == .budget(100_000_001))
        // The five non-board starts of clarify Q4.
        let threeSlots: TimeglassSchedule = F.schedule([[], [], []])
        let unsorted: TimeglassSchedule = F.schedule([[], [], [], [2, 1]])
        let repeated: TimeglassSchedule = F.schedule([[], [], [], [1, 1]])
        let noPendulum: TimeglassSchedule = F.schedule([[4], [], [], []])
        let lockedMoved: TimeglassSchedule = F.schedule([[], [], []])
        #expect(Self.refusal(level, start: threeSlots, budget: budget) == .start("board"))
        #expect(Self.refusal(level, start: unsorted, budget: budget) == .start("board"))
        #expect(Self.refusal(level, start: repeated, budget: budget) == .start("board"))
        #expect(Self.refusal(level, start: noPendulum, budget: budget) == .start("board"))
        #expect(Self.refusal(locked, start: lockedMoved, budget: budget) == .start("board"))
        // The budget is checked first.
        #expect(Self.refusal(level, start: unsorted, budget: 0) == .budget(0))
        #expect(Self.refusal(locked, start: lockedMoved, budget: 0) == .budget(0))
        var refusals: [TimeglassSolverError] = []
        for wrong in [0, 100_000_001] {
            if let error = Self.refusal(level, start: nil, budget: wrong) { refusals.append(error) }
        }
        for start in [threeSlots, unsorted, repeated, noPendulum] {
            if let error = Self.refusal(level, start: start, budget: budget) { refusals.append(error) }
        }
        if let error = Self.refusal(locked, start: lockedMoved, budget: budget) { refusals.append(error) }
        #expect(refusals.count == 7)
        for error in refusals { #expect(error.reasonCode == "r3-g19.solver") }
        // Accepted: the ends of the range and a board that moves only free pendulums (1|0|2 on locked).
        #expect(Self.refusal(level, start: nil, budget: 1) == nil)
        #expect(Self.refusal(try F.cxRepeat(), start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(locked, start: F.schedule([[1], [0], [2]]), budget: budget) == nil)
    }

    // MARK: Budget-exceeding witness and the flag

    @Test func tightWitnessExceedsItsLevelBudget() throws {
        let level: Level = try F.tight()
        #expect(level.budget == 1)
        let w: TimeglassWitness? = X.witness(try Solver.solve(level))
        #expect(w?.moves == [Self.t(0, 0), Self.t(1, 0)])
        #expect((w?.moveCount ?? 0) > level.budget)
        #expect(w?.solutionCount == 1)
    }

    @Test func flagContradictionOnlyOnTheFlaggedSolvableLevel() throws {
        var flagged: [String] = []
        for level in try X.smallLevels() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            if !level.certifiedImpossible { #expect(!w.contradictsFlag, "\(level.id)") }
            if w.contradictsFlag { flagged.append(level.id) }
        }
        #expect(flagged == ["r03-g19-cx-flag"])
    }

    @Test func solvesAreDeterministic() throws {
        for level in [try F.fxSmall(), try F.locked(), try X.sf(19), try X.cxStill()] {
            let first: TimeglassSolverResult = try Solver.solve(level)
            let second: TimeglassSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: The whole-loop judgement memo (SC-R03G1902-009, FR-R03G1902-002)

    @Test func memoTimelineRunsAndResultEqualTheSolve() throws {
        let levels: [Level] = [try F.fxSmall(), try F.locked(), try F.quad()]
        let runs: [Int] = [721, 41, 7_841]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let observed: (result: TimeglassSolverResult, timelineRuns: Int) = try Solver.searched(
                level, start: nil, budget: Solver.defaultBudget)
            #expect(observed.timelineRuns == runs[index], "\(level.id)")
            let solved: TimeglassSolverResult = try Solver.solve(level)
            #expect(observed.result == solved, "\(level.id)")
        }
    }

    @Test func memoEqualsThePlainClosure() throws {
        // CheapestDialSearch.run with firstViolation at every node gives the same work, count, best and certificate.
        for level in [try F.fxSmall(), try F.locked(), try F.quad()] {
            let sizes: [Int] = Run.domainSizes(level)
            let start: [Int] = X.values(level, level.startSchedule)
            let wraps: [Bool] = Array(repeating: false, count: sizes.count)
            let plain: CheapestDialOutcome?
            do {
                plain = try CheapestDialSearch.run(
                    sizes: sizes, start: start, wraps: wraps, budget: Solver.defaultBudget,
                    keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) })
            } catch {
                Issue.record("\(level.id): plain search refused \(error)")
                continue
            }
            guard let outcome = plain, let w = X.witness(try Solver.solve(level)) else {
                Issue.record("\(level.id): no plain outcome or no witness")
                continue
            }
            #expect(outcome.search.finished, "\(level.id)")
            #expect(outcome.search.work == w.work, "\(level.id)")
            #expect(outcome.search.solutionCount == w.solutionCount, "\(level.id)")
            #expect(outcome.best == X.values(level, w.target), "\(level.id)")
            #expect(outcome.bestChanged == w.changedEntries, "\(level.id)")
            #expect(outcome.search.refutation == w.certificate, "\(level.id)")
        }
    }

    @Test func memoJudgesLikeTheRunAndKeepsAtMostOnePerDepth() throws {
        for level in [try F.fxSmall(), try F.locked(), try F.quad()] {
            let sizes: [Int] = Run.domainSizes(level)
            let start: [Int] = X.values(level, level.startSchedule)
            let wraps: [Bool] = Array(repeating: false, count: sizes.count)
            let freeCount: Int = level.freePendulums.count
            var memo: TimeglassJudgementMemo = TimeglassJudgementMemo(level: level)
            var calls: Int = 0
            var mismatches: Int = 0
            var overKept: Int = 0
            let found: CheapestDialOutcome?
            do {
                found = try CheapestDialSearch.run(
                    sizes: sizes, start: start, wraps: wraps, budget: Solver.defaultBudget,
                    keepLimit: Solver.certificateLimit,
                    violated: { (prefix: [Int]) -> Int? in
                        let kept: Int? = memo.judge(prefix)
                        if kept != Run.firstViolation(level, prefix: prefix) { mismatches += 1 }
                        if memo.keptCount > freeCount { overKept += 1 }
                        calls += 1
                        return kept
                    })
            } catch {
                Issue.record("\(level.id): memo search refused \(error)")
                continue
            }
            #expect(mismatches == 0, "\(level.id)")
            #expect(overKept == 0, "\(level.id)")
            #expect(calls == found?.search.work, "\(level.id)")
            #expect(memo.runs < calls, "\(level.id)")
            #expect(memo.keptCount <= freeCount, "\(level.id)")
            let observed: (result: TimeglassSolverResult, timelineRuns: Int) = try Solver.searched(
                level, start: nil, budget: Solver.defaultBudget)
            #expect(memo.runs == observed.timelineRuns, "\(level.id)")
        }
    }
}
