// PolytopeEdgesTests.swift — feature R04-F04 T-R04F04-010 (lift L2; FR-R04F04-003, FR-R04F04-004, FR-R04F04-005,
// FR-R04F04-011; SC-R04F04-002, SC-R04F04-005; contract
// specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l2-polytope-edges.md §Tests). Points and edges of three
// exact solids hash to the values of the feature's independent model; tubes over all edges equal the committed digest;
// subsets keep the given order; every refusal is typed; regions without faces give points and no edges.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite("PolytopeEdgesTests")
struct PolytopeEdgesTests {
    // MARK: - Fixtures

    private func plane(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) throws -> HalfSpace {
        try HalfSpace(a: a, b: b, c: c, d: d)
    }

    private func unitCube() throws -> ExactPolytope {
        try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
    }

    /// The box [0, 4]³ cut by 2x + y + z ≤ 7.
    private func wedge() throws -> ExactPolytope {
        let box: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (4, 4, 4))
        return try box.clipped(by: try plane(2, 1, 1, 7))
    }

    /// The octahedron |x − cx| + |y − cy| + |z| ≤ 2, cut from its bounding box.
    private func octahedron(_ cx: Int32, _ cy: Int32) throws -> ExactPolytope {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (cx - 2, cy - 2, -2), boxMax: (cx + 2, cy + 2, 2))
        let signs: [Int32] = [1, -1]
        for sx in signs {
            for sy in signs {
                for sz in signs {
                    let offset: Int64 = Int64(2 + sx * cx + sy * cy)
                    solid = try solid.clipped(by: try plane(sx, sy, sz, offset))
                }
            }
        }
        return solid
    }

    // MARK: - Hash layouts (data-model.md §Hashed layouts)

    private func append(_ word: UInt64, to bytes: inout [UInt8]) {
        for k in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: word >> UInt64(8 * k))) }
    }

    /// SHA-256 of the count as `UInt64`, then x, y, z of each point as binary64 with −0 as +0, little-endian.
    private func pointsHash(_ points: [Vec3]) -> String {
        var bytes: [UInt8] = []
        append(UInt64(points.count), to: &bytes)
        for point in points {
            let values: [Double] = [point.x, point.y, point.z]
            for value in values {
                let word: UInt64 = value == 0 ? 0 : value.bitPattern
                append(word, to: &bytes)
            }
        }
        return StableHash.sha256Hex(bytes)
    }

    /// SHA-256 of the count as `Int64`, then first and second of each edge as `Int64`, little-endian.
    private func edgesHash(_ edges: [PolytopeEdge]) -> String {
        var bytes: [UInt8] = []
        append(UInt64(bitPattern: Int64(edges.count)), to: &bytes)
        for edge in edges {
            append(UInt64(bitPattern: Int64(edge.first)), to: &bytes)
            append(UInt64(bitPattern: Int64(edge.second)), to: &bytes)
        }
        return StableHash.sha256Hex(bytes)
    }

    private func bits(_ p: Vec3) -> [UInt64] { [p.x.bitPattern, p.y.bitPattern, p.z.bitPattern] }

    /// Whether `body` throws `MeshError.invalidInput` (whose text holds `words`); any other end is recorded.
    private func refuses(_ label: String, words: String = "", _ body: () throws -> Mesh) {
        do {
            _ = try body()
            Issue.record("\(label): a mesh came back")
        } catch {
            guard case MeshError.invalidInput(let text) = error else {
                Issue.record("\(label): \(error)")
                return
            }
            #expect(words.isEmpty || text.contains(words), "\(label): \(text)")
        }
    }

    // MARK: - Points and edges

    @Test func wedgeHashes() throws {
        let solid: ExactPolytope = try wedge()
        let points: [Vec3] = PolytopeMeshes.points(solid)
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        #expect(points.count == 8)
        #expect(edges.count == 12)
        #expect(pointsHash(points) == "a610f7006bd9e0ea6e0ba09864995e240695cd6c632856bd79f3b7bffd072c0a")
        #expect(edgesHash(edges) == "5f018764c677c148007206bd575e92bc2f73f6d4a51a1ec396bd715b3938ab3b")
    }

    @Test func octahedronHashes() throws {
        let solid: ExactPolytope = try octahedron(0, 0)
        let points: [Vec3] = PolytopeMeshes.points(solid)
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        #expect(points.count == 6)
        #expect(edges.count == 12)
        #expect(pointsHash(points) == "23d666d7175c18621e3aed6d0502721803645fd83985038f1ad0a6f41dc6a484")
        #expect(edgesHash(edges) == "e7eab410fd6ea12828ca0f1996ad4230cbf2248ad2c7c3d2a652232c34848f74")
    }

    @Test func unitCubeHashes() throws {
        let solid: ExactPolytope = try unitCube()
        let points: [Vec3] = PolytopeMeshes.points(solid)
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        #expect(points.count == 8)
        #expect(edges.count == 12)
        #expect(pointsHash(points) == "6b43e5e3e3d0639b1867c34a4805e2ac7d8ef1463c1db4bb9eec9eb331c795aa")
        #expect(edgesHash(edges) == "2ae3a5ffea1f091d7263d1d17649f5c96ebe5cb3565e8c8e8a7986a5a98751b6")
    }

    @Test func pointsAreTheMeshPositions() throws {
        let solids: [ExactPolytope] = [try wedge(), try octahedron(0, 0), try unitCube()]
        for (index, solid) in solids.enumerated() {
            let points: [Vec3] = PolytopeMeshes.points(solid)
            let mesh: Mesh = PolytopeMeshes.mesh(solid)
            var corner: Int = 0
            for face in solid.faces {
                for vertex in face.vertices {
                    #expect(bits(mesh.positions[corner]) == bits(points[vertex]), "solid \(index) corner \(corner)")
                    corner += 1
                }
            }
            #expect(corner == mesh.positions.count, "solid \(index)")
        }
    }

    @Test func everyEdgeLiesOnTwoFaces() throws {
        let solids: [ExactPolytope] = [try wedge(), try octahedron(0, 0), try unitCube()]
        for (index, solid) in solids.enumerated() {
            var previous: PolytopeEdge?
            for edge in PolytopeMeshes.edges(solid) {
                var common: Int = 0
                for face in solid.faces {
                    let members: Set<Int> = Set(face.vertices)
                    if members.contains(edge.first) && members.contains(edge.second) { common += 1 }
                }
                #expect(common == 2, "solid \(index) edge \(edge)")
                #expect(edge.first < edge.second, "solid \(index) edge \(edge)")
                if let before = previous {
                    let sorted: Bool = before.first < edge.first
                        || (before.first == edge.first && before.second < edge.second)
                    #expect(sorted, "solid \(index): \(before) then \(edge)")
                }
                previous = edge
            }
        }
    }

    @Test func edgeOrdersItsIndices() {
        let edge: PolytopeEdge = PolytopeEdge(4, 2)
        #expect(edge.first == 2)
        #expect(edge.second == 4)
        #expect(edge == PolytopeEdge(2, 4))
        #expect(Set([edge, PolytopeEdge(2, 4)]).count == 1)
        #expect(PolytopeEdge(3, 3).first == 3 && PolytopeEdge(3, 3).second == 3)
    }

    // MARK: - Tubes

    @Test func allEdgesEqualTheCommittedTubes() throws {
        let solid: ExactPolytope = try unitCube()
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        let chosen: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: edges, radius: 0.05, sides: 6)
        let all: Mesh = try PolytopeMeshes.edgeTubes(solid, radius: 0.05, sides: 6)
        #expect(chosen.digest == "c29ca9b9745098e35638635a152a3e856c99de977215a94ab2bd9f45c6854d00")
        #expect(chosen == all)
        #expect(chosen.positions.count == 12 * 2 * 7)
        #expect(chosen.indices.count == 12 * 6 * 6)
    }

    @Test func oneEdgeIsOneTube() throws {
        let solid: ExactPolytope = try wedge()
        let points: [Vec3] = PolytopeMeshes.points(solid)
        let samples: CurveSamples = try CurveSamples(positions: [points[2], points[4]], closed: false)
        let tube: Mesh = try Mesh.tube(samples: samples, radius: 0.12, sides: 8, caps: false)
        let forward: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: [PolytopeEdge(2, 4)], radius: 0.12, sides: 8)
        let backward: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: [PolytopeEdge(4, 2)], radius: 0.12, sides: 8)
        #expect(forward == tube)
        #expect(backward == tube, "(4, 2) and (2, 4) are the same edge")
        #expect(forward.positions.count == 18)
        #expect(forward.indices.count == 48)
        #expect(forward.validate().problems.filter { $0.kind != .uvOutOfRange }.isEmpty)
    }

    @Test func tubesKeepTheGivenOrder() throws {
        let solid: ExactPolytope = try wedge()
        // The five edges of the cut facet.
        let facet: [PolytopeEdge] = [PolytopeEdge(2, 4), PolytopeEdge(2, 5), PolytopeEdge(4, 6), PolytopeEdge(5, 7),
                                     PolytopeEdge(6, 7)]
        var single: [Mesh] = []
        for edge in facet {
            single.append(try PolytopeMeshes.edgeTubes(solid, edges: [edge], radius: 0.12, sides: 8))
        }
        let forward: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: facet, radius: 0.12, sides: 8)
        let backward: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: facet.reversed(), radius: 0.12, sides: 8)
        #expect(forward == (try Mesh.merged(single)))
        #expect(backward == (try Mesh.merged(single.reversed())))
        #expect(forward != backward)
    }

    @Test func noEdgesGiveTheEmptyMesh() throws {
        let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        let none: Mesh = try PolytopeMeshes.edgeTubes(try unitCube(), edges: [], radius: 0.05, sides: 6)
        #expect(none == empty)
        refuses("radius before the empty list") {
            try PolytopeMeshes.edgeTubes(try unitCube(), edges: [], radius: 0, sides: 6)
        }
    }

    // MARK: - Refusals

    @Test func edgeRefusals() throws {
        let solid: ExactPolytope = try unitCube()
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        // Vertices 0 and 7 are opposite corners of the cube.
        let strangers: [PolytopeEdge] = [PolytopeEdge(0, 7), PolytopeEdge(0, 99), PolytopeEdge(-1, 0),
                                         PolytopeEdge(3, 3)]
        for stranger in strangers {
            refuses("\(stranger)", words: "is not an edge of the polytope") {
                try PolytopeMeshes.edgeTubes(solid, edges: [edges[0], stranger], radius: 0.05, sides: 6)
            }
        }
        refuses("repeated", words: "is repeated") {
            try PolytopeMeshes.edgeTubes(solid, edges: [edges[0], edges[1], edges[0]], radius: 0.05, sides: 6)
        }
        refuses("repeated before unknown", words: "is repeated") {
            try PolytopeMeshes.edgeTubes(solid, edges: [edges[0], edges[0], PolytopeEdge(0, 99)], radius: 0.05,
                                         sides: 6)
        }
        refuses("unknown before repeated", words: "is not an edge of the polytope") {
            try PolytopeMeshes.edgeTubes(solid, edges: [edges[0], PolytopeEdge(0, 99), edges[0]], radius: 0.05,
                                         sides: 6)
        }
    }

    @Test func radiusAndSideRefusals() throws {
        let solid: ExactPolytope = try unitCube()
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        let radii: [Double] = [0, -0.05, .nan, .infinity]
        for radius in radii {
            refuses("radius \(radius)", words: "radius") {
                try PolytopeMeshes.edgeTubes(solid, edges: [PolytopeEdge(0, 99)], radius: radius, sides: 2)
            }
        }
        let sides: [Int] = [2, 33]
        for count in sides {
            refuses("sides \(count)", words: "sides") {
                try PolytopeMeshes.edgeTubes(solid, edges: [PolytopeEdge(0, 99)], radius: 0.05, sides: count)
            }
        }
        let limits: [Int] = [3, 32]
        for count in limits {
            let mesh: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: [edges[0]], radius: 0.05, sides: count)
            #expect(mesh.positions.count == 2 * (count + 1))
        }
    }

    @Test func budgetIsCheckedFirst() throws {
        let solid: ExactPolytope = try unitCube()
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(solid)
        let vertices: Int = 12 * 2 * 7
        let indices: Int = 12 * 6 * 6
        let exact: MeshBudget = MeshBudget(maxVertices: vertices, maxIndices: indices)
        let mesh: Mesh = try PolytopeMeshes.edgeTubes(solid, edges: edges, radius: 0.05, sides: 6, budget: exact)
        #expect(mesh.positions.count == vertices)
        let short: [MeshBudget] = [MeshBudget(maxVertices: vertices - 1, maxIndices: indices),
                                   MeshBudget(maxVertices: vertices, maxIndices: indices - 1)]
        for budget in short {
            #expect(throws: MeshError.budget(vertices: vertices, indices: indices, budget: budget)) {
                _ = try PolytopeMeshes.edgeTubes(solid, edges: edges, radius: 0.05, sides: 6, budget: budget)
            }
        }
    }

    @Test func sliverEdgesAreRefused() throws {
        // About 1.1e-9 wide along x, below the curve-sample tolerance of about 2e-9.
        let sliver: ExactPolytope = try unitCube().clipped(by: try plane(30_001, 0, 0, 30_000))
            .clipped(by: try plane(-30_000, 0, 0, -29_999))
        let points: [Vec3] = PolytopeMeshes.points(sliver)
        let edges: [PolytopeEdge] = PolytopeMeshes.edges(sliver)
        #expect(points.count == 8)
        #expect(edges.count == 12)
        refuses("the existing function") { try PolytopeMeshes.edgeTubes(sliver, radius: 0.05, sides: 6) }
        refuses("all edges") { try PolytopeMeshes.edgeTubes(sliver, edges: edges, radius: 0.05, sides: 6) }
        var tiny: Int = 0
        for edge in edges where (points[edge.second] - points[edge.first]).length < 1e-8 {
            tiny += 1
            refuses("tiny edge \(edge)", words: "distinct") {
                try PolytopeMeshes.edgeTubes(sliver, edges: [edge], radius: 0.05, sides: 6)
            }
        }
        #expect(tiny == 4)
    }

    // MARK: - Regions without faces and flat polygons

    @Test func regionsWithoutFaces() throws {
        let cube: ExactPolytope = try unitCube()
        let flat: ExactPolytope = try cube.clipped(by: try plane(0, 0, 1, 0))
        let segment: ExactPolytope = try flat.clipped(by: try plane(0, 1, 0, 0))
        let point: ExactPolytope = try segment.clipped(by: try plane(1, 0, 0, 0))
        let empty: ExactPolytope = try cube.clipped(by: try plane(1, 0, 0, -1))
        #expect(PolytopeMeshes.points(flat).count == 4)
        #expect(PolytopeMeshes.edges(flat) == [PolytopeEdge(0, 1), PolytopeEdge(0, 2), PolytopeEdge(1, 3),
                                               PolytopeEdge(2, 3)])
        #expect(PolytopeMeshes.points(segment) == [Vec3(0, 0, 0), Vec3(1, 0, 0)])
        #expect(PolytopeMeshes.edges(segment).isEmpty)
        #expect(PolytopeMeshes.points(point) == [Vec3(0, 0, 0)])
        #expect(PolytopeMeshes.edges(point).isEmpty)
        #expect(PolytopeMeshes.points(empty).isEmpty)
        #expect(PolytopeMeshes.edges(empty).isEmpty)
        refuses("a segment has no edges", words: "is not an edge of the polytope") {
            try PolytopeMeshes.edgeTubes(segment, edges: [PolytopeEdge(0, 1)], radius: 0.05, sides: 6)
        }
    }

    @Test func contactRegionOfTwoOctahedra() throws {
        let contact: PolytopeContact = PolytopeContact(try octahedron(0, 0), try octahedron(2, 2))
        #expect(contact.contactClass == .edge)
        #expect(PolytopeMeshes.points(contact.region) == [Vec3(0, 2, 0), Vec3(2, 0, 0)])
        #expect(PolytopeMeshes.edges(contact.region).isEmpty)
    }
}
