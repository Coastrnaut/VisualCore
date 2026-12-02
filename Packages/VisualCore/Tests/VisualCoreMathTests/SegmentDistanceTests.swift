// SegmentDistanceTests — feature R03-F03 T-R03F03-004 (FR-R03F03-005, FR-R03F03-006; SC-R03F03-003; clarification Q3).
// Eight closed-form cases (point on the segment, beyond each end, crossing, skew, parallel overlapping, parallel
// disjoint, both zero-length) each within the stated bound, plus a nearly parallel pair (counterexample 2); two cases
// built inside the rounding band give `uncertain`; clear inside and outside; refusals for a non-finite coordinate, a
// coordinate beyond 10⁶ and a negative radius. Plain loops and explicit types (CI rule).
import Testing
@testable import VisualCoreMath

@Suite struct SegmentDistanceTests {
    private func segment(_ a: Vec3, _ b: Vec3) throws -> Segment3 { try Segment3(a, b) }

    /// One closed-form segment–segment case: two segments and the exact squared distance.
    private struct PairCase {
        let name: String
        let s: Segment3
        let t: Segment3
        let expected: Double
    }

    @Test func pointCasesMatchClosedFormWithinBound() throws {
        let diagonal: Segment3 = try segment(Vec3(1, 2, 3), Vec3(5, 6, 7))
        let onSegment: Vec3 = Vec3(3, 4, 5)
        let onBound: Double = SegmentDistance.bound(diagonal, try segment(onSegment, onSegment))
        #expect(abs(SegmentDistance.squared(point: onSegment, segment: diagonal) - 0) <= onBound)

        let axis: Segment3 = try segment(Vec3(0, 0, 0), Vec3(2, 0, 0))
        let points: [Vec3] = [Vec3(-3, 4, 0), Vec3(5, 0, 12)]
        let expected: [Double] = [25, 153]
        for index in 0..<points.count {
            let p: Vec3 = points[index]
            let bound: Double = SegmentDistance.bound(axis, try segment(p, p))
            let d2: Double = SegmentDistance.squared(point: p, segment: axis)
            #expect(abs(d2 - expected[index]) <= bound, "point \(index): \(d2)")
        }
    }

    @Test func segmentCasesMatchClosedFormWithinBound() throws {
        let cases: [PairCase] = [
            PairCase(name: "crossing", s: try segment(Vec3(-1, 0, 0), Vec3(1, 0, 0)),
                     t: try segment(Vec3(0, -1, 0), Vec3(0, 1, 0)), expected: 0),
            PairCase(name: "skew", s: try segment(Vec3(-1, 0, 0), Vec3(1, 0, 0)),
                     t: try segment(Vec3(0, -1, 2), Vec3(0, 1, 2)), expected: 4),
            PairCase(name: "parallel overlapping", s: try segment(Vec3(0, 0, 0), Vec3(4, 0, 0)),
                     t: try segment(Vec3(2, 3, 0), Vec3(6, 3, 0)), expected: 9),
            PairCase(name: "parallel disjoint", s: try segment(Vec3(0, 0, 0), Vec3(1, 0, 0)),
                     t: try segment(Vec3(3, 2, 0), Vec3(5, 2, 0)), expected: 8),
            PairCase(name: "both zero-length", s: try segment(Vec3(1, 1, 1), Vec3(1, 1, 1)),
                     t: try segment(Vec3(4, 5, 1), Vec3(4, 5, 1)), expected: 25),
        ]
        for item in cases {
            let bound: Double = SegmentDistance.bound(item.s, item.t)
            let forward: Double = SegmentDistance.squared(item.s, item.t)
            let backward: Double = SegmentDistance.squared(item.t, item.s)
            #expect(abs(forward - item.expected) <= bound, "\(item.name): \(forward)")
            #expect(abs(backward - item.expected) <= bound, "\(item.name) reversed: \(backward)")
        }
    }

    @Test func nearlyParallelSegmentsStayWithinBound() throws {
        let s: Segment3 = try segment(Vec3(0, 0, 0), Vec3(1, 0, 0))
        let t: Segment3 = try segment(Vec3(0, 1, 0), Vec3(1, 1 + 1e-12, 0))
        let bound: Double = SegmentDistance.bound(s, t)
        let d2: Double = SegmentDistance.squared(s, t)
        #expect(abs(d2 - 1) <= bound, "nearly parallel: \(d2)")
    }

    @Test func casesInsideTheBandAreUncertain() throws {
        let axis: Segment3 = try segment(Vec3(-1, 0, 0), Vec3(1, 0, 0))
        let p: Vec3 = Vec3(0, 3, 0)
        let bound: Double = SegmentDistance.bound(axis, try segment(p, p))
        let d2: Double = SegmentDistance.squared(point: p, segment: axis)
        #expect(d2 == 9)
        let equal: ContactVerdict = try SegmentDistance.verdict(distanceSquared: d2, radius: 3, bound: bound)
        #expect(equal == .uncertain)
        let radius: Double = (d2 - bound / 2).squareRoot()
        let half: ContactVerdict = try SegmentDistance.verdict(distanceSquared: d2, radius: radius, bound: bound)
        #expect(half == .uncertain)
    }

    @Test func clearCasesAreInsideOrOutside() throws {
        let axis: Segment3 = try segment(Vec3(-1, 0, 0), Vec3(1, 0, 0))
        let p: Vec3 = Vec3(0, 3, 0)
        let bound: Double = SegmentDistance.bound(axis, try segment(p, p))
        let d2: Double = SegmentDistance.squared(point: p, segment: axis)
        #expect(try SegmentDistance.verdict(distanceSquared: d2, radius: 4, bound: bound) == .inside)
        #expect(try SegmentDistance.verdict(distanceSquared: d2, radius: 2, bound: bound) == .outside)
        #expect(try SegmentDistance.verdict(distanceSquared: 0, radius: 0, bound: 0) == .uncertain)
    }

    @Test func refusals() throws {
        #expect(throws: SegmentError.nonFinite) { try Segment3(Vec3(Double.nan, 0, 0), Vec3(1, 0, 0)) }
        #expect(throws: SegmentError.nonFinite) { try Segment3(Vec3(0, 0, 0), Vec3(0, Double.infinity, 0)) }
        #expect(throws: SegmentError.outOfRange) { try Segment3(Vec3(0, 0, 0), Vec3(0, 0, 1_000_001)) }
        #expect(throws: SegmentError.outOfRange) { try Segment3(Vec3(-1_000_001, 0, 0), Vec3(0, 0, 0)) }
        let edge: Segment3 = try segment(Vec3(-1_000_000, 0, 0), Vec3(0, 0, 1_000_000))
        #expect(edge.a.x == -1_000_000)
        #expect(throws: SegmentError.negativeRadius) {
            try SegmentDistance.verdict(distanceSquared: 1, radius: -1, bound: 0)
        }
        #expect(throws: SegmentError.negativeRadius) {
            try SegmentDistance.verdict(distanceSquared: 1, radius: Double.nan, bound: 0)
        }
    }
}
