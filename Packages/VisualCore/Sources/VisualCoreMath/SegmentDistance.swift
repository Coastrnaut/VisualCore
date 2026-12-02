// SegmentDistance — feature R03-F03 T-R03F03-005 (FR-R03F03-005, FR-R03F03-006; SC-R03F03-003; clarification Q3;
// research D3; contract specs/r03-f03-mathematical-kernels-and-bounded-nu/contracts/math-api.md). Squared closest
// distances in Double between a 3D segment and a point and between two 3D segments, with a stated error bound
//   ε = 64 × 2⁻⁵³ × (S + L)²,
// S the largest coordinate magnitude and L the longest segment length, and a three-valued verdict against a radius:
// inside when d² < r² − ε, outside when d² > r² + ε, uncertain otherwise. Coordinates are finite with magnitude ≤ 10⁶
// (refused before any arithmetic). A segment with length² ≤ ε is a point; two segments with |d₁ × d₂|² ≤ ε·max(|d₁|²,
// |d₂|²)/4 take the parallel branch (the minimum of the four endpoint-to-segment distances), so no tiny determinant is
// ever divided by (counterexample 2). Pure, deterministic, constant cost; no allocation.

/// A refusal of a segment or verdict request.
public enum SegmentError: Error, Sendable, Equatable {
    /// A coordinate, a squared distance or a bound is NaN or infinite.
    case nonFinite
    /// A coordinate has magnitude above ``Segment3/maxCoordinate``, or a squared distance or a bound is negative.
    case outOfRange
    /// A radius is negative or not finite.
    case negativeRadius
}

/// The three-valued answer to "is the distance below the radius?", decided outside the rounding band only.
public enum ContactVerdict: Sendable, Equatable {
    /// d² < r² − bound: the distance is certainly below the radius.
    case inside
    /// d² > r² + bound: the distance is certainly above the radius.
    case outside
    /// |d² − r²| ≤ bound: rounding could decide either way; the caller's tolerance policy decides.
    case uncertain
}

/// A closed 3D segment from `a` to `b` with finite coordinates of magnitude ≤ ``maxCoordinate``; `a == b` is allowed
/// and behaves as a point.
public struct Segment3: Sendable, Equatable {
    /// The largest accepted coordinate magnitude, 10⁶.
    public static let maxCoordinate: Double = 1_000_000
    /// The first endpoint (parameter 0).
    public let a: Vec3
    /// The second endpoint (parameter 1).
    public let b: Vec3

    /// Creates a segment from `a` to `b` after checking every coordinate. Cost: six comparisons.
    ///
    /// - Throws: ``SegmentError/nonFinite`` when a coordinate is NaN or infinite; ``SegmentError/outOfRange`` when a
    ///   coordinate's magnitude exceeds ``maxCoordinate``.
    public init(_ a: Vec3, _ b: Vec3) throws(SegmentError) {
        guard a.isFinite, b.isFinite else { throw .nonFinite }
        let largest: Double = max(max(abs(a.x), abs(a.y)), max(abs(a.z), max(max(abs(b.x), abs(b.y)), abs(b.z))))
        guard largest <= Segment3.maxCoordinate else { throw .outOfRange }
        self.a = a
        self.b = b
    }

    /// The largest coordinate magnitude of the two endpoints (S in the bound), in [0, 10⁶].
    var largestCoordinate: Double {
        max(max(abs(a.x), abs(a.y)), max(abs(a.z), max(max(abs(b.x), abs(b.y)), abs(b.z))))
    }

    /// The Euclidean length |b − a| (L in the bound), in [0, 2√3 × 10⁶].
    var length: Double { (b - a).length }
}

/// Squared closest distances between 3D segments and points, their error bound and a contact verdict.
public enum SegmentDistance {
    /// 64 × 2⁻⁵³ = 2⁻⁴⁷, the relative factor of the bound.
    private static let factor: Double = 0x1p-47

    /// The squared distance from `point` to the closest point of `segment`, the projection parameter clamped to
    /// [0, 1]; a segment with length² ≤ ``bound(_:)`` of itself is treated as its endpoint `a`.
    ///
    /// Range: [0, (2√3 × 10⁶)²] for a point with coordinates in the segment range. Bound: within
    /// `bound(segment, Segment3(point, point))` of the exact value when the point is in range. Cost: O(1), about 20
    /// floating-point operations.
    public static func squared(point: Vec3, segment: Segment3) -> Double {
        let eps: Double = epsilon(s: segment.largestCoordinate, l: segment.length)
        return pointSegment(point, segment.a, segment.b - segment.a, eps)
    }

    /// The squared distance between the closest points of segments `s` and `t` (Ericson's clamped closest-points
    /// algorithm). A segment with length² ≤ ε is a point; when |d₁ × d₂|² ≤ ε·max(|d₁|², |d₂|²)/4 the parallel branch
    /// takes the least of the four endpoint-to-segment distances, which differs from the true minimum by at most ε/4.
    /// The general branch is also checked against those four candidates, each a real pair of points on the segments.
    ///
    /// Range: [0, (4√3 × 10⁶)²]. Bound: within ``bound(_:)``(s, t) = 64 × 2⁻⁵³ × (S + L)² of the exact value.
    /// Symmetric in its arguments up to rounding. Cost: O(1), at most five point-to-segment evaluations plus one
    /// 2 × 2 solve.
    public static func squared(_ s: Segment3, _ t: Segment3) -> Double {
        let eps: Double = bound(s, t)
        let p1: Vec3 = s.a, p2: Vec3 = t.a
        let d1: Vec3 = s.b - s.a, d2: Vec3 = t.b - t.a
        let a: Double = d1.dot(d1), e: Double = d2.dot(d2)
        let r: Vec3 = p1 - p2
        if a <= eps && e <= eps { return r.dot(r) }
        if a <= eps { return pointSegment(p1, p2, d2, eps) }
        if e <= eps { return pointSegment(p2, p1, d1, eps) }
        let endpoints: Double = min(min(pointSegment(s.a, p2, d2, eps), pointSegment(s.b, p2, d2, eps)),
                                    min(pointSegment(t.a, p1, d1, eps), pointSegment(t.b, p1, d1, eps)))
        let b: Double = d1.dot(d2)
        let denom: Double = a * e - b * b
        if denom <= eps * max(a, e) / 4 { return endpoints }
        let c: Double = d1.dot(r), f: Double = d2.dot(r)
        var sp: Double = clamp01((b * f - c * e) / denom)
        var tp: Double = (b * sp + f) / e
        if tp < 0 {
            tp = 0
            sp = clamp01(-c / a)
        } else if tp > 1 {
            tp = 1
            sp = clamp01((b - c) / a)
        }
        let gap: Vec3 = (p1 + d1 * sp) - (p2 + d2 * tp)
        return min(gap.dot(gap), endpoints)
    }

    /// The error bound 64 × 2⁻⁵³ × (S + L)² on a squared distance computed from `segments`, S the largest coordinate
    /// magnitude of any endpoint and L the longest segment length; 0 for no segments. Pass a point as a zero-length
    /// segment to include it in S.
    ///
    /// Range: [0, 2⁻⁴⁷ × (10⁶ + 2√3 × 10⁶)²] ≈ [0, 1.4 × 10⁻¹]. Cost: O(n) for n segments.
    public static func bound(_ segments: Segment3...) -> Double {
        var largest: Double = 0, longest: Double = 0
        for segment in segments {
            largest = max(largest, segment.largestCoordinate)
            longest = max(longest, segment.length)
        }
        return epsilon(s: largest, l: longest)
    }

    /// Compares a squared distance with a radius outside the rounding band: ``ContactVerdict/inside`` when
    /// d² < r² − bound, ``ContactVerdict/outside`` when d² > r² + bound, ``ContactVerdict/uncertain`` otherwise.
    ///
    /// Range: `radius` finite ≥ 0; `distanceSquared` and `bound` finite ≥ 0. Exact up to the rounding of r² (one
    /// product) and of r² ± bound, both far below any bound for in-range segments. Cost: O(1).
    /// - Throws: ``SegmentError/negativeRadius`` for a negative or non-finite radius; ``SegmentError/nonFinite`` for a
    ///   non-finite squared distance or bound; ``SegmentError/outOfRange`` for a negative squared distance or bound.
    public static func verdict(distanceSquared: Double, radius: Double,
                               bound: Double) throws(SegmentError) -> ContactVerdict {
        guard radius.isFinite, radius >= 0 else { throw .negativeRadius }
        guard distanceSquared.isFinite, bound.isFinite else { throw .nonFinite }
        guard distanceSquared >= 0, bound >= 0 else { throw .outOfRange }
        let r2: Double = radius * radius
        if distanceSquared < r2 - bound { return .inside }
        if distanceSquared > r2 + bound { return .outside }
        return .uncertain
    }

    /// 2⁻⁴⁷ × (s + l)².
    private static func epsilon(s: Double, l: Double) -> Double {
        let span: Double = s + l
        return factor * span * span
    }

    /// The squared distance from `p` to the segment `origin + u·direction`, u ∈ [0, 1]; a direction with length² ≤ eps
    /// is the point `origin`.
    private static func pointSegment(_ p: Vec3, _ origin: Vec3, _ direction: Vec3, _ eps: Double) -> Double {
        let w: Vec3 = p - origin
        let dd: Double = direction.dot(direction)
        if dd <= eps { return w.dot(w) }
        let u: Double = clamp01(w.dot(direction) / dd)
        let gap: Vec3 = w - direction * u
        return gap.dot(gap)
    }

    /// `x` clamped to [0, 1].
    private static func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
}
