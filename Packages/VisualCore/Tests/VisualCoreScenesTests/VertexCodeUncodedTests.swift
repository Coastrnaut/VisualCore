// VertexCodeUncodedTests — feature R03-G06-05 T-R03G0605-045 (convergence round 3; T-R03G0605-042).
// VertexCode.uncoded: every uv.x becomes 0 and uv.y is kept bit-equal; positions, normals and indices are bit-equal;
// a mesh coded by `VertexCode.coded` (runs of codes 1, 5, 7 at scale 8) comes back with code 0 everywhere and its
// uv.y unchanged; an empty mesh stays empty. Pure CPU; explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// `VertexCode.uncoded(_:)`, the drawing of a part whose coding was refused.
@Suite struct VertexCodeUncodedTests {
    /// Checks that `uncoded` is `source` with uv.x 0 and everything else bit-equal.
    static func expectUncoded(_ uncoded: Mesh, of source: Mesh, label: String) {
        #expect(uncoded.positions == source.positions, "\(label)")
        #expect(uncoded.normals == source.normals, "\(label)")
        #expect(uncoded.indices == source.indices, "\(label)")
        #expect(uncoded.uvs.count == source.uvs.count, "\(label)")
        let count: Int = min(uncoded.uvs.count, source.uvs.count)
        for vertex in 0..<count {
            #expect(uncoded.uvs[vertex].x.bitPattern == Double(0).bitPattern, "\(label) vertex \(vertex)")
            #expect(uncoded.uvs[vertex].y.bitPattern == source.uvs[vertex].y.bitPattern, "\(label) vertex \(vertex)")
        }
    }

    @Test func uncodedZeroesUVXAndKeepsTheRest() {
        let meshes: [Mesh] = [Mesh.cube(), Mesh.plane(subdivisions: 3), Mesh.uvSphere(segments: 8, rings: 4)]
        var index: Int = 0
        for mesh in meshes {
            var hasNonZeroX: Bool = false
            for uv in mesh.uvs where uv.x != 0 {
                hasNonZeroX = true
            }
            #expect(hasNonZeroX, "mesh \(index) must carry a non-zero uv.x for the test to bite")
            Self.expectUncoded(VertexCode.uncoded(mesh), of: mesh, label: "mesh \(index)")
            index += 1
        }
    }

    @Test func codedMeshBecomesUncoded() throws {
        let cube: Mesh = Mesh.cube()
        let runs: [VertexCodeRun] = [VertexCodeRun(count: 4, code: 1), VertexCodeRun(count: 12, code: 5),
                                     VertexCodeRun(count: 8, code: 7)]
        let coded: Mesh = try VertexCode.coded(cube, runs: runs, scale: 8)
        let uncoded: Mesh = VertexCode.uncoded(coded)
        Self.expectUncoded(uncoded, of: coded, label: "coded cube")
        Self.expectUncoded(uncoded, of: cube, label: "source cube")
        for vertex in 0..<uncoded.uvs.count {
            #expect(VertexCode.code(uvx: uncoded.uvs[vertex].x, scale: 8) == 0, "vertex \(vertex)")
        }
    }

    @Test func uncodedIsIdempotent() {
        let sphere: Mesh = Mesh.uvSphere(segments: 6, rings: 3)
        let once: Mesh = VertexCode.uncoded(sphere)
        #expect(VertexCode.uncoded(once) == once)
    }

    @Test func emptyMeshStaysEmpty() {
        let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        let uncoded: Mesh = VertexCode.uncoded(empty)
        #expect(uncoded == empty)
        #expect(uncoded.uvs.isEmpty)
    }
}
