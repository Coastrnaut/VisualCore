// ProjectedCoverageTests.swift — feature R03-G03-04 T-R03G0304-003 (agent A) (FR-R03G0304-012; SC-R03G0304-006;
// research D6, D8; contracts/scene.md §ProjectedCoverage). Host tests of the shared still coverage mask:
//   - a hand-computed 8 × 8 mask of one half-screen triangle under the identity view-projection (edges included,
//     rows top down); both windings give the same mask;
//   - a triangle with a vertex at clip w ≤ 0 and a degenerate triangle are skipped;
//   - two meshes give the union of their single masks;
//   - dilation and erosion of a single cell, at the border and of the full mask; radius 1 equals the stills' 3 × 3
//     `morph` (kept here as the reference) on pseudo-random masks;
//   - ratios on hand masks, including drawn 1 for an empty mask and stray 0 when no cell lies outside;
//   - R03-G24-04 T-R03G2404-005 (contracts/lift.md L6): the nearest mesh and triangle per pixel, against the mask, by
//     depth, on a tie, by triangle, behind the eye and beyond the far plane.
// Explicit types, plain loops; every test runs in milliseconds.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// A one-triangle mesh with the given positions (normals and UVs are irrelevant to coverage).
private func triangle(_ a: Vec3, _ b: Vec3, _ c: Vec3) -> Mesh {
    let positions: [Vec3] = [a, b, c]
    let normals: [Vec3] = [Vec3(0, 0, 1), Vec3(0, 0, 1), Vec3(0, 0, 1)]
    let uvs: [Vec2] = [Vec2(0, 0), Vec2(1, 0), Vec2(0, 1)]
    let indices: [UInt32] = [0, 1, 2]
    return Mesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
}

/// A mask of `size` × `size` with exactly the listed (x, y) cells set.
private func cellsMask(_ size: Int, _ set: [(Int, Int)]) -> ProjectedCoverage {
    var cells: [Bool] = [Bool](repeating: false, count: size * size)
    for (x, y) in set { cells[y * size + x] = true }
    return ProjectedCoverage(size: size, cells: cells)
}

/// The stills' original 3 × 3 morphology: eroded (`all` true, outside counts as unset) or dilated (`all` false,
/// outside ignored). The reference the shared radius-1 operations must equal.
private func referenceMorph(_ mask: [Bool], size: Int, all: Bool) -> [Bool] {
    var out: [Bool] = [Bool](repeating: false, count: size * size)
    for y in 0..<size {
        for x in 0..<size {
            var result: Bool = all
            for dy in -1...1 {
                for dx in -1...1 {
                    let nx: Int = x + dx
                    let ny: Int = y + dy
                    let inBounds: Bool = nx >= 0 && nx < size && ny >= 0 && ny < size
                    let set: Bool = inBounds && mask[ny * size + nx]
                    if all, !set { result = false }
                    if !all, set { result = true }
                }
            }
            out[y * size + x] = result
        }
    }
    return out
}

#if DEBUG || VISUALCORE_AUTOMATION
/// One mesh of the triangles of `parts`, in order.
private func joined(_ parts: [Mesh]) -> Mesh {
    var positions: [Vec3] = []
    var normals: [Vec3] = []
    var uvs: [Vec2] = []
    var indices: [UInt32] = []
    for part in parts {
        let base: UInt32 = UInt32(positions.count)
        positions += part.positions
        normals += part.normals
        uvs += part.uvs
        for index in part.indices { indices.append(base + index) }
    }
    return Mesh(positions: positions, normals: normals, uvs: uvs, indices: indices)
}
#endif

@Suite struct ProjectedCoverageTests {
    /// The lower-left half triangle (-1, -1), (1, -1), (-1, 1) at z 0.
    static let half: Mesh = triangle(Vec3(-1, -1, 0), Vec3(1, -1, 0), Vec3(-1, 1, 0))

    @Test func handComputedTriangleMask() {
        // In pixels the triangle is (0, 0), (8, 0), (0, 8): centre (i + 0.5, j + 0.5) is inside when i + j ≤ 7, the
        // hypotenuse centres (i + j = 7) included. Projection row j lands at stored row 7 − j, so stored row r holds
        // the cells x = 0 … r.
        let mask: ProjectedCoverage = ProjectedCoverage.mask([Self.half], viewProjection: .identity, size: 8)
        var expected: [Bool] = [Bool](repeating: false, count: 64)
        for r in 0..<8 {
            for x in 0...r { expected[r * 8 + x] = true }
        }
        #expect(mask.size == 8)
        #expect(mask.cells == expected)
        #expect(mask.count == 36)
        #expect(mask[x: 0, y: 0])
        #expect(!mask[x: 1, y: 0])
        #expect(mask[x: 7, y: 7])
        #expect(mask[x: 3, y: 3])
        #expect(!mask[x: 4, y: 3])
        #expect(!mask[x: -1, y: 0])
        #expect(!mask[x: 0, y: 8])
    }

    @Test func bothWindingsGiveTheSameMask() {
        let reversed: Mesh = triangle(Vec3(-1, -1, 0), Vec3(-1, 1, 0), Vec3(1, -1, 0))
        let forward: ProjectedCoverage = ProjectedCoverage.mask([Self.half], viewProjection: .identity, size: 8)
        let backward: ProjectedCoverage = ProjectedCoverage.mask([reversed], viewProjection: .identity, size: 8)
        #expect(forward == backward)
        #expect(backward.count == 36)
    }

    @Test func triangleBehindTheEyeIsSkipped() {
        // w = z: x, y and z pass through, so z 1 reads as the identity and z ≤ 0 puts a vertex at or behind the eye.
        let wFromZ: Mat4 = Mat4(Vec4(1, 0, 0, 0), Vec4(0, 1, 0, 0), Vec4(0, 0, 1, 1), Vec4(0, 0, 0, 0))
        let front: Mesh = triangle(Vec3(-1, -1, 1), Vec3(1, -1, 1), Vec3(-1, 1, 1))
        let atEye: Mesh = triangle(Vec3(-1, -1, 1), Vec3(1, -1, 1), Vec3(-1, 1, 0))
        let behind: Mesh = triangle(Vec3(-1, -1, 1), Vec3(1, -1, -1), Vec3(-1, 1, 1))
        let reference: ProjectedCoverage = ProjectedCoverage.mask([Self.half], viewProjection: .identity, size: 8)
        #expect(ProjectedCoverage.mask([front], viewProjection: wFromZ, size: 8) == reference)
        #expect(ProjectedCoverage.mask([atEye], viewProjection: wFromZ, size: 8).count == 0)
        #expect(ProjectedCoverage.mask([behind], viewProjection: wFromZ, size: 8).count == 0)
        #expect(ProjectedCoverage.mask([atEye, front], viewProjection: wFromZ, size: 8) == reference)
    }

    @Test func degenerateTriangleIsSkipped() {
        let line: Mesh = triangle(Vec3(-1, -1, 0), Vec3(0, 0, 0), Vec3(1, 1, 0))
        #expect(ProjectedCoverage.mask([line], viewProjection: .identity, size: 8).count == 0)
        #expect(ProjectedCoverage.mask([], viewProjection: .identity, size: 8).count == 0)
    }

    @Test func twoMeshesGiveTheUnion() {
        let upper: Mesh = triangle(Vec3(1, 1, 0), Vec3(-0.5, 1, 0), Vec3(1, -0.25, 0))
        let size: Int = 16
        let a: ProjectedCoverage = ProjectedCoverage.mask([Self.half], viewProjection: .identity, size: size)
        let b: ProjectedCoverage = ProjectedCoverage.mask([upper], viewProjection: .identity, size: size)
        let both: ProjectedCoverage = ProjectedCoverage.mask([Self.half, upper], viewProjection: .identity, size: size)
        var union: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<(size * size) { union[p] = a.cells[p] || b.cells[p] }
        #expect(both.cells == union)
        #expect(b.count > 0)
        #expect(both.count > a.count)
    }

    @Test func dilationOfOneCell() {
        let centre: ProjectedCoverage = cellsMask(8, [(3, 3)])
        #expect(centre.dilated(radius: 0) == centre)
        let one: ProjectedCoverage = centre.dilated(radius: 1)
        #expect(one.count == 9)
        #expect(one[x: 2, y: 2] && one[x: 4, y: 4] && one[x: 2, y: 4] && one[x: 4, y: 2])
        #expect(!one[x: 5, y: 3] && !one[x: 1, y: 3])
        #expect(centre.dilated(radius: 2).count == 25)
        let corner: ProjectedCoverage = cellsMask(8, [(0, 0)])
        let grownCorner: ProjectedCoverage = corner.dilated(radius: 1)
        let expectedCorner: ProjectedCoverage = cellsMask(8, [(0, 0), (1, 0), (0, 1), (1, 1)])
        #expect(grownCorner == expectedCorner)
        #expect(corner.dilated(radius: 3).count == 16)
        #expect(cellsMask(8, [(7, 4)]).dilated(radius: 1).count == 6)
    }

    @Test func erosionOfBlocksAndTheBorder() {
        var block: [(Int, Int)] = []
        for y in 2...4 {
            for x in 2...4 { block.append((x, y)) }
        }
        let square: ProjectedCoverage = cellsMask(8, block)
        #expect(square.eroded(radius: 0) == square)
        let eroded: ProjectedCoverage = square.eroded(radius: 1)
        let expectedCentre: ProjectedCoverage = cellsMask(8, [(3, 3)])
        #expect(eroded == expectedCentre)
        #expect(square.eroded(radius: 2).count == 0)
        #expect(cellsMask(8, [(3, 3)]).eroded(radius: 1).count == 0)

        // Outside counts as unset: the full mask loses its outer ring per radius step.
        let full: ProjectedCoverage = ProjectedCoverage(size: 8, cells: [Bool](repeating: true, count: 64))
        let ring1: ProjectedCoverage = full.eroded(radius: 1)
        #expect(ring1.count == 36)
        #expect(!ring1[x: 0, y: 3] && !ring1[x: 7, y: 7] && ring1[x: 1, y: 1] && ring1[x: 6, y: 6])
        #expect(full.eroded(radius: 3).count == 4)
        #expect(full.eroded(radius: 4).count == 0)
        #expect(full.dilated(radius: 2) == full)
    }

    @Test func radiusOneEqualsTheStillsMorph() {
        // A fixed linear congruential sequence: deterministic pseudo-random masks of three densities.
        var state: UInt64 = 0x2545_F491_4F6C_DD1D
        let size: Int = 13
        for threshold in [16, 128, 232] {
            var cells: [Bool] = [Bool](repeating: false, count: size * size)
            for p in 0..<(size * size) {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                cells[p] = Int(state >> 56) < threshold
            }
            let mask: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells)
            let grownReference: [Bool] = referenceMorph(cells, size: size, all: false)
            let shrunkReference: [Bool] = referenceMorph(cells, size: size, all: true)
            #expect(mask.dilated(radius: 1).cells == grownReference, "dilation at threshold \(threshold)")
            #expect(mask.eroded(radius: 1).cells == shrunkReference, "erosion at threshold \(threshold)")
        }
    }

    @Test func ratiosOnHandMasks() {
        let size: Int = 8
        let none: [Bool] = [Bool](repeating: false, count: size * size)
        let empty: ProjectedCoverage = ProjectedCoverage(size: size, cells: none)
        let emptyRatios: (drawn: Double, stray: Double) = empty.ratios(lit: none)
        #expect(emptyRatios.drawn == 1)
        #expect(emptyRatios.stray == 0)
        var oneLit: [Bool] = none
        oneLit[5 * size + 6] = true
        let emptyWithLight: (drawn: Double, stray: Double) = empty.ratios(lit: oneLit)
        #expect(emptyWithLight.drawn == 1)
        #expect(emptyWithLight.stray == 1.0 / 64.0)

        let full: ProjectedCoverage = ProjectedCoverage(size: size, cells: [Bool](repeating: true, count: size * size))
        let fullRatios: (drawn: Double, stray: Double) = full.ratios(lit: oneLit)
        #expect(fullRatios.stray == 0)
        #expect(fullRatios.drawn == 9.0 / 64.0)

        // One set cell at (3, 3): its 3 × 3 dilation covers 9 cells, leaving 55 outside.
        let single: ProjectedCoverage = cellsMask(size, [(3, 3)])
        var diagonal: [Bool] = none
        diagonal[4 * size + 4] = true
        let near: (drawn: Double, stray: Double) = single.ratios(lit: diagonal)
        #expect(near.drawn == 1)
        #expect(near.stray == 0)
        var twoAway: [Bool] = none
        twoAway[5 * size + 5] = true
        let far: (drawn: Double, stray: Double) = single.ratios(lit: twoAway)
        #expect(far.drawn == 0)
        #expect(far.stray == 1.0 / 55.0)
        var exact: [Bool] = twoAway
        exact[3 * size + 3] = true
        let both: (drawn: Double, stray: Double) = single.ratios(lit: exact)
        #expect(both.drawn == 1)
        #expect(both.stray == 1.0 / 55.0)
    }

    // MARK: The nearest mesh and triangle (R03-G24-04 lift L6)

    #if DEBUG || VISUALCORE_AUTOMATION
    /// w = z and depth 0.5 for every vertex before the eye.
    static let halfDepth: Mat4 = Mat4(Vec4(1, 0, 0, 0), Vec4(0, 1, 0, 0), Vec4(0, 0, 0.5, 1), Vec4(0, 0, 0, 0))

    @Test func nearestCoversTheMask() {
        // Uneven corners, so that no edge meets a pixel centre; the third reaches past the picture, the fourth winds
        // the other way.
        var meshes: [Mesh] = []
        meshes.append(triangle(Vec3(-0.913, -0.871, 1.13), Vec3(0.677, -0.739, 1.31), Vec3(-0.127, 0.593, 1.77)))
        meshes.append(triangle(Vec3(-0.313, -0.217, 1.51), Vec3(0.947, 0.119, 1.23), Vec3(0.271, 0.883, 1.09)))
        meshes.append(triangle(Vec3(0.337, -1.713, 1.61), Vec3(2.219, -0.531, 1.37), Vec3(0.703, 0.411, 1.19)))
        meshes.append(triangle(Vec3(-0.853, 0.317, 1.41), Vec3(-0.659, 1.373, 1.07), Vec3(0.043, 0.727, 1.29)))
        let all: [Mesh] = [joined([meshes[0], meshes[1]]), meshes[2], meshes[3]]
        // The second view is in perspective: w = z, depth 0.9 − 0.5 ÷ z.
        let perspective: Mat4 = Mat4(Vec4(1, 0, 0, 0), Vec4(0, 1, 0, 0), Vec4(0, 0, 0.9, 1), Vec4(0, 0, -0.5, 0))
        let flat: Mat4 = Mat4(Vec4(1, 0, 0, 0), Vec4(0, 1, 0, 0), Vec4(0, 0, 0.5, 0), Vec4(0, 0, 0, 1))
        for view in [flat, perspective] {
            for size in [1, 31, 64] {
                let mask: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: view, size: size)
                let found: (meshes: [Int], triangles: [Int]) =
                    ProjectedCoverage.nearest(all, viewProjection: view, size: size)
                #expect(found.meshes.count == size * size)
                #expect(found.triangles.count == size * size)
                var covered: [Bool] = []
                var named: Set<Int> = []
                for p in 0..<(size * size) {
                    covered.append(found.meshes[p] >= 0)
                    #expect((found.meshes[p] >= 0) == (found.triangles[p] >= 0))
                    if found.meshes[p] >= 0 { named.insert(found.meshes[p] * 10 + found.triangles[p]) }
                }
                #expect(covered == mask.cells)
                let everyTriangle: Set<Int> = [0, 1, 10, 20]
                if size == 64 { #expect(named == everyTriangle) }
            }
        }
        let none: (meshes: [Int], triangles: [Int]) =
            ProjectedCoverage.nearest([], viewProjection: .identity, size: 3)
        let blank: [Int] = [Int](repeating: -1, count: 9)
        #expect(none.meshes == blank)
        #expect(none.triangles == blank)
    }

    @Test func nearestTakesTheNearerMesh() {
        let near: Mesh = triangle(Vec3(-3, -3, 0.25), Vec3(3, -3, 0.25), Vec3(0, 5, 0.25))
        let far: Mesh = triangle(Vec3(-3, -3, 0.75), Vec3(3, -3, 0.75), Vec3(0, 5, 0.75))
        // Depth 0.5 + 0.5 · x: before the far one where x < 0.5, before the near one where x < −0.5.
        let tilted: Mesh = triangle(Vec3(-3, -3, -1), Vec3(3, -3, 2), Vec3(0, 5, 0.5))
        let size: Int = 8
        let ordered: [Int] = ProjectedCoverage.nearest([near, far], viewProjection: .identity, size: size).meshes
        let turned: [Int] = ProjectedCoverage.nearest([far, near], viewProjection: .identity, size: size).meshes
        let crossed: [Int] = ProjectedCoverage.nearest([near, tilted, far], viewProjection: .identity,
                                                       size: size).meshes
        let behindTilted: [Int] = ProjectedCoverage.nearest([far, tilted], viewProjection: .identity,
                                                            size: size).meshes
        for y in 0..<size {
            for x in 0..<size {
                let p: Int = y * size + x
                #expect(ordered[p] == 0)
                #expect(turned[p] == 1)
                #expect(crossed[p] == (x < 2 ? 1 : 0))
                #expect(behindTilted[p] == (x < 6 ? 1 : 0))
            }
        }
    }

    @Test func nearestKeepsTheFirstOnATie() {
        let plane: Mesh = triangle(Vec3(-3, -3, 0.5), Vec3(3, -3, 0.5), Vec3(0, 5, 0.5))
        let doubled: Mesh = joined([plane, plane])
        let found: (meshes: [Int], triangles: [Int]) =
            ProjectedCoverage.nearest([doubled, plane], viewProjection: .identity, size: 6)
        let zeros: [Int] = [Int](repeating: 0, count: 36)
        #expect(found.meshes == zeros)
        #expect(found.triangles == zeros)
    }

    @Test func nearestNamesTheTriangle() {
        // Upper left and lower right, 4 × 4 cells of 8 each at least in part; the second mesh counts from 0 again.
        let upperLeft: Mesh = triangle(Vec3(-0.99, 0.99, 0.5), Vec3(-0.99, 0.01, 0.5), Vec3(-0.01, 0.99, 0.5))
        let lowerRight: Mesh = triangle(Vec3(0.99, -0.99, 0.5), Vec3(0.99, -0.01, 0.5), Vec3(0.01, -0.99, 0.5))
        let upperRight: Mesh = triangle(Vec3(0.99, 0.99, 0.5), Vec3(0.99, 0.01, 0.5), Vec3(0.01, 0.99, 0.5))
        let pair: Mesh = joined([upperLeft, lowerRight])
        let found: (meshes: [Int], triangles: [Int]) =
            ProjectedCoverage.nearest([pair, upperRight], viewProjection: .identity, size: 8)
        #expect(found.meshes[0] == 0)
        #expect(found.triangles[0] == 0)
        #expect(found.meshes[7 * 8 + 7] == 0)
        #expect(found.triangles[7 * 8 + 7] == 1)
        #expect(found.meshes[7] == 1)
        #expect(found.triangles[7] == 0)
        #expect(found.meshes[7 * 8] == -1)
        #expect(found.triangles[7 * 8] == -1)
        // The visitor names the triangles in order and gives the depth at the centre.
        var order: [Int] = []
        ProjectedCoverage.visitInside(pair, viewProjection: .identity, size: 8) {
            (_: Int, triangle: Int, depth: Double) -> Void in
            if order.last != triangle { order.append(triangle) }
            #expect(abs(depth - 0.5) <= 1e-12)
        }
        let inOrder: [Int] = [0, 1]
        #expect(order == inOrder)
    }

    @Test func nearestSkipsATriangleBehindTheEye() {
        let blank: [Int] = [Int](repeating: -1, count: 64)
        let front: Mesh = triangle(Vec3(-3, -3, 1), Vec3(3, -3, 1), Vec3(0, 5, 1))
        let atEye: Mesh = triangle(Vec3(-3, -3, 1), Vec3(3, -3, 1), Vec3(0, 5, 0))
        let behind: Mesh = triangle(Vec3(-3, -3, 1), Vec3(3, -3, -1), Vec3(0, 5, 1))
        #expect(ProjectedCoverage.nearest([atEye, behind], viewProjection: Self.halfDepth, size: 8).meshes == blank)
        let ones: [Int] = [Int](repeating: 1, count: 64)
        #expect(ProjectedCoverage.nearest([atEye, front], viewProjection: Self.halfDepth, size: 8).meshes == ones)
        // Beyond the far plane, just beyond and just before it, and before the near plane, which cuts nothing. Exactly
        // on the far plane the interpolated depth is 1 within rounding, so that case decides nothing.
        let depths: [Double] = [1.5, 1.000001, 0.999999, -2]
        let seen: [Bool] = [false, false, true, true]
        for i in 0..<depths.count {
            let z: Double = depths[i]
            let plane: Mesh = triangle(Vec3(-3, -3, z), Vec3(3, -3, z), Vec3(0, 5, z))
            let found: [Int] = ProjectedCoverage.nearest([plane], viewProjection: .identity, size: 8).triangles
            let expected: [Int] = [Int](repeating: seen[i] ? 0 : -1, count: 64)
            #expect(found == expected, "depth \(z)")
        }
    }
    #endif
}
