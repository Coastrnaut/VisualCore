// SnowflakeFoundryMould — feature R03-G24-01 T-R03G2401-006 (spec decisions and clarifications; research S1 … S4;
// contract specs/r03-g24-01-domain-rules-normalized-action-cont/contracts/snowflake-foundry-core.md). The exact mould
// of a level (six shared `HalfSpace` planes with c = 0; a cell is in it when `HalfSpace.isStrictlyInside` holds), its
// synchronous count-only growth under a rule, the readout (every frame), the judgement (solved, missing, excess,
// impossible), its prefix-sound three-valued constraint form for `ProductSearch` and `RefutationChecker`, the dial
// moves, the dial ids, the readout hash, the judgement digest (`ReachableDigest`) and short text descriptions. CPU
// integer truth only; the renderer portrays it.
//
// Mould (data-model.md §Mould and growth): the ring, index 0 … 5, is (1, 0) (0, 1) (−1, 1) (−1, 0) (0, −1) (1, −1);
// the facets, in ring order of their outward normals (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1), are the planes
// n·(q, r) ≤ d + 1 (`HalfSpace(a:b:c: 0, d: d + 1)`), so on integer cells "strictly inside" is n·(q, r) ≤ d. The mould
// cells are the cells q in −d3 … d0, r in −d5 … d2 strictly inside all six, row-major (by r, then q). Bounds: 127
// cells (every bound 6), 8 ticks, 6 dials.
//
// Growth (decisions 1 … 4): frame 0 is the seeds; frame t + 1 from frame t, synchronously: for every mould cell, k =
// its ice neighbours in frame t (cells outside the mould count as empty); k = 0 keeps the cell; otherwise dial k − 1
// decides: 0 keeps, 1 freezes an empty cell, 2 thaws a non-seed ice cell. Seeds are always ice.
//
// Judgement (decision 7): mould cells row-major: the first target cell not ice in the last frame gives
// `missing(cell)`; else the first ice cell outside the target gives `excess(cell)`; else `solved`. `judge` reports
// `impossible` on a `certifiedImpossible` level, before the growth; `physicalJudge` always evaluates the growth.
//
// Malformed rules (contract): `frames`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap:
// a dial missing from a short rule or holding a value outside 0 … 2 acts as inert (0); extra dials are ignored.
// `moves` is empty and `applied` nil for a rule without exactly six dials.
//
// Constraint form (contract §Constraint form; research S4): `prefix` holds raw values 0 … 2 for the free dials in
// order; locked dials keep their stored values and free dials beyond the prefix are unknown. The growth runs
// three-valued (empty, ice, unknown): a seed is ice; a non-seed cell's next state is the set of states it can reach
// over every current state it may have (both when unknown), every count from its sure-ice neighbours to its sure-ice
// plus unknown neighbours, and every value of the dial at that count (all three when unknown); one state when the
// set has one member, else unknown. Constraint 0 (no target cell missing) is violated when some target cell is surely
// empty after T ticks; constraint 1 (no excess cell) when some cell outside the target is surely ice. A full prefix is
// exact (so `firstViolation` is 0 for `missing`, 1 for `excess` and nil exactly for `solved`); a known cell is known
// in every completion, so a shorter prefix is refuted only when every completion fails. A prefix too long or holding a
// value outside 0 … 2 violates nothing. `certifiedImpossible` is not a constraint.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "mould <d0>,…,<d5>" + LF + "seeds " + seed texts joined by
// ";" + LF + "ticks <T>" + LF + "rule <line>" + LF + per tick t = 0 … T "frame <t> " + ice texts (row-major) joined by
// ";" + LF + "target " + target texts joined by ";" + LF + "judgement " + the physical judgement's canonical text +
// LF. Digest: `ReachableDigest` from the start rule, successors the `moves` of each applied in order, one line
// "<line> <physicalJudge canonicalText>" + LF per rule; nil above 729 rules (research S7 says why physical).

import VisualCoreMath
import VisualCoreSimulation

/// What the mould shows under a rule: the mould cells, the ice after every tick, the target and the judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct SnowflakeFoundryReadout: Sendable, Equatable {
    /// The mould cells, row-major (19 … 127 for a checked level).
    public let cells: [SnowflakeFoundryCell]
    /// The ice after ticks 0 … T, each row-major; frame 0 is the seeds (T + 1 frames, at most 9).
    public let frames: [[SnowflakeFoundryCell]]
    /// The target cells, row-major.
    public let target: [SnowflakeFoundryCell]
    /// The physical judgement (``SnowflakeFoundryMould/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: SnowflakeFoundryJudgement

    /// The readout of `cells`, `frames`, `target` and `judgement`, unchecked. Cost: O(1).
    public init(cells: [SnowflakeFoundryCell], frames: [[SnowflakeFoundryCell]], target: [SnowflakeFoundryCell],
                judgement: SnowflakeFoundryJudgement) {
        self.cells = cells
        self.frames = frames
        self.target = target
        self.judgement = judgement
    }

    /// The ice after the last tick: the last frame ([] for no frame). Cost: O(1).
    public var finalIce: [SnowflakeFoundryCell] {
        frames.last ?? []
    }
}

/// The exact mould, growth and judgement of a Snowflake Foundry level under a rule (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum SnowflakeFoundryMould {
    /// The number of constraints of the constraint form: 0 no missing target cell, 1 no excess cell.
    static let constraints: Int = 2

    /// The neighbour ring, index 0 … 5: (1, 0) (0, 1) (−1, 1) (−1, 0) (0, −1) (1, −1), 60° steps. Tuples: compare
    /// pair by pair.
    public static let ring: [(dq: Int, dr: Int)] = [(dq: 1, dr: 0), (dq: 0, dr: 1), (dq: -1, dr: 1), (dq: -1, dr: 0),
                                                    (dq: 0, dr: -1), (dq: 1, dr: -1)]

    /// The outward facet normals in ring order, index i bounding with d_i: (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1)
    /// (0, −1), that is q ≤ d0, q + r ≤ d1, r ≤ d2, −q ≤ d3, −q − r ≤ d4, −r ≤ d5.
    public static let normals: [(a: Int, b: Int)] = [(a: 1, b: 0), (a: 1, b: 1), (a: 0, b: 1), (a: -1, b: 0),
                                                     (a: -1, b: -1), (a: 0, b: -1)]

    /// The meanings of the dial values 0 … 2.
    static let meanings: [String] = ["inert", "freeze", "thaw"]

    /// The six facet planes of the level in ring order: `HalfSpace(a: n.a, b: n.b, c: 0, d: d_i + 1)`, so a cell is
    /// strictly inside exactly when n·(q, r) ≤ d_i. The fixture gives (a, b, d) = (1, 0, 3), (1, 1, 4), (0, 1, 4),
    /// (−1, 0, 3), (−1, −1, 4), (0, −1, 4).
    ///
    /// Cost: O(6). Deterministic.
    public static func facets(_ level: SnowflakeFoundryLevel) -> [HalfSpace] {
        planes(bounds: level.mould)
    }

    /// The mould cells: every cell q in −d3 … d0, r in −d5 … d2 strictly inside every facet
    /// (`HalfSpace.isStrictlyInside`), row-major. 29 for the fixture, at most 127.
    ///
    /// Cost: O(13 · 13 · 6) slack tests at most. Deterministic.
    public static func cells(_ level: SnowflakeFoundryLevel) -> [SnowflakeFoundryCell] {
        SnowflakeFoundryLattice(bounds: level.mould).cells
    }

    /// Whether `cell` lies in the mould: `HalfSpace.isStrictlyInside` on ``facets(_:)``.
    ///
    /// Cost: O(6). Deterministic; never traps (false beyond the shared point limit).
    public static func contains(_ level: SnowflakeFoundryLevel, _ cell: SnowflakeFoundryCell) -> Bool {
        HalfSpace.isStrictlyInside(GridPoint(x: cell.q, y: cell.r, z: 0), planes: facets(level))
    }

    /// The six ring neighbours of `cell` in ring order (inside the mould or not).
    ///
    /// Range: |q|, |r| far below `Int.max`. Cost: O(6). Deterministic.
    public static func neighbours(_ cell: SnowflakeFoundryCell) -> [SnowflakeFoundryCell] {
        var result: [SnowflakeFoundryCell] = []
        for step in ring { result.append(SnowflakeFoundryCell(q: cell.q + step.dq, r: cell.r + step.dr)) }
        return result
    }

    /// The ice after ticks 0 … T under `rule`, each frame row-major; frame 0 is the seeds (see the file header).
    ///
    /// Cost: O(T · cells · 6), at most 8 · 127 · 6. Deterministic; never traps (malformed dials act inert).
    public static func frames(_ level: SnowflakeFoundryLevel,
                              _ rule: SnowflakeFoundryRule) -> [[SnowflakeFoundryCell]] {
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: level.mould)
        let states: [[Bool]] = growth(lattice, seeds: level.seeds, ticks: level.ticks, dials: rule.dials)
        var result: [[SnowflakeFoundryCell]] = []
        for state in states { result.append(lattice.iced(state)) }
        return result
    }

    /// The readout: the mould cells, every frame, the target and the physical judgement.
    ///
    /// Cost: as ``frames(_:_:)``. Deterministic; never traps.
    public static func readout(_ level: SnowflakeFoundryLevel,
                               _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryReadout {
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: level.mould)
        let states: [[Bool]] = growth(lattice, seeds: level.seeds, ticks: level.ticks, dials: rule.dials)
        var shown: [[SnowflakeFoundryCell]] = []
        for state in states { shown.append(lattice.iced(state)) }
        let target: [SnowflakeFoundryCell] = level.target
        let verdict: SnowflakeFoundryJudgement = judgement(lattice, target: target, ice: states.last ?? [])
        return SnowflakeFoundryReadout(cells: lattice.cells, frames: shown, target: target, judgement: verdict)
    }

    /// The verdict on `rule`: ``SnowflakeFoundryJudgement/impossible`` on a `certifiedImpossible` level (before the
    /// growth), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: SnowflakeFoundryLevel,
                             _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, rule)
    }

    /// The verdict of the growth alone, ignoring `certifiedImpossible`: the first missing target cell, else the
    /// first excess ice cell, else solved (see the file header). Never ``SnowflakeFoundryJudgement/impossible``.
    ///
    /// Cost: as ``frames(_:_:)``. Deterministic; never traps.
    public static func physicalJudge(_ level: SnowflakeFoundryLevel,
                                     _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryJudgement {
        physical(SnowflakeFoundryLattice(bounds: level.mould), level, rule)
    }

    /// The moves the level allows at `rule`: every free dial in order, values 0 … 2 with the current value skipped
    /// (12 at the fixture's start, 8 on `r03-g24-locked`). Empty for a rule without exactly six dials.
    ///
    /// Cost: O(6 · 3). Deterministic; never traps.
    public static func moves(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> [SnowflakeFoundryEdit] {
        guard rule.dials.count == SnowflakeFoundryLevel.dialCount else { return [] }
        var result: [SnowflakeFoundryEdit] = []
        for dial in level.freeDials {
            for value in 0..<SnowflakeFoundryLevel.dialValues where value != rule.dials[dial] {
                result.append(SnowflakeFoundryEdit(dial: dial, value: value))
            }
        }
        return result
    }

    /// `rule` with `edit` applied: dial `edit.dial` takes `edit.value`; every other dial stays. Nil exactly for an
    /// edit not in ``moves(_:_:)``: a dial outside 0 … 5, a locked dial, a value outside 0 … 2, the current value,
    /// or a rule without exactly six dials.
    ///
    /// Cost: O(6). Deterministic; never traps.
    public static func applied(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule,
                               _ edit: SnowflakeFoundryEdit) -> SnowflakeFoundryRule? {
        guard rule.dials.count == SnowflakeFoundryLevel.dialCount, edit.dial >= 0,
              edit.dial < SnowflakeFoundryLevel.dialCount, !level.locked.contains(edit.dial), edit.value >= 0,
              edit.value < SnowflakeFoundryLevel.dialValues, edit.value != rule.dials[edit.dial] else { return nil }
        var dials: [Int] = rule.dials
        dials[edit.dial] = edit.value
        return SnowflakeFoundryRule(dials: dials)
    }

    /// The number of constraints of the constraint form: 2 (0 no target cell missing, 1 no excess ice cell).
    /// Cost: O(1).
    public static func constraintCount(_ level: SnowflakeFoundryLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: 3 per free dial ([3, 3, 3, 3, 3, 3] for the fixture, [3, 3, 3, 3]
    /// for `r03-g24-locked`). Cost: O(6).
    public static func domainSizes(_ level: SnowflakeFoundryLevel) -> [Int] {
        var result: [Int] = []
        for _ in level.freeDials { result.append(SnowflakeFoundryLevel.dialValues) }
        return result
    }

    /// The full rule of the value vector `values` (one value 0 … 2 per free dial, in order): every locked dial keeps
    /// its stored value. Nil unless `values` has one entry per free dial, each inside 0 … 2.
    ///
    /// Cost: O(6). Deterministic.
    public static func rule(_ level: SnowflakeFoundryLevel, values: [Int]) -> SnowflakeFoundryRule? {
        let free: [Int] = level.freeDials
        guard values.count == free.count, level.dials.count == SnowflakeFoundryLevel.dialCount else { return nil }
        for value in values where value < 0 || value >= SnowflakeFoundryLevel.dialValues { return nil }
        var dials: [Int] = level.dials
        for position in 0..<free.count { dials[free[position]] = values[position] }
        return SnowflakeFoundryRule(dials: dials)
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): 0 a target cell is surely
    /// empty after T ticks, otherwise 1 a cell outside the target is surely ice, otherwise nil. On a full prefix nil
    /// exactly when ``physicalJudge(_:_:)`` of its rule is `solved` (`certifiedImpossible` ignored). A prefix longer
    /// than the free dials or holding a value outside 0 … 2 violates nothing.
    ///
    /// Cost: one three-valued growth, O(T · cells · 6 · 7 · 3), at most 8 · 127 · 126. Deterministic; never traps.
    public static func firstViolation(_ level: SnowflakeFoundryLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether search prefix `prefix` violates constraint `constraint` (see the file header). False for a constraint
    /// outside 0 ..< 2. True for every constraint the prefix violates, so also for ``firstViolation(_:prefix:)``.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: SnowflakeFoundryLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of dial `dial`: "k1" … "k6" for dials 0 … 5 (the count of ice neighbours the dial decides); nil
    /// outside 0 … 5. Cost: O(1). Deterministic.
    public static func dialID(_ dial: Int) -> String? {
        guard dial >= 0, dial < SnowflakeFoundryLevel.dialCount else { return nil }
        return "k" + String(dial + 1)
    }

    /// The dial of id `id`: exactly one of the canonical ids "k1" … "k6" (dials 0 … 5); nil for any other text
    /// ("k0", "k7", "k01", "K1", "k", "k-1", …). Exactly the inverse of ``dialID(_:)``. Cost: O(6). Deterministic.
    public static func dial(id: String) -> Int? {
        for dial in 0..<SnowflakeFoundryLevel.dialCount where dialID(dial) == id { return dial }
        return nil
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// mould bounds, the seeds, the ticks, the rule line, every frame, the target and the ``physicalJudge(_:_:)``
    /// canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``frames(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> String {
        StableHash.sha256Hex(Array(readoutText(level, rule).utf8))
    }

    /// The SHA-256 of one line per rule reachable from the start rule (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each rule applied in order): "<line> <physicalJudge canonicalText>" + LF.
    /// Nil when more than 729 rules are reachable (never for a checked level: at most 3⁶).
    ///
    /// Cost: O(rules · (growth + 12)), at most 729 growths. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: SnowflakeFoundryLevel) -> String? {
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: level.mould)
        return ReachableDigest.sha256(from: level.startRule, limit: SnowflakeFoundryLevel.digestLimit, line: { rule in
            rule.line + " " + physical(lattice, level, rule).canonicalText + "\n"
        }, successors: { rule in
            var next: [SnowflakeFoundryRule] = []
            for edit in moves(level, rule) {
                if let successor = applied(level, rule, edit) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of `cell` under `rule`, readable without colour: "cell <q>.<r>: seed" (or "not a seed") + ",
    /// target cell" (or "not a target cell") + ", <n> mould neighbours, ice at ticks <t>, …" (or "ice at ticks
    /// never"). "" for a cell outside the mould.
    ///
    /// Cost: as ``frames(_:_:)``. Deterministic; never traps.
    public static func describe(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule,
                                cell: SnowflakeFoundryCell) -> String {
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: level.mould)
        guard let index = lattice.index[cell] else { return "" }
        let isSeed: Bool = level.seeds.contains(cell)
        let isTarget: Bool = level.target.contains(cell)
        let count: Int = lattice.neighbours[index].count
        let states: [[Bool]] = growth(lattice, seeds: level.seeds, ticks: level.ticks, dials: rule.dials)
        var ticks: [String] = []
        for tick in 0..<states.count where index < states[tick].count && states[tick][index] {
            ticks.append(String(tick))
        }
        var text: String = "cell " + cell.text + ": " + (isSeed ? "seed" : "not a seed")
        text += isTarget ? ", target cell" : ", not a target cell"
        text += ", \(count) mould " + (count == 1 ? "neighbour" : "neighbours")
        text += ", ice at ticks " + (ticks.isEmpty ? "never" : ticks.joined(separator: ", "))
        return text
    }

    /// A short text of dial `dial` under `rule`, readable without colour: "dial k<i> for cells with <i> ice
    /// neighbours: value <v> (<inert|freeze|thaw>), free" (or "locked"). A dial missing from the rule reads "no value
    /// (inert)", a value outside 0 … 2 "value <v> (inert, out of range)". "" for a dial outside 0 … 5.
    ///
    /// Cost: O(locked). Deterministic; never traps.
    public static func describe(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule, dial: Int) -> String {
        guard let id = dialID(dial) else { return "" }
        let count: Int = dial + 1
        var text: String = "dial " + id + " for cells with \(count) ice " + (count == 1 ? "neighbour" : "neighbours")
        if dial >= rule.dials.count {
            text += ": no value (inert)"
        } else {
            let value: Int = rule.dials[dial]
            if value >= 0 && value < SnowflakeFoundryLevel.dialValues {
                text += ": value \(value) (" + meanings[value] + ")"
            } else {
                text += ": value \(value) (inert, out of range)"
            }
        }
        text += level.locked.contains(dial) ? ", locked" : ", free"
        return text
    }

    // MARK: Kernel (raw fields: also used by the level's start check before the level exists)

    /// The facet planes of `bounds` in ring order, `HalfSpace(a: n.a, b: n.b, c: 0, d: d_i + 1)`, for the first six
    /// bounds. A plane the shared type refuses (never for bounds 1 … 6) is left out.
    static func planes(bounds: [Int]) -> [HalfSpace] {
        var result: [HalfSpace] = []
        for index in 0..<min(bounds.count, normals.count) {
            let normal: (a: Int, b: Int) = normals[index]
            guard let plane = try? HalfSpace(a: Int32(normal.a), b: Int32(normal.b), c: 0,
                                             d: Int64(bounds[index]) + 1) else { continue }
            result.append(plane)
        }
        return result
    }

    /// The six dial values with a missing or out-of-range value read as 0 (inert); extra dials ignored.
    static func effectiveDials(_ dials: [Int]) -> [Int] {
        var result: [Int] = Array(repeating: 0, count: SnowflakeFoundryLevel.dialCount)
        for index in 0..<min(dials.count, result.count)
        where dials[index] >= 0 && dials[index] < SnowflakeFoundryLevel.dialValues {
            result[index] = dials[index]
        }
        return result
    }

    /// The ice of every frame 0 … `ticks` as flags over `lattice.cells` (see the file header); seeds outside the
    /// lattice are ignored.
    static func growth(_ lattice: SnowflakeFoundryLattice, seeds: [SnowflakeFoundryCell], ticks: Int,
                       dials: [Int]) -> [[Bool]] {
        let values: [Int] = effectiveDials(dials)
        let count: Int = lattice.cells.count
        var isSeed: [Bool] = Array(repeating: false, count: count)
        for seed in seeds {
            if let index = lattice.index[seed] { isSeed[index] = true }
        }
        var ice: [Bool] = isSeed
        var result: [[Bool]] = [ice]
        for _ in 0..<max(ticks, 0) {
            var next: [Bool] = ice
            for index in 0..<count {
                var k: Int = 0
                for neighbour in lattice.neighbours[index] where ice[neighbour] { k += 1 }
                guard k >= 1 else { continue }
                let value: Int = values[k - 1]
                if ice[index] {
                    if !isSeed[index] && value == 2 { next[index] = false }
                } else if value == 1 {
                    next[index] = true
                }
            }
            ice = next
            result.append(ice)
        }
        return result
    }

    /// The physical judgement of the flags `ice` over `lattice.cells` against `target` (decision 7, row-major).
    static func judgement(_ lattice: SnowflakeFoundryLattice, target: [SnowflakeFoundryCell],
                          ice: [Bool]) -> SnowflakeFoundryJudgement {
        let wanted: [Bool] = lattice.flags(target)
        for index in 0..<lattice.cells.count where wanted[index] && !(index < ice.count && ice[index]) {
            return .missing(lattice.cells[index])
        }
        for index in 0..<lattice.cells.count where index < ice.count && ice[index] && !wanted[index] {
            return .excess(lattice.cells[index])
        }
        return .solved
    }

    /// The physical judgement of raw fields: the growth of `dials` from `seeds` over `ticks`, judged against
    /// `target`. Used by the level's start check.
    static func growthJudgement(_ lattice: SnowflakeFoundryLattice, seeds: [SnowflakeFoundryCell], ticks: Int,
                                dials: [Int], target: [SnowflakeFoundryCell]) -> SnowflakeFoundryJudgement {
        let states: [[Bool]] = growth(lattice, seeds: seeds, ticks: ticks, dials: dials)
        return judgement(lattice, target: target, ice: states.last ?? [])
    }

    /// ``physicalJudge(_:_:)`` on a lattice built once (the digest walks up to 729 rules).
    static func physical(_ lattice: SnowflakeFoundryLattice, _ level: SnowflakeFoundryLevel,
                         _ rule: SnowflakeFoundryRule) -> SnowflakeFoundryJudgement {
        growthJudgement(lattice, seeds: level.seeds, ticks: level.ticks, dials: rule.dials, target: level.target)
    }

    /// The three-valued growth of the file header: per cell of `lattice`, 0 surely empty, 1 surely ice, 2 unknown
    /// after `ticks` ticks; `dials[i]` nil marks dial i unknown.
    static func uncertainGrowth(_ lattice: SnowflakeFoundryLattice, seeds: [SnowflakeFoundryCell], ticks: Int,
                                dials: [Int?]) -> [UInt8] {
        let count: Int = lattice.cells.count
        let isSeed: [Bool] = lattice.flags(seeds)
        var state: [UInt8] = []
        for index in 0..<count { state.append(isSeed[index] ? 1 : 0) }
        for _ in 0..<max(ticks, 0) {
            var next: [UInt8] = state
            for index in 0..<count {
                if isSeed[index] {
                    next[index] = 1
                    continue
                }
                var low: Int = 0
                var high: Int = 0
                for neighbour in lattice.neighbours[index] {
                    if state[neighbour] == 1 {
                        low += 1
                        high += 1
                    } else if state[neighbour] == 2 {
                        high += 1
                    }
                }
                let currents: [UInt8] = state[index] == 2 ? [0, 1] : [state[index]]
                var canBeEmpty: Bool = false
                var canBeIce: Bool = false
                for current in currents {
                    for k in low...high {
                        if k == 0 {
                            if current == 1 { canBeIce = true } else { canBeEmpty = true }
                            continue
                        }
                        let known: Int? = k - 1 < dials.count ? dials[k - 1] : 0
                        let values: [Int] = known.map { [$0] } ?? [0, 1, 2]
                        for value in values {
                            let becomesIce: Bool = current == 1 ? value != 2 : value == 1
                            if becomesIce { canBeIce = true } else { canBeEmpty = true }
                        }
                    }
                }
                next[index] = canBeEmpty && canBeIce ? 2 : (canBeIce ? 1 : 0)
            }
            state = next
        }
        return state
    }

    /// The violated constraints of `prefix` (two flags; see the file header).
    static func violations(_ level: SnowflakeFoundryLevel, prefix: [Int]) -> [Bool] {
        var found: [Bool] = Array(repeating: false, count: constraints)
        let free: [Int] = level.freeDials
        guard prefix.count <= free.count else { return found }
        for value in prefix where value < 0 || value >= SnowflakeFoundryLevel.dialValues { return found }
        var dials: [Int?] = []
        for value in effectiveDials(level.dials) { dials.append(value) }
        for position in 0..<free.count {
            dials[free[position]] = position < prefix.count ? prefix[position] : nil
        }
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: level.mould)
        let state: [UInt8] = uncertainGrowth(lattice, seeds: level.seeds, ticks: level.ticks, dials: dials)
        let wanted: [Bool] = lattice.flags(level.target)
        for index in 0..<lattice.cells.count {
            if wanted[index] && state[index] == 0 { found[0] = true }
            if !wanted[index] && state[index] == 1 { found[1] = true }
        }
        return found
    }

    /// The readout text of the file header (the readout hash's input).
    static func readoutText(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> String {
        let shown: SnowflakeFoundryReadout = readout(level, rule)
        var bounds: [String] = []
        for bound in level.mould { bounds.append(String(bound)) }
        var text: String = "mould " + bounds.joined(separator: ",") + "\n"
        text += "seeds " + texts(level.seeds) + "\n"
        text += "ticks \(level.ticks)\n"
        text += "rule " + rule.line + "\n"
        for tick in 0..<shown.frames.count {
            text += "frame \(tick) " + texts(shown.frames[tick]) + "\n"
        }
        text += "target " + texts(shown.target) + "\n"
        text += "judgement " + shown.judgement.canonicalText + "\n"
        return text
    }

    /// The cell texts of `cells` joined by ";".
    static func texts(_ cells: [SnowflakeFoundryCell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(cell.text) }
        return parts.joined(separator: ";")
    }
}

/// The mould cells of a bound list (row-major, by `HalfSpace.isStrictlyInside` on ``SnowflakeFoundryMould`` planes),
/// their indices and, per cell, the indices of its ring neighbours inside the mould (ring order). Built from raw
/// bounds so the level's checks can use it before the level exists; empty unless there are six planes.
struct SnowflakeFoundryLattice: Sendable {
    /// The mould cells, row-major.
    let cells: [SnowflakeFoundryCell]
    /// The position of every mould cell in ``cells``.
    let index: [SnowflakeFoundryCell: Int]
    /// Per cell, the positions of its ring neighbours inside the mould, in ring order.
    let neighbours: [[Int]]

    /// The lattice of `bounds` (d0 … d5): cells q in −d3 … d0, r in −d5 … d2 strictly inside all six planes.
    /// Cost: O(13 · 13 · 6) for bounds 1 … 6. Callers pass checked bounds (1 … 6).
    init(bounds: [Int]) {
        let planes: [HalfSpace] = SnowflakeFoundryMould.planes(bounds: bounds)
        var found: [SnowflakeFoundryCell] = []
        if bounds.count == SnowflakeFoundryLevel.dialCount, planes.count == SnowflakeFoundryLevel.dialCount,
           -bounds[3] <= bounds[0], -bounds[5] <= bounds[2] {
            for r in -bounds[5]...bounds[2] {
                for q in -bounds[3]...bounds[0]
                where HalfSpace.isStrictlyInside(GridPoint(x: q, y: r, z: 0), planes: planes) {
                    found.append(SnowflakeFoundryCell(q: q, r: r))
                }
            }
        }
        var positions: [SnowflakeFoundryCell: Int] = [:]
        for position in 0..<found.count { positions[found[position]] = position }
        var rings: [[Int]] = []
        for cell in found {
            var around: [Int] = []
            for neighbour in SnowflakeFoundryMould.neighbours(cell) {
                if let position = positions[neighbour] { around.append(position) }
            }
            rings.append(around)
        }
        self.cells = found
        self.index = positions
        self.neighbours = rings
    }

    /// Flags over ``cells``: true for every cell of `members` that lies in the mould.
    func flags(_ members: [SnowflakeFoundryCell]) -> [Bool] {
        var result: [Bool] = Array(repeating: false, count: cells.count)
        for member in members {
            if let position = index[member] { result[position] = true }
        }
        return result
    }

    /// The cells whose flag in `state` is true, row-major.
    func iced(_ state: [Bool]) -> [SnowflakeFoundryCell] {
        var result: [SnowflakeFoundryCell] = []
        for position in 0..<min(cells.count, state.count) where state[position] { result.append(cells[position]) }
        return result
    }
}
