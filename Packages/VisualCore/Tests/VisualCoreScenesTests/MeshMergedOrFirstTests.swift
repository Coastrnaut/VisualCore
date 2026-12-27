// MeshMergedOrFirstTests — feature R03-G17-06 T-R03G1706-005 (contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md §L4). Nil for no mesh, the same mesh for one, the
// merge for more, and the first mesh when the merge is refused. Fixed inputs only.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct MeshMergedOrFirstTests {
    private let left: Mesh = Mesh.cube().translated(by: Vec3(-2, 0, 0))
    private let right: Mesh = Mesh.cube().translated(by: Vec3(2, 0, 0))

    @Test func mergedOrFirstTakesNoneOneAndMore() throws {
        #expect(Mesh.mergedOrFirst([]) == nil)
        #expect(Mesh.mergedOrFirst([left]) == left)
        let both: Mesh = try #require(Mesh.mergedOrFirst([left, right]))
        #expect(both == (try Mesh.merged([left, right])))
        #expect(both.positions == left.positions + right.positions, "both cubes in order")
        #expect(both.indices.count == left.indices.count + right.indices.count)
    }

    @Test func aRefusedMergeGivesTheFirst() {
        var broken: Mesh = right
        broken.normals.removeLast()
        #expect(throws: MeshError.self) { try Mesh.merged([left, broken]) }
        #expect(Mesh.mergedOrFirst([left, broken]) == left)
    }
}
