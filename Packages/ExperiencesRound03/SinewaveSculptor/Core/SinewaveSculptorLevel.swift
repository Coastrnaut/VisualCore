// SinewaveSculptorLevel — feature R03-G11-01 T-R03G1101-008 (FR-R03G1101-001 … 003, 005; SC-R03G1101-001, 002;
// spec decisions 2, 3, 5, 9, clarification 3; data-model.md; contract
// specs/r03-g11-01-domain-rules-normalized-action-cont/contracts/sinewave-sculptor-core.md). An immutable, checked
// Sinewave Sculptor level: the harmonics (each a small circle of fixed frequency whose amplitude and phase are dials),
// the ordered windows the loop must pass through, the voids its edges must not touch, the move budget and the
// `certifiedImpossible` flag of negative fixtures. Also the setting (every harmonic's amplitude and phase).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); harmonics 1 … 6, each with a
// frequency −6 … 6 other than 0 and distinct from every earlier harmonic's, allowed amplitudes sorted, distinct,
// within 0 … 8, containing the start amplitude and at least one value above 0, allowed phases sorted, distinct,
// within 0 … 23 and containing the start phase; reach (the sum of the harmonics' largest allowed amplitudes) at most
// 16, so every coordinate lies within −512 … 512; windows 1 … 8 and voids 0 … 8, each an inclusive box with
// −512 ≤ lo ≤ hi ≤ 512 on both axes; budget 1 … 60; at most 1,000,000 settings (the product of the adjustable dials'
// list sizes); `certifiedImpossible` only with at least one adjustable dial.
//
// Validation order (plan §Fail-closed paths): version, id, harmonicCount, each harmonic in index order (frequency:
// range, not 0, distinct from the earlier harmonics; then amplitude; then phase), reach, windowCount, each window in
// index order (window), voidCount, each void in index order (void), budget, settings, impossibleFlag. The first bad
// value throws a ``SinewaveSculptorError`` whose `reasonCode` is "r3-g11." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `harmonics`, `id`, `version`, `voids`, `windows`; a harmonic is
// {allowedAmplitudes, allowedPhases, amplitude, frequency, phase}, a box {xHi, xLo, yHi, yLo}. The fingerprint is
// `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version
// other than 1 → "version"; a missing or mistyped field → "encoding" ("unreadable"); the validation order above; bytes
// that differ from the canonical encoding of the decoded level (an unknown key, whitespace, another key order or line
// ending) → "encoding" ("noncanonical"). Modelled on Standing Wave Garden (R03-G10-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct SinewaveSculptorError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 14 load-time codes of data-model.md, then `encoding` for bytes that do not decode or are
    /// not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The harmonic count lies outside 1 … 6.
        case harmonicCount
        /// A frequency lies outside −6 … 6, is 0 or repeats an earlier harmonic's frequency.
        case frequency
        /// An allowed amplitude list is unsorted, repeats, leaves 0 … 8, misses the start or has no value above 0.
        case amplitude
        /// An allowed phase list is unsorted, repeats, leaves 0 … 23 or misses the start.
        case phase
        /// The sum of the harmonics' largest allowed amplitudes exceeds 16.
        case reach
        /// The window count lies outside 1 … 8.
        case windowCount
        /// A window breaks −512 ≤ lo ≤ hi ≤ 512 on an axis.
        case window
        /// More than 8 voids.
        case voidCount
        /// A void breaks −512 ≤ lo ≤ hi ≤ 512 on an axis.
        case void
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
    /// A short human-readable account of the refused value (for example "harmonic 1 frequency 0" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g11." + the code's raw value (for example "r3-g11.window"). Cost: O(1).
    public var reasonCode: String { "r3-g11." + code.rawValue }
}

/// A checked Sinewave Sculptor level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// `Codable`: encoding writes the stored form of the file header; decoding re-checks every rule and throws a
/// ``SinewaveSculptorError``. ``decode(_:)`` additionally accepts only canonical bytes.
public struct SinewaveSculptorLevel: Codable, Sendable, Hashable {
    /// One harmonic: a circle turning `frequency` times per loop (negative frequencies the other way), with an
    /// amplitude dial that stops at its list's ends and a phase dial that turns on its list as a ring.
    ///
    /// Ranges (checked by the level): `frequency` −6 … 6, not 0, distinct across the level; `allowedAmplitudes`
    /// sorted, distinct, within 0 … 8, containing `amplitude` and a value above 0; `allowedPhases` sorted, distinct,
    /// within 0 … 23 and containing `phase`. Encodes as {allowedAmplitudes, allowedPhases, amplitude, frequency,
    /// phase}. Cost: O(|allowed|). Deterministic.
    public struct Harmonic: Codable, Sendable, Hashable {
        /// The whole number of turns per loop, −6 … 6, not 0 (fixed).
        public let frequency: Int
        /// The start amplitude, 0 … 8 (0: silent, not part of the loop yet).
        public let amplitude: Int
        /// The amplitudes the dial steps over, sorted and distinct (no wrap at either end).
        public let allowedAmplitudes: [Int]
        /// The start phase in 15° steps, 0 … 23.
        public let phase: Int
        /// The phases the dial turns over (a ring), sorted and distinct.
        public let allowedPhases: [Int]

        /// The harmonic of `frequency` starting at `amplitude` over `allowedAmplitudes` and at `phase` over
        /// `allowedPhases`, unchecked (levels check it). Cost: O(|allowed|).
        public init(frequency: Int, amplitude: Int, allowedAmplitudes: [Int], phase: Int, allowedPhases: [Int]) {
            self.frequency = frequency
            self.amplitude = amplitude
            self.allowedAmplitudes = allowedAmplitudes
            self.phase = phase
            self.allowedPhases = allowedPhases
        }

        /// Whether the amplitude dial moves: more than one allowed amplitude. Cost: O(1).
        public var isAmplitudeAdjustable: Bool { allowedAmplitudes.count > 1 }

        /// Whether the phase dial turns: more than one allowed phase. Cost: O(1).
        public var isPhaseAdjustable: Bool { allowedPhases.count > 1 }

        /// The largest allowed amplitude (the last entry of the sorted list; the start amplitude for an empty list,
        /// which no checked level has). Cost: O(1).
        public var largestAmplitude: Int { allowedAmplitudes.last ?? amplitude }
    }

    /// One inclusive integer box: a window the loop must pass through or a void its edges must not touch.
    ///
    /// Ranges (checked by the level): −512 ≤ `xLo` ≤ `xHi` ≤ 512 and −512 ≤ `yLo` ≤ `yHi` ≤ 512. Encodes as {xHi,
    /// xLo, yHi, yLo}. Cost: O(1). Deterministic.
    public struct Box: Codable, Sendable, Hashable {
        /// The lowest x inside the box.
        public let xLo: Int
        /// The highest x inside the box.
        public let xHi: Int
        /// The lowest y inside the box.
        public let yLo: Int
        /// The highest y inside the box.
        public let yHi: Int

        /// The box `xLo` … `xHi` × `yLo` … `yHi` (inclusive), unchecked (levels check it). Cost: O(1).
        public init(xLo: Int, xHi: Int, yLo: Int, yHi: Int) {
            self.xLo = xLo
            self.xHi = xHi
            self.yLo = yLo
            self.yHi = yHi
        }

        /// The shared box of the same bounds (`GridBox2`), used for containment, overlap and the exact segment test;
        /// nil only for a box the level refuses (lo > hi on an axis). Not stored. Cost: O(1). Deterministic.
        public var gridBox: GridBox2? { GridBox2(xLo: xLo, xHi: xHi, yLo: yLo, yHi: yHi) }
    }

    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The samples (and edges) of the loop: 24, one per 15° (decision 2).
    public static let sampleCount: Int = 24
    /// The scale of the cosine table: 32 (decision 2).
    public static let tableScale: Int = 32
    /// The largest reach (the sum of the harmonics' largest allowed amplitudes): 16 (decision 9).
    public static let maxReach: Int = 16
    /// The most settings a level may have: 1,000,000 (inside `FairnessBudget.maxNodes`; decision 9).
    public static let maxSettings: Int = 1_000_000
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The harmonic count range: 1 … 6.
    public static let harmonicRange: ClosedRange<Int> = 1...6
    /// The frequency range: −6 … 6 (0 excluded).
    public static let frequencyRange: ClosedRange<Int> = -6...6
    /// The amplitude range: 0 … 8.
    public static let amplitudeRange: ClosedRange<Int> = 0...8
    /// The phase range in 15° steps: 0 … 23.
    public static let phaseRange: ClosedRange<Int> = 0...23
    /// The coordinate range of windows and voids: −512 … 512.
    public static let coordinateRange: ClosedRange<Int> = -512...512
    /// The window count range: 1 … 8.
    public static let windowRange: ClosedRange<Int> = 1...8
    /// The most voids: 8.
    public static let maxVoids: Int = 8
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The harmonics, 1 … 6, in stored order (the order of the control ids and of the search variables).
    public let harmonics: [Harmonic]
    /// The windows, 1 … 8, in the order the loop must meet them (from any start).
    public let windows: [Box]
    /// The voids, 0 … 8, judged in stored order.
    public let voids: [Box]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(harmonics · (harmonics + |allowed|) + windows + voids). Deterministic.
    /// - Throws: the first ``SinewaveSculptorError`` in that order.
    public init(version: Int = 1, id: String, harmonics: [Harmonic], windows: [Box], voids: [Box] = [], budget: Int,
                certifiedImpossible: Bool = false) throws(SinewaveSculptorError) {
        try Self.check(version: version, id: id, harmonics: harmonics, windows: windows, voids: voids, budget: budget,
                       certifiedImpossible: certifiedImpossible)
        self.version = version
        self.id = id
        self.harmonics = harmonics
        self.windows = windows
        self.voids = voids
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, harmonics, windows, voids, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``SinewaveSculptorError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw SinewaveSculptorError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      harmonics: try container.decode([Harmonic].self, forKey: .harmonics),
                      windows: try container.decode([Box].self, forKey: .windows),
                      voids: try container.decode([Box].self, forKey: .voids),
                      budget: try container.decode(Int.self, forKey: .budget),
                      certifiedImpossible: try container.decode(Bool.self, forKey: .certifiedImpossible))
    }

    /// Every harmonic's start amplitude and start phase, fixed dials included. Cost: O(harmonics). Deterministic.
    public var startSetting: LoopSetting {
        var amplitudes: [Int] = []
        var phases: [Int] = []
        for harmonic in harmonics {
            amplitudes.append(harmonic.amplitude)
            phases.append(harmonic.phase)
        }
        return LoopSetting(amplitudes: amplitudes, phases: phases)
    }

    /// The number of settings: the product over the harmonics' amplitude and phase dials of the allowed list's size
    /// where it holds more than one entry; 1 when nothing moves. At most 1,000,000 for a checked level.
    /// Cost: O(harmonics). Deterministic.
    public var settingCount: Int {
        Self.settingCount(harmonics)
    }

    /// The reach: the sum of the harmonics' largest allowed amplitudes, at most 16 for a checked level, so every
    /// sample coordinate lies within ±32 · reach. Cost: O(harmonics). Deterministic.
    public var reach: Int {
        Self.reach(harmonics)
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
    /// - Throws: a ``SinewaveSculptorError`` with reason code "r3-g11.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g11.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(SinewaveSculptorError) -> SinewaveSculptorLevel {
        let level: SinewaveSculptorLevel
        do {
            level = try JSONDecoder().decode(SinewaveSculptorLevel.self, from: data)
        } catch {
            if let refusal = error as? SinewaveSculptorError { throw refusal }
            throw SinewaveSculptorError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw SinewaveSculptorError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Validation

    /// Every rule of the file header's order.
    private static func check(version: Int, id: String, harmonics: [Harmonic], windows: [Box], voids: [Box],
                              budget: Int, certifiedImpossible: Bool) throws(SinewaveSculptorError) {
        guard version == schemaVersion else { throw SinewaveSculptorError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw SinewaveSculptorError(.id, detail: "id \(id)")
        }
        guard harmonicRange.contains(harmonics.count) else {
            throw SinewaveSculptorError(.harmonicCount, detail: "harmonics \(harmonics.count)")
        }
        for index in 0..<harmonics.count {
            try checkHarmonic(harmonics[index], index: index, earlier: harmonics[0..<index])
        }
        let total: Int = reach(harmonics)
        guard total <= maxReach else { throw SinewaveSculptorError(.reach, detail: "reach \(total)") }
        guard windowRange.contains(windows.count) else {
            throw SinewaveSculptorError(.windowCount, detail: "windows \(windows.count)")
        }
        for index in 0..<windows.count where !boxIsValid(windows[index]) {
            throw SinewaveSculptorError(.window, detail: "window \(index)")
        }
        guard voids.count <= maxVoids else { throw SinewaveSculptorError(.voidCount, detail: "voids \(voids.count)") }
        for index in 0..<voids.count where !boxIsValid(voids[index]) {
            throw SinewaveSculptorError(.void, detail: "void \(index)")
        }
        guard budgetRange.contains(budget) else { throw SinewaveSculptorError(.budget, detail: "budget \(budget)") }
        let count: Int = settingCount(harmonics)
        guard count <= maxSettings else { throw SinewaveSculptorError(.settings, detail: "settings \(count)") }
        if certifiedImpossible {
            var moves: Bool = false
            for harmonic in harmonics where harmonic.isAmplitudeAdjustable || harmonic.isPhaseAdjustable {
                moves = true
            }
            guard moves else { throw SinewaveSculptorError(.impossibleFlag, detail: "no adjustable dial") }
        }
    }

    /// Refuses, in this order for one harmonic: a frequency outside −6 … 6, 0 or equal to an earlier harmonic's
    /// ("frequency"); a bad allowed amplitude list ("amplitude"); a bad allowed phase list ("phase").
    private static func checkHarmonic(_ harmonic: Harmonic, index: Int,
                                      earlier: ArraySlice<Harmonic>) throws(SinewaveSculptorError) {
        let frequency: Int = harmonic.frequency
        guard frequencyRange.contains(frequency), frequency != 0 else {
            throw SinewaveSculptorError(.frequency, detail: "harmonic \(index) frequency \(frequency)")
        }
        for other in earlier where other.frequency == frequency {
            throw SinewaveSculptorError(.frequency, detail: "harmonic \(index) repeats frequency \(frequency)")
        }
        let amplitudes: [Int] = harmonic.allowedAmplitudes
        var amplitudesValid: Bool = amplitudes.contains(harmonic.amplitude) && isStrictlyIncreasing(amplitudes)
        for value in amplitudes where !amplitudeRange.contains(value) { amplitudesValid = false }
        guard amplitudesValid, let largest = amplitudes.last, largest > 0 else {
            throw SinewaveSculptorError(.amplitude, detail: "harmonic \(index) allowed amplitudes")
        }
        var phasesValid: Bool = harmonic.allowedPhases.contains(harmonic.phase)
            && isStrictlyIncreasing(harmonic.allowedPhases)
        for value in harmonic.allowedPhases where !phaseRange.contains(value) { phasesValid = false }
        guard phasesValid else { throw SinewaveSculptorError(.phase, detail: "harmonic \(index) allowed phases") }
    }

    /// Whether −512 ≤ lo ≤ hi ≤ 512 on both axes of `box`.
    private static func boxIsValid(_ box: Box) -> Bool {
        coordinateRange.contains(box.xLo) && coordinateRange.contains(box.xHi) && box.xLo <= box.xHi
            && coordinateRange.contains(box.yLo) && coordinateRange.contains(box.yHi) && box.yLo <= box.yHi
    }

    /// Whether `values` is strictly increasing (so sorted and distinct); true for zero or one value.
    private static func isStrictlyIncreasing(_ values: [Int]) -> Bool {
        for position in 1..<max(values.count, 1) where values[position] <= values[position - 1] { return false }
        return true
    }

    /// The sum of the largest allowed amplitudes (see ``reach``). Called after every harmonic is checked (at most 6
    /// harmonics of at most 8 each). Cost: O(harmonics).
    static func reach(_ harmonics: [Harmonic]) -> Int {
        var total: Int = 0
        for harmonic in harmonics { total += harmonic.largestAmplitude }
        return total
    }

    /// The product of the adjustable list sizes (see ``settingCount``). Called after the harmonic checks: at most 6
    /// amplitude lists of at most 9 entries and 6 phase lists of at most 24, so the product stays below
    /// 216⁶ < 2⁶³ (no overflow). Cost: O(harmonics).
    static func settingCount(_ harmonics: [Harmonic]) -> Int {
        var count: Int = 1
        for harmonic in harmonics {
            if harmonic.isAmplitudeAdjustable { count *= harmonic.allowedAmplitudes.count }
            if harmonic.isPhaseAdjustable { count *= harmonic.allowedPhases.count }
        }
        return count
    }
}

/// A setting of the loop: every harmonic's amplitude and phase, fixed dials at their start.
///
/// Ranges (for settings of a level): one amplitude and one phase per harmonic, each from its allowed list. The loop
/// never traps on other values of the same shape. Encodes as {amplitudes, phases}. Cost: O(harmonics).
/// Deterministic.
public struct LoopSetting: Sendable, Hashable, Codable {
    /// One amplitude per harmonic, in harmonic order (values, not list indices).
    public var amplitudes: [Int]
    /// One phase per harmonic, in harmonic order (values in 15° steps, not list indices).
    public var phases: [Int]

    /// The setting of amplitudes `amplitudes` and phases `phases`, unchecked. Cost: O(harmonics).
    public init(amplitudes: [Int], phases: [Int]) {
        self.amplitudes = amplitudes
        self.phases = phases
    }

    /// The canonical text line for digests: "a=" + the amplitudes joined by "," + ";p=" + the phases joined by ","
    /// (for example "a=6,1,1;p=0,0,16"). Cost: O(harmonics). Deterministic.
    public var line: String {
        "a=" + CurriculumText.joined(amplitudes) + ";p=" + CurriculumText.joined(phases)
    }
}
