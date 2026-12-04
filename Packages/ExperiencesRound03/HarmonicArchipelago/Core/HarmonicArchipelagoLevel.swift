// HarmonicArchipelagoLevel — feature R03-G04-01 T-R03G0401-008 (FR-R03G0401-001 … 003; SC-R03G0401-001, 002;
// clarifications 1 … 3 and the second pass; data model; contract
// specs/r03-g04-01-domain-rules-normalized-action-cont/contracts/harmonic-archipelago-core.md). An immutable, checked
// Harmonic Archipelago level: 2 … 8 floating islands (an anchor, an amplitude and a fixed or adjustable oscillator),
// 1 … 8 bridges of standing-wave membrane between two different islands, up to 24 ordered stepping stones, up to 16
// storm volumes, the bridge clearance, the drift, the move budget and the hold length (7).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters; islands 2 … 8, anchor |x|, |y| ≤ 200,000 and
// 0 ≤ z ≤ 400,000, amplitude even 2 … 32,768, modes 1 … 8 strictly increasing values in 1 … 8 (one entry: a fixed
// mode), startMode an index into them, steps 1 (a fixed phase), 4, 8 or 16, startStep 0 … steps − 1, phase
// 0 … 65,535 (the offset of step 0), at least one adjustable island (two or more modes or two or more steps);
// bridges 1 … 8, from and to existing and different islands, each unordered pair at most once, segments 8, 16 or 32,
// 0 … 2 fixed modes (mode 1 … 8, amplitude even 2 … 32,768, phase 0 … 65,535); stones 0 … 24, on an existing bridge,
// centre |coordinate| ≤ 1,000,000, radius 1 … 100,000, at most 6 per bridge with the orders 0 … count − 1 each once;
// volumes 0 … 16, ends |coordinate| ≤ 1,000,000 (a = b is a sphere), radius 1 … 100,000; clearance 0 … 100,000;
// drift 0 … 512; budget 1 … 50. Every walkway sample then stays inside `Segment3`'s ±1,000,000 (anchors in the box
// plus at most 4 · 32,768 of displacement).
//
// Validation order (plan §Fail-closed): schema, id, islands, bridges, stones, volumes, clearance, drift, budget, hold;
// within islands the count, then per island anchor, amplitude, modes, startMode, steps, startStep, phase, then the
// adjustable rule; within bridges the count, then per bridge island, self, pair, segments, fixed count, then per fixed
// mode its mode, amplitude, phase; within stones the count, then per stone bridge, centre, radius, then per bridge the
// count and the orders; within volumes the count, then per volume its ends and radius. The first bad value throws a
// ``HarmonicArchipelagoError`` whose `field` names it and whose `code` is "r3-g04." + field.
//
// Stored form: JSON schema 1 (`JSONEncoder` with `.sortedKeys`, no whitespace) plus one LF. Keys `budget`, `bridges`,
// `certifiedImpossible`, `clearance`, `drift`, `hold`, `id`, `islands`, `schema`, `stones`, `volumes`; an island is
// {amplitude, anchor, modes, phase, startMode, startStep, steps}, a bridge {fixed, from, segments, to}, a fixed mode
// {amplitude, mode, phase}, a stone {bridge, centre, order, radius}, a volume {a, b, radius}, a point {x, y, z}. The
// fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → field "encoding";
// schema other than 1 → "schema"; a missing or mistyped field → "encoding"; a value the rules refuse → that field;
// hold other than 7 → "hold"; bytes that differ from the canonical encoding of the decoded level → "encoding".
// Modelled on Prism Symphony (R03-G03-01).

import Foundation
import VisualCoreMath

/// One floating island: an anchor where its bridges are pinned and an oscillator that drives every bridge touching it.
///
/// Ranges (checked by the level): `anchor` |x|, |y| ≤ 200,000 and 0 ≤ z ≤ 400,000; `amplitude` even 2 … 32,768 grid
/// units; `modes` 1 … 8 strictly increasing mode numbers in 1 … 8; `startMode` an index into `modes`; `steps` 1, 4, 8
/// or 16; `startStep` 0 … steps − 1; `phase` 0 … 65,535, the phase of step 0. The phase at step s is
/// (phase + s · 65,536 / steps) mod 65,536. Cost: O(1). Deterministic.
public struct ArchipelagoIsland: Sendable, Equatable, Codable {
    /// The anchor in grid units; samples 0 or M of every bridge of the island are exactly this point.
    public let anchor: GridPoint
    /// The oscillator amplitude A in grid units, even, 2 … 32,768.
    public let amplitude: Int
    /// The allowed mode numbers, strictly increasing within 1 … 8 (one entry: a fixed mode).
    public let modes: [Int]
    /// The starting index into `modes`.
    public let startMode: Int
    /// The phase step count: 1 (a fixed phase), 4, 8 or 16.
    public let steps: Int
    /// The starting phase step, 0 … steps − 1.
    public let startStep: Int
    /// The phase of step 0 in 1/65,536 of a turn, 0 … 65,535.
    public let phase: Int

    /// The island with every field as given, unchecked (levels check it). Cost: O(1).
    public init(anchor: GridPoint, amplitude: Int, modes: [Int], startMode: Int, steps: Int, startStep: Int,
                phase: Int) {
        self.anchor = anchor
        self.amplitude = amplitude
        self.modes = modes
        self.startMode = startMode
        self.steps = steps
        self.startStep = startStep
        self.phase = phase
    }

    /// Whether the player can tune the mode: true when `modes` has two or more entries. Cost: O(1). Deterministic.
    public var hasModeControl: Bool { modes.count > 1 }

    /// Whether the player can tune the phase: true when `steps` is above 1. Cost: O(1). Deterministic.
    public var hasPhaseControl: Bool { steps > 1 }

    /// Whether the island has any control: `modes.count > 1 || steps > 1`. Cost: O(1). Deterministic.
    public var isAdjustable: Bool { hasModeControl || hasPhaseControl }
}

/// One bridge: a string of wave membrane pinned at the anchors of island `from` (sample 0) and island `to` (sample M).
///
/// Ranges (checked by the level): `from`, `to` existing and different islands (each unordered pair once per level);
/// `segments` M = 8, 16 or 32 (M + 1 samples); `fixed` 0 … 2 fixed standing modes of the bridge itself, measured from
/// `from` (sample k). Stored as {fixed, from, segments, to} with each fixed mode {amplitude, mode, phase}.
/// Cost: O(1). Deterministic.
public struct ArchipelagoBridge: Sendable, Equatable, Codable {
    /// The first island (sample 0).
    public let from: Int
    /// The second island (sample M).
    public let to: Int
    /// The segment count M: 8, 16 or 32.
    public let segments: Int
    /// The bridge's own fixed modes, 0 … 2, measured from `from`.
    public let fixed: [StandingMode]

    /// The bridge from `from` to `to` with `segments` segments and the fixed modes `fixed`, unchecked. Cost: O(1).
    public init(from: Int, to: Int, segments: Int, fixed: [StandingMode] = []) {
        self.from = from
        self.to = to
        self.segments = segments
        self.fixed = fixed
    }

    /// The stored keys.
    private enum CodingKeys: String, CodingKey {
        case fixed, from, segments, to
    }

    /// Decodes {fixed, from, segments, to}; a fixed mode outside the `StandingMode` ranges is refused as corrupted
    /// data (``HarmonicArchipelagoLevel/decode(_:)`` refuses it with its field instead). Cost: O(fixed).
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        from = try container.decode(Int.self, forKey: .from)
        to = try container.decode(Int.self, forKey: .to)
        segments = try container.decode(Int.self, forKey: .segments)
        let raw: [ArchipelagoStoredMode] = try container.decode([ArchipelagoStoredMode].self, forKey: .fixed)
        var modes: [StandingMode] = []
        for entry in raw {
            guard let mode = StandingMode(mode: entry.mode, amplitude: entry.amplitude, phase: entry.phase) else {
                throw DecodingError.dataCorruptedError(forKey: .fixed, in: container,
                                                       debugDescription: "a fixed mode outside its ranges")
            }
            modes.append(mode)
        }
        fixed = modes
    }

    /// Encodes {fixed, from, segments, to} with each fixed mode as {amplitude, mode, phase}. Cost: O(fixed).
    /// Deterministic.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fixed.map(ArchipelagoStoredMode.init(_:)), forKey: .fixed)
        try container.encode(from, forKey: .from)
        try container.encode(segments, forKey: .segments)
        try container.encode(to, forKey: .to)
    }
}

/// One stepping stone: a sphere that its bridge must pass, in order, from its first island to its second.
///
/// Ranges (checked by the level): `bridge` an existing bridge; `order` 0 … 5, the orders of one bridge's stones being
/// 0 … count − 1 each once; `centre` |coordinate| ≤ 1,000,000; `radius` 1 … 100,000. Cost: O(1). Deterministic.
public struct ArchipelagoStone: Sendable, Equatable, Codable {
    /// The bridge index.
    public let bridge: Int
    /// The position in the bridge's stone order, from `from` towards `to`.
    public let order: Int
    /// The centre in grid units.
    public let centre: GridPoint
    /// The radius in grid units, 1 … 100,000.
    public let radius: Int

    /// The stone `order` of `bridge` at `centre` with `radius`, unchecked. Cost: O(1).
    public init(bridge: Int, order: Int, centre: GridPoint, radius: Int) {
        self.bridge = bridge
        self.order = order
        self.centre = centre
        self.radius = radius
    }
}

/// One storm volume: a capsule around the axis `a`–`b` that no bridge may touch (a = b is a sphere).
///
/// Ranges (checked by the level): `a`, `b` |coordinate| ≤ 1,000,000; `radius` 1 … 100,000. Cost: O(1).
/// Deterministic.
public struct ArchipelagoVolume: Sendable, Equatable, Codable {
    /// The first axis end in grid units.
    public let a: GridPoint
    /// The second axis end in grid units (equal to `a` for a sphere).
    public let b: GridPoint
    /// The radius in grid units, 1 … 100,000.
    public let radius: Int

    /// The capsule around `a`–`b` with `radius`, unchecked. Cost: O(1).
    public init(a: GridPoint, b: GridPoint, radius: Int) {
        self.a = a
        self.b = b
        self.radius = radius
    }
}

/// Why a level was refused: the first bad value in the validation order.
///
/// `field` names the value ("schema", "id", "islands", "island.anchor", "island.amplitude", "island.modes",
/// "island.startMode", "island.steps", "island.startStep", "island.phase", "adjustable", "bridges", "bridge.island",
/// "bridge.self", "bridge.pair", "bridge.segments", "bridge.fixed", "bridge.fixed.mode", "bridge.fixed.amplitude",
/// "bridge.fixed.phase", "stones", "stone.bridge", "stone.centre", "stone.radius", "stone.count", "stone.order",
/// "volumes", "volume.point", "volume.radius", "clearance", "drift", "budget", "hold" or "encoding"); `code` is the
/// stable reason code "r3-g04." + field. Cost: O(1).
public struct HarmonicArchipelagoError: Error, Sendable, Equatable {
    /// The stable reason code, "r3-g04." followed by `field`.
    public let code: String
    /// The refused field (see the type's documentation for the list).
    public let field: String

    /// The refusal of `field`, with the code "r3-g04." + field. Cost: O(1).
    public init(field: String) {
        self.code = "r3-g04." + field
        self.field = field
    }
}

/// A fixed mode in its stored form {amplitude, mode, phase}, unchecked.
struct ArchipelagoStoredMode: Codable, Equatable {
    let amplitude: Int
    let mode: Int
    let phase: Int

    init(amplitude: Int, mode: Int, phase: Int) {
        self.amplitude = amplitude
        self.mode = mode
        self.phase = phase
    }

    init(_ mode: StandingMode) {
        self.init(amplitude: mode.amplitude, mode: mode.mode, phase: mode.phase)
    }
}

/// A checked Harmonic Archipelago level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct HarmonicArchipelagoLevel: Sendable, Equatable, Codable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The hold length: the setting must hold at the membrane ticks 0 … 6, so 7.
    public static let hold: Int = 7
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The island count range: 2 … 8.
    public static let islandCounts: ClosedRange<Int> = 2...8
    /// The anchor range of x and y: −200,000 … 200,000.
    public static let anchorPlane: ClosedRange<Int> = -200_000...200_000
    /// The anchor range of z (height): 0 … 400,000.
    public static let anchorHeights: ClosedRange<Int> = 0...400_000
    /// The amplitude range (even values only): 2 … 32,768.
    public static let amplitudes: ClosedRange<Int> = 2...32_768
    /// The mode-number range: 1 … 8.
    public static let modeNumbers: ClosedRange<Int> = 1...8
    /// The allowed phase step counts: 1 (fixed), 4, 8, 16.
    public static let stepCounts: [Int] = [1, 4, 8, 16]
    /// The phase range: 0 … 65,535.
    public static let phases: ClosedRange<Int> = 0...65_535
    /// The bridge count range: 1 … 8.
    public static let bridgeCounts: ClosedRange<Int> = 1...8
    /// The allowed segment counts: 8, 16, 32.
    public static let segmentCounts: [Int] = [8, 16, 32]
    /// The most fixed modes on one bridge: 2.
    public static let maxFixedModes: Int = 2
    /// The most stones in a level: 24.
    public static let maxStones: Int = 24
    /// The most stones on one bridge: 6.
    public static let maxStonesPerBridge: Int = 6
    /// The most volumes: 16.
    public static let maxVolumes: Int = 16
    /// The largest stone or volume coordinate magnitude: 1,000,000 (the `Segment3` range).
    public static let maxCoordinate: Int = 1_000_000
    /// The stone and volume radius range: 1 … 100,000.
    public static let radii: ClosedRange<Int> = 1...100_000
    /// The clearance range: 0 (bridges may meet) … 100,000.
    public static let clearances: ClosedRange<Int> = 0...100_000
    /// The drift range Ω in phase units per tick: 0 … 512.
    public static let drifts: ClosedRange<Int> = 0...512
    /// The budget range in moves: 1 … 50.
    public static let budgets: ClosedRange<Int> = 1...50

    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The islands, 2 … 8, in level order.
    public let islands: [ArchipelagoIsland]
    /// The bridges, 1 … 8, in level order.
    public let bridges: [ArchipelagoBridge]
    /// The stepping stones, 0 … 24, in stored order.
    public let stones: [ArchipelagoStone]
    /// The storm volumes, 0 … 16, in level order.
    public let volumes: [ArchipelagoVolume]
    /// The closest two bridges may come, 0 … 100,000 grid units (0 skips the test).
    public let clearance: Int
    /// The drift Ω in phase units per membrane tick, 0 … 512.
    public let drift: Int
    /// The move budget, 1 … 50.
    public let budget: Int
    /// True only in negative fixtures: a solver proved that no island setting solves the level.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(islands · modes + bridges² + stones · bridges + volumes). Deterministic.
    /// - Throws: the first ``HarmonicArchipelagoError`` in that order.
    public init(id: String, islands: [ArchipelagoIsland], bridges: [ArchipelagoBridge],
                stones: [ArchipelagoStone] = [], volumes: [ArchipelagoVolume] = [], clearance: Int = 0,
                drift: Int = 0, budget: Int,
                certifiedImpossible: Bool = false) throws(HarmonicArchipelagoError) {
        var raw: [StoredBridge] = []
        for bridge in bridges { raw.append(StoredBridge(bridge)) }
        try Self.check(id: id, islands: islands, bridges: raw, stones: stones, volumes: volumes,
                       clearance: clearance, drift: drift, budget: budget)
        self.id = id
        self.islands = islands
        self.bridges = bridges
        self.stones = stones
        self.volumes = volumes
        self.clearance = clearance
        self.drift = drift
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The indices of the adjustable islands (two or more modes or two or more steps), in level order.
    ///
    /// Cost: O(islands). Deterministic.
    public var adjustableIslands: [Int] {
        var result: [Int] = []
        for index in 0..<islands.count where islands[index].isAdjustable { result.append(index) }
        return result
    }

    /// The settings at the level's start: each island's `startMode` and `startStep`, in level order.
    ///
    /// Cost: O(islands). Deterministic.
    public var startSettings: ArchipelagoSettings {
        var modes: [Int] = []
        var steps: [Int] = []
        for island in islands {
            modes.append(island.startMode)
            steps.append(island.startStep)
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }

    /// The bridge indices that touch `island` (as `from` or `to`), in level order.
    ///
    /// Range: any integer (an index outside the islands gives none). Cost: O(bridges). Deterministic.
    public func bridges(touching island: Int) -> [Int] {
        var result: [Int] = []
        for index in 0..<bridges.count where bridges[index].from == island || bridges[index].to == island {
            result.append(index)
        }
        return result
    }

    /// The canonical stored form: `JSONEncoder` with `.sortedKeys` (no whitespace) followed by one LF.
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        var data: Data
        do {
            data = try Self.encoder.encode(Stored(level: self))
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level. Order: unreadable JSON, schema, a missing or mistyped field, the rules,
    /// hold, canonical bytes.
    ///
    /// Cost: O(size). Deterministic.
    /// - Throws: ``HarmonicArchipelagoError`` with field "encoding" (unreadable or not canonical), "schema", a rule's
    ///   field, or "hold".
    public static func decode(_ data: Data) throws(HarmonicArchipelagoError) -> HarmonicArchipelagoLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .init(field: "encoding") }
        guard probe.schema == schema else { throw .init(field: "schema") }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .init(field: "encoding") }
        let level: HarmonicArchipelagoLevel = try make(stored)
        guard level.canonicalData() == data else { throw .init(field: "encoding") }
        return level
    }

    /// Decodes the stored form with every rule of ``decode(_:)`` except the canonical-bytes check (a decoder has no
    /// bytes); a refused value throws its ``HarmonicArchipelagoError``. Cost: O(size).
    public init(from decoder: any Decoder) throws {
        let stored: Stored = try Stored(from: decoder)
        guard stored.schema == Self.schema else { throw HarmonicArchipelagoError(field: "schema") }
        self = try Self.make(stored)
    }

    /// Encodes the stored form (the keys of ``canonicalData()``). Cost: O(size). Deterministic.
    public func encode(to encoder: any Encoder) throws {
        try Stored(level: self).encode(to: encoder)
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

    /// A bridge in its stored form, fixed modes unchecked.
    struct StoredBridge: Codable, Equatable {
        let fixed: [ArchipelagoStoredMode]
        let from: Int
        let segments: Int
        let to: Int

        init(_ bridge: ArchipelagoBridge) {
            var modes: [ArchipelagoStoredMode] = []
            for mode in bridge.fixed { modes.append(ArchipelagoStoredMode(mode)) }
            fixed = modes
            from = bridge.from
            segments = bridge.segments
            to = bridge.to
        }
    }

    /// Every stored field.
    private struct Stored: Codable {
        let schema: Int
        let id: String
        let islands: [ArchipelagoIsland]
        let bridges: [StoredBridge]
        let stones: [ArchipelagoStone]
        let volumes: [ArchipelagoVolume]
        let clearance: Int
        let drift: Int
        let budget: Int
        let hold: Int
        let certifiedImpossible: Bool

        init(level: HarmonicArchipelagoLevel) {
            schema = HarmonicArchipelagoLevel.schema
            id = level.id
            islands = level.islands
            var raw: [StoredBridge] = []
            for bridge in level.bridges { raw.append(StoredBridge(bridge)) }
            bridges = raw
            stones = level.stones
            volumes = level.volumes
            clearance = level.clearance
            drift = level.drift
            budget = level.budget
            hold = HarmonicArchipelagoLevel.hold
            certifiedImpossible = level.certifiedImpossible
        }
    }

    /// The checked level of a stored form whose schema was read: the rules in order, then the hold.
    private static func make(_ stored: Stored) throws(HarmonicArchipelagoError) -> HarmonicArchipelagoLevel {
        try check(id: stored.id, islands: stored.islands, bridges: stored.bridges, stones: stored.stones,
                  volumes: stored.volumes, clearance: stored.clearance, drift: stored.drift, budget: stored.budget)
        guard stored.hold == hold else { throw .init(field: "hold") }
        var bridges: [ArchipelagoBridge] = []
        for raw in stored.bridges {
            var modes: [StandingMode] = []
            for entry in raw.fixed {
                guard let mode = StandingMode(mode: entry.mode, amplitude: entry.amplitude, phase: entry.phase) else {
                    preconditionFailure("a checked fixed mode is always a standing mode")
                }
                modes.append(mode)
            }
            bridges.append(ArchipelagoBridge(from: raw.from, to: raw.to, segments: raw.segments, fixed: modes))
        }
        return try HarmonicArchipelagoLevel(id: stored.id, islands: stored.islands, bridges: bridges,
                                            stones: stored.stones, volumes: stored.volumes,
                                            clearance: stored.clearance, drift: stored.drift, budget: stored.budget,
                                            certifiedImpossible: stored.certifiedImpossible)
    }

    // MARK: Validation

    /// Every rule after the schema, in the order of the file header (the hold is checked by the decoder).
    private static func check(id: String, islands: [ArchipelagoIsland], bridges: [StoredBridge],
                              stones: [ArchipelagoStone], volumes: [ArchipelagoVolume], clearance: Int, drift: Int,
                              budget: Int) throws(HarmonicArchipelagoError) {
        try checkID(id)
        try checkIslands(islands)
        try checkBridges(bridges, islandCount: islands.count)
        try checkStones(stones, bridgeCount: bridges.count)
        try checkVolumes(volumes)
        guard clearances.contains(clearance) else { throw .init(field: "clearance") }
        guard drifts.contains(drift) else { throw .init(field: "drift") }
        guard budgets.contains(budget) else { throw .init(field: "budget") }
    }

    /// Refuses an id that is not 1 … 64 characters of [a-z0-9-].
    private static func checkID(_ id: String) throws(HarmonicArchipelagoError) {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxIDLength else { throw .init(field: "id") }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { throw .init(field: "id") }
        }
    }

    /// Whether `value` is an even amplitude in 2 … 32,768.
    private static func isAmplitude(_ value: Int) -> Bool {
        amplitudes.contains(value) && value % 2 == 0
    }

    /// Refuses a bad island count, then per island a bad anchor, amplitude, mode list, start mode, step count, start
    /// step or phase, then a level without an adjustable island.
    private static func checkIslands(_ islands: [ArchipelagoIsland]) throws(HarmonicArchipelagoError) {
        guard islandCounts.contains(islands.count) else { throw .init(field: "islands") }
        var adjustable: Bool = false
        for island in islands {
            let anchor: GridPoint = island.anchor
            guard anchorPlane.contains(anchor.x), anchorPlane.contains(anchor.y),
                  anchorHeights.contains(anchor.z) else { throw .init(field: "island.anchor") }
            guard isAmplitude(island.amplitude) else { throw .init(field: "island.amplitude") }
            let modes: [Int] = island.modes
            guard modes.count >= 1, modes.count <= modeNumbers.count else { throw .init(field: "island.modes") }
            for mode in modes where !modeNumbers.contains(mode) { throw .init(field: "island.modes") }
            for index in 1..<modes.count where modes[index] <= modes[index - 1] {
                throw .init(field: "island.modes")
            }
            guard island.startMode >= 0, island.startMode < modes.count else { throw .init(field: "island.startMode") }
            guard stepCounts.contains(island.steps) else { throw .init(field: "island.steps") }
            guard island.startStep >= 0, island.startStep < island.steps else { throw .init(field: "island.startStep") }
            guard phases.contains(island.phase) else { throw .init(field: "island.phase") }
            if island.isAdjustable { adjustable = true }
        }
        guard adjustable else { throw .init(field: "adjustable") }
    }

    /// Refuses a bad bridge count, then per bridge a missing island, a bridge to itself, a repeated pair (either
    /// direction), a bad segment count, too many fixed modes, then per fixed mode its mode, amplitude and phase.
    private static func checkBridges(_ bridges: [StoredBridge], islandCount: Int) throws(HarmonicArchipelagoError) {
        guard bridgeCounts.contains(bridges.count) else { throw .init(field: "bridges") }
        for index in 0..<bridges.count {
            let bridge: StoredBridge = bridges[index]
            guard bridge.from >= 0, bridge.from < islandCount, bridge.to >= 0, bridge.to < islandCount else {
                throw .init(field: "bridge.island")
            }
            guard bridge.from != bridge.to else { throw .init(field: "bridge.self") }
            for earlier in 0..<index {
                let other: StoredBridge = bridges[earlier]
                let same: Bool = other.from == bridge.from && other.to == bridge.to
                let reversed: Bool = other.from == bridge.to && other.to == bridge.from
                if same || reversed { throw .init(field: "bridge.pair") }
            }
            guard segmentCounts.contains(bridge.segments) else { throw .init(field: "bridge.segments") }
            guard bridge.fixed.count <= maxFixedModes else { throw .init(field: "bridge.fixed") }
            for mode in bridge.fixed {
                guard modeNumbers.contains(mode.mode) else { throw .init(field: "bridge.fixed.mode") }
                guard isAmplitude(mode.amplitude) else { throw .init(field: "bridge.fixed.amplitude") }
                guard phases.contains(mode.phase) else { throw .init(field: "bridge.fixed.phase") }
            }
        }
    }

    /// Whether every coordinate of `point` has magnitude ≤ 1,000,000.
    private static func inRange(_ point: GridPoint) -> Bool {
        abs(point.x) <= maxCoordinate && abs(point.y) <= maxCoordinate && abs(point.z) <= maxCoordinate
    }

    /// Refuses more than 24 stones, then per stone a missing bridge, a centre out of range or a bad radius, then per
    /// bridge more than 6 stones or orders that are not 0 … count − 1 each once.
    private static func checkStones(_ stones: [ArchipelagoStone], bridgeCount: Int) throws(HarmonicArchipelagoError) {
        guard stones.count <= maxStones else { throw .init(field: "stones") }
        for stone in stones {
            guard stone.bridge >= 0, stone.bridge < bridgeCount else { throw .init(field: "stone.bridge") }
            guard inRange(stone.centre) else { throw .init(field: "stone.centre") }
            guard radii.contains(stone.radius) else { throw .init(field: "stone.radius") }
        }
        for bridge in 0..<bridgeCount {
            var orders: [Int] = []
            for stone in stones where stone.bridge == bridge { orders.append(stone.order) }
            guard orders.count <= maxStonesPerBridge else { throw .init(field: "stone.count") }
            var seen: [Bool] = Array(repeating: false, count: orders.count)
            for order in orders {
                guard order >= 0, order < orders.count, !seen[order] else { throw .init(field: "stone.order") }
                seen[order] = true
            }
        }
    }

    /// Refuses more than 16 volumes, then per volume an end out of range or a bad radius.
    private static func checkVolumes(_ volumes: [ArchipelagoVolume]) throws(HarmonicArchipelagoError) {
        guard volumes.count <= maxVolumes else { throw .init(field: "volumes") }
        for volume in volumes {
            guard inRange(volume.a), inRange(volume.b) else { throw .init(field: "volume.point") }
            guard radii.contains(volume.radius) else { throw .init(field: "volume.radius") }
        }
    }
}
