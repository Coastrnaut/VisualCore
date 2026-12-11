// VertexCodeBoundsTests — feature R03-G08-06 T-R03G0806-003 (agent A) (research D8, lift M5; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). A coded test mesh with
// codes 0 … 4 (five one-code triangles, one triangle spanning codes 0, 1 and 2, one with a vertex index past the
// uvs) at scales 16 and 32: the box of one code and of a range equals the box of the vertices of
// `VertexCode.triangles(of:codes:scale:)`, built here as Bessel Fountain Picking's `codedPoints` + `box` did; `.empty`
// for an empty result; a non-finite vertex is skipped. Fixed inputs only, plain loops and explicit types (CI
// type-check rule).
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// Fifteen vertices in five runs of three (codes 0 … 4) at distinct positions; triangles 0 … 4 use their own run,
/// triangle 5 joins the first vertex of runs 0, 1 and 2, triangle 6 names vertex 99. Throws only on a broken fixture.
private func boundsFixture(scale: Int) throws -> Mesh {
    var positions: [Vec3] = []
    var normals: [Vec3] = []
    var uvs: [Vec2] = []
    for vertex in 0..<15 {
        let value: Double = Double(vertex)
        positions.append(Vec3(value, 0.5 * value - 3, Double(vertex % 3) - 1))
        normals.append(Vec3(0, 0, 1))
        uvs.append(Vec2(0, 0.5))
    }
    var indices: [UInt32] = []
    for triangle in 0..<5 {
        let first: UInt32 = UInt32(triangle * 3)
        indices += [first, first + 1, first + 2]
    }
    indices += [0, 3, 6]
    indices += [0, 1, 99]
    let mesh: Mesh = Mesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
    var runs: [VertexCodeRun] = []
    for code in 0..<5 { runs.append(VertexCodeRun(count: 3, code: code)) }
    return try VertexCode.coded(mesh, runs: runs, scale: scale)
}

/// The oracle: Bessel Fountain Picking's `codedPoints` then `box`, as an explicit `MeshBounds`.
private func oracleBounds(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> MeshBounds {
    var points: [Vec3] = []
    for triangle in VertexCode.triangles(of: mesh, codes: codes, scale: scale) {
        for corner in 0..<3 {
            let slot: Int = triangle * 3 + corner
            guard slot >= 0, slot < mesh.indices.count else { continue }
            let vertex: Int = Int(mesh.indices[slot])
            if vertex < mesh.positions.count { points.append(mesh.positions[vertex]) }
        }
    }
    var low: Vec3? = nil
    var high: Vec3? = nil
    for point in points where point.isFinite {
        guard let lo = low, let hi = high else {
            low = point
            high = point
            continue
        }
        low = Vec3(Swift.min(lo.x, point.x), Swift.min(lo.y, point.y), Swift.min(lo.z, point.z))
        high = Vec3(Swift.max(hi.x, point.x), Swift.max(hi.y, point.y), Swift.max(hi.z, point.z))
    }
    guard let low, let high else { return .empty }
    return .box(min: low, max: high)
}

@Suite struct VertexCodeBoundsTests {
    private static let ranges: [ClosedRange<Int>] = [0...0, 2...2, 4...4, 1...3, 0...2, 0...4]

    @Test func oneCodeAndRangesEqualTheBoxOfTheCodedTriangles() throws {
        for scale in [16, 32] {
            let mesh: Mesh = try boundsFixture(scale: scale)
            for codes in Self.ranges {
                let bounds: MeshBounds = VertexCode.bounds(of: mesh, codes: codes, scale: scale)
                #expect(bounds == oracleBounds(mesh, codes: codes, scale: scale), "scale \(scale) codes \(codes)")
                #expect(bounds != .empty, "scale \(scale) codes \(codes)")
            }
        }
    }

    @Test func oneCodeIsTheBoxOfItsRun() throws {
        let mesh: Mesh = try boundsFixture(scale: 16)
        let bounds: MeshBounds = VertexCode.bounds(of: mesh, codes: 2...2, scale: 16)
        #expect(bounds == .box(min: Vec3(6, 0, -1), max: Vec3(8, 1, 1)))
    }

    @Test func anEmptyResultIsEmpty() throws {
        for scale in [16, 32] {
            let mesh: Mesh = try boundsFixture(scale: scale)
            #expect(VertexCode.bounds(of: mesh, codes: 5...9, scale: scale) == .empty)
        }
        let blank: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(VertexCode.bounds(of: blank, codes: 0...4, scale: 16) == .empty)
    }

    @Test func aNonFiniteVertexIsSkipped() throws {
        for scale in [16, 32] {
            var mesh: Mesh = try boundsFixture(scale: scale)
            mesh.positions[7] = Vec3(Double.nan, 0, 0)
            let bounds: MeshBounds = VertexCode.bounds(of: mesh, codes: 2...2, scale: scale)
            #expect(bounds == oracleBounds(mesh, codes: 2...2, scale: scale))
            #expect(bounds == .box(min: Vec3(6, 0, -1), max: Vec3(8, 1, 1)), "vertex 7 skipped")
            var all: Mesh = mesh
            all.positions[6] = Vec3(0, Double.infinity, 0)
            all.positions[8] = Vec3(0, 0, -Double.infinity)
            #expect(VertexCode.bounds(of: all, codes: 2...2, scale: scale) == .empty, "no finite corner")
        }
    }
}
