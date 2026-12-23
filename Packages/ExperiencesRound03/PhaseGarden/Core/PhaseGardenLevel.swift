// PhaseGardenLevel — feature R03-G21-01 T-R03G2101-005 (FR-R03G2101-001 … 003; SC-R03G2101-001, 002; data-model.md;
// contract specs/r03-g21-01-domain-rules-normalized-action-cont/contracts/phase-garden-core.md). An immutable, checked
// Phase Garden level: 2 … 4 flowers (each a cycle of 3 … 12 ticks, a start phase below its cycle and a stamina of
// 0 … 6 lone blooms), 0 … 12 pollen links (from, to, nudge 1 … 3; sorted, no repeated pair, no self link), the loop
// length (2 … 8 slots), the start gust loop (one value per slot: 0 calm, k a gust on flower k − 1), the locked slots
// (their gusts never change), the hold (0 … 6), the horizon (1 … 120 ticks), the edit budget (1 … 40) and the
// `certifiedImpossible` flag of negative fixtures; plus ``GustLoop`` (the puzzle state) and ``GustEdit`` (the puzzle's
// move).
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``PhaseGardenError`` whose `reasonCode` is "r3-g21." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "periods 2 … 4 entries" (`flowers`), "each 3 … 12" (`periods`);
// "phases one per flower, each 0 … period − 1" (`phases`); "stamina one per flower, each 0 … 6" (`stamina`); "0 … 12
// links, equal lengths, flowers, from ≠ to, nudge 1 … 3, sorted by (from, to, nudge), no (from, to) pair twice"
// (`links`); "loop 2 … 8" (`loop`); "gusts exactly loop values, each 0 … n" (`gusts`); "locked sorted, distinct, every
// slot 0 ..< loop, at most loop − 1 entries" (`locked`); "hold 0 … 6" (`hold`); "horizon 1 … 120" (`horizon`); "budget
// 1 … 40" (`budget`); "the start loop not synced" (`startSolved`, judged by
// ``PhaseGardenRun/physicalJudge(_:_:)``, the single source of the judgement). `certifiedImpossible` is not checked at
// load (the level pipeline certifies it, R03-G21-02 … 03).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `gusts`, `hold`, `horizon`, `id`, `linkFrom`, `linkNudge`, `linkTo`, `locked`,
// `loop`, `periods`, `phases`, `stamina`, `version`; every list a flat integer array. The fingerprint is
// `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version
// other than 1 → "version"; a missing or mistyped field → "encoding" ("unreadable"); the validation order above; bytes
// that differ from the canonical encoding of the decoded level (an unknown key, whitespace, another key order or line
// ending) → "encoding" ("noncanonical"). Modelled on Time-Lock Labyrinth (R03-G20-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct PhaseGardenError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 14 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// Fewer than 2 or more than 4 flowers (entries of `periods`).
        case flowers
        /// A cycle (period) outside 3 … 12.
        case periods
        /// Not one start phase per flower, or a phase outside 0 … period − 1.
        case phases
        /// Not one stamina per flower, or a stamina outside 0 … 6.
        case stamina
        /// More than 12 links, link lists of unequal length, an end that is no flower, a self link, a nudge outside
        /// 1 … 3, links not sorted by (from, to, nudge), or a (from, to) pair twice.
        case links
        /// The loop length lies outside 2 … 8.
        case loop
        /// Not exactly `loop` gust values, or a value outside 0 … n.
        case gusts
        /// The locked list is unsorted, repeats, names no slot, or locks every slot.
        case locked
        /// The hold lies outside 0 … 6.
        case hold
        /// The horizon lies outside 1 … 120.
        case horizon
        /// The budget lies outside 1 … 40.
        case budget
        /// The start loop already syncs the garden.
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

    /// The stable reason code "r3-g21." + the code's raw value (for example "r3-g21.links"). Cost: O(1).
    public var reasonCode: String { "r3-g21." + code.rawValue }
}

/// The gust loop, the puzzle state: one value per loop slot, 0 for calm or k for a gust on flower k − 1 during every
/// step from tick t to t + 1 with t mod loop equal to that slot.
///
/// Range (for a loop of a level): exactly `loop` values, each 0 … n; a locked slot keeps its stored value. The
/// initializer does not check its values; the run never traps on other values (contract §Malformed loops). Encodes as
/// {"values": […]}. Cost: O(slots). Deterministic.
public struct GustLoop: Sendable, Hashable, Codable {
    /// The gust of every slot: 0 calm, k a gust on flower k − 1.
    public let values: [Int]

    /// The loop of `values`, unchecked. Cost: O(1).
    public init(values: [Int]) {
        self.values = values
    }

    /// The gust of the step from tick `tick`: `values[RingTurns.wrapped(tick, count: values.count)]`; 0 for an empty
    /// loop. Negative ticks wrap onto the ring as well.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public func gust(atTick tick: Int) -> Int {
        guard !values.isEmpty else { return 0 }
        return values[RingTurns.wrapped(tick, count: values.count)]
    }

    /// The canonical text line for digests: the values written one after the other in decimal (for example "020202");
    /// "" for an empty loop. Cost: O(slots). Deterministic.
    public var line: String {
        var text: String = ""
        for value in values { text += String(value) }
        return text
    }
}

/// One move of the puzzle: slot `slot` of the loop is set to `value` (0 calm, k a gust on flower k − 1).
///
/// Synthesized `Codable` ({"slot": …, "value": …}). Cost: O(1). Deterministic.
public struct GustEdit: Sendable, Hashable, Codable {
    /// The loop slot.
    public let slot: Int
    /// The new gust value of the slot.
    public let value: Int

    /// The edit of `slot` to `value`, unchecked. Cost: O(1).
    public init(slot: Int, value: Int) {
        self.slot = slot
        self.value = value
    }
}

/// A checked Phase Garden level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Flowers, links and slots are indexed in stored order. `Codable`: encoding writes the stored form of the file
/// header; decoding re-checks every rule and throws a ``PhaseGardenError``. ``decode(_:)`` additionally accepts only
/// canonical bytes.
public struct PhaseGardenLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The fewest flowers: 2.
    public static let minFlowers: Int = 2
    /// The most flowers: 4.
    public static let maxFlowers: Int = 4
    /// The shortest cycle: 3 ticks.
    public static let minPeriod: Int = 3
    /// The longest cycle: 12 ticks.
    public static let maxPeriod: Int = 12
    /// The largest stamina: 6 lone blooms.
    public static let maxStamina: Int = 6
    /// The most pollen links: 12.
    public static let maxLinks: Int = 12
    /// The largest nudge of a link: 3.
    public static let maxNudge: Int = 3
    /// The shortest loop: 2 slots.
    public static let minLoop: Int = 2
    /// The longest loop: 8 slots.
    public static let maxLoop: Int = 8
    /// The longest hold: 6 ticks.
    public static let maxHold: Int = 6
    /// The longest horizon: 120 ticks.
    public static let maxHorizon: Int = 120
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most loops the judgement digest walks: 4,096 (the certified fixture has exactly 4,096).
    public static let digestLimit: Int = 4_096
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The cycle of every flower, 3 … 12 ticks; 2 … 4 flowers.
    public let periods: [Int]
    /// The start phase of every flower, 0 … its cycle − 1.
    public let phases: [Int]
    /// The stamina of every flower: the lone blooms it survives, 0 … 6.
    public let stamina: [Int]
    /// The source flower of every pollen link (links sorted by (from, to, nudge)).
    public let linkFrom: [Int]
    /// The target flower of every pollen link, never its source.
    public let linkTo: [Int]
    /// The nudge of every pollen link, 1 … 3: the phase it adds to an unbloomed target when its source blooms.
    public let linkNudge: [Int]
    /// The loop length, 2 … 8 slots.
    public let loop: Int
    /// The start gust loop: exactly `loop` values, each 0 (calm) or k (a gust on flower k − 1).
    public let gusts: [Int]
    /// The locked slots, sorted and distinct, at most loop − 1; their gusts stay the stored ones.
    public let locked: [Int]
    /// The hold, 0 … 6: the ticks after the common bloom without a wilt that complete the sync.
    public let hold: Int
    /// The horizon, 1 … 120: the run covers ticks 0 … horizon.
    public let horizon: Int
    /// The edit budget, 1 … 40: one edit per changed slot.
    public let budget: Int
    /// True only in negative fixtures: no loop syncs the garden, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(flowers + links + loop²) for the checks (at most 4 flowers, 12 links and 8 slots) plus one physical
    /// judgement of the start (at most 120 ticks of 4 growth steps, 4 blooms and 12 pushes). Deterministic.
    /// - Throws: the first ``PhaseGardenError`` in that order.
    public init(version: Int = PhaseGardenLevel.schemaVersion, id: String, periods: [Int], phases: [Int],
                stamina: [Int], linkFrom: [Int], linkTo: [Int], linkNudge: [Int], loop: Int, gusts: [Int],
                locked: [Int] = [], hold: Int, horizon: Int, budget: Int,
                certifiedImpossible: Bool = false) throws(PhaseGardenError) {
        guard version == Self.schemaVersion else { throw PhaseGardenError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else {
            throw PhaseGardenError(.id, detail: "id \(id)")
        }
        try Self.checkFlowers(periods: periods, phases: phases, stamina: stamina)
        try Self.checkLinks(flowers: periods.count, from: linkFrom, to: linkTo, nudge: linkNudge)
        guard loop >= Self.minLoop, loop <= Self.maxLoop else { throw PhaseGardenError(.loop, detail: "loop \(loop)") }
        try Self.checkSlots(flowers: periods.count, loop: loop, gusts: gusts, locked: locked)
        guard hold >= 0, hold <= Self.maxHold else { throw PhaseGardenError(.hold, detail: "hold \(hold)") }
        guard horizon >= 1, horizon <= Self.maxHorizon else {
            throw PhaseGardenError(.horizon, detail: "horizon \(horizon)")
        }
        guard budget >= 1, budget <= Self.maxBudget else {
            throw PhaseGardenError(.budget, detail: "budget \(budget)")
        }
        self.version = version
        self.id = id
        self.periods = periods
        self.phases = phases
        self.stamina = stamina
        self.linkFrom = linkFrom
        self.linkTo = linkTo
        self.linkNudge = linkNudge
        self.loop = loop
        self.gusts = gusts
        self.locked = locked
        self.hold = hold
        self.horizon = horizon
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        let start: GustLoop = startGusts
        if case let .synced(tick) = PhaseGardenRun.physicalJudge(self, start) {
            throw PhaseGardenError(.startSolved, detail: "start " + start.line + " synced at tick \(tick)")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, periods, phases, stamina, linkFrom, linkTo, linkNudge, loop, gusts, locked, hold, horizon,
             budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``PhaseGardenError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else { throw PhaseGardenError(.version, detail: "version \(version)") }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      periods: try container.decode([Int].self, forKey: .periods),
                      phases: try container.decode([Int].self, forKey: .phases),
                      stamina: try container.decode([Int].self, forKey: .stamina),
                      linkFrom: try container.decode([Int].self, forKey: .linkFrom),
                      linkTo: try container.decode([Int].self, forKey: .linkTo),
                      linkNudge: try container.decode([Int].self, forKey: .linkNudge),
                      loop: try container.decode(Int.self, forKey: .loop),
                      gusts: try container.decode([Int].self, forKey: .gusts),
                      locked: try container.decode([Int].self, forKey: .locked),
                      hold: try container.decode(Int.self, forKey: .hold),
                      horizon: try container.decode(Int.self, forKey: .horizon),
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
    /// - Throws: a ``PhaseGardenError`` with reason code "r3-g21.encoding" (detail "unreadable" or "noncanonical"),
    ///   "r3-g21.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(PhaseGardenError) -> PhaseGardenLevel {
        let level: PhaseGardenLevel
        do {
            level = try JSONDecoder().decode(PhaseGardenLevel.self, from: data)
        } catch {
            if let refusal = error as? PhaseGardenError { throw refusal }
            throw PhaseGardenError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else { throw PhaseGardenError(.encoding, detail: "noncanonical") }
        return level
    }

    // MARK: Derived values

    /// The number of flowers n, 2 … 4 for a checked level. Cost: O(1).
    public var flowerCount: Int {
        periods.count
    }

    /// The number of pollen links, 0 … 12 for a checked level. Cost: O(1).
    public var linkCount: Int {
        linkFrom.count
    }

    /// The free slots: loop slots that are not locked, ascending (1 … 8 of them for a checked level).
    /// Cost: O(loop · locked). Deterministic.
    public var freeSlots: [Int] {
        var result: [Int] = []
        for slot in 0..<max(loop, 0) where !locked.contains(slot) { result.append(slot) }
        return result
    }

    /// The start loop: the stored ``gusts``. Cost: O(loop).
    public var startGusts: GustLoop {
        GustLoop(values: gusts)
    }

    // MARK: Validation

    /// Refuses the flower count ("flowers"), every cycle ("periods"), the start phases ("phases") and the stamina
    /// ("stamina"), in that order.
    private static func checkFlowers(periods: [Int], phases: [Int], stamina: [Int]) throws(PhaseGardenError) {
        let count: Int = periods.count
        guard count >= minFlowers, count <= maxFlowers else {
            throw PhaseGardenError(.flowers, detail: "flowers \(count)")
        }
        for flower in 0..<count where periods[flower] < minPeriod || periods[flower] > maxPeriod {
            throw PhaseGardenError(.periods, detail: "f\(flower) period \(periods[flower])")
        }
        guard phases.count == count else {
            throw PhaseGardenError(.phases, detail: "phases \(phases.count) for flowers \(count)")
        }
        for flower in 0..<count where phases[flower] < 0 || phases[flower] >= periods[flower] {
            throw PhaseGardenError(.phases, detail: "f\(flower) phase \(phases[flower]) for period \(periods[flower])")
        }
        guard stamina.count == count else {
            throw PhaseGardenError(.stamina, detail: "stamina \(stamina.count) for flowers \(count)")
        }
        for flower in 0..<count where stamina[flower] < 0 || stamina[flower] > maxStamina {
            throw PhaseGardenError(.stamina, detail: "f\(flower) stamina \(stamina[flower])")
        }
    }

    /// Refuses the links ("links"): more than 12, lists of unequal length, an end outside the flowers, a self link, a
    /// nudge outside 1 … 3, an entry not after the one before in (from, to, nudge) order, a repeated (from, to) pair.
    private static func checkLinks(flowers: Int, from: [Int], to: [Int], nudge: [Int]) throws(PhaseGardenError) {
        let count: Int = from.count
        guard count <= maxLinks else { throw PhaseGardenError(.links, detail: "links \(count)") }
        guard to.count == count, nudge.count == count else {
            throw PhaseGardenError(.links, detail: "link lists \(count)/\(to.count)/\(nudge.count)")
        }
        for link in 0..<count {
            guard from[link] >= 0, from[link] < flowers, to[link] >= 0, to[link] < flowers else {
                throw PhaseGardenError(.links, detail: "link \(link) \(from[link])>\(to[link]) names no flower")
            }
            guard from[link] != to[link] else {
                throw PhaseGardenError(.links, detail: "link \(link) is a self link on f\(from[link])")
            }
            guard nudge[link] >= 1, nudge[link] <= maxNudge else {
                throw PhaseGardenError(.links, detail: "link \(link) nudge \(nudge[link])")
            }
        }
        for link in 1..<max(count, 1) {
            let samePair: Bool = from[link] == from[link - 1] && to[link] == to[link - 1]
            guard !samePair else {
                throw PhaseGardenError(.links, detail: "link pair \(from[link])>\(to[link]) repeats")
            }
            let after: Bool = from[link] > from[link - 1] || (from[link] == from[link - 1] && to[link] > to[link - 1])
            guard after else { throw PhaseGardenError(.links, detail: "link order at \(link)") }
        }
    }

    /// Refuses the gust loop ("gusts") and the locked list ("locked"), in that order.
    private static func checkSlots(flowers: Int, loop: Int, gusts: [Int],
                                   locked: [Int]) throws(PhaseGardenError) {
        guard gusts.count == loop else {
            throw PhaseGardenError(.gusts, detail: "gusts \(gusts.count) for loop \(loop)")
        }
        for slot in 0..<loop where gusts[slot] < 0 || gusts[slot] > flowers {
            throw PhaseGardenError(.gusts, detail: "s\(slot) gust \(gusts[slot])")
        }
        for position in 1..<max(locked.count, 1) where locked[position] <= locked[position - 1] {
            throw PhaseGardenError(.locked, detail: "locked order")
        }
        for slot in locked where slot < 0 || slot >= loop {
            throw PhaseGardenError(.locked, detail: "locked \(slot) is not a slot")
        }
        guard locked.count < loop else { throw PhaseGardenError(.locked, detail: "every slot locked") }
    }
}
