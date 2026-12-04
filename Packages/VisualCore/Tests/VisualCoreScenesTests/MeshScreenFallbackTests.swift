// MeshScreenFallbackTests — feature R03-G03-06 (FR-R03G0306-002; plan.md §Implementation decisions). The shared
// screen fallback for mesh pickables, `ScenePicker.nearestProjectedMesh`, from a fixed camera (eye (0, 0, 8) looking
// at the origin, 40° field of view, 256 × 256 points): a touch inside a projected triangle reads distance 0 and the
// world point under it; a near miss reads its edge distance and the nearest edge point; the nearer of two meshes
// wins, equal distances go to the lower id, a mesh beyond the radius or refused by `eligible` takes no part, other
// shapes are ignored, a triangle with a vertex behind the camera is skipped and non-finite input gives nil. Fixed
// inputs, plain loops and explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct MeshScreenFallbackTests {
    static let viewport: Vec2 = Vec2(256, 256)

    private func viewProjection() -> Mat4 {
        let projection: Mat4 = Mat4.perspective(fovY: 40 * Double.pi / 180, aspect: 1, near: 0.5, far: 60)
        let view: Mat4 = Mat4.lookAt(eye: Vec3(0, 0, 8), target: Vec3(0, 0, 0), up: Vec3(0, 1, 0))
        return projection * view
    }

    private func screen(_ world: Vec3) throws -> Vec2 {
        let projected = try #require(ScreenProjection.project(world, viewProjection: viewProjection(),
                                                              viewport: Self.viewport))
        return projected.point
    }

    /// A square of half-size `half` in the plane z = `z`, centred at (`x`, `y`), as two triangles.
    private func square(x: Double, y: Double, z: Double = 0, half: Double = 0.5) -> Mesh {
        let positions: [Vec3] = [Vec3(x - half, y - half, z), Vec3(x + half, y - half, z),
                                 Vec3(x + half, y + half, z), Vec3(x - half, y + half, z)]
        let normals: [Vec3] = [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)]
        let uvs: [Vec2] = [Vec2(0, 0), Vec2(1, 0), Vec2(1, 1), Vec2(0, 1)]
        return Mesh(positions: positions, normals: normals, uvs: uvs, indices: [0, 1, 2, 0, 2, 3])
    }

    private func hit(_ touch: Vec2, _ pickables: [Pickable], radius: Double = 22,
                     eligible: (Int) -> Bool = { (_: Int) -> Bool in true }) -> ScenePicker.MeshScreenHit? {
        ScenePicker.nearestProjectedMesh(touch: touch, viewport: Self.viewport, viewProjection: viewProjection(),
                                         among: pickables, radius: radius, eligible: eligible)
    }

    @Test func insideATriangleReadsZeroAndTheWorldPointUnderTheTouch() throws {
        let pickables: [Pickable] = [Pickable(id: 7, shape: .mesh(square(x: 0, y: 0)))]
        let world: Vec3 = Vec3(0.2, -0.1, 0)
        let found: ScenePicker.MeshScreenHit = try #require(hit(try screen(world), pickables))
        #expect(found.id == 7)
        #expect(found.screenDistance == 0)
        #expect((found.point - world).length <= 1e-9, "point \(found.point)")
    }

    @Test func aNearMissReadsItsEdgeDistanceAndTheNearestEdgePoint() throws {
        let pickables: [Pickable] = [Pickable(id: 3, shape: .mesh(square(x: 0, y: 0)))]
        let edge: Vec2 = try screen(Vec3(0.5, 0, 0))
        let touch: Vec2 = Vec2(edge.x + 10, edge.y)
        let found: ScenePicker.MeshScreenHit = try #require(hit(touch, pickables))
        #expect(found.id == 3)
        #expect(abs(found.screenDistance - 10) <= 1e-6, "distance \(found.screenDistance)")
        #expect(abs(found.point.x - 0.5) <= 1e-9 && abs(found.point.y) <= 1e-6, "point \(found.point)")
        #expect(hit(Vec2(edge.x + 30, edge.y), pickables) == nil, "30 points out is beyond the 22-point radius")
        #expect(hit(Vec2(edge.x + 30, edge.y), pickables, radius: 31)?.id == 3)
    }

    @Test func theNearerMeshWinsAndEqualDistancesGoToTheLowerID() throws {
        let left: Mesh = square(x: -1, y: 0)
        let right: Mesh = square(x: 1, y: 0)
        let a: Vec2 = try screen(Vec3(-0.5, 0, 0))
        let b: Vec2 = try screen(Vec3(0.5, 0, 0))
        let middle: Vec2 = Vec2((a.x + b.x) / 2, a.y)
        let both: [Pickable] = [Pickable(id: 9, shape: .mesh(right)), Pickable(id: 4, shape: .mesh(left))]
        #expect(hit(middle, both, radius: 200)?.id == 4, "a tie goes to the lower id")
        let reversed: [Pickable] = [Pickable(id: 4, shape: .mesh(left)), Pickable(id: 9, shape: .mesh(right))]
        #expect(hit(middle, reversed, radius: 200)?.id == 4, "order does not matter")
        #expect(hit(Vec2(middle.x + 3, middle.y), both, radius: 200)?.id == 9, "the nearer mesh wins")
        #expect(hit(middle, both, radius: 200, eligible: { (id: Int) -> Bool in id != 4 })?.id == 9,
                "a refused mesh takes no part")
    }

    @Test func otherShapesBehindTheCameraAndNonFiniteInputTakeNoPart() throws {
        let sphere: Pickable = Pickable(id: 1, shape: .sphere(center: Vec3(0, 0, 0), radius: 0.5))
        let centre: Vec2 = try screen(Vec3(0, 0, 0))
        #expect(hit(centre, [sphere]) == nil, "only meshes take part")
        let behind: Mesh = Mesh(positions: [Vec3(-0.5, -0.5, 0), Vec3(0.5, -0.5, 0), Vec3(0, 0.5, 12)],
                                normals: [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)],
                                uvs: [Vec2(0, 0), Vec2(1, 0), Vec2(0, 1)], indices: [0, 1, 2])
        #expect(hit(centre, [Pickable(id: 2, shape: .mesh(behind))], radius: 500) == nil,
                "a triangle with a vertex behind the camera is skipped")
        let plain: [Pickable] = [Pickable(id: 5, shape: .mesh(square(x: 0, y: 0)))]
        let nan: Double = Double.nan
        #expect(hit(Vec2(nan, 10), plain) == nil)
        #expect(hit(centre, plain, radius: Double.infinity) == nil)
        #expect(hit(centre, plain, radius: -1) == nil)
        let empty: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        #expect(hit(centre, [Pickable(id: 6, shape: .mesh(empty))]) == nil)
    }
}
