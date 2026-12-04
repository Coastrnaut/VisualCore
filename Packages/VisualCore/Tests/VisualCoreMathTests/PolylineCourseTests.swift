// PolylineCourseTests — feature R03-G04-01 T-R03G0401-003 (FR-R03G0401-005; research D2, D4).
// Sphere entries (first inside segment, never uncertain; order false for a shared entry segment or a decrease), capsule
// contacts (segment order, then capsule order; inside and uncertain both touch; a sphere capsule a == b; a thin capsule
// between two far samples, i.e. tunnelling), and `firstClose` (pair order i outer, j inner; nil at clearance 0; exempt
// start and end segments; an uncertain pair reported).
//
// Every case is also decided by a brute force: each segment is cut into 64 equal steps and the least squared distance
// over the 65 × 65 subdivision points is computed exactly in Int, in units of 1/64 grid unit (so no rounding at all).
// That sampled distance S is an upper bound of the true one and at most (h₁ + h₂)/2 above it (hᵢ the step lengths), so
// the brute force says inside when S < r², outside when √S − (h₁ + h₂)/2 > r and "boundary" when S == r² exactly; any
// other value is "ambiguous" and fails the test (a badly built fixture). Every fixture puts its closest points on
// subdivision points, so S is the exact distance. The cases named "band" are built on purpose with the distance equal
// to the radius, inside `SegmentDistance`'s uncertainty band: there the brute force says boundary and the API's policy
// applies (a sphere is not entered, a capsule is touched, a pair is too close). Coordinates stay below 3,000, where the
// error bound is about 10⁻⁷, far below the distance from r² of every non-band case. Explicit types, plain loops.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct PolylineCourseTests {
    /// The brute-force classification of a distance against a radius.
    private enum Truth: Equatable {
        case inside, boundary, outside, ambiguous
    }

    /// The least squared distance between the 65 subdivision points of a–b and of c–d, in (1/64 grid unit)².
    private static func sampled64(_ a: GridPoint, _ b: GridPoint, _ c: GridPoint, _ d: GridPoint) -> Int {
        var best: Int = Int.max
        for i in 0...64 {
            let px: Int = 64 * a.x + (b.x - a.x) * i
            let py: Int = 64 * a.y + (b.y - a.y) * i
            let pz: Int = 64 * a.z + (b.z - a.z) * i
            for j in 0...64 {
                let dx: Int = px - (64 * c.x + (d.x - c.x) * j)
                let dy: Int = py - (64 * c.y + (d.y - c.y) * j)
                let dz: Int = pz - (64 * c.z + (d.z - c.z) * j)
                best = min(best, dx * dx + dy * dy + dz * dz)
            }
        }
        return best
    }

    /// The Euclidean length of a–b in grid units.
    private static func length(_ a: GridPoint, _ b: GridPoint) -> Double {
        let dx: Double = Double(b.x - a.x), dy: Double = Double(b.y - a.y), dz: Double = Double(b.z - a.z)
        return (dx * dx + dy * dy + dz * dz).squareRoot()
    }

    /// The brute-force truth for segments a–b and c–d (c == d for a point) against `radius`.
    private static func truth(_ a: GridPoint, _ b: GridPoint, _ c: GridPoint, _ d: GridPoint, radius: Int) -> Truth {
        let s64: Int = sampled64(a, b, c, d)
        let r64: Int = 4_096 * radius * radius
        if s64 < r64 { return .inside }
        if s64 == r64 { return .boundary }
        // In 1/64 units the step of a segment of length L is L / 64 · 64 = L, so the slack is (L₁ + L₂) / 2.
        let slack: Double = (length(a, b) + length(c, d)) / 2
        if Double(s64).squareRoot() - slack > Double(64 * radius) { return .outside }
        return .ambiguous
    }

    /// The brute-force entry of a sphere: the first segment that is inside (boundary does not enter).
    private static func bruteEntry(_ points: [GridPoint], _ sphere: CourseSphere) -> Int? {
        for j in 0..<(points.count - 1) {
            let t: Truth = truth(points[j], points[j + 1], sphere.centre, sphere.centre, radius: sphere.radius)
            #expect(t != .ambiguous, "fixture: segment \(j) against sphere \(sphere)")
            if t == .inside { return j }
        }
        return nil
    }

    /// The brute-force first contact: segment order, then capsule order; inside or boundary touches.
    private static func bruteContact(_ points: [GridPoint], _ capsules: [CourseCapsule]) -> CourseContact? {
        for j in 0..<(points.count - 1) {
            for v in 0..<capsules.count {
                let c: CourseCapsule = capsules[v]
                let t: Truth = truth(points[j], points[j + 1], c.a, c.b, radius: c.radius)
                #expect(t != .ambiguous, "fixture: segment \(j) against capsule \(v)")
                if t != .outside { return CourseContact(segment: j, capsule: v) }
            }
        }
        return nil
    }

    /// The brute-force first close pair with the exempt rule of `firstClose`.
    private static func bruteClose(_ a: [GridPoint], _ b: [GridPoint], clearance: Int, exemptA: (Int, Int),
                                   exemptB: (Int, Int)) -> CourseClosePair? {
        if clearance == 0 { return nil }
        let countA: Int = a.count - 1, countB: Int = b.count - 1
        for i in 0..<countA where i >= exemptA.0 && i < countA - exemptA.1 {
            for j in 0..<countB where j >= exemptB.0 && j < countB - exemptB.1 {
                let t: Truth = truth(a[i], a[i + 1], b[j], b[j + 1], radius: clearance)
                #expect(t != .ambiguous, "fixture: pair \(i), \(j) at clearance \(clearance)")
                if t != .outside { return CourseClosePair(first: i, second: j) }
            }
        }
        return nil
    }

    /// Five points along the x axis, 640 apart: segments 0 … 3 cover x in [640 j, 640 (j + 1)].
    private static let line: [GridPoint] = [GridPoint(x: 0, y: 0, z: 0), GridPoint(x: 640, y: 0, z: 0),
                                            GridPoint(x: 1_280, y: 0, z: 0), GridPoint(x: 1_920, y: 0, z: 0),
                                            GridPoint(x: 2_560, y: 0, z: 0)]

    @Test func segmentsJoinConsecutivePoints() throws {
        let segments: [Segment3] = PolylineCourse.segments(Self.line)
        #expect(segments.count == 4)
        for j in 0..<segments.count {
            let expected: Segment3 = try Segment3(Self.line[j].vector, Self.line[j + 1].vector)
            #expect(segments[j] == expected)
        }
        #expect(PolylineCourse.segments([GridPoint(x: 1, y: 2, z: 3)]).isEmpty)
        #expect(PolylineCourse.segments([]).isEmpty)
    }

    @Test func sphereEntriesAreFirstInsideSegments() {
        let segments: [Segment3] = PolylineCourse.segments(Self.line)
        let s0: CourseSphere = CourseSphere(centre: GridPoint(x: 320, y: 100, z: 0), radius: 150)      // seg 0, 100
        let s1: CourseSphere = CourseSphere(centre: GridPoint(x: 1_600, y: 0, z: 50), radius: 60)      // seg 2, 50
        let s2: CourseSphere = CourseSphere(centre: GridPoint(x: 2_240, y: 30, z: 40), radius: 51)     // seg 3, 50
        let shared: CourseSphere = CourseSphere(centre: GridPoint(x: 400, y: 0, z: 100), radius: 101)  // seg 0, 100
        let missed: CourseSphere = CourseSphere(centre: GridPoint(x: 320, y: 500, z: 0), radius: 100)
        let band: CourseSphere = CourseSphere(centre: GridPoint(x: 320, y: 100, z: 0), radius: 100)    // d == r
        let all: [CourseSphere] = [s0, s1, s2, shared, missed, band]
        let expected: [Int?] = [0, 2, 3, 0, nil, nil]
        for index in 0..<all.count {
            let got: Int? = PolylineCourse.entry(all[index], segments: segments)
            #expect(got == expected[index], "sphere \(index)")
            #expect(got == Self.bruteEntry(Self.line, all[index]), "sphere \(index) brute force")
        }
        let lists: [[CourseSphere]] = [[s0, s1, s2], [s1, s0], [s0, shared], [s0, missed, s1], [s0, band], []]
        let entries: [[Int?]] = [[0, 2, 3], [2, 0], [0, 0], [0, nil, 2], [0, nil], []]
        let orders: [Bool] = [true, false, false, false, false, true]
        for index in 0..<lists.count {
            let got: (entries: [Int?], inOrder: Bool) = PolylineCourse.entries(lists[index], segments: segments)
            #expect(got.entries == entries[index], "list \(index)")
            #expect(got.inOrder == orders[index], "list \(index) order")
        }
    }

    @Test func uncertainSegmentNeverEntersButALaterInsideOneDoes() {
        // Band: segment 0 is exactly 50 from the centre (uncertain), segment 1 is 40 from it (inside).
        let corner: [GridPoint] = [GridPoint(x: 0, y: 0, z: 0), GridPoint(x: 640, y: 0, z: 0),
                                   GridPoint(x: 640, y: 640, z: 0)]
        let sphere: CourseSphere = CourseSphere(centre: GridPoint(x: 600, y: 50, z: 0), radius: 50)
        let segments: [Segment3] = PolylineCourse.segments(corner)
        #expect(PolylineCourse.entry(sphere, segments: segments) == 1)
        #expect(Self.bruteEntry(corner, sphere) == 1)
        #expect(Self.truth(corner[0], corner[1], sphere.centre, sphere.centre, radius: 50) == .boundary)
    }

    @Test func capsuleContactsInSegmentThenCapsuleOrder() {
        let segments: [Segment3] = PolylineCourse.segments(Self.line)
        let post: CourseCapsule = CourseCapsule(a: GridPoint(x: 960, y: 200, z: 0),
                                                b: GridPoint(x: 960, y: 200, z: 640), radius: 250)   // seg 1, 200
        let ball: CourseCapsule = CourseCapsule(a: GridPoint(x: 1_600, y: 0, z: 30),
                                                b: GridPoint(x: 1_600, y: 0, z: 30), radius: 40)  // sphere, seg 2, 30
        let pebble: CourseCapsule = CourseCapsule(a: GridPoint(x: 1_000, y: 0, z: 20),
                                                  b: GridPoint(x: 1_000, y: 0, z: 20), radius: 30)   // seg 1, 20
        let far: CourseCapsule = CourseCapsule(a: GridPoint(x: 960, y: 500, z: 0), b: GridPoint(x: 960, y: 500, z: 640),
                                               radius: 100)
        let band: CourseCapsule = CourseCapsule(a: post.a, b: post.b, radius: 200)            // d == r, uncertain
        let lists: [[CourseCapsule]] = [[ball, post], [post, ball], [far, post, pebble], [ball], [band], [far], []]
        let expected: [CourseContact?] = [CourseContact(segment: 1, capsule: 1), CourseContact(segment: 1, capsule: 0),
                                          CourseContact(segment: 1, capsule: 1), CourseContact(segment: 2, capsule: 0),
                                          CourseContact(segment: 1, capsule: 0), nil, nil]
        for index in 0..<lists.count {
            let got: CourseContact? = PolylineCourse.firstContact(lists[index], segments: segments)
            #expect(got == expected[index], "list \(index)")
            #expect(got == Self.bruteContact(Self.line, lists[index]), "list \(index) brute force")
        }
        #expect(Self.truth(Self.line[1], Self.line[2], band.a, band.b, radius: 200) == .boundary)
    }

    @Test func thinCapsuleBetweenFarSamplesIsCaught() {
        // One segment 2,560 long: both samples are 1,280 from the obstacles, which only the segment test sees.
        let long: [GridPoint] = [GridPoint(x: 0, y: 0, z: 0), GridPoint(x: 2_560, y: 0, z: 0)]
        let segments: [Segment3] = PolylineCourse.segments(long)
        let bead: CourseCapsule = CourseCapsule(a: GridPoint(x: 1_280, y: 5, z: 0), b: GridPoint(x: 1_280, y: 5, z: 0),
                                                radius: 10)
        let wall: CourseCapsule = CourseCapsule(a: GridPoint(x: 1_280, y: -640, z: 0),
                                                b: GridPoint(x: 1_280, y: 640, z: 0), radius: 1)
        let lists: [[CourseCapsule]] = [[bead], [wall]]
        for index in 0..<lists.count {
            let got: CourseContact? = PolylineCourse.firstContact(lists[index], segments: segments)
            #expect(got == CourseContact(segment: 0, capsule: 0), "obstacle \(index)")
            #expect(got == Self.bruteContact(long, lists[index]), "obstacle \(index) brute force")
        }
    }

    /// One `firstClose` case: polylines, clearance, exempt counts and the expected pair.
    private struct CloseCase {
        let name: String
        let a: [GridPoint]
        let b: [GridPoint]
        let clearance: Int
        let exemptA: (start: Int, end: Int)
        let exemptB: (start: Int, end: Int)
        let expected: CourseClosePair?
    }

    @Test func firstCloseFollowsPairOrderAndExemptions() {
        // Two parallel polylines 100 apart, three segments each; pairs with |i − j| ≤ 1 are 100 apart, others ≈ 648.
        let lower: [GridPoint] = [GridPoint(x: 0, y: 0, z: 0), GridPoint(x: 640, y: 0, z: 0),
                                  GridPoint(x: 1_280, y: 0, z: 0), GridPoint(x: 1_920, y: 0, z: 0)]
        let upper: [GridPoint] = [GridPoint(x: 0, y: 100, z: 0), GridPoint(x: 640, y: 100, z: 0),
                                  GridPoint(x: 1_280, y: 100, z: 0), GridPoint(x: 1_920, y: 100, z: 0)]
        // Reversed and shorter: its segment 0 covers x 1,280 … 1,920 and segment 1 covers 640 … 1,280, so (0, 1) and
        // (1, 0) are both close and i outer picks (0, 1).
        let reversed: [GridPoint] = [GridPoint(x: 1_920, y: 100, z: 0), GridPoint(x: 1_280, y: 100, z: 0),
                                     GridPoint(x: 640, y: 100, z: 0)]
        let none: (start: Int, end: Int) = (start: 0, end: 0)
        var cases: [CloseCase] = []
        cases.append(CloseCase(name: "first pair", a: lower, b: upper, clearance: 150, exemptA: none, exemptB: none,
                               expected: CourseClosePair(first: 0, second: 0)))
        cases.append(CloseCase(name: "clearance 0", a: lower, b: upper, clearance: 0, exemptA: none, exemptB: none,
                               expected: nil))
        cases.append(CloseCase(name: "band: distance equals clearance", a: lower, b: upper, clearance: 100,
                               exemptA: none, exemptB: none, expected: CourseClosePair(first: 0, second: 0)))
        cases.append(CloseCase(name: "clear", a: lower, b: upper, clearance: 80, exemptA: none, exemptB: none,
                               expected: nil))
        cases.append(CloseCase(name: "pair order", a: lower, b: reversed, clearance: 150, exemptA: none,
                               exemptB: none, expected: CourseClosePair(first: 0, second: 1)))
        cases.append(CloseCase(name: "a start exempt", a: lower, b: upper, clearance: 150,
                               exemptA: (start: 1, end: 0), exemptB: none,
                               expected: CourseClosePair(first: 1, second: 0)))
        cases.append(CloseCase(name: "both starts exempt", a: lower, b: upper, clearance: 150,
                               exemptA: (start: 1, end: 0), exemptB: (start: 1, end: 0),
                               expected: CourseClosePair(first: 1, second: 1)))
        cases.append(CloseCase(name: "a all exempt", a: lower, b: upper, clearance: 150,
                               exemptA: (start: 0, end: 3), exemptB: none, expected: nil))
        cases.append(CloseCase(name: "exempt counts beyond the polyline", a: lower, b: upper, clearance: 150,
                               exemptA: (start: 2, end: 2), exemptB: none, expected: nil))
        cases.append(CloseCase(name: "only far pairs left", a: lower, b: upper, clearance: 150,
                               exemptA: (start: 2, end: 0), exemptB: (start: 0, end: 2), expected: nil))
        cases.append(CloseCase(name: "end exempt", a: lower, b: upper, clearance: 150,
                               exemptA: (start: 0, end: 2), exemptB: (start: 1, end: 0),
                               expected: CourseClosePair(first: 0, second: 1)))
        for item in cases {
            let got: CourseClosePair? = PolylineCourse.firstClose(
                PolylineCourse.segments(item.a), PolylineCourse.segments(item.b), clearance: item.clearance,
                exemptA: item.exemptA, exemptB: item.exemptB)
            #expect(got == item.expected, "\(item.name)")
            let brute: CourseClosePair? = Self.bruteClose(item.a, item.b, clearance: item.clearance,
                                                          exemptA: (item.exemptA.start, item.exemptA.end),
                                                          exemptB: (item.exemptB.start, item.exemptB.end))
            #expect(got == brute, "\(item.name) brute force")
        }
        #expect(Self.truth(lower[0], lower[1], upper[0], upper[1], radius: 100) == .boundary)
        #expect(PolylineCourse.firstClose([], PolylineCourse.segments(upper), clearance: 150, exemptA: none,
                                          exemptB: none) == nil)
    }
}
