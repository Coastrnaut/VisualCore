// SnowflakeFoundryLevel — feature R03-G24-01 T-R03G2401-004 (data-model.md; contract
// specs/r03-g24-01-domain-rules-normalized-action-cont/contracts/snowflake-foundry-core.md). An immutable, checked
// Snowflake Foundry level: a convex hexagonal mould of six facet bounds d0 … d5 (each 1 … 6) on the axial lattice,
// 1 … 3 seed cells (always ice), the tick count T (1 … 8), the six stored dials (the start rule, each 0 … 2), the
// locked dials (they never change), the target form (1 … 127 mould cells holding every seed), the edit budget
// (1 … 40) and the `certifiedImpossible` flag of negative fixtures; plus ``SnowflakeFoundryCell`` (an axial cell,
// row-major order), ``SnowflakeFoundryRule`` (the puzzle state), ``SnowflakeFoundryEdit`` (the puzzle's move) and
// ``SnowflakeFoundryJudgement``.
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``SnowflakeFoundryError`` whose `reasonCode` is "r3-g24." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "mould 6 entries d0 … d5, each 1 … 6, and every facet touches
// a mould cell" (`mould`); "seedQ, seedR equal lengths, 1 … 3 entries" (`seeds`); "every seed in the mould, strictly
// increasing row-major" (`seedCells`); "ticks 1 … 8" (`ticks`); "dials 6 entries, each 0 … 2" (`dials`); "locked
// sorted, distinct, each 0 … 5, at most 5 entries" (`locked`); "targetQ, targetR equal lengths, 1 … 127 entries,
// strictly increasing row-major" (`target`); "every target cell in the mould and every seed a target cell"
// (`targetCells`); "budget 1 … 40" (`budget`); "the stored dials do not solve the level" (`startSolved`, judged by
// the same growth and judgement as ``SnowflakeFoundryMould/physicalJudge(_:_:)``, run on the raw fields before the
// level exists). `certifiedImpossible` is not checked at load (the level pipeline certifies it, R03-G24-02 … 03).
// Mould membership and the facet-touch test use only the shared `HalfSpace` (planes n·(q, r) ≤ d + 1, c = 0).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `dials`, `id`, `locked`, `mould`, `seedQ`, `seedR`, `targetQ`, `targetR`,
// `ticks`, `version`; every list a flat integer array. The fingerprint is `StableHash.sha256Hex` of exactly those
// bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or
// mistyped field → "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical
// encoding of the decoded level (an unknown key, whitespace, another key order or line ending) → "encoding"
// ("noncanonical"). Modelled on Aurora Geode (R03-G23-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct SnowflakeFoundryError: Error, Sendable, Hashable, ReasonCodedError {
    /// The refused rule. The 12 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// Not 6 bounds, a bound outside 1 … 6, or a facet that touches no mould cell (a slack bound).
        case mould
        /// Seed lists of unequal length, no seed or more than 3.
        case seeds
        /// A seed outside the mould, or seeds not strictly increasing in row-major order (a repeat included).
        case seedCells
        /// The tick count lies outside 1 … 8.
        case ticks
        /// Not 6 dials, or a dial value outside 0 … 2.
        case dials
        /// The locked list is unsorted, repeats, names a dial outside 0 … 5, or locks all six dials.
        case locked
        /// Target lists of unequal length, no target cell or more than 127, or cells not strictly row-major.
        case target
        /// A target cell outside the mould, or a seed that is not a target cell.
        case targetCells
        /// The budget lies outside 1 … 40.
        case budget
        /// The stored dials already solve the level.
        case startSolved
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "budget 41" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g24." + the code's raw value (for example "r3-g24.seedCells"). Cost: O(1).
    public var reasonCode: String { "r3-g24." + code.rawValue }
}

/// One cell of the axial hexagonal lattice: column `q` and row `r`.
///
/// Order (`<`) is row-major: by `r`, then by `q`. The initializer does not check; the mould never traps on cells
/// outside it. Encodes as {"q": …, "r": …}. Cost: O(1). Deterministic.
public struct SnowflakeFoundryCell: Sendable, Hashable, Codable, Comparable {
    /// The axial column.
    public let q: Int
    /// The axial row.
    public let r: Int

    /// The cell (`q`, `r`), unchecked. Cost: O(1).
    public init(q: Int, r: Int) {
        self.q = q
        self.r = r
    }

    /// The canonical text "<q>.<r>" (for example "1.-2"). Cost: O(1). Deterministic.
    public var text: String {
        String(q) + "." + String(r)
    }

    /// The cell turned 60° about 0.0: (−r, q + r) (1.0 → 0.1 → −1.1). Six turns give the cell back.
    ///
    /// Range: |q|, |r| far below `Int.max / 2` (cells of a level have |q|, |r| ≤ 6). Exact. Cost: O(1).
    public func rotated() -> SnowflakeFoundryCell {
        SnowflakeFoundryCell(q: -r, r: q + r)
    }

    /// Row-major order: `lhs` before `rhs` when its row is lower, or the rows are equal and its column is lower.
    /// Cost: O(1).
    public static func < (lhs: SnowflakeFoundryCell, rhs: SnowflakeFoundryCell) -> Bool {
        if lhs.r != rhs.r { return lhs.r < rhs.r }
        return lhs.q < rhs.q
    }
}

/// The six dials of a level, the puzzle state: dial i (0 … 5) decides a cell with exactly i + 1 ice neighbours.
///
/// Range (for a level): six values 0 … 2 (0 inert, 1 freeze, 2 thaw); locked dials keep their stored values. The
/// initializer does not check; the mould reads a missing or out-of-range value as inert (contract §Malformed rules).
/// Encodes as {"dials": […]}. Cost: O(dials). Deterministic.
public struct SnowflakeFoundryRule: Sendable, Hashable, Codable {
    /// The dial values, dial 0 first.
    public let dials: [Int]

    /// The rule of `dials`, unchecked. Cost: O(1).
    public init(dials: [Int]) {
        self.dials = dials
    }

    /// The canonical text line: the dial values written one after another, dial 0 first (for example "112021");
    /// "" for no dial. Cost: O(dials). Deterministic.
    public var line: String {
        var text: String = ""
        for value in dials { text += String(value) }
        return text
    }
}

/// One move of the puzzle: dial `dial` takes the new value `value`.
///
/// Range (for a move the level allows): `dial` a free dial 0 … 5 and `value` 0 … 2, different from the current
/// value. The initializer does not check. Synthesized `Codable` ({"dial": …, "value": …}). Cost: O(1).
public struct SnowflakeFoundryEdit: Sendable, Hashable, Codable {
    /// The dial index, 0 … 5.
    public let dial: Int
    /// The new value, 0 … 2.
    public let value: Int

    /// The edit setting `dial` to `value`, unchecked. Cost: O(1).
    public init(dial: Int, value: Int) {
        self.dial = dial
        self.value = value
    }
}

/// The verdict on a rule: solved, a target cell missing, an ice cell outside the target, or impossible.
///
/// Cost: O(1). Deterministic.
public enum SnowflakeFoundryJudgement: Sendable, Hashable {
    /// The final ice equals the target form.
    case solved
    /// The first target cell (row-major) that is not ice after the last tick.
    case missing(SnowflakeFoundryCell)
    /// Every target cell is ice; the first ice cell (row-major) outside the target.
    case excess(SnowflakeFoundryCell)
    /// The level carries `certifiedImpossible`: no rule solves it.
    case impossible

    /// The stable text: "solved", "missing:<q>.<r>", "excess:<q>.<r>" or "impossible" (for example "missing:1.-2").
    /// Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .missing(cell):
            return "missing:" + cell.text
        case let .excess(cell):
            return "excess:" + cell.text
        case .impossible:
            return "impossible"
        }
    }
}

/// A checked Snowflake Foundry level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// `mould` holds d0 … d5 of the facets q ≤ d0, q + r ≤ d1, r ≤ d2, −q ≤ d3, −q − r ≤ d4, −r ≤ d5; seeds and target
/// cells are stored as parallel q and r lists in row-major order. `Codable`: encoding writes the stored form of the
/// file header; decoding re-checks every rule and throws a ``SnowflakeFoundryError``. ``decode(_:)`` additionally
/// accepts only canonical bytes.
public struct SnowflakeFoundryLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The number of dials (and of facets and ring neighbours): 6.
    public static let dialCount: Int = 6
    /// The values of every dial: 3 (0 inert, 1 freeze, 2 thaw).
    public static let dialValues: Int = 3
    /// The largest facet bound: 6.
    public static let maxBound: Int = 6
    /// The most seeds: 3.
    public static let maxSeeds: Int = 3
    /// The most ticks: 8.
    public static let maxTicks: Int = 8
    /// The most cells of a mould (and of a target): 127, the mould with every bound 6.
    public static let maxCells: Int = 127
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most rules the judgement digest walks: 729 (3⁶).
    public static let digestLimit: Int = 729
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The most locked dials: 5 (at least one dial stays free).
    static let maxLocked: Int = 5

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The facet bounds d0 … d5, each 1 … 6 (facet i is n_i·(q, r) ≤ d_i, normals in ring order).
    public let mould: [Int]
    /// The column of every seed, row-major with ``seedR``.
    public let seedQ: [Int]
    /// The row of every seed.
    public let seedR: [Int]
    /// The number of growth ticks T, 1 … 8 (frames 0 … T).
    public let ticks: Int
    /// The stored dials, the start rule: six values 0 … 2, dial 0 first.
    public let dials: [Int]
    /// The locked dials, sorted and distinct, each 0 … 5, at most 5; they keep their stored values.
    public let locked: [Int]
    /// The column of every target cell, row-major with ``targetR``.
    public let targetQ: [Int]
    /// The row of every target cell.
    public let targetR: [Int]
    /// The edit budget, 1 … 40: one edit per dial change.
    public let budget: Int
    /// True only in negative fixtures: no rule solves the level, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(169 · 6) slack tests for the mould (at most 13 × 13 candidate cells), O(seeds + target) for the cell
    /// checks, plus one growth of the start rule (at most 8 ticks × 127 cells × 6 neighbours). Deterministic.
    /// - Throws: the first ``SnowflakeFoundryError`` in that order.
    public init(version: Int = SnowflakeFoundryLevel.schemaVersion, id: String, mould: [Int], seedQ: [Int],
                seedR: [Int], ticks: Int, dials: [Int], locked: [Int] = [], targetQ: [Int], targetR: [Int],
                budget: Int, certifiedImpossible: Bool = false) throws(SnowflakeFoundryError) {
        guard version == Self.schemaVersion else {
            throw SnowflakeFoundryError(.version, detail: "version \(version)")
        }
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else {
            throw SnowflakeFoundryError(.id, detail: "id \(id)")
        }
        let lattice: SnowflakeFoundryLattice = try Self.checkMould(mould)
        let seeds: [SnowflakeFoundryCell] = try Self.checkSeeds(seedQ: seedQ, seedR: seedR, lattice: lattice)
        guard ticks >= 1, ticks <= Self.maxTicks else {
            throw SnowflakeFoundryError(.ticks, detail: "ticks \(ticks)")
        }
        try Self.checkDials(dials)
        try Self.checkLocked(locked)
        let target: [SnowflakeFoundryCell] = try Self.checkTarget(targetQ: targetQ, targetR: targetR,
                                                                  seeds: seeds, lattice: lattice)
        guard budget >= 1, budget <= Self.maxBudget else {
            throw SnowflakeFoundryError(.budget, detail: "budget \(budget)")
        }
        let start: SnowflakeFoundryJudgement = SnowflakeFoundryMould.growthJudgement(lattice, seeds: seeds,
                                                                                     ticks: ticks, dials: dials,
                                                                                     target: target)
        if start == .solved {
            throw SnowflakeFoundryError(.startSolved, detail: "start " + SnowflakeFoundryRule(dials: dials).line
                                        + " solved")
        }
        self.version = version
        self.id = id
        self.mould = mould
        self.seedQ = seedQ
        self.seedR = seedR
        self.ticks = ticks
        self.dials = dials
        self.locked = locked
        self.targetQ = targetQ
        self.targetR = targetR
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, mould, seedQ, seedR, ticks, dials, locked, targetQ, targetR, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``SnowflakeFoundryError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw SnowflakeFoundryError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      mould: try container.decode([Int].self, forKey: .mould),
                      seedQ: try container.decode([Int].self, forKey: .seedQ),
                      seedR: try container.decode([Int].self, forKey: .seedR),
                      ticks: try container.decode(Int.self, forKey: .ticks),
                      dials: try container.decode([Int].self, forKey: .dials),
                      locked: try container.decode([Int].self, forKey: .locked),
                      targetQ: try container.decode([Int].self, forKey: .targetQ),
                      targetR: try container.decode([Int].self, forKey: .targetR),
                      budget: try container.decode(Int.self, forKey: .budget),
                      certifiedImpossible: try container.decode(Bool.self, forKey: .certifiedImpossible))
    }

    /// The canonical stored form: `CanonicalJSON.data` (`.sortedKeys`, no whitespace, then one LF).
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        do {
            return try CanonicalJSON.data(self)
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, version, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a ``SnowflakeFoundryError`` with reason code "r3-g24.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g24.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(SnowflakeFoundryError) -> SnowflakeFoundryLevel {
        let level: SnowflakeFoundryLevel
        do {
            level = try JSONDecoder().decode(SnowflakeFoundryLevel.self, from: data)
        } catch {
            if let refusal = error as? SnowflakeFoundryError { throw refusal }
            throw SnowflakeFoundryError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw SnowflakeFoundryError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The seed cells in stored (row-major) order, paired up to the shorter list (equal for a checked level).
    /// Cost: O(seeds).
    public var seeds: [SnowflakeFoundryCell] {
        Self.pairs(seedQ, seedR)
    }

    /// The target cells in stored (row-major) order, paired up to the shorter list (equal for a checked level).
    /// Cost: O(target).
    public var target: [SnowflakeFoundryCell] {
        Self.pairs(targetQ, targetR)
    }

    /// The free dials: dials 0 … 5 that are not locked, ascending (1 … 6 of them for a checked level; [0, 1, 2, 3,
    /// 4, 5] without locks). Cost: O(6 · locked). Deterministic.
    public var freeDials: [Int] {
        var result: [Int] = []
        for dial in 0..<Self.dialCount where !locked.contains(dial) { result.append(dial) }
        return result
    }

    /// The start rule: the stored dials. Cost: O(1).
    public var startRule: SnowflakeFoundryRule {
        SnowflakeFoundryRule(dials: dials)
    }

    // MARK: Validation

    /// The cells of parallel lists `qs` and `rs`, paired up to the shorter list.
    static func pairs(_ qs: [Int], _ rs: [Int]) -> [SnowflakeFoundryCell] {
        var result: [SnowflakeFoundryCell] = []
        for index in 0..<min(qs.count, rs.count) { result.append(SnowflakeFoundryCell(q: qs[index], r: rs[index])) }
        return result
    }

    /// Refuses the bounds ("mould"): not 6 entries, a bound outside 1 … 6, a facet whose plane touches no mould
    /// cell (no cell with slack 1 against n·(q, r) ≤ d + 1, that is n·(q, r) = d). Returns the mould's lattice.
    private static func checkMould(_ mould: [Int]) throws(SnowflakeFoundryError) -> SnowflakeFoundryLattice {
        guard mould.count == dialCount else {
            throw SnowflakeFoundryError(.mould, detail: "mould \(mould.count) bounds")
        }
        for index in 0..<dialCount where mould[index] < 1 || mould[index] > maxBound {
            throw SnowflakeFoundryError(.mould, detail: "bound \(index) is \(mould[index])")
        }
        let planes: [HalfSpace] = SnowflakeFoundryMould.planes(bounds: mould)
        guard planes.count == dialCount else { throw SnowflakeFoundryError(.mould, detail: "mould planes") }
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: mould)
        for index in 0..<dialCount {
            var touches: Bool = false
            for cell in lattice.cells where planes[index].slack(at: GridPoint(x: cell.q, y: cell.r, z: 0)) == 1 {
                touches = true
                break
            }
            guard touches else { throw SnowflakeFoundryError(.mould, detail: "facet \(index) touches no cell") }
        }
        return lattice
    }

    /// Refuses the seed lists in order: lengths and count ("seeds"), a seed outside the mould or not after the one
    /// before in row-major order ("seedCells"). Returns the seeds.
    private static func checkSeeds(seedQ: [Int], seedR: [Int],
                                   lattice: SnowflakeFoundryLattice) throws(SnowflakeFoundryError)
        -> [SnowflakeFoundryCell] {
        guard seedQ.count == seedR.count else {
            throw SnowflakeFoundryError(.seeds, detail: "seed lists \(seedQ.count)/\(seedR.count)")
        }
        guard seedQ.count >= 1, seedQ.count <= maxSeeds else {
            throw SnowflakeFoundryError(.seeds, detail: "seeds \(seedQ.count)")
        }
        let seeds: [SnowflakeFoundryCell] = pairs(seedQ, seedR)
        for index in 0..<seeds.count where lattice.index[seeds[index]] == nil {
            throw SnowflakeFoundryError(.seedCells, detail: "seed \(seeds[index].text) outside the mould")
        }
        for index in 1..<max(seeds.count, 1) where !(seeds[index - 1] < seeds[index]) {
            throw SnowflakeFoundryError(.seedCells, detail: "seed \(seeds[index].text) not after "
                                        + seeds[index - 1].text)
        }
        return seeds
    }

    /// Refuses the dials ("dials"): not 6 entries, a value outside 0 … 2.
    private static func checkDials(_ dials: [Int]) throws(SnowflakeFoundryError) {
        guard dials.count == dialCount else { throw SnowflakeFoundryError(.dials, detail: "dials \(dials.count)") }
        for index in 0..<dialCount where dials[index] < 0 || dials[index] >= dialValues {
            throw SnowflakeFoundryError(.dials, detail: "dial \(index) is \(dials[index])")
        }
    }

    /// Refuses the locked list ("locked"): an entry not after the one before, an entry outside 0 … 5, more than 5.
    private static func checkLocked(_ locked: [Int]) throws(SnowflakeFoundryError) {
        for position in 1..<max(locked.count, 1) where locked[position] <= locked[position - 1] {
            throw SnowflakeFoundryError(.locked, detail: "locked order")
        }
        for dial in locked where dial < 0 || dial >= dialCount {
            throw SnowflakeFoundryError(.locked, detail: "locked \(dial) is not a dial")
        }
        guard locked.count <= maxLocked else { throw SnowflakeFoundryError(.locked, detail: "every dial locked") }
    }

    /// Refuses the target lists in order: lengths, count and row-major order ("target"), a cell outside the mould or
    /// a seed missing from the target ("targetCells"). Returns the target cells.
    private static func checkTarget(targetQ: [Int], targetR: [Int], seeds: [SnowflakeFoundryCell],
                                    lattice: SnowflakeFoundryLattice) throws(SnowflakeFoundryError)
        -> [SnowflakeFoundryCell] {
        guard targetQ.count == targetR.count else {
            throw SnowflakeFoundryError(.target, detail: "target lists \(targetQ.count)/\(targetR.count)")
        }
        guard targetQ.count >= 1, targetQ.count <= maxCells else {
            throw SnowflakeFoundryError(.target, detail: "target \(targetQ.count)")
        }
        let target: [SnowflakeFoundryCell] = pairs(targetQ, targetR)
        for index in 1..<max(target.count, 1) where !(target[index - 1] < target[index]) {
            throw SnowflakeFoundryError(.target, detail: "target cell \(target[index].text) not after "
                                        + target[index - 1].text)
        }
        for cell in target where lattice.index[cell] == nil {
            throw SnowflakeFoundryError(.targetCells, detail: "target cell \(cell.text) outside the mould")
        }
        let wanted: Set<SnowflakeFoundryCell> = Set(target)
        for seed in seeds where !wanted.contains(seed) {
            throw SnowflakeFoundryError(.targetCells, detail: "seed \(seed.text) not a target cell")
        }
        return target
    }
}
