// MoireObservatorySolverTests — feature R03-G22-02 T-R03G2202-004, -005, -007 and -010 (agent C) (User Stories 1,
// 2 and 4; FR-R03G2202-001 … 008, 011; SC-R03G2202-001 … 003, 005, 008; contracts/solver.md §Tests). The solver side
// of Moire Observatory's deterministic solver, written from the contract and the independent model's predictions
// (spec §Model predictions; prediction digest f980bb4e…):
// - fixtures: the four data-only levels and the twelve seeded levels with their model fingerprints;
// - part 1: the 24-row model table (verdict, witness edits, solution count, work, node bound, certificate entries,
//   dead ends per constraint, target and its physical judgement, contrast); the plain-count and plain-reach oracles;
//   witnesses applied edit by edit; the acceptance scenarios of User Story 1; the three counterexamples (judges that
//   decide a layer too early, read the start or judge forbidden points on a prefix; a dishonest flag; an edit is one
//   dial change);
// - part 2: the budget boundaries, the worst level at the node bound, the defaults, the refusals, the board rule, the
//   node bound and the reasons that cannot fire (plan §Reasons that cannot fire, rows 1 … 5, 9 … 11);
// - part 3: the contrast of every level, the skip cases, the trivial starts and the locked-layer rule.
//
// Shared fixture API (used by MoireObservatoryReplayTests): `MoireModelRow`, `MoireSolverFixtures` (`fxB3()`,
// `cxFlag()`, `cxRing()`, `worst()`, `sfID(_:)`, `make(…)`, `sf(_:)`, `smallLevels()`, `plainCount(_:)`,
// `nodeBound(_:)`, `wholeTree(_:)`, `table`, `rows()`). `r03-g22-wide` is searched at the default budget (1,345 nodes)
// where a test needs it; `r03-g22-worst` only in `worstLevelAttainsTheNodeBound` (twice). Expected values are the
// model's; a mismatch is traced in research §Tuning, never re-pinned to the Swift output. No seed at run time, no
// floating point; the only clock reading is the worst test's printed duration. Explicit types, plain loops, flat
// literals.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// One row of spec §Model predictions: a level's result from its own start, as the independent model gives it.
struct MoireModelRow: Sendable {
    /// The level id ("r03-g22-…").
    let id: String
    /// "solved" or "unsolvable" (from the level's start).
    let kind: String
    /// The witness edits, "l<k> r<v>" or "l<k> o<v>", in variable order; [] when unsolvable.
    let edits: [String]
    /// The number of revealing settings.
    let solutions: Int
    /// The search work (nodes visited, equal to the sky judgements).
    let work: Int
    /// The node bound of the free layers (``MoireSolverFixtures/nodeBound(_:)``).
    let bound: Int
    /// The certificate entries.
    let entries: Int
    /// The dead ends per constraint, [constraint 0, constraint 1, constraint 2].
    let deadEnds: [Int]
    /// The target setting line; nil when unsolvable.
    let target: String?
    /// The target's physical judgement ("solved:<k>"); nil when unsolvable.
    let judgement: String?
    /// The contrast, "l<k> r<v> <judgement>" or "l<k> o<v> <judgement>"; nil for none.
    let contrast: String?
}

/// The solver's test levels and the plain oracles, shared by the solver and replay suites.
enum MoireSolverFixtures {
    typealias Level = MoireObservatoryLevel
    typealias E = MoireObservatoryError
    typealias F = MoireObservatoryFixtures

    // MARK: Data-only levels

    /// r03-g22-fx-b3 (data-only): fx-small's data with budget 3 (model fingerprint 1652acc2…). The witness needs 4
    /// edits, so the play refuses its fourth edit with `budgetExhausted`. Cost: the initializer's.
    static func fxB3() throws(E) -> Level {
        try Level(id: "r03-g22-fx-b3", width: 8, height: 7, periods: [2, 3, 4], rotations: [2, 7, 5],
                  offsets: [1, 0, 3], locked: [0], targetX: [5, 2], targetY: [2, 5], forbiddenX: [6],
                  forbiddenY: [5], allowance: 2, budget: 3)
    }

    /// r03-g22-cx-flag (data-only, counterexample 2): locked's data with `certifiedImpossible` true (model fingerprint
    /// ffed223f…). The physical search still finds `4/2,5/0,0/1` (solved:0). Cost: the initializer's.
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g22-cx-flag", width: 7, height: 7, periods: [3, 2, 5], rotations: [4, 5, 7],
                  offsets: [2, 0, 1], locked: [0, 1], targetX: [4, 4], targetY: [1, 4], forbiddenX: [3],
                  forbiddenY: [4], allowance: 1, budget: 3, certifiedImpossible: true)
    }

    /// r03-g22-cx-ring (data-only, counterexample 3): sky 4 × 6, layers (3, 1, 0) (2, 4, 0) as (period, rotation,
    /// offset), l1 locked, target 1.0, forbidden 3.2, allowance 3, budget 1 (model fingerprint d9cbf271…).
    /// Cost: the initializer's.
    static func cxRing() throws(E) -> Level {
        try Level(id: "r03-g22-cx-ring", width: 4, height: 6, periods: [3, 2], rotations: [1, 4], offsets: [0, 0],
                  locked: [1], targetX: [1], targetY: [0], forbiddenX: [3], forbiddenY: [2], allowance: 3, budget: 1)
    }

    /// r03-g22-worst (data-only): sky 12 × 12, layers (6, 0, 0) (6, 1, 0) (6, 2, 0) (6, 3, 0), none locked, target
    /// 6.6, no forbidden point, allowance 0, budget 40 (model fingerprint 01dd7b1c…; start strays:3). Its search
    /// attains the node bound 32,761 of the level limits. Cost: the initializer's.
    static func worst() throws(E) -> Level {
        try Level(id: "r03-g22-worst", width: 12, height: 12, periods: [6, 6, 6, 6], rotations: [0, 1, 2, 3],
                  offsets: [0, 0, 0, 0], locked: [], targetX: [6], targetY: [6], allowance: 0, budget: 40)
    }

    // MARK: Seeded levels

    /// The id of seeded level `number`: "r03-g22-sf-<nn>" (two digits). Cost O(1).
    static func sfID(_ number: Int) -> String {
        number < 10 ? "r03-g22-sf-0\(number)" : "r03-g22-sf-\(number)"
    }

    /// A seeded level through the level initializer: id ``sfID(_:)``, targets and forbidden points as flat
    /// `[x, y, …]` pairs, `flagged` as `certifiedImpossible`. Cost: the initializer's.
    static func make(_ number: Int, width: Int, height: Int, periods: [Int], rotations: [Int], offsets: [Int],
                     locked: [Int], targets: [Int], forbidden: [Int], allowance: Int, budget: Int,
                     flagged: Bool) throws(E) -> Level {
        var targetX: [Int] = []
        var targetY: [Int] = []
        var index: Int = 0
        while index + 1 < targets.count {
            targetX.append(targets[index])
            targetY.append(targets[index + 1])
            index += 2
        }
        var forbiddenX: [Int] = []
        var forbiddenY: [Int] = []
        index = 0
        while index + 1 < forbidden.count {
            forbiddenX.append(forbidden[index])
            forbiddenY.append(forbidden[index + 1])
            index += 2
        }
        return try Level(id: sfID(number), width: width, height: height, periods: periods, rotations: rotations,
                         offsets: offsets, locked: locked, targetX: targetX, targetY: targetY,
                         forbiddenX: forbiddenX, forbiddenY: forbiddenY, allowance: allowance, budget: budget,
                         certifiedImpossible: flagged)
    }

    /// Seeded level r03-g22-sf-<n> for n in 1 … 12, the literals of spec §Model predictions (drawn once by the model
    /// with seed 2202; no seed at run time). Any other n is a precondition failure. Cost: the initializer's.
    static func sf(_ n: Int) throws(E) -> Level {
        switch n {
        case 1:
            return try make(1, width: 3, height: 5, periods: [3, 3, 2], rotations: [5, 4, 3], offsets: [0, 2, 1],
                            locked: [1, 2], targets: [1, 1], forbidden: [], allowance: 0, budget: 1, flagged: true)
        case 2:
            return try make(2, width: 5, height: 5, periods: [3, 4], rotations: [5, 1], offsets: [2, 0], locked: [],
                            targets: [2, 2, 4, 2], forbidden: [0, 4], allowance: 1, budget: 5, flagged: false)
        case 3:
            return try make(3, width: 4, height: 3, periods: [2, 4, 5], rotations: [7, 5, 1], offsets: [1, 2, 2],
                            locked: [0], targets: [1, 1], forbidden: [], allowance: 0, budget: 2, flagged: false)
        case 4:
            return try make(4, width: 6, height: 4, periods: [3, 4], rotations: [2, 1], offsets: [1, 0], locked: [],
                            targets: [4, 1], forbidden: [2, 0, 5, 2], allowance: 3, budget: 2, flagged: false)
        case 5:
            return try make(5, width: 3, height: 4, periods: [2, 5, 3], rotations: [0, 6, 6], offsets: [1, 1, 0],
                            locked: [2], targets: [0, 0], forbidden: [], allowance: 3, budget: 2, flagged: false)
        case 6:
            return try make(6, width: 6, height: 3, periods: [4, 3], rotations: [3, 0], offsets: [0, 0], locked: [],
                            targets: [4, 2], forbidden: [], allowance: 2, budget: 2, flagged: false)
        case 7:
            return try make(7, width: 8, height: 6, periods: [4, 5], rotations: [4, 0], offsets: [0, 2], locked: [],
                            targets: [1, 0, 5, 4, 7, 5], forbidden: [6, 0], allowance: 2, budget: 5, flagged: true)
        case 8:
            return try make(8, width: 5, height: 8, periods: [4, 3], rotations: [5, 7], offsets: [3, 0], locked: [1],
                            targets: [3, 3], forbidden: [2, 4, 2, 6], allowance: 1, budget: 1, flagged: false)
        case 9:
            return try make(9, width: 8, height: 4, periods: [4, 3], rotations: [1, 5], offsets: [1, 2], locked: [],
                            targets: [5, 0, 7, 0, 7, 1], forbidden: [2, 1], allowance: 0, budget: 5, flagged: true)
        case 10:
            return try make(10, width: 7, height: 8, periods: [5, 4], rotations: [3, 0], offsets: [2, 1], locked: [],
                            targets: [4, 1, 3, 6], forbidden: [4, 2, 2, 3], allowance: 1, budget: 6, flagged: false)
        case 11:
            return try make(11, width: 4, height: 3, periods: [2, 5], rotations: [5, 3], offsets: [0, 0], locked: [0],
                            targets: [0, 0, 2, 2], forbidden: [], allowance: 1, budget: 1, flagged: false)
        case 12:
            return try make(12, width: 4, height: 3, periods: [4, 3], rotations: [7, 7], offsets: [0, 2], locked: [],
                            targets: [3, 0, 0, 1], forbidden: [2, 0, 1, 2], allowance: 0, budget: 6, flagged: false)
        default:
            preconditionFailure("no seeded level \(n)")
        }
    }

    /// The 24 small levels in the table's order: the nine fixed levels but `wide`, fx-b3, cx-flag, cx-ring,
    /// sf-01 … 12. Cost: 24 initializers.
    static func smallLevels() throws(E) -> [Level] {
        var result: [Level] = [try F.fxSmall(), try F.cxParity(), try F.cxForbidden(), try F.cxStrays(),
                               try F.pair(), try F.trio(), try F.quad(), try F.locked(), try F.tight(), try fxB3(),
                               try cxFlag(), try cxRing()]
        for number in 1...12 { result.append(try sf(number)) }
        return result
    }

    // MARK: Plain oracles

    /// The number of settings of `IndependentSky.allSettings` whose `IndependentSky.judgement` starts with
    /// "solved:" (physical; the flag is ignored). Cost: one plain judgement per setting.
    static func plainCount(_ level: Level) -> Int {
        var count: Int = 0
        for setting in IndependentSky.allSettings(level)
        where IndependentSky.judgement(level, setting).hasPrefix("solved:") {
            count += 1
        }
        return count
    }

    /// The node bound of the constraint form: 1 + Σ_(k = 0 … F − 1) 8^k · 8 · (1 + p_(k+1)) over the periods of
    /// `level.freeLayers` (353 for fx-small, 32,761 at the level limits). Cost O(layers).
    static func nodeBound(_ level: Level) -> Int {
        let rotations: Int = MoireObservatoryLevel.rotationCount
        var total: Int = 1
        var above: Int = 1
        for layer in level.freeLayers {
            total += above * rotations * (1 + level.periods[layer])
            above *= rotations
        }
        return total
    }

    /// The whole tree of the search: 1 plus the running products of `MoireObservatorySky.domainSizes(level)` (993 for
    /// fx-small). Cost O(layers).
    static func wholeTree(_ level: Level) -> Int {
        var total: Int = 1
        var product: Int = 1
        for size in MoireObservatorySky.domainSizes(level) {
            product *= size
            total += product
        }
        return total
    }

    // MARK: Model table

    /// The 24 rows of spec §Model predictions in ``smallLevels()`` order, one ";"-separated line each: id; kind;
    /// edits (","-separated); solutions; work; node bound; entries; dead ends "c0,c1,c2"; target; judgement; contrast
    /// (empty for none).
    static let table: [String] = [
        "r03-g22-fx-small;solved;l1 r0,l1 o1,l2 r2,l2 o1;1;353;353;272;264,1,6;2/1,0/1,2/1;solved:2;l1 r1 missing:5.2",
        "r03-g22-cx-parity;unsolvable;;0;1;25;1;1,0,0;;;",
        "r03-g22-cx-forbidden;unsolvable;;0;25;25;16;8,8,0;;;",
        "r03-g22-cx-strays;unsolvable;;0;25;25;16;8,0,8;;;",
        "r03-g22-pair;solved;l1 r1,l1 o0;2;41;41;32;29,0,1;3/2,1/0;solved:1;l1 r0 missing:2.4",
        "r03-g22-trio;solved;l1 r2,l1 o2,l2 r6,l2 o1;3;177;417;141;138,0,0;2/0,2/2,6/1;solved:0;l1 r0 missing:8.2",
        "r03-g22-quad;solved;l1 r0,l3 r3,l3 o0;2;73;353;55;52,0,1;5/0,0/2,0/0,3/0;solved:2;l1 r1 missing:4.0",
        "r03-g22-locked;solved;l2 r0;1;49;49;40;39,0,0;4/2,5/0,0/1;solved:0;l2 r1 missing:4.4",
        "r03-g22-tight;solved;l1 o3;2;41;41;32;24,1,5;1/0,2/3;solved:0;l1 r0 strays:1",
        "r03-g22-fx-b3;solved;l1 r0,l1 o1,l2 r2,l2 o1;1;353;353;272;264,1,6;2/1,0/1,2/1;solved:2;l1 r1 missing:5.2",
        "r03-g22-cx-flag;solved;l2 r0;1;49;49;40;39,0,0;4/2,5/0,0/1;solved:0;l2 r1 missing:4.4",
        "r03-g22-cx-ring;solved;l0 r4;5;33;33;24;16,3,0;4/0,4/0;solved:3;l0 r0 missing:1.0",
        "r03-g22-sf-01;unsolvable;;0;33;33;24;16,0,8;;;",
        "r03-g22-sf-02;solved;l0 r4,l0 o1,l1 o2;2;73;353;55;52,0,1;4/1,1/2;solved:1;l0 r0 missing:4.2",
        "r03-g22-sf-03;solved;l1 r2;61;425;425;344;280,0,3;7/1,2/2,1/2;solved:0;l1 r0 missing:1.1",
        "r03-g22-sf-04;solved;l1 r0;54;353;353;272;208,9,1;2/1,0/0;solved:1;l0 r0 missing:4.1",
        "r03-g22-sf-05;solved;l0 o0,l1 o0;64;409;409;328;264,0,0;0/0,6/0,6/0;solved:1;l0 o1 missing:0.0",
        "r03-g22-sf-06;solved;l1 o2;63;297;297;216;152,0,1;3/0,0/2;solved:1;l0 r1 missing:4.2",
        "r03-g22-sf-07;unsolvable;;0;137;425;110;110,0,0;;;",
        "r03-g22-sf-08;solved;l0 r3;2;41;41;32;24,1,5;3/3,7/0;solved:1;l0 r0 missing:3.3",
        "r03-g22-sf-09;unsolvable;;0;41;297;32;32,0,0;;;",
        "r03-g22-sf-10;solved;l0 r4,l0 o4,l1 r2,l1 o3;1;89;369;71;70,0,0;4/4,2/3;solved:1;l0 r0 missing:4.1",
        "r03-g22-sf-11;solved;l1 r6;1;49;49;40;39,0,0;5/0,6/0;solved:0;l1 r0 missing:2.2",
        "r03-g22-sf-12;solved;l0 r6,l0 o3,l1 r0,l1 o0;1;73;297;55;54,0,0;6/3,0/0;solved:0;l0 r0 missing:3.0",
    ]

    /// The rows of ``table``, parsed in a loop. A malformed line gives a row whose id is "malformed". Cost O(table).
    static func rows() -> [MoireModelRow] {
        var result: [MoireModelRow] = []
        for line in table {
            var parts: [String] = []
            for part in line.split(separator: ";", omittingEmptySubsequences: false) { parts.append(String(part)) }
            guard parts.count == 11 else {
                result.append(MoireModelRow(id: "malformed", kind: "", edits: [], solutions: -1, work: -1, bound: -1,
                                            entries: -1, deadEnds: [], target: nil, judgement: nil, contrast: nil))
                continue
            }
            var edits: [String] = []
            for edit in parts[2].split(separator: ",") { edits.append(String(edit)) }
            var deadEnds: [Int] = []
            for count in parts[7].split(separator: ",") { deadEnds.append(Int(count) ?? -1) }
            result.append(MoireModelRow(id: parts[0], kind: parts[1], edits: edits, solutions: Int(parts[3]) ?? -1,
                                        work: Int(parts[4]) ?? -1, bound: Int(parts[5]) ?? -1,
                                        entries: Int(parts[6]) ?? -1, deadEnds: deadEnds,
                                        target: parts[8].isEmpty ? nil : parts[8],
                                        judgement: parts[9].isEmpty ? nil : parts[9],
                                        contrast: parts[10].isEmpty ? nil : parts[10]))
        }
        return result
    }
}

@Suite struct MoireObservatorySolverTests {
    typealias Level = MoireObservatoryLevel
    typealias Sky = MoireObservatorySky
    typealias Solver = MoireObservatorySolver
    typealias Fixture = MoireObservatoryFixtures
    typealias Moire = MoireSolverFixtures
    typealias Searched = (result: MoireSolverResult, sizes: [Int], outcome: CheapestDialOutcome?)

    /// The rejected prefix judges of counterexample 1.
    enum WrongJudge {
        /// A free layer counts as decided once its rotation is set; its offset is read from the stored start.
        case halfDecided
        /// Every prefix is judged by the whole physical sky, undecided dials read from the stored start.
        case startRead
        /// On a proper prefix also constraint 1 when every decided layer lights a forbidden point.
        case forbiddenOnPrefix
    }

    // MARK: Helpers

    /// "l<k> r<v>" for a rotation edit, "l<k> o<v>" for an offset edit.
    static func editText(_ edit: MoireDialEdit) -> String {
        "l\(edit.layer) " + (edit.dial == .rotation ? "r" : "o") + "\(edit.value)"
    }

    /// "<edit> <judgement>", or nil.
    static func contrastText(_ contrast: MoireContrast?) -> String? {
        guard let found = contrast else { return nil }
        return editText(found.move) + " " + found.reason.canonicalText
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: MoireSolverResult) -> MoireWitness? {
        switch result {
        case let .solved(found), let .trivial(found):
            return found
        case .unsolvable, .undecided:
            return nil
        }
    }

    /// "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: MoireSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The work of any result.
    static func work(_ result: MoireSolverResult) -> Int {
        switch result {
        case let .solved(found), let .trivial(found):
            return found.work
        case let .unsolvable(work, _), let .undecided(work):
            return work
        }
    }

    /// The certificate of a decided result.
    static func certificate(_ result: MoireSolverResult) -> ProductRefutation? {
        switch result {
        case let .solved(found), let .trivial(found):
            return found.certificate
        case let .unsolvable(_, certificate):
            return certificate
        case .undecided:
            return nil
        }
    }

    /// The dead ends of `certificate` per constraint, [c0, c1, c2].
    static func deadEnds(_ certificate: ProductRefutation?) -> [Int] {
        var counts: [Int] = [0, 0, 0]
        for entry in certificate?.entries ?? [] {
            if case let .deadEnd(_, constraint) = entry, constraint >= 0, constraint < 3 { counts[constraint] += 1 }
        }
        return counts
    }

    /// Whether `judgement` is `solved`.
    static func isSolved(_ judgement: MoireJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// The constraint of a judgement's kind: 0 missing, 1 forbidden, 2 strays; nil for solved or impossible.
    static func constraint(_ judgement: MoireJudgement) -> Int? {
        switch judgement {
        case .missing: return 0
        case .forbidden: return 1
        case .strays: return 2
        case .solved, .impossible: return nil
        }
    }

    /// The search vector of a full setting: per free layer ascending, its rotation then its offset.
    static func freeValues(_ level: Level, _ setting: MoireSetting) -> [Int] {
        var result: [Int] = []
        for layer in level.freeLayers {
            result.append(setting.rotations[layer])
            result.append(setting.offsets[layer])
        }
        return result
    }

    /// The stored dials with every free layer whose rotation and offset are both in `values` set to them.
    static func filledSetting(_ level: Level, _ values: [Int]) -> MoireSetting {
        var rotations: [Int] = level.rotations
        var offsets: [Int] = level.offsets
        let free: [Int] = level.freeLayers
        for position in 0..<free.count where 2 * position + 1 < values.count {
            rotations[free[position]] = values[2 * position]
            offsets[free[position]] = values[2 * position + 1]
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// A rejected judge of counterexample 1, written from the public sky (see ``WrongJudge``).
    static func wrongJudge(_ level: Level, _ judge: WrongJudge, prefix: [Int]) -> Int? {
        let variables: Int = Sky.domainSizes(level).count
        let free: [Int] = level.freeLayers
        switch judge {
        case .startRead:
            var values: [Int] = prefix
            let start: [Int] = freeValues(level, level.startSetting)
            for index in prefix.count..<start.count { values.append(start[index]) }
            return constraint(Sky.physicalJudge(level, filledSetting(level, values)))
        case .forbiddenOnPrefix:
            let found: Int? = Sky.firstViolation(level, prefix: prefix)
            if found != nil || prefix.count == variables { return found }
            let setting: MoireSetting = filledSetting(level, prefix)
            var decided: [Int] = level.locked
            for position in 0..<free.count where 2 * position + 1 < prefix.count { decided.append(free[position]) }
            for point in level.forbidden {
                var every: Bool = true
                for layer in decided where !Sky.lights(level, setting, layer: layer, point: point) { every = false }
                if every { return 1 }
            }
            return nil
        case .halfDecided:
            if prefix.count == variables { return Sky.firstViolation(level, prefix: prefix) }
            var rotations: [Int] = level.rotations
            var offsets: [Int] = level.offsets
            var decided: [Int] = level.locked
            for position in 0..<free.count {
                if 2 * position < prefix.count {
                    rotations[free[position]] = prefix[2 * position]
                    decided.append(free[position])
                }
                if 2 * position + 1 < prefix.count { offsets[free[position]] = prefix[2 * position + 1] }
            }
            let setting: MoireSetting = MoireSetting(rotations: rotations, offsets: offsets)
            for layer in decided {
                for target in level.targets where !Sky.lights(level, setting, layer: layer, point: target) {
                    return 0
                }
            }
            return nil
        }
    }

    /// The result of a unit-cost search of `level` with a rejected judge: "solved:<work>:<solutions>:<edits>" or
    /// "unsolvable:<work>:<solutions>" ("unfinished" or "refused" otherwise).
    static func wrongSearch(_ level: Level, _ judge: WrongJudge) -> String {
        let start: [Int] = freeValues(level, level.startSetting)
        let found: CheapestDialOutcome?
        do {
            found = try CheapestDialSearch.run(
                sizes: Sky.domainSizes(level), start: start, budget: Solver.defaultBudget,
                keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in Self.wrongJudge(level, judge, prefix: prefix) })
        } catch {
            return "refused"
        }
        guard let outcome = found, outcome.search.finished else { return "unfinished" }
        let counts: String = "\(outcome.search.work):\(outcome.search.solutionCount)"
        if outcome.best == nil { return "unsolvable:" + counts }
        return "solved:" + counts + ":\(outcome.bestChanged)"
    }

    /// The six non-board starts of fx-small (2 layers, 4 rotations, rotation 8, offset 3 on period 3, offset −1,
    /// locked l0 changed).
    static func nonBoardStarts() -> [MoireSetting] {
        var result: [MoireSetting] = []
        result.append(MoireSetting(rotations: [2, 7], offsets: [1, 0]))
        result.append(MoireSetting(rotations: [2, 7, 5, 0], offsets: [1, 0, 3]))
        result.append(MoireSetting(rotations: [2, 8, 5], offsets: [1, 0, 3]))
        result.append(MoireSetting(rotations: [2, 7, 5], offsets: [1, 3, 3]))
        result.append(MoireSetting(rotations: [2, 7, 5], offsets: [1, -1, 3]))
        result.append(MoireSetting(rotations: [3, 7, 5], offsets: [1, 0, 3]))
        return result
    }

    // MARK: Fixtures (T-R03G2202-004)

    @Test func dataOnlyFixturesMatchTheModel() {
        do {
            let b3: Level = try Moire.fxB3()
            let flag: Level = try Moire.cxFlag()
            let ring: Level = try Moire.cxRing()
            let worst: Level = try Moire.worst()
            print("MoireObservatorySolverTests fingerprint fx-b3 \(b3.fingerprint)")
            print("MoireObservatorySolverTests fingerprint cx-flag \(flag.fingerprint)")
            print("MoireObservatorySolverTests fingerprint cx-ring \(ring.fingerprint)")
            print("MoireObservatorySolverTests fingerprint worst \(worst.fingerprint)")
            #expect(b3.fingerprint == "1652acc2d12fa385a2e853f548f66c62292177d5979a2305c4bb8888fb8d671a")
            #expect(flag.fingerprint == "ffed223fd1ba7784d01da36211c6aca2b4877708ed4b5ad9e21dc0fdd791c00c")
            #expect(flag.certifiedImpossible)
            #expect(ring.fingerprint == "d9cbf271e3441d8a2bc0d030e11d85c9a501a87138cd6fa879a90cf85f7c7f7b")
            #expect(worst.fingerprint == "01dd7b1ca367548d39188c29f151951e47538701167e1068ccc9e0eb4def5581")
            #expect(Sky.physicalJudge(worst, worst.startSetting).canonicalText == "strays:3")
        } catch {
            Issue.record("data-only fixture refused: \(error)")
        }
        let seeded: [String] = [
            "ab795125e121a3a40344eaa7c9a6351aa1841e88db0f133ca33c6abc40e96424",
            "38011b81e77c4f862e044e441fd2dd8fadc4ed5867888be6c366b1fa63b8ec34",
            "e85c16fd9fb5dabd9361c52dd1e721cf1dabc1ddf4f69ea3b24323c96cccd956",
            "a2dc9c8011585e0c670c1469e67bb71962ff1be7d843ca5fdeea00a3475eb132",
            "2df2b70f9dd05aa998533a8183ac331e53400ebeccb08b42193584e04d0a50f9",
            "ce9b9796109ff04902a95a575758fdc1ab4830de3d6d237182c5366b8ff95132",
            "4eb27194c648c8566ca4b8fd1fd5214c25e2e87b51b49d265ddb92753ce717fc",
            "ed2d66a1c822332ed5313f2099f9d55b1b75f28d7a730ad5d49fa59d7174b8fb",
            "1a29d77fb2ae7cd14e9ddad2466622d64a93311d7618bd05584fd9e0f225fe11",
            "f2f83a071b87618705aedfa76e4cbc77c40dce361b4dc678b848fde15fed7878",
            "b4a96deffec4723553525650576ed776074158db9cdf6fa816f2bd61093c4b2b",
            "0ccc2e4afd888997dce6a9908ba9d76d4521a03cc2a2dd27135ea8556df92b4e",
        ]
        for number in 1...12 {
            do {
                let level: Level = try Moire.sf(number)
                print("MoireObservatorySolverTests fingerprint \(level.id) \(level.fingerprint)")
                #expect(level.id == Moire.sfID(number))
                #expect(level.fingerprint == seeded[number - 1], "fingerprint \(level.id)")
                #expect(level.certifiedImpossible == (number == 1 || number == 7 || number == 9), "flag \(level.id)")
            } catch {
                Issue.record("seeded level \(number) refused: \(error)")
            }
        }
        #expect(Moire.sfID(1) == "r03-g22-sf-01")
        #expect(Moire.sfID(12) == "r03-g22-sf-12")
        do {
            let levels: [Level] = try Moire.smallLevels()
            #expect(levels.count == 24)
            #expect(Moire.nodeBound(try Fixture.fxSmall()) == 353)
            #expect(Moire.wholeTree(try Fixture.fxSmall()) == 993)
        } catch {
            Issue.record("small levels: \(error)")
        }
    }

    // MARK: Part 1 — model table, oracles, witnesses, counterexamples (T-R03G2202-005)

    @Test func modelTableHoldsOnEveryLevel() {
        let rows: [MoireModelRow] = Moire.rows()
        #expect(rows.count == 24)
        do {
            let levels: [Level] = try Moire.smallLevels()
            #expect(levels.count == 24)
            for index in 0..<min(levels.count, rows.count) {
                let level: Level = levels[index]
                let row: MoireModelRow = rows[index]
                #expect(level.id == row.id)
                let result: MoireSolverResult = try Solver.solve(level)
                #expect(Self.kind(result) == row.kind, "kind \(row.id)")
                #expect(Self.work(result) == row.work, "work \(row.id)")
                #expect(Moire.nodeBound(level) == row.bound, "bound \(row.id)")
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
                    #expect(Sky.physicalJudge(level, found.target).canonicalText == row.judgement,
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
                let level: Level = try Moire.sf(number)
                let result: MoireSolverResult = try Solver.solve(level)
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
        #expect(unsolvable == [Moire.sfID(1), Moire.sfID(7), Moire.sfID(9)])
        #expect(unique == [Moire.sfID(10), Moire.sfID(11), Moire.sfID(12)])
        #expect(several == [Moire.sfID(2), Moire.sfID(3), Moire.sfID(4), Moire.sfID(5), Moire.sfID(6),
                            Moire.sfID(8)])
    }

    @Test func solutionCountEqualsThePlainCount() {
        do {
            var total: Int = 0
            for level in try Moire.smallLevels() {
                let result: MoireSolverResult = try Solver.solve(level)
                let plain: Int = Moire.plainCount(level)
                total += plain
                if let found = Self.witness(result) {
                    #expect(found.solutionCount == plain, "count \(level.id)")
                } else {
                    #expect(plain == 0, "count \(level.id)")
                }
            }
            print("MoireObservatorySolverTests plain revealing settings on the 24: \(total)")
        } catch {
            Issue.record("plain count: \(error)")
        }
    }

    @Test func editCountEqualsThePlainReach() {
        do {
            for level in try Moire.smallLevels() {
                let result: MoireSolverResult = try Solver.solve(level)
                let reach: [MoireSetting: Int] = IndependentSky.reachable(level)
                var nearest: Int? = nil
                for setting in IndependentSky.allSettings(level)
                where IndependentSky.judgement(level, setting).hasPrefix("solved:") {
                    let edits: Int = reach[setting] ?? Int.max
                    nearest = min(nearest ?? Int.max, edits)
                }
                #expect(Self.witness(result)?.moveCount == nearest, "fewest edits \(level.id)")
            }
        } catch {
            Issue.record("plain reach: \(error)")
        }
    }

    @Test func witnessesApplyEditByEditToTheirTarget() {
        var flagged: [String] = []
        do {
            for level in try Moire.smallLevels() {
                let result: MoireSolverResult = try Solver.solve(level)
                guard let found = Self.witness(result) else { continue }
                let puzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: level)
                let free: [Int] = level.freeLayers
                var state: MoireSetting = level.startSetting
                var lastVariable: Int = -1
                for move in found.moves {
                    let position: Int = free.firstIndex(of: move.layer) ?? -1
                    let variable: Int = 2 * position + (move.dial == .rotation ? 0 : 1)
                    #expect(position >= 0 && variable > lastVariable, "variable order \(level.id)")
                    lastVariable = variable
                    guard let next = puzzle.apply(move, to: state) else {
                        Issue.record("edit \(Self.editText(move)) refused on \(level.id)")
                        break
                    }
                    state = next
                }
                #expect(state == found.target, "target \(level.id)")
                #expect(Self.isSolved(Sky.physicalJudge(level, found.target)), "solved \(level.id)")
                #expect(found.moveCount == found.changedEntries, "changed \(level.id)")
                #expect(found.moveCount == found.moves.count)
                #expect(found.isUnique == (found.solutionCount == 1), "unique \(level.id)")
                if found.contradictsFlag { flagged.append(level.id) }
            }
        } catch {
            Issue.record("witnesses: \(error)")
        }
        #expect(flagged == ["r03-g22-cx-flag"])
    }

    @Test func fxSmallIsSolvedInFourEdits() {
        do {
            let level: Level = try Fixture.fxSmall()
            let result: MoireSolverResult = try Solver.solve(level)
            guard case let .solved(found) = result else {
                Issue.record("fx-small: \(result)")
                return
            }
            #expect(found.moves == [MoireDialEdit(layer: 1, dial: .rotation, value: 0),
                                    MoireDialEdit(layer: 1, dial: .offset, value: 1),
                                    MoireDialEdit(layer: 2, dial: .rotation, value: 2),
                                    MoireDialEdit(layer: 2, dial: .offset, value: 1)])
            #expect(found.target.line == "2/1,0/1,2/1")
            #expect(Sky.physicalJudge(level, found.target).canonicalText == "solved:2")
            #expect(found.solutionCount == 1)
            #expect(found.isUnique)
            #expect(found.work == 353)
            #expect(found.changedEntries == 4)
            #expect(found.certificate?.entries.count == 272)
            #expect(Self.deadEnds(found.certificate) == [264, 1, 6])
            #expect(Self.contrastText(found.contrast) == "l1 r1 missing:5.2")
            #expect(!found.contradictsFlag)
        } catch {
            Issue.record("fx-small: \(error)")
        }
    }

    @Test func lockedKeepsItsLockedLayers() {
        do {
            let level: Level = try Fixture.locked()
            guard case let .solved(found) = try Solver.solve(level) else {
                Issue.record("locked not solved")
                return
            }
            #expect(found.moves == [MoireDialEdit(layer: 2, dial: .rotation, value: 0)])
            #expect(found.target.line == "4/2,5/0,0/1")
            #expect(Sky.physicalJudge(level, found.target).canonicalText == "solved:0")
            for layer in level.locked {
                #expect(found.target.rotations[layer] == level.rotations[layer], "rotation l\(layer)")
                #expect(found.target.offsets[layer] == level.offsets[layer], "offset l\(layer)")
            }
        } catch {
            Issue.record("locked: \(error)")
        }
    }

    @Test func honestImpossibleLevelsAreUnsolvable() {
        do {
            let parity: MoireSolverResult = try Solver.solve(try Fixture.cxParity())
            let forbidden: MoireSolverResult = try Solver.solve(try Fixture.cxForbidden())
            let strays: MoireSolverResult = try Solver.solve(try Fixture.cxStrays())
            guard case let .unsolvable(parityWork, parityCertificate) = parity,
                  case let .unsolvable(forbiddenWork, forbiddenCertificate) = forbidden,
                  case let .unsolvable(straysWork, straysCertificate) = strays else {
                Issue.record("cx-parity \(parity), cx-forbidden \(forbidden), cx-strays \(strays)")
                return
            }
            #expect(parityWork == 1)
            #expect(parityCertificate?.entries == [RefutationEntry.deadEnd(prefix: [], constraint: 0)])
            #expect(forbiddenWork == 25)
            #expect(forbiddenCertificate?.entries.count == 16)
            #expect(Self.deadEnds(forbiddenCertificate) == [8, 8, 0])
            #expect(straysWork == 25)
            #expect(straysCertificate?.entries.count == 16)
            #expect(Self.deadEnds(straysCertificate) == [8, 0, 8])
        } catch {
            Issue.record("honest impossible levels: \(error)")
        }
    }

    @Test func tiesKeepTheFirstVectorInOdometerOrder() {
        do {
            let pair: Level = try Fixture.pair()
            let found: Searched = try Solver.searched(pair, start: nil, budget: Solver.defaultBudget)
            guard let witness = Self.witness(found.result), let solutions = witness.certificate?.solutions else {
                Issue.record("no witness on pair")
                return
            }
            let begin: [Int] = Self.freeValues(pair, pair.startSetting)
            var lines: [String] = []
            var first: [Int]? = nil
            var fewest: Int = Int.max
            for setting in solutions {
                lines.append(Self.filledSetting(pair, setting).line)
                var changed: Int = 0
                for index in 0..<setting.count where setting[index] != begin[index] { changed += 1 }
                if changed < fewest {
                    fewest = changed
                    first = setting
                }
            }
            #expect(lines == ["3/2,1/0", "3/2,7/0"])
            #expect(fewest == 2)
            #expect(found.outcome?.best == first)
            #expect(witness.changedEntries == 2)
            #expect(witness.target.line == "3/2,1/0")
            let other: MoireSetting = IndependentSky.setting("3/2,7/0")
            #expect(Self.isSolved(Sky.physicalJudge(pair, other)), "3/2,7/0 also solves")
        } catch {
            Issue.record("ties: \(error)")
        }
    }

    @Test func counterexampleOneHalfDecidedJudgeCutsTheSolution() {
        // id; half-decided; start-read; forbidden-on-prefix (model cx.py).
        let expected: [String] = [
            "r03-g22-fx-small;unsolvable:42:0;unsolvable:1:0;unsolvable:1:0",
            "r03-g22-cx-parity;unsolvable:1:0;unsolvable:1:0;unsolvable:1:0",
            "r03-g22-cx-forbidden;unsolvable:19:0;unsolvable:1:0;unsolvable:1:0",
            "r03-g22-cx-strays;unsolvable:21:0;unsolvable:1:0;unsolvable:25:0",
            "r03-g22-pair;unsolvable:9:0;unsolvable:1:0;solved:41:2:2",
            "r03-g22-trio;unsolvable:9:0;unsolvable:1:0;solved:177:3:4",
            "r03-g22-quad;unsolvable:20:0;unsolvable:1:0;unsolvable:1:0",
            "r03-g22-locked;solved:14:1:1;unsolvable:1:0;solved:49:1:1",
            "r03-g22-tight;unsolvable:17:0;unsolvable:1:0;unsolvable:1:0",
        ]
        var halfWrong: [String] = []
        var startRoots: Int = 0
        var forbiddenRoots: [String] = []
        do {
            var small: [Level] = []
            for level in try Fixture.all() where level.id != "r03-g22-wide" { small.append(level) }
            #expect(small.count == 9)
            for index in 0..<min(small.count, expected.count) {
                let level: Level = small[index]
                let half: String = Self.wrongSearch(level, .halfDecided)
                let start: String = Self.wrongSearch(level, .startRead)
                let forbid: String = Self.wrongSearch(level, .forbiddenOnPrefix)
                #expect(level.id + ";" + half + ";" + start + ";" + forbid == expected[index], "\(level.id)")
                let right: MoireSolverResult = try Solver.solve(level)
                let solvable: Bool = Self.kind(right) == "solved"
                if solvable && !half.hasPrefix("solved:") { halfWrong.append(level.id) }
                if start == "unsolvable:1:0" { startRoots += 1 }
                if solvable && forbid.hasPrefix("unsolvable:1:") { forbiddenRoots.append(level.id) }
            }
            let fxSmall: Level = try Fixture.fxSmall()
            #expect(Sky.firstViolation(fxSmall, prefix: [0]) == nil, "the committed form leaves l1 r0 open")
            #expect(Self.wrongJudge(fxSmall, .halfDecided, prefix: [0]) == 0, "the half-decided judge cuts it")
            #expect(Sky.firstViolation(fxSmall, prefix: [0, 1]) == nil)
            guard case let .solved(found) = try Solver.solve(fxSmall) else {
                Issue.record("fx-small not solved")
                return
            }
            #expect(found.moveCount == 4)
            #expect(found.solutionCount == 1)
            #expect(found.work == 353)
            #expect(found.certificate?.entries.count == 272)
            #expect(Self.contrastText(found.contrast) == "l1 r1 missing:5.2")
        } catch {
            Issue.record("counterexample 1: \(error)")
        }
        print("MoireObservatorySolverTests half-decided judge wrong on \(halfWrong.count): "
              + halfWrong.joined(separator: ", ") + "; start-read judge at the root on \(startRoots); "
              + "forbidden-on-prefix judge at the root on " + forbiddenRoots.joined(separator: ", "))
        #expect(halfWrong == ["r03-g22-fx-small", "r03-g22-pair", "r03-g22-trio", "r03-g22-quad", "r03-g22-tight"])
        #expect(startRoots == 9)
        #expect(forbiddenRoots == ["r03-g22-fx-small", "r03-g22-quad", "r03-g22-tight"])
    }

    @Test func counterexampleTwoFlagIsContradicted() {
        do {
            let level: Level = try Moire.cxFlag()
            guard case let .solved(found) = try Solver.solve(level) else {
                Issue.record("cx-flag not solved")
                return
            }
            #expect(found.moves == [MoireDialEdit(layer: 2, dial: .rotation, value: 0)])
            #expect(found.target.line == "4/2,5/0,0/1")
            #expect(Sky.physicalJudge(level, found.target).canonicalText == "solved:0")
            #expect(Sky.judge(level, found.target) == .impossible)
            #expect(found.solutionCount == 1)
            #expect(found.work == 49)
            #expect(found.certificate?.entries.count == 40)
            #expect(found.contradictsFlag)
            let sizes: [Int] = Sky.domainSizes(level)
            let flagged: ProductSearchOutcome = try ProductSearch.run(
                domainSizes: sizes, budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in
                    if prefix.count < sizes.count { return Sky.firstViolation(level, prefix: prefix) }
                    let judged: MoireJudgement = Sky.judge(level, Self.filledSetting(level, prefix))
                    return Self.isSolved(judged) ? nil : 0
                },
                onSolution: { (_: [Int]) -> Void in })
            #expect(flagged.finished && flagged.solutionCount == 0, "a judge-based search reports unsolvable")
        } catch {
            Issue.record("counterexample 2: \(error)")
        }
    }

    @Test func counterexampleThreeAnEditIsOneDialChange() {
        do {
            let level: Level = try Moire.cxRing()
            guard case let .solved(found) = try Solver.solve(level) else {
                Issue.record("cx-ring not solved")
                return
            }
            #expect(found.moves == [MoireDialEdit(layer: 0, dial: .rotation, value: 4)])
            #expect(found.target.line == "4/0,4/0")
            #expect(Sky.physicalJudge(level, found.target).canonicalText == "solved:3")
            #expect(found.solutionCount == 5)
            #expect(found.work == 33)
            #expect(found.certificate?.entries.count == 24)
            #expect(Self.contrastText(found.contrast) == "l0 r0 missing:1.0")
            let sizes: [Int] = Sky.domainSizes(level)
            let wraps: [Bool] = Array(repeating: true, count: sizes.count)
            let ring: CheapestDialOutcome? = try CheapestDialSearch.run(
                sizes: sizes, start: Self.freeValues(level, level.startSetting), wraps: wraps,
                budget: Solver.defaultBudget, keepLimit: Solver.certificateLimit,
                violated: { (prefix: [Int]) -> Int? in Sky.firstViolation(level, prefix: prefix) })
            #expect(ring.flatMap { $0.best }.map { Self.filledSetting(level, $0).line } == "0/2,4/0",
                    "the ring rows keep 0/2,4/0")
            #expect(ring?.bestChanged == 2)
            #expect(ring?.bestCost == 2)
            // The ring witness is one edit longer than the budget of 1: the play accepts its first edit and refuses
            // the second `budgetExhausted` (spec §Counterexamples 3).
            let ringMoves: [MoireDialEdit] = [MoireDialEdit(layer: 0, dial: .rotation, value: 0),
                                              MoireDialEdit(layer: 0, dial: .offset, value: 2)]
            let ringWitness: MoireWitness = MoireWitness(
                target: MoireSetting(rotations: [0, 4], offsets: [2, 0]), moves: ringMoves, changedEntries: 2,
                solutionCount: 1, work: 0, contrast: nil, certificate: nil, contradictsFlag: false)
            #expect(level.budget == 1)
            var play: MoireObservatoryPlay = MoireObservatoryPlay(level: level)
            var refused: [ActionRejected.Reason?] = []
            let ringActions: [MoireObservatoryAction] = MoireObservatoryReplay.actions(for: ringWitness, in: level)
            #expect(ringActions.count == 3, "two edits and a commit")
            for index in 0..<2 where index < ringActions.count {
                switch play.apply(ringActions[index]) {
                case .success:
                    refused.append(nil)
                case .failure(let rejection):
                    refused.append(rejection.reason)
                }
            }
            let expectedRefusals: [ActionRejected.Reason?] = [nil, .budgetExhausted]
            #expect(refused == expectedRefusals, "first edit accepted, second refused")
            #expect(play.edits == 1)
        } catch {
            Issue.record("counterexample 3: \(error)")
        }
    }

    // MARK: Part 2 — budgets, worst level, refusals, board, node bound, reasons that cannot fire (T-R03G2202-007)

    @Test func budgetBoundaries() {
        do {
            let small: Level = try Fixture.fxSmall()
            #expect(try Solver.solve(small, budget: 1) == .undecided(work: 1))
            #expect(try Solver.solve(small, budget: 352) == .undecided(work: 352))
            let smallDone: MoireSolverResult = try Solver.solve(small, budget: 353)
            #expect(Self.kind(smallDone) == "solved" && Self.work(smallDone) == 353)
            let trio: Level = try Fixture.trio()
            #expect(try Solver.solve(trio, budget: 176) == .undecided(work: 176))
            let trioDone: MoireSolverResult = try Solver.solve(trio, budget: 177)
            #expect(Self.kind(trioDone) == "solved" && Self.work(trioDone) == 177)
            let forbidden: Level = try Fixture.cxForbidden()
            #expect(try Solver.solve(forbidden, budget: 24) == .undecided(work: 24))
            let forbiddenDone: MoireSolverResult = try Solver.solve(forbidden, budget: 25)
            #expect(Self.kind(forbiddenDone) == "unsolvable" && Self.work(forbiddenDone) == 25)
            let wide: Level = try Fixture.wide()
            #expect(try Solver.solve(wide, budget: 1_344) == .undecided(work: 1_344))
            let wideDone: MoireSolverResult = try Solver.solve(wide, budget: 1_345)
            #expect(Self.kind(wideDone) == "solved" && Self.work(wideDone) == 1_345)
            #expect(Self.witness(wideDone)?.moveCount == 5)
            #expect(Self.witness(wideDone)?.solutionCount == 36)
            #expect(Self.certificate(wideDone)?.entries.count == 1_066)
        } catch {
            Issue.record("budget boundaries: \(error)")
        }
    }

    @Test func worstLevelAttainsTheNodeBound() {
        let clock: ContinuousClock = ContinuousClock()
        let began: ContinuousClock.Instant = clock.now
        do {
            let level: Level = try Moire.worst()
            #expect(Moire.nodeBound(level) == 32_761)
            #expect(Moire.wholeTree(level) == 6_324_921)
            #expect(try Solver.solve(level, budget: 32_760) == .undecided(work: 32_760))
            let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
            #expect(Self.kind(found.result) == "unsolvable")
            #expect(Self.work(found.result) == 32_761)
            #expect(Self.work(found.result) == Moire.nodeBound(level))
            #expect(found.outcome != nil)
            #expect(found.outcome?.search.solutionCount == 0)
            let certificate: ProductRefutation? = Self.certificate(found.result)
            #expect(certificate?.entries.count == 27_496)
            #expect(Self.deadEnds(certificate) == [23_400, 0, 4_096])
        } catch {
            Issue.record("worst level: \(error)")
        }
        let elapsed: (seconds: Int64, attoseconds: Int64) = (clock.now - began).components
        let milliseconds: Int64 = elapsed.seconds * 1_000 + elapsed.attoseconds / 1_000_000_000_000_000
        print("MoireObservatorySolverTests worst-level test ms \(milliseconds)")
    }

    @Test func defaultsCoverTheNodeBound() {
        #expect(Solver.defaultBudget == 40_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(MoireObservatoryLevel.maxBudget == 40)
        #expect(Solver.certificateLimit == 65_536)
        let rotations: Int = MoireObservatoryLevel.rotationCount
        var bound: Int = 1
        var above: Int = 1
        for _ in 0..<MoireObservatoryLevel.maxLayers {
            bound += above * rotations * (1 + MoireObservatoryLevel.maxPeriod)
            above *= rotations
        }
        print("MoireObservatorySolverTests node bound at the level limits: \(bound)")
        #expect(bound == 32_761)
        #expect(bound <= Solver.defaultBudget)
        #expect(Solver.defaultBudget <= Solver.certificateLimit)
        do {
            let small: Level = try Fixture.fxSmall()
            let byDefault: MoireSolverResult = try Solver.solve(small)
            let atDefault: MoireSolverResult = try Solver.solve(small, budget: 40_000)
            #expect(byDefault == atDefault)
            #expect(Self.work(byDefault) == 353)
        } catch {
            Issue.record("defaults: \(error)")
        }
    }

    @Test func refusalsCarryTheSolverReason() {
        var refused: Int = 0
        do {
            let small: Level = try Fixture.fxSmall()
            let budgets: [Int] = [0, 100_000_001]
            for budget in budgets {
                do {
                    _ = try Solver.solve(small, budget: budget)
                    Issue.record("budget \(budget) accepted")
                } catch {
                    #expect(error == .budget(budget))
                    #expect(error.reasonCode == "r3-g22.solver")
                    refused += 1
                }
            }
            do {
                _ = try Solver.solve(small, start: MoireSetting(rotations: [9], offsets: [9]), budget: 0)
                Issue.record("budget 0 with a non-board start accepted")
            } catch {
                #expect(error == .budget(0))
                #expect(error.reasonCode == "r3-g22.solver")
                refused += 1
            }
            for start in Self.nonBoardStarts() {
                do {
                    _ = try Solver.solve(small, start: start)
                    Issue.record("start \(start) accepted on fx-small")
                } catch {
                    #expect(error == .start("board"))
                    #expect(error.reasonCode == "r3-g22.solver")
                    refused += 1
                }
            }
        } catch {
            Issue.record("refusals: \(error)")
        }
        #expect(refused == 9)
    }

    @Test func boardRuleAcceptsBoardsAndRefusesTheRest() {
        do {
            var levels: [Level] = try Moire.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                let puzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: level)
                #expect(puzzle.isBoard(level.startSetting), "start \(level.id)")
                if let found = Self.witness(try Solver.solve(level)) {
                    #expect(puzzle.isBoard(found.target), "target \(level.id)")
                }
            }
            let small: Level = try Fixture.fxSmall()
            let smallPuzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: small)
            var boards: Int = 0
            var settings: Int = 0
            for setting in IndependentSky.allSettings(small) {
                settings += 1
                if smallPuzzle.isBoard(setting) { boards += 1 }
            }
            #expect(settings == 768)
            #expect(boards == 768)
            let locked: Level = try Fixture.locked()
            #expect(MoireObservatoryPuzzle(level: locked).isBoard(IndependentSky.setting("4/2,5/0,3/4")))
            var refused: Int = 0
            for start in Self.nonBoardStarts() where !smallPuzzle.isBoard(start) { refused += 1 }
            #expect(refused == 6)
        } catch {
            Issue.record("board rule: \(error)")
        }
    }

    @Test func workNeverExceedsTheNodeBound() {
        var atBound: [String] = []
        var atTree: [String] = []
        do {
            var levels: [Level] = try Moire.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                #expect(found.sizes == Sky.domainSizes(level), "sizes \(level.id)")
                #expect(found.sizes.count >= 2 && found.sizes.count <= 8, "variables \(level.id)")
                let work: Int = Self.work(found.result)
                let bound: Int = Moire.nodeBound(level)
                let tree: Int = Moire.wholeTree(level)
                #expect(work <= bound, "work \(level.id)")
                #expect(bound <= tree, "bound \(level.id)")
                if work == bound { atBound.append(level.id) }
                if work == tree { atTree.append(level.id) }
            }
            let wide: Level = try Fixture.wide()
            #expect(Moire.nodeBound(wide) == 27_417)
            #expect(Moire.wholeTree(wide) == 605_721)
        } catch {
            Issue.record("node bound: \(error)")
        }
        print("MoireObservatorySolverTests work equals the node bound on \(atBound.count): "
              + atBound.joined(separator: ", "))
        print("MoireObservatorySolverTests work equals the whole tree on \(atTree.count): "
              + atTree.joined(separator: ", "))
        let expectedBound: [String] = [
            "r03-g22-fx-small", "r03-g22-cx-forbidden", "r03-g22-cx-strays", "r03-g22-pair", "r03-g22-locked",
            "r03-g22-tight", "r03-g22-fx-b3", "r03-g22-cx-flag", "r03-g22-cx-ring", Moire.sfID(1), Moire.sfID(3),
            Moire.sfID(4), Moire.sfID(5), Moire.sfID(6), Moire.sfID(8), Moire.sfID(11),
        ]
        let expectedTree: [String] = [
            "r03-g22-cx-forbidden", "r03-g22-cx-strays", "r03-g22-pair", "r03-g22-locked", "r03-g22-tight",
            "r03-g22-cx-flag", "r03-g22-cx-ring", Moire.sfID(1), Moire.sfID(8), Moire.sfID(11),
        ]
        #expect(atBound.count == 16)
        #expect(atBound == expectedBound)
        #expect(atTree.count == 10)
        #expect(atTree == expectedTree)
    }

    @Test func everySettingIsReachableSoNoStrandedResult() {
        var total: Int = 0
        do {
            for level in try Moire.smallLevels() {
                let reach: [MoireSetting: Int] = IndependentSky.reachable(level)
                let settings: [MoireSetting] = IndependentSky.allSettings(level)
                #expect(reach.count == settings.count, "reach \(level.id)")
                for setting in settings where reach[setting] == nil {
                    Issue.record("unreachable \(setting.line) on \(level.id)")
                }
                total += reach.count
            }
        } catch {
            Issue.record("reach: \(error)")
        }
        print("MoireObservatorySolverTests reachable settings on the 24: \(total)")
        #expect(total == 11_896)
    }

    @Test func fullVectorJudgementAgreesWithThePhysicalSky() {
        var total: Int = 0
        do {
            for level in try Moire.smallLevels() {
                for setting in IndependentSky.allSettings(level) {
                    let violation: Int? = Sky.firstViolation(level, prefix: Self.freeValues(level, setting))
                    let judgement: MoireJudgement = Sky.physicalJudge(level, setting)
                    #expect(violation == Self.constraint(judgement), "\(level.id) \(setting.line)")
                    #expect((violation == nil) == Self.isSolved(judgement), "\(level.id) \(setting.line)")
                    total += 1
                }
            }
        } catch {
            Issue.record("full vectors: \(error)")
        }
        #expect(total == 11_896)
    }

    @Test func sharedSearchNeverRefusesBeyondTheBudget() {
        do {
            var levels: [Level] = try Moire.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                guard let outcome = found.outcome else {
                    Issue.record("nil outcome on \(level.id)")
                    continue
                }
                #expect(outcome.search.finished, "finished \(level.id)")
                #expect((outcome.best != nil) == (outcome.search.solutionCount > 0), "best \(level.id)")
                #expect(found.result != .undecided(work: 0), "\(level.id)")
            }
        } catch {
            Issue.record("shared search: \(error)")
        }
    }

    @Test func certificateEntriesStayInsideTheDomains() {
        do {
            var levels: [Level] = try Moire.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                let found: Searched = try Solver.searched(level, start: nil, budget: Solver.defaultBudget)
                guard let refutation = found.outcome?.search.refutation else {
                    Issue.record("no certificate on \(level.id)")
                    continue
                }
                #expect(refutation.domainSizes == found.sizes)
                for entry in refutation.entries {
                    let values: [Int]
                    switch entry {
                    case let .deadEnd(prefix, constraint):
                        values = prefix
                        if prefix.count < found.sizes.count {
                            #expect(constraint == 0, "proper-prefix constraint \(level.id)")
                        }
                    case let .solution(setting):
                        values = setting
                        #expect(setting.count == found.sizes.count)
                    }
                    #expect(values.count <= found.sizes.count, "length \(level.id)")
                    for index in 0..<min(values.count, found.sizes.count) {
                        #expect(values[index] >= 0 && values[index] < found.sizes[index], "value \(level.id)")
                    }
                }
            }
        } catch {
            Issue.record("certificate entries: \(error)")
        }
    }

    @Test func levelStartsAreNeverTrivial() {
        do {
            var levels: [Level] = try Moire.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                #expect(Self.kind(try Solver.solve(level)) != "trivial", "\(level.id)")
            }
        } catch {
            Issue.record("trivial starts: \(error)")
        }
    }

    // MARK: Part 3 — the solver side of the contrast (T-R03G2202-010)

    @Test func everyContrastEqualsItsRow() {
        let rows: [MoireModelRow] = Moire.rows()
        do {
            let levels: [Level] = try Moire.smallLevels()
            for index in 0..<min(levels.count, rows.count) {
                let level: Level = levels[index]
                let found: MoireWitness? = Self.witness(try Solver.solve(level))
                #expect(Self.contrastText(found?.contrast) == rows[index].contrast, "contrast \(level.id)")
                if let contrast = found?.contrast, let target = found?.target {
                    let moved: MoireSetting? = MoireObservatoryPuzzle(level: level).apply(contrast.move, to: target)
                    #expect(moved.map { Sky.physicalJudge(level, $0) } == contrast.reason, "reason \(level.id)")
                }
            }
            let small: MoireWitness? = Self.witness(try Solver.solve(try Fixture.fxSmall()))
            #expect(Self.contrastText(small?.contrast) == "l1 r1 missing:5.2")
            let tight: MoireWitness? = Self.witness(try Solver.solve(try Fixture.tight()))
            #expect(Self.contrastText(tight?.contrast) == "l1 r0 strays:1")
            let ring: MoireWitness? = Self.witness(try Solver.solve(try Moire.cxRing()))
            #expect(Self.contrastText(ring?.contrast) == "l0 r0 missing:1.0")
        } catch {
            Issue.record("contrasts: \(error)")
        }
    }

    @Test func contrastSkipsASolvingNeighbour() {
        do {
            let five: Level = try Moire.sf(5)
            let fiveFound: MoireWitness? = Self.witness(try Solver.solve(five))
            #expect(fiveFound?.target.line == "0/0,6/0,6/0")
            for rotation in 1...7 {
                let turned: MoireSetting = MoireSetting(rotations: [rotation, 6, 6], offsets: [0, 0, 0])
                #expect(Self.isSolved(Sky.physicalJudge(five, turned)), "sf-05 l0 r\(rotation) still solves")
            }
            #expect(Self.contrastText(fiveFound?.contrast) == "l0 o1 missing:0.0")
            let six: Level = try Moire.sf(6)
            let sixFound: MoireWitness? = Self.witness(try Solver.solve(six))
            #expect(sixFound?.target.line == "3/0,0/2")
            #expect(Sky.physicalJudge(six, IndependentSky.setting("0/0,0/2")).canonicalText == "solved:2")
            #expect(Self.contrastText(sixFound?.contrast) == "l0 r1 missing:4.2")
        } catch {
            Issue.record("contrast skips: \(error)")
        }
    }

    @Test func trivialStartsKeepTheTree() {
        // level; solving start; work of the level's own search; contrast (spec §Edge cases).
        let cases: [(level: String, start: String, work: Int, contrast: String)] = [
            (level: "r03-g22-fx-small", start: "2/1,0/1,2/1", work: 353, contrast: "l1 r1 missing:5.2"),
            (level: "r03-g22-tight", start: "1/0,2/3", work: 41, contrast: "l1 r0 strays:1"),
            (level: "r03-g22-pair", start: "3/2,1/0", work: 41, contrast: "l1 r0 missing:2.4"),
            (level: "r03-g22-locked", start: "4/2,5/0,0/1", work: 49, contrast: "l2 r1 missing:4.4"),
        ]
        var trivial: Int = 0
        do {
            var byID: [String: Level] = [:]
            for level in try Fixture.all() { byID[level.id] = level }
            for item in cases {
                guard let level = byID[item.level] else {
                    Issue.record("no level \(item.level)")
                    continue
                }
                let start: MoireSetting = IndependentSky.setting(item.start)
                let base: MoireSolverResult = try Solver.solve(level)
                let result: MoireSolverResult = try Solver.solve(level, start: start)
                guard case let .trivial(found) = result else {
                    Issue.record("\(item.level) from \(item.start): \(result)")
                    continue
                }
                trivial += 1
                #expect(found.moves.isEmpty, "\(item.level)")
                #expect(found.moveCount == 0 && found.changedEntries == 0, "\(item.level)")
                #expect(found.target == start, "\(item.level)")
                #expect(found.work == item.work, "\(item.level)")
                #expect(found.work == Self.work(base), "\(item.level)")
                #expect(found.certificate == Self.certificate(base), "\(item.level)")
                #expect(Self.contrastText(found.contrast) == item.contrast, "\(item.level)")
            }
        } catch {
            Issue.record("trivial starts: \(error)")
        }
        #expect(trivial == 4)
    }

    @Test func witnessesNeverEditALockedLayerAndCountTheirChanges() {
        var lockedSolved: [String] = []
        do {
            var levels: [Level] = try Moire.smallLevels()
            levels.append(try Fixture.wide())
            for level in levels {
                guard let found = Self.witness(try Solver.solve(level)) else { continue }
                for move in found.moves {
                    #expect(!level.locked.contains(move.layer), "locked edit \(level.id)")
                }
                var changed: Int = 0
                for layer in 0..<level.layerCount {
                    if found.target.rotations[layer] != level.rotations[layer] { changed += 1 }
                    if found.target.offsets[layer] != level.offsets[layer] { changed += 1 }
                }
                #expect(found.moves.count == found.changedEntries, "moves \(level.id)")
                #expect(found.changedEntries == changed, "changed \(level.id)")
                if !level.locked.isEmpty { lockedSolved.append(level.id) }
            }
        } catch {
            Issue.record("locked layers: \(error)")
        }
        print("MoireObservatorySolverTests solved levels with locked layers: " + lockedSolved.joined(separator: ", "))
        // The solved levels whose data lock a layer (fixture and seeded literals).
        #expect(lockedSolved == ["r03-g22-fx-small", "r03-g22-pair", "r03-g22-trio", "r03-g22-quad", "r03-g22-locked",
                                 "r03-g22-tight", "r03-g22-fx-b3", "r03-g22-cx-flag", "r03-g22-cx-ring", Moire.sfID(3),
                                 Moire.sfID(5), Moire.sfID(8), Moire.sfID(11)])
    }
}
