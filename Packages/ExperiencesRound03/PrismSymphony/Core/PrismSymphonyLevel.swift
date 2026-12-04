// PrismSymphonyLevel — feature R03-G03-01 T-R03G0301-007 (FR-R03G0301-001 … 003; SC-R03G0301-001, 002;
// clarifications 1 … 5 and the second pass; research D5, D6; contract
// specs/r03-g03-01-domain-rules-normalized-action-cont/contracts/prism-symphony-core.md). An immutable, checked Prism
// Symphony level: up to 24 glass prisms (fixed, one transfer, or adjustable, a sorted list of 2 … 11 transfers and a
// start index), exactly three voices A, B and C (a source hue and an ordered path of prisms), 1 … 6 chord junctions in
// play order, 0 … 32 listed neighbour pairs, the move budget and the hold length (5).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters; prisms 1 … 24, allowed transfers strictly increasing
// within 1 … 11 (1 entry fixed, 2 … 11 adjustable), start an index into them, at least one adjustable prism; voices
// exactly 3, source 0 … 11, path 1 … 12 existing prisms with no prism twice; junctions 1 … 6, `at` three positions
// k_A, k_B, k_C each 0 … its path length, root 0 … 11 or nil (any root), positions never decreasing from one junction
// to the next, no two junctions with the same three positions, the last at the three path ends; neighbour pairs
// 0 … 32, each joining positions of two different voices (voice 0 … 2, k 0 … path length), not listed twice in either
// order and not implied by a shared prism; budget 1 … 50. Validation order: id, prisms, voices, junctions,
// neighbours, budget (then, when decoding, schema first and hold last); the first bad value throws.
//
// Positions: VoicePosition(voice v, k) is the hue of voice v after the first k prisms of its path (k = 0 is the
// source). A prism at path index i (0-based) of voice v emits the position k = i + 1 of that voice. Implied pairs: for
// each prism in level order, the outgoing positions of the voices through it, as (A, B), (A, C), (B, C) for the voice
// pairs that both pass it.
//
// Stored form: JSON schema 1 (`JSONEncoder` with `.sortedKeys`, no whitespace) plus one LF, keys `budget`,
// `certifiedImpossible`, `hold`, `id`, `junctions`, `neighbours`, `prisms`, `schema`, `voices`; a prism is
// {allowed, start}, a voice {path, source}, a junction {at, kind, root} with the kind's raw name and `root` null for
// any root, a pair {a, b} of positions {k, voice}. The fingerprint is `StableHash.sha256Hex` of exactly those bytes.
// Decode order: unreadable JSON → `encoding("unreadable")`; schema other than 1 → `schema(n)`; a missing or mistyped
// field (an unknown chord kind included) → `encoding("unreadable")`; a value the initializer refuses → that error;
// hold other than 5 → `hold(n)`; bytes that differ from the canonical encoding of the decoded level (a missing `root`
// key included) → `encoding("noncanonical")`. Modelled on Ripple Clockwork (R03-G02-01).

import Foundation
import VisualCoreMath

/// One glass prism: it shifts the hue of every voice through it by `allowed[index]` steps (modulo 12).
///
/// Ranges (checked by the level): `allowed` 1 … 11 strictly increasing transfers within 1 … 11 (one entry: a fixed
/// prism with no control; 2 … 11 entries: an adjustable prism), `start` an index into `allowed` (0 for a fixed prism).
/// Cost: O(1). Deterministic.
public struct SpectralPrism: Sendable, Equatable, Codable {
    /// The allowed transfers in hue steps, strictly increasing within 1 … 11 (1 … 11 entries).
    public let allowed: [Int]
    /// The starting index into `allowed`.
    public let start: Int

    /// The prism over `allowed` starting at index `start`, unchecked (levels check it). Cost: O(1).
    public init(allowed: [Int], start: Int) {
        self.allowed = allowed
        self.start = start
    }

    /// Whether the player can turn the prism: true when `allowed` has 2 or more entries. Cost: O(1). Deterministic.
    public var isAdjustable: Bool { allowed.count >= 2 }
}

/// One voice: a waveform of light that starts at hue `source` and passes the prisms of `path` in order.
///
/// Ranges (checked by the level): `source` 0 … 11, `path` 1 … 12 existing prism indices with no prism twice. The voice
/// has the positions k = 0 … path length. Cost: O(1). Deterministic.
public struct SpectralVoice: Sendable, Equatable, Codable {
    /// The hue at position 0, 0 … 11.
    public let source: Int
    /// The prism indices the voice passes, in order (1 … 12, distinct).
    public let path: [Int]

    /// The voice from `source` along `path`, unchecked (levels check it). Cost: O(1).
    public init(source: Int, path: [Int]) {
        self.source = source
        self.path = path
    }
}

/// A position on a voice: the hue of voice `voice` after the first `k` prisms of its path.
///
/// Ranges (checked by the level where stored): `voice` 0 … 2 (A, B, C), `k` 0 … the voice's path length (0 is the
/// source). Ordered by voice, then k. Cost: O(1). Deterministic.
public struct VoicePosition: Sendable, Hashable, Codable, Comparable {
    /// The voice index: 0 (A), 1 (B) or 2 (C).
    public let voice: Int
    /// The number of prisms passed, 0 … path length.
    public let k: Int

    /// The position `k` of voice `voice`, unchecked. Cost: O(1).
    public init(voice: Int, k: Int) {
        self.voice = voice
        self.k = k
    }

    /// Orders by voice, then by k. Cost: O(1). Deterministic.
    public static func < (lhs: VoicePosition, rhs: VoicePosition) -> Bool {
        if lhs.voice != rhs.voice { return lhs.voice < rhs.voice }
        return lhs.k < rhs.k
    }
}

/// A chord junction: where the three voices meet at the positions `at` and must sound the chord `kind`, at the fixed
/// `root` or at any root when `root` is nil.
///
/// Ranges (checked by the level): `at` exactly three positions [k_A, k_B, k_C], each 0 … its voice's path length;
/// `root` 0 … 11 or nil. The voice order does not matter for the chord (it is a set). Stored with `root` null for any
/// root. Cost: O(1). Deterministic.
public struct ChordJunction: Sendable, Equatable, Codable {
    /// The position on each voice's path, [k_A, k_B, k_C].
    public let at: [Int]
    /// The chord kind the three hues must form.
    public let kind: ChordKind
    /// The fixed root 0 … 11, or nil for any root.
    public let root: Int?

    /// The junction at `at` with target `kind` and `root` (nil: any root), unchecked (levels check it). Cost: O(1).
    public init(at: [Int], kind: ChordKind, root: Int?) {
        self.at = at
        self.kind = kind
        self.root = root
    }

    /// The stored keys.
    private enum CodingKeys: String, CodingKey {
        case at, kind, root
    }

    /// Decodes {at, kind, root}; a missing or null `root` reads as any root (a missing key is then refused as
    /// non-canonical by ``PrismSymphonyLevel/decode(_:)``). Cost: O(1).
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        at = try container.decode([Int].self, forKey: .at)
        kind = try container.decode(ChordKind.self, forKey: .kind)
        root = try container.decodeIfPresent(Int.self, forKey: .root)
    }

    /// Encodes {at, kind, root}, writing `root` as null for any root. Cost: O(1). Deterministic.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(at, forKey: .at)
        try container.encode(kind, forKey: .kind)
        if let root {
            try container.encode(root, forKey: .root)
        } else {
            try container.encodeNil(forKey: .root)
        }
    }
}

/// Two voice positions that run side by side in space and must carry different hues.
///
/// Ranges (checked by the level for listed pairs): `a` and `b` on two different voices, each within its path. Cost:
/// O(1). Deterministic.
public struct NeighbourPair: Sendable, Equatable, Codable {
    /// The first position.
    public let a: VoicePosition
    /// The second position.
    public let b: VoicePosition

    /// The pair of `a` and `b`, unchecked. Cost: O(1).
    public init(a: VoicePosition, b: VoicePosition) {
        self.a = a
        self.b = b
    }

    /// Whether the pair joins the same two positions as `other`, in either order. Cost: O(1). Deterministic.
    func joinsSamePositions(as other: NeighbourPair) -> Bool {
        (a == other.a && b == other.b) || (a == other.b && b == other.a)
    }
}

/// The prism settings: one allowed-transfer index per prism, in level order.
///
/// This is the whole puzzle state (the move budget is not part of it). Ranges: `indices[p]` an index into prism p's
/// `allowed` (fixed prisms stay 0); the field reduces any integer modulo the list length. Cost: O(prisms).
public struct PrismSettings: Sendable, Hashable, Codable {
    /// The index of each prism into its allowed transfers, in level order.
    public var indices: [Int]

    /// The settings `indices`, unchecked. Cost: O(prisms).
    public init(indices: [Int]) {
        self.indices = indices
    }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
public enum PrismSymphonyError: Error, Sendable, Equatable {
    /// The stored schema is not 1 (the value found).
    case schema(Int)
    /// The id is not a lowercase slug [a-z0-9-] of 1 … 64 characters (the id found).
    case id(String)
    /// A prism is refused: `index` (the count itself for "count" and "adjustable") and "count", "allowed-count",
    /// "allowed-range", "allowed-order", "start" or "adjustable" (no prism has two or more transfers).
    case prism(index: Int, reason: String)
    /// A voice is refused: `index` (the count for "count") and "count", "source", "path-count", "path-prism" (a
    /// missing prism) or "path-repeat" (one prism twice).
    case voice(index: Int, reason: String)
    /// A junction is refused: `index` (the count for "count") and "count", "at-count", "position" (past its path's
    /// end or negative), "root", "order" (a position decreases from the previous junction), "duplicate" (the same three
    /// positions as an earlier junction) or "end" (the last junction is not at the three path ends).
    case junction(index: Int, reason: String)
    /// A neighbour pair is refused: `index` (the count for "count") and "count", "voice", "position", "same-voice",
    /// "duplicate" (an earlier pair in either order) or "implied" (a pair a shared prism already implies).
    case neighbour(index: Int, reason: String)
    /// The budget is outside 1 … 50 (the value found).
    case budget(Int)
    /// The stored hold is not 5 (the value found).
    case hold(Int)
    /// The stored bytes are unreadable ("unreadable") or not canonical ("noncanonical").
    case encoding(String)

    /// The stable reason code: "r3-g03.schema", "r3-g03.id", "r3-g03.prism", "r3-g03.voice", "r3-g03.junction",
    /// "r3-g03.neighbour", "r3-g03.budget", "r3-g03.hold" or "r3-g03.encoding". Cost: O(1).
    public var reasonCode: String {
        switch self {
        case .schema: "r3-g03.schema"
        case .id: "r3-g03.id"
        case .prism: "r3-g03.prism"
        case .voice: "r3-g03.voice"
        case .junction: "r3-g03.junction"
        case .neighbour: "r3-g03.neighbour"
        case .budget: "r3-g03.budget"
        case .hold: "r3-g03.hold"
        case .encoding: "r3-g03.encoding"
        }
    }
}

/// A checked Prism Symphony level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct PrismSymphonyLevel: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The resonance length in ticks a solved setting is shown for: 5 (reported, never waited for).
    public static let hold: Int = 5
    /// The number of voices: 3 (A, B, C).
    public static let voiceCount: Int = 3
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The prism count range: 1 … 24.
    public static let prismCounts: ClosedRange<Int> = 1...24
    /// The allowed-transfer list length range: 1 … 11 (1 fixed, 2 … 11 adjustable).
    public static let allowedCounts: ClosedRange<Int> = 1...11
    /// The transfer range in hue steps: 1 … 11.
    public static let transfers: ClosedRange<Int> = 1...11
    /// The hue range of sources and fixed roots: 0 … 11.
    public static let hues: ClosedRange<Int> = 0...11
    /// The path length range: 1 … 12 prisms.
    public static let pathLengths: ClosedRange<Int> = 1...12
    /// The junction count range: 1 … 6.
    public static let junctionCounts: ClosedRange<Int> = 1...6
    /// The listed neighbour pair count range: 0 … 32.
    public static let neighbourCounts: ClosedRange<Int> = 0...32
    /// The budget range in moves: 1 … 50.
    public static let budgets: ClosedRange<Int> = 1...50

    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The prisms, 1 … 24, in level order.
    public let prisms: [SpectralPrism]
    /// The three voices A, B, C.
    public let voices: [SpectralVoice]
    /// The chord junctions, 1 … 6, in play order (the last at the three path ends).
    public let junctions: [ChordJunction]
    /// The listed neighbour pairs, 0 … 32, in stored order (implied pairs are not listed).
    public let neighbours: [NeighbourPair]
    /// The move budget, 1 … 50.
    public let budget: Int
    /// True only in negative fixtures: a solver proved that no prism setting solves the level.
    public let certifiedImpossible: Bool

    /// Creates a checked level. Validation order: id, prisms, voices, junctions, neighbours, budget; the first bad
    /// value throws.
    ///
    /// Cost: O(prisms + voices · path² + junctions² + neighbours² + neighbours · implied). Deterministic.
    /// - Throws: the first ``PrismSymphonyError`` in that order.
    public init(id: String, prisms: [SpectralPrism], voices: [SpectralVoice], junctions: [ChordJunction],
                neighbours: [NeighbourPair], budget: Int,
                certifiedImpossible: Bool = false) throws(PrismSymphonyError) {
        try Self.checkID(id)
        try Self.checkPrisms(prisms)
        try Self.checkVoices(voices, prismCount: prisms.count)
        try Self.checkJunctions(junctions, voices: voices)
        try Self.checkNeighbours(neighbours, voices: voices,
                                 implied: Self.implied(prismCount: prisms.count, voices: voices))
        guard Self.budgets.contains(budget) else { throw .budget(budget) }
        self.id = id
        self.prisms = prisms
        self.voices = voices
        self.junctions = junctions
        self.neighbours = neighbours
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The settings at the level's start: each prism's `start`, in level order.
    ///
    /// Cost: O(prisms). Deterministic.
    public var startSettings: PrismSettings {
        var indices: [Int] = []
        for prism in prisms { indices.append(prism.start) }
        return PrismSettings(indices: indices)
    }

    /// The indices of the adjustable prisms (two or more transfers), in level order.
    ///
    /// Cost: O(prisms). Deterministic.
    public var adjustablePrisms: [Int] {
        var result: [Int] = []
        for index in 0..<prisms.count where prisms[index].isAdjustable { result.append(index) }
        return result
    }

    /// The neighbour pairs implied by shared prisms: for each prism in level order, the outgoing positions of the
    /// voices through it, as (A, B), (A, C), (B, C) for the voice pairs that both pass it (a = the lower voice).
    ///
    /// At most 3 per prism and 72 in all. Cost: O(prisms · path). Deterministic.
    public var impliedPairs: [NeighbourPair] {
        Self.implied(prismCount: prisms.count, voices: voices)
    }

    /// The canonical stored form: `JSONEncoder` with `.sortedKeys` (no whitespace) followed by one LF.
    ///
    /// Deterministic and identical on every platform (integers, booleans, null, ASCII strings only). Cost: O(size).
    public func encoded() -> Data {
        let stored: Stored = Stored(level: self)
        var data: Data
        do {
            data = try Self.encoder.encode(stored)
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``encoded()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(encoded()))
    }

    /// Decodes and re-checks a stored level. Order: unreadable JSON, schema, a missing or mistyped field, the
    /// initializer's rules, hold, canonical bytes.
    ///
    /// Cost: O(size). Deterministic.
    /// - Throws: ``PrismSymphonyError/encoding(_:)`` with "unreadable" or "noncanonical";
    ///   ``PrismSymphonyError/schema(_:)``; the initializer's error; or ``PrismSymphonyError/hold(_:)``.
    public static func decode(_ data: Data) throws(PrismSymphonyError) -> PrismSymphonyLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .encoding("unreadable") }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .encoding("unreadable") }
        let level: PrismSymphonyLevel = try PrismSymphonyLevel(
            id: stored.id, prisms: stored.prisms, voices: stored.voices, junctions: stored.junctions,
            neighbours: stored.neighbours, budget: stored.budget, certifiedImpossible: stored.certifiedImpossible)
        guard stored.hold == hold else { throw .hold(stored.hold) }
        guard level.encoded() == data else { throw .encoding("noncanonical") }
        return level
    }

    // MARK: Stored form

    /// The canonical encoder: sorted keys, no whitespace.
    static var encoder: JSONEncoder {
        let e: JSONEncoder = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// The schema alone, read first.
    private struct Probe: Decodable {
        let schema: Int
    }

    /// Every stored field.
    private struct Stored: Codable {
        let schema: Int
        let id: String
        let prisms: [SpectralPrism]
        let voices: [SpectralVoice]
        let junctions: [ChordJunction]
        let neighbours: [NeighbourPair]
        let budget: Int
        let hold: Int
        let certifiedImpossible: Bool

        init(level: PrismSymphonyLevel) {
            schema = PrismSymphonyLevel.schema
            id = level.id
            prisms = level.prisms
            voices = level.voices
            junctions = level.junctions
            neighbours = level.neighbours
            budget = level.budget
            hold = PrismSymphonyLevel.hold
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Implied pairs

    /// The pairs implied by shared prisms (see ``impliedPairs``) for voices already checked against `prismCount`.
    static func implied(prismCount: Int, voices: [SpectralVoice]) -> [NeighbourPair] {
        let voicePairs: [(Int, Int)] = [(0, 1), (0, 2), (1, 2)]
        var result: [NeighbourPair] = []
        for prism in 0..<prismCount {
            for (first, second) in voicePairs where first < voices.count && second < voices.count {
                guard let i = voices[first].path.firstIndex(of: prism),
                      let j = voices[second].path.firstIndex(of: prism) else { continue }
                result.append(NeighbourPair(a: VoicePosition(voice: first, k: i + 1),
                                            b: VoicePosition(voice: second, k: j + 1)))
            }
        }
        return result
    }

    // MARK: Validation

    /// Refuses an id that is not 1 … 64 characters of [a-z0-9-].
    private static func checkID(_ id: String) throws(PrismSymphonyError) {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxIDLength else { throw .id(id) }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { throw .id(id) }
        }
    }

    /// Refuses a bad prism count; per prism an allowed list of bad length, a transfer outside 1 … 11, a list that does
    /// not strictly increase, or a bad start; then a level without an adjustable prism.
    private static func checkPrisms(_ prisms: [SpectralPrism]) throws(PrismSymphonyError) {
        guard prismCounts.contains(prisms.count) else { throw .prism(index: prisms.count, reason: "count") }
        var adjustable: Bool = false
        for index in 0..<prisms.count {
            let allowed: [Int] = prisms[index].allowed
            guard allowedCounts.contains(allowed.count) else { throw .prism(index: index, reason: "allowed-count") }
            for transfer in allowed where !transfers.contains(transfer) {
                throw .prism(index: index, reason: "allowed-range")
            }
            for position in 1..<allowed.count where allowed[position] <= allowed[position - 1] {
                throw .prism(index: index, reason: "allowed-order")
            }
            let start: Int = prisms[index].start
            guard start >= 0, start < allowed.count else { throw .prism(index: index, reason: "start") }
            if prisms[index].isAdjustable { adjustable = true }
        }
        guard adjustable else { throw .prism(index: prisms.count, reason: "adjustable") }
    }

    /// Refuses a voice count other than 3; per voice a source outside 0 … 11, a path of bad length, a missing prism or
    /// one prism twice.
    private static func checkVoices(_ voices: [SpectralVoice], prismCount: Int) throws(PrismSymphonyError) {
        guard voices.count == voiceCount else { throw .voice(index: voices.count, reason: "count") }
        for index in 0..<voices.count {
            let voice: SpectralVoice = voices[index]
            guard hues.contains(voice.source) else { throw .voice(index: index, reason: "source") }
            guard pathLengths.contains(voice.path.count) else { throw .voice(index: index, reason: "path-count") }
            for prism in voice.path where prism < 0 || prism >= prismCount {
                throw .voice(index: index, reason: "path-prism")
            }
            for position in 1..<voice.path.count {
                for earlier in 0..<position where voice.path[earlier] == voice.path[position] {
                    throw .voice(index: index, reason: "path-repeat")
                }
            }
        }
    }

    /// Refuses a bad junction count; per junction a position list of bad length, a position outside its path, a bad
    /// root, a position below the previous junction's, or the same three positions as an earlier junction; then a
    /// last junction that is not at the three path ends.
    private static func checkJunctions(_ junctions: [ChordJunction],
                                       voices: [SpectralVoice]) throws(PrismSymphonyError) {
        guard junctionCounts.contains(junctions.count) else {
            throw .junction(index: junctions.count, reason: "count")
        }
        for index in 0..<junctions.count {
            let junction: ChordJunction = junctions[index]
            guard junction.at.count == voiceCount else { throw .junction(index: index, reason: "at-count") }
            for voice in 0..<voiceCount where junction.at[voice] < 0 || junction.at[voice] > voices[voice].path.count {
                throw .junction(index: index, reason: "position")
            }
            if let root = junction.root, !hues.contains(root) { throw .junction(index: index, reason: "root") }
            if index > 0 {
                let previous: [Int] = junctions[index - 1].at
                for voice in 0..<voiceCount where junction.at[voice] < previous[voice] {
                    throw .junction(index: index, reason: "order")
                }
            }
            for earlier in 0..<index where junctions[earlier].at == junction.at {
                throw .junction(index: index, reason: "duplicate")
            }
        }
        let last: Int = junctions.count - 1
        for voice in 0..<voiceCount where junctions[last].at[voice] != voices[voice].path.count {
            throw .junction(index: last, reason: "end")
        }
    }

    /// Refuses a bad pair count; per pair a voice outside 0 … 2, a position outside its path, two positions of one
    /// voice, a pair listed earlier (either order) or a pair implied by a shared prism (either order).
    private static func checkNeighbours(_ pairs: [NeighbourPair], voices: [SpectralVoice],
                                        implied: [NeighbourPair]) throws(PrismSymphonyError) {
        guard neighbourCounts.contains(pairs.count) else { throw .neighbour(index: pairs.count, reason: "count") }
        for index in 0..<pairs.count {
            let pair: NeighbourPair = pairs[index]
            for end in [pair.a, pair.b] where end.voice < 0 || end.voice >= voiceCount {
                throw .neighbour(index: index, reason: "voice")
            }
            for end in [pair.a, pair.b] where end.k < 0 || end.k > voices[end.voice].path.count {
                throw .neighbour(index: index, reason: "position")
            }
            guard pair.a.voice != pair.b.voice else { throw .neighbour(index: index, reason: "same-voice") }
            for earlier in 0..<index where pairs[earlier].joinsSamePositions(as: pair) {
                throw .neighbour(index: index, reason: "duplicate")
            }
            for known in implied where known.joinsSamePositions(as: pair) {
                throw .neighbour(index: index, reason: "implied")
            }
        }
    }
}
