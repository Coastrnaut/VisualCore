// PickableSlicesTests — feature R03-G17-06 T-R03G1706-005 (contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md §L2, §L4). Three merged unit cubes cut into equal
// slices and into coded pieces: ids, triangle shares, order and refusals, and a ray that picks its own piece through
// the shared picker. Fixed inputs only, plain loops and explicit types (CI type-check rule).
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct PickableSlicesTests {
    /// The centres of the three cubes, 3 apart on x.
    private static let centres: [Vec3] = [Vec3(-3, 0, 0), Vec3(0, 0, 0), Vec3(3, 0, 0)]

    /// The three unit cubes in one mesh: 12 triangles each.
    private func row() throws -> Mesh {
        var cubes: [Mesh] = []
        for centre in Self.centres { cubes.append(Mesh.cube().translated(by: centre)) }
        return try Mesh.merged(cubes)
    }

    /// The mesh of a `.mesh` pickable; any other shape is a failure.
    private func mesh(of pickable: Pickable) throws -> Mesh {
        guard case .mesh(let mesh) = pickable.shape else {
            Issue.record("pickable \(pickable.id) is no mesh")
            throw MeshError.invalidInput("no mesh")
        }
        return mesh
    }

    @Test func mergedBoxesCutIntoEqualSlices() throws {
        let part: Mesh = try row()
        #expect(part.indices.count == 108, "three cubes of 12 triangles")
        let pieces: [Pickable] = Pickable.slices(of: part, count: 3, firstID: 40)
        #expect(pieces.map(\.id) == [40, 41, 42])
        var joined: [UInt32] = []
        for piece in pieces {
            let mesh: Mesh = try mesh(of: piece)
            #expect(mesh.indices.count == 36, "id \(piece.id): a third of the triangles")
            #expect(mesh.positions == part.positions, "id \(piece.id): the vertices are the part's")
            joined += mesh.indices
        }
        #expect(joined == part.indices, "every triangle once and in order")
        let whole: [Pickable] = Pickable.slices(of: part, count: 1, firstID: 7)
        #expect(whole.map(\.id) == [7])
        let first: Pickable = try #require(whole.first)
        #expect(try mesh(of: first) == part, "count 1 is the whole mesh")
    }

    @Test func unevenOrEmptyInputGivesNoSlice() throws {
        let part: Mesh = try row()
        for count in [0, -1, 5, 37] {
            #expect(Pickable.slices(of: part, count: count, firstID: 0).isEmpty, "count \(count) of 36 triangles")
        }
        let blank: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(Pickable.slices(of: blank, count: 1, firstID: 0).isEmpty, "an empty mesh")
        var broken: Mesh = part
        broken.indices.removeLast()
        #expect(Pickable.slices(of: broken, count: 1, firstID: 0).isEmpty, "107 indices are no whole triangles")
    }

    @Test func aRayPicksItsSlice() throws {
        let pieces: [Pickable] = Pickable.slices(of: try row(), count: 3, firstID: 500)
        try #require(pieces.count == 3)
        for (index, centre) in Self.centres.enumerated() {
            let ray: Ray3 = try #require(Ray3(origin: centre + Vec3(0.1, 0.2, 5), direction: Vec3(0, 0, -1)))
            let picked: PickResult? = try ScenePicker.pick(ray: ray, among: pieces)
            #expect(picked?.id == 500 + index, "the ray at cube \(index)")
        }
    }

    @Test func codedPiecesTakeTheirCodes() throws {
        let runs: [VertexCodeRun] = [VertexCodeRun(count: 24, code: 0), VertexCodeRun(count: 24, code: 1),
                                     VertexCodeRun(count: 24, code: 3)]
        let part: Mesh = try VertexCode.coded(try row(), runs: runs, scale: 16)
        let pieces: [Pickable] = Pickable.coded(part, count: 4, scale: 16, firstID: 100)
        #expect(pieces.map(\.id) == [100, 101, 103], "code 2 has no triangle")
        for (index, piece) in pieces.enumerated() {
            let kept: Mesh = try mesh(of: piece)
            let expected: [UInt32] = Array(part.indices[(index * 36)..<((index + 1) * 36)])
            #expect(kept.indices == expected, "id \(piece.id): the triangles of cube \(index)")
        }
        let firstTwo: [Pickable] = Pickable.coded(part, count: 2, scale: 16, firstID: 100)
        #expect(firstTwo.map(\.id) == [100, 101], "codes from `count` on are left out")
        for count in [0, -3] {
            #expect(Pickable.coded(part, count: count, scale: 16, firstID: 100).isEmpty, "count \(count)")
        }
    }
}
