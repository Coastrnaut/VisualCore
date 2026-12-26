// PolytopeContactTests — feature R04-F03 K1, T-R04F03-003 (FR-R04F03-001, FR-R04F03-002, FR-R04F03-009,
// FR-R04F03-011; SC-R04F03-001; research N1, N2; analyze amendment A6; plan O1). The exact contact of two polytopes
// against the model's 10 fixture pairs (class, vertex and face counts, both argument orders), the model's K1 golden
// hash, an independent plane-triple brute-force oracle for every region, the empty, identical and flat edge cases,
// two 64-cut solids, a region intersected again (accepted, never refused) and the 64-cut guard on a region. Every
// expected value comes from the exact Python model (r04f03_model.py, out.txt). Plain loops and explicit types (CI
// rule); times are printed, never asserted.
import Testing
@testable import VisualCoreMath

@Suite struct PolytopeContactTests {
    /// The model's K1 hash: SHA-256 over the concatenated `PolytopeContact.canonicalBytes()` of the 10 fixture pairs
    /// in order (out.txt, prediction digest 0f2b5cce…).
    static let goldenContactHash: String = "1318680e4cbd7eadae18716832858536d957ee9c20676773c45bc2293159bf90"

    /// One fixture pair with the model's expected class and region counts.
    private struct Fixture {
        let name: String
        let first: ExactPolytope
        let second: ExactPolytope
        let contactClass: ContactClass
        let vertexCount: Int
        let faceCount: Int
    }

    /// The oracle's answer: reduced vertex tuples (x, y, z, w), reduced face planes in (a, b, c, d) order and class.
    private struct OracleRegion {
        let vertices: Set<[Int128]>
        let facePlanes: [[Int64]]
        let contactClass: ContactClass
    }

    // MARK: - Builders

    private func plane(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) throws -> HalfSpace {
        try HalfSpace(a: a, b: b, c: c, d: d)
    }

    private func box(_ low: (Int32, Int32, Int32), _ high: (Int32, Int32, Int32)) throws -> ExactPolytope {
        try ExactPolytope(boxMin: low, boxMax: high)
    }

    /// The octahedron |x − tx| + |y − ty| + |z − tz| ≤ 2: the box t ± 2 cut by the 8 planes
    /// sx·x + sy·y + sz·z ≤ 2 + s·t for s ∈ {±1}³ (model `octahedron`).
    private func octahedron(_ tx: Int32, _ ty: Int32, _ tz: Int32) throws -> ExactPolytope {
        var solid: ExactPolytope = try box((tx - 2, ty - 2, tz - 2), (tx + 2, ty + 2, tz + 2))
        let signs: [Int32] = [1, -1]
        for sx in signs {
            for sy in signs {
                for sz in signs {
                    let offset: Int64 = Int64(2 + sx * tx + sy * ty + sz * tz)
                    solid = try solid.clipped(by: plane(sx, sy, sz, offset))
                }
            }
        }
        return solid
    }

    /// The documented R03-F03 64-cut sequence (ExactPolytopeTests) on the box [−100, 100]³ translated by (shift, 0, 0):
    /// a = (7k mod 11) − 5, b = (5k mod 13) − 6, c = (3k mod 7) − 3, d = 60 + k + a·shift.
    private func sixtyFourCutSolid(shift: Int32) throws -> ExactPolytope {
        var solid: ExactPolytope = try box((-100 + shift, -100, -100), (100 + shift, 100, 100))
        for k in 0..<64 {
            let a: Int32 = Int32((k * 7) % 11 - 5)
            let b: Int32 = Int32((k * 5) % 13 - 6)
            let c: Int32 = Int32((k * 3) % 7 - 3)
            if a == 0 && b == 0 && c == 0 { continue }
            solid = try solid.clipped(by: plane(a, b, c, Int64(60 + k) + Int64(a) * Int64(shift)))
        }
        return solid
    }

    /// The model's 10 fixture pairs in the order of the K1 hash.
    private func fixtures() throws -> [Fixture] {
        let cube: ExactPolytope = try box((0, 0, 0), (2, 2, 2))
        let lowHalf: ExactPolytope = try cube.clipped(by: plane(1, 1, 0, 2))
        let highHalf: ExactPolytope = try cube.clipped(by: plane(-1, -1, 0, -2))
        let octa: ExactPolytope = try octahedron(0, 0, 0)
        var list: [Fixture] = []
        list.append(Fixture(name: "cube-face", first: cube, second: try box((2, 0, 0), (4, 2, 2)),
                            contactClass: .face, vertexCount: 4, faceCount: 2))
        list.append(Fixture(name: "cube-edge", first: cube, second: try box((2, 2, 0), (4, 4, 2)),
                            contactClass: .edge, vertexCount: 2, faceCount: 0))
        list.append(Fixture(name: "cube-vertex", first: cube, second: try box((2, 2, 2), (4, 4, 4)),
                            contactClass: .vertex, vertexCount: 1, faceCount: 0))
        list.append(Fixture(name: "cube-overlap", first: cube, second: try box((1, 0, 0), (3, 2, 2)),
                            contactClass: .overlap, vertexCount: 8, faceCount: 6))
        list.append(Fixture(name: "cube-disjoint", first: cube, second: try box((3, 0, 0), (5, 2, 2)),
                            contactClass: .disjoint, vertexCount: 0, faceCount: 0))
        list.append(Fixture(name: "octa-vertex", first: octa, second: try octahedron(4, 0, 0),
                            contactClass: .vertex, vertexCount: 1, faceCount: 0))
        list.append(Fixture(name: "octa-edge", first: octa, second: try octahedron(2, 2, 0),
                            contactClass: .edge, vertexCount: 2, faceCount: 0))
        list.append(Fixture(name: "octa-overlap", first: octa, second: try octahedron(1, 0, 0),
                            contactClass: .overlap, vertexCount: 6, faceCount: 8))
        list.append(Fixture(name: "diagonal-halves", first: lowHalf, second: highHalf,
                            contactClass: .face, vertexCount: 4, faceCount: 2))
        list.append(Fixture(name: "octa-tip-on-cube", first: octa, second: try box((2, -1, -1), (4, 1, 1)),
                            contactClass: .vertex, vertexCount: 1, faceCount: 0))
        return list
    }

    // MARK: - Independent oracle

    /// The brute-force oracle on the union of both plane lists: every point where three distinct reduced planes meet
    /// (own vector form of Cramer's rule, own gcd) and that satisfies every plane; faces are the reduced planes
    /// holding 3 or more of those points; the class follows the contract rule. O(P⁴) for P distinct planes.
    private func oracle(_ first: ExactPolytope, _ second: ExactPolytope) -> OracleRegion {
        var unique: [[Int128]] = []
        var seen: Set<[Int128]> = []
        let all: [HalfSpace] = first.planes + second.planes
        for h in all {
            let raw: [Int128] = [Int128(h.a), Int128(h.b), Int128(h.c), Int128(h.d)]
            var g: Int128 = 0
            for value in raw { g = oracleGcd(g, value < 0 ? -value : value) }
            var reduced: [Int128] = []
            for value in raw { reduced.append(value / g) }
            if seen.contains(reduced) { continue }
            seen.insert(reduced)
            unique.append(reduced)
        }
        let n: Int = unique.count
        var pa: [Int128] = [], pb: [Int128] = [], pc: [Int128] = [], pd: [Int128] = []
        for h in unique {
            pa.append(h[0])
            pb.append(h[1])
            pc.append(h[2])
            pd.append(h[3])
        }
        // Every normal cross product n_i × n_j, flat in an n × n table (antisymmetric).
        var cx: [Int128] = Array(repeating: 0, count: n * n)
        var cy: [Int128] = Array(repeating: 0, count: n * n)
        var cz: [Int128] = Array(repeating: 0, count: n * n)
        for i in 0..<n {
            for j in 0..<n {
                cx[i * n + j] = pb[i] * pc[j] - pc[i] * pb[j]
                cy[i * n + j] = pc[i] * pa[j] - pa[i] * pc[j]
                cz[i * n + j] = pa[i] * pb[j] - pb[i] * pa[j]
            }
        }
        var vertices: Set<[Int128]> = []
        for i in 0..<n {
            for j in (i + 1)..<n {
                let ij: Int = i * n + j
                for k in (j + 1)..<n {
                    // Cramer's rule in vector form: X = (d_i (n_j × n_k) + d_j (n_k × n_i) + d_k (n_i × n_j)) / det.
                    var det: Int128 = pa[k] * cx[ij] + pb[k] * cy[ij] + pc[k] * cz[ij]
                    if det == 0 { continue }
                    let jk: Int = j * n + k, ki: Int = k * n + i
                    var x: Int128 = pd[i] * cx[jk] + pd[j] * cx[ki] + pd[k] * cx[ij]
                    var y: Int128 = pd[i] * cy[jk] + pd[j] * cy[ki] + pd[k] * cy[ij]
                    var z: Int128 = pd[i] * cz[jk] + pd[j] * cz[ki] + pd[k] * cz[ij]
                    if det < 0 {
                        x = -x
                        y = -y
                        z = -z
                        det = -det
                    }
                    var inside: Bool = true
                    for m in 0..<n where pa[m] * x + pb[m] * y + pc[m] * z - pd[m] * det > 0 {
                        inside = false
                        break
                    }
                    if !inside { continue }
                    var g: Int128 = oracleGcd(det, x < 0 ? -x : x)
                    g = oracleGcd(g, y < 0 ? -y : y)
                    g = oracleGcd(g, z < 0 ? -z : z)
                    vertices.insert([x / g, y / g, z / g, det / g])
                }
            }
        }
        var facePlanes: [[Int64]] = []
        for h in unique {
            var tight: Int = 0
            for v in vertices where oracleSide(h, v) == 0 { tight += 1 }
            if tight >= 3 { facePlanes.append([Int64(h[0]), Int64(h[1]), Int64(h[2]), Int64(h[3])]) }
        }
        facePlanes.sort { lhs, rhs in lexicographicallyBefore(lhs, rhs) }
        var contactClass: ContactClass = .overlap
        if vertices.isEmpty {
            contactClass = .disjoint
        } else if vertices.count == 1 {
            contactClass = .vertex
        } else if vertices.count == 2 {
            contactClass = .edge
        } else {
            for p in facePlanes {
                let opposite: [Int64] = [-p[0], -p[1], -p[2], -p[3]]
                if facePlanes.contains(opposite) { contactClass = .face }
            }
        }
        return OracleRegion(vertices: vertices, facePlanes: facePlanes, contactClass: contactClass)
    }

    private func oracleSide(_ h: [Int128], _ v: [Int128]) -> Int128 {
        h[0] * v[0] + h[1] * v[1] + h[2] * v[2] - h[3] * v[3]
    }

    private func oracleGcd(_ a: Int128, _ b: Int128) -> Int128 {
        var m: Int128 = a, n: Int128 = b
        while n != 0 { (m, n) = (n, m % n) }
        return m
    }

    private func lexicographicallyBefore(_ lhs: [Int64], _ rhs: [Int64]) -> Bool {
        for index in 0..<4 where lhs[index] != rhs[index] { return lhs[index] < rhs[index] }
        return false
    }

    /// Expects the region of `contact` to equal the oracle's vertices, face planes and class.
    private func expectMatchesOracle(_ contact: PolytopeContact, _ expected: OracleRegion, _ name: String) {
        var vertices: Set<[Int128]> = []
        for p in contact.region.vertices { vertices.insert([p.x, p.y, p.z, p.w]) }
        #expect(vertices == expected.vertices, "\(name): vertices")
        #expect(contact.region.vertices.count == expected.vertices.count, "\(name): vertex count")
        var planes: [[Int64]] = []
        for face in contact.region.faces {
            let h: HalfSpace = face.plane
            planes.append([Int64(h.a), Int64(h.b), Int64(h.c), h.d])
        }
        #expect(planes == expected.facePlanes, "\(name): face planes")
        #expect(contact.contactClass == expected.contactClass, "\(name): class")
    }

    // MARK: - Fixtures and golden hash

    @Test func classCodesAreZeroToFour() {
        var codes: [Int] = []
        for value in ContactClass.allCases { codes.append(value.rawValue) }
        #expect(codes == [0, 1, 2, 3, 4])
    }

    @Test func tenFixturesMatchTheModelInBothOrders() throws {
        let list: [Fixture] = try fixtures()
        #expect(list.count == 10)
        for fixture in list {
            let forward: PolytopeContact = PolytopeContact(fixture.first, fixture.second)
            let backward: PolytopeContact = PolytopeContact(fixture.second, fixture.first)
            #expect(forward.contactClass == fixture.contactClass, "\(fixture.name): class")
            #expect(forward.region.vertices.count == fixture.vertexCount, "\(fixture.name): vertices")
            #expect(forward.region.faces.count == fixture.faceCount, "\(fixture.name): faces")
            #expect(forward == backward, "\(fixture.name): symmetric")
            #expect(forward.region.isEmpty == (fixture.contactClass == .disjoint), "\(fixture.name): empty")
            let cuts: Int = fixture.first.cutCount + fixture.second.planes.count
            #expect(forward.region.cutCount == cuts, "\(fixture.name): cut count")
        }
    }

    @Test func tenFixturesMatchTheBruteForceOracle() throws {
        for fixture in try fixtures() {
            let expected: OracleRegion = oracle(fixture.first, fixture.second)
            expectMatchesOracle(PolytopeContact(fixture.first, fixture.second), expected, fixture.name)
            expectMatchesOracle(PolytopeContact(fixture.second, fixture.first), expected, fixture.name + " reversed")
        }
    }

    @Test func fixturesMatchTheModelHash() throws {
        var bytes: [UInt8] = []
        for fixture in try fixtures() {
            let contact: PolytopeContact = PolytopeContact(fixture.first, fixture.second)
            let piece: [UInt8] = try contact.canonicalBytes()
            let regionBytes: [UInt8] = try contact.region.canonicalBytes()
            #expect(piece.count == 8 + regionBytes.count)
            #expect(Array(piece[8...]) == regionBytes)
            #expect(piece[0] == UInt8(contact.contactClass.rawValue))
            for index in 1..<8 { #expect(piece[index] == 0) }
            bytes.append(contentsOf: piece)
        }
        let hash: String = StableHash.sha256Hex(bytes)
        print("PolytopeContactTests K1 hash \(hash)")
        #expect(hash == PolytopeContactTests.goldenContactHash)
    }

    // MARK: - Edge cases (analyze amendment A6)

    @Test func emptySolidGivesDisjoint() throws {
        let cube: ExactPolytope = try box((0, 0, 0), (2, 2, 2))
        let empty: ExactPolytope = try cube.clipped(by: plane(1, 0, 0, -1))
        #expect(empty.isEmpty)
        let forward: PolytopeContact = PolytopeContact(empty, cube)
        let backward: PolytopeContact = PolytopeContact(cube, empty)
        #expect(forward.contactClass == .disjoint)
        #expect(forward.region.isEmpty)
        #expect(forward == backward)
        #expect(PolytopeContact(empty, empty).contactClass == .disjoint)
        expectMatchesOracle(forward, oracle(empty, cube), "empty")
    }

    @Test func identicalSolidsOverlapInThemselves() throws {
        let solids: [ExactPolytope] = [try box((0, 0, 0), (2, 2, 2)), try octahedron(0, 0, 0),
                                       try box((-3, 1, 0), (5, 2, 7)).clipped(by: plane(2, -1, 3, 9))]
        for solid in solids {
            let contact: PolytopeContact = PolytopeContact(solid, solid)
            #expect(contact.contactClass == .overlap)
            #expect(contact.region == solid)
            expectMatchesOracle(contact, oracle(solid, solid), "identical")
        }
    }

    @Test func flatInputIsClassifiedByTheSameRule() throws {
        let cube: ExactPolytope = try box((0, 0, 0), (2, 2, 2))
        let square: ExactPolytope = try cube.clipped(by: plane(1, 0, 0, 1)).clipped(by: plane(-1, 0, 0, -1))
        #expect(square.vertices.count == 4)
        #expect(square.faces.count == 2)
        let partners: [ExactPolytope] = [cube, square, try box((0, 1, 0), (2, 3, 2)), try box((0, 2, 0), (2, 4, 2)),
                                         try box((0, 2, 2), (2, 4, 4)), try box((2, 0, 0), (4, 2, 2))]
        let classes: [ContactClass] = [.face, .face, .face, .edge, .vertex, .disjoint]
        let vertexCounts: [Int] = [4, 4, 4, 2, 1, 0]
        for index in 0..<partners.count {
            let forward: PolytopeContact = PolytopeContact(square, partners[index])
            #expect(forward.contactClass == classes[index], "flat partner \(index)")
            #expect(forward.region.vertices.count == vertexCounts[index], "flat partner \(index)")
            #expect(forward == PolytopeContact(partners[index], square), "flat partner \(index): symmetric")
            expectMatchesOracle(forward, oracle(square, partners[index]), "flat partner \(index)")
        }
        #expect(PolytopeContact(square, cube).region == square)
    }

    // MARK: - 64-cut solids, region again (plan O1) and the cut guard (research N2)

    @Test func sixtyFourCutSolidsMatchTheOracle() throws {
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let first: ExactPolytope = try sixtyFourCutSolid(shift: 0)
        let second: ExactPolytope = try sixtyFourCutSolid(shift: 3)
        #expect(first.cutCount == 64)
        #expect(second.cutCount == 64)
        let forward: PolytopeContact = PolytopeContact(first, second)
        let built: ContinuousClock.Instant = clock.now
        let backward: PolytopeContact = PolytopeContact(second, first)
        #expect(forward == backward)
        #expect(forward.contactClass == .overlap)
        #expect(forward.region.cutCount == 64 + 70)
        #expect(forward.region != first)
        #expect(forward.region != second)
        #expect(second.planes.count <= ExactPolytope.contactPlaneLimit - first.planes.count)
        let expected: OracleRegion = oracle(first, second)
        expectMatchesOracle(forward, expected, "64-cut pair")
        let end: ContinuousClock.Instant = clock.now
        print("PolytopeContactTests 64-cut contact \(built - start), with reverse and oracle \(end - start); " +
              "vertices \(forward.region.vertices.count), faces \(forward.region.faces.count)")
        #expect(throws: PolytopeError.tooManyCuts) { try forward.region.clipped(by: plane(1, 0, 0, 5)) }
    }

    @Test func regionIntersectedAgainIsAccepted() throws {
        let first: ExactPolytope = try sixtyFourCutSolid(shift: 0)
        let second: ExactPolytope = try sixtyFourCutSolid(shift: 3)
        let region: ExactPolytope = PolytopeContact(first, second).region
        #expect(region.planes.count == 140)
        let again: PolytopeContact = PolytopeContact(region, region)
        #expect(again.contactClass == .overlap)
        #expect(again.region == region)
        #expect(again.region.cutCount == region.cutCount + region.planes.count)
        let withSecond: PolytopeContact = PolytopeContact(region, second)
        #expect(withSecond.region == region)
        let cube: ExactPolytope = try box((0, 0, 0), (2, 2, 2))
        let small: ExactPolytope = PolytopeContact(cube, try box((1, 0, 0), (3, 2, 2))).region
        let shifted: ExactPolytope = PolytopeContact(cube, try box((0, 1, 0), (2, 3, 2))).region
        let nested: PolytopeContact = PolytopeContact(small, shifted)
        #expect(nested.contactClass == .overlap)
        #expect(nested.region == (try box((1, 1, 0), (2, 2, 2))))
        expectMatchesOracle(nested, oracle(small, shifted), "region again")
    }

    @Test func regionRefusesAClipOnceItsCutCountReachesSixtyFour() throws {
        let cube: ExactPolytope = try box((0, 0, 0), (2, 2, 2))
        let loose: HalfSpace = try plane(1, 0, 0, 10)
        var first: ExactPolytope = cube
        for _ in 0..<57 { first = try first.clipped(by: loose) }
        let region: ExactPolytope = PolytopeContact(first, cube).region
        #expect(region.cutCount == 63)
        let last: ExactPolytope = try region.clipped(by: loose)
        #expect(last.cutCount == 64)
        #expect(throws: PolytopeError.tooManyCuts) { try last.clipped(by: loose) }
        let boxRegion: ExactPolytope = PolytopeContact(cube, cube).region
        #expect(boxRegion.cutCount == 6)
        #expect(try boxRegion.clipped(by: loose) == cube)
    }
}
