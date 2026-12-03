// RippleClockworkField — feature R03-G02-01 T-R03G0201-006 (FR-R03G0201-004 … 007, 011; SC-R03G0201-004, 007;
// clarifications 1 … 4 and the second pass; research D3, D4, D5, D8; contract
// specs/r03-g02-01-domain-rules-normalized-action-cont/contracts/ripple-clockwork-core.md). The exact clock field of a
// level at a control setting: particle positions over the 512-tick cycle and at exact sub-ticks, the sagitta bound and
// sub-tick depth, node holds, volume contacts, the judgement and the trace hash. CPU integer truth; the renderer only
// portrays it.
//
// Effective gears: a dial sets its gear's phase to (step mod steps) · 65,536 / steps; a ratio selector sets its gear's
// ratio to allowed[index]. Position at sub-tick (t, j) of depth k (0 … 3, j 0 … 2^k − 1), kernel tick n = 2^k · t + j,
// kernel frequency f_i = 128 · r_i / 2^k (a whole number 16 … 1,024): x = round(HarmonicKernel.sum of (A_i, f_i,
// (φ_i + 16,384) mod 65,536)), y = round(sum of (A_i, f_i, φ_i)), z = round(sum of (V_i, f_i, φ_i)), each rounded half
// away from zero from Q30 to whole grid units (round(n, 2³⁰)); depth 0 is the tick itself. Since 128 · r · 512 =
// 65,536 · r, the path closes exactly after 512 ticks, and |x|, |y|, |z| ≤ 262,144.
//
// Node test: node i is held at hold tick (T_i + h) mod 512, h = 0 … 4, when the exact Int64 squared distance from the
// position to the centre is at most radius². `nodeHolds[i]` counts the held hold ticks; `firstMiss` is the first node
// in order with fewer than 5, at its first unheld hold tick.
//
// Volume test: S_k = ⌈10 · Σ_i (A_i + |V_i|) · r_i² / (524,288 · 4^k)⌉ + 1 (Int64, ceiling division); the depth is the
// smallest k in 0 … 3 with S_k ≤ ⌊r_min / 4⌋ (r_min the smallest capsule radius), else 3; with no volumes the depth is
// 0 and nothing is tested. Chord n joins sub-tick positions n and (n + 1) mod 512 · 2^k (the closing chord 511 → 0 is
// included). A chord touches a capsule when `SegmentDistance.verdict(squared, radius + S_k, bound(chord, axis))` is
// `inside` or `uncertain` (a zero-length axis is a sphere: point-to-segment distance from its end a; a zero-length
// chord is handled inside `SegmentDistance`). The first contact in the order tick, sub-tick, volume is reported.
// Nothing divides by a velocity; the bound uses only radii, lifts and ratios.
//
// The trace hash is `StableHash.sha256Hex` of the little-endian Int64 x, y, z of the 512 tick positions in tick
// order. Cost of a judgement: 512 positions plus 5 per node, and with volumes 512 · 2^k positions and 512 · 2^k ·
// volumes chord tests (at the limits 4,096 positions of 8 gears and 65,536 tests); no caches.

import Foundation
import VisualCoreMath

/// The first contact of the particle's path with a forbidden volume.
///
/// The chord starts at sub-tick `subTick` (0 … 2^depth − 1) of tick `tick` (0 … 511) and ends at the next sub-tick;
/// `volume` is the volume index. Cost: O(1).
public struct VolumeContact: Sendable, Equatable {
    /// The tick the touching chord starts in, 0 … 511.
    public let tick: Int
    /// The sub-tick the touching chord starts at, 0 … 2^depth − 1.
    public let subTick: Int
    /// The index of the touched volume.
    public let volume: Int

    /// The contact of the chord at (`tick`, `subTick`) with `volume`. Cost: O(1).
    public init(tick: Int, subTick: Int, volume: Int) {
        self.tick = tick
        self.subTick = subTick
        self.volume = volume
    }
}

/// The first node in order that is not held at all 5 hold ticks, and its first unheld hold tick.
///
/// Stands for the contract's `(order: Int, tick: Int)` tuple, which would prevent `Equatable` synthesis; the field
/// names are the same. Ranges: order 0 … 11, tick 0 … 511. Cost: O(1).
public struct ClockMiss: Sendable, Equatable {
    /// The node's order (equal to its index).
    public let order: Int
    /// The first hold tick (mod 512) at which the particle is outside the node.
    public let tick: Int

    /// The miss of node `order` at `tick`. Cost: O(1).
    public init(order: Int, tick: Int) {
        self.order = order
        self.tick = tick
    }
}

/// The judgement of a control setting over one clock cycle.
///
/// It carries every per-node fact and the first volume contact; ``isSolved`` is the win predicate. Deterministic;
/// cost O(1) to read.
public struct ClockJudgement: Sendable, Equatable {
    /// Per node in order: the number of hold ticks (0 … 5) at which the particle is inside the node.
    public let nodeHolds: [Int]
    /// The first node in order with fewer than 5 held ticks and its first unheld tick, or nil.
    public let firstMiss: ClockMiss?
    /// The first contact in the order tick, sub-tick, volume (uncertain counts as touching), or nil.
    public let contact: VolumeContact?
    /// The sub-tick depth k used for the volume test, 0 … 3 (0 when the level has no volumes).
    public let depth: Int

    /// A judgement from its parts. Cost: O(1).
    public init(nodeHolds: [Int], firstMiss: ClockMiss?, contact: VolumeContact?, depth: Int) {
        self.nodeHolds = nodeHolds
        self.firstMiss = firstMiss
        self.contact = contact
        self.depth = depth
    }

    /// Whether the setting wins: every node held at all 5 hold ticks and no volume touched. Cost: O(1).
    public var isSolved: Bool { firstMiss == nil && contact == nil }
}

/// Positions, the sagitta bound, the depth rule, the judgement and the trace hash of a level at a control setting.
public enum RippleClockworkField {
    /// Phase units in a full turn: 65,536.
    static let phaseUnits: Int = 65_536
    /// Kernel phase units per tick of a gear of ratio 1: 128.
    static let unitsPerTick: Int = 128
    /// The deepest sub-tick split: 3 (eighths of a tick).
    static let maxDepth: Int = 3

    /// The gears with each dial's phase and each selector's ratio applied, in level order.
    ///
    /// A dial at step s sets the phase to ((s mod steps) + steps) mod steps · 65,536 / steps; a selector at index i
    /// sets the ratio to allowed[i]. Range: `settings.dialSteps.count` == dial count, `settings.ratioIndices.count` ==
    /// selector count, each index within its `allowed` (checked by precondition). Exact; cost O(gears + controls).
    public static func effectiveGears(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> [ClockGear] {
        precondition(settings.dialSteps.count == level.dials.count, "one step per dial")
        precondition(settings.ratioIndices.count == level.ratios.count, "one index per ratio selector")
        var phases: [Int] = []
        var ratios: [Int] = []
        for gear in level.gears {
            phases.append(gear.phase)
            ratios.append(gear.ratio)
        }
        for d in 0..<level.dials.count {
            let dial: PhaseDial = level.dials[d]
            let step: Int = ((settings.dialSteps[d] % dial.steps) + dial.steps) % dial.steps
            phases[dial.gear] = step * (phaseUnits / dial.steps)
        }
        for s in 0..<level.ratios.count {
            let selector: RatioSelector = level.ratios[s]
            let index: Int = settings.ratioIndices[s]
            precondition(index >= 0 && index < selector.allowed.count, "ratio index \(index) out of range")
            ratios[selector.gear] = selector.allowed[index]
        }
        var result: [ClockGear] = []
        for g in 0..<level.gears.count {
            let gear: ClockGear = level.gears[g]
            result.append(ClockGear(radius: gear.radius, lift: gear.lift, ratio: ratios[g], phase: phases[g]))
        }
        return result
    }

    /// The particle's position at sub-tick `sub` of tick `tick` at depth `depth` (the tick itself at depth 0).
    ///
    /// Range: 1 … 8 gears in the level ranges; `tick` ≥ 0 with 2^depth · tick + sub ≤ 2³¹ − 1 (positions repeat every
    /// 512 ticks); `depth` 0 … 3; `sub` 0 … 2^depth − 1. Result within ±262,144 per coordinate. Exact and identical on
    /// every platform (integer CORDIC, half-away-from-zero rounding). Cost: 3 kernel sums of `gears.count` terms.
    public static func position(_ gears: [ClockGear], tick: Int, depth: Int = 0, sub: Int = 0) -> GridPoint {
        precondition(depth >= 0 && depth <= maxDepth, "depth \(depth) out of range")
        precondition(sub >= 0 && sub < (1 << depth), "sub-tick \(sub) out of range")
        precondition(tick >= 0, "tick \(tick) is negative")
        return kernelPosition(gears, kernelTick: (tick << depth) + sub, depth: depth)
    }

    /// The 512 tick positions of the level at `settings`, ticks 0 … 511 in order.
    ///
    /// Range: as ``effectiveGears(_:_:)``. Deterministic. Cost: 512 positions.
    public static func cycle(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> [GridPoint] {
        let gears: [ClockGear] = effectiveGears(level, settings)
        var points: [GridPoint] = []
        points.reserveCapacity(RippleClockworkLevel.cycle)
        for t in 0..<RippleClockworkLevel.cycle {
            points.append(kernelPosition(gears, kernelTick: t, depth: 0))
        }
        return points
    }

    /// The sagitta bound S_k = ⌈10 · Σ (radius + |lift|) · ratio² / (524,288 · 4^depth)⌉ + 1 in grid units.
    ///
    /// An upper bound on how far the path between two consecutive sub-ticks of depth `depth` leaves the chord between
    /// their rounded positions (π² < 10; the + 1 covers rounding the ends). Range: gears in the level ranges, `depth`
    /// 0 … 3; result 2 … 641 at depth 0. Exact Int64; cost O(gears).
    public static func sagitta(_ gears: [ClockGear], depth: Int) -> Int {
        precondition(depth >= 0 && depth <= maxDepth, "depth \(depth) out of range")
        var total: Int64 = 0
        for gear in gears {
            let ratio: Int64 = Int64(gear.ratio)
            total += (Int64(gear.radius) + Int64(gear.lift.magnitude)) * ratio * ratio
        }
        let numerator: Int64 = 10 * total
        let denominator: Int64 = 524_288 << Int64(2 * depth)
        return Int((numerator + denominator - 1) / denominator) + 1
    }

    /// The sub-tick depth: the smallest k in 0 … 3 with ``sagitta(_:depth:)`` ≤ ⌊`minRadius` / 4⌋, else 3.
    ///
    /// Range: `minRadius` the smallest capsule radius (1 … 262,144; smaller values give 3). Exact; cost O(gears).
    public static func depth(_ gears: [ClockGear], minRadius: Int) -> Int {
        let limit: Int = minRadius / 4
        for k in 0...maxDepth where sagitta(gears, depth: k) <= limit {
            return k
        }
        return maxDepth
    }

    /// Judges a control setting over one clock cycle (see the file header for the rules).
    ///
    /// Range: as ``effectiveGears(_:_:)``. Independent of the level's budget and certificate. Deterministic. Cost: at
    /// most 4,096 positions and 65,536 chord tests; it stops at the first contact.
    public static func judge(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> ClockJudgement {
        let gears: [ClockGear] = effectiveGears(level, settings)
        var ticks: [GridPoint] = []
        ticks.reserveCapacity(RippleClockworkLevel.cycle)
        for t in 0..<RippleClockworkLevel.cycle {
            ticks.append(kernelPosition(gears, kernelTick: t, depth: 0))
        }
        var holds: [Int] = []
        var miss: ClockMiss? = nil
        for node in level.nodes {
            var held: Int = 0
            var firstUnheld: Int = -1
            for h in 0..<RippleClockworkLevel.hold {
                let t: Int = (node.tick + h) % RippleClockworkLevel.cycle
                if inside(ticks[t], node) {
                    held += 1
                } else if firstUnheld < 0 {
                    firstUnheld = t
                }
            }
            holds.append(held)
            if miss == nil && held < RippleClockworkLevel.hold {
                miss = ClockMiss(order: node.order, tick: firstUnheld)
            }
        }
        if level.volumes.isEmpty {
            return ClockJudgement(nodeHolds: holds, firstMiss: miss, contact: nil, depth: 0)
        }
        var minRadius: Int = Int.max
        for volume in level.volumes { minRadius = min(minRadius, volume.radius) }
        let k: Int = depth(gears, minRadius: minRadius)
        let contact: VolumeContact? = firstContact(level, gears: gears, depth: k)
        return ClockJudgement(nodeHolds: holds, firstMiss: miss, contact: contact, depth: k)
    }

    /// The lowercase hex SHA-256 of the little-endian Int64 x, y, z of the 512 tick positions in tick order.
    ///
    /// Range: as ``effectiveGears(_:_:)``. Identical on every platform. Cost: 512 positions and 12,288 bytes hashed.
    public static func traceHash(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(RippleClockworkLevel.cycle * 24)
        for point in cycle(level, settings) {
            appendLittleEndian(Int64(point.x), to: &bytes)
            appendLittleEndian(Int64(point.y), to: &bytes)
            appendLittleEndian(Int64(point.z), to: &bytes)
        }
        return StableHash.sha256Hex(bytes)
    }

    // MARK: Internals

    /// n / 2³⁰ rounded half away from zero.
    static func rounded(_ n: Int64) -> Int64 {
        let half: Int64 = 1 << 29
        if n >= 0 { return (n + half) >> 30 }
        return -((-n + half) >> 30)
    }

    /// The position at kernel tick `kernelTick` with frequencies 128 · ratio / 2^depth.
    static func kernelPosition(_ gears: [ClockGear], kernelTick: Int, depth: Int) -> GridPoint {
        var xs: [Harmonic] = []
        var ys: [Harmonic] = []
        var zs: [Harmonic] = []
        xs.reserveCapacity(gears.count)
        ys.reserveCapacity(gears.count)
        zs.reserveCapacity(gears.count)
        for gear in gears {
            let frequency: Int32 = Int32((unitsPerTick * gear.ratio) >> depth)
            let phase: Int32 = Int32(gear.phase & (phaseUnits - 1))
            let cosine: Int32 = Int32((gear.phase + phaseUnits / 4) & (phaseUnits - 1))
            xs.append(Harmonic(amplitude: Int32(gear.radius), frequency: frequency, phase: cosine))
            ys.append(Harmonic(amplitude: Int32(gear.radius), frequency: frequency, phase: phase))
            zs.append(Harmonic(amplitude: Int32(gear.lift), frequency: frequency, phase: phase))
        }
        let tick: Int64 = Int64(kernelTick)
        return GridPoint(x: Int(rounded(kernelSum(xs, tick: tick))), y: Int(rounded(kernelSum(ys, tick: tick))),
                         z: Int(rounded(kernelSum(zs, tick: tick))))
    }

    /// `HarmonicKernel.sum` of checked harmonics at a tick ≥ 0, which cannot throw.
    private static func kernelSum(_ harmonics: [Harmonic], tick: Int64) -> Int64 {
        do {
            return try HarmonicKernel.sum(harmonics, tick: tick)
        } catch {
            preconditionFailure("checked gears never fail: \(error)")
        }
    }

    /// Whether `point` is within the node: exact Int64 squared distance ≤ radius².
    private static func inside(_ point: GridPoint, _ node: ClockNode) -> Bool {
        let dx: Int64 = Int64(point.x - node.centre.x)
        let dy: Int64 = Int64(point.y - node.centre.y)
        let dz: Int64 = Int64(point.z - node.centre.z)
        let r: Int64 = Int64(node.radius)
        return dx * dx + dy * dy + dz * dz <= r * r
    }

    /// The first chord, then volume, within a capsule's radius plus S_k or too close to call, or nil.
    private static func firstContact(_ level: RippleClockworkLevel, gears: [ClockGear],
                                     depth k: Int) -> VolumeContact? {
        let s: Int = sagitta(gears, depth: k)
        let count: Int = RippleClockworkLevel.cycle << k
        var points: [Vec3] = []
        points.reserveCapacity(count)
        for n in 0..<count {
            points.append(vector(kernelPosition(gears, kernelTick: n, depth: k)))
        }
        var axes: [Segment3] = []
        for volume in level.volumes { axes.append(segment(vector(volume.a), vector(volume.b))) }
        let mask: Int = (1 << k) - 1
        for n in 0..<count {
            let chord: Segment3 = segment(points[n], points[(n + 1) % count])
            for v in 0..<level.volumes.count {
                let volume: ClockVolume = level.volumes[v]
                let d2: Double
                if volume.a == volume.b {
                    d2 = SegmentDistance.squared(point: axes[v].a, segment: chord)
                } else {
                    d2 = SegmentDistance.squared(chord, axes[v])
                }
                let b: Double = SegmentDistance.bound(chord, axes[v])
                if verdict(d2, radius: volume.radius + s, bound: b) != .outside {
                    return VolumeContact(tick: n >> k, subTick: n & mask, volume: v)
                }
            }
        }
        return nil
    }

    /// The contact verdict for in-range values, which cannot throw.
    private static func verdict(_ d2: Double, radius: Int, bound: Double) -> ContactVerdict {
        do {
            return try SegmentDistance.verdict(distanceSquared: d2, radius: Double(radius), bound: bound)
        } catch {
            preconditionFailure("in-range distances never fail: \(error)")
        }
    }

    /// A segment of checked coordinates (within 1,000,000), which cannot throw.
    private static func segment(_ a: Vec3, _ b: Vec3) -> Segment3 {
        do {
            return try Segment3(a, b)
        } catch {
            preconditionFailure("checked coordinates never fail: \(error)")
        }
    }

    /// The exact `Double` vector of a grid point.
    private static func vector(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x), Double(point.y), Double(point.z))
    }

    /// Appends the 8 little-endian bytes of `value`.
    private static func appendLittleEndian(_ value: Int64, to bytes: inout [UInt8]) {
        let bits: UInt64 = UInt64(bitPattern: value)
        for index in 0..<8 {
            bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(index * 8)))
        }
    }
}
