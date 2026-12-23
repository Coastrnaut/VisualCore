// SurfaceSonataLevel — feature R03-G14-01 T-R03G1401-009 (FR-R03G1401-001 … 004; SC-R03G1401-001, 002; spec
// decisions 1, 7, 8; data-model.md; contract
// specs/r03-g14-01-domain-rules-normalized-action-cont/contracts/surface-sonata-core.md). An immutable, checked Surface
// Sonata level: a membrane of 24 samples summed from 1 … 4 patches (amplitude, start frequency and start phase each),
// the pinned patches, 1 … 4 beads on distinct samples, one cradle per bead, the move budget and the
// `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); 1 … 4 patches, the amplitude,
// frequency and phase lists of equal length; amplitude 1 … 4; frequency 1 … 4; phase 0 … 11 (twelfths of a turn);
// pinned sorted, distinct patch indices with 1 … 3 patches not pinned; 1 … 4 beads, distinct, each 0 … 23, in any
// order (the stored order is the bead order); one cradle per bead, start 0 … 23, length 1 … 6 (a cradle may wrap past
// sample 23); budget 1 … 60; the start setting does not solve.
//
// Validation order (data-model.md): version, id, patches, amplitude, frequency, phase, pinned, beads, cradle, budget,
// startSolved. The first bad value throws a ``SurfaceSonataError`` whose `reasonCode` is "r3-g14." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `amplitudes`, `beads`, `budget`, `certifiedImpossible`, `cradleLengths`, `cradleStarts`, `frequencies`, `id`,
// `phases`, `pinned`, `version`. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order:
// unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or mistyped field →
// "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical encoding of the decoded
// level (an unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on
// Spectrum Garden (R03-G13-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct SurfaceSonataError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 11 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// No patch, more than 4 patches, or amplitude, frequency and phase lists of unequal length.
        case patches
        /// An amplitude lies outside 1 … 4.
        case amplitude
        /// A start frequency lies outside 1 … 4.
        case frequency
        /// A start phase lies outside 0 … 11.
        case phase
        /// The pinned list is unsorted, repeats or names no patch, or leaves no or more than 3 patches turnable.
        case pinned
        /// No bead, more than 4 beads, a repeated bead or a bead outside 0 … 23.
        case beads
        /// Not one cradle start and one cradle length per bead, a start outside 0 … 23 or a length outside 1 … 6.
        case cradle
        /// The budget lies outside 1 … 60.
        case budget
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

    /// The stable reason code "r3-g14." + the code's raw value (for example "r3-g14.cradle"). Cost: O(1).
    public var reasonCode: String { "r3-g14." + code.rawValue }
}

/// A setting of the membrane: the frequency and the phase of every patch, in the level's patch order (pinned patches
/// keep the level's values).
///
/// Range (for settings of a level): one frequency 1 … 4 and one phase 0 … 11 per patch. The membrane never traps on
/// other values. Encodes as {"frequencies": […], "phases": […]}. Cost: O(patches). Deterministic.
public struct SonataSetting: Sendable, Hashable, Codable {
    /// One frequency per patch, in patch order.
    public var frequencies: [Int]
    /// One phase (twelfths of a turn) per patch, in patch order.
    public var phases: [Int]

    /// The setting of `frequencies` and `phases`, unchecked. Cost: O(patches).
    public init(frequencies: [Int], phases: [Int]) {
        self.frequencies = frequencies
        self.phases = phases
    }

    /// The canonical text line for digests: "f<k>=<frequency>,p<k>=<phase>" for every patch k in order, joined by
    /// ";" (for example "f0=4,p0=2;f1=1,p1=3;f2=2,p2=1"). Entries past the shorter list are left out.
    /// Cost: O(patches). Deterministic.
    public var line: String {
        var parts: [String] = []
        for patch in 0..<min(frequencies.count, phases.count) {
            let frequency: String = "f\(patch)=\(frequencies[patch])"
            parts.append(frequency + ",p\(patch)=\(phases[patch])")
        }
        return parts.joined(separator: ";")
    }
}

/// A checked Surface Sonata level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Samples are ring positions 0 … 23 (sample 23 is followed by sample 0). `Codable`: encoding writes the stored form
/// of the file header; decoding re-checks every rule and throws a ``SurfaceSonataError``. ``decode(_:)``
/// additionally accepts only canonical bytes.
public struct SurfaceSonataLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The number of samples on the membrane ring: 24.
    public static let samples: Int = 24
    /// The most patches a level may have: 4.
    public static let maxPatches: Int = 4
    /// The most beads a level may have: 4.
    public static let maxBeads: Int = 4
    /// The most turnable (unpinned) patches a level may have: 3 (48³ = 110,592 settings, decision 8).
    public static let maxTurnable: Int = 3
    /// The largest move budget: 60.
    public static let maxBudget: Int = 60
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The number of phase steps of a patch dial: 12 (twelfths of a turn).
    public static let phaseCount: Int = 12
    /// The amplitude range: 1 … 4.
    public static let amplitudeRange: ClosedRange<Int> = 1...4
    /// The frequency range: 1 … 4 (the frequency dial stops at both ends).
    public static let frequencyRange: ClosedRange<Int> = 1...4
    /// The phase range: 0 … 11 (the phase dial wraps).
    public static let phaseRange: ClosedRange<Int> = 0...11
    /// The cradle length range: 1 … 6 samples.
    public static let cradleLengthRange: ClosedRange<Int> = 1...6
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The amplitude of every patch, 1 … 4, in patch order (fixed by the level).
    public let amplitudes: [Int]
    /// The start frequency of every patch, 1 … 4, in patch order.
    public let frequencies: [Int]
    /// The start phase of every patch, 0 … 11, in patch order.
    public let phases: [Int]
    /// The pinned patches, sorted and distinct; they never turn.
    public let pinned: [Int]
    /// The start sample of every bead, 0 … 23, distinct; the stored order is the bead order.
    public let beads: [Int]
    /// The first sample of every bead's cradle, 0 … 23, in bead order.
    public let cradleStarts: [Int]
    /// The length of every bead's cradle, 1 … 6 samples, in bead order (the cradle may wrap past sample 23).
    public let cradleLengths: [Int]
    /// The move budget, 1 … 60: one move per dial step.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(patches + beads²) for the checks plus one judgement of the start (24 samples, at most 4 beads).
    /// Deterministic.
    /// - Throws: the first ``SurfaceSonataError`` in that order.
    public init(version: Int = 1, id: String, amplitudes: [Int], frequencies: [Int], phases: [Int], pinned: [Int],
                beads: [Int], cradleStarts: [Int], cradleLengths: [Int], budget: Int,
                certifiedImpossible: Bool = false) throws(SurfaceSonataError) {
        try Self.check(version: version, id: id, amplitudes: amplitudes, frequencies: frequencies, phases: phases,
                       pinned: pinned, beads: beads, cradleStarts: cradleStarts, cradleLengths: cradleLengths,
                       budget: budget)
        self.version = version
        self.id = id
        self.amplitudes = amplitudes
        self.frequencies = frequencies
        self.phases = phases
        self.pinned = pinned
        self.beads = beads
        self.cradleStarts = cradleStarts
        self.cradleLengths = cradleLengths
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        guard SurfaceSonataMembrane.physicalJudge(self, startSetting) != .solved else {
            throw SurfaceSonataError(.startSolved, detail: "start \(startSetting.line) solves")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, amplitudes, frequencies, phases, pinned, beads, cradleStarts, cradleLengths, budget,
             certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``SurfaceSonataError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw SurfaceSonataError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      amplitudes: try container.decode([Int].self, forKey: .amplitudes),
                      frequencies: try container.decode([Int].self, forKey: .frequencies),
                      phases: try container.decode([Int].self, forKey: .phases),
                      pinned: try container.decode([Int].self, forKey: .pinned),
                      beads: try container.decode([Int].self, forKey: .beads),
                      cradleStarts: try container.decode([Int].self, forKey: .cradleStarts),
                      cradleLengths: try container.decode([Int].self, forKey: .cradleLengths),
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
    /// - Throws: a ``SurfaceSonataError`` with reason code "r3-g14.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g14.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(SurfaceSonataError) -> SurfaceSonataLevel {
        let level: SurfaceSonataLevel
        do {
            level = try JSONDecoder().decode(SurfaceSonataLevel.self, from: data)
        } catch {
            if let refusal = error as? SurfaceSonataError { throw refusal }
            throw SurfaceSonataError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw SurfaceSonataError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The turnable patches: the patches that are not pinned, ascending; 1 … 3 for a checked level. These are the
    /// search variables and the patches whose dials a player turns. Cost: O(patches · pinned). Deterministic.
    public var turnablePatches: [Int] {
        var result: [Int] = []
        for patch in 0..<amplitudes.count where !pinned.contains(patch) { result.append(patch) }
        return result
    }

    /// The start setting: ``frequencies`` and ``phases`` as given. Cost: O(patches).
    public var startSetting: SonataSetting {
        SonataSetting(frequencies: frequencies, phases: phases)
    }

    /// The number of settings of the turnable patches: 48^(turnable patches), 48 … 110,592 for a checked level. Every
    /// one is reachable by dial steps. Cost: O(patches · pinned). Deterministic.
    public var settingCount: Int {
        var count: Int = 1
        for _ in turnablePatches { count *= SurfaceSonataMembrane.domainSize }
        return count
    }

    /// Whether `sample` lies in the cradle of bead `bead`: (sample − cradle start) wrapped onto the ring is below the
    /// cradle length (so a cradle may wrap past sample 23). False for a bead index outside the beads or a sample
    /// outside 0 … 23. Cost: O(1). Deterministic.
    public func inCradle(bead: Int, sample: Int) -> Bool {
        guard bead >= 0, bead < beads.count, bead < cradleStarts.count, bead < cradleLengths.count,
              sample >= 0, sample < Self.samples else { return false }
        let offset: Int = RingTurns.wrapped(sample - cradleStarts[bead], count: Self.samples)
        return offset < cradleLengths[bead]
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, amplitudes: [Int], frequencies: [Int], phases: [Int],
                              pinned: [Int], beads: [Int], cradleStarts: [Int], cradleLengths: [Int],
                              budget: Int) throws(SurfaceSonataError) {
        guard version == schemaVersion else { throw SurfaceSonataError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw SurfaceSonataError(.id, detail: "id \(id)")
        }
        let count: Int = amplitudes.count
        guard count >= 1, count <= maxPatches else { throw SurfaceSonataError(.patches, detail: "patches \(count)") }
        guard frequencies.count == count, phases.count == count else {
            let lengths: String = "\(count)/\(frequencies.count)/\(phases.count)"
            throw SurfaceSonataError(.patches, detail: "patch lists " + lengths)
        }
        try checkRange(amplitudes, amplitudeRange, code: .amplitude, kind: "amplitude")
        try checkRange(frequencies, frequencyRange, code: .frequency, kind: "frequency")
        try checkRange(phases, phaseRange, code: .phase, kind: "phase")
        guard isStrictlyIncreasing(pinned) else { throw SurfaceSonataError(.pinned, detail: "pinned order") }
        for patch in pinned where patch < 0 || patch >= count {
            throw SurfaceSonataError(.pinned, detail: "pinned \(patch) is not a patch")
        }
        let turnable: Int = count - pinned.count
        guard turnable >= 1, turnable <= maxTurnable else {
            throw SurfaceSonataError(.pinned, detail: "turnable patches \(turnable)")
        }
        try checkBeads(beads)
        guard cradleStarts.count == beads.count, cradleLengths.count == beads.count else {
            let lengths: String = "\(beads.count)/\(cradleStarts.count)/\(cradleLengths.count)"
            throw SurfaceSonataError(.cradle, detail: "cradle lists " + lengths)
        }
        try checkRange(cradleStarts, 0...(samples - 1), code: .cradle, kind: "cradle start")
        try checkRange(cradleLengths, cradleLengthRange, code: .cradle, kind: "cradle length")
        guard budgetRange.contains(budget) else { throw SurfaceSonataError(.budget, detail: "budget \(budget)") }
    }

    /// Refuses ("beads") a bead list that is empty, longer than 4, repeated or holds a sample outside 0 … 23.
    private static func checkBeads(_ beads: [Int]) throws(SurfaceSonataError) {
        guard beads.count >= 1, beads.count <= maxBeads else {
            throw SurfaceSonataError(.beads, detail: "beads \(beads.count)")
        }
        for index in 0..<beads.count {
            guard beads[index] >= 0, beads[index] < samples else {
                throw SurfaceSonataError(.beads, detail: "bead \(index) on \(beads[index])")
            }
            for other in 0..<index where beads[other] == beads[index] {
                throw SurfaceSonataError(.beads, detail: "beads \(other) and \(index) share \(beads[index])")
            }
        }
    }

    /// Refuses (`code`) a value list holding a value outside `range`.
    private static func checkRange(_ values: [Int], _ range: ClosedRange<Int>, code: SurfaceSonataError.Code,
                                   kind: String) throws(SurfaceSonataError) {
        for index in 0..<values.count where !range.contains(values[index]) {
            throw SurfaceSonataError(code, detail: "\(kind) \(index) is \(values[index])")
        }
    }

    /// Whether `values` is strictly increasing (so sorted and distinct); true for zero or one value.
    private static func isStrictlyIncreasing(_ values: [Int]) -> Bool {
        for position in 1..<max(values.count, 1) where values[position] <= values[position - 1] { return false }
        return true
    }
}
