// PickShapeCodesTests — feature R03-G09-06 T-R03G0906-003 (agent A) (research D8, lift L1; contract
// specs/r03-g09-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). A coded test mesh (two
// shared unit cubes and a shared UV sphere, merged, coded 0 … 4 at scales 8, 16 and 32): `PickShape.codedBox` of one
// code and of a range is the box of the vertices of `VertexCode.triangles(of:codes:scale:)`, nil when no triangle is
// coded, non-finite vertices skipped as `VertexCode.bounds` does; `PickShape.codedMesh` keeps exactly those triangles
// with every vertex attribute unchanged, nil when none; a ray through a kept piece hits it and a ray through a dropped
// piece misses (`SceneTestGeometry` oracles, then the shared picker). Fixed inputs only, plain loops and explicit
// types (CI type-check rule).
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// The centres of the three pieces: cube A (code 0), cube B (codes 1 and 2), the sphere (codes 3 and 4).
private let cubeA: Vec3 = Vec3(-2, 0, 0)
private let cubeB: Vec3 = Vec3(2, 0, 0)
private let ball: Vec3 = Vec3(0, 3, 0)

/// Cube A (24 vertices, code 0), cube B (12 vertices code 1, then 12 code 2: three faces each) and a radius 0.5
/// sphere of 8 × 4 (45 vertices: 18 code 3, then 27 code 4; the triangles across the seam carry both codes).
/// Throws only on a broken fixture.
private func codedFixture(scale: Int) throws -> Mesh {
    let first: Mesh = Mesh.cube().translated(by: cubeA)
    let second: Mesh = Mesh.cube().translated(by: cubeB)
    let sphere: Mesh = Mesh.uvSphere(segments: 8, rings: 4, radius: 0.5).translated(by: ball)
    let merged: Mesh = try Mesh.merged([first, second, sphere])
    let runs: [VertexCodeRun] = [
        VertexCodeRun(count: 24, code: 0), VertexCodeRun(count: 12, code: 1), VertexCodeRun(count: 12, code: 2),
        VertexCodeRun(count: 18, code: 3), VertexCodeRun(count: sphere.positions.count - 18, code: 4),
    ]
    return try VertexCode.coded(merged, runs: runs, scale: scale)
}

/// The oracle box: every in-range, finite corner of the coded triangles folded with min and max.
private func oracleBox(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape? {
    var low: Vec3? = nil
    var high: Vec3? = nil
    for triangle in VertexCode.triangles(of: mesh, codes: codes, scale: scale) {
        for corner in 0..<3 {
            let vertex: Int = Int(mesh.indices[triangle * 3 + corner])
            guard vertex < mesh.positions.count else { continue }
            let point: Vec3 = mesh.positions[vertex]
            guard point.isFinite else { continue }
            guard let lo = low, let hi = high else {
                low = point
                high = point
                continue
            }
            low = Vec3(Swift.min(lo.x, point.x), Swift.min(lo.y, point.y), Swift.min(lo.z, point.z))
            high = Vec3(Swift.max(hi.x, point.x), Swift.max(hi.y, point.y), Swift.max(hi.z, point.z))
        }
    }
    guard let low, let high else { return nil }
    return .box(min: low, max: high)
}

/// The mesh of a `.mesh` shape, or nil for any other shape.
private func meshOf(_ shape: PickShape?) -> Mesh? {
    guard case .mesh(let mesh)? = shape else { return nil }
    return mesh
}

@Suite struct PickShapeCodesTests {
    private static let scales: [Int] = [8, 16, 32]
    private static let ranges: [ClosedRange<Int>] = [0...0, 1...1, 2...2, 3...3, 4...4, 1...2, 3...4, 0...4]

    @Test func codedBoxIsTheBoxOfTheCodedTriangles() throws {
        for scale in Self.scales {
            let mesh: Mesh = try codedFixture(scale: scale)
            for codes in Self.ranges {
                let shape: PickShape? = PickShape.codedBox(mesh, codes: codes, scale: scale)
                #expect(shape != nil, "scale \(scale) codes \(codes)")
                #expect(shape == oracleBox(mesh, codes: codes, scale: scale), "scale \(scale) codes \(codes)")
            }
            let lowA: Vec3 = cubeA - Vec3(0.5, 0.5, 0.5)
            let highA: Vec3 = cubeA + Vec3(0.5, 0.5, 0.5)
            #expect(PickShape.codedBox(mesh, codes: 0...0, scale: scale) == .box(min: lowA, max: highA))
            let lowB: Vec3 = cubeB - Vec3(0.5, 0.5, 0.5)
            let highB: Vec3 = cubeB + Vec3(0.5, 0.5, 0.5)
            #expect(PickShape.codedBox(mesh, codes: 1...2, scale: scale) == .box(min: lowB, max: highB))
        }
    }

    @Test func noCodedTriangleIsNil() throws {
        for scale in Self.scales {
            let mesh: Mesh = try codedFixture(scale: scale)
            #expect(PickShape.codedBox(mesh, codes: 5...7, scale: scale) == nil, "scale \(scale)")
            #expect(PickShape.codedMesh(mesh, codes: 5...7, scale: scale) == nil, "scale \(scale)")
        }
        let blank: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(PickShape.codedBox(blank, codes: 0...4, scale: 16) == nil)
        #expect(PickShape.codedMesh(blank, codes: 0...4, scale: 16) == nil)
    }

    @Test func nonFiniteVerticesAreSkippedAsTheBoundsDo() throws {
        for scale in Self.scales {
            var mesh: Mesh = try codedFixture(scale: scale)
            mesh.positions[0] = Vec3(Double.nan, 0, 0)
            mesh.positions[5] = Vec3(0, Double.infinity, 0)
            let shape: PickShape? = PickShape.codedBox(mesh, codes: 0...0, scale: scale)
            #expect(shape == oracleBox(mesh, codes: 0...0, scale: scale), "scale \(scale)")
            switch VertexCode.bounds(of: mesh, codes: 0...0, scale: scale) {
            case .empty:
                Issue.record("scale \(scale): cube A still has finite corners")
            case .box(let low, let high):
                #expect(shape == .box(min: low, max: high), "scale \(scale)")
            }
            var all: Mesh = mesh
            for vertex in 0..<24 { all.positions[vertex] = Vec3(0, 0, -Double.infinity) }
            #expect(PickShape.codedBox(all, codes: 0...0, scale: scale) == nil, "scale \(scale): no finite corner")
        }
    }

    @Test func codedMeshKeepsExactlyTheCodedTriangles() throws {
        for scale in Self.scales {
            let mesh: Mesh = try codedFixture(scale: scale)
            for codes in Self.ranges {
                let triangles: [Int] = VertexCode.triangles(of: mesh, codes: codes, scale: scale)
                guard let kept = meshOf(PickShape.codedMesh(mesh, codes: codes, scale: scale)) else {
                    Issue.record("scale \(scale) codes \(codes): no mesh")
                    continue
                }
                var expected: [UInt32] = []
                for triangle in triangles {
                    for corner in 0..<3 { expected.append(mesh.indices[triangle * 3 + corner]) }
                }
                #expect(kept.indices == expected, "scale \(scale) codes \(codes)")
                #expect(kept.positions == mesh.positions, "scale \(scale) codes \(codes)")
                #expect(kept.normals == mesh.normals, "scale \(scale) codes \(codes)")
                #expect(kept.uvs == mesh.uvs, "scale \(scale) codes \(codes)")
            }
            let cubeTriangles: Int = 12
            #expect(meshOf(PickShape.codedMesh(mesh, codes: 0...0, scale: scale))?.indices.count == cubeTriangles * 3)
            #expect(meshOf(PickShape.codedMesh(mesh, codes: 1...1, scale: scale))?.indices.count == 6 * 3)
        }
    }

    @Test func aRayThroughAKeptPieceHitsAndThroughADroppedPieceMisses() throws {
        let down: Vec3 = Vec3(0, 0, -1)
        let aboveA: Vec3 = cubeA + Vec3(0, 0, 5)
        let aboveB: Vec3 = cubeB + Vec3(0, 0, 5)
        let aboveBall: Vec3 = ball + Vec3(0, 0, 5)
        for scale in Self.scales {
            let mesh: Mesh = try codedFixture(scale: scale)
            let pieceA: PickShape? = PickShape.codedMesh(mesh, codes: 0...0, scale: scale)
            let pieceB: PickShape? = PickShape.codedMesh(mesh, codes: 1...2, scale: scale)
            let meshA: Mesh = try #require(meshOf(pieceA))
            let meshB: Mesh = try #require(meshOf(pieceB))
            let entryA: Double? = SceneTestGeometry.triangleEntry(aboveA, down, mesh: meshA)
            #expect(entryA.map { abs($0 - 4.5) < 1e-9 } == true, "scale \(scale)")
            #expect(SceneTestGeometry.triangleEntry(aboveB, down, mesh: meshA) == nil, "scale \(scale)")
            #expect(SceneTestGeometry.triangleEntry(aboveBall, down, mesh: meshA) == nil, "scale \(scale)")
            #expect(SceneTestGeometry.triangleEntry(aboveB, down, mesh: meshB) != nil, "scale \(scale)")
            #expect(SceneTestGeometry.triangleEntry(aboveA, down, mesh: meshB) == nil, "scale \(scale)")
            guard case .box(let lowA, let highA)? = PickShape.codedBox(mesh, codes: 0...0, scale: scale) else {
                Issue.record("scale \(scale): no box")
                continue
            }
            #expect(SceneTestGeometry.rayHitsBox(aboveA, down, lowA, highA), "scale \(scale)")
            #expect(!SceneTestGeometry.rayHitsBox(aboveB, down, lowA, highA), "scale \(scale)")

            let pickables: [Pickable] = [
                Pickable(id: 0, shape: try #require(pieceA)), Pickable(id: 1, shape: try #require(pieceB)),
            ]
            let rayA: Ray3 = try #require(Ray3(origin: aboveA, direction: down))
            let rayB: Ray3 = try #require(Ray3(origin: aboveB, direction: down))
            let rayBall: Ray3 = try #require(Ray3(origin: aboveBall, direction: down))
            #expect(try ScenePicker.pick(ray: rayA, among: pickables)?.id == 0, "scale \(scale)")
            #expect(try ScenePicker.pick(ray: rayB, among: pickables)?.id == 1, "scale \(scale)")
            #expect(try ScenePicker.pick(ray: rayBall, among: pickables) == nil, "scale \(scale): sphere dropped")
        }
    }
}
