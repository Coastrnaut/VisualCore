// ExactPolytopeTests — feature R03-F03 T-R03F03-006 (FR-R03F03-007 to FR-R03F03-009; SC-R03F03-004; clarifications Q4
// and Q5). The exact clipping kernel against hand-derived solids, the degenerate cases (a cut through one vertex, a cut
// equal to a face, an all-removing cut, a no-op cut, two cuts meeting at an edge), an independent brute-force oracle
// (every plane triple solved by its own Cramer's rule and kept when it satisfies every plane), a 64-cut golden hash and
// the refusals. Expected counts were computed with exact Python integers and fractions by the same algorithm and
// checked against the brute-force oracle. Plain loops and explicit types (CI rule); no wall-clock asserts.
import Testing
@testable import VisualCoreMath

@Suite struct ExactPolytopeTests {
    /// The SHA-256 of the 64-cut sequence's canonical bytes, recorded from the first host run on 2026-12-01; it equals
    /// the value an independent exact prototype predicted before that run, and it must pass on the host, iOS 27.2 and
    /// iOS 26.5 (SC-R03F03-004).
    static let goldenCutHash: String = "4f221f446940fcfe3bb5e3360116d0e24efbb5dce63c8ccb57b565e4989a29f9"

    // MARK: - Helpers

    private func plane(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) throws -> HalfSpace {
        try HalfSpace(a: a, b: b, c: c, d: d)
    }

    private func unitCube() throws -> ExactPolytope {
        try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
    }

    private func point(_ x: Int128, _ y: Int128, _ z: Int128, _ w: Int128 = 1) -> RationalPoint {
        RationalPoint(reducing: x, y, z, w)
    }

    /// The documented 64-cut sequence on the box [−100, 100]³: for k in 0..<64, a = (7k mod 11) − 5,
    /// b = (5k mod 13) − 6, c = (3k mod 7) − 3, d = 60 + k (no k gives a = b = c = 0; the skip is kept as a guard).
    private func sixtyFourCutPlanes() throws -> [HalfSpace] {
        var planes: [HalfSpace] = []
        for k in 0..<64 {
            let a: Int32 = Int32((k * 7) % 11 - 5)
            let b: Int32 = Int32((k * 5) % 13 - 6)
            let c: Int32 = Int32((k * 3) % 7 - 3)
            if a == 0 && b == 0 && c == 0 { continue }
            planes.append(try plane(a, b, c, Int64(60 + k)))
        }
        return planes
    }

    /// Every face: at least 3 distinct vertices, all exactly on the face plane, and consecutive turns counter-clockwise
    /// around the outward normal (checked in `Double`, adequate for the small coordinates of these solids).
    private func checkFaces(_ polytope: ExactPolytope) {
        for face in polytope.faces {
            #expect(face.vertices.count >= 3)
            #expect(Set(face.vertices).count == face.vertices.count)
            let count: Int = face.vertices.count
            for i in 0..<count {
                let p: RationalPoint = polytope.vertices[face.vertices[i]]
                #expect(ExactPolytope.side(face.plane, p) == 0)
                let q: RationalPoint = polytope.vertices[face.vertices[(i + 1) % count]]
                let r: RationalPoint = polytope.vertices[face.vertices[(i + 2) % count]]
                let u: [Double] = difference(q, p)
                let v: [Double] = difference(r, q)
                let turn: [Double] = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
                let along: Double = turn[0] * Double(face.plane.a) + turn[1] * Double(face.plane.b)
                    + turn[2] * Double(face.plane.c)
                #expect(along > 0, "face \(face.plane) turns clockwise at position \(i)")
            }
        }
    }

    private func difference(_ q: RationalPoint, _ p: RationalPoint) -> [Double] {
        let qw: Double = Double(q.w), pw: Double = Double(p.w)
        return [Double(q.x) / qw - Double(p.x) / pw, Double(q.y) / qw - Double(p.y) / pw,
                Double(q.z) / qw - Double(p.z) / pw]
    }

    /// The independent oracle: the reduced (x, y, z, w) of every point where three of `planes` meet and that
    /// satisfies all of them. Own determinant, own gcd; O(P³·P).
    private func oracleVertices(_ planes: [HalfSpace]) -> Set<[Int128]> {
        var result: Set<[Int128]> = []
        let n: Int = planes.count
        for i in 0..<n {
            for j in (i + 1)..<n {
                for k in (j + 1)..<n {
                    let rows: [[Int128]] = [planes[i], planes[j], planes[k]].map { h in
                        [Int128(h.a), Int128(h.b), Int128(h.c), Int128(h.d)]
                    }
                    let det: Int128 = oracleDet(rows, column: -1)
                    if det == 0 { continue }
                    var coords: [Int128] = [oracleDet(rows, column: 0), oracleDet(rows, column: 1),
                                            oracleDet(rows, column: 2), det]
                    if det < 0 { for m in 0..<4 { coords[m] = -coords[m] } }
                    var inside: Bool = true
                    for h in planes {
                        let value: Int128 = Int128(h.a) * coords[0] + Int128(h.b) * coords[1]
                            + Int128(h.c) * coords[2] - Int128(h.d) * coords[3]
                        if value > 0 { inside = false; break }
                    }
                    if !inside { continue }
                    var g: Int128 = 0
                    for m in 0..<4 { g = oracleGcd(g, coords[m] < 0 ? -coords[m] : coords[m]) }
                    var reduced: [Int128] = []
                    for m in 0..<4 { reduced.append(coords[m] / g) }
                    result.insert(reduced)
                }
            }
        }
        return result
    }

    /// The 3 × 3 determinant of the normals, with column `column` (0…2) replaced by the offsets; −1 keeps the normals.
    private func oracleDet(_ rows: [[Int128]], column: Int) -> Int128 {
        var m: [[Int128]] = []
        for row in rows {
            var entries: [Int128] = [row[0], row[1], row[2]]
            if column >= 0 { entries[column] = row[3] }
            m.append(entries)
        }
        let t0: Int128 = m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1])
        let t1: Int128 = m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0])
        let t2: Int128 = m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0])
        return t0 - t1 + t2
    }

    private func oracleGcd(_ a: Int128, _ b: Int128) -> Int128 {
        var m: Int128 = a, n: Int128 = b
        while n != 0 { (m, n) = (n, m % n) }
        return m
    }

    private func tuples(_ polytope: ExactPolytope) -> Set<[Int128]> {
        var result: Set<[Int128]> = []
        for p in polytope.vertices { result.insert([p.x, p.y, p.z, p.w]) }
        return result
    }

    private func boxPlanes(_ low: Int64, _ high: Int64) throws -> [HalfSpace] {
        try [plane(1, 0, 0, high), plane(-1, 0, 0, -low), plane(0, 1, 0, high),
             plane(0, -1, 0, -low), plane(0, 0, 1, high), plane(0, 0, -1, -low)]
    }

    // MARK: - Exact results

    @Test func boxHasEightVerticesAndSixFaces() throws {
        let cube: ExactPolytope = try unitCube()
        #expect(cube.vertices.count == 8)
        #expect(cube.faces.count == 6)
        #expect(!cube.isEmpty)
        #expect(cube.vertices.first == point(0, 0, 0))
        #expect(cube.vertices.last == point(1, 1, 1))
        for face in cube.faces { #expect(face.vertices.count == 4) }
        checkFaces(cube)
    }

    @Test func cornerCutLeavesTetrahedron() throws {
        let cut: ExactPolytope = try unitCube().clipped(by: plane(1, 1, 1, 1))
        #expect(cut.vertices == [point(0, 0, 0), point(0, 0, 1), point(0, 1, 0), point(1, 0, 0)])
        #expect(cut.faces.count == 4)
        let planes: [HalfSpace] = cut.faces.map { $0.plane }
        let diagonal: HalfSpace = try plane(1, 1, 1, 1)
        #expect(planes.contains(diagonal))
        for face in cut.faces { #expect(face.vertices.count == 3) }
        checkFaces(cut)
    }

    @Test func scaledCutGivesTheSameSolidAndReducedFacePlane() throws {
        let plain: ExactPolytope = try unitCube().clipped(by: plane(1, 1, 1, 1))
        let scaled: ExactPolytope = try unitCube().clipped(by: plane(2, 2, 2, 2))
        #expect(plain == scaled)
        #expect(try plain.hash() == scaled.hash())
        let diagonal: HalfSpace = try plane(1, 1, 1, 1)
        #expect(scaled.faces.map { $0.plane }.contains(diagonal))
    }

    @Test func rationalVerticesAreExactAndReduced() throws {
        let cut: ExactPolytope = try unitCube().clipped(by: plane(3, 0, 0, 1))
        #expect(cut.vertices.count == 8)
        #expect(cut.faces.count == 6)
        #expect(cut.vertices.contains(point(1, 0, 0, 3)))
        #expect(cut.vertices.contains(point(1, 3, 3, 3)))
        let third: RationalPoint = point(2, 0, 0, 6)
        #expect(third.x == 1 && third.w == 3)
        let negative: RationalPoint = point(2, -4, 6, -8)
        #expect(negative.x == -1 && negative.y == 2 && negative.z == -3 && negative.w == 4)
        checkFaces(cut)
    }

    // MARK: - Degenerate cases

    @Test func cutThroughOneVertexAddsNoFace() throws {
        let cube: ExactPolytope = try unitCube()
        let corner: HalfSpace = try plane(1, 1, 1, 3)
        let touched: ExactPolytope = try cube.clipped(by: corner)
        #expect(touched.vertices.count == 8)
        #expect(touched.faces.count == 6)
        for face in touched.faces {
            #expect(face.vertices.count == 4)
            #expect(face.plane != corner)
        }
        #expect(touched == cube)
        #expect(try touched.hash() == cube.hash())
    }

    @Test func cutEqualToFaceChangesNothing() throws {
        let cube: ExactPolytope = try unitCube()
        let same: ExactPolytope = try cube.clipped(by: plane(1, 0, 0, 1))
        #expect(same == cube)
        #expect(same.faces.count == 6)
        #expect(try same.hash() == cube.hash())
    }

    @Test func allRemovingCutGivesEmpty() throws {
        let empty: ExactPolytope = try unitCube().clipped(by: plane(1, 0, 0, -1))
        #expect(empty.isEmpty)
        #expect(empty.vertices.isEmpty)
        #expect(empty.faces.isEmpty)
        #expect(try empty.hash() == StableHash.sha256Hex([UInt8](repeating: 0, count: 16)))
        let still: ExactPolytope = try empty.clipped(by: plane(0, 1, 0, 5))
        #expect(still.isEmpty)
        #expect(still == empty)
    }

    @Test func noOpCutGivesEqualPolytope() throws {
        let cube: ExactPolytope = try unitCube()
        let same: ExactPolytope = try cube.clipped(by: plane(1, 0, 0, 5))
        #expect(same == cube)
        #expect(try same.hash() == cube.hash())
    }

    @Test func twoCutsMeetingAtAnEdge() throws {
        let box: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (2, 2, 2))
        let xz: HalfSpace = try plane(1, 0, 1, 3)
        let yz: HalfSpace = try plane(0, 1, 1, 3)
        let first: ExactPolytope = try box.clipped(by: xz)
        #expect(first.vertices.count == 10)
        #expect(first.faces.count == 7)
        let both: ExactPolytope = try first.clipped(by: yz)
        let expected: [RationalPoint] = [
            point(0, 0, 0), point(0, 0, 2), point(0, 1, 2), point(0, 2, 0), point(0, 2, 1), point(1, 0, 2),
            point(1, 1, 2), point(2, 0, 0), point(2, 0, 1), point(2, 2, 0), point(2, 2, 1),
        ]
        #expect(both.vertices == expected)
        #expect(both.faces.count == 8)
        var cutFaces: [ExactPolytope.Face] = []
        for face in both.faces where face.plane == xz || face.plane == yz {
            cutFaces.append(face)
        }
        #expect(cutFaces.count == 2)
        if cutFaces.count == 2 {
            let shared: Set<Int> = Set(cutFaces[0].vertices).intersection(Set(cutFaces[1].vertices))
            let sharedPoints: Set<RationalPoint> = Set(shared.map { both.vertices[$0] })
            #expect(sharedPoints == [point(1, 1, 2), point(2, 2, 1)])
        }
        var planes: [HalfSpace] = try boxPlanes(0, 2)
        planes.append(xz)
        planes.append(yz)
        #expect(tuples(both) == oracleVertices(planes))
        checkFaces(both)
    }

    @Test func zeroVolumeResultsAreKeptExactly() throws {
        let flat: ExactPolytope = try unitCube().clipped(by: plane(1, 0, 0, 0))
        #expect(!flat.isEmpty)
        #expect(flat.vertices.count == 4)
        let sides: [HalfSpace] = try [plane(-1, 0, 0, 0), plane(1, 0, 0, 0)]
        #expect(flat.faces.map { $0.plane } == sides)
        checkFaces(flat)
        let corner: ExactPolytope = try unitCube().clipped(by: plane(-1, -1, -1, -3))
        #expect(corner.vertices == [point(1, 1, 1)])
        #expect(corner.faces.isEmpty)
    }

    @Test func eightCutsMatchTheBruteForceOracle() throws {
        let cuts: [HalfSpace] = try sixtyFourCutPlanes()
        var polytope: ExactPolytope = try ExactPolytope(boxMin: (-100, -100, -100), boxMax: (100, 100, 100))
        var planes: [HalfSpace] = try boxPlanes(-100, 100)
        for index in 0..<8 {
            polytope = try polytope.clipped(by: cuts[index])
            planes.append(cuts[index])
        }
        #expect(polytope.vertices.count == 7)
        #expect(polytope.faces.count == 6)
        #expect(tuples(polytope) == oracleVertices(planes))
        checkFaces(polytope)
    }

    @Test func extremeCoefficientsStayExact() throws {
        let limit: Int32 = 32_768
        let offset: Int64 = 1 << 30
        let cuts: [HalfSpace] = try [
            plane(32_768, 32_767, -32_768, offset), plane(-32_767, 32_768, 32_768, -offset),
            plane(1, -32_768, 3, 12_345),
        ]
        var polytope: ExactPolytope = try ExactPolytope(boxMin: (-limit, -limit, -limit), boxMax: (limit, limit, limit))
        var planes: [HalfSpace] = try boxPlanes(-32_768, 32_768)
        let counts: [(Int, Int)] = [(10, 7), (8, 6), (4, 4)]
        for index in 0..<cuts.count {
            polytope = try polytope.clipped(by: cuts[index])
            planes.append(cuts[index])
            #expect(polytope.vertices.count == counts[index].0)
            #expect(polytope.faces.count == counts[index].1)
        }
        #expect(tuples(polytope) == oracleVertices(planes))
        #expect(try polytope.hash().count == 64)
    }

    // MARK: - Golden hash

    @Test func sixtyFourCutSequenceMatchesGoldenHash() throws {
        let cuts: [HalfSpace] = try sixtyFourCutPlanes()
        #expect(cuts.count == 64)
        var polytope: ExactPolytope = try ExactPolytope(boxMin: (-100, -100, -100), boxMax: (100, 100, 100))
        for cut in cuts { polytope = try polytope.clipped(by: cut) }
        #expect(polytope.cutCount == 64)
        #expect(polytope.vertices.count == 29)
        #expect(polytope.faces.count == 18)
        checkFaces(polytope)
        let sixtyFifth: HalfSpace = try plane(1, 0, 0, 5)
        #expect(throws: PolytopeError.tooManyCuts) { try polytope.clipped(by: sixtyFifth) }
        let hash: String = try polytope.hash()
        #expect(try polytope.hash() == hash)
        #expect(hash == ExactPolytopeTests.goldenCutHash)
    }

    // MARK: - Refusals

    @Test func refusesZeroNormal() {
        #expect(throws: PolytopeError.zeroNormal) { try HalfSpace(a: 0, b: 0, c: 0, d: 1) }
    }

    @Test func refusesCoefficientsBeyondRange() throws {
        #expect(throws: PolytopeError.coefficient) { try HalfSpace(a: 32_769, b: 0, c: 0, d: 0) }
        #expect(throws: PolytopeError.coefficient) { try HalfSpace(a: 0, b: -32_769, c: 1, d: 0) }
        #expect(throws: PolytopeError.coefficient) { try HalfSpace(a: 0, b: 0, c: Int32.min, d: 0) }
        #expect(throws: PolytopeError.coefficient) { try HalfSpace(a: 1, b: 0, c: 0, d: (1 << 30) + 1) }
        #expect(throws: PolytopeError.coefficient) { try HalfSpace(a: 1, b: 0, c: 0, d: -(1 << 30) - 1) }
        let edge: HalfSpace = try HalfSpace(a: 32_768, b: -32_768, c: 32_768, d: 1 << 30)
        #expect(edge.a == 32_768 && edge.d == 1 << 30)
    }

    @Test func refusesTheSixtyFifthCut() throws {
        var polytope: ExactPolytope = try unitCube()
        let loose: HalfSpace = try plane(1, 0, 0, 5)
        for _ in 0..<64 { polytope = try polytope.clipped(by: loose) }
        #expect(polytope.cutCount == 64)
        #expect(throws: PolytopeError.tooManyCuts) { try polytope.clipped(by: loose) }
        let empty: ExactPolytope = try unitCube().clipped(by: plane(1, 0, 0, -1))
        var emptied: ExactPolytope = empty
        for _ in 1..<64 { emptied = try emptied.clipped(by: loose) }
        #expect(throws: PolytopeError.tooManyCuts) { try emptied.clipped(by: loose) }
    }

    @Test func refusesBadBoxes() {
        #expect(throws: PolytopeError.box) { try ExactPolytope(boxMin: (0, 0, 0), boxMax: (0, 1, 1)) }
        #expect(throws: PolytopeError.box) { try ExactPolytope(boxMin: (0, 2, 0), boxMax: (1, 1, 1)) }
        #expect(throws: PolytopeError.box) { try ExactPolytope(boxMin: (0, 0, -32_769), boxMax: (1, 1, 1)) }
        #expect(throws: PolytopeError.box) { try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 32_769, 1)) }
    }
}
