// Pickable+Slices — feature R03-G17-06 T-R03G1706-005 (contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md §L2, §L4). Lifted from Color Vaults' picking
// (R03-G16-06: `ColorVaultsPicking.bars` and `.pieces`), without its id bases and its 100-piece block. A game compiles
// many like pieces into one part to save draw calls; picking needs them apart again. `slices` cuts a part whose pieces
// all have the same triangle count, `coded` a part whose vertices carry a piece code. Pure value code, no GL.

extension Pickable {
    /// Cuts a merged part of `count` equal pieces into one `.mesh` pickable per piece: piece i is triangles
    /// i · T ÷ count ..< (i + 1) · T ÷ count of the part's T triangles, with id `firstID` + i.
    ///
    /// Range: empty when `count` < 1, the mesh has no triangle, its index count is not a multiple of 3 or T is not a
    /// multiple of `count` (fail closed). The caller keeps `firstID` + count inside its own id block. Cost:
    /// O(count + triangles); the pieces share the part's vertex arrays. Deterministic.
    public static func slices(of mesh: Mesh, count: Int, firstID: Int) -> [Pickable] {
        let triangles: Int = mesh.indices.count / 3
        guard count >= 1, triangles >= 1, mesh.indices.count % 3 == 0, triangles % count == 0 else { return [] }
        let share: Int = triangles / count
        var out: [Pickable] = []
        out.reserveCapacity(count)
        for piece in 0..<count {
            let slice: [Int] = Array((piece * share)..<((piece + 1) * share))
            out.append(Pickable(id: firstID + piece, shape: .mesh(mesh.subMesh(triangles: slice))))
        }
        return out
    }

    /// The pieces of a coded part: piece i holds the triangles whose vertex code is i (`PickShape.codedMesh`), with id
    /// `firstID` + i, for i in 0 ..< `count`; a code without a triangle gives no pickable.
    ///
    /// Range: empty when `count` < 1; `scale` 2 … 256 as `PickShape.codedMesh` takes it. The caller keeps `firstID` +
    /// count inside its own id block. Cost: O(count · triangles). Deterministic.
    public static func coded(_ mesh: Mesh, count: Int, scale: Int, firstID: Int) -> [Pickable] {
        guard count >= 1 else { return [] }
        var out: [Pickable] = []
        for code in 0..<count {
            guard let shape: PickShape = PickShape.codedMesh(mesh, codes: code...code, scale: scale) else { continue }
            out.append(Pickable(id: firstID + code, shape: shape))
        }
        return out
    }
}
