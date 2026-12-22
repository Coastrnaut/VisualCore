// SpectrumGardenLevel — feature R03-G13-01 T-R03G1301-009 (FR-R03G1301-001 … 004; SC-R03G1301-001, 002; spec
// decisions 1, 2, 8; data-model.md; contract
// specs/r03-g13-01-domain-rules-normalized-action-cont/contracts/spectrum-garden-core.md). An immutable, checked
// Spectrum Garden level: a garden of rows × columns beds on the shared `CellGrid`, its lamps and flowers (every other
// bed is soil), one hue per lamp, the pinned lamps, one bloom hue per flower, the pattern (the flowers that must
// bloom), one transfer per lamp–flower pane, the move budget and the `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); rows and columns 2 … 6; lamps
// and flowers each sorted, distinct beds of the garden, at least one, no bed in both; the panes are
// `grid.pairs(between: lamps, and: flowers)` (`CellGrid.pairs` order) and every lamp and flower lies in one; one hue
// 0 … 11 per lamp; pinned sorted, distinct lamps; one bloom hue 0 … 11 per flower; pattern sorted, distinct flowers, at
// least one; one transfer 0 … 11 per pane; budget 1 … 60; 1 … 5 turnable (unpinned) lamps; the start setting does not
// solve.
//
// Validation order (data-model.md, plan §Fail-closed paths): version, id, size, beds, isolated, hue, pinned, bloom,
// pattern, pane, budget, arrangements, startSolved. The first bad value throws a ``SpectrumGardenError`` whose
// `reasonCode` is "r3-g13." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `blooms`, `budget`, `certifiedImpossible`, `columns`, `flowers`, `id`, `lampHues`, `lamps`, `panes`,
// `pattern`, `pinned`, `rows`, `version`. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode
// order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or mistyped field →
// "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical encoding of the decoded
// level (an unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on Neon
// Mosaic Route (R03-G12-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct SpectrumGardenError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 13 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The rows or the columns lie outside 2 … 6.
        case size
        /// The lamps or the flowers are empty, unsorted, repeated or outside the garden, or a bed is both.
        case beds
        /// A lamp with no orthogonally adjacent flower, or a flower with no orthogonally adjacent lamp.
        case isolated
        /// The hue list does not hold exactly one hue per lamp, or a hue lies outside 0 … 11.
        case hue
        /// The pinned list is unsorted, repeats or names a bed that is not a lamp.
        case pinned
        /// The bloom list does not hold exactly one bloom hue per flower, or a bloom hue lies outside 0 … 11.
        case bloom
        /// The pattern is empty, unsorted, repeats or names a bed that is not a flower.
        case pattern
        /// The pane list does not hold exactly one transfer per lamp–flower pair, or a transfer lies outside 0 … 11.
        case pane
        /// The budget lies outside 1 … 60.
        case budget
        /// No lamp or more than 5 lamps are turnable (more than 12⁵ = 248,832 settings).
        case arrangements
        /// The start setting already solves the level.
        case startSolved
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "budget 61" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g13." + the code's raw value (for example "r3-g13.isolated"). Cost: O(1).
    public var reasonCode: String { "r3-g13." + code.rawValue }
}

/// A setting of the garden: the hue of every lamp, in the order of the level's `lamps`.
///
/// Range (for settings of a level): one hue 0 … 11 per lamp, pinned lamps at their level hue. The light never traps
/// on other values. Encodes as {"hues": […]}. Cost: O(lamps). Deterministic.
public struct GardenSetting: Sendable, Hashable, Codable {
    /// One hue per lamp, in the order of the level's `lamps`.
    public var hues: [Int]

    /// The setting of `hues`, unchecked. Cost: O(lamps).
    public init(hues: [Int]) {
        self.hues = hues
    }

    /// The canonical text line for digests: the hues joined by "," (for example "10,2,1,7,5").
    /// Cost: O(lamps). Deterministic.
    public var line: String {
        CurriculumText.joined(hues)
    }
}

/// A checked Spectrum Garden level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Beds are the row-major cells of ``grid`` (bed = row · columns + column, row 0 north). `Codable`: encoding writes
/// the stored form of the file header; decoding re-checks every rule and throws a ``SpectrumGardenError``.
/// ``decode(_:)`` additionally accepts only canonical bytes.
public struct SpectrumGardenLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The smallest number of rows or columns: 2.
    public static let minSide: Int = 2
    /// The largest number of rows or columns: 6 (at most 36 beds).
    public static let maxSide: Int = 6
    /// The largest move budget: 60.
    public static let maxBudget: Int = 60
    /// The most turnable lamps a level may have: 5 (12⁵ = 248,832 settings, inside `FairnessBudget.maxNodes`;
    /// decision 8).
    public static let maxTurnable: Int = 5
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The hue range of lamps, blooms and transfers: 0 … 11 (`HueStep`).
    public static let hueRange: ClosedRange<Int> = 0...11
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The number of rows, 2 … 6.
    public let rows: Int
    /// The number of columns, 2 … 6.
    public let columns: Int
    /// The lamp beds, sorted, distinct, at least one.
    public let lamps: [Int]
    /// The flower beds, sorted, distinct, at least one, none of them a lamp. Every other bed is soil.
    public let flowers: [Int]
    /// The start hue of every lamp, 0 … 11, in ``lamps`` order.
    public let lampHues: [Int]
    /// The pinned lamps, sorted and distinct; they never turn.
    public let pinned: [Int]
    /// The bloom hue of every flower, 0 … 11, in ``flowers`` order: the flower blooms when its mix equals it.
    public let blooms: [Int]
    /// The marked flowers (must bloom), sorted, distinct, at least one; every other flower must stay closed.
    public let pattern: [Int]
    /// The transfer δ, 0 … 11, of every pane in ``paneList`` order: light of hue h leaves the pane with hue h + δ.
    public let panes: [Int]
    /// The move budget, 1 … 60: one move per dial step.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(beds²) for the membership checks (at most 36 beds) plus one judgement of the start. Deterministic.
    /// - Throws: the first ``SpectrumGardenError`` in that order.
    public init(version: Int = 1, id: String, rows: Int, columns: Int, lamps: [Int], flowers: [Int],
                lampHues: [Int], pinned: [Int], blooms: [Int], pattern: [Int], panes: [Int], budget: Int,
                certifiedImpossible: Bool = false) throws(SpectrumGardenError) {
        try Self.check(version: version, id: id, rows: rows, columns: columns, lamps: lamps, flowers: flowers,
                       lampHues: lampHues, pinned: pinned, blooms: blooms, pattern: pattern, panes: panes,
                       budget: budget)
        self.version = version
        self.id = id
        self.rows = rows
        self.columns = columns
        self.lamps = lamps
        self.flowers = flowers
        self.lampHues = lampHues
        self.pinned = pinned
        self.blooms = blooms
        self.pattern = pattern
        self.panes = panes
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        guard SpectrumGardenLight.physicalJudge(self, startSetting) != .solved else {
            throw SpectrumGardenError(.startSolved, detail: "start \(startSetting.line) solves")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, rows, columns, lamps, flowers, lampHues, pinned, blooms, pattern, panes, budget,
             certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``SpectrumGardenError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw SpectrumGardenError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      rows: try container.decode(Int.self, forKey: .rows),
                      columns: try container.decode(Int.self, forKey: .columns),
                      lamps: try container.decode([Int].self, forKey: .lamps),
                      flowers: try container.decode([Int].self, forKey: .flowers),
                      lampHues: try container.decode([Int].self, forKey: .lampHues),
                      pinned: try container.decode([Int].self, forKey: .pinned),
                      blooms: try container.decode([Int].self, forKey: .blooms),
                      pattern: try container.decode([Int].self, forKey: .pattern),
                      panes: try container.decode([Int].self, forKey: .panes),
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
    /// - Throws: a ``SpectrumGardenError`` with reason code "r3-g13.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g13.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(SpectrumGardenError) -> SpectrumGardenLevel {
        let level: SpectrumGardenLevel
        do {
            level = try JSONDecoder().decode(SpectrumGardenLevel.self, from: data)
        } catch {
            if let refusal = error as? SpectrumGardenError { throw refusal }
            throw SpectrumGardenError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw SpectrumGardenError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The garden: rows × columns beds, row-major, neighbours east, south, west, north. Cost: O(1).
    public var grid: CellGrid {
        guard let garden = CellGrid(rows: rows, columns: columns) else {
            preconditionFailure("a checked level has 2 … 6 rows and columns")
        }
        return garden
    }

    /// The panes: every orthogonally adjacent lamp–flower pair, `grid.pairs(between: lamps, and: flowers)`, in
    /// `CellGrid.pairs` order (row-major, east before south), each pair (smaller bed, larger bed). Entry i has the
    /// transfer `panes[i]`. 1 … 60 entries for a checked level. Cost: O(beds). Deterministic.
    public var paneList: [CellPair] {
        grid.pairs(between: Set(lamps), and: Set(flowers))
    }

    /// The turnable lamps: the lamps that are not pinned, ascending (row-major); 1 … 5 for a checked level. These are
    /// the search variables and the dials a player turns. Cost: O(lamps · pinned). Deterministic.
    public var turnableLamps: [Int] {
        var result: [Int] = []
        for lamp in lamps where !pinned.contains(lamp) { result.append(lamp) }
        return result
    }

    /// The start setting: ``lampHues`` as given (a hue per lamp, ``lamps`` order). Cost: O(lamps).
    public var startSetting: GardenSetting {
        GardenSetting(hues: lampHues)
    }

    /// The number of settings of the turnable lamps: 12^(turnable lamps), 12 … 248,832 for a checked level. Every one
    /// is reachable by dial steps. Cost: O(lamps · pinned). Deterministic.
    public var settingCount: Int {
        var count: Int = 1
        for _ in turnableLamps { count *= HueStep.count }
        return count
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, rows: Int, columns: Int, lamps: [Int], flowers: [Int],
                              lampHues: [Int], pinned: [Int], blooms: [Int], pattern: [Int], panes: [Int],
                              budget: Int) throws(SpectrumGardenError) {
        guard version == schemaVersion else { throw SpectrumGardenError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw SpectrumGardenError(.id, detail: "id \(id)")
        }
        guard (minSide...maxSide).contains(rows), (minSide...maxSide).contains(columns),
              let garden = CellGrid(rows: rows, columns: columns) else {
            throw SpectrumGardenError(.size, detail: "size \(rows)x\(columns)")
        }
        try checkBeds(lamps, kind: "lamps", garden: garden)
        try checkBeds(flowers, kind: "flowers", garden: garden)
        for lamp in lamps where flowers.contains(lamp) {
            throw SpectrumGardenError(.beds, detail: "bed \(lamp) is a lamp and a flower")
        }
        let pairs: [CellPair] = garden.pairs(between: Set(lamps), and: Set(flowers))
        var lit: Set<Int> = []
        for pair in pairs {
            lit.insert(pair.first)
            lit.insert(pair.second)
        }
        for lamp in lamps where !lit.contains(lamp) {
            throw SpectrumGardenError(.isolated, detail: "lamp \(lamp) has no adjacent flower")
        }
        for flower in flowers where !lit.contains(flower) {
            throw SpectrumGardenError(.isolated, detail: "flower \(flower) has no adjacent lamp")
        }
        try checkValues(lampHues, count: lamps.count, code: .hue, kind: "hues")
        guard isStrictlyIncreasing(pinned) else { throw SpectrumGardenError(.pinned, detail: "pinned order") }
        for bed in pinned where !lamps.contains(bed) {
            throw SpectrumGardenError(.pinned, detail: "pinned \(bed) is not a lamp")
        }
        try checkValues(blooms, count: flowers.count, code: .bloom, kind: "blooms")
        guard !pattern.isEmpty else { throw SpectrumGardenError(.pattern, detail: "empty pattern") }
        guard isStrictlyIncreasing(pattern) else { throw SpectrumGardenError(.pattern, detail: "pattern order") }
        for bed in pattern where !flowers.contains(bed) {
            throw SpectrumGardenError(.pattern, detail: "pattern \(bed) is not a flower")
        }
        try checkValues(panes, count: pairs.count, code: .pane, kind: "panes")
        guard budgetRange.contains(budget) else { throw SpectrumGardenError(.budget, detail: "budget \(budget)") }
        let turnable: Int = lamps.count - pinned.count
        guard turnable >= 1, turnable <= maxTurnable else {
            throw SpectrumGardenError(.arrangements, detail: "turnable lamps \(turnable)")
        }
    }

    /// Refuses ("beds") a bed list that is empty, unsorted or repeated, or holds a bed outside the garden.
    private static func checkBeds(_ beds: [Int], kind: String, garden: CellGrid) throws(SpectrumGardenError) {
        guard !beds.isEmpty else { throw SpectrumGardenError(.beds, detail: "no \(kind)") }
        guard isStrictlyIncreasing(beds) else { throw SpectrumGardenError(.beds, detail: "\(kind) order") }
        for bed in beds where !garden.contains(bed) {
            throw SpectrumGardenError(.beds, detail: "\(kind) bed \(bed) outside the garden")
        }
    }

    /// Refuses (`code`) a value list whose length is not `count` or that holds a value outside 0 … 11.
    private static func checkValues(_ values: [Int], count: Int, code: SpectrumGardenError.Code,
                                    kind: String) throws(SpectrumGardenError) {
        guard values.count == count else {
            throw SpectrumGardenError(code, detail: "\(kind) \(values.count) for \(count)")
        }
        for index in 0..<values.count where !hueRange.contains(values[index]) {
            throw SpectrumGardenError(code, detail: "\(kind) entry \(index) is \(values[index])")
        }
    }

    /// Whether `values` is strictly increasing (so sorted and distinct); true for zero or one value.
    private static func isStrictlyIncreasing(_ values: [Int]) -> Bool {
        for position in 1..<max(values.count, 1) where values[position] <= values[position - 1] { return false }
        return true
    }
}
