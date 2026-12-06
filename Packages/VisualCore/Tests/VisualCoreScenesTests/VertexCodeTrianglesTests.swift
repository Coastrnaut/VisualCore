// VertexCodeTrianglesTests — feature R03-G07-06 T-R03G0706-003 (agent A) (research D8, lift L9; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). A coded test mesh of
// five one-code triangles (codes 0 … 4), one triangle spanning codes 0, 1 and 2 and one with a vertex index past the
// uvs, coded at scales 16 and 32: ranges of one code and of several codes give exactly the triangles whose three
// vertices lie inside, ascending; a range no vertex holds gives an empty result; and the selection equals a plain
// decode of every corner. Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// Fifteen vertices in five runs of three (codes 0 … 4); triangles 0 … 4 use their own run, triangle 5 joins the
/// first vertex of runs 0, 1 and 2, triangle 6 names vertex 99 (past the uvs). Throws only on a broken fixture.
private func codedFixture(scale: Int) throws -> Mesh {
    var positions: [Vec3] = []
    var normals: [Vec3] = []
    var uvs: [Vec2] = []
    for vertex in 0..<15 {
        positions.append(Vec3(Double(vertex), 0, 0))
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

@Suite struct VertexCodeTrianglesTests {
    @Test func oneCodeRanges() throws {
        for scale in [16, 32] {
            let mesh: Mesh = try codedFixture(scale: scale)
            #expect(VertexCode.triangles(of: mesh, codes: 0...0, scale: scale) == [0])
            #expect(VertexCode.triangles(of: mesh, codes: 2...2, scale: scale) == [2])
            #expect(VertexCode.triangles(of: mesh, codes: 4...4, scale: scale) == [4])
        }
    }

    @Test func severalCodeRanges() throws {
        for scale in [16, 32] {
            let mesh: Mesh = try codedFixture(scale: scale)
            #expect(VertexCode.triangles(of: mesh, codes: 1...3, scale: scale) == [1, 2, 3])
            #expect(VertexCode.triangles(of: mesh, codes: 0...2, scale: scale) == [0, 1, 2, 5])
            #expect(VertexCode.triangles(of: mesh, codes: 0...4, scale: scale) == [0, 1, 2, 3, 4, 5])
            #expect(VertexCode.triangles(of: mesh, codes: 0...(scale - 1), scale: scale) == [0, 1, 2, 3, 4, 5])
            #expect(VertexCode.triangles(of: mesh, codes: -10...100, scale: scale) == [0, 1, 2, 3, 4, 5])
        }
    }

    @Test func emptyResults() throws {
        for scale in [16, 32] {
            let mesh: Mesh = try codedFixture(scale: scale)
            #expect(VertexCode.triangles(of: mesh, codes: 5...9, scale: scale).isEmpty)
            #expect(VertexCode.triangles(of: mesh, codes: -3 ... -1, scale: scale).isEmpty)
        }
        let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(VertexCode.triangles(of: empty, codes: 0...4, scale: 16).isEmpty)
    }

    @Test func theScaleDecidesTheDecode() throws {
        // Coded at 32, read at 16: uv.x = c ÷ 32 decodes to round(c ÷ 2) (half away from zero): 0, 1, 1, 2, 2.
        let mesh: Mesh = try codedFixture(scale: 32)
        #expect(VertexCode.triangles(of: mesh, codes: 1...1, scale: 16) == [1, 2])
        #expect(VertexCode.triangles(of: mesh, codes: 2...2, scale: 16) == [3, 4])
    }

    @Test func equalsAPlainDecode() throws {
        for scale in [16, 32] {
            let mesh: Mesh = try codedFixture(scale: scale)
            for low in 0...4 {
                for high in low...4 {
                    var expected: [Int] = []
                    for triangle in 0..<mesh.triangleCount {
                        var inside: Bool = true
                        for corner in 0..<3 {
                            let vertex: Int = Int(mesh.indices[triangle * 3 + corner])
                            if vertex >= mesh.uvs.count {
                                inside = false
                            } else {
                                let code: Int = VertexCode.code(uvx: mesh.uvs[vertex].x, scale: scale)
                                if code < low || code > high { inside = false }
                            }
                        }
                        if inside { expected.append(triangle) }
                    }
                    #expect(VertexCode.triangles(of: mesh, codes: low...high, scale: scale) == expected)
                }
            }
        }
    }
}
