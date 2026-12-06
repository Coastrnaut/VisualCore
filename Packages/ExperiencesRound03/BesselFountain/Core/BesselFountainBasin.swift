// BesselFountainBasin — feature R03-G07-01 T-R03G0701-009 (FR-R03G0701-004 … 007, 011; SC-R03G0701-004, 007;
// clarifications 4 and 5; research D1, D3; analysis A2; contract
// specs/r03-g07-01-domain-rules-normalized-action-cont/contracts/bessel-fountain-core.md). The exact basin of a level
// at a setting: heights from the shared drum-mode table (`DrumModes`), crowns, lids and the pump, the judgement with
// one reported reason, its sound prefix form for `ProductSearch`, the search domains, text descriptions, the readout
// hash and the judgement digest. CPU integer truth only; the renderer portrays it.
//
// Heights: h(k) = Σ level · D_R(mode, k) over every slot, fixed slots included (`DrumModes.profile`). Judgement: every
// crown's height and state in crown (ring) order, every lid contact (lid, ring) in lid, then ring order (touched when
// h(k) ≥ ceiling), the pump in use Σ |level|, and the one reason of a fountain that does not rise: the first crown not
// passed, else the first lid contact. A setting of another length than the level's slots, or with a mode outside the
// table, reads as all heights 0 and passes no crown, so its reason is the first crown; never a trap.
//
// Prefix form (research D3; plan §Prefix soundness): `assigned` holds one optional term per slot; a nil entry of a
// fixed slot reads as its one term (fixed slots are always known). An unknown slot adds at ring k an interval
// −L · peak … L · peak, peak the largest |D_R(n, k)| over its allowed modes, so `bounds` are sound; a crown is violated
// when its window misses the ring's interval, a lid when the interval's low end reaches the ceiling at one of its
// rings, the pump when the known Σ |level| exceeds it. Constraint indices: crown i → i, lid l → crowns + l, pump →
// crowns + lids. With nothing unknown every bound is exact and the first violation is the exact judgement's reason
// (the pump only after every crown and lid).
//
// Moves (data model "FountainMove"): for each adjustable slot ascending, mode +1 and mode −1 (full slots only), then
// level +1 and level −1. A mode step wraps over the allowed list; a level step beyond ±L, or one that raises |level| so
// that Σ |level| exceeds the pump, is refused. `successors` lists them in that order; the judgement digest walks them
// and `BesselFountainPuzzle` forwards its move order and stepping here.
//
// Readout hash: `StableHash.sha256Hex` of each height, rings 0 … R, as 2 bytes big-endian two's complement (|h| ≤
// 12,288 fits 16 bits). Judgement digest: breadth-first from the start over the moves (each new board once), nil as
// soon as more than 4,096 boards are reached; otherwise `StableHash.sha256Hex` of the UTF-8 text of one LF-terminated
// line per board in visiting order: `<terms>|<heights>|<crowns>|<contacts>|<pump>|<reason>`, terms `<mode>.<level>`
// comma-separated, heights comma-separated, crowns `<ring>.<0|1>` comma-separated, contacts `<lid>.<ring>` joined by
// ";", the pump in use, the reason `crown.<ring>`, `lid.<lid>.<ring>` or `-` when the fountain rises.
//
// Text: a slot reads "Slot 0, full, mode 3 of 1, 2, 3, level +1 within ±2; mode dial 1 step backward from its start"
// (the fewest mode-dial steps by `RingTurns.plan` over the list index, +1 "forward" on a tie, "at its start" for none),
// "Slot 1, amplitude, mode 2, level -1 within ±2; mode dial locked" or "Slot 2, fixed, mode 1, level +2; dials
// locked"; a crown reads "Crown 1, ring 3: needs -640 to -384; now -528; passed".

import Foundation
import VisualCoreMath

/// Every slot's drum term (mode, level), in slot order, fixed slots included: the puzzle state and the play's board.
///
/// Ranges (for boards of a level): one term per slot, each mode in its slot's list and each level in −L … L. The basin
/// never traps on other values. Cost: O(slots). Deterministic.
public struct FountainSetting: Sendable, Hashable, Codable {
    /// The term of every slot.
    public var slots: [DrumTerm]

    /// The setting `slots`, unchecked. Cost: O(slots).
    public init(slots: [DrumTerm]) {
        self.slots = slots
    }
}

/// The one reason a fountain does not rise: the first crown not passed, else the first lid contact.
///
/// Cost: O(1). Deterministic.
public enum FountainReason: Sendable, Hashable, Codable {
    /// The crown over ring `ring` is not passed (the first in ring order).
    case crownUnmet(ring: Int)
    /// Lid `lid` is touched at ring `ring` (the first in lid, then ring order).
    case lidContact(lid: Int, ring: Int)
}

/// The state of one crown at a setting: its height and whether it is passed.
///
/// Cost: O(1). Deterministic.
public struct FountainCrownState: Sendable, Hashable {
    /// The crown's index in the level's crown order.
    public let crown: Int
    /// The height at the crown's ring.
    public let height: Int
    /// Whether low ≤ height ≤ high (and the setting is readable).
    public let passed: Bool

    /// The state of crown `crown`, unchecked. Cost: O(1).
    public init(crown: Int, height: Int, passed: Bool) {
        self.crown = crown
        self.height = height
        self.passed = passed
    }
}

/// The full judgement of one setting: every height, every crown's state, every lid contact, the pump in use and the
/// reported reason.
///
/// Ranges: `heights` R + 1 entries (ring 0 … R); `crowns` one entry per crown in crown order; `lidContacts` every
/// touching (lid, ring) as ``FountainReason/lidContact(lid:ring:)`` in lid, then ring order. Cost: O(1) per property.
/// Deterministic.
public struct FountainJudgement: Sendable, Equatable {
    /// The height of every ring 0 … R.
    public let heights: [Int]
    /// Every crown's state, in crown order.
    public let crowns: [FountainCrownState]
    /// Every lid contact, in lid, then ring order.
    public let lidContacts: [FountainReason]
    /// Σ |level| over every slot of the setting.
    public let pumpUsed: Int
    /// The reported reason, or nil when the fountain rises.
    public let reason: FountainReason?

    /// The judgement of the given parts, unchecked. Cost: O(1).
    public init(heights: [Int], crowns: [FountainCrownState], lidContacts: [FountainReason], pumpUsed: Int,
                reason: FountainReason?) {
        self.heights = heights
        self.crowns = crowns
        self.lidContacts = lidContacts
        self.pumpUsed = pumpUsed
        self.reason = reason
    }

    /// True when every crown is passed and no lid is touched (no reason). Cost: O(1). Deterministic.
    public var rises: Bool { reason == nil }
}

/// The kind of a violated constraint of the prefix form.
///
/// Cost: O(1). Deterministic.
public enum FountainViolationKind: Sendable, Hashable {
    /// The crown over ring `ring` cannot be passed.
    case crown(ring: Int)
    /// The lid with this index is touched whatever the unknown slots do.
    case lid(Int)
    /// The known Σ |level| already exceeds the pump.
    case pump
}

/// The first violated constraint of a prefix judgement, with the stable integer index `ProductSearch` reports.
///
/// Ranges: `constraint` is i for crown i, crowns.count + l for lid l and crowns.count + lids.count for the pump.
/// Cost: O(1). Deterministic.
public struct FountainViolation: Sendable, Hashable {
    /// The violated crown, lid or pump.
    public let kind: FountainViolationKind
    /// The constraint index: crown i → i; lid l → crowns + l; pump → crowns + lids.
    public let constraint: Int

    /// The violation of `kind` at index `constraint`, unchecked. Cost: O(1).
    public init(kind: FountainViolationKind, constraint: Int) {
        self.kind = kind
        self.constraint = constraint
    }
}

/// The exact basin of a Bessel Fountain level: pure functions of the level and a setting.
public enum BesselFountainBasin {
    /// The largest number of boards ``judgementDigest(_:)`` visits: 4,096.
    public static let digestLimit: Int = 4_096

    /// The height of every ring 0 … R: Σ level · D_R(mode, k) over every slot (`DrumModes.profile`). A setting of
    /// another length than the level's slots, or with a mode outside the table, gives R + 1 zeros.
    ///
    /// Range: levels with |level| below 1,000,000 (game boards stay within ±3). Cost: O(slots · R). Deterministic and
    /// exact; never traps for those levels.
    public static func heights(_ level: BesselFountainLevel, setting: FountainSetting) -> [Int] {
        readable(level, setting: setting) ?? Array(repeating: 0, count: level.rings + 1)
    }

    /// The judgement of `setting`: every height, every crown's state, every lid contact, the pump in use and the
    /// reported reason (the first crown not passed in ring order, else the first lid contact in lid, then ring
    /// order). An unreadable setting (see ``heights(_:setting:)``) passes no crown.
    ///
    /// Cost: O(slots · R + crowns + lids · R), at most 4 × 17 products, 17 crowns and 136 lid rings. Deterministic;
    /// depends only on the level and the setting; never traps.
    public static func judge(_ level: BesselFountainLevel, setting: FountainSetting) -> FountainJudgement {
        let profile: [Int]? = readable(level, setting: setting)
        let heights: [Int] = profile ?? Array(repeating: 0, count: level.rings + 1)
        var states: [FountainCrownState] = []
        states.reserveCapacity(level.crowns.count)
        var reason: FountainReason? = nil
        for index in 0..<level.crowns.count {
            let crown: FountainCrown = level.crowns[index]
            let height: Int = heights[crown.ring]
            let passed: Bool = profile != nil && crown.passes(height)
            states.append(FountainCrownState(crown: index, height: height, passed: passed))
            if !passed, reason == nil { reason = .crownUnmet(ring: crown.ring) }
        }
        var contacts: [FountainReason] = []
        for index in 0..<level.lids.count {
            let lid: FountainLid = level.lids[index]
            for ring in lid.first...lid.last where lid.touches(heights[ring]) {
                contacts.append(.lidContact(lid: index, ring: ring))
            }
        }
        if reason == nil, let first = contacts.first { reason = first }
        var drawn: Int = 0
        for term in setting.slots { drawn += abs(term.level) }
        return FountainJudgement(heights: heights, crowns: states, lidContacts: contacts, pumpUsed: drawn,
                                 reason: reason)
    }

    /// The search domain of slot `slot`: its (mode, level) pairs mode-major in list order, then level −L … L
    /// (|modes| · (2L + 1) terms); for a fixed slot its one term; empty for a slot outside the level.
    ///
    /// Cost: O(|modes| · L). Deterministic.
    public static func domain(_ level: BesselFountainLevel, slot: Int) -> [DrumTerm] {
        guard slot >= 0, slot < level.slots.count else { return [] }
        let fountainSlot: FountainSlot = level.slots[slot]
        if fountainSlot.kind == .fixed { return [DrumTerm(mode: fountainSlot.mode, level: fountainSlot.level)] }
        var result: [DrumTerm] = []
        for mode in fountainSlot.modes {
            for value in -level.limit...level.limit { result.append(DrumTerm(mode: mode, level: value)) }
        }
        return result
    }

    /// The sound interval of every ring's height over the completions of `assigned`: per ring k the known sum
    /// Σ level · D_R(mode, k) plus −Σ L · peak … +Σ L · peak over the unknown slots, peak the largest |D_R(n, k)| over
    /// the slot's allowed modes. A nil entry of a fixed slot reads as its term; missing entries are unknown and extra
    /// entries are ignored; a known term with a mode outside the table adds nothing. Exact (low = high = h(k)) when
    /// nothing is unknown.
    ///
    /// Cost: O(slots · |modes| · R). Deterministic; never traps for levels below 1,000,000.
    public static func bounds(_ level: BesselFountainLevel, assigned: [DrumTerm?]) -> [ClosedRange<Int>] {
        let count: Int = level.rings + 1
        var low: [Int] = Array(repeating: 0, count: count)
        var high: [Int] = Array(repeating: 0, count: count)
        for index in 0..<level.slots.count {
            if let term = known(level, assigned: assigned, slot: index) {
                guard let shape = DrumModes.shape(rings: level.rings, mode: term.mode) else { continue }
                for ring in 0..<count {
                    low[ring] += term.level * shape[ring]
                    high[ring] += term.level * shape[ring]
                }
            } else {
                for ring in 0..<count {
                    var peak: Int = 0
                    for mode in level.slots[index].modes {
                        peak = max(peak, DrumModes.peak(rings: level.rings, mode: mode, ring: ring) ?? 0)
                    }
                    low[ring] -= level.limit * peak
                    high[ring] += level.limit * peak
                }
            }
        }
        var result: [ClosedRange<Int>] = []
        result.reserveCapacity(count)
        for ring in 0..<count { result.append(low[ring]...high[ring]) }
        return result
    }

    /// The first constraint that no completion of `assigned` can satisfy (crowns in order, then lids in order, then
    /// the pump), or nil when none is decided yet. Sound: a reported constraint is violated by every completion (any
    /// allowed mode, any level in ±L, of each unknown slot). With nothing unknown it is exact: the crown or lid of the
    /// judgement's reason, else the pump when Σ |level| exceeds it. An `assigned` of another length than the slots or
    /// with a known mode outside the table reports crown 0, as the judgement does.
    ///
    /// Cost: O(slots · |modes| · R + crowns + lids · R). Deterministic; never traps.
    public static func firstViolation(_ level: BesselFountainLevel, assigned: [DrumTerm?]) -> FountainViolation? {
        let total: Int = level.crowns.count + level.lids.count + 1
        let ranges: [ClosedRange<Int>] = bounds(level, assigned: assigned)
        let valid: Bool = readable(level, assigned: assigned)
        let drawn: Int = knownPump(level, assigned: assigned)
        for constraint in 0..<total {
            if violated(level, ranges: ranges, valid: valid, drawn: drawn, constraint: constraint) {
                return FountainViolation(kind: kind(level, constraint: constraint), constraint: constraint)
            }
        }
        return nil
    }

    /// Whether constraint `constraint` (crown i → i, lid l → crowns + l, pump → crowns + lids) is violated by every
    /// completion of `assigned`: the per-constraint form of ``firstViolation(_:assigned:)`` that
    /// `RefutationChecker.verify(_:violates:solves:)` needs. False for an index outside the constraints.
    ///
    /// Cost: O(slots · |modes| · R + R). Deterministic; never traps.
    public static func violates(_ level: BesselFountainLevel, assigned: [DrumTerm?], constraint: Int) -> Bool {
        let total: Int = level.crowns.count + level.lids.count + 1
        guard constraint >= 0, constraint < total else { return false }
        return violated(level, ranges: bounds(level, assigned: assigned), valid: readable(level, assigned: assigned),
                        drawn: knownPump(level, assigned: assigned), constraint: constraint)
    }

    /// The partial setting of a search prefix: `values[i]` indexes ``domain(_:slot:)`` of the i-th adjustable slot
    /// (ascending); fixed slots always carry their term; later adjustable slots stay nil. A value outside its domain
    /// leaves its slot nil; values beyond the adjustable slot count are ignored.
    ///
    /// Cost: O(slots · |modes| · L). Deterministic; never traps.
    public static func assigned(_ level: BesselFountainLevel, prefix values: [Int]) -> [DrumTerm?] {
        var result: [DrumTerm?] = []
        result.reserveCapacity(level.slots.count)
        for slot in level.slots {
            result.append(slot.kind == .fixed ? DrumTerm(mode: slot.mode, level: slot.level) : nil)
        }
        let adjustable: [Int] = level.adjustableSlots
        for index in 0..<min(values.count, adjustable.count) {
            let terms: [DrumTerm] = domain(level, slot: adjustable[index])
            let value: Int = values[index]
            if value >= 0, value < terms.count { result[adjustable[index]] = terms[value] }
        }
        return result
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of every height, rings 0 … R, each as 2 bytes
    /// big-endian two's complement.
    ///
    /// Cost: O(slots · R), at most 34 bytes. Deterministic and identical on every platform.
    public static func readoutHash(_ level: BesselFountainLevel, setting: FountainSetting) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(2 * (level.rings + 1))
        for height in heights(level, setting: setting) {
            let word: UInt16 = UInt16(bitPattern: Int16(truncatingIfNeeded: height))
            bytes.append(UInt8(word >> 8))
            bytes.append(UInt8(word & 0xFF))
        }
        return StableHash.sha256Hex(bytes)
    }

    /// The SHA-256 of the canonical text of every board reachable from the start by the moves of the file header
    /// (breadth-first, each new board once; see the file header for the line format); nil as soon as more than
    /// ``digestLimit`` (4,096) boards are reached.
    ///
    /// Cost: O(boards · moves · (slots · R + lids · R)), at most 4,097 boards. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: BesselFountainLevel) -> String? {
        let start: FountainSetting = level.startSetting
        var seen: Set<FountainSetting> = [start]
        var queue: [FountainSetting] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let board: FountainSetting = queue[head]
            head += 1
            text += digestLine(level, setting: board, judgement: judge(level, setting: board))
            for successor in successors(level, of: board) {
                guard let next = successor.next, !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > digestLimit { return nil }
                queue.append(next)
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The text of slot `slot` at `setting`: its index, kind, mode (with the allowed list of a full slot), level
    /// (with the limit of an adjustable slot) and, for a full slot, the fewest mode-dial steps from its start mode
    /// (`RingTurns.plan` over the list index: "<n> step(s) forward" for +1, "backward" for −1, "at its start" for
    /// none, "off its list" for a mode not in the list); "No slot <slot>" for a slot outside the level or a setting of
    /// another length. See the file header for examples.
    ///
    /// Cost: O(|modes|). Deterministic; never traps.
    public static func describe(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int) -> String {
        guard slot >= 0, slot < level.slots.count, setting.slots.count == level.slots.count else {
            return "No slot \(slot)"
        }
        let fountainSlot: FountainSlot = level.slots[slot]
        let term: DrumTerm = setting.slots[slot]
        let signed: String = term.level > 0 ? "+\(term.level)" : "\(term.level)"
        switch fountainSlot.kind {
        case .fixed:
            return "Slot \(slot), fixed, mode \(term.mode), level \(signed); dials locked"
        case .amplitude:
            return "Slot \(slot), amplitude, mode \(term.mode), level \(signed) within ±\(level.limit); "
                + "mode dial locked"
        case .full:
            var list: [String] = []
            for mode in fountainSlot.modes { list.append(String(mode)) }
            let dial: String
            if let from = fountainSlot.modes.firstIndex(of: fountainSlot.mode),
               let to = fountainSlot.modes.firstIndex(of: term.mode) {
                let plan: (delta: Int, count: Int) = RingTurns.plan(from: from, to: to,
                                                                    count: fountainSlot.modes.count)
                if plan.count == 0 {
                    dial = "at its start"
                } else {
                    let noun: String = plan.count == 1 ? "step" : "steps"
                    let way: String = plan.delta == 1 ? "forward" : "backward"
                    dial = "\(plan.count) \(noun) \(way) from its start"
                }
            } else {
                dial = "off its list"
            }
            return "Slot \(slot), full, mode \(term.mode) of \(list.joined(separator: ", ")), level \(signed) "
                + "within ±\(level.limit); mode dial \(dial)"
        }
    }

    /// The text of crown `crown` at `setting`: its index, ring, window, the height at its ring and "passed" or
    /// "unmet"; "No crown <crown>" for an index outside the crowns. See the file header for an example.
    ///
    /// Cost: O(slots · R). Deterministic; never traps.
    public static func describe(_ level: BesselFountainLevel, setting: FountainSetting, crown: Int) -> String {
        guard crown >= 0, crown < level.crowns.count else { return "No crown \(crown)" }
        let state: FountainCrownState = judge(level, setting: setting).crowns[crown]
        let fountainCrown: FountainCrown = level.crowns[crown]
        return "Crown \(crown), ring \(fountainCrown.ring): needs \(fountainCrown.low) to \(fountainCrown.high); "
            + "now \(state.height); " + (state.passed ? "passed" : "unmet")
    }

    // MARK: Moves

    /// Every move of `setting` in the order of the file header (adjustable slots ascending; mode +1, mode −1 for full
    /// slots; level +1, level −1) with its resulting setting, or nil where the move is refused (a level beyond ±L, or
    /// a raise of |level| that overruns the pump). `BesselFountainPuzzle` forwards its move order and stepping here;
    /// the judgement digest walks it. Empty for a setting of another length.
    ///
    /// Cost: O(adjustable slots · (slots + |modes|)). Deterministic; never traps.
    static func successors(_ level: BesselFountainLevel,
                           of setting: FountainSetting) -> [(slot: Int, modeDial: Bool, direction: Int,
                                                             next: FountainSetting?)] {
        guard setting.slots.count == level.slots.count else { return [] }
        var result: [(slot: Int, modeDial: Bool, direction: Int, next: FountainSetting?)] = []
        for slot in level.adjustableSlots {
            if level.slots[slot].kind == .full {
                for direction in [1, -1] {
                    let next: FountainSetting? = stepped(level, setting: setting, slot: slot, modeDial: true,
                                                         direction: direction)
                    result.append((slot: slot, modeDial: true, direction: direction, next: next))
                }
            }
            for direction in [1, -1] {
                let next: FountainSetting? = stepped(level, setting: setting, slot: slot, modeDial: false,
                                                     direction: direction)
                result.append((slot: slot, modeDial: false, direction: direction, next: next))
            }
        }
        return result
    }

    /// The setting after one dial step, or nil when the step is refused: the optional form of
    /// ``BesselFountainPlay/stepped(_:setting:slot:dial:direction:)``, the one place for the mode wrap, ±L and the
    /// pump, which this forwards to (the mode dial when `modeDial`, else the level dial).
    ///
    /// Cost: O(slots + |modes|). Deterministic; never traps.
    static func stepped(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int, modeDial: Bool,
                        direction: Int) -> FountainSetting? {
        let dial: FountainDial = modeDial ? .mode : .level
        switch BesselFountainPlay.stepped(level, setting: setting, slot: slot, dial: dial, direction: direction) {
        case let .success(next): return next
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The heights of `setting`, or nil when it has another length than the slots or a mode outside the table.
    private static func readable(_ level: BesselFountainLevel, setting: FountainSetting) -> [Int]? {
        guard setting.slots.count == level.slots.count else { return nil }
        return DrumModes.profile(rings: level.rings, terms: setting.slots)
    }

    /// Whether `assigned` has the slots' length and every known term's mode lies in the table.
    private static func readable(_ level: BesselFountainLevel, assigned: [DrumTerm?]) -> Bool {
        guard assigned.count == level.slots.count else { return false }
        for index in 0..<level.slots.count {
            if let term = known(level, assigned: assigned, slot: index),
               DrumModes.shape(rings: level.rings, mode: term.mode) == nil {
                return false
            }
        }
        return true
    }

    /// The known term of `slot`: its entry of `assigned`, or the fixed term of a fixed slot whose entry is nil or
    /// missing; nil when unknown.
    private static func known(_ level: BesselFountainLevel, assigned: [DrumTerm?], slot: Int) -> DrumTerm? {
        if slot < assigned.count, let term = assigned[slot] { return term }
        let fountainSlot: FountainSlot = level.slots[slot]
        guard fountainSlot.kind == .fixed else { return nil }
        return DrumTerm(mode: fountainSlot.mode, level: fountainSlot.level)
    }

    /// Σ |level| over the known terms of `assigned` (fixed slots always known).
    private static func knownPump(_ level: BesselFountainLevel, assigned: [DrumTerm?]) -> Int {
        var drawn: Int = 0
        for index in 0..<level.slots.count {
            if let term = known(level, assigned: assigned, slot: index) { drawn += abs(term.level) }
        }
        return drawn
    }

    /// Whether constraint `constraint` (in range) is violated by every completion, given the ring intervals.
    private static func violated(_ level: BesselFountainLevel, ranges: [ClosedRange<Int>], valid: Bool, drawn: Int,
                                 constraint: Int) -> Bool {
        guard valid else { return constraint == 0 }
        let crowns: Int = level.crowns.count
        if constraint < crowns {
            let crown: FountainCrown = level.crowns[constraint]
            let range: ClosedRange<Int> = ranges[crown.ring]
            return range.upperBound < crown.low || range.lowerBound > crown.high
        }
        if constraint < crowns + level.lids.count {
            let lid: FountainLid = level.lids[constraint - crowns]
            for ring in lid.first...lid.last where lid.touches(ranges[ring].lowerBound) { return true }
            return false
        }
        return drawn > level.pump
    }

    /// The kind of constraint `constraint` (in range).
    private static func kind(_ level: BesselFountainLevel, constraint: Int) -> FountainViolationKind {
        let crowns: Int = level.crowns.count
        if constraint < crowns { return .crown(ring: level.crowns[constraint].ring) }
        if constraint < crowns + level.lids.count { return .lid(constraint - crowns) }
        return .pump
    }

    /// One LF-terminated digest line of a board and its judgement (see the file header for the format).
    static func digestLine(_ level: BesselFountainLevel, setting: FountainSetting,
                           judgement: FountainJudgement) -> String {
        var terms: [String] = []
        for term in setting.slots { terms.append("\(term.mode).\(term.level)") }
        var heights: [String] = []
        for height in judgement.heights { heights.append(String(height)) }
        var crowns: [String] = []
        for state in judgement.crowns {
            crowns.append("\(level.crowns[state.crown].ring).\(state.passed ? 1 : 0)")
        }
        var contacts: [String] = []
        for contact in judgement.lidContacts {
            if case let .lidContact(lid, ring) = contact { contacts.append("\(lid).\(ring)") }
        }
        let reason: String
        switch judgement.reason {
        case .none: reason = "-"
        case let .crownUnmet(ring)?: reason = "crown.\(ring)"
        case let .lidContact(lid, ring)?: reason = "lid.\(lid).\(ring)"
        }
        return terms.joined(separator: ",") + "|" + heights.joined(separator: ",") + "|"
            + crowns.joined(separator: ",") + "|" + contacts.joined(separator: ";") + "|" + String(judgement.pumpUsed)
            + "|" + reason + "\n"
    }
}
