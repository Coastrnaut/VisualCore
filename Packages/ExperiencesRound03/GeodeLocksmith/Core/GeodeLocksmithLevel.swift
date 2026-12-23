// GeodeLocksmithLevel — feature R03-G25-01 T-R03G2501-008 (data-model.md; contract
// specs/r03-g25-01-domain-rules-normalized-action-cont/contracts/geode-locksmith-core.md). An immutable, checked Geode
// Locksmith level: R nested hexagonal rings (2 or 3) about an empty core 0.0, the stored crystals (1 … 36 cells at
// distance 1 … R, ring index i holding the crystals at distance i + 1), the stored ring turns and cut (the start
// state: R turns 0 … 5, the cut's normal 0 … 5 and its offset −R … R), the locked rings (they keep their stored
// turns), the target key (1 … 36 cells at distance 1 … R), the edit budget (1 … 40) and the `certifiedImpossible` flag
// of negative fixtures; plus ``GeodeLocksmithState`` (the puzzle state), ``GeodeLocksmithEdit`` (the puzzle's move)
// and ``GeodeLocksmithJudgement``. Cells are the shared `HexCell` of VisualCoreMath (research S1).
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``GeodeLocksmithError`` whose `reasonCode` is "r3-g25." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "rings R, 2 or 3" (`rings`); "crystalQ, crystalR equal lengths,
// 1 … 36 entries" (`crystals`); "every crystal at distance 1 … R, strictly increasing row-major (distinct), every ring
// 1 … R holding at least one" (`crystalCells`); "turns R entries, each 0 … 5" (`turns`); "cutNormal 0 … 5"
// (`cutNormal`); "cutOffset −R … R" (`cutOffset`); "locked sorted, distinct, each 0 … R − 1, at most R entries"
// (`locked`); "targetQ, targetR equal lengths, 1 … 36 entries, strictly increasing row-major" (`target`); "every target
// cell at distance 1 … R" (`targetCells`); "budget 1 … 40" (`budget`); "the stored turns and cut do not solve the
// level" (`startSolved`, judged by the same placement, cut and judgement as
// ``GeodeLocksmithGeode/physicalJudge(_:_:)``, run on the raw fields before the level exists). `certifiedImpossible`
// is not checked at load (the level pipeline certifies it, R03-G25-02 … 03). The order matches the independent
// model's `validate` (2026-12-23), which starts at `rings` (version and id are fixed there).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `crystalQ`, `crystalR`, `cutNormal`, `cutOffset`, `id`, `locked`, `rings`,
// `targetQ`, `targetR`, `turns`, `version`; every list a flat integer array. The fingerprint is `StableHash.sha256Hex`
// of exactly those bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 →
// "version"; a missing or mistyped field → "encoding" ("unreadable"); the validation order above; bytes that differ
// from the canonical encoding of the decoded level (an unknown key, whitespace, another key order or line ending) →
// "encoding" ("noncanonical"). Modelled on Snowflake Foundry (R03-G24-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct GeodeLocksmithError: Error, Sendable, Hashable, ReasonCodedError {
    /// The refused rule. The 13 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The ring count R is not 2 or 3.
        case rings
        /// Crystal lists of unequal length, no crystal or more than 36.
        case crystals
        /// A crystal outside distance 1 … R (the core included), crystals not strictly increasing in row-major order
        /// (a repeat included), or a ring 1 … R without a crystal.
        case crystalCells
        /// Not R turns, or a turn outside 0 … 5.
        case turns
        /// The cut's normal lies outside 0 … 5.
        case cutNormal
        /// The cut's offset lies outside −R … R.
        case cutOffset
        /// The locked list is unsorted, repeats, names a ring outside 0 … R − 1, or holds more than R entries.
        case locked
        /// Target lists of unequal length, no target cell or more than 36, or cells not strictly row-major.
        case target
        /// A target cell outside distance 1 … R (the core included).
        case targetCells
        /// The budget lies outside 1 … 40.
        case budget
        /// The stored turns and cut already solve the level.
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

    /// The stable reason code "r3-g25." + the code's raw value (for example "r3-g25.crystalCells"). Cost: O(1).
    public var reasonCode: String { "r3-g25." + code.rawValue }
}

/// The puzzle state: the turn of every ring and the cut (its normal and its offset).
///
/// Range (for a level): R turns 0 … 5 (ring index 0 first), a normal 0 … 5 and an offset −R … R; locked rings keep
/// their stored turns. The initializer does not check; the geode reads a missing turn as 0, any turn modulo 6, and a
/// normal outside 0 … 5 as a cut holding no cell (contract §Malformed states). Encodes as {"cutNormal": …,
/// "cutOffset": …, "turns": […]}. Cost: O(turns). Deterministic.
public struct GeodeLocksmithState: Sendable, Hashable, Codable {
    /// The ring turns in sixth-turns, ring index 0 (the innermost ring) first.
    public let turns: [Int]
    /// The cut's normal, an index into ``GeodeLocksmithGeode/normals``.
    public let cutNormal: Int
    /// The cut's offset: a cell is on the cut's side when n·(q, r) ≤ offset.
    public let cutOffset: Int

    /// The state of `turns`, `cutNormal` and `cutOffset`, unchecked. Cost: O(1).
    public init(turns: [Int], cutNormal: Int, cutOffset: Int) {
        self.turns = turns
        self.cutNormal = cutNormal
        self.cutOffset = cutOffset
    }

    /// The canonical text line: the turns written one after another (innermost first), then "/<normal>/<offset>"
    /// (for example "51/1/1", "315/5/0", "20/5/-1"). Cost: O(turns). Deterministic.
    public var line: String {
        var text: String = ""
        for turn in turns { text += String(turn) }
        return text + "/" + String(cutNormal) + "/" + String(cutOffset)
    }
}

/// One move of the puzzle: a ring turn, a turn of the cut's normal or a shift of its offset, each by one step.
///
/// Range (for a move the level allows): `ring` a free ring index 0 … R − 1 and `step` +1 or −1; an offset shift only
/// while the offset stays within −R … R. The cases do not check. Synthesized `Codable`. Cost: O(1).
public enum GeodeLocksmithEdit: Sendable, Hashable, Codable {
    /// Ring index `ring` turns by `step` sixth-turns (wrapping 5 → 0 and 0 → 5).
    case turnRing(ring: Int, step: Int)
    /// The cut's normal turns by `step` (wrapping 5 → 0 and 0 → 5).
    case turnCut(step: Int)
    /// The cut's offset moves by `step` (no wrapping).
    case shiftCut(step: Int)
}

/// The verdict on a state: solved, a target cell missing from the key, a key cell outside the target, or impossible.
///
/// Cost: O(1). Deterministic.
public enum GeodeLocksmithJudgement: Sendable, Hashable {
    /// The key equals the target.
    case solved
    /// The first target cell (row-major) that is not in the key.
    case missing(HexCell)
    /// Every target cell is in the key; the first key cell (row-major) outside the target.
    case excess(HexCell)
    /// The level carries `certifiedImpossible`: no state solves it.
    case impossible

    /// The stable text: "solved", "missing:<q>.<r>", "excess:<q>.<r>" or "impossible" (for example "missing:2.-1").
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

/// A checked Geode Locksmith level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Crystals and target cells are stored as parallel q and r lists in row-major order (by r, then q); the start state
/// is ``turns``, ``cutNormal`` and ``cutOffset``. `Codable`: encoding writes the stored form of the file header;
/// decoding re-checks every rule and throws a ``GeodeLocksmithError``. ``decode(_:)`` additionally accepts only
/// canonical bytes.
public struct GeodeLocksmithLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The fewest rings: 2.
    public static let minRings: Int = 2
    /// The most rings: 3.
    public static let maxRings: Int = 3
    /// The turns of a ring (and of the cut's normal): 6 sixth-turns.
    public static let turnCount: Int = 6
    /// The number of cut normals: 6.
    public static let normalCount: Int = 6
    /// The most crystals (and target cells): 36, every cell of three rings (6 + 12 + 18).
    public static let maxCells: Int = 36
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most states the judgement digest walks: 9,072 (6³ ring turns · 6 normals · 7 offsets).
    public static let digestLimit: Int = 9_072
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The ring count R, 2 or 3 (ring indices 0 … R − 1 hold the cells at distance 1 … R).
    public let rings: Int
    /// The column of every stored crystal (at turn 0), row-major with ``crystalR``.
    public let crystalQ: [Int]
    /// The row of every stored crystal.
    public let crystalR: [Int]
    /// The stored ring turns, the start: R values 0 … 5, ring index 0 first.
    public let turns: [Int]
    /// The stored cut normal, the start: 0 … 5.
    public let cutNormal: Int
    /// The stored cut offset, the start: −R … R.
    public let cutOffset: Int
    /// The locked ring indices, sorted and distinct, each 0 … R − 1; they keep their stored turns.
    public let locked: [Int]
    /// The column of every target cell, row-major with ``targetR``.
    public let targetQ: [Int]
    /// The row of every target cell.
    public let targetR: [Int]
    /// The edit budget, 1 … 40: one edit per ring turn, cut turn or cut shift.
    public let budget: Int
    /// True only in negative fixtures: no state solves the level, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(crystals + target + locked) for the checks, plus one placement and judgement of the start (at most 36
    /// crystals against one half-plane). Deterministic.
    /// - Throws: the first ``GeodeLocksmithError`` in that order.
    public init(version: Int = GeodeLocksmithLevel.schemaVersion, id: String, rings: Int, crystalQ: [Int],
                crystalR: [Int], turns: [Int], cutNormal: Int, cutOffset: Int, locked: [Int] = [], targetQ: [Int],
                targetR: [Int], budget: Int, certifiedImpossible: Bool = false) throws(GeodeLocksmithError) {
        guard version == Self.schemaVersion else {
            throw GeodeLocksmithError(.version, detail: "version \(version)")
        }
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else {
            throw GeodeLocksmithError(.id, detail: "id \(id)")
        }
        guard rings >= Self.minRings, rings <= Self.maxRings else {
            throw GeodeLocksmithError(.rings, detail: "rings \(rings)")
        }
        let crystals: [HexCell] = try Self.checkCrystals(crystalQ: crystalQ, crystalR: crystalR, rings: rings)
        try Self.checkTurns(turns, rings: rings)
        guard cutNormal >= 0, cutNormal < Self.normalCount else {
            throw GeodeLocksmithError(.cutNormal, detail: "cutNormal \(cutNormal)")
        }
        guard cutOffset >= -rings, cutOffset <= rings else {
            throw GeodeLocksmithError(.cutOffset, detail: "cutOffset \(cutOffset)")
        }
        try Self.checkLocked(locked, rings: rings)
        let target: [HexCell] = try Self.checkTarget(targetQ: targetQ, targetR: targetR, rings: rings)
        guard budget >= 1, budget <= Self.maxBudget else {
            throw GeodeLocksmithError(.budget, detail: "budget \(budget)")
        }
        let start: GeodeLocksmithState = GeodeLocksmithState(turns: turns, cutNormal: cutNormal, cutOffset: cutOffset)
        let key: [HexCell] = GeodeLocksmithGeode.keyCells(rings: rings, crystals: crystals, state: start)
        if GeodeLocksmithGeode.judgement(key: key, target: target) == .solved {
            throw GeodeLocksmithError(.startSolved, detail: "start " + start.line + " solved")
        }
        self.version = version
        self.id = id
        self.rings = rings
        self.crystalQ = crystalQ
        self.crystalR = crystalR
        self.turns = turns
        self.cutNormal = cutNormal
        self.cutOffset = cutOffset
        self.locked = locked
        self.targetQ = targetQ
        self.targetR = targetR
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, rings, crystalQ, crystalR, turns, cutNormal, cutOffset, locked, targetQ, targetR, budget,
             certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``GeodeLocksmithError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw GeodeLocksmithError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      rings: try container.decode(Int.self, forKey: .rings),
                      crystalQ: try container.decode([Int].self, forKey: .crystalQ),
                      crystalR: try container.decode([Int].self, forKey: .crystalR),
                      turns: try container.decode([Int].self, forKey: .turns),
                      cutNormal: try container.decode(Int.self, forKey: .cutNormal),
                      cutOffset: try container.decode(Int.self, forKey: .cutOffset),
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
    /// - Throws: a ``GeodeLocksmithError`` with reason code "r3-g25.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g25.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(GeodeLocksmithError) -> GeodeLocksmithLevel {
        let level: GeodeLocksmithLevel
        do {
            level = try JSONDecoder().decode(GeodeLocksmithLevel.self, from: data)
        } catch {
            if let refusal = error as? GeodeLocksmithError { throw refusal }
            throw GeodeLocksmithError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw GeodeLocksmithError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// Every stored crystal at turn 0, in stored (row-major) order, paired up to the shorter list (equal for a
    /// checked level). Cost: O(crystals).
    public var crystals: [HexCell] {
        Self.pairs(crystalQ, crystalR)
    }

    /// The stored crystals of ring index `ring` (the cells at distance `ring` + 1) at turn 0, row-major; [] for a
    /// ring outside 0 … R − 1. Cost: O(crystals). Deterministic.
    public func crystals(ring: Int) -> [HexCell] {
        guard ring >= 0, ring < rings else { return [] }
        var result: [HexCell] = []
        for cell in crystals where cell.distance == ring + 1 { result.append(cell) }
        return result
    }

    /// The target cells in stored (row-major) order, paired up to the shorter list (equal for a checked level).
    /// Cost: O(target).
    public var target: [HexCell] {
        Self.pairs(targetQ, targetR)
    }

    /// The free rings: ring indices 0 … R − 1 that are not locked, inside out ([0, 1] for the fixture, [1] for
    /// `r03-g25-solo`, [0] for `r03-g25-locked`). Cost: O(R · locked). Deterministic.
    public var freeRings: [Int] {
        var result: [Int] = []
        for ring in 0..<max(rings, 0) where !locked.contains(ring) { result.append(ring) }
        return result
    }

    /// The start state: the stored turns and cut (`51/1/1` for the fixture). Cost: O(R).
    public var startState: GeodeLocksmithState {
        GeodeLocksmithState(turns: turns, cutNormal: cutNormal, cutOffset: cutOffset)
    }

    // MARK: Validation

    /// The cells of parallel lists `qs` and `rs`, paired up to the shorter list.
    static func pairs(_ qs: [Int], _ rs: [Int]) -> [HexCell] {
        var result: [HexCell] = []
        for index in 0..<min(qs.count, rs.count) { result.append(HexCell(q: qs[index], r: rs[index])) }
        return result
    }

    /// Whether `cell` lies at distance 1 … `rings` from the core; the coordinates are bounded first, so no value
    /// traps (|q|, |r| ≤ rings before the distance is taken).
    static func onRings(_ cell: HexCell, rings: Int) -> Bool {
        guard cell.q >= -rings, cell.q <= rings, cell.r >= -rings, cell.r <= rings else { return false }
        let distance: Int = cell.distance
        return distance >= 1 && distance <= rings
    }

    /// Refuses the crystal lists in order: lengths and count ("crystals"), a crystal outside distance 1 … R, a
    /// crystal not after the one before in row-major order, a ring without a crystal ("crystalCells"). Returns the
    /// crystals.
    private static func checkCrystals(crystalQ: [Int], crystalR: [Int],
                                      rings: Int) throws(GeodeLocksmithError) -> [HexCell] {
        guard crystalQ.count == crystalR.count else {
            throw GeodeLocksmithError(.crystals, detail: "crystal lists \(crystalQ.count)/\(crystalR.count)")
        }
        guard crystalQ.count >= 1, crystalQ.count <= maxCells else {
            throw GeodeLocksmithError(.crystals, detail: "crystals \(crystalQ.count)")
        }
        let crystals: [HexCell] = pairs(crystalQ, crystalR)
        for cell in crystals where !onRings(cell, rings: rings) {
            throw GeodeLocksmithError(.crystalCells, detail: "crystal \(cell.text) off the rings")
        }
        for index in 1..<max(crystals.count, 1) where !(crystals[index - 1] < crystals[index]) {
            throw GeodeLocksmithError(.crystalCells, detail: "crystal \(crystals[index].text) not after "
                                      + crystals[index - 1].text)
        }
        for ring in 0..<rings {
            var holds: Bool = false
            for cell in crystals where cell.distance == ring + 1 {
                holds = true
                break
            }
            guard holds else { throw GeodeLocksmithError(.crystalCells, detail: "ring \(ring) holds no crystal") }
        }
        return crystals
    }

    /// Refuses the turns ("turns"): not R entries, a turn outside 0 … 5.
    private static func checkTurns(_ turns: [Int], rings: Int) throws(GeodeLocksmithError) {
        guard turns.count == rings else { throw GeodeLocksmithError(.turns, detail: "turns \(turns.count)") }
        for index in 0..<rings where turns[index] < 0 || turns[index] >= turnCount {
            throw GeodeLocksmithError(.turns, detail: "turn \(index) is \(turns[index])")
        }
    }

    /// Refuses the locked list ("locked"): an entry not after the one before (unsorted or repeated), an entry outside
    /// 0 … R − 1, more than R entries.
    private static func checkLocked(_ locked: [Int], rings: Int) throws(GeodeLocksmithError) {
        for position in 1..<max(locked.count, 1) where locked[position] <= locked[position - 1] {
            throw GeodeLocksmithError(.locked, detail: "locked order")
        }
        for ring in locked where ring < 0 || ring >= rings {
            throw GeodeLocksmithError(.locked, detail: "locked \(ring) is not a ring")
        }
        guard locked.count <= rings else { throw GeodeLocksmithError(.locked, detail: "locked \(locked.count)") }
    }

    /// Refuses the target lists in order: lengths, count and row-major order ("target"), a cell outside distance
    /// 1 … R ("targetCells"). Returns the target cells.
    private static func checkTarget(targetQ: [Int], targetR: [Int],
                                    rings: Int) throws(GeodeLocksmithError) -> [HexCell] {
        guard targetQ.count == targetR.count else {
            throw GeodeLocksmithError(.target, detail: "target lists \(targetQ.count)/\(targetR.count)")
        }
        guard targetQ.count >= 1, targetQ.count <= maxCells else {
            throw GeodeLocksmithError(.target, detail: "target \(targetQ.count)")
        }
        let target: [HexCell] = pairs(targetQ, targetR)
        for index in 1..<max(target.count, 1) where !(target[index - 1] < target[index]) {
            throw GeodeLocksmithError(.target, detail: "target cell \(target[index].text) not after "
                                      + target[index - 1].text)
        }
        for cell in target where !onRings(cell, rings: rings) {
            throw GeodeLocksmithError(.targetCells, detail: "target cell \(cell.text) off the rings")
        }
        return target
    }
}
