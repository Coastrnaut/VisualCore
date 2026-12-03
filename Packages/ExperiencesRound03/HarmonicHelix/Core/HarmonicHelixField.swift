// HarmonicHelixField — feature R03-G01-01 T-R03G0101-006 (FR-R03G0101-004 … 007, 011; SC-R03G0101-004, 007;
// clarifications Q1 … Q4; research D3, D4; contract specs/r03-g01-01-domain-rules-normalized-action-cont/contracts/
// harmonic-helix-core.md). The exact field of a level at a dial setting: spiral samples, ring passes, volume contacts,
// the win judgement and the sample-trace hash. CPU integer truth; the renderer only portrays it.
//
// Sample k of a spiral at spin tick t: each harmonic's phase becomes (phase + Σ dial phases aimed at it + spin · t)
// mod 65,536, a dial phase being step · 65,536 / steps; x and y are `HarmonicKernel.sum` of the axis's harmonics at
// tick k, rounded half away from zero from Q30 to grid units (round(n, 2³⁰)); z = k · rise. Coordinates are whole
// numbers with |x|, |y| ≤ 262,144 and 0 ≤ z ≤ 997,983, exact in `Double` and inside `Segment3`'s 1,000,000.
//
// Judgement at spin ticks t = 0 … hold − 1 (hold 6): segment j joins samples j and j + 1. A spiral passes a ring when
// some segment gives `verdict(squared(point: centre, segment:), radius, bound(segment, centre))` == inside (uncertain
// does not pass); the entry index is the first such segment. A spiral's rings are in order when every ring passes and
// the entry indices strictly increase with the ring order. A spiral touches a capsule when some segment gives inside
// or uncertain for `verdict(squared(segment, axis), radius, bound(segment, axis))` (a zero-length axis is a sphere:
// point-to-segment distance from its end a); the first contact in the order spiral, segment, volume is reported. A
// tick is satisfied when every spiral is in order and nothing touches. `holdTicks` counts satisfied ticks from 0 up to
// the first unsatisfied one; the passes, order and contact are those of that first unsatisfied tick, or of the last
// tick when all hold. The trace hash is `StableHash.sha256Hex` of the little-endian Int64 x, y, z of every sample,
// ticks 0 … hold − 1 outermost, then spirals in level order, then samples in index order.
// R03-G01-02 T-R03G0102-002 adds the internal per-spiral `spiralHolds`, sharing the per-spiral tick code with `judge`.
// Cost per tick: O(samples · (harmonics + rings + volumes)) per spiral; at the limits 3 · 511 · 28 segment tests.

import Foundation
import VisualCoreMath

/// The first contact of a spiral with a forbidden volume.
///
/// Indices are 0-based: the spiral, the segment (joining samples `segment` and `segment + 1`) and the volume. Cost:
/// O(1).
public struct HelixContact: Sendable, Equatable {
    /// The spiral index.
    public let spiral: Int
    /// The segment index, 0 … samples − 2.
    public let segment: Int
    /// The volume index.
    public let volume: Int

    /// The contact of `spiral`'s `segment` with `volume`. Cost: O(1).
    public init(spiral: Int, segment: Int, volume: Int) {
        self.spiral = spiral
        self.segment = segment
        self.volume = volume
    }
}

/// The judgement of a dial setting over the hold ticks.
///
/// `ringPasses`, `inOrder` and `volumeContact` describe the first unsatisfied spin tick, or the last tick when every
/// tick is satisfied. Deterministic; cost O(1) to read.
public struct HelixJudgement: Sendable, Equatable {
    /// Per spiral, per ring order: whether the spiral passes that ring (uncertain counts as not passing).
    public let ringPasses: [[Bool]]
    /// Per spiral: every ring passed with strictly increasing entry segments.
    public let inOrder: [Bool]
    /// The first contact in the order spiral, segment, volume (uncertain counts as touching), or nil.
    public let volumeContact: HelixContact?
    /// Consecutive satisfied spin ticks from 0, 0 … ``HarmonicHelixLevel/hold``.
    public let holdTicks: Int

    /// A judgement from its parts. Cost: O(1).
    public init(ringPasses: [[Bool]], inOrder: [Bool], volumeContact: HelixContact?, holdTicks: Int) {
        self.ringPasses = ringPasses
        self.inOrder = inOrder
        self.volumeContact = volumeContact
        self.holdTicks = holdTicks
    }

    /// Whether the setting wins: `holdTicks` == ``HarmonicHelixLevel/hold`` (6). Cost: O(1).
    public var isSolved: Bool { holdTicks == HarmonicHelixLevel.hold }
}

/// Samples, ring and volume tests, the judgement and the trace hash of a level at a dial setting.
public enum HarmonicHelixField {
    /// Phase units in a full turn: 65,536.
    static let phaseUnits: Int = 65_536

    /// The phase a dial adds at `step`: step · 65,536 / steps (exact; steps is a power of two dividing 65,536).
    ///
    /// Range: `step` 0 … steps − 1 gives 0 … 65,535 − 65,536 / steps; other steps give the same formula (callers
    /// reduce modulo 65,536). Cost: O(1); exact integer.
    public static func phase(of dial: HelixDial, step: Int) -> Int {
        step * (phaseUnits / dial.steps)
    }

    /// The samples k = 0 … samples − 1 of `spiral` with dial `steps` (one per dial) at spin tick `spinTick`.
    ///
    /// Range: `spiral` an index of `level.spirals`, `steps.count` == `level.dials.count` (any integers; phases are
    /// taken modulo 65,536), `spinTick` ≥ 0. Exact and identical on every platform (integer CORDIC, half-away-from-zero
    /// rounding). Cost: O(samples · harmonics) CORDIC evaluations and one array.
    public static func samples(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int],
                               spinTick: Int) -> [GridPoint] {
        precondition(spiral >= 0 && spiral < level.spirals.count, "spiral \(spiral) out of range")
        precondition(steps.count == level.dials.count, "one step per dial")
        precondition(spinTick >= 0, "spin tick \(spinTick) is negative")
        let shape: HelixSpiral = level.spirals[spiral]
        let xs: [Harmonic] = adjusted(level, spiral: spiral, axis: .x, steps: steps, spinTick: spinTick)
        let ys: [Harmonic] = adjusted(level, spiral: spiral, axis: .y, steps: steps, spinTick: spinTick)
        var points: [GridPoint] = []
        points.reserveCapacity(shape.samples)
        for k in 0..<shape.samples {
            let x: Int = Int(rounded(kernelSum(xs, tick: k)))
            let y: Int = Int(rounded(kernelSum(ys, tick: k)))
            points.append(GridPoint(x: x, y: y, z: k * shape.rise))
        }
        return points
    }

    /// Judges a dial setting over spin ticks 0 … hold − 1 (see the file header for the rules).
    ///
    /// Range: `steps.count` == `level.dials.count`. Deterministic. Cost: at most hold ticks, each
    /// O(spirals · samples · (harmonics + rings + volumes)); stops at the first unsatisfied tick.
    public static func judge(_ level: HarmonicHelixLevel, steps: [Int]) -> HelixJudgement {
        var held: Int = 0
        var last: TickResult = TickResult(ringPasses: [], inOrder: [], contact: nil)
        for tick in 0..<HarmonicHelixLevel.hold {
            last = judgeTick(level, steps: steps, spinTick: tick)
            if !last.satisfied { break }
            held += 1
        }
        return HelixJudgement(ringPasses: last.ringPasses, inOrder: last.inOrder, volumeContact: last.contact,
                              holdTicks: held)
    }

    /// The lowercase hex SHA-256 of every sample's little-endian Int64 x, y, z: ticks 0 … hold − 1, then spirals in
    /// level order, then samples in index order.
    ///
    /// Range: `steps.count` == `level.dials.count`. Identical on every platform. Cost: hold · O(spirals · samples ·
    /// harmonics) plus 24 bytes hashed per sample.
    public static func traceHash(_ level: HarmonicHelixLevel, steps: [Int]) -> String {
        var bytes: [UInt8] = []
        for tick in 0..<HarmonicHelixLevel.hold {
            for spiral in 0..<level.spirals.count {
                for point in samples(level, spiral: spiral, steps: steps, spinTick: tick) {
                    appendLittleEndian(Int64(point.x), to: &bytes)
                    appendLittleEndian(Int64(point.y), to: &bytes)
                    appendLittleEndian(Int64(point.z), to: &bytes)
                }
            }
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

    /// The axis's harmonics with dial phases and the spin added, each phase reduced to 0 … 65,535.
    static func adjusted(_ level: HarmonicHelixLevel, spiral: Int, axis: HelixAxis, steps: [Int],
                         spinTick: Int) -> [Harmonic] {
        let base: [Harmonic] = axis == .x ? level.spirals[spiral].x : level.spirals[spiral].y
        let spinPhase: Int = (level.spin * (spinTick & (phaseUnits - 1))) & (phaseUnits - 1)
        var result: [Harmonic] = []
        result.reserveCapacity(base.count)
        for index in 0..<base.count {
            var total: Int = Int(base[index].phase) + spinPhase
            for d in 0..<level.dials.count {
                let dial: HelixDial = level.dials[d]
                if dial.spiral == spiral && dial.axis == axis && dial.harmonic == index {
                    total += phase(of: dial, step: steps[d]) & (phaseUnits - 1)
                }
            }
            total &= phaseUnits - 1
            result.append(Harmonic(amplitude: base[index].amplitude, frequency: base[index].frequency,
                                   phase: Int32(total)))
        }
        return result
    }

    /// `HarmonicKernel.sum` of checked harmonics at sample `tick` (0 … 511), which cannot throw.
    private static func kernelSum(_ harmonics: [Harmonic], tick: Int) -> Int64 {
        do {
            return try HarmonicKernel.sum(harmonics, tick: Int64(tick))
        } catch {
            preconditionFailure("checked harmonics never fail: \(error)")
        }
    }

    /// The result of one spin tick.
    private struct TickResult {
        let ringPasses: [[Bool]]
        let inOrder: [Bool]
        let contact: HelixContact?

        var satisfied: Bool {
            guard contact == nil else { return false }
            for ok in inOrder where !ok { return false }
            return true
        }
    }

    /// The ring passes, order and first contact at one spin tick.
    private static func judgeTick(_ level: HarmonicHelixLevel, steps: [Int], spinTick: Int) -> TickResult {
        var passes: [[Bool]] = []
        var ordered: [Bool] = []
        var contact: HelixContact? = nil
        for spiral in 0..<level.spirals.count {
            let part: SpiralTick = spiralTick(level, spiral: spiral, steps: steps, spinTick: spinTick)
            passes.append(part.passes)
            ordered.append(part.inOrder)
            if contact == nil { contact = part.contact }
        }
        return TickResult(ringPasses: passes, inOrder: ordered, contact: contact)
    }

    /// Whether `spiral` passes its rings in order and touches no volume at every spin tick 0 … hold − 1.
    ///
    /// A spiral's samples depend only on the dials aimed at it, and a tick is satisfied exactly when every spiral is
    /// in order and touches nothing, so `judge(level, steps).isSolved` equals the AND of `spiralHolds` over all
    /// spirals (R03-G01-02 clarification 1). Uses the same per-spiral code as `judge`. Range: `spiral` an index of
    /// `level.spirals`, `steps.count` == `level.dials.count`. Cost: at most hold ticks of O(samples · (harmonics +
    /// rings + volumes)); stops at the first unsatisfied tick.
    static func spiralHolds(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int]) -> Bool {
        precondition(spiral >= 0 && spiral < level.spirals.count, "spiral \(spiral) out of range")
        for tick in 0..<HarmonicHelixLevel.hold {
            let part: SpiralTick = spiralTick(level, spiral: spiral, steps: steps, spinTick: tick)
            if !part.inOrder || part.contact != nil { return false }
        }
        return true
    }

    /// One spiral's ring passes, order and first contact at one spin tick.
    private struct SpiralTick {
        let passes: [Bool]
        let inOrder: Bool
        let contact: HelixContact?
    }

    /// The ring passes, order and first contact of one spiral at one spin tick.
    private static func spiralTick(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int],
                                   spinTick: Int) -> SpiralTick {
        let points: [GridPoint] = samples(level, spiral: spiral, steps: steps, spinTick: spinTick)
        var segments: [Segment3] = []
        segments.reserveCapacity(points.count - 1)
        for j in 0..<(points.count - 1) {
            segments.append(segment(vector(points[j]), vector(points[j + 1])))
        }
        var rings: [HelixRing] = []
        for ring in level.rings where ring.spiral == spiral { rings.append(ring) }
        rings.sort { (a: HelixRing, b: HelixRing) -> Bool in a.order < b.order }
        var spiralPasses: [Bool] = []
        var allPassed: Bool = true
        var increasing: Bool = true
        var previousEntry: Int = -1
        for ring in rings {
            let entry: Int? = entrySegment(ring, segments: segments)
            spiralPasses.append(entry != nil)
            if let entry {
                if entry <= previousEntry { increasing = false }
                previousEntry = entry
            } else {
                allPassed = false
            }
        }
        return SpiralTick(passes: spiralPasses, inOrder: allPassed && increasing,
                          contact: firstContact(level, spiral: spiral, segments: segments))
    }

    /// The first segment whose distance to the ring centre is certainly below the radius, or nil.
    private static func entrySegment(_ ring: HelixRing, segments: [Segment3]) -> Int? {
        let centre: Vec3 = vector(ring.centre)
        let centrePoint: Segment3 = segment(centre, centre)
        for j in 0..<segments.count {
            let d2: Double = SegmentDistance.squared(point: centre, segment: segments[j])
            let b: Double = SegmentDistance.bound(segments[j], centrePoint)
            if verdict(d2, radius: ring.radius, bound: b) == .inside { return j }
        }
        return nil
    }

    /// The first segment, then volume, of a spiral within a capsule's radius or too close to call, or nil.
    private static func firstContact(_ level: HarmonicHelixLevel, spiral: Int,
                                     segments: [Segment3]) -> HelixContact? {
        if level.volumes.isEmpty { return nil }
        var axes: [Segment3] = []
        for volume in level.volumes { axes.append(segment(vector(volume.a), vector(volume.b))) }
        for j in 0..<segments.count {
            for v in 0..<level.volumes.count {
                let volume: HelixVolume = level.volumes[v]
                let d2: Double
                if volume.a == volume.b {
                    d2 = SegmentDistance.squared(point: axes[v].a, segment: segments[j])
                } else {
                    d2 = SegmentDistance.squared(segments[j], axes[v])
                }
                let b: Double = SegmentDistance.bound(segments[j], axes[v])
                if verdict(d2, radius: volume.radius, bound: b) != .outside {
                    return HelixContact(spiral: spiral, segment: j, volume: v)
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

    /// A segment of checked level coordinates (within 1,000,000), which cannot throw.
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
