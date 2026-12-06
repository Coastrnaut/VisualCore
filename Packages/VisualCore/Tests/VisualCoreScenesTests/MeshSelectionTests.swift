// MeshSelectionTests — feature R03-G06-05 T-R03G0605-033/034 (convergence round 1). Mesh.subMesh keeps every vertex
// attribute and the chosen triangles' indices in the given order (an empty list keeps none); Mesh.screenQuad has the
// four corners (±1, ±1, 0) and six indices; ProjectedCoverage.meanColour averages the decoded colour of the set cells
// and counts them, giving zero and 0 for an empty mask. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

/// The identity-like decode table: entry i is i ÷ 255.
private func linearDecode() -> [Double] {
    var table: [Double] = []
    table.reserveCapacity(256)
    for i in 0..<256 {
        table.append(Double(i) / 255)
    }
    return table
}

/// Mesh.subMesh, Mesh.screenQuad and ProjectedCoverage.meanColour.
@Suite struct MeshSelectionTests {
    @Test func subMeshKeepsAttributesAndChosenTrianglesInOrder() {
        let mesh: Mesh = Mesh.cube()
        let chosen: [Int] = [5, 0, 3]
        let sub: Mesh = mesh.subMesh(triangles: chosen)
        #expect(sub.positions == mesh.positions)
        #expect(sub.normals == mesh.normals)
        #expect(sub.uvs == mesh.uvs)
        var expected: [UInt32] = []
        for t in chosen {
            expected.append(mesh.indices[t * 3])
            expected.append(mesh.indices[t * 3 + 1])
            expected.append(mesh.indices[t * 3 + 2])
        }
        #expect(sub.indices == expected)
        #expect(sub.triangleCount == 3)
    }

    @Test func emptySelectionKeepsNoIndices() {
        let mesh: Mesh = Mesh.cube()
        let none: [Int] = []
        let sub: Mesh = mesh.subMesh(triangles: none)
        #expect(sub.indices.isEmpty)
        #expect(sub.positions == mesh.positions)
    }

    @Test func screenQuadSpansNormalisedDeviceCoordinates() {
        let quad: Mesh = Mesh.screenQuad
        #expect(quad.positions.count == 4)
        #expect(quad.indices.count == 6)
        let corners: [Vec3] = [Vec3(-1, -1, 0), Vec3(1, -1, 0), Vec3(-1, 1, 0), Vec3(1, 1, 0)]
        for corner in corners {
            #expect(quad.positions.contains(corner), "corner \(corner)")
        }
        for index in quad.indices {
            #expect(Int(index) < quad.positions.count)
        }
    }

    @Test func meanColourAveragesTheSetCells() {
        let mask: ProjectedCoverage = ProjectedCoverage(size: 2, cells: [true, false, false, true])
        let rgba: [UInt8] = [
            255, 0, 51, 255,
            9, 9, 9, 255,
            7, 7, 7, 255,
            51, 102, 153, 255,
        ]
        let result: (mean: SIMD3<Double>, pixels: Int) = mask.meanColour(rgba: rgba, decode: linearDecode())
        #expect(result.pixels == 2)
        let expected: SIMD3<Double> = SIMD3<Double>((255.0 / 255 + 51.0 / 255) / 2, (0.0 + 102.0 / 255) / 2,
                                                    (51.0 / 255 + 153.0 / 255) / 2)
        for channel in 0..<3 {
            #expect(abs(result.mean[channel] - expected[channel]) <= 1e-12, "channel \(channel)")
        }
    }

    @Test func emptyMaskGivesZero() {
        let mask: ProjectedCoverage = ProjectedCoverage(size: 2, cells: [false, false, false, false])
        let rgba: [UInt8] = [UInt8](repeating: 200, count: 16)
        let result: (mean: SIMD3<Double>, pixels: Int) = mask.meanColour(rgba: rgba, decode: linearDecode())
        #expect(result.pixels == 0)
        #expect(result.mean == SIMD3<Double>.zero)
    }
}
