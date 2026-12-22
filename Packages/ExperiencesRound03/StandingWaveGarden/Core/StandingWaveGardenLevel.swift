// StandingWaveGardenLevel — feature R03-G10-01 T-R03G1001-007 (FR-R03G1001-001 … 003, 005; SC-R03G1001-001, 002;
// spec decisions 1, 5, 6, 10, clarifications 3 and 4; data-model.md; contract
// specs/r03-g10-01-domain-rules-normalized-action-cont/contracts/standing-wave-garden-core.md). An immutable, checked
// Standing Wave Garden level: a garden of `width` cells (positions 0 … width) split by movable walls into beds, each
// bed a membrane with a mode (half-waves across it, fixed or adjustable) and an amplitude, the seeds at fixed garden
// positions with their socket windows, the thorns (height bands a seed's rise must not brush), the move budget and the
// `certifiedImpossible` flag of negative fixtures. Also the setting (every wall's position and every bed's mode) and
// the dial (one wall or one bed's mode, with its stable control id).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); width 8 … 96; walls 1 … 4,
// each with allowed positions sorted, distinct, containing the start, within 2 … width − 2, and the first allowed
// position of wall i > 0 at least the last allowed position of wall i − 1 plus 2 (so every bed is at least 2 cells
// long in every setting); beds exactly walls + 1, each with mode 1 … 6, allowed modes sorted, distinct, within 1 … 6
// and containing the start, amplitude 1 … 4; seeds 1 … 12 at positions 1 … width − 1, strictly increasing, windows
// −64 ≤ lo ≤ hi ≤ 64; thorns 0 … 12, each on an existing seed with −64 ≤ lo ≤ hi ≤ 64, no two equal; budget 1 … 60;
// at most 1,000,000 settings (the product of the adjustable dials' list sizes); `certifiedImpossible` only with at
// least one adjustable dial.
//
// Validation order (plan §Fail-closed paths): version, id, width, wallCount, each wall in index order (wall), bedCount,
// each bed in index order (start mode, then allowed modes: mode; then amplitude), seedCount, seedOrder (every seed in
// index order), window (every seed in index order), thornCount, each thorn in index order (seed index, band, distinct
// from every earlier thorn: thorn), budget, settings, impossibleFlag. The first bad value throws a
// ``StandingWaveGardenError`` whose `reasonCode` is "r3-g10." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `beds`, `budget`, `certifiedImpossible`, `id`, `seeds`, `thorns`, `version`, `walls`, `width`; a wall is
// {allowedPositions, position}, a bed {allowedModes, amplitude, mode}, a seed {hi, lo, position}, a thorn {hi, lo,
// seed}. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → "encoding"
// ("unreadable"); a version other than 1 → "version"; a missing or mistyped field → "encoding" ("unreadable"); the
// validation order above; bytes that differ from the canonical encoding of the decoded level (an unknown key,
// whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on Polar Waveglass
// (R03-G09-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct StandingWaveGardenError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 16 load-time codes of data-model.md, then `encoding` for bytes that do not decode or are
    /// not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The width lies outside 8 … 96.
        case width
        /// The wall count lies outside 1 … 4.
        case wallCount
        /// A wall's allowed list is empty, unsorted, repeats, misses the start, leaves 2 … width − 2, or comes closer
        /// than 2 cells to the previous wall's last allowed position.
        case wall
        /// The bed count is not the wall count + 1.
        case bedCount
        /// A bed's start mode lies outside 1 … 6, or its allowed list is unsorted, repeats, leaves 1 … 6 or misses
        /// the start.
        case mode
        /// A bed's amplitude lies outside 1 … 4.
        case amplitude
        /// The seed count lies outside 1 … 12.
        case seedCount
        /// A seed position lies outside 1 … width − 1 or does not exceed the previous seed's position.
        case seedOrder
        /// A seed's socket window breaks −64 ≤ lo ≤ hi ≤ 64.
        case window
        /// More than 12 thorns.
        case thornCount
        /// A thorn names no seed, has a band breaking −64 ≤ lo ≤ hi ≤ 64, or repeats an earlier thorn.
        case thorn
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
    /// A short human-readable account of the refused value (for example "wall 1" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g10." + the code's raw value (for example "r3-g10.window"). Cost: O(1).
    public var reasonCode: String { "r3-g10." + code.rawValue }
}

/// A checked Standing Wave Garden level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// `Codable`: encoding writes the stored form of the file header; decoding re-checks every rule and throws a
/// ``StandingWaveGardenError``. ``decode(_:)`` additionally accepts only canonical bytes.
public struct StandingWaveGardenLevel: Codable, Sendable, Hashable {
    /// One movable wall: a boundary of the two beds beside it, stepped over its sorted allowed positions without wrap.
    ///
    /// Ranges (checked by the level): `allowedPositions` sorted, distinct, within 2 … width − 2 and containing
    /// `position`. Encodes as {allowedPositions, position}. Cost: O(|allowed|). Deterministic.
    public struct Wall: Codable, Sendable, Hashable {
        /// The start position, a garden cell boundary 2 … width − 2.
        public let position: Int
        /// The positions the wall dial steps over, sorted and distinct (no wrap at either end).
        public let allowedPositions: [Int]

        /// The wall at `position` over `allowedPositions`, unchecked (levels check it). Cost: O(|allowed|).
        public init(position: Int, allowedPositions: [Int]) {
            self.position = position
            self.allowedPositions = allowedPositions
        }

        /// Whether the wall dial moves: more than one allowed position. Cost: O(1).
        public var isAdjustable: Bool { allowedPositions.count > 1 }
    }

    /// One bed: a membrane fixed at its two boundaries ringing in mode `mode` (half-waves across it) at amplitude
    /// `amplitude`.
    ///
    /// Ranges (checked by the level): `mode` 1 … 6, `allowedModes` sorted, distinct, within 1 … 6 and containing
    /// `mode`; `amplitude` 1 … 4. Encodes as {allowedModes, amplitude, mode}. Cost: O(|allowed|). Deterministic.
    public struct Bed: Codable, Sendable, Hashable {
        /// The start mode, 1 … 6.
        public let mode: Int
        /// The modes the dial cycles over (a ring), sorted, distinct, within 1 … 6.
        public let allowedModes: [Int]
        /// The amplitude, 1 … 4 (fixed).
        public let amplitude: Int

        /// The bed with start `mode` over `allowedModes` and `amplitude`, unchecked (levels check it).
        /// Cost: O(|allowed|).
        public init(mode: Int, allowedModes: [Int], amplitude: Int) {
            self.mode = mode
            self.allowedModes = allowedModes
            self.amplitude = amplitude
        }

        /// Whether the mode dial turns: more than one allowed mode. Cost: O(1).
        public var isAdjustable: Bool { allowedModes.count > 1 }
    }

    /// One seed: a fixed garden position whose height must end in the socket `lo` … `hi` (inclusive).
    ///
    /// Ranges (checked by the level): `position` 1 … width − 1, strictly above the previous seed's; −64 ≤ `lo` ≤
    /// `hi` ≤ 64. Encodes as {hi, lo, position}. Cost: O(1). Deterministic.
    public struct Seed: Codable, Sendable, Hashable {
        /// The garden position, 1 … width − 1.
        public let position: Int
        /// The lowest height of the socket, −64 … hi.
        public let lo: Int
        /// The highest height of the socket, lo … 64.
        public let hi: Int

        /// The seed at `position` with socket `lo` … `hi`, unchecked (levels check it). Cost: O(1).
        public init(position: Int, lo: Int, hi: Int) {
            self.position = position
            self.lo = lo
            self.hi = hi
        }
    }

    /// One thorn: a height band `lo` … `hi` (inclusive) that seed `seed`'s rise from 0 to its height must not meet.
    ///
    /// Ranges (checked by the level): `seed` an index into the seeds; −64 ≤ `lo` ≤ `hi` ≤ 64. Encodes as {hi, lo,
    /// seed}. Cost: O(1). Deterministic.
    public struct Thorn: Codable, Sendable, Hashable {
        /// The index of the seed whose rise the thorn guards, 0 … seeds − 1.
        public let seed: Int
        /// The lowest height of the band, −64 … hi.
        public let lo: Int
        /// The highest height of the band, lo … 64.
        public let hi: Int

        /// The thorn on seed `seed` with band `lo` … `hi`, unchecked (levels check it). Cost: O(1).
        public init(seed: Int, lo: Int, hi: Int) {
            self.seed = seed
            self.lo = lo
            self.hi = hi
        }
    }

    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The half-turn steps of the sine table: 24 (7.5° each; decision 3).
    public static let halfTurnSteps: Int = 24
    /// The scale of the sine table: 16 (decision 2).
    public static let tableScale: Int = 16
    /// The most settings a level may have: 1,000,000 (inside `FairnessBudget.maxNodes`; decision 10).
    public static let maxSettings: Int = 1_000_000
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The width range in cells: 8 … 96.
    public static let widthRange: ClosedRange<Int> = 8...96
    /// The wall count range: 1 … 4.
    public static let wallRange: ClosedRange<Int> = 1...4
    /// The fewest cells between two walls (and between a wall and an edge): 2.
    public static let minimumBedLength: Int = 2
    /// The mode range: 1 … 6.
    public static let modeRange: ClosedRange<Int> = 1...6
    /// The amplitude range: 1 … 4.
    public static let amplitudeRange: ClosedRange<Int> = 1...4
    /// The seed count range: 1 … 12.
    public static let seedRange: ClosedRange<Int> = 1...12
    /// The most thorns: 12.
    public static let maxThorns: Int = 12
    /// The height range of socket windows and thorn bands: −64 … 64.
    public static let heightRange: ClosedRange<Int> = -64...64
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The garden width in cells, 8 … 96 (positions 0 … width; the edges are fixed).
    public let width: Int
    /// The walls, 1 … 4, left to right.
    public let walls: [Wall]
    /// The beds, walls + 1, left to right (bed i lies between wall i − 1 or the left edge and wall i or the
    /// right edge).
    public let beds: [Bed]
    /// The seeds, 1 … 12, in strictly increasing position order.
    public let seeds: [Seed]
    /// The thorns, 0 … 12, distinct.
    public let thorns: [Thorn]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(walls · |allowed| + beds · |allowed| + seeds + thorns²). Deterministic.
    /// - Throws: the first ``StandingWaveGardenError`` in that order.
    public init(version: Int = 1, id: String, width: Int, walls: [Wall], beds: [Bed], seeds: [Seed],
                thorns: [Thorn] = [], budget: Int, certifiedImpossible: Bool = false)
        throws(StandingWaveGardenError) {
        try Self.check(version: version, id: id, width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns,
                       budget: budget, certifiedImpossible: certifiedImpossible)
        self.version = version
        self.id = id
        self.width = width
        self.walls = walls
        self.beds = beds
        self.seeds = seeds
        self.thorns = thorns
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, width, walls, beds, seeds, thorns, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``StandingWaveGardenError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw StandingWaveGardenError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      width: try container.decode(Int.self, forKey: .width),
                      walls: try container.decode([Wall].self, forKey: .walls),
                      beds: try container.decode([Bed].self, forKey: .beds),
                      seeds: try container.decode([Seed].self, forKey: .seeds),
                      thorns: try container.decode([Thorn].self, forKey: .thorns),
                      budget: try container.decode(Int.self, forKey: .budget),
                      certifiedImpossible: try container.decode(Bool.self, forKey: .certifiedImpossible))
    }

    /// Every wall's start position and every bed's start mode, fixed dials included. Cost: O(walls + beds).
    /// Deterministic.
    public var startSetting: GardenSetting {
        var positions: [Int] = []
        for wall in walls { positions.append(wall.position) }
        var modes: [Int] = []
        for bed in beds { modes.append(bed.mode) }
        return GardenSetting(walls: positions, modes: modes)
    }

    /// The number of settings: the product over the walls and beds of the allowed list's size where it holds more
    /// than one entry; 1 when nothing moves. At most 1,000,000 for a checked level. Cost: O(walls + beds).
    /// Deterministic.
    public var settingCount: Int {
        Self.settingCount(walls: walls, beds: beds)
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
    /// - Throws: a ``StandingWaveGardenError`` with reason code "r3-g10.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g10.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(StandingWaveGardenError) -> StandingWaveGardenLevel {
        let level: StandingWaveGardenLevel
        do {
            level = try JSONDecoder().decode(StandingWaveGardenLevel.self, from: data)
        } catch {
            if let refusal = error as? StandingWaveGardenError { throw refusal }
            throw StandingWaveGardenError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw StandingWaveGardenError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Validation

    /// Every rule of the file header's order.
    private static func check(version: Int, id: String, width: Int, walls: [Wall], beds: [Bed], seeds: [Seed],
                              thorns: [Thorn], budget: Int,
                              certifiedImpossible: Bool) throws(StandingWaveGardenError) {
        guard version == schemaVersion else { throw StandingWaveGardenError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw StandingWaveGardenError(.id, detail: "id \(id)")
        }
        guard widthRange.contains(width) else { throw StandingWaveGardenError(.width, detail: "width \(width)") }
        guard wallRange.contains(walls.count) else {
            throw StandingWaveGardenError(.wallCount, detail: "walls \(walls.count)")
        }
        for index in 0..<walls.count {
            let previousLast: Int? = index == 0 ? nil : walls[index - 1].allowedPositions.last
            try checkWall(walls[index], index: index, width: width, previousLast: previousLast)
        }
        guard beds.count == walls.count + 1 else {
            throw StandingWaveGardenError(.bedCount, detail: "beds \(beds.count) for walls \(walls.count)")
        }
        for index in 0..<beds.count { try checkBed(beds[index], index: index) }
        try checkSeeds(seeds, width: width)
        try checkThorns(thorns, seedCount: seeds.count)
        guard budgetRange.contains(budget) else { throw StandingWaveGardenError(.budget, detail: "budget \(budget)") }
        let count: Int = settingCount(walls: walls, beds: beds)
        guard count <= maxSettings else { throw StandingWaveGardenError(.settings, detail: "settings \(count)") }
        if certifiedImpossible {
            var moves: Bool = false
            for wall in walls where wall.isAdjustable { moves = true }
            for bed in beds where bed.isAdjustable { moves = true }
            guard moves else { throw StandingWaveGardenError(.impossibleFlag, detail: "no adjustable dial") }
        }
    }

    /// Refuses ("wall") an allowed list that is empty, not strictly increasing, misses the start, has an entry
    /// outside 2 … width − 2, or whose first entry is below `previousLast` + 2.
    private static func checkWall(_ wall: Wall, index: Int, width: Int,
                                  previousLast: Int?) throws(StandingWaveGardenError) {
        let allowed: [Int] = wall.allowedPositions
        guard allowed.contains(wall.position) else {
            throw StandingWaveGardenError(.wall, detail: "wall \(index) allowed positions miss \(wall.position)")
        }
        guard isStrictlyIncreasing(allowed) else {
            throw StandingWaveGardenError(.wall, detail: "wall \(index) allowed positions unsorted or repeated")
        }
        let range: ClosedRange<Int> = minimumBedLength...(width - minimumBedLength)
        for value in allowed where !range.contains(value) {
            throw StandingWaveGardenError(.wall, detail: "wall \(index) position \(value) outside \(range)")
        }
        if let last = previousLast, let first = allowed.first, first < last + minimumBedLength {
            throw StandingWaveGardenError(.wall, detail: "wall \(index) within 1 cell of wall \(index - 1)")
        }
    }

    /// Refuses, in this order for one bed: a start mode outside 1 … 6 or a bad allowed mode list ("mode"); an
    /// amplitude outside 1 … 4 ("amplitude").
    private static func checkBed(_ bed: Bed, index: Int) throws(StandingWaveGardenError) {
        guard modeRange.contains(bed.mode) else {
            throw StandingWaveGardenError(.mode, detail: "bed \(index) mode \(bed.mode)")
        }
        var listValid: Bool = bed.allowedModes.contains(bed.mode) && isStrictlyIncreasing(bed.allowedModes)
        for value in bed.allowedModes where !modeRange.contains(value) { listValid = false }
        guard listValid else { throw StandingWaveGardenError(.mode, detail: "bed \(index) allowed modes") }
        guard amplitudeRange.contains(bed.amplitude) else {
            throw StandingWaveGardenError(.amplitude, detail: "bed \(index) amplitude \(bed.amplitude)")
        }
    }

    /// Refuses a seed count outside 1 … 12 ("seedCount"); then per seed in index order a position outside
    /// 1 … width − 1 or not above the previous position ("seedOrder"); then per seed in index order a window breaking
    /// −64 ≤ lo ≤ hi ≤ 64 ("window").
    private static func checkSeeds(_ seeds: [Seed], width: Int) throws(StandingWaveGardenError) {
        guard seedRange.contains(seeds.count) else {
            throw StandingWaveGardenError(.seedCount, detail: "seeds \(seeds.count)")
        }
        for index in 0..<seeds.count {
            let position: Int = seeds[index].position
            let inside: Bool = position >= 1 && position <= width - 1
            let rising: Bool = index == 0 || position > seeds[index - 1].position
            guard inside && rising else { throw StandingWaveGardenError(.seedOrder, detail: "seed \(index)") }
        }
        for index in 0..<seeds.count where !bandIsValid(lo: seeds[index].lo, hi: seeds[index].hi) {
            throw StandingWaveGardenError(.window, detail: "seed \(index)")
        }
    }

    /// Refuses more than 12 thorns ("thornCount"); then per thorn in index order a seed index outside the seeds, a
    /// band breaking −64 ≤ lo ≤ hi ≤ 64 or a thorn equal to an earlier one ("thorn").
    private static func checkThorns(_ thorns: [Thorn], seedCount: Int) throws(StandingWaveGardenError) {
        guard thorns.count <= maxThorns else {
            throw StandingWaveGardenError(.thornCount, detail: "thorns \(thorns.count)")
        }
        for index in 0..<thorns.count {
            let thorn: Thorn = thorns[index]
            guard thorn.seed >= 0, thorn.seed < seedCount else {
                throw StandingWaveGardenError(.thorn, detail: "thorn \(index) seed \(thorn.seed)")
            }
            guard bandIsValid(lo: thorn.lo, hi: thorn.hi) else {
                throw StandingWaveGardenError(.thorn, detail: "thorn \(index) band")
            }
            for earlier in 0..<index where thorns[earlier] == thorn {
                throw StandingWaveGardenError(.thorn, detail: "thorn \(index) repeats thorn \(earlier)")
            }
        }
    }

    /// Whether `values` is strictly increasing (so sorted and distinct); true for zero or one value.
    private static func isStrictlyIncreasing(_ values: [Int]) -> Bool {
        for position in 1..<max(values.count, 1) where values[position] <= values[position - 1] { return false }
        return true
    }

    /// Whether −64 ≤ lo ≤ hi ≤ 64.
    private static func bandIsValid(lo: Int, hi: Int) -> Bool {
        heightRange.contains(lo) && heightRange.contains(hi) && lo <= hi
    }

    /// The product of the adjustable list sizes (see ``settingCount``). Called after the wall and bed checks: at most
    /// 4 wall lists of at most 93 entries and 5 mode lists of at most 6 entries, so the product stays below
    /// 93⁴ · 6⁵ < 2⁶³ (no overflow). Cost: O(walls + beds).
    static func settingCount(walls: [Wall], beds: [Bed]) -> Int {
        var count: Int = 1
        for wall in walls where wall.isAdjustable { count *= wall.allowedPositions.count }
        for bed in beds where bed.isAdjustable { count *= bed.allowedModes.count }
        return count
    }
}

/// A setting of the garden: every wall's position and every bed's mode, fixed dials at their start.
///
/// Ranges (for settings of a level): one position per wall from its allowed list and one mode per bed from its
/// allowed list. The field never traps on other values. Encodes as {modes, walls}. Cost: O(walls + beds).
/// Deterministic.
public struct GardenSetting: Sendable, Hashable, Codable {
    /// One position per wall, in wall order (positions, not list indices).
    public var walls: [Int]
    /// One mode per bed, in bed order (modes, not list indices).
    public var modes: [Int]

    /// The setting of wall positions `walls` and bed modes `modes`, unchecked. Cost: O(walls + beds).
    public init(walls: [Int], modes: [Int]) {
        self.walls = walls
        self.modes = modes
    }

    /// The canonical text line for digests: "w=" + the wall positions joined by "," + ";m=" + the modes joined by ","
    /// (for example "w=8,16;m=1,1,1"). Cost: O(walls + beds). Deterministic.
    public var line: String {
        "w=" + CurriculumText.joined(walls) + ";m=" + CurriculumText.joined(modes)
    }
}

/// One dial of the garden: a bed's mode or a wall's position, a search variable and a control of the play.
///
/// Garden order (clarification 3) is `bed0.mode`, `wall0.position`, `bed1.mode`, `wall1.position`, …, the last bed's
/// mode. Cost: O(1). Deterministic.
public enum GardenDial: Sendable, Hashable, Codable {
    /// The mode dial of bed `bed` (a ring over its allowed modes).
    case mode(bed: Int)
    /// The position dial of wall `index` (its allowed positions, stopping at both ends).
    case wall(index: Int)

    /// The stable control id "bed<j>.mode" or "wall<i>.position". Cost: O(1). Deterministic.
    public var controlID: String {
        switch self {
        case let .mode(bed): return "bed\(bed).mode"
        case let .wall(index): return "wall\(index).position"
        }
    }

    /// The dial named by a control id "bed<j>.mode" or "wall<i>.position", the index a canonical decimal (no sign, no
    /// leading zero except "0"); nil otherwise (for example "wall-1.position", "wall01.position", "bed0.colour" or
    /// "bed0.position"). Whether bed j or wall i exists is the level's question. Cost: O(|id|). Deterministic.
    public init?(controlID: String) {
        if let index = Self.index(controlID, prefix: "bed", suffix: ".mode") {
            self = .mode(bed: index)
        } else if let index = Self.index(controlID, prefix: "wall", suffix: ".position") {
            self = .wall(index: index)
        } else {
            return nil
        }
    }

    /// The canonical integer between `prefix` and `suffix` of `text`, or nil.
    private static func index(_ text: String, prefix: String, suffix: String) -> Int? {
        guard text.hasPrefix(prefix), text.hasSuffix(suffix), text.count > prefix.count + suffix.count else {
            return nil
        }
        let start: String.Index = text.index(text.startIndex, offsetBy: prefix.count)
        let end: String.Index = text.index(text.endIndex, offsetBy: -suffix.count)
        return CurriculumText.canonicalInteger(text[start..<end])
    }
}
