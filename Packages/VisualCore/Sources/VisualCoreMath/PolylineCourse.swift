// PolylineCourse — feature R03-G04-01 T-R03G0401-004 (FR-R03G0401-005; research D2, D4; contract
// specs/r03-g04-01-domain-rules-normalized-action-cont/contracts/harmonic-archipelago-core.md). Harmonic Helix's ring
// and capsule rules, moved here unchanged and generalised from a level's rings and volumes to plain spheres and
// capsules, plus the clearance between two polylines. Every decision uses the existing `SegmentDistance` distances,
// error bound and three-valued verdict; there is no second distance kernel.
//
// Segment j of a polyline joins points j and j + 1. A polyline enters a sphere at the first segment whose verdict
// `verdict(squared(point: centre, segment:), radius, bound(segment, centre as a zero-length segment))` is inside;
// uncertain never enters. Ordered spheres are in order when every sphere is entered and the entry segments strictly
// increase. A polyline touches a capsule when a segment's verdict is inside or uncertain; the distance is
// `squared(point: a, segment:)` for a capsule with a == b (a sphere) and `squared(segment, axis)` otherwise, the bound
// `bound(segment, axis)` in both cases; the first contact in segment order, then capsule order, is reported. Two
// polylines are too close when a pair of their segments gives inside or uncertain for
// `verdict(squared(aᵢ, bⱼ), clearance, bound(aᵢ, bⱼ))`; the first pair with i outer and j inner, both ascending, is
// reported, segments exempt at either end skipped. Coordinates stay within ±1,000,000 (`Segment3`), so no verdict can
// throw. Pure, deterministic (IEEE `Double` with a fixed operation order), no shared state.
import Foundation

/// A sphere of `radius` grid units around `centre` that a polyline must enter.
///
/// Range: centre within ±1,000,000 per coordinate, radius ≥ 0 (callers check; Harmonic Helix uses 1 … 262,144).
/// Cost: O(1); exact.
public struct CourseSphere: Sendable, Hashable {
    /// The centre in grid units.
    public let centre: GridPoint
    /// The radius in grid units, ≥ 0.
    public let radius: Int

    /// The sphere of `centre` and `radius`, unchecked. Cost: O(1).
    public init(centre: GridPoint, radius: Int) {
        self.centre = centre
        self.radius = radius
    }
}

/// A capsule: the points within `radius` grid units of the segment a–b (a sphere when a == b).
///
/// Range: ends within ±1,000,000 per coordinate, radius ≥ 0 (callers check). Cost: O(1); exact.
public struct CourseCapsule: Sendable, Hashable {
    /// The first end of the axis.
    public let a: GridPoint
    /// The second end of the axis.
    public let b: GridPoint
    /// The radius in grid units, ≥ 0.
    public let radius: Int

    /// The capsule of axis a–b and `radius`, unchecked. Cost: O(1).
    public init(a: GridPoint, b: GridPoint, radius: Int) {
        self.a = a
        self.b = b
        self.radius = radius
    }
}

/// The first contact of a polyline with a capsule: 0-based segment and capsule indices.
///
/// Cost: O(1).
public struct CourseContact: Sendable, Hashable {
    /// The segment index (joining points `segment` and `segment + 1`).
    public let segment: Int
    /// The capsule index in the list given to ``PolylineCourse/firstContact(_:segments:)``.
    public let capsule: Int

    /// The contact of `segment` with `capsule`. Cost: O(1).
    public init(segment: Int, capsule: Int) {
        self.segment = segment
        self.capsule = capsule
    }
}

/// The first pair of segments of two polylines that is closer than the clearance (or too close to call).
///
/// Cost: O(1).
public struct CourseClosePair: Sendable, Hashable {
    /// The segment index in the first polyline.
    public let first: Int
    /// The segment index in the second polyline.
    public let second: Int

    /// The pair of `first` (in the first polyline) and `second` (in the second). Cost: O(1).
    public init(first: Int, second: Int) {
        self.first = first
        self.second = second
    }
}

/// Sphere entries, capsule contacts and clearance of integer polylines, decided by `SegmentDistance` verdicts.
public enum PolylineCourse {
    /// The segments of a polyline: segment j joins `points[j]` and `points[j + 1]`.
    ///
    /// Range: every coordinate within ±1,000,000 (a precondition; `Segment3`'s range); fewer than two points give no
    /// segments. Exact (grid coordinates are whole `Double`s). Cost: O(points), one array.
    public static func segments(_ points: [GridPoint]) -> [Segment3] {
        if points.count < 2 { return [] }
        var result: [Segment3] = []
        result.reserveCapacity(points.count - 1)
        for j in 0..<(points.count - 1) {
            result.append(segment(points[j].vector, points[j + 1].vector))
        }
        return result
    }

    /// The first segment whose distance to the sphere's centre is certainly below its radius (verdict inside), or
    /// nil; an uncertain segment never counts.
    ///
    /// Range: the sphere within ±1,000,000, radius ≥ 0 (a precondition). Deterministic. Cost: O(segments), at most
    /// one point-to-segment distance and one bound per segment; stops at the first entry.
    public static func entry(_ sphere: CourseSphere, segments: [Segment3]) -> Int? {
        let centre: Vec3 = sphere.centre.vector
        let centrePoint: Segment3 = segment(centre, centre)
        for j in 0..<segments.count {
            let d2: Double = SegmentDistance.squared(point: centre, segment: segments[j])
            let b: Double = SegmentDistance.bound(segments[j], centrePoint)
            if verdict(d2, radius: sphere.radius, bound: b) == .inside { return j }
        }
        return nil
    }

    /// The entry segment of each sphere (``entry(_:segments:)``, nil when not entered) and whether the spheres are
    /// passed in order: every sphere entered and the entry segments strictly increasing in list order (two spheres
    /// entered on one segment, or a decrease, give false). An empty list is in order.
    ///
    /// Range as ``entry(_:segments:)``. Deterministic. Cost: O(spheres · segments), one array of spheres.count.
    public static func entries(_ spheres: [CourseSphere],
                               segments: [Segment3]) -> (entries: [Int?], inOrder: Bool) {
        var found: [Int?] = []
        found.reserveCapacity(spheres.count)
        var allEntered: Bool = true
        var increasing: Bool = true
        var previous: Int = -1
        for sphere in spheres {
            let j: Int? = entry(sphere, segments: segments)
            found.append(j)
            if let j {
                if j <= previous { increasing = false }
                previous = j
            } else {
                allEntered = false
            }
        }
        return (entries: found, inOrder: allEntered && increasing)
    }

    /// The first segment, then capsule, whose verdict is inside or uncertain (touching), or nil.
    ///
    /// Segments are visited in order and, for each, the capsules in list order. A capsule with a == b is a sphere
    /// (point-to-segment distance from a). Range: capsules within ±1,000,000, radius ≥ 0 (a precondition).
    /// Deterministic. Cost: O(segments · capsules) distances and bounds; stops at the first contact.
    public static func firstContact(_ capsules: [CourseCapsule], segments: [Segment3]) -> CourseContact? {
        if capsules.isEmpty { return nil }
        var axes: [Segment3] = []
        axes.reserveCapacity(capsules.count)
        for capsule in capsules { axes.append(segment(capsule.a.vector, capsule.b.vector)) }
        for j in 0..<segments.count {
            for v in 0..<capsules.count {
                let capsule: CourseCapsule = capsules[v]
                let d2: Double
                if capsule.a == capsule.b {
                    d2 = SegmentDistance.squared(point: axes[v].a, segment: segments[j])
                } else {
                    d2 = SegmentDistance.squared(segments[j], axes[v])
                }
                let b: Double = SegmentDistance.bound(segments[j], axes[v])
                if verdict(d2, radius: capsule.radius, bound: b) != .outside {
                    return CourseContact(segment: j, capsule: v)
                }
            }
        }
        return nil
    }

    /// The first pair (i in `a`, j in `b`) whose segment–segment distance is below `clearance` or too close to call
    /// (verdict inside or uncertain), or nil; nil at once when `clearance` is 0.
    ///
    /// `exemptA` gives the number of segments of `a` exempt at its start and at its end: segment i takes part only
    /// when exemptA.start ≤ i < a.count − exemptA.end (counts larger than the polyline exempt everything); likewise
    /// `exemptB` for `b`. Pairs are visited with i outer and j inner, both ascending. The distance is
    /// `SegmentDistance.squared(aᵢ, bⱼ)` (zero-length segments act as points), the bound `bound(aᵢ, bⱼ)`.
    /// Range: `clearance` ≥ 0 and exempt counts ≥ 0 (preconditions). Deterministic. Cost: O(a.count · b.count)
    /// distances and bounds; stops at the first close pair.
    public static func firstClose(_ a: [Segment3], _ b: [Segment3], clearance: Int,
                                  exemptA: (start: Int, end: Int),
                                  exemptB: (start: Int, end: Int)) -> CourseClosePair? {
        precondition(clearance >= 0, "clearance \(clearance) is negative")
        precondition(exemptA.start >= 0 && exemptA.end >= 0, "negative exempt count for the first polyline")
        precondition(exemptB.start >= 0 && exemptB.end >= 0, "negative exempt count for the second polyline")
        if clearance == 0 { return nil }
        let lowerA: Int = exemptA.start, upperA: Int = a.count - exemptA.end
        let lowerB: Int = exemptB.start, upperB: Int = b.count - exemptB.end
        if lowerA >= upperA || lowerB >= upperB { return nil }
        for i in lowerA..<upperA {
            for j in lowerB..<upperB {
                let d2: Double = SegmentDistance.squared(a[i], b[j])
                let bound: Double = SegmentDistance.bound(a[i], b[j])
                if verdict(d2, radius: clearance, bound: bound) != .outside {
                    return CourseClosePair(first: i, second: j)
                }
            }
        }
        return nil
    }

    // MARK: Internals

    /// The contact verdict for in-range values, which cannot throw (a negative radius is a precondition failure).
    private static func verdict(_ d2: Double, radius: Int, bound: Double) -> ContactVerdict {
        do {
            return try SegmentDistance.verdict(distanceSquared: d2, radius: Double(radius), bound: bound)
        } catch {
            preconditionFailure("in-range distances never fail: \(error)")
        }
    }

    /// A segment of coordinates within ±1,000,000, which cannot throw (out of range is a precondition failure).
    private static func segment(_ a: Vec3, _ b: Vec3) -> Segment3 {
        do {
            return try Segment3(a, b)
        } catch {
            preconditionFailure("coordinates outside ±1,000,000: \(error)")
        }
    }
}
