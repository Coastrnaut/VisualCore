// SnowflakeFoundryTestFixtures — feature R03-G24-01 T-R03G2401-002 (agent A). The fixed levels shared by every test
// file of `SnowflakeFoundryCoreTests` (level, mould, play, puzzle and counterexample tests), the pin check, a small
// deterministic linear congruential sequence (seed 1), the enumeration of every rule over the free dials and an
// independent plain evaluation of the rules: a literal ring table, the six facet inequalities written out (q ≤ d0,
// q + r ≤ d1, r ≤ d2, −q ≤ d3, −q − r ≤ d4, −r ≤ d5), a `Set` of cells, its own synchronous growth and its own
// row-major judgement — written without `HalfSpace`, `RingTurns` or `SnowflakeFoundryMould`, so the tests compare two
// separate evaluations.
//
// Public names (binding for agents B, C and D, brief of R03-G24-01):
// - Levels (each `static func <name>() throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel`):
//   `SnowflakeFoundryFixtures.fxSmall()`, `cxSymmetry()`, `cxReach()`, `cxTwins()`, `solo()`, `locked()`, `plain()`,
//   `thaw()`, `wide()`, `tight()`; `all()` (all ten, in the order of data-model.md §Fixed levels);
//   `variant(_:target:start:ticks:)` (a re-validated copy, id + "-v", `certifiedImpossible: false`; throws like the
//   initializer); `allRules(_:)` (every rule over the free dials, 3^free, lexicographic by line).
// - `SnowflakeFoundryPlain` (`cells`, `frames`, `judgeText`; also `ring`, `inMould`, `frames(mould:seeds:ticks:dials:)`
//   and `finalIce(mould:seeds:ticks:dials:)` on raw fields); `SnowflakeFoundryLCG` (`init(seed:)`,
//   `next(below:)`); `checkPin(_:_:_:sourceLocation:)`.
//
// The ten fixed levels (data-model.md §Fixed levels; seeds as q.r, dials as six digits; every one valid under
// data-model.md, no start solved — checked with the independent Python model, 2026-12-23). The targets of fx-small and
// the three cx levels are literal cell lists printed by the model; every other target is the final ice of its solving
// rule under ``SnowflakeFoundryPlain`` (the level tests compare each with the model's printed list).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

/// Compares `actual` with the pinned value; a pin "RECORD" prints the value and records an Issue instead.
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
    if pinned == "RECORD" {
        print("SnowflakeFoundryCoreTests pin \(label): \(actual)")
        Issue.record("pin \(label) not pinned yet: \(actual)", sourceLocation: sourceLocation)
    } else {
        #expect(actual == pinned, "pinned \(label)", sourceLocation: sourceLocation)
    }
}

enum SnowflakeFoundryFixtures {
    typealias Level = SnowflakeFoundryLevel
    typealias E = SnowflakeFoundryError
    typealias Cell = SnowflakeFoundryCell

    /// The fixture's mould 2,3,3,2,3,3 (29 cells), shared by fx-small, cx-reach, cx-twins and locked.
    static let fixtureMould: [Int] = [2, 3, 3, 2, 3, 3]

    /// The parallel q and r lists of `cells`, in the given order.
    static func columns(_ cells: [Cell]) -> (q: [Int], r: [Int]) {
        var qs: [Int] = []
        var rs: [Int] = []
        for cell in cells {
            qs.append(cell.q)
            rs.append(cell.r)
        }
        return (q: qs, r: rs)
    }

    /// The cells of a text "q.r q.r …" (for example "1.-3 -1.-2"); an unreadable number reads as 0.
    static func cells(_ text: String) -> [Cell] {
        var result: [Cell] = []
        for part in text.split(separator: " ") {
            let halves: [Substring] = part.split(separator: ".", omittingEmptySubsequences: false)
            let q: Int = halves.count > 0 ? Int(halves[0]) ?? 0 : 0
            let r: Int = halves.count > 1 ? Int(halves[1]) ?? 0 : 0
            result.append(Cell(q: q, r: r))
        }
        return result
    }

    /// A level whose target is the final ice of `solving` under the plain growth, sorted row-major.
    static func grown(_ name: String, mould: [Int], seeds: [Cell], ticks: Int, dials: [Int], locked: [Int] = [],
                      solving: [Int], budget: Int) throws(E) -> Level {
        let target: [Cell] = SnowflakeFoundryPlain.finalIce(mould: mould, seeds: seeds, ticks: ticks, dials: solving)
        let seedLists: (q: [Int], r: [Int]) = columns(seeds)
        let targetLists: (q: [Int], r: [Int]) = columns(target)
        return try Level(id: "r03-g24-" + name, mould: mould, seedQ: seedLists.q, seedR: seedLists.r, ticks: ticks,
                         dials: dials, locked: locked, targetQ: targetLists.q, targetR: targetLists.r, budget: budget)
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g24-fx-small (the certified fixture): mould 2,3,3,2,3,3 (29 cells), seeds 0.0 and 1.1, 4 ticks, start
    /// `100220`, budget 6, the 12-cell target of the model. The start reads missing:1.-2 with 12 moves; the only
    /// solving rule is `112021` (4 edits, 24 shortest sequences).
    static func fxSmall() throws(E) -> Level {
        let target: [Cell] = cells("1.-3 -1.-2 1.-2 -1.-1 0.0 2.0 -2.1 0.1 1.1 -1.2 0.2 0.3")
        let lists: (q: [Int], r: [Int]) = columns(target)
        return try Level(id: "r03-g24-fx-small", mould: fixtureMould, seedQ: [0, 1], seedR: [0, 1], ticks: 4,
                         dials: [1, 0, 0, 2, 2, 0], targetQ: lists.q, targetR: lists.r, budget: 6)
    }

    /// r03-g24-cx-symmetry (counterexample 1): mould 2,2,2,2,2,2 (19 cells), seed 0.0, 3 ticks, start `100000`,
    /// target 0.0 1.0, budget 4; `certifiedImpossible`. 612 rules missing:1.0, 117 excess (the start excess:0.-2).
    static func cxSymmetry() throws(E) -> Level {
        try Level(id: "r03-g24-cx-symmetry", mould: [2, 2, 2, 2, 2, 2], seedQ: [0], seedR: [0], ticks: 3,
                  dials: [1, 0, 0, 0, 0, 0], targetQ: [0, 1], targetR: [0, 0], budget: 4, certifiedImpossible: true)
    }

    /// r03-g24-cx-reach (counterexample 2): the fixture's mould and seeds, 2 ticks, start `100220`, target 0.-3 0.0
    /// 1.1, budget 4; `certifiedImpossible`. All 729 rules missing:0.-3.
    static func cxReach() throws(E) -> Level {
        try Level(id: "r03-g24-cx-reach", mould: fixtureMould, seedQ: [0, 1], seedR: [0, 1], ticks: 2,
                  dials: [1, 0, 0, 2, 2, 0], targetQ: [0, 0, 1], targetR: [-3, 0, 1], budget: 4,
                  certifiedImpossible: true)
    }

    /// r03-g24-cx-twins (counterexample 3): the fixture's mould and seeds, 4 ticks, start `100220`, target -1.0 0.0
    /// 1.1, budget 6; `certifiedImpossible`. 476 missing, 253 excess (the start missing:-1.0).
    static func cxTwins() throws(E) -> Level {
        try Level(id: "r03-g24-cx-twins", mould: fixtureMould, seedQ: [0, 1], seedR: [0, 1], ticks: 4,
                  dials: [1, 0, 0, 2, 2, 0], targetQ: [-1, 0, 1], targetR: [0, 0, 1], budget: 6,
                  certifiedImpossible: true)
    }

    // MARK: Further levels (targets grown from their solving rule)

    /// r03-g24-solo: mould 3,2,3,3,2,3 (29 cells), seed 1.0, 4 ticks, start `211122`, budget 5; target the final ice
    /// of `100122` (15 cells). One solving rule, 3 edits away; the start reads missing:1.-3.
    static func solo() throws(E) -> Level {
        try grown("solo", mould: [3, 2, 3, 3, 2, 3], seeds: [Cell(q: 1, r: 0)], ticks: 4, dials: [2, 1, 1, 1, 2, 2],
                  solving: [1, 0, 0, 1, 2, 2], budget: 5)
    }

    /// r03-g24-locked: the fixture's mould, seeds 0.0 and -1.2, 4 ticks, start `101202` with dials 0 and 1 locked
    /// (the only level that locks), budget 3; target the final ice of `100102` (19 cells). 81 rules, one solving
    /// (2 edits); the start reads missing:0.1 with 8 moves.
    static func locked() throws(E) -> Level {
        try grown("locked", mould: fixtureMould, seeds: [Cell(q: 0, r: 0), Cell(q: -1, r: 2)], ticks: 4,
                  dials: [1, 0, 1, 2, 0, 2], locked: [0, 1], solving: [1, 0, 0, 1, 0, 2], budget: 3)
    }

    /// r03-g24-plain: mould 3,3,3,3,3,3 (37 cells), seeds -1.0 and 1.0, 4 ticks, start `211121`, budget 6; target the
    /// final ice of `100121` (31 cells; `120121` solves too). The start reads missing:0.-3.
    static func plain() throws(E) -> Level {
        try grown("plain", mould: [3, 3, 3, 3, 3, 3], seeds: [Cell(q: -1, r: 0), Cell(q: 1, r: 0)], ticks: 4,
                  dials: [2, 1, 1, 1, 2, 1], solving: [1, 0, 0, 1, 2, 1], budget: 6)
    }

    /// r03-g24-thaw: mould 3,3,2,3,3,2 (29 cells), seeds 1.-1 and 0.0, 5 ticks, start `210122`, budget 5; target the
    /// final ice of `102122` (15 cells). The start reads missing:-2.-1.
    static func thaw() throws(E) -> Level {
        try grown("thaw", mould: [3, 3, 2, 3, 3, 2], seeds: [Cell(q: 1, r: -1), Cell(q: 0, r: 0)], ticks: 5,
                  dials: [2, 1, 0, 1, 2, 2], solving: [1, 0, 2, 1, 2, 2], budget: 5)
    }

    /// r03-g24-wide: mould 6,6,6,6,6,6 (127 cells, the largest), seeds 2.-2, -3.1 and 1.3, 8 ticks, start `000000`,
    /// budget 40; target the final ice of `112021` (66 cells). The start reads missing:0.-6.
    static func wide() throws(E) -> Level {
        try grown("wide", mould: [6, 6, 6, 6, 6, 6], seeds: [Cell(q: 2, r: -2), Cell(q: -3, r: 1), Cell(q: 1, r: 3)],
                  ticks: 8, dials: [0, 0, 0, 0, 0, 0], solving: [1, 1, 2, 0, 2, 1], budget: 40)
    }

    /// r03-g24-tight: mould 2,2,2,2,2,2 (19 cells), seeds 0.0 and 1.0, 3 ticks, start `110222`, budget 1; target the
    /// final ice of `110220` (13 cells; `111220` solves too). The start reads missing:-1.0.
    static func tight() throws(E) -> Level {
        try grown("tight", mould: [2, 2, 2, 2, 2, 2], seeds: [Cell(q: 0, r: 0), Cell(q: 1, r: 0)], ticks: 3,
                  dials: [1, 1, 0, 2, 2, 2], solving: [1, 1, 0, 2, 2, 0], budget: 1)
    }

    /// The ten fixed levels, in the order of data-model.md §Fixed levels.
    static func all() throws(E) -> [Level] {
        try [fxSmall(), cxSymmetry(), cxReach(), cxTwins(), solo(), locked(), plain(), thaw(), wide(), tight()]
    }

    /// Rebuilds `level` with another target (any order; sorted row-major inside), start dials and optionally ticks;
    /// certifiedImpossible false; id = level.id + "-v". Mould, seeds, locked dials and budget as stored.
    /// - Throws: the first ``SnowflakeFoundryError`` of the copy (for example `startSolved` when `start` solves it).
    static func variant(_ level: Level, target: [Cell], start: [Int], ticks: Int? = nil) throws(E) -> Level {
        let sorted: [Cell] = target.sorted()
        let lists: (q: [Int], r: [Int]) = columns(sorted)
        return try Level(id: level.id + "-v", mould: level.mould, seedQ: level.seedQ, seedR: level.seedR,
                         ticks: ticks ?? level.ticks, dials: start, locked: level.locked, targetQ: lists.q,
                         targetR: lists.r, budget: level.budget, certifiedImpossible: false)
    }

    /// Every rule over the free dials (values 0 … 2, lower dial index most significant), locked dials as stored;
    /// 3^free rules in lexicographic order of their `line` (729 for the fixture, 81 for `r03-g24-locked`).
    static func allRules(_ level: Level) -> [SnowflakeFoundryRule] {
        var free: [Int] = []
        for dial in 0..<6 {
            var isLocked: Bool = false
            for entry in level.locked where entry == dial { isLocked = true }
            if !isLocked { free.append(dial) }
        }
        var rules: [[Int]] = [level.dials]
        for dial in free {
            var next: [[Int]] = []
            for dials in rules {
                for value in 0..<3 {
                    var changed: [Int] = dials
                    changed[dial] = value
                    next.append(changed)
                }
            }
            rules = next
        }
        var result: [SnowflakeFoundryRule] = []
        for dials in rules { result.append(SnowflakeFoundryRule(dials: dials)) }
        return result
    }
}

/// Linear congruential sequence: x = x &* 6364136223846793005 &+ 1442695040888963407; next = Int((x >> 33) % bound).
struct SnowflakeFoundryLCG {
    /// The current state.
    var state: UInt64

    /// A sequence starting at `seed` (the tests use seed 1).
    init(seed: UInt64 = 1) {
        self.state = seed
    }

    /// The next value in 0 ..< `bound` (a bound below 1 reads as 1), from the state shifted right by 33 bits.
    mutating func next(below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(max(bound, 1)))
    }
}

/// The independent plain evaluation (see the file header): a literal ring table, the six inequalities written out, a
/// `Set` of cells, its own synchronous growth and row-major judgement. Never uses `HalfSpace`, `RingTurns` or
/// `SnowflakeFoundryMould`. Values outside 0 … 2 (and missing dials) act as inert.
enum SnowflakeFoundryPlain {
    typealias Cell = SnowflakeFoundryCell

    /// The literal neighbour ring: (1, 0) (0, 1) (−1, 1) (−1, 0) (0, −1) (1, −1).
    static let ring: [(dq: Int, dr: Int)] = [(dq: 1, dr: 0), (dq: 0, dr: 1), (dq: -1, dr: 1), (dq: -1, dr: 0),
                                             (dq: 0, dr: -1), (dq: 1, dr: -1)]

    /// Whether (q, r) satisfies q ≤ d0, q + r ≤ d1, r ≤ d2, −q ≤ d3, −q − r ≤ d4 and −r ≤ d5 (false without six
    /// bounds).
    static func inMould(_ mould: [Int], q: Int, r: Int) -> Bool {
        if mould.count != 6 { return false }
        if q > mould[0] { return false }
        if q + r > mould[1] { return false }
        if r > mould[2] { return false }
        if -q > mould[3] { return false }
        if -q - r > mould[4] { return false }
        if -r > mould[5] { return false }
        return true
    }

    /// The mould cells of `mould`, row-major: r from −d5 to d2, q from −d3 to d0.
    static func cells(mould: [Int]) -> [Cell] {
        var result: [Cell] = []
        if mould.count != 6 { return result }
        var r: Int = -mould[5]
        while r <= mould[2] {
            var q: Int = -mould[3]
            while q <= mould[0] {
                if inMould(mould, q: q, r: r) { result.append(Cell(q: q, r: r)) }
                q += 1
            }
            r += 1
        }
        return result
    }

    /// The mould cells of `level`, row-major.
    static func cells(_ level: SnowflakeFoundryLevel) -> [Cell] {
        cells(mould: level.mould)
    }

    /// The value of dial `index` in `dials`; 0 when missing or outside 0 … 2.
    static func dialValue(_ dials: [Int], _ index: Int) -> Int {
        if index < 0 || index >= dials.count { return 0 }
        let value: Int = dials[index]
        if value < 0 || value > 2 { return 0 }
        return value
    }

    /// The ice after ticks 0 … `ticks` from `seeds` under `dials`, each frame row-major (raw fields).
    static func frames(mould: [Int], seeds: [Cell], ticks: Int, dials: [Int]) -> [[Cell]] {
        let all: [Cell] = cells(mould: mould)
        let seedSet: Set<Cell> = Set(seeds)
        var ice: Set<Cell> = seedSet
        var result: [[Cell]] = [ordered(all, ice)]
        var tick: Int = 0
        while tick < ticks {
            var next: Set<Cell> = []
            for cell in all {
                var count: Int = 0
                for step in ring where ice.contains(Cell(q: cell.q + step.dq, r: cell.r + step.dr)) { count += 1 }
                let value: Int = count == 0 ? 0 : dialValue(dials, count - 1)
                if ice.contains(cell) {
                    if seedSet.contains(cell) || value != 2 { next.insert(cell) }
                } else if value == 1 {
                    next.insert(cell)
                }
            }
            ice = next
            result.append(ordered(all, ice))
            tick += 1
        }
        return result
    }

    /// The ice after the last tick (raw fields), row-major.
    static func finalIce(mould: [Int], seeds: [Cell], ticks: Int, dials: [Int]) -> [Cell] {
        frames(mould: mould, seeds: seeds, ticks: ticks, dials: dials).last ?? []
    }

    /// The ice after ticks 0 … T of `level` under `dials`, each frame row-major.
    static func frames(_ level: SnowflakeFoundryLevel, _ dials: [Int]) -> [[Cell]] {
        frames(mould: level.mould, seeds: level.seeds, ticks: level.ticks, dials: dials)
    }

    /// The physical judgement text: the first target cell (row-major) not in the final ice ("missing:q.r"), else the
    /// first final-ice cell not in the target ("excess:q.r"), else "solved".
    static func judgeText(_ level: SnowflakeFoundryLevel, _ dials: [Int]) -> String {
        let all: [Cell] = cells(level)
        let ice: Set<Cell> = Set(frames(level, dials).last ?? [])
        let wanted: Set<Cell> = Set(level.target)
        for cell in all where wanted.contains(cell) && !ice.contains(cell) { return "missing:\(cell.q).\(cell.r)" }
        for cell in all where ice.contains(cell) && !wanted.contains(cell) { return "excess:\(cell.q).\(cell.r)" }
        return "solved"
    }

    /// The members of `set` in the order of `all` (row-major when `all` is).
    static func ordered(_ all: [Cell], _ set: Set<Cell>) -> [Cell] {
        var result: [Cell] = []
        for cell in all where set.contains(cell) { result.append(cell) }
        return result
    }
}
