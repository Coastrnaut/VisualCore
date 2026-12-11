// PolarWaveglassLevel — feature R03-G09-01 T-R03G0901-007 (FR-R03G0901-001 … 003, 005; SC-R03G0901-001, 002;
// data-model.md; contract specs/r03-g09-01-domain-rules-normalized-action-cont/contracts/polar-waveglass-core.md). An
// immutable, checked Polar Waveglass level: a glass disk of base radius `base` whose rim is sampled at 24 spokes, the
// lenses (angular wave modes: petals, amplitude and twist dials, fixed or adjustable), the gates (the spokes that must
// be the rim's crests, each with a radius window), the shards (radius bands the rim must not sweep between two
// spokes), the move budget and the `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); base 1 … 255; lenses 1 … 4,
// each with petals 1 … 6 and allowed petals sorted, distinct, within 1 … 6 and containing the start, amplitude 1 … 4
// and allowed amplitudes sorted, distinct, within 1 … 4 and containing the start, twist 0 … 23 and a twist-adjustable
// flag; gates 1 … 12 with spokes 0 … 23 strictly increasing and windows 1 ≤ lo ≤ hi ≤ 511; shards 0 … 24 with sector
// 0 … 23, bands 1 ≤ lo ≤ hi ≤ 511, distinct; the radius floor base − 16 · Σ (largest allowed amplitude) ≥ 1; budget
// 1 … 60; at most 1,000,000 settings (the product of the adjustable dials' domains); `certifiedImpossible` only with at
// least one adjustable dial.
//
// Validation order (plan §Fail-closed paths): version, id, base, lensCount, each lens in index order (petals, allowed
// petals, amplitude, allowed amplitudes, twist), gateCount, gateOrder (every gate in index order: spoke 0 … 23 and
// above the previous spoke), window (every gate in index order), shardCount, each shard in index order (sector, band,
// distinct from every earlier shard), radius, budget, settings, impossibleFlag. The first bad value throws a
// ``PolarWaveglassError`` whose `reasonCode` is "r3-g09." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `base`, `budget`, `certifiedImpossible`, `gates`, `id`, `lenses`, `shards`, `version`; a lens is
// {allowedAmplitudes, allowedPetals, amplitude, petals, twist, twistAdjustable}, a gate {hi, lo, spoke}, a shard
// {hi, lo, sector}. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON →
// "encoding" ("unreadable"); a version other than 1 → "version"; a missing or mistyped field → "encoding"
// ("unreadable"); the validation order above; bytes that differ from the canonical encoding of the decoded level (an
// unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on Phase Prism
// (R03-G08-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct PolarWaveglassError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 17 load-time codes of data-model.md, then `encoding` for bytes that do not decode or are
    /// not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The base radius lies outside 1 … 255.
        case base
        /// The lens count lies outside 1 … 4.
        case lensCount
        /// A lens's start petals lie outside 1 … 6.
        case petals
        /// A lens's start amplitude lies outside 1 … 4.
        case amplitude
        /// A lens's start twist lies outside 0 … 23.
        case twist
        /// An allowed list is unsorted, repeats, leaves its range or misses the start value.
        case allowed
        /// The gate count lies outside 1 … 12.
        case gateCount
        /// A gate spoke lies outside 0 … 23 or does not exceed the previous gate's spoke.
        case gateOrder
        /// A gate window breaks 1 ≤ lo ≤ hi ≤ 511.
        case window
        /// More than 24 shards.
        case shardCount
        /// A shard has a sector outside 0 … 23, a band breaking 1 ≤ lo ≤ hi ≤ 511, or repeats an earlier shard.
        case shard
        /// base − 16 · Σ (largest allowed amplitude of each lens) is below 1.
        case radius
        /// The budget lies outside 1 … 60.
        case budget
        /// `certifiedImpossible` on a level with no adjustable dial.
        case impossibleFlag
        /// More than 1,000,000 settings.
        case settings
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "lens 2" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g09." + the code's raw value (for example "r3-g09.window"). Cost: O(1).
    public var reasonCode: String { "r3-g09." + code.rawValue }
}

/// A checked Polar Waveglass level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// `Codable`: encoding writes the stored form of the file header; decoding re-checks every rule and throws a
/// ``PolarWaveglassError``. ``decode(_:)`` additionally accepts only canonical bytes.
public struct PolarWaveglassLevel: Codable, Sendable, Hashable {
    /// One angular wave mode of the rim: its term at spoke j is amplitude · C[(petals · j − twist) mod 24].
    ///
    /// Ranges (checked by the level): `petals` 1 … 6, `allowedPetals` sorted, distinct, within 1 … 6 and containing
    /// `petals`; `amplitude` 1 … 4, `allowedAmplitudes` sorted, distinct, within 1 … 4 and containing `amplitude`;
    /// `twist` 0 … 23. Encodes as {allowedAmplitudes, allowedPetals, amplitude, petals, twist, twistAdjustable}.
    /// Cost: O(|allowed|). Deterministic.
    public struct Lens: Codable, Sendable, Hashable {
        /// The start petal count (the angular mode), 1 … 6.
        public let petals: Int
        /// The petal counts the dial cycles over, sorted, distinct, within 1 … 6.
        public let allowedPetals: [Int]
        /// The start amplitude (the radial mode), 1 … 4.
        public let amplitude: Int
        /// The amplitudes the dial cycles over, sorted, distinct, within 1 … 4.
        public let allowedAmplitudes: [Int]
        /// The start twist, 0 … 23: the shift of the cosine argument in 15° steps.
        public let twist: Int
        /// Whether the player may turn the twist dial (a ring of 24).
        public let twistAdjustable: Bool

        /// The lens with the given start values, allowed lists and twist flag, unchecked (levels check it).
        /// Cost: O(|allowed|).
        public init(petals: Int, allowedPetals: [Int], amplitude: Int, allowedAmplitudes: [Int], twist: Int,
                    twistAdjustable: Bool) {
            self.petals = petals
            self.allowedPetals = allowedPetals
            self.amplitude = amplitude
            self.allowedAmplitudes = allowedAmplitudes
            self.twist = twist
            self.twistAdjustable = twistAdjustable
        }

        /// Whether the petal dial turns: more than one allowed petal count. Cost: O(1).
        public var petalsAdjustable: Bool { allowedPetals.count > 1 }
        /// Whether the amplitude dial turns: more than one allowed amplitude. Cost: O(1).
        public var amplitudeAdjustable: Bool { allowedAmplitudes.count > 1 }
        /// Whether any of the three dials turns. Cost: O(1).
        public var isAdjustable: Bool { petalsAdjustable || amplitudeAdjustable || twistAdjustable }
        /// The largest allowed amplitude (the last entry of the sorted list; 0 for an empty list). Cost: O(1).
        public var largestAmplitude: Int { allowedAmplitudes.last ?? 0 }
    }

    /// One gate: the rim must have a crest at spoke `spoke` with a radius in `lo` … `hi` (inclusive).
    ///
    /// Ranges (checked by the level): `spoke` 0 … 23, 1 ≤ `lo` ≤ `hi` ≤ 511. Encodes as {hi, lo, spoke}. Cost: O(1).
    /// Deterministic.
    public struct Gate: Codable, Sendable, Hashable {
        /// The spoke of the gate, 0 … 23 (one every 15°).
        public let spoke: Int
        /// The lowest radius of the window, 1 … hi.
        public let lo: Int
        /// The highest radius of the window, lo … 511.
        public let hi: Int

        /// The gate at `spoke` with window `lo` … `hi`, unchecked (levels check it). Cost: O(1).
        public init(spoke: Int, lo: Int, hi: Int) {
            self.spoke = spoke
            self.lo = lo
            self.hi = hi
        }
    }

    /// One shard: a forbidden radius band `lo` … `hi` (inclusive) in sector `sector`, the rim segment from spoke
    /// `sector` to spoke (sector + 1) mod 24.
    ///
    /// Ranges (checked by the level): `sector` 0 … 23, 1 ≤ `lo` ≤ `hi` ≤ 511. Encodes as {hi, lo, sector}.
    /// Cost: O(1). Deterministic.
    public struct Shard: Codable, Sendable, Hashable {
        /// The sector, 0 … 23: the segment from spoke `sector` to spoke (sector + 1) mod 24.
        public let sector: Int
        /// The lowest radius of the band, 1 … hi.
        public let lo: Int
        /// The highest radius of the band, lo … 511.
        public let hi: Int

        /// The shard in `sector` with band `lo` … `hi`, unchecked (levels check it). Cost: O(1).
        public init(sector: Int, lo: Int, hi: Int) {
            self.sector = sector
            self.lo = lo
            self.hi = hi
        }
    }

    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The spokes of the rim: 24 (one every 15°).
    public static let spokes: Int = 24
    /// The scale of the rim's cosine table: 16.
    public static let tableScale: Int = 16
    /// The most settings a level may have: 1,000,000 (inside `FairnessBudget.maxNodes`).
    public static let maxSettings: Int = 1_000_000
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The base radius range: 1 … 255.
    public static let baseRange: ClosedRange<Int> = 1...255
    /// The lens count range: 1 … 4.
    public static let lensRange: ClosedRange<Int> = 1...4
    /// The petal range: 1 … 6.
    public static let petalRange: ClosedRange<Int> = 1...6
    /// The amplitude range: 1 … 4.
    public static let amplitudeRange: ClosedRange<Int> = 1...4
    /// The gate count range: 1 … 12.
    public static let gateRange: ClosedRange<Int> = 1...12
    /// The most shards: 24.
    public static let maxShards: Int = 24
    /// The radius range of gate windows and shard bands: 1 … 511.
    public static let radiusRange: ClosedRange<Int> = 1...511
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The base radius of the disk, 1 … 255.
    public let base: Int
    /// The lenses, 1 … 4.
    public let lenses: [Lens]
    /// The gates, 1 … 12, in strictly increasing spoke order.
    public let gates: [Gate]
    /// The shards, 0 … 24, distinct.
    public let shards: [Shard]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(lenses · |allowed| + gates + shards²). Deterministic.
    /// - Throws: the first ``PolarWaveglassError`` in that order.
    public init(id: String, base: Int, lenses: [Lens], gates: [Gate], shards: [Shard], budget: Int,
                certifiedImpossible: Bool = false, version: Int = 1) throws(PolarWaveglassError) {
        try Self.check(version: version, id: id, base: base, lenses: lenses, gates: gates, shards: shards,
                       budget: budget, certifiedImpossible: certifiedImpossible)
        self.version = version
        self.id = id
        self.base = base
        self.lenses = lenses
        self.gates = gates
        self.shards = shards
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, base, lenses, gates, shards, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``PolarWaveglassError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw PolarWaveglassError(.version, detail: "version \(version)")
        }
        try self.init(id: try container.decode(String.self, forKey: .id),
                      base: try container.decode(Int.self, forKey: .base),
                      lenses: try container.decode([Lens].self, forKey: .lenses),
                      gates: try container.decode([Gate].self, forKey: .gates),
                      shards: try container.decode([Shard].self, forKey: .shards),
                      budget: try container.decode(Int.self, forKey: .budget),
                      certifiedImpossible: try container.decode(Bool.self, forKey: .certifiedImpossible),
                      version: version)
    }

    /// Every lens's start petals, amplitude and twist, fixed dials included. Cost: O(lenses). Deterministic.
    public var startSetting: PolarSetting {
        var petals: [Int] = []
        var amplitudes: [Int] = []
        var twists: [Int] = []
        for lens in lenses {
            petals.append(lens.petals)
            amplitudes.append(lens.amplitude)
            twists.append(lens.twist)
        }
        return PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }

    /// The number of settings: the product over the lenses of |allowed petals| (when more than one), |allowed
    /// amplitudes| (when more than one) and 24 (when the twist turns); 1 when nothing turns. At most 1,000,000 for a
    /// checked level. Cost: O(lenses). Deterministic.
    public var settingCount: Int {
        Self.settingCount(lenses)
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
    /// - Throws: a ``PolarWaveglassError`` with reason code "r3-g09.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g09.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(PolarWaveglassError) -> PolarWaveglassLevel {
        let level: PolarWaveglassLevel
        do {
            level = try JSONDecoder().decode(PolarWaveglassLevel.self, from: data)
        } catch {
            if let refusal = error as? PolarWaveglassError { throw refusal }
            throw PolarWaveglassError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else { throw PolarWaveglassError(.encoding, detail: "noncanonical") }
        return level
    }

    // MARK: Validation

    /// Every rule of the file header's order.
    private static func check(version: Int, id: String, base: Int, lenses: [Lens], gates: [Gate], shards: [Shard],
                              budget: Int, certifiedImpossible: Bool) throws(PolarWaveglassError) {
        guard version == schemaVersion else { throw PolarWaveglassError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw PolarWaveglassError(.id, detail: "id \(id)")
        }
        guard baseRange.contains(base) else { throw PolarWaveglassError(.base, detail: "base \(base)") }
        guard lensRange.contains(lenses.count) else {
            throw PolarWaveglassError(.lensCount, detail: "lenses \(lenses.count)")
        }
        for index in 0..<lenses.count { try checkLens(lenses[index], index: index) }
        try checkGates(gates)
        try checkShards(shards)
        var reach: Int = 0
        for lens in lenses { reach += tableScale * lens.largestAmplitude }
        guard base - reach >= 1 else {
            throw PolarWaveglassError(.radius, detail: "smallest radius \(base - reach)")
        }
        guard budgetRange.contains(budget) else { throw PolarWaveglassError(.budget, detail: "budget \(budget)") }
        let count: Int = settingCount(lenses)
        guard count <= maxSettings else { throw PolarWaveglassError(.settings, detail: "settings \(count)") }
        if certifiedImpossible {
            var turns: Bool = false
            for lens in lenses where lens.isAdjustable { turns = true }
            guard turns else { throw PolarWaveglassError(.impossibleFlag, detail: "no adjustable dial") }
        }
    }

    /// Refuses, in this order for one lens: start petals outside 1 … 6 ("petals"); a bad allowed petal list
    /// ("allowed"); a start amplitude outside 1 … 4 ("amplitude"); a bad allowed amplitude list ("allowed"); a start
    /// twist outside 0 … 23 ("twist").
    private static func checkLens(_ lens: Lens, index: Int) throws(PolarWaveglassError) {
        guard petalRange.contains(lens.petals) else {
            throw PolarWaveglassError(.petals, detail: "lens \(index) petals \(lens.petals)")
        }
        guard allowedIsValid(lens.allowedPetals, range: petalRange, start: lens.petals) else {
            throw PolarWaveglassError(.allowed, detail: "lens \(index) allowed petals")
        }
        guard amplitudeRange.contains(lens.amplitude) else {
            throw PolarWaveglassError(.amplitude, detail: "lens \(index) amplitude \(lens.amplitude)")
        }
        guard allowedIsValid(lens.allowedAmplitudes, range: amplitudeRange, start: lens.amplitude) else {
            throw PolarWaveglassError(.allowed, detail: "lens \(index) allowed amplitudes")
        }
        guard lens.twist >= 0, lens.twist < spokes else {
            throw PolarWaveglassError(.twist, detail: "lens \(index) twist \(lens.twist)")
        }
    }

    /// Whether `allowed` is strictly increasing, within `range` and contains `start` (so it is not empty).
    private static func allowedIsValid(_ allowed: [Int], range: ClosedRange<Int>, start: Int) -> Bool {
        guard allowed.contains(start) else { return false }
        for value in allowed where !range.contains(value) { return false }
        for position in 1..<allowed.count where allowed[position] <= allowed[position - 1] { return false }
        return true
    }

    /// Refuses a gate count outside 1 … 12 ("gateCount"); then per gate in index order a spoke outside 0 … 23 or not
    /// above the previous spoke ("gateOrder"); then per gate in index order a window breaking 1 ≤ lo ≤ hi ≤ 511
    /// ("window").
    private static func checkGates(_ gates: [Gate]) throws(PolarWaveglassError) {
        guard gateRange.contains(gates.count) else {
            throw PolarWaveglassError(.gateCount, detail: "gates \(gates.count)")
        }
        for index in 0..<gates.count {
            let spoke: Int = gates[index].spoke
            let inRange: Bool = spoke >= 0 && spoke < spokes
            let rising: Bool = index == 0 || spoke > gates[index - 1].spoke
            guard inRange && rising else { throw PolarWaveglassError(.gateOrder, detail: "gate \(index)") }
        }
        for index in 0..<gates.count where !bandIsValid(lo: gates[index].lo, hi: gates[index].hi) {
            throw PolarWaveglassError(.window, detail: "gate \(index)")
        }
    }

    /// Refuses more than 24 shards ("shardCount"); then per shard in index order a sector outside 0 … 23, a band
    /// breaking 1 ≤ lo ≤ hi ≤ 511 or a shard equal to an earlier one ("shard").
    private static func checkShards(_ shards: [Shard]) throws(PolarWaveglassError) {
        guard shards.count <= maxShards else {
            throw PolarWaveglassError(.shardCount, detail: "shards \(shards.count)")
        }
        for index in 0..<shards.count {
            let shard: Shard = shards[index]
            guard shard.sector >= 0, shard.sector < spokes else {
                throw PolarWaveglassError(.shard, detail: "shard \(index) sector \(shard.sector)")
            }
            guard bandIsValid(lo: shard.lo, hi: shard.hi) else {
                throw PolarWaveglassError(.shard, detail: "shard \(index) band")
            }
            for earlier in 0..<index where shards[earlier] == shard {
                throw PolarWaveglassError(.shard, detail: "shard \(index) repeats shard \(earlier)")
            }
        }
    }

    /// Whether 1 ≤ lo ≤ hi ≤ 511.
    private static func bandIsValid(lo: Int, hi: Int) -> Bool {
        radiusRange.contains(lo) && radiusRange.contains(hi) && lo <= hi
    }

    /// The product of the adjustable domains (see ``settingCount``). Each factor is at most 24 and there are at most
    /// 12 factors on checked lens counts, so the product stays below 24¹² < 2⁶³ (no overflow); on unchecked input it
    /// is only called after the lens count check. Cost: O(lenses).
    static func settingCount(_ lenses: [Lens]) -> Int {
        var count: Int = 1
        for lens in lenses {
            if lens.petalsAdjustable { count *= lens.allowedPetals.count }
            if lens.amplitudeAdjustable { count *= lens.allowedAmplitudes.count }
            if lens.twistAdjustable { count *= spokes }
        }
        return count
    }
}

/// A setting of the disk: every lens's petals, amplitude and twist, fixed dials at their start.
///
/// Ranges (for settings of a level): one entry per lens in each list; petals from the lens's allowed petals,
/// amplitudes from its allowed amplitudes, twists 0 … 23. The rim never traps on other values. Encodes as
/// {amplitudes, petals, twists}. Cost: O(lenses). Deterministic.
public struct PolarSetting: Sendable, Hashable, Codable {
    /// One petal count per lens, in lens order.
    public var petals: [Int]
    /// One amplitude per lens, in lens order.
    public var amplitudes: [Int]
    /// One twist per lens, in lens order.
    public var twists: [Int]

    /// The setting of `petals`, `amplitudes` and `twists`, unchecked. Cost: O(lenses).
    public init(petals: [Int], amplitudes: [Int], twists: [Int]) {
        self.petals = petals
        self.amplitudes = amplitudes
        self.twists = twists
    }

    /// The canonical text line for digests: "p=" + the petals joined by "," + ";a=" + the amplitudes joined by ","
    /// + ";t=" + the twists joined by "," (for example "p=3,1;a=1,1;t=9,23"). Cost: O(lenses). Deterministic.
    public var line: String {
        "p=" + CurriculumText.joined(petals) + ";a=" + CurriculumText.joined(amplitudes) + ";t="
            + CurriculumText.joined(twists)
    }
}
