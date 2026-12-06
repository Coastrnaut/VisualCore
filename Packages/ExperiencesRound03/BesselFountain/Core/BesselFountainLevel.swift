// BesselFountainLevel — feature R03-G07-01 T-R03G0701-007 (FR-R03G0701-001 … 003, 005; SC-R03G0701-001, 002;
// research D4; analysis A1; contract specs/r03-g07-01-domain-rules-normalized-action-cont/contracts/
// bessel-fountain-core.md). An immutable, checked Bessel Fountain level: a round basin of R + 1 rings (ring 0 the jet,
// ring R the rim) driven by 1 … 4 slots, each a radial drum mode of the shared table (`DrumModes`) at a signed level,
// the crowns the crest profile must pass, the lids it must stay below, the pump, the move budget and the hold (6).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters (`CurriculumText.isSlug`); rings R 8, 12 or 16; limit L
// 1 … 3; pump P 1 … 12; slots 1 … 4, each of kind fixed, amplitude or full, with modes strictly increasing in 1 … 5
// (exactly 1 for fixed and amplitude, 2 … 5 for full), a start mode in its list and a start level in −L … L; at least
// one slot not fixed; Σ |start level| ≤ P over every slot; crowns 1 … R + 1, ring 0 … R, low and high in
// −12,288 … 12,288 with low ≤ high, sorted by ring, one per ring; lids 0 … 8, first and last in 0 … R with
// first ≤ last, ceiling in −12,288 … 12,288, sorted by first, then last; no crown on ring R excluding 0 and no lid over
// ring R with a ceiling ≤ 0 (every mode is 0 at the rim); at most 1,000,000 settings of the adjustable slots (the
// product of |modes| · (2L + 1)); budget 1 … 60; hold 6; the start must not already raise the fountain.
//
// Validation order (plan §Fail-closed): schema, id, rings, limit, pump, slot count, each slot in order (kind, modes
// count, modes range, modes order, start mode, start level), at least one adjustable slot, the start pump, crowns
// (count, then per crown ring, range, low ≤ high, order, one per ring), lids (count, then per lid rings, first ≤ last,
// ceiling range, order), the rim (crowns first, then lids), settings, budget, hold, the start not already risen. The
// first bad value throws a ``BesselFountainError`` whose `reasonCode` is "r3-g07." + its field.
//
// Stored form: JSON schema 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `crowns`, `hold`, `id`, `lids`, `limit`, `pump`, `rings`, `schema`, `slots`; a
// slot is {kind, level, mode, modes} with the kind's raw name, a crown {high, low, ring}, a lid {ceiling, first, last}.
// The fingerprint is `StableHash.sha256Hex` of exactly those bytes (analysis A1). Decode order: unreadable JSON →
// `encoding("unreadable")`; schema other than 1 → `schema(n)`; a missing or mistyped field → `encoding("unreadable")`;
// then the validation order above, where an unknown kind is `slot(index, "kind")`; bytes that differ from the canonical
// encoding of the decoded level (an unknown key, whitespace, another key order or line ending) →
// `encoding("noncanonical")`. Modelled on Gradient Locksmith (R03-G06-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The kind of one slot: an emitter whose dials never turn, one whose level dial turns, or one whose mode and level
/// dials both turn.
///
/// Stored by its raw name. Cost: O(1). Deterministic.
public enum SlotKind: String, Sendable, Codable, CaseIterable {
    /// Neither dial turns: its one mode and its level never change (its heights and pump draw still count).
    case fixed
    /// Its one mode is fixed; only its level dial turns by ±1 within −L … L.
    case amplitude
    /// Its mode dial cycles over 2 … 5 allowed modes (wrapping at both ends) and its level dial turns.
    case full
}

/// One slot (emitter) of the basin: its kind, its allowed drum modes and its starting mode and level.
///
/// Ranges (checked by the level): `modes` strictly increasing in 1 … 5, exactly 1 entry for fixed and amplitude slots
/// and 2 … 5 for full slots; `mode` one of `modes`; `level` in −L … L. Encodes as {kind, level, mode, modes} with the
/// kind's raw name. Cost: O(|modes|). Deterministic.
public struct FountainSlot: Sendable, Equatable, Codable {
    /// The slot's kind.
    public let kind: SlotKind
    /// The allowed drum modes, strictly increasing in 1 … 5 (the mode dial's ring).
    public let modes: [Int]
    /// The starting mode, one of `modes`.
    public let mode: Int
    /// The starting signed level, −L … L (a negative level is the same mode in opposite phase).
    public let level: Int

    /// The slot of `kind` with the allowed `modes`, starting at `mode` and `level`, unchecked (levels check it).
    /// Cost: O(|modes|).
    public init(kind: SlotKind, modes: [Int], mode: Int, level: Int) {
        self.kind = kind
        self.modes = modes
        self.mode = mode
        self.level = level
    }
}

/// One crown: a glowing hoop over ring `ring` that the crest profile must pass, low ≤ h(ring) ≤ high.
///
/// Ranges (checked by the level): `ring` 0 … R; `low` and `high` in −12,288 … 12,288 with low ≤ high. Encodes as
/// {high, low, ring}. Cost: O(1). Deterministic.
public struct FountainCrown: Sendable, Equatable, Codable {
    /// The ring the crown sits over, 0 (the jet) … R (the rim).
    public let ring: Int
    /// The lowest passing height, in table units.
    public let low: Int
    /// The highest passing height, in table units.
    public let high: Int

    /// The crown over `ring` passing `low` … `high`, unchecked (levels check it). Cost: O(1).
    public init(ring: Int, low: Int, high: Int) {
        self.ring = ring
        self.low = low
        self.high = high
    }

    /// Whether `height` lies in `low` … `high` (both ends included). Cost: O(1). Deterministic.
    public func passes(_ height: Int) -> Bool {
        height >= low && height <= high
    }
}

/// One lid: a dark flat annular cap over rings `first` … `last` that the crest profile must stay below; it is touched
/// when h(k) ≥ `ceiling` at any of its rings.
///
/// Ranges (checked by the level): `first` and `last` in 0 … R with first ≤ last; `ceiling` in −12,288 … 12,288.
/// Encodes as {ceiling, first, last}. Cost: O(1). Deterministic.
public struct FountainLid: Sendable, Equatable, Codable {
    /// The innermost ring under the lid.
    public let first: Int
    /// The outermost ring under the lid.
    public let last: Int
    /// The ceiling height: a ring at or above it touches the lid.
    public let ceiling: Int

    /// The lid over rings `first` … `last` at `ceiling`, unchecked (levels check it). Cost: O(1).
    public init(first: Int, last: Int, ceiling: Int) {
        self.first = first
        self.last = last
        self.ceiling = ceiling
    }

    /// Whether `height` touches the lid (height ≥ ceiling; equality touches). Cost: O(1). Deterministic.
    public func touches(_ height: Int) -> Bool {
        height >= ceiling
    }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
public enum BesselFountainError: ReasonCodedError, Sendable, Equatable {
    /// The schema is not 1 (the value found).
    case schema(Int)
    /// The id is not a lowercase slug [a-z0-9-] of 1 … 64 characters (the id found).
    case id(String)
    /// The ring count is not 8, 12 or 16 (the value found).
    case rings(Int)
    /// The level limit L is outside 1 … 3 (the value found).
    case limit(Int)
    /// The pump P is outside 1 … 12 (the value found).
    case pump(Int)
    /// The slot count is outside 1 … 4 (the value found).
    case slots(Int)
    /// Slot `index` is refused: "kind" (an unknown stored kind), "count" (other than 1 mode for a fixed or amplitude
    /// slot, or other than 2 … 5 for a full slot), "mode" (a mode outside 1 … 5), "order" (modes not strictly
    /// increasing), "start" (a start mode not in the list) or "level" (a start level outside −L … L).
    case slot(index: Int, reason: String)
    /// Every slot is fixed (nothing can be turned).
    case noAdjustableSlot
    /// The start levels' Σ |level| over every slot overruns the pump (the sum found).
    case startPump(Int)
    /// Crown `index` is refused (the crown count itself for "count"): "count" (not 1 … R + 1 crowns), "ring" (outside
    /// 0 … R), "range" (low or high outside −12,288 … 12,288), "window" (low above high), "order" (a ring before the
    /// previous crown's) or "duplicate" (the previous crown's ring).
    case crown(index: Int, reason: String)
    /// Lid `index` is refused (the lid count itself for "count"): "count" (more than 8 lids), "ring" (first or last
    /// outside 0 … R), "span" (first after last), "range" (a ceiling outside −12,288 … 12,288) or "order" (before the
    /// previous lid in first, then last order).
    case lid(index: Int, reason: String)
    /// The basin is unwinnable at the rim, where every height is 0: "crown" (a crown on ring R whose window excludes 0)
    /// or "lid" (a lid over ring R with a ceiling ≤ 0).
    case rim(String)
    /// The adjustable slots have more than 1,000,000 settings (the product found).
    case settings(Int)
    /// The budget is outside 1 … 60 (the value found).
    case budget(Int)
    /// The hold is not 6 (the value found).
    case hold(Int)
    /// The start setting already raises the fountain (nothing to do).
    case startRises
    /// The stored bytes are unreadable ("unreadable") or not canonical ("noncanonical").
    case encoding(String)

    /// The stable reason code: "r3-g07.schema", "r3-g07.id", "r3-g07.rings", "r3-g07.limit", "r3-g07.pump",
    /// "r3-g07.slots", "r3-g07.slot", "r3-g07.adjustable", "r3-g07.start-pump", "r3-g07.crown", "r3-g07.lid",
    /// "r3-g07.rim", "r3-g07.settings", "r3-g07.budget", "r3-g07.hold", "r3-g07.start" or "r3-g07.encoding".
    /// Cost: O(1). Deterministic.
    public var reasonCode: String {
        switch self {
        case .schema: "r3-g07.schema"
        case .id: "r3-g07.id"
        case .rings: "r3-g07.rings"
        case .limit: "r3-g07.limit"
        case .pump: "r3-g07.pump"
        case .slots: "r3-g07.slots"
        case .slot: "r3-g07.slot"
        case .noAdjustableSlot: "r3-g07.adjustable"
        case .startPump: "r3-g07.start-pump"
        case .crown: "r3-g07.crown"
        case .lid: "r3-g07.lid"
        case .rim: "r3-g07.rim"
        case .settings: "r3-g07.settings"
        case .budget: "r3-g07.budget"
        case .hold: "r3-g07.hold"
        case .startRises: "r3-g07.start"
        case .encoding: "r3-g07.encoding"
        }
    }
}

/// A checked Bessel Fountain level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct BesselFountainLevel: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The rising glow in ticks an open fountain is shown for: 6 (reported, never waited for).
    public static let hold: Int = 6
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The most settings of the adjustable slots a level may have: 1,000,000 (`FairnessBudget.maxNodes`).
    public static let maxSettings: Int = 1_000_000
    /// The largest |height| any setting reaches and the bound of every crown and lid value: 4 · 3 · 1,024 = 12,288.
    public static let heightBound: Int = 12_288
    /// The level limit range: 1 … 3.
    public static let limitRange: ClosedRange<Int> = 1...3
    /// The pump range: 1 … 12.
    public static let pumpRange: ClosedRange<Int> = 1...12
    /// The slot count range: 1 … 4.
    public static let slotRange: ClosedRange<Int> = 1...4
    /// The most lids: 8.
    public static let lidLimit: Int = 8
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60
    /// The allowed-mode count range of a full slot: 2 … 5.
    static let fullModeRange: ClosedRange<Int> = 2...5

    /// The stored-form schema of this level: always 1.
    public let schema: Int
    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The ring count R, 8, 12 or 16: rings 0 (the jet) … R (the rim).
    public let rings: Int
    /// The level limit L, 1 … 3: every slot's level lies in −L … L.
    public let limit: Int
    /// The pump P, 1 … 12: the largest Σ |level| over every slot, fixed slots included.
    public let pump: Int
    /// The slots, 1 … 4, at least one not fixed.
    public let slots: [FountainSlot]
    /// The crowns, 1 … R + 1, sorted by ring, one per ring (the order of the reported reason).
    public let crowns: [FountainCrown]
    /// The lids, 0 … 8, sorted by first, then last ring.
    public let lids: [FountainLid]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// The hold length: always 6.
    public let hold: Int
    /// True only in negative fixtures: a solver proved that no setting of the adjustable slots within the pump passes
    /// every crown and clears every lid.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(slots · modes + crowns + lids) plus one judgement of the start (O(slots · R + lids · R)).
    /// Deterministic.
    /// - Throws: the first ``BesselFountainError`` in that order.
    public init(id: String, rings: Int, limit: Int, pump: Int, slots: [FountainSlot], crowns: [FountainCrown],
                lids: [FountainLid], budget: Int, certifiedImpossible: Bool = false, hold: Int = 6,
                schema: Int = 1) throws(BesselFountainError) {
        var stored: [StoredSlot] = []
        for slot in slots { stored.append(StoredSlot(slot)) }
        try Self.check(schema: schema, id: id, rings: rings, limit: limit, pump: pump, slots: stored, crowns: crowns,
                       lids: lids, budget: budget, hold: hold)
        self.schema = schema
        self.id = id
        self.rings = rings
        self.limit = limit
        self.pump = pump
        self.slots = slots
        self.crowns = crowns
        self.lids = lids
        self.budget = budget
        self.hold = hold
        self.certifiedImpossible = certifiedImpossible
        if BesselFountainBasin.judge(self, setting: startSetting).rises { throw .startRises }
    }

    /// Every slot's starting (mode, level), in slot order, fixed slots included. Cost: O(slots). Deterministic.
    public var startSetting: FountainSetting {
        var terms: [DrumTerm] = []
        terms.reserveCapacity(slots.count)
        for slot in slots { terms.append(DrumTerm(mode: slot.mode, level: slot.level)) }
        return FountainSetting(slots: terms)
    }

    /// The indices of the slots that are not fixed, ascending (at least one). Cost: O(slots). Deterministic.
    public var adjustableSlots: [Int] {
        var result: [Int] = []
        for index in 0..<slots.count where slots[index].kind != .fixed { result.append(index) }
        return result
    }

    /// The canonical stored form: `CanonicalJSON.data` (`.sortedKeys`, no whitespace, then one LF).
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        do {
            return try CanonicalJSON.data(Stored(level: self))
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, schema, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus one judgement of the start. Deterministic.
    /// - Throws: ``BesselFountainError/encoding(_:)`` with "unreadable" or "noncanonical",
    ///   ``BesselFountainError/schema(_:)`` or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(BesselFountainError) -> BesselFountainLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .encoding("unreadable") }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .encoding("unreadable") }
        try check(schema: stored.schema, id: stored.id, rings: stored.rings, limit: stored.limit, pump: stored.pump,
                  slots: stored.slots, crowns: stored.crowns, lids: stored.lids, budget: stored.budget,
                  hold: stored.hold)
        var slots: [FountainSlot] = []
        for raw in stored.slots {
            guard let kind = SlotKind(rawValue: raw.kind) else {
                preconditionFailure("a checked slot kind is always known")
            }
            slots.append(FountainSlot(kind: kind, modes: raw.modes, mode: raw.mode, level: raw.level))
        }
        let level: BesselFountainLevel = try BesselFountainLevel(
            id: stored.id, rings: stored.rings, limit: stored.limit, pump: stored.pump, slots: slots,
            crowns: stored.crowns, lids: stored.lids, budget: stored.budget,
            certifiedImpossible: stored.certifiedImpossible, hold: stored.hold, schema: stored.schema)
        guard level.canonicalData() == data else { throw .encoding("noncanonical") }
        return level
    }

    // MARK: Stored form

    /// The schema alone, read first.
    private struct Probe: Decodable {
        let schema: Int
    }

    /// A slot in its stored form {kind, level, mode, modes}, the kind unchecked.
    struct StoredSlot: Codable, Equatable {
        let kind: String
        let modes: [Int]
        let mode: Int
        let level: Int

        init(_ slot: FountainSlot) {
            kind = slot.kind.rawValue
            modes = slot.modes
            mode = slot.mode
            level = slot.level
        }
    }

    /// Every stored field.
    private struct Stored: Codable {
        let schema: Int
        let id: String
        let rings: Int
        let limit: Int
        let pump: Int
        let slots: [StoredSlot]
        let crowns: [FountainCrown]
        let lids: [FountainLid]
        let budget: Int
        let hold: Int
        let certifiedImpossible: Bool

        init(level: BesselFountainLevel) {
            schema = level.schema
            id = level.id
            rings = level.rings
            limit = level.limit
            pump = level.pump
            var stored: [StoredSlot] = []
            for slot in level.slots { stored.append(StoredSlot(slot)) }
            slots = stored
            crowns = level.crowns
            lids = level.lids
            budget = level.budget
            hold = level.hold
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Validation

    /// Every rule of the file header's order except the risen start (which needs the built level).
    private static func check(schema: Int, id: String, rings: Int, limit: Int, pump: Int, slots: [StoredSlot],
                              crowns: [FountainCrown], lids: [FountainLid], budget: Int,
                              hold: Int) throws(BesselFountainError) {
        guard schema == Self.schema else { throw .schema(schema) }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else { throw .id(id) }
        guard DrumModes.ringCounts.contains(rings) else { throw .rings(rings) }
        guard limitRange.contains(limit) else { throw .limit(limit) }
        guard pumpRange.contains(pump) else { throw .pump(pump) }
        guard slotRange.contains(slots.count) else { throw .slots(slots.count) }
        for index in 0..<slots.count { try checkSlot(slots[index], index: index, limit: limit) }
        var adjustable: Bool = false
        for slot in slots where slot.kind != SlotKind.fixed.rawValue { adjustable = true }
        guard adjustable else { throw .noAdjustableSlot }
        var drawn: Int = 0
        for slot in slots { drawn += abs(slot.level) }
        guard drawn <= pump else { throw .startPump(drawn) }
        try checkCrowns(crowns, rings: rings)
        try checkLids(lids, rings: rings)
        for crown in crowns where crown.ring == rings && !crown.passes(0) { throw .rim("crown") }
        for lid in lids where lid.last == rings && lid.touches(0) { throw .rim("lid") }
        let count: Int = settingCount(slots, limit: limit)
        guard count <= maxSettings else { throw .settings(count) }
        guard budgetRange.contains(budget) else { throw .budget(budget) }
        guard hold == Self.hold else { throw .hold(hold) }
    }

    /// Refuses, for slot `index`: an unknown kind, a mode count that does not fit the kind, a mode outside 1 … 5,
    /// modes not strictly increasing, a start mode not in the list, a start level outside −L … L.
    private static func checkSlot(_ slot: StoredSlot, index: Int, limit: Int) throws(BesselFountainError) {
        guard let kind = SlotKind(rawValue: slot.kind) else { throw .slot(index: index, reason: "kind") }
        let count: Int = slot.modes.count
        let fits: Bool = kind == .full ? fullModeRange.contains(count) : count == 1
        guard fits else { throw .slot(index: index, reason: "count") }
        for mode in slot.modes where !DrumModes.modeRange.contains(mode) { throw .slot(index: index, reason: "mode") }
        for position in 1..<max(count, 1) where slot.modes[position] <= slot.modes[position - 1] {
            throw .slot(index: index, reason: "order")
        }
        guard slot.modes.contains(slot.mode) else { throw .slot(index: index, reason: "start") }
        guard slot.level >= -limit, slot.level <= limit else { throw .slot(index: index, reason: "level") }
    }

    /// Refuses a crown count outside 1 … R + 1; per crown a ring outside 0 … R, a value outside ±12,288, low above
    /// high, a ring before the previous crown's ("order") or equal to it ("duplicate").
    private static func checkCrowns(_ crowns: [FountainCrown], rings: Int) throws(BesselFountainError) {
        guard crowns.count >= 1, crowns.count <= rings + 1 else { throw .crown(index: crowns.count, reason: "count") }
        for index in 0..<crowns.count {
            let crown: FountainCrown = crowns[index]
            guard crown.ring >= 0, crown.ring <= rings else { throw .crown(index: index, reason: "ring") }
            guard inHeightRange(crown.low), inHeightRange(crown.high) else {
                throw .crown(index: index, reason: "range")
            }
            guard crown.low <= crown.high else { throw .crown(index: index, reason: "window") }
            if index > 0 {
                let previous: Int = crowns[index - 1].ring
                if crown.ring < previous { throw .crown(index: index, reason: "order") }
                if crown.ring == previous { throw .crown(index: index, reason: "duplicate") }
            }
        }
    }

    /// Refuses more than 8 lids; per lid a first or last ring outside 0 … R, first after last, a ceiling outside
    /// ±12,288, or a lid before the previous one in first, then last order (equal neighbours are allowed).
    private static func checkLids(_ lids: [FountainLid], rings: Int) throws(BesselFountainError) {
        guard lids.count <= lidLimit else { throw .lid(index: lids.count, reason: "count") }
        for index in 0..<lids.count {
            let lid: FountainLid = lids[index]
            guard lid.first >= 0, lid.first <= rings, lid.last >= 0, lid.last <= rings else {
                throw .lid(index: index, reason: "ring")
            }
            guard lid.first <= lid.last else { throw .lid(index: index, reason: "span") }
            guard inHeightRange(lid.ceiling) else { throw .lid(index: index, reason: "range") }
            if index > 0 {
                let previous: FountainLid = lids[index - 1]
                if lid.first < previous.first || (lid.first == previous.first && lid.last < previous.last) {
                    throw .lid(index: index, reason: "order")
                }
            }
        }
    }

    /// Whether `value` lies in −12,288 … 12,288.
    private static func inHeightRange(_ value: Int) -> Bool {
        value >= -heightBound && value <= heightBound
    }

    /// The number of settings of the adjustable slots: the product over every slot that is not fixed of
    /// |modes| · (2L + 1) (at most 35⁴ = 1,500,625 for checked slots, so no overflow). Cost: O(slots).
    static func settingCount(_ slots: [StoredSlot], limit: Int) -> Int {
        var count: Int = 1
        for slot in slots where slot.kind != SlotKind.fixed.rawValue { count *= slot.modes.count * (2 * limit + 1) }
        return count
    }
}
