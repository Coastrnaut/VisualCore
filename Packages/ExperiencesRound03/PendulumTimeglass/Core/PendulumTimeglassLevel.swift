// PendulumTimeglassLevel — feature R03-G19-01 T-R03G1901-008 (FR-R03G1901-001 … 003; SC-R03G1901-001, 002;
// data-model.md; contract specs/r03-g19-01-domain-rules-normalized-action-cont/contracts/pendulum-timeglass-core.md).
// An immutable, checked Pendulum Timeglass level: a line of 2 … 24 positions, 1 … 4 pendulums (each a pivot, an
// amplitude 1 … 4, a start offset, a start direction and a mark), the loop length (2 … 8 slots), the start schedule
// (the holds of every slot), the locked pendulums (their holds never change), the horizon (1 … 120 ticks), the target
// window, the edit budget (1 … 40) and the `certifiedImpossible` flag of negative fixtures; plus ``TimeglassSchedule``
// (the puzzle state: the held pendulums of every slot) and ``TimeglassToggle`` (the puzzle's move).
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``PendulumTimeglassError`` whose `reasonCode` is "r3-g19." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "width 2 … 24" (`width`); "pivots, amplitudes, offsets,
// directions and marks 1 … 4 entries each, equal lengths" (`pendulums`); "amplitude 1 … 4" (`amplitudes`); "pivot − A
// ≥ 0 and pivot + A ≤ width − 1" (`tracks`); "offset −A … +A" (`offsets`); "direction ±1, inward at an end (−1 at +A,
// +1 at −A)" (`directions`); "marks distinct, |mark − pivot| ≤ A" (`marks`); "loop 2 … 8" (`loop`); "startHolds
// exactly loop lists, each sorted and distinct, indices 0 ..< n" (`holds`); "locked sorted, distinct, indices 0 ..< n,
// at most n − 1" (`locked`); "horizon 1 … 120" (`horizon`); "window two entries, 0 ≤ first ≤ last ≤ horizon"
// (`window`); "budget 1 … 40" (`budget`); "no two bobs share a position at tick 0" (`startContact`, by the shared
// `BodyContact.first(previous:current:)`); "the start schedule is not synced" (`startSolved`, judged by
// ``PendulumTimeglassRun/physicalJudge(_:_:)``, the single source of the judgement). `certifiedImpossible` is not
// checked at load (the level pipeline certifies it, R03-G19-02 … 03).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `amplitudes`, `budget`, `certifiedImpossible`, `directions`, `horizon`, `id`, `locked`, `loop`, `marks`,
// `offsets`, `pivots`, `startHolds`, `version`, `width`, `window`; every list a flat integer array except `startHolds`,
// an array of `loop` integer arrays. The fingerprint is `StableHash.sha256Hex` of exactly those bytes.
// Decode order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or
// mistyped field → "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical
// encoding of the decoded level (an unknown key, whitespace, another key order or line ending) → "encoding"
// ("noncanonical"). Modelled on Wavefront Weaver (R03-G18-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct PendulumTimeglassError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 17 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The line width lies outside 2 … 24.
        case width
        /// Fewer than 1 or more than 4 pendulums, or the five pendulum lists of unequal length.
        case pendulums
        /// An amplitude outside 1 … 4.
        case amplitudes
        /// A track leaves the line: pivot − A < 0 or pivot + A > width − 1.
        case tracks
        /// A start offset outside −A … +A.
        case offsets
        /// A start direction other than +1 and −1, or pointing outward at an end (+1 at +A, −1 at −A).
        case directions
        /// Two marks on one position, or a mark off its own pendulum's track (|mark − pivot| > A).
        case marks
        /// The loop length lies outside 2 … 8.
        case loop
        /// The start holds have not exactly `loop` lists, a list is unsorted or repeats, or names no pendulum.
        case holds
        /// The locked list is unsorted, repeats, names no pendulum, or locks every pendulum.
        case locked
        /// The horizon lies outside 1 … 120.
        case horizon
        /// The window has not two entries, or does not satisfy 0 ≤ first ≤ last ≤ horizon.
        case window
        /// The budget lies outside 1 … 40.
        case budget
        /// Two bobs share a position at tick 0.
        case startContact
        /// The start schedule already synchronizes every bob on its mark inside the window.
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

    /// The stable reason code "r3-g19." + the code's raw value (for example "r3-g19.tracks"). Cost: O(1).
    public var reasonCode: String { "r3-g19." + code.rawValue }
}

/// A hold schedule, the puzzle state: for every slot of the loop, the pendulums held during every step from tick t to
/// t + 1 with t mod loop equal to that slot.
///
/// Range (for schedules of a level): exactly `loop` lists, each sorted and distinct, indices 0 ..< n; a locked
/// pendulum's holds are those of the start schedule. The initializer does not check its values; the run never traps
/// on other values (contract §Malformed schedules). Encodes as {"holds": [[…], …]}. Cost: O(slots · pendulums).
/// Deterministic.
public struct TimeglassSchedule: Sendable, Hashable, Codable {
    /// The held pendulums of every slot, one list per slot.
    public let holds: [[Int]]

    /// The schedule of `holds`, unchecked. Cost: O(slots).
    public init(holds: [[Int]]) {
        self.holds = holds
    }

    /// Whether `pendulum` is held during the step from tick `tick` to `tick` + 1 of a level of loop length `loop`: it
    /// is listed in slot `RingTurns.wrapped(tick, count: loop)`. False when `loop` < 1 or that slot is missing (a
    /// short schedule reads its missing slots as empty); slots past `loop` are never read.
    ///
    /// Cost: O(pendulums of the slot). Deterministic; never traps.
    public func isHeld(_ pendulum: Int, atTick tick: Int, loop: Int) -> Bool {
        guard loop >= 1 else { return false }
        let slot: Int = RingTurns.wrapped(tick, count: loop)
        guard slot < holds.count else { return false }
        return holds[slot].contains(pendulum)
    }

    /// The canonical text line for digests: the slots joined by "|", each its pendulums joined by "," or "-" when it
    /// holds none (for example "-|-|2|1,2"); "" for no slots. Cost: O(slots · pendulums). Deterministic.
    public var line: String {
        var parts: [String] = []
        for slot in holds { parts.append(slot.isEmpty ? "-" : CurriculumText.joined(slot)) }
        return parts.joined(separator: "|")
    }
}

/// One move of the puzzle: the hold of pendulum `pendulum` in slot `slot` is toggled (added when absent, removed when
/// present).
///
/// Synthesized `Codable` ({"pendulum": …, "slot": …}). Cost: O(1). Deterministic.
public struct TimeglassToggle: Sendable, Hashable, Codable {
    /// The pendulum index.
    public let pendulum: Int
    /// The loop slot.
    public let slot: Int

    /// The toggle of `pendulum` in `slot`, unchecked. Cost: O(1).
    public init(pendulum: Int, slot: Int) {
        self.pendulum = pendulum
        self.slot = slot
    }
}

/// A checked Pendulum Timeglass level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Pendulums are indexed in stored order. `Codable`: encoding writes the stored form of the file header; decoding
/// re-checks every rule and throws a ``PendulumTimeglassError``. ``decode(_:)`` additionally accepts only canonical
/// bytes.
public struct PendulumTimeglassLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The narrowest line: 2 positions.
    public static let minWidth: Int = 2
    /// The widest line: 24 positions.
    public static let maxWidth: Int = 24
    /// The most pendulums a level may have: 4.
    public static let maxPendulums: Int = 4
    /// The largest amplitude: 4 positions either side of the pivot.
    public static let maxAmplitude: Int = 4
    /// The shortest loop: 2 slots.
    public static let minLoop: Int = 2
    /// The longest loop: 8 slots.
    public static let maxLoop: Int = 8
    /// The longest horizon: 120 ticks.
    public static let maxHorizon: Int = 120
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most schedules the judgement digest walks: 4,096 (the certified fixture has exactly 4,096).
    public static let digestLimit: Int = 4_096
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The number of positions of the line, 2 … 24 (positions 0 … width − 1).
    public let width: Int
    /// The pivot of every pendulum, 1 … 4 pendulums; its track is pivot − A … pivot + A.
    public let pivots: [Int]
    /// The amplitude A of every pendulum, 1 … 4.
    public let amplitudes: [Int]
    /// The start offset of every pendulum, −A … +A (its bob starts at pivot + offset).
    public let offsets: [Int]
    /// The start direction of every pendulum, +1 or −1, pointing inward at an end.
    public let directions: [Int]
    /// The mark of every pendulum, distinct, on its own track.
    public let marks: [Int]
    /// The loop length, 2 … 8 slots.
    public let loop: Int
    /// The start schedule's holds: exactly `loop` sorted, distinct lists of pendulum indices.
    public let startHolds: [[Int]]
    /// The locked pendulums, sorted and distinct, at most n − 1; their holds stay those of the start.
    public let locked: [Int]
    /// The horizon, 1 … 120: the run covers ticks 0 … horizon.
    public let horizon: Int
    /// The target window [first, last], 0 ≤ first ≤ last ≤ horizon.
    public let window: [Int]
    /// The edit budget, 1 … 40: one edit per toggle.
    public let budget: Int
    /// True only in negative fixtures: no schedule synchronizes the bobs, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(n² + loop · n) for the checks (at most 4 pendulums and 8 slots) plus one physical judgement of the
    /// start (at most 480 shuttle steps and 726 pair tests). Deterministic.
    /// - Throws: the first ``PendulumTimeglassError`` in that order.
    public init(version: Int = 1, id: String, width: Int, pivots: [Int], amplitudes: [Int], offsets: [Int],
                directions: [Int], marks: [Int], loop: Int, startHolds: [[Int]], locked: [Int] = [], horizon: Int,
                window: [Int], budget: Int, certifiedImpossible: Bool = false) throws(PendulumTimeglassError) {
        try Self.check(version: version, id: id, width: width, pivots: pivots, amplitudes: amplitudes,
                       offsets: offsets, directions: directions, marks: marks, loop: loop, startHolds: startHolds,
                       locked: locked, horizon: horizon, window: window, budget: budget)
        self.version = version
        self.id = id
        self.width = width
        self.pivots = pivots
        self.amplitudes = amplitudes
        self.offsets = offsets
        self.directions = directions
        self.marks = marks
        self.loop = loop
        self.startHolds = startHolds
        self.locked = locked
        self.horizon = horizon
        self.window = window
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        let start: TimeglassSchedule = startSchedule
        if case let .synced(tick) = PendulumTimeglassRun.physicalJudge(self, start) {
            throw PendulumTimeglassError(.startSolved, detail: "start " + start.line + " synced at tick \(tick)")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, width, pivots, amplitudes, offsets, directions, marks, loop, startHolds, locked, horizon,
             window, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``PendulumTimeglassError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw PendulumTimeglassError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      width: try container.decode(Int.self, forKey: .width),
                      pivots: try container.decode([Int].self, forKey: .pivots),
                      amplitudes: try container.decode([Int].self, forKey: .amplitudes),
                      offsets: try container.decode([Int].self, forKey: .offsets),
                      directions: try container.decode([Int].self, forKey: .directions),
                      marks: try container.decode([Int].self, forKey: .marks),
                      loop: try container.decode(Int.self, forKey: .loop),
                      startHolds: try container.decode([[Int]].self, forKey: .startHolds),
                      locked: try container.decode([Int].self, forKey: .locked),
                      horizon: try container.decode(Int.self, forKey: .horizon),
                      window: try container.decode([Int].self, forKey: .window),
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
    /// - Throws: a ``PendulumTimeglassError`` with reason code "r3-g19.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g19.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        let level: PendulumTimeglassLevel
        do {
            level = try JSONDecoder().decode(PendulumTimeglassLevel.self, from: data)
        } catch {
            if let refusal = error as? PendulumTimeglassError { throw refusal }
            throw PendulumTimeglassError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw PendulumTimeglassError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The number of pendulums, 1 … 4 for a checked level. Cost: O(1).
    public var pendulumCount: Int {
        pivots.count
    }

    /// The free pendulums: indices that are not locked, ascending (1 … 4 of them for a checked level).
    /// Cost: O(pendulums · locked). Deterministic.
    public var freePendulums: [Int] {
        var result: [Int] = []
        for pendulum in 0..<pendulumCount where !locked.contains(pendulum) { result.append(pendulum) }
        return result
    }

    /// The start schedule: the stored ``startHolds``. Cost: O(loop).
    public var startSchedule: TimeglassSchedule {
        TimeglassSchedule(holds: startHolds)
    }

    /// The start shuttle of `pendulum` (its amplitude, start offset and start direction as a shared `ShuttleStep`);
    /// nil outside 0 ..< ``pendulumCount`` (a checked level's values always form a shuttle).
    ///
    /// Cost: O(1). Deterministic; never traps.
    public func startShuttle(_ pendulum: Int) -> ShuttleStep? {
        guard pendulum >= 0, pendulum < pendulumCount else { return nil }
        return ShuttleStep(amplitude: amplitudes[pendulum], offset: offsets[pendulum],
                           direction: directions[pendulum])
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, width: Int, pivots: [Int], amplitudes: [Int],
                              offsets: [Int], directions: [Int], marks: [Int], loop: Int, startHolds: [[Int]],
                              locked: [Int], horizon: Int, window: [Int],
                              budget: Int) throws(PendulumTimeglassError) {
        guard version == schemaVersion else { throw PendulumTimeglassError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw PendulumTimeglassError(.id, detail: "id \(id)")
        }
        guard width >= minWidth, width <= maxWidth else {
            throw PendulumTimeglassError(.width, detail: "width \(width)")
        }
        try checkPendulums(width: width, pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                           directions: directions, marks: marks)
        let count: Int = pivots.count
        guard loop >= minLoop, loop <= maxLoop else { throw PendulumTimeglassError(.loop, detail: "loop \(loop)") }
        guard startHolds.count == loop else {
            throw PendulumTimeglassError(.holds, detail: "hold lists \(startHolds.count) for loop \(loop)")
        }
        for slot in 0..<startHolds.count {
            try checkIndices(startHolds[slot], count: count, code: .holds, name: "slot \(slot) holds")
        }
        try checkIndices(locked, count: count, code: .locked, name: "locked")
        guard locked.count < count else { throw PendulumTimeglassError(.locked, detail: "every pendulum locked") }
        guard horizon >= 1, horizon <= maxHorizon else {
            throw PendulumTimeglassError(.horizon, detail: "horizon \(horizon)")
        }
        guard window.count == 2 else { throw PendulumTimeglassError(.window, detail: "window entries \(window.count)") }
        guard window[0] >= 0, window[0] <= window[1], window[1] <= horizon else {
            throw PendulumTimeglassError(.window, detail: "window " + CurriculumText.joined(window)
                                            + " for horizon \(horizon)")
        }
        guard budget >= 1, budget <= maxBudget else {
            throw PendulumTimeglassError(.budget, detail: "budget \(budget)")
        }
        var positions: [Int] = []
        for pendulum in 0..<count { positions.append(pivots[pendulum] + offsets[pendulum]) }
        if let contact = BodyContact.first(previous: nil, current: positions) {
            let place: Int = positions[contact.first]
            throw PendulumTimeglassError(.startContact, detail: "p\(contact.first) and p\(contact.second) share "
                                            + "position \(place) at tick 0")
        }
    }

    /// Refuses, rule by rule over every pendulum: the pendulum count and list lengths ("pendulums"), an amplitude
    /// outside 1 … 4 ("amplitudes"), a track leaving the line ("tracks"), an offset outside −A … +A ("offsets"), a
    /// direction other than ±1 or pointing outward at an end ("directions"), repeated marks or a mark off its track
    /// ("marks"). Every comparison is formed so that no value overflows.
    private static func checkPendulums(width: Int, pivots: [Int], amplitudes: [Int], offsets: [Int],
                                       directions: [Int], marks: [Int]) throws(PendulumTimeglassError) {
        let count: Int = pivots.count
        guard count >= 1, count <= maxPendulums else {
            throw PendulumTimeglassError(.pendulums, detail: "pendulums \(count)")
        }
        let lengths: [Int] = [amplitudes.count, offsets.count, directions.count, marks.count]
        for length in lengths where length != count {
            let detail: String = "pendulum lists \(count)/" + CurriculumText.joined(lengths)
            throw PendulumTimeglassError(.pendulums, detail: detail)
        }
        for pendulum in 0..<count where amplitudes[pendulum] < 1 || amplitudes[pendulum] > maxAmplitude {
            throw PendulumTimeglassError(.amplitudes, detail: "p\(pendulum) amplitude \(amplitudes[pendulum])")
        }
        for pendulum in 0..<count {
            let pivot: Int = pivots[pendulum]
            let amplitude: Int = amplitudes[pendulum]
            guard pivot >= amplitude, pivot <= width - 1 - amplitude else {
                throw PendulumTimeglassError(.tracks, detail: "p\(pendulum) pivot \(pivot) amplitude \(amplitude) "
                                                + "on width \(width)")
            }
        }
        for pendulum in 0..<count where offsets[pendulum] < -amplitudes[pendulum]
            || offsets[pendulum] > amplitudes[pendulum] {
            throw PendulumTimeglassError(.offsets, detail: "p\(pendulum) offset \(offsets[pendulum])")
        }
        for pendulum in 0..<count {
            let direction: Int = directions[pendulum]
            let offset: Int = offsets[pendulum]
            let amplitude: Int = amplitudes[pendulum]
            let outward: Bool = (offset == amplitude && direction == 1) || (offset == -amplitude && direction == -1)
            guard direction == 1 || direction == -1, !outward else {
                throw PendulumTimeglassError(.directions, detail: "p\(pendulum) direction \(direction) "
                                                + "at offset \(offset)")
            }
        }
        for pendulum in 0..<count {
            for other in 0..<pendulum where marks[other] == marks[pendulum] {
                throw PendulumTimeglassError(.marks, detail: "p\(other) and p\(pendulum) share mark \(marks[pendulum])")
            }
        }
        for pendulum in 0..<count {
            let mark: Int = marks[pendulum]
            let pivot: Int = pivots[pendulum]
            let amplitude: Int = amplitudes[pendulum]
            guard mark >= pivot - amplitude, mark <= pivot + amplitude else {
                throw PendulumTimeglassError(.marks, detail: "p\(pendulum) mark \(mark) is off its track")
            }
        }
    }

    /// Refuses (`code`) an index list that is not strictly ascending (unsorted or repeated) or names no pendulum
    /// (0 … count − 1).
    private static func checkIndices(_ indices: [Int], count: Int, code: PendulumTimeglassError.Code,
                                     name: String) throws(PendulumTimeglassError) {
        for position in 1..<max(indices.count, 1) where indices[position] <= indices[position - 1] {
            throw PendulumTimeglassError(code, detail: name + " order")
        }
        for pendulum in indices where pendulum < 0 || pendulum >= count {
            throw PendulumTimeglassError(code, detail: name + " \(pendulum) is not a pendulum")
        }
    }
}
