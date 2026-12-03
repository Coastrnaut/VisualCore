// HarmonicHelixLevel — feature R03-G01-01 T-R03G0101-004 (FR-R03G0101-001 … 003; SC-R03G0101-001, 002;
// clarifications Q1, Q2; research D2; contract specs/r03-g01-01-domain-rules-normalized-action-cont/contracts/
// harmonic-helix-core.md). An immutable, checked Harmonic Helix level: up to three spirals drawn by integer harmonics
// (amplitudes in grid units, 1,024 grid units per world unit), the phase dials the player turns, the target rings each
// spiral must pass in order, the forbidden capsules, the move budget, the hold length (6) and the spin rate.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters; spirals 1 … 3, each with 1 … 8 harmonics per axis in
// the `HarmonicKernel` ranges, rise 1 … 1,953 and samples 2 … 512 (so z = k · rise stays below 1,000,000); dials
// 1 … 8, each naming an existing spiral and harmonic, steps a power of two 4 … 1,024 (it divides 65,536), start
// 0 … steps − 1; rings 1 … 12, centre within 1,000,000 per coordinate, radius 1 … 262,144, orders 0, 1, 2 … per spiral
// without duplicates or gaps; volumes 0 … 16, ends within 1,000,000, radius 1 … 262,144; budget 1 … 50; spin
// 0 … 1,024 phase units per tick. Validation order: id, spirals (count; then per spiral rise, samples, x harmonics,
// y harmonics), dials, rings, volumes, budget, spin; the first bad value throws.
//
// Stored form: JSON schema 1 (`JSONEncoder` with `.sortedKeys`, no whitespace) plus one LF, keys `budget`,
// `certifiedImpossible`, `dials`, `hold`, `id`, `rings`, `schema`, `spin`, `spirals`, `volumes`; a harmonic is the
// object {amplitude, frequency, phase}; points are {x, y, z}. The fingerprint is `StableHash.sha256Hex` of exactly
// those bytes. Decode order: unreadable JSON → `encoding("unreadable")`; schema other than 1 → `schema(n)`; a missing
// or mistyped field → `encoding("unreadable")`; hold other than 6 → `encoding("hold")`; a value the initializer
// refuses → that error; bytes that differ from the canonical encoding of the decoded level (so the fingerprint would
// differ from the content) → `encoding("noncanonical")`.
// Modelled on the Round 2 kernels (features 531, 541).

import Foundation
import VisualCoreMath

/// A point in integer grid units (1,024 per world unit).
///
/// Levels accept coordinates within ±1,000,000 (``HarmonicHelixLevel/coordinateRange``), which `Double` and
/// `Segment3` represent exactly. Cost: O(1); exact.
public struct GridPoint: Sendable, Hashable, Codable {
    /// The x coordinate in grid units.
    public let x: Int
    /// The y coordinate in grid units.
    public let y: Int
    /// The z coordinate (up the axis) in grid units.
    public let z: Int

    /// The point (x, y, z), unchecked (levels check it). Cost: O(1).
    public init(x: Int, y: Int, z: Int) {
        self.x = x
        self.y = y
        self.z = z
    }
}

/// One spiral: x and y harmonic sums over the sample index, rising `rise` grid units per sample.
///
/// Ranges (checked by the level): 1 … 8 harmonics per axis with amplitude −32,768 … 32,768 grid units, frequency
/// 0 … 1,024 and phase 0 … 65,535; rise 1 … 1,953; samples 2 … 512. Stored with each harmonic as the object
/// {amplitude, frequency, phase}. Cost: O(1) to create; exact.
public struct HelixSpiral: Sendable, Equatable, Codable {
    /// The x harmonics (amplitudes in grid units), each carrying its own phase.
    public let x: [Harmonic]
    /// The y harmonics (amplitudes in grid units), each carrying its own phase.
    public let y: [Harmonic]
    /// Grid units of z per sample, 1 … 1,953.
    public let rise: Int
    /// The number of samples k = 0 … samples − 1, 2 … 512.
    public let samples: Int

    /// The spiral of `x` and `y` harmonics, `rise` and `samples`, unchecked (levels check it). Cost: O(1).
    public init(x: [Harmonic], y: [Harmonic], rise: Int, samples: Int) {
        self.x = x
        self.y = y
        self.rise = rise
        self.samples = samples
    }

    /// The stored harmonic: `Harmonic` itself is not `Codable`.
    private struct StoredHarmonic: Codable {
        let amplitude: Int32
        let frequency: Int32
        let phase: Int32
    }

    private enum Keys: String, CodingKey { case x, y, rise, samples }

    /// Decodes the stored form; a value that does not fit is a decoding error. Cost: O(harmonics).
    public init(from decoder: any Decoder) throws {
        let c: KeyedDecodingContainer<Keys> = try decoder.container(keyedBy: Keys.self)
        let storedX: [StoredHarmonic] = try c.decode([StoredHarmonic].self, forKey: .x)
        let storedY: [StoredHarmonic] = try c.decode([StoredHarmonic].self, forKey: .y)
        var xs: [Harmonic] = []
        for h in storedX { xs.append(Harmonic(amplitude: h.amplitude, frequency: h.frequency, phase: h.phase)) }
        var ys: [Harmonic] = []
        for h in storedY { ys.append(Harmonic(amplitude: h.amplitude, frequency: h.frequency, phase: h.phase)) }
        x = xs
        y = ys
        rise = try c.decode(Int.self, forKey: .rise)
        samples = try c.decode(Int.self, forKey: .samples)
    }

    /// Encodes the stored form. Deterministic; cost O(harmonics).
    public func encode(to encoder: any Encoder) throws {
        var c: KeyedEncodingContainer<Keys> = encoder.container(keyedBy: Keys.self)
        var xs: [StoredHarmonic] = []
        for h in x { xs.append(StoredHarmonic(amplitude: h.amplitude, frequency: h.frequency, phase: h.phase)) }
        var ys: [StoredHarmonic] = []
        for h in y { ys.append(StoredHarmonic(amplitude: h.amplitude, frequency: h.frequency, phase: h.phase)) }
        try c.encode(xs, forKey: .x)
        try c.encode(ys, forKey: .y)
        try c.encode(rise, forKey: .rise)
        try c.encode(samples, forKey: .samples)
    }
}

/// The axis of a spiral a dial turns.
public enum HelixAxis: String, Sendable, Codable {
    /// The x harmonics.
    case x
    /// The y harmonics.
    case y
}

/// A phase dial: it adds step · 65,536 / steps to one harmonic's phase.
///
/// Ranges (checked by the level): `spiral` an existing spiral, `harmonic` an existing index on `axis`, `steps` a power
/// of two 4 … 1,024, `start` 0 … steps − 1. Cost: O(1).
public struct HelixDial: Sendable, Equatable, Codable {
    /// The spiral index, 0 … 2.
    public let spiral: Int
    /// The axis whose harmonic the dial turns.
    public let axis: HelixAxis
    /// The harmonic index on that axis, 0 … 7.
    public let harmonic: Int
    /// The number of steps in a full turn: a power of two 4 … 1,024.
    public let steps: Int
    /// The starting step, 0 … steps − 1.
    public let start: Int

    /// The dial on `spiral`'s `axis` harmonic `harmonic` with `steps` and `start`, unchecked. Cost: O(1).
    public init(spiral: Int, axis: HelixAxis, harmonic: Int, steps: Int, start: Int) {
        self.spiral = spiral
        self.axis = axis
        self.harmonic = harmonic
        self.steps = steps
        self.start = start
    }
}

/// A target ring: a sphere of `radius` around `centre` that spiral `spiral` must pass as its `order`-th ring.
///
/// Ranges (checked by the level): an existing spiral, order 0 … 11 (0, 1, 2 … per spiral without gaps), centre within
/// ±1,000,000, radius 1 … 262,144 grid units. Cost: O(1).
public struct HelixRing: Sendable, Equatable, Codable {
    /// The spiral index.
    public let spiral: Int
    /// The ring's place in its spiral's order up the axis, from 0.
    public let order: Int
    /// The centre in grid units.
    public let centre: GridPoint
    /// The radius in grid units, 1 … 262,144.
    public let radius: Int

    /// The ring of `spiral`, `order`, `centre` and `radius`, unchecked. Cost: O(1).
    public init(spiral: Int, order: Int, centre: GridPoint, radius: Int) {
        self.spiral = spiral
        self.order = order
        self.centre = centre
        self.radius = radius
    }
}

/// A forbidden capsule: the points within `radius` of the segment a–b (a sphere when a == b).
///
/// Ranges (checked by the level): ends within ±1,000,000, radius 1 … 262,144 grid units. Cost: O(1).
public struct HelixVolume: Sendable, Equatable, Codable {
    /// The first end of the axis.
    public let a: GridPoint
    /// The second end of the axis.
    public let b: GridPoint
    /// The radius in grid units, 1 … 262,144.
    public let radius: Int

    /// The capsule of axis a–b and `radius`, unchecked. Cost: O(1).
    public init(a: GridPoint, b: GridPoint, radius: Int) {
        self.a = a
        self.b = b
        self.radius = radius
    }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
public enum HarmonicHelixError: Error, Sendable, Equatable {
    /// The stored schema is not 1 (the value found).
    case schema(Int)
    /// The id is not a lowercase slug [a-z0-9-] of 1 … 64 characters (the id found).
    case id(String)
    /// A spiral is refused: `index` (the count itself for "count") and the reason "count", "rise" or "samples".
    case spiral(index: Int, reason: String)
    /// A harmonic list of a spiral is refused; reason "x.count", "y.count" or "<axis>.<i>.amplitude|frequency|phase".
    case harmonic(spiral: Int, reason: String)
    /// A dial is refused: `index` (the count for "count") and "count", "spiral", "harmonic", "steps" or "start".
    case dial(index: Int, reason: String)
    /// A ring is refused: `index` (the count for "count") and "count", "spiral", "order", "centre", "radius",
    /// "duplicate-order" or "order-gap".
    case ring(index: Int, reason: String)
    /// A volume is refused: `index` (the count for "count") and "count", "a", "b" or "radius".
    case volume(index: Int, reason: String)
    /// The budget is outside 1 … 50 (the value found).
    case budget(Int)
    /// The spin is outside 0 … 1,024 (the value found).
    case spin(Int)
    /// The stored bytes are unreadable, carry a hold other than 6 or are not canonical.
    case encoding(String)

    /// The stable reason code: "r3-g01.schema", "r3-g01.id", "r3-g01.spiral", "r3-g01.harmonic", "r3-g01.dial",
    /// "r3-g01.ring", "r3-g01.volume", "r3-g01.budget", "r3-g01.spin" or "r3-g01.encoding". Cost: O(1).
    public var reasonCode: String {
        switch self {
        case .schema: "r3-g01.schema"
        case .id: "r3-g01.id"
        case .spiral: "r3-g01.spiral"
        case .harmonic: "r3-g01.harmonic"
        case .dial: "r3-g01.dial"
        case .ring: "r3-g01.ring"
        case .volume: "r3-g01.volume"
        case .budget: "r3-g01.budget"
        case .spin: "r3-g01.spin"
        case .encoding: "r3-g01.encoding"
        }
    }
}

/// A checked Harmonic Helix level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct HarmonicHelixLevel: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// Grid units per world unit: 1,024.
    public static let gridPerUnit: Int = 1_024
    /// The spin ticks a win must hold: 6.
    public static let hold: Int = 6
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The spiral count range: 1 … 3.
    public static let spiralCounts: ClosedRange<Int> = 1...3
    /// The rise range in grid units per sample: 1 … 1,953.
    public static let rises: ClosedRange<Int> = 1...1_953
    /// The sample count range per spiral: 2 … 512.
    public static let sampleCounts: ClosedRange<Int> = 2...512
    /// The dial count range: 1 … 8.
    public static let dialCounts: ClosedRange<Int> = 1...8
    /// The dial step count range (powers of two only): 4 … 1,024.
    public static let dialSteps: ClosedRange<Int> = 4...1_024
    /// The ring count range: 1 … 12.
    public static let ringCounts: ClosedRange<Int> = 1...12
    /// The volume count range: 0 … 16.
    public static let volumeCounts: ClosedRange<Int> = 0...16
    /// The ring and volume radius range in grid units: 1 … 262,144.
    public static let radii: ClosedRange<Int> = 1...262_144
    /// The coordinate range of ring centres and volume ends: −1,000,000 … 1,000,000.
    public static let coordinateRange: ClosedRange<Int> = -1_000_000...1_000_000
    /// The budget range in moves: 1 … 50.
    public static let budgets: ClosedRange<Int> = 1...50
    /// The spin range in phase units per tick: 0 … 1,024.
    public static let spins: ClosedRange<Int> = 0...1_024

    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The spirals, 1 … 3.
    public let spirals: [HelixSpiral]
    /// The dials, 1 … 8, in control order.
    public let dials: [HelixDial]
    /// The target rings, 1 … 12, in level order.
    public let rings: [HelixRing]
    /// The forbidden capsules, 0 … 16.
    public let volumes: [HelixVolume]
    /// The move budget, 1 … 50.
    public let budget: Int
    /// Phase units added to every harmonic per spin tick, 0 … 1,024.
    public let spin: Int
    /// True only in negative fixtures: a solver proved no dial setting solves the level.
    public let certifiedImpossible: Bool

    /// Creates a checked level. Validation order: id, spirals (count; per spiral rise, samples, x harmonics, y
    /// harmonics), dials, rings, volumes, budget, spin; the first bad value throws.
    ///
    /// Cost: O(spirals · harmonics + dials + rings² + volumes). Deterministic.
    /// - Throws: the first ``HarmonicHelixError`` in that order.
    public init(id: String, spirals: [HelixSpiral], dials: [HelixDial], rings: [HelixRing], volumes: [HelixVolume],
                budget: Int, spin: Int, certifiedImpossible: Bool = false) throws(HarmonicHelixError) {
        try Self.checkID(id)
        try Self.checkSpirals(spirals)
        try Self.checkDials(dials, spirals: spirals)
        try Self.checkRings(rings, spirals: spirals)
        try Self.checkVolumes(volumes)
        guard Self.budgets.contains(budget) else { throw .budget(budget) }
        guard Self.spins.contains(spin) else { throw .spin(spin) }
        self.id = id
        self.spirals = spirals
        self.dials = dials
        self.rings = rings
        self.volumes = volumes
        self.budget = budget
        self.spin = spin
        self.certifiedImpossible = certifiedImpossible
    }

    /// The canonical stored form: `JSONEncoder` with `.sortedKeys` (no whitespace) followed by one LF.
    ///
    /// Deterministic and identical on every platform (integers, booleans and an ASCII id only). Cost: O(size).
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

    /// Decodes and re-checks a stored level. Order: unreadable JSON, schema, a missing or mistyped field, hold, the
    /// initializer's rules, canonical bytes.
    ///
    /// Cost: O(size). Deterministic.
    /// - Throws: ``HarmonicHelixError/encoding(_:)`` with "unreadable", "hold" or "noncanonical";
    ///   ``HarmonicHelixError/schema(_:)``; or the initializer's error.
    public static func decode(_ data: Data) throws(HarmonicHelixError) -> HarmonicHelixLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .encoding("unreadable") }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .encoding("unreadable") }
        guard stored.hold == hold else { throw .encoding("hold") }
        let level: HarmonicHelixLevel = try HarmonicHelixLevel(
            id: stored.id, spirals: stored.spirals, dials: stored.dials, rings: stored.rings, volumes: stored.volumes,
            budget: stored.budget, spin: stored.spin, certifiedImpossible: stored.certifiedImpossible)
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
        let spirals: [HelixSpiral]
        let dials: [HelixDial]
        let rings: [HelixRing]
        let volumes: [HelixVolume]
        let budget: Int
        let hold: Int
        let spin: Int
        let certifiedImpossible: Bool

        init(level: HarmonicHelixLevel) {
            schema = HarmonicHelixLevel.schema
            id = level.id
            spirals = level.spirals
            dials = level.dials
            rings = level.rings
            volumes = level.volumes
            budget = level.budget
            hold = HarmonicHelixLevel.hold
            spin = level.spin
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Validation

    /// Refuses an id that is not 1 … 64 characters of [a-z0-9-].
    private static func checkID(_ id: String) throws(HarmonicHelixError) {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxIDLength else { throw .id(id) }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { throw .id(id) }
        }
    }

    /// Refuses a bad spiral count, then per spiral a bad rise, sample count, x harmonics or y harmonics.
    private static func checkSpirals(_ spirals: [HelixSpiral]) throws(HarmonicHelixError) {
        guard spiralCounts.contains(spirals.count) else { throw .spiral(index: spirals.count, reason: "count") }
        for index in 0..<spirals.count {
            let spiral: HelixSpiral = spirals[index]
            guard rises.contains(spiral.rise) else { throw .spiral(index: index, reason: "rise") }
            guard sampleCounts.contains(spiral.samples) else { throw .spiral(index: index, reason: "samples") }
            try checkHarmonics(spiral.x, axis: "x", spiral: index)
            try checkHarmonics(spiral.y, axis: "y", spiral: index)
        }
    }

    /// Refuses a harmonic list outside the `HarmonicKernel` count and value ranges.
    private static func checkHarmonics(_ harmonics: [Harmonic], axis: String,
                                       spiral: Int) throws(HarmonicHelixError) {
        guard harmonics.count >= 1, harmonics.count <= HarmonicKernel.maxCount else {
            throw .harmonic(spiral: spiral, reason: "\(axis).count")
        }
        for index in 0..<harmonics.count {
            let h: Harmonic = harmonics[index]
            guard HarmonicKernel.amplitudeRange.contains(h.amplitude) else {
                throw .harmonic(spiral: spiral, reason: "\(axis).\(index).amplitude")
            }
            guard HarmonicKernel.frequencyRange.contains(h.frequency) else {
                throw .harmonic(spiral: spiral, reason: "\(axis).\(index).frequency")
            }
            guard HarmonicKernel.phaseRange.contains(h.phase) else {
                throw .harmonic(spiral: spiral, reason: "\(axis).\(index).phase")
            }
        }
    }

    /// Refuses a bad dial count, then per dial a missing spiral or harmonic, a bad step count or start.
    private static func checkDials(_ dials: [HelixDial], spirals: [HelixSpiral]) throws(HarmonicHelixError) {
        guard dialCounts.contains(dials.count) else { throw .dial(index: dials.count, reason: "count") }
        for index in 0..<dials.count {
            let dial: HelixDial = dials[index]
            guard dial.spiral >= 0, dial.spiral < spirals.count else { throw .dial(index: index, reason: "spiral") }
            let spiral: HelixSpiral = spirals[dial.spiral]
            let count: Int = dial.axis == .x ? spiral.x.count : spiral.y.count
            guard dial.harmonic >= 0, dial.harmonic < count else { throw .dial(index: index, reason: "harmonic") }
            let powerOfTwo: Bool = dial.steps > 0 && (dial.steps & (dial.steps - 1)) == 0
            guard dialSteps.contains(dial.steps), powerOfTwo else { throw .dial(index: index, reason: "steps") }
            guard dial.start >= 0, dial.start < dial.steps else { throw .dial(index: index, reason: "start") }
        }
    }

    /// Refuses a bad ring count; per ring a missing spiral, an order outside 0 … 11, a centre or radius out of
    /// range; then (in ring order) a duplicate order on one spiral, then an order gap.
    private static func checkRings(_ rings: [HelixRing], spirals: [HelixSpiral]) throws(HarmonicHelixError) {
        guard ringCounts.contains(rings.count) else { throw .ring(index: rings.count, reason: "count") }
        for index in 0..<rings.count {
            let ring: HelixRing = rings[index]
            guard ring.spiral >= 0, ring.spiral < spirals.count else { throw .ring(index: index, reason: "spiral") }
            guard ring.order >= 0, ring.order < ringCounts.upperBound else {
                throw .ring(index: index, reason: "order")
            }
            guard inRange(ring.centre) else { throw .ring(index: index, reason: "centre") }
            guard radii.contains(ring.radius) else { throw .ring(index: index, reason: "radius") }
        }
        for index in 0..<rings.count {
            for earlier in 0..<index where rings[earlier].spiral == rings[index].spiral
                && rings[earlier].order == rings[index].order {
                throw .ring(index: index, reason: "duplicate-order")
            }
        }
        for index in 0..<rings.count {
            var onSpiral: Int = 0
            for ring in rings where ring.spiral == rings[index].spiral { onSpiral += 1 }
            guard rings[index].order < onSpiral else { throw .ring(index: index, reason: "order-gap") }
        }
    }

    /// Refuses a bad volume count, then per volume an end or radius out of range.
    private static func checkVolumes(_ volumes: [HelixVolume]) throws(HarmonicHelixError) {
        guard volumeCounts.contains(volumes.count) else { throw .volume(index: volumes.count, reason: "count") }
        for index in 0..<volumes.count {
            let volume: HelixVolume = volumes[index]
            guard inRange(volume.a) else { throw .volume(index: index, reason: "a") }
            guard inRange(volume.b) else { throw .volume(index: index, reason: "b") }
            guard radii.contains(volume.radius) else { throw .volume(index: index, reason: "radius") }
        }
    }

    /// Whether every coordinate of `point` lies within ``coordinateRange``.
    private static func inRange(_ point: GridPoint) -> Bool {
        coordinateRange.contains(point.x) && coordinateRange.contains(point.y) && coordinateRange.contains(point.z)
    }
}
