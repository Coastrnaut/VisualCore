// PolytopeMeshesTests — feature R03-F04 T-R03F04-002, T-R03F04-004, T-R03F04-006 (FR-R03F04-001 to FR-R03F04-006;
// SC-R03F04-001 to SC-R03F04-003; clarifications 1–4). Faceted meshes of the unit cube, the corner tetrahedron and
// R03-F03's 64-cut solid validate with no problem, are closed and outward-wound in their welded topology (every edge,
// taken by its two end positions, is used by exactly two triangles in opposite directions), carry the exact converted
// vertices and unit face normals; the chamfered box [0, 4]³ matches an independent brute force over all plane triples;
// chamfer and edge-tube refusals; edge tubes have one tube per unique edge. Expected counts were computed with exact
// Python integers and fractions by brute force over all plane triples (64-cut solid: 29 vertices, 18 faces, 45 edges,
// so 90 mesh vertices and 54 triangles; chamfered box: 32 vertices, 18 faces, 48 edges, so 96 mesh vertices and 60
// triangles; depth 4 on [0, 4]³ leaves the single point (2, 2, 2)). Plain loops and explicit types (CI rule); no
// wall-clock asserts.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct PolytopeMeshesTests {
    /// Committed mesh digests, recorded from the first host run on 2026-12-01 (counts and shapes are independently
    /// checked by the brute force and the welded closedness check); they must pass on the host, iOS 27.2 and iOS 26.5.
    static let cubeDigest: String = "eba24f12461fbaa4efacd91644282bb228e0da136224d8414b93c88b64d6e744"
    static let sixtyFourCutDigest: String = "0ac3ceff97a9b6d1d63af9fa178add5196533723541564b7395067835c5e88bd"
    static let chamferDigest: String = "7d9b7edf839d91ba880d25a76946c67ead1ac6eef2750b9356671f32d6f8fae7"
    static let edgeTubeDigest: String = "c29ca9b9745098e35638635a152a3e856c99de977215a94ab2bd9f45c6854d00"

    // MARK: - Helpers

    private func plane(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) throws -> HalfSpace {
        try HalfSpace(a: a, b: b, c: c, d: d)
    }

    private func unitCube() throws -> ExactPolytope {
        try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
    }

    private func box4() throws -> ExactPolytope {
        try ExactPolytope(boxMin: (0, 0, 0), boxMax: (4, 4, 4))
    }

    private func emptyPolytope() throws -> ExactPolytope {
        let empty: ExactPolytope = try unitCube().clipped(by: try plane(1, 0, 0, -1))
        #expect(empty.isEmpty)
        return empty
    }

    /// R03-F03's documented 64-cut sequence on the box [−100, 100]³ (the same formula as ExactPolytopeTests, copied):
    /// for k in 0..<64, a = (7k mod 11) − 5, b = (5k mod 13) − 6, c = (3k mod 7) − 3, d = 60 + k.
    private func sixtyFourCutSolid() throws -> ExactPolytope {
        var polytope: ExactPolytope = try ExactPolytope(boxMin: (-100, -100, -100), boxMax: (100, 100, 100))
        var cuts: Int = 0
        for k in 0..<64 {
            let a: Int32 = Int32((k * 7) % 11 - 5)
            let b: Int32 = Int32((k * 5) % 13 - 6)
            let c: Int32 = Int32((k * 3) % 7 - 3)
            if a == 0 && b == 0 && c == 0 { continue }
            polytope = try polytope.clipped(by: try plane(a, b, c, Int64(60 + k)))
            cuts += 1
        }
        #expect(cuts == 64)
        #expect(polytope.vertices.count == 29)
        #expect(polytope.faces.count == 18)
        return polytope
    }

    /// The vertex as `Double(x) / Double(w)` per coordinate (clarification 2).
    private func converted(_ p: RationalPoint) -> Vec3 {
        let w: Double = Double(p.w)
        return Vec3(Double(p.x) / w, Double(p.y) / w, Double(p.z) / w)
    }

    /// The exact bit-pattern key of a position (the mesh repeats converted vertices bit for bit).
    private func key(_ p: Vec3) -> [UInt64] {
        [p.x.bitPattern, p.y.bitPattern, p.z.bitPattern]
    }

    /// Checks the faceted mesh of `polytope`: counts, validation (default and closed), exact positions, unit face
    /// normals, outward winding and the welded closedness check.
    private func checkFaceted(_ polytope: ExactPolytope, _ mesh: Mesh, triangles: Int, vertices: Int) {
        #expect(mesh.triangleCount == triangles)
        #expect(mesh.positions.count == vertices)
        #expect(mesh.normals.count == vertices && mesh.uvs.count == vertices)
        var expectedTriangles: Int = 0
        var corners: Int = 0
        for face in polytope.faces {
            expectedTriangles += face.vertices.count - 2
            corners += face.vertices.count
        }
        #expect(expectedTriangles == triangles && corners == vertices)

        let report: MeshReport = mesh.validate()
        #expect(report.problems.isEmpty && report.moreProblems == 0)
        let closed: MeshReport = mesh.validate(requireClosed: true)
        #expect(closed.isValid)
        #expect(closed.summary.isClosed)
        #expect((closed.summary.volume ?? 0) > 0)

        // Positions, normals and uvs, face by face in stored order.
        var offset: Int = 0
        for face in polytope.faces {
            let a: Double = Double(face.plane.a), b: Double = Double(face.plane.b), c: Double = Double(face.plane.c)
            let length: Double = (a * a + b * b + c * c).squareRoot()
            let expected: Vec3 = Vec3(a / length, b / length, c / length)
            for (k, index) in face.vertices.enumerated() {
                let v: Int = offset + k
                #expect(mesh.positions[v] == converted(polytope.vertices[index]))
                let n: Vec3 = mesh.normals[v]
                #expect(abs(n.length - 1) <= 1e-12)
                #expect(abs(n.x - expected.x) <= 1e-12 && abs(n.y - expected.y) <= 1e-12)
                #expect(abs(n.z - expected.z) <= 1e-12)
                let uv: Vec2 = mesh.uvs[v]
                #expect(uv.x >= 0 && uv.x <= 1 && uv.y >= 0 && uv.y <= 1)
            }
            offset += face.vertices.count
        }

        // Outward winding and no degenerate triangle.
        var t: Int = 0
        while t < mesh.indices.count {
            let i: Int = Int(mesh.indices[t]), j: Int = Int(mesh.indices[t + 1]), l: Int = Int(mesh.indices[t + 2])
            let p0: Vec3 = mesh.positions[i]
            let cross: Vec3 = (mesh.positions[j] - p0).cross(mesh.positions[l] - p0)
            #expect(cross.length > 1e-9)
            #expect(cross.dot(mesh.normals[i]) > 0)
            t += 3
        }

        // Welded closedness: every edge by its end positions is used by exactly two triangles, once each way.
        var ids: [[UInt64]: Int] = [:]
        var welded: [Int] = []
        for p in mesh.positions {
            let k: [UInt64] = key(p)
            if let id = ids[k] {
                welded.append(id)
            } else {
                ids[k] = ids.count
                welded.append(ids.count - 1)
            }
        }
        #expect(ids.count == polytope.vertices.count)
        var directed: [Int: Int] = [:]
        let count: Int = ids.count
        t = 0
        while t < mesh.indices.count {
            for k in 0..<3 {
                let u: Int = welded[Int(mesh.indices[t + k])]
                let v: Int = welded[Int(mesh.indices[t + (k + 1) % 3])]
                #expect(u != v)
                directed[u * count + v, default: 0] += 1
            }
            t += 3
        }
        var undirected: Int = 0
        for (edge, uses) in directed {
            #expect(uses == 1)
            let u: Int = edge / count, v: Int = edge % count
            #expect(directed[v * count + u] == 1)
            if u < v { undirected += 1 }
        }
        // Each face of k vertices adds k boundary edges and k − 3 inner fan diagonals; diagonals appear in both
        // directions inside the face, boundary edges once from each neighbouring face.
        var diagonals: Int = 0
        for face in polytope.faces { diagonals += face.vertices.count - 3 }
        #expect(undirected == vertices / 2 + diagonals)
    }

    private func checkDigest(_ mesh: Mesh, _ expected: String, _ name: String) {
        let computed: String = mesh.digest
        #expect(computed.count == 64)
        #expect(mesh.digest == computed)
        #expect(computed == expected)
    }

    private func expectInvalidInput(_ body: () throws(MeshError) -> Mesh) {
        do {
            _ = try body()
            Issue.record("expected MeshError.invalidInput")
        } catch {
            guard case .invalidInput = error else {
                Issue.record("expected MeshError.invalidInput, got \(error)")
                return
            }
        }
    }

    // MARK: - Faceted meshes (US1)

    @Test func cubeGivesTwelveTrianglesAndTwentyFourVertices() throws {
        let cube: ExactPolytope = try unitCube()
        let mesh: Mesh = PolytopeMeshes.mesh(cube)
        checkFaceted(cube, mesh, triangles: 12, vertices: 24)
        #expect(abs((mesh.validate(requireClosed: true).summary.volume ?? 0) - 1) <= 1e-12)
        #expect(PolytopeMeshes.mesh(cube) == mesh)
        checkDigest(mesh, PolytopeMeshesTests.cubeDigest, "cube mesh")
    }

    @Test func cornerTetrahedronGivesFourTriangles() throws {
        let tetrahedron: ExactPolytope = try unitCube().clipped(by: try plane(1, 1, 1, 1))
        #expect(tetrahedron.vertices.count == 4 && tetrahedron.faces.count == 4)
        let mesh: Mesh = PolytopeMeshes.mesh(tetrahedron)
        checkFaceted(tetrahedron, mesh, triangles: 4, vertices: 12)
        #expect(abs((mesh.validate(requireClosed: true).summary.volume ?? 0) - 1.0 / 6.0) <= 1e-12)
    }

    @Test func sixtyFourCutSolidGivesOneFanPerFace() throws {
        let solid: ExactPolytope = try sixtyFourCutSolid()
        let mesh: Mesh = PolytopeMeshes.mesh(solid)
        checkFaceted(solid, mesh, triangles: 54, vertices: 90)
        checkDigest(mesh, PolytopeMeshesTests.sixtyFourCutDigest, "64-cut mesh")
    }

    @Test func emptyPolytopeGivesEmptyMesh() throws {
        let mesh: Mesh = PolytopeMeshes.mesh(try emptyPolytope())
        #expect(mesh.positions.isEmpty && mesh.normals.isEmpty && mesh.uvs.isEmpty && mesh.indices.isEmpty)
    }

    // MARK: - Chamfer (US2)

    /// The chamfer planes of the box [0, 4]³ written independently: every pair of perpendicular box faces.
    private func boxChamferPlanes(depth: Int64) -> [[Int64]] {
        let faces: [[Int64]] = [[1, 0, 0, 4], [-1, 0, 0, 0], [0, 1, 0, 4], [0, -1, 0, 0], [0, 0, 1, 4], [0, 0, -1, 0]]
        var planes: [[Int64]] = faces
        for i in 0..<faces.count {
            for j in (i + 1)..<faces.count {
                let dot: Int64 = faces[i][0] * faces[j][0] + faces[i][1] * faces[j][1] + faces[i][2] * faces[j][2]
                if dot != 0 { continue }
                planes.append([faces[i][0] + faces[j][0], faces[i][1] + faces[j][1], faces[i][2] + faces[j][2],
                               faces[i][3] + faces[j][3] - depth])
            }
        }
        return planes
    }

    private func det3(_ m: [[Int128]]) -> Int128 {
        let first: Int128 = m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1])
        let second: Int128 = m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0])
        let third: Int128 = m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0])
        return first - second + third
    }

    private func gcd(_ a: Int128, _ b: Int128) -> Int128 {
        var m: Int128 = a < 0 ? -a : a, n: Int128 = b < 0 ? -b : b
        while n != 0 { (m, n) = (n, m % n) }
        return m
    }

    /// Brute force: every plane triple solved by Cramer's rule, kept when inside every plane; reduced (x, y, z, w).
    private func bruteForceVertices(_ planes: [[Int64]]) -> Set<[Int128]> {
        var result: Set<[Int128]> = []
        let rows: [[Int128]] = planes.map { row in row.map { Int128($0) } }
        for i in 0..<rows.count {
            for j in (i + 1)..<rows.count {
                for k in (j + 1)..<rows.count {
                    let p: [Int128] = rows[i], q: [Int128] = rows[j], r: [Int128] = rows[k]
                    var w: Int128 = det3([[p[0], p[1], p[2]], [q[0], q[1], q[2]], [r[0], r[1], r[2]]])
                    if w == 0 { continue }
                    var x: Int128 = det3([[p[3], p[1], p[2]], [q[3], q[1], q[2]], [r[3], r[1], r[2]]])
                    var y: Int128 = det3([[p[0], p[3], p[2]], [q[0], q[3], q[2]], [r[0], r[3], r[2]]])
                    var z: Int128 = det3([[p[0], p[1], p[3]], [q[0], q[1], q[3]], [r[0], r[1], r[3]]])
                    if w < 0 { (x, y, z, w) = (-x, -y, -z, -w) }
                    var inside: Bool = true
                    for s in rows where s[0] * x + s[1] * y + s[2] * z > s[3] * w { inside = false }
                    if !inside { continue }
                    let g: Int128 = gcd(gcd(x, y), gcd(z, w))
                    result.insert([x / g, y / g, z / g, w / g])
                }
            }
        }
        return result
    }

    @Test func chamferedBoxMatchesTheBruteForce() throws {
        let chamfered: ExactPolytope = try PolytopeMeshes.chamfered(try box4(), depth: 1)
        #expect(chamfered.faces.count == 18)
        #expect(chamfered.vertices.count == 32)

        let planes: [[Int64]] = boxChamferPlanes(depth: 1)
        #expect(planes.count == 18)
        let oracle: Set<[Int128]> = bruteForceVertices(planes)
        #expect(oracle.count == 32)
        var actual: Set<[Int128]> = []
        for p in chamfered.vertices { actual.insert([p.x, p.y, p.z, p.w]) }
        #expect(actual == oracle)
        // Faces: every plane carrying at least 3 oracle vertices (all 18 planes here are primitive already).
        var oracleFaces: Set<[Int64]> = []
        for s in planes {
            let a: Int128 = Int128(s[0]), b: Int128 = Int128(s[1]), c: Int128 = Int128(s[2]), d: Int128 = Int128(s[3])
            var on: Int = 0
            for v in oracle where a * v[0] + b * v[1] + c * v[2] == d * v[3] { on += 1 }
            if on >= 3 { oracleFaces.insert(s) }
        }
        var actualFaces: Set<[Int64]> = []
        for face in chamfered.faces {
            actualFaces.insert([Int64(face.plane.a), Int64(face.plane.b), Int64(face.plane.c), face.plane.d])
        }
        #expect(oracleFaces.count == 18)
        #expect(actualFaces == oracleFaces)

        let mesh: Mesh = PolytopeMeshes.mesh(chamfered)
        checkFaceted(chamfered, mesh, triangles: 60, vertices: 96)
        checkDigest(mesh, PolytopeMeshesTests.chamferDigest, "chamfered mesh")
    }

    @Test func chamferRefusesDepthsOutsideTheRange() throws {
        let box: ExactPolytope = try box4()
        #expect(throws: PolytopeMeshError.depth(0)) { try PolytopeMeshes.chamfered(box, depth: 0) }
        #expect(throws: PolytopeMeshError.depth(-1)) { try PolytopeMeshes.chamfered(box, depth: -1) }
        #expect(throws: PolytopeMeshError.depth(32_769)) { try PolytopeMeshes.chamfered(box, depth: 32_769) }
        // The upper end is accepted: on [−32,768, 32,768]³ depth 32,767 keeps all 18 faces, 32,768 removes the six
        // box faces (they shrink to segments), so the refusal is the face removal, not the depth.
        let big: ExactPolytope = try ExactPolytope(boxMin: (-32_768, -32_768, -32_768),
                                                   boxMax: (32_768, 32_768, 32_768))
        let kept: ExactPolytope = try PolytopeMeshes.chamfered(big, depth: 32_767)
        #expect(kept.faces.count == 18 && kept.vertices.count == 32)
        #expect(throws: PolytopeMeshError.faceRemoved) { try PolytopeMeshes.chamfered(big, depth: 32_768) }
    }

    @Test func chamferRefusesRemovedFacesAndEmptySolids() throws {
        let box: ExactPolytope = try box4()
        // Depth 4 on [0, 4]³ leaves the single point (2, 2, 2): not empty, but every original face is gone.
        #expect(throws: PolytopeMeshError.faceRemoved) { try PolytopeMeshes.chamfered(box, depth: 4) }
        // Depth 2 leaves the rhombic dodecahedron of the 12 chamfer planes: the box faces shrink to points.
        #expect(throws: PolytopeMeshError.faceRemoved) { try PolytopeMeshes.chamfered(box, depth: 2) }
        // Depth 5 cuts x + y ≤ 3 and x + y ≥ 5 together: nothing remains.
        #expect(throws: PolytopeMeshError.emptied) { try PolytopeMeshes.chamfered(box, depth: 5) }
        #expect(throws: PolytopeMeshError.emptied) { try PolytopeMeshes.chamfered(try emptyPolytope(), depth: 1) }
    }

    @Test func chamferRefusesTheCutLimit() throws {
        let loose: HalfSpace = try plane(1, 0, 0, 100)
        // 52 existing cuts + 12 edges = 64: accepted.
        var atLimit: ExactPolytope = try box4()
        for _ in 0..<52 { atLimit = try atLimit.clipped(by: loose) }
        let accepted: ExactPolytope = try PolytopeMeshes.chamfered(atLimit, depth: 1)
        let reference: ExactPolytope = try PolytopeMeshes.chamfered(try box4(), depth: 1)
        #expect(accepted == reference)
        // 53 existing cuts + 12 edges = 65: refused.
        let over: ExactPolytope = try atLimit.clipped(by: loose)
        #expect(throws: PolytopeMeshError.cutLimit) { try PolytopeMeshes.chamfered(over, depth: 1) }
    }

    // MARK: - Edge tubes (US3)

    @Test func cubeEdgesGiveTwelveOpenTubes() throws {
        let cube: ExactPolytope = try unitCube()
        let sides: Int = 6
        let tubes: Mesh = try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: sides)
        #expect(tubes.triangleCount == 12 * sides * 2)
        #expect(tubes.positions.count == 12 * 2 * (sides + 1))
        #expect(tubes.indices.count == 12 * 6 * sides)
        for n in tubes.normals { #expect(abs(n.length - 1) <= 1e-12) }
        // Each tube is two rings of sides + 1 vertices (the seam repeated); the ring centres are the edge's ends.
        let perTube: Int = 2 * (sides + 1)
        var pairs: Set<[Int]> = []
        for tube in 0..<12 {
            var ends: [[Int]] = []
            for ring in 0..<2 {
                var sum: Vec3 = Vec3.zero
                for k in 0..<sides { sum += tubes.positions[tube * perTube + ring * (sides + 1) + k] }
                let centre: Vec3 = sum / Double(sides)
                let rounded: [Int] = [Int(centre.x.rounded()), Int(centre.y.rounded()), Int(centre.z.rounded())]
                #expect(abs(centre.x - Double(rounded[0])) <= 1e-12 && abs(centre.y - Double(rounded[1])) <= 1e-12)
                #expect(abs(centre.z - Double(rounded[2])) <= 1e-12)
                ends.append(rounded)
            }
            var differing: Int = 0
            for axis in 0..<3 where ends[0][axis] != ends[1][axis] { differing += 1 }
            #expect(differing == 1)
            let low: [Int] = ends[0].lexicographicallyPrecedes(ends[1]) ? ends[0] : ends[1]
            let high: [Int] = ends[0].lexicographicallyPrecedes(ends[1]) ? ends[1] : ends[0]
            pairs.insert(low + high)
        }
        #expect(pairs.count == 12)
        #expect(try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: sides) == tubes)
        checkDigest(tubes, PolytopeMeshesTests.edgeTubeDigest, "edge-tube mesh")
    }

    @Test func edgeTubesRefuseBadRadiusAndSides() throws {
        let cube: ExactPolytope = try unitCube()
        for radius in [0.0, -1.0, Double.nan, Double.infinity] {
            expectInvalidInput { () throws(MeshError) -> Mesh in
                try PolytopeMeshes.edgeTubes(cube, radius: radius, sides: 6)
            }
        }
        for sides in [2, 33] {
            expectInvalidInput { () throws(MeshError) -> Mesh in
                try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: sides)
            }
        }
        #expect(try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: 3).triangleCount == 12 * 3 * 2)
        #expect(try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: 32).triangleCount == 12 * 32 * 2)
    }

    @Test func edgeTubesRefuseTheBudget() throws {
        let cube: ExactPolytope = try unitCube()
        let tiny: MeshBudget = MeshBudget(maxVertices: 100, maxIndices: 1_000)
        do {
            _ = try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: 6, budget: tiny)
            Issue.record("expected MeshError.budget")
        } catch {
            guard case .budget(let vertices, let indices, let budget) = error else {
                Issue.record("expected MeshError.budget, got \(error)")
                return
            }
            #expect(vertices == 168 && indices == 432 && budget == tiny)
        }
        let exact: MeshBudget = MeshBudget(maxVertices: 168, maxIndices: 432)
        #expect(try PolytopeMeshes.edgeTubes(cube, radius: 0.05, sides: 6, budget: exact).positions.count == 168)
    }

    @Test func emptyPolytopeGivesNoTubes() throws {
        let tubes: Mesh = try PolytopeMeshes.edgeTubes(try emptyPolytope(), radius: 0.05, sides: 6)
        #expect(tubes.positions.isEmpty && tubes.indices.isEmpty)
    }
}
