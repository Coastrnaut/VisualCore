// RippleClockworkLevel — feature R03-G02-01 T-R03G0201-004 (FR-R03G0201-001 … 003; SC-R03G0201-001, 002;
// clarifications 1, 5 and the second pass; research D2; contract specs/r03-g02-01-domain-rules-normalized-action-cont/
// contracts/ripple-clockwork-core.md). An immutable, checked Ripple Clockwork level: up to eight gears whose circular
// waves add up to the particle's path (radii and lifts in grid units, 1,024 grid units per world unit), the phase dials
// and ratio selectors the player changes, the target nodes the particle must sit in at their scheduled ticks, the
// forbidden capsules, the move budget and the hold length (5).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters; gears 1 … 8 with radius 1 … 32,768, lift
// −32,768 … 32,768, ratio 1 … 8 and phase 0 … 65,535; dials 0 … 8, at most one per gear, steps a power of two
// 4 … 1,024 (it divides 65,536), start 0 … steps − 1; ratio selectors 0 … 4, at most one per gear, allowed ratios
// strictly increasing within 1 … 8 (2 … 8 entries), start an index into them; at least one control; nodes 1 … 12,
// listed in their order (node i has order i), centre within ±1,000,000 per coordinate, radius 1 … 262,144, tick
// 0 … 511, ticks strictly increasing, hold windows T … T + 4 (mod 512) disjoint; volumes 0 … 16, ends within
// ±1,000,000, radius 1 … 262,144; budget 1 … 50. Validation order: id, gears, dials, ratios, controls, nodes, volumes,
// budget (then, when decoding, schema first and hold last); the first bad value throws.
//
// Stored form: JSON schema 1 (`JSONEncoder` with `.sortedKeys`, no whitespace) plus one LF, keys `budget`,
// `certifiedImpossible`, `dials`, `gears`, `hold`, `id`, `nodes`, `ratios`, `schema`, `volumes`; points are {x, y, z}.
// The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON →
// `encoding("unreadable")`; schema other than 1 → `schema(n)`; a missing or mistyped field → `encoding("unreadable")`;
// a value the initializer refuses → that error; hold other than 5 → `hold(n)`; bytes that differ from the canonical
// encoding of the decoded level (so the fingerprint would differ from the content) → `encoding("noncanonical")`.
// Modelled on Harmonic Helix (R03-G01-01).

import Foundation
import VisualCoreMath

/// A point in integer grid units (1,024 per world unit).
///
/// Levels accept stored coordinates within ±1,000,000 (``RippleClockworkLevel/coordinateRange``), which `Double` and
/// `Segment3` represent exactly; particle positions stay within ±262,144. Cost: O(1); exact.
public struct GridPoint: Sendable, Hashable, Codable {
    /// The x coordinate in grid units.
    public let x: Int
    /// The y coordinate in grid units.
    public let y: Int
    /// The z coordinate (the lift axis) in grid units.
    public let z: Int

    /// The point (x, y, z), unchecked (levels check it). Cost: O(1).
    public init(x: Int, y: Int, z: Int) {
        self.x = x
        self.y = y
        self.z = z
    }
}

/// One gear: a circular wave of `radius` in the floor plane, tilted by `lift`, turning `ratio` times per clock cycle
/// from `phase`.
///
/// Its contribution at tick t is (radius · cos θ, radius · sin θ, lift · sin θ) with θ = 2π(128 · ratio · t + phase) /
/// 65,536. Ranges (checked by the level): radius 1 … 32,768, lift −32,768 … 32,768 grid units, ratio 1 … 8, phase
/// 0 … 65,535. A dial overrides the phase and a ratio selector the ratio. Cost: O(1).
public struct ClockGear: Sendable, Equatable, Codable {
    /// The circle radius in grid units, 1 … 32,768.
    public let radius: Int
    /// The out-of-plane amplitude in grid units, −32,768 … 32,768 (0 keeps the gear in the floor plane).
    public let lift: Int
    /// Whole turns per clock cycle of 512 ticks, 1 … 8.
    public let ratio: Int
    /// The phase at tick 0 in 1/65,536 of a turn, 0 … 65,535.
    public let phase: Int

    /// The gear of `radius`, `lift`, `ratio` and `phase`, unchecked (levels check it). Cost: O(1).
    public init(radius: Int, lift: Int, ratio: Int, phase: Int) {
        self.radius = radius
        self.lift = lift
        self.ratio = ratio
        self.phase = phase
    }
}

/// A phase dial: at step s it sets its gear's phase to s · 65,536 / steps.
///
/// Ranges (checked by the level): `gear` an existing gear with no other dial, `steps` a power of two 4 … 1,024,
/// `start` 0 … steps − 1. Cost: O(1).
public struct PhaseDial: Sendable, Equatable, Codable {
    /// The index of the gear the dial turns.
    public let gear: Int
    /// The number of steps in a full turn: a power of two 4 … 1,024.
    public let steps: Int
    /// The starting step, 0 … steps − 1.
    public let start: Int

    /// The dial on `gear` with `steps` and `start`, unchecked. Cost: O(1).
    public init(gear: Int, steps: Int, start: Int) {
        self.gear = gear
        self.steps = steps
        self.start = start
    }
}

/// A ratio selector: at index i it sets its gear's ratio to `allowed[i]`.
///
/// Ranges (checked by the level): `gear` an existing gear with no other selector, `allowed` 2 … 8 strictly increasing
/// ratios within 1 … 8, `start` an index into `allowed`. Cost: O(1).
public struct RatioSelector: Sendable, Equatable, Codable {
    /// The index of the gear whose ratio is chosen.
    public let gear: Int
    /// The allowed ratios, strictly increasing within 1 … 8, 2 … 8 entries.
    public let allowed: [Int]
    /// The starting index into `allowed`.
    public let start: Int

    /// The selector on `gear` over `allowed` starting at index `start`, unchecked. Cost: O(1).
    public init(gear: Int, allowed: [Int], start: Int) {
        self.gear = gear
        self.allowed = allowed
        self.start = start
    }
}

/// A target node: a sphere of `radius` around `centre` that the particle must be inside at ticks `tick` …
/// `tick` + 4 (modulo 512), as the `order`-th node.
///
/// Ranges (checked by the level): order equal to the node's index, centre within ±1,000,000, radius 1 … 262,144 grid
/// units, tick 0 … 511. Cost: O(1).
public struct ClockNode: Sendable, Equatable, Codable {
    /// The node's place in the order around the clock, from 0 (equal to its index in the level).
    public let order: Int
    /// The centre in grid units.
    public let centre: GridPoint
    /// The radius in grid units, 1 … 262,144.
    public let radius: Int
    /// The scheduled tick of the first hold tick, 0 … 511.
    public let tick: Int

    /// The node of `order`, `centre`, `radius` and `tick`, unchecked. Cost: O(1).
    public init(order: Int, centre: GridPoint, radius: Int, tick: Int) {
        self.order = order
        self.centre = centre
        self.radius = radius
        self.tick = tick
    }
}

/// A forbidden capsule: the points within `radius` of the segment a–b (a sphere when a == b).
///
/// Ranges (checked by the level): ends within ±1,000,000, radius 1 … 262,144 grid units. Cost: O(1).
public struct ClockVolume: Sendable, Equatable, Codable {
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

/// The control settings: one step per dial and one allowed-ratio index per selector, in level order.
///
/// This is the whole puzzle state (the move budget is not part of it). Ranges: `dialSteps[d]` any integer (taken
/// modulo the dial's steps where used), `ratioIndices[s]` an index into selector s's `allowed`. Cost: O(controls).
public struct ClockSettings: Sendable, Hashable, Codable {
    /// The step of each dial, in level order.
    public var dialSteps: [Int]
    /// The allowed-ratio index of each ratio selector, in level order.
    public var ratioIndices: [Int]

    /// The settings `dialSteps` and `ratioIndices`, unchecked. Cost: O(controls).
    public init(dialSteps: [Int], ratioIndices: [Int]) {
        self.dialSteps = dialSteps
        self.ratioIndices = ratioIndices
    }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
public enum RippleClockworkError: Error, Sendable, Equatable {
    /// The stored schema is not 1 (the value found).
    case schema(Int)
    /// The id is not a lowercase slug [a-z0-9-] of 1 … 64 characters (the id found).
    case id(String)
    /// A gear is refused: `index` (the count itself for "count") and "count", "radius", "lift", "ratio" or "phase".
    case gear(index: Int, reason: String)
    /// A dial is refused: `index` (the count for "count") and "count", "gear", "duplicate", "steps" or "start".
    case dial(index: Int, reason: String)
    /// A ratio selector is refused: `index` (the count for "count") and "count", "gear", "duplicate",
    /// "allowed-count", "allowed-range", "allowed-order" or "start".
    case ratio(index: Int, reason: String)
    /// The level has neither a dial nor a ratio selector.
    case controls
    /// A node is refused: `index` (the count for "count") and "count", "order", "centre", "radius", "tick",
    /// "tick-order" (not later than the previous node) or "overlap" (hold windows share a tick modulo 512).
    case node(index: Int, reason: String)
    /// A volume is refused: `index` (the count for "count") and "count", "a", "b" or "radius".
    case volume(index: Int, reason: String)
    /// The budget is outside 1 … 50 (the value found).
    case budget(Int)
    /// The stored hold is not 5 (the value found).
    case hold(Int)
    /// The stored bytes are unreadable ("unreadable") or not canonical ("noncanonical").
    case encoding(String)

    /// The stable reason code: "r3-g02.schema", "r3-g02.id", "r3-g02.gear", "r3-g02.dial", "r3-g02.ratio",
    /// "r3-g02.controls", "r3-g02.node", "r3-g02.volume", "r3-g02.budget", "r3-g02.hold" or "r3-g02.encoding".
    /// Cost: O(1).
    public var reasonCode: String {
        switch self {
        case .schema: "r3-g02.schema"
        case .id: "r3-g02.id"
        case .gear: "r3-g02.gear"
        case .dial: "r3-g02.dial"
        case .ratio: "r3-g02.ratio"
        case .controls: "r3-g02.controls"
        case .node: "r3-g02.node"
        case .volume: "r3-g02.volume"
        case .budget: "r3-g02.budget"
        case .hold: "r3-g02.hold"
        case .encoding: "r3-g02.encoding"
        }
    }
}

/// A checked Ripple Clockwork level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct RippleClockworkLevel: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// Grid units per world unit: 1,024.
    public static let gridPerUnit: Int = 1_024
    /// Ticks in one clock cycle: 512 (every ratio 1 … 8 closes the path exactly after it).
    public static let cycle: Int = 512
    /// Ticks a node must hold the particle: 5.
    public static let hold: Int = 5
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The gear count range: 1 … 8.
    public static let gearCounts: ClosedRange<Int> = 1...8
    /// The gear radius range in grid units: 1 … 32,768.
    public static let gearRadii: ClosedRange<Int> = 1...32_768
    /// The gear lift range in grid units: −32,768 … 32,768.
    public static let lifts: ClosedRange<Int> = -32_768...32_768
    /// The gear ratio range: 1 … 8.
    public static let gearRatios: ClosedRange<Int> = 1...8
    /// The phase range: 0 … 65,535.
    public static let phases: ClosedRange<Int> = 0...65_535
    /// The dial count range: 0 … 8.
    public static let dialCounts: ClosedRange<Int> = 0...8
    /// The dial step count range (powers of two only): 4 … 1,024.
    public static let dialSteps: ClosedRange<Int> = 4...1_024
    /// The ratio selector count range: 0 … 4.
    public static let selectorCounts: ClosedRange<Int> = 0...4
    /// The allowed-ratio list length range: 2 … 8.
    public static let allowedCounts: ClosedRange<Int> = 2...8
    /// The node count range: 1 … 12.
    public static let nodeCounts: ClosedRange<Int> = 1...12
    /// The node tick range: 0 … 511.
    public static let ticks: ClosedRange<Int> = 0...511
    /// The volume count range: 0 … 16.
    public static let volumeCounts: ClosedRange<Int> = 0...16
    /// The node and volume radius range in grid units: 1 … 262,144.
    public static let radii: ClosedRange<Int> = 1...262_144
    /// The coordinate range of node centres and volume ends: −1,000,000 … 1,000,000.
    public static let coordinateRange: ClosedRange<Int> = -1_000_000...1_000_000
    /// The budget range in moves: 1 … 50.
    public static let budgets: ClosedRange<Int> = 1...50

    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The gears, 1 … 8, in level order.
    public let gears: [ClockGear]
    /// The phase dials, 0 … 8, in control order.
    public let dials: [PhaseDial]
    /// The ratio selectors, 0 … 4, in control order (after the dials).
    public let ratios: [RatioSelector]
    /// The target nodes, 1 … 12, listed in their order.
    public let nodes: [ClockNode]
    /// The forbidden capsules, 0 … 16.
    public let volumes: [ClockVolume]
    /// The move budget, 1 … 50.
    public let budget: Int
    /// True only in negative fixtures: a solver proved that no control setting solves the level.
    public let certifiedImpossible: Bool

    /// Creates a checked level. Validation order: id, gears, dials, ratios, controls, nodes, volumes, budget; the
    /// first bad value throws.
    ///
    /// Cost: O(gears + dials² + ratios · (ratios + 8) + nodes + volumes). Deterministic.
    /// - Throws: the first ``RippleClockworkError`` in that order.
    public init(id: String, gears: [ClockGear], dials: [PhaseDial], ratios: [RatioSelector], nodes: [ClockNode],
                volumes: [ClockVolume], budget: Int, certifiedImpossible: Bool = false) throws(RippleClockworkError) {
        try Self.checkID(id)
        try Self.checkGears(gears)
        try Self.checkDials(dials, gearCount: gears.count)
        try Self.checkRatios(ratios, gearCount: gears.count)
        guard dials.count + ratios.count >= 1 else { throw .controls }
        try Self.checkNodes(nodes)
        try Self.checkVolumes(volumes)
        guard Self.budgets.contains(budget) else { throw .budget(budget) }
        self.id = id
        self.gears = gears
        self.dials = dials
        self.ratios = ratios
        self.nodes = nodes
        self.volumes = volumes
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The settings at the level's start: each dial's `start` and each selector's `start`, in level order.
    ///
    /// Cost: O(controls). Deterministic.
    public var startSettings: ClockSettings {
        var steps: [Int] = []
        for dial in dials { steps.append(dial.start) }
        var indices: [Int] = []
        for selector in ratios { indices.append(selector.start) }
        return ClockSettings(dialSteps: steps, ratioIndices: indices)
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

    /// Decodes and re-checks a stored level. Order: unreadable JSON, schema, a missing or mistyped field, the
    /// initializer's rules, hold, canonical bytes.
    ///
    /// Cost: O(size). Deterministic.
    /// - Throws: ``RippleClockworkError/encoding(_:)`` with "unreadable" or "noncanonical";
    ///   ``RippleClockworkError/schema(_:)``; the initializer's error; or ``RippleClockworkError/hold(_:)``.
    public static func decode(_ data: Data) throws(RippleClockworkError) -> RippleClockworkLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .encoding("unreadable") }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .encoding("unreadable") }
        let level: RippleClockworkLevel = try RippleClockworkLevel(
            id: stored.id, gears: stored.gears, dials: stored.dials, ratios: stored.ratios, nodes: stored.nodes,
            volumes: stored.volumes, budget: stored.budget, certifiedImpossible: stored.certifiedImpossible)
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
        let gears: [ClockGear]
        let dials: [PhaseDial]
        let ratios: [RatioSelector]
        let nodes: [ClockNode]
        let volumes: [ClockVolume]
        let budget: Int
        let hold: Int
        let certifiedImpossible: Bool

        init(level: RippleClockworkLevel) {
            schema = RippleClockworkLevel.schema
            id = level.id
            gears = level.gears
            dials = level.dials
            ratios = level.ratios
            nodes = level.nodes
            volumes = level.volumes
            budget = level.budget
            hold = RippleClockworkLevel.hold
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Validation

    /// Refuses an id that is not 1 … 64 characters of [a-z0-9-].
    private static func checkID(_ id: String) throws(RippleClockworkError) {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxIDLength else { throw .id(id) }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { throw .id(id) }
        }
    }

    /// Refuses a bad gear count, then per gear a bad radius, lift, ratio or phase.
    private static func checkGears(_ gears: [ClockGear]) throws(RippleClockworkError) {
        guard gearCounts.contains(gears.count) else { throw .gear(index: gears.count, reason: "count") }
        for index in 0..<gears.count {
            let gear: ClockGear = gears[index]
            guard gearRadii.contains(gear.radius) else { throw .gear(index: index, reason: "radius") }
            guard lifts.contains(gear.lift) else { throw .gear(index: index, reason: "lift") }
            guard gearRatios.contains(gear.ratio) else { throw .gear(index: index, reason: "ratio") }
            guard phases.contains(gear.phase) else { throw .gear(index: index, reason: "phase") }
        }
    }

    /// Refuses a bad dial count, then per dial a missing gear, a second dial on one gear, a bad step count or start.
    private static func checkDials(_ dials: [PhaseDial], gearCount: Int) throws(RippleClockworkError) {
        guard dialCounts.contains(dials.count) else { throw .dial(index: dials.count, reason: "count") }
        for index in 0..<dials.count {
            let dial: PhaseDial = dials[index]
            guard dial.gear >= 0, dial.gear < gearCount else { throw .dial(index: index, reason: "gear") }
            for earlier in 0..<index where dials[earlier].gear == dial.gear {
                throw .dial(index: index, reason: "duplicate")
            }
            let powerOfTwo: Bool = dial.steps > 0 && (dial.steps & (dial.steps - 1)) == 0
            guard dialSteps.contains(dial.steps), powerOfTwo else { throw .dial(index: index, reason: "steps") }
            guard dial.start >= 0, dial.start < dial.steps else { throw .dial(index: index, reason: "start") }
        }
    }

    /// Refuses a bad selector count, then per selector a missing gear, a second selector on one gear, an allowed list
    /// of bad length, a ratio outside 1 … 8, a list that does not strictly increase, or a bad start.
    private static func checkRatios(_ selectors: [RatioSelector], gearCount: Int) throws(RippleClockworkError) {
        guard selectorCounts.contains(selectors.count) else {
            throw .ratio(index: selectors.count, reason: "count")
        }
        for index in 0..<selectors.count {
            let selector: RatioSelector = selectors[index]
            guard selector.gear >= 0, selector.gear < gearCount else { throw .ratio(index: index, reason: "gear") }
            for earlier in 0..<index where selectors[earlier].gear == selector.gear {
                throw .ratio(index: index, reason: "duplicate")
            }
            let allowed: [Int] = selector.allowed
            guard allowedCounts.contains(allowed.count) else { throw .ratio(index: index, reason: "allowed-count") }
            for ratio in allowed where !gearRatios.contains(ratio) {
                throw .ratio(index: index, reason: "allowed-range")
            }
            for position in 1..<allowed.count where allowed[position] <= allowed[position - 1] {
                throw .ratio(index: index, reason: "allowed-order")
            }
            guard selector.start >= 0, selector.start < allowed.count else {
                throw .ratio(index: index, reason: "start")
            }
        }
    }

    /// Refuses a bad node count; per node an order other than its index, a centre, radius or tick out of range;
    /// then (in node order) a tick not later than the previous node's, then hold windows that share a tick modulo 512
    /// (the last node's window may wrap past tick 511 onto the first node's).
    private static func checkNodes(_ nodes: [ClockNode]) throws(RippleClockworkError) {
        guard nodeCounts.contains(nodes.count) else { throw .node(index: nodes.count, reason: "count") }
        for index in 0..<nodes.count {
            let node: ClockNode = nodes[index]
            guard node.order == index else { throw .node(index: index, reason: "order") }
            guard inRange(node.centre) else { throw .node(index: index, reason: "centre") }
            guard radii.contains(node.radius) else { throw .node(index: index, reason: "radius") }
            guard ticks.contains(node.tick) else { throw .node(index: index, reason: "tick") }
        }
        for index in 1..<nodes.count where nodes[index].tick <= nodes[index - 1].tick {
            throw .node(index: index, reason: "tick-order")
        }
        for index in 1..<nodes.count where nodes[index].tick - nodes[index - 1].tick < hold {
            throw .node(index: index, reason: "overlap")
        }
        let last: Int = nodes.count - 1
        if last > 0 && nodes[0].tick + cycle - nodes[last].tick < hold {
            throw .node(index: last, reason: "overlap")
        }
    }

    /// Refuses a bad volume count, then per volume an end or radius out of range.
    private static func checkVolumes(_ volumes: [ClockVolume]) throws(RippleClockworkError) {
        guard volumeCounts.contains(volumes.count) else { throw .volume(index: volumes.count, reason: "count") }
        for index in 0..<volumes.count {
            let volume: ClockVolume = volumes[index]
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
