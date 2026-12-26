// MeshPlacement+SectorRing.swift — feature R03-G16-04 T-R03G1604-004 (research D0, contract §1; owner ruling
// 2026-12-03: reusable logic lives in VisualCore). A ring of flat sector prisms around a base point, one sector per
// spoke, lifted from Gradient Locksmith's wheel blocks and teeth (R03-G06-04) for every ring of this shape.

import Foundation
import VisualCoreMath

extension Mesh {
    /// A ring of S = `heights.count` flat sector prisms around `base`, merged in sector order.
    ///
    /// Sector j is spoke q = (j + `firstSpoke`) mod S at the outline angle φ_q = π/2 − 2π q ÷ S (spoke 0 points to
    /// −z, "north", and the spokes run clockwise seen from above), with half span h = `share` · (2π ÷ S) ÷ 2. Its
    /// prism is `Mesh.flatPrism(outline:depth:centre:)` of `MeshOutline.annularSector(inner:outer:from: φ_q − h,
    /// to: φ_q + h, steps:)` with depth `heights[j]`, centred at (base.x, base.y + heights[j] ÷ 2, base.z), so every
    /// sector stands on the plane y = base.y. The angle, half span and centre use the same expressions in the same
    /// order as the scene compilers they replace, so their meshes and digests are unchanged. A `share` of 1 makes
    /// neighbouring sectors touch; keep `share` below 1 for a merged ring that validates closed.
    ///
    /// Range: `heights` non-empty, each finite and positive; finite `base`; `share` in (0, 1]; `firstSpoke` in
    /// 0 ..< S; `inner`, `outer` and `steps` as `annularSector` (0 ≤ inner < outer, steps ≥ 1). Cost: O(S · steps);
    /// 6 S (2 steps + 2) vertices and S (8 steps + 4) triangles when inner > 0 (inner 0 gives pie sectors of
    /// steps + 2 outline points, as `annularSector` documents). Deterministic: equal inputs give bit-equal meshes.
    /// - Throws: `.invalidInput` for no sector, a non-finite `base`, `share` outside (0, 1] or `firstSpoke` outside
    ///   0 ..< S (checked in that order, before any sector is built); otherwise the outline's, the prism's and the
    ///   merge's `MeshError` (`.invalidInput`, `.budget`).
    public static func sectorRing(around base: Vec3, inner: Double, outer: Double, heights: [Double],
                                  share: Double, firstSpoke: Int, steps: Int) throws(MeshError) -> Mesh {
        let sectors: Int = heights.count
        guard sectors > 0 else { throw .invalidInput("a sector ring needs at least 1 sector") }
        guard base.isFinite else { throw .invalidInput("sector ring base must be finite") }
        guard share > 0, share <= 1 else { throw .invalidInput("sector ring share must satisfy 0 < share <= 1") }
        guard firstSpoke >= 0, firstSpoke < sectors else {
            throw .invalidInput("sector ring first spoke must satisfy 0 <= firstSpoke < sectors")
        }
        let half: Double = share * (2 * Double.pi / Double(sectors)) / 2
        var meshes: [Mesh] = []
        meshes.reserveCapacity(sectors)
        for j in 0..<sectors {
            let q: Int = (j + firstSpoke) % sectors
            let phi: Double = Double.pi / 2 - 2 * Double.pi * Double(q) / Double(sectors)
            let outline: [Vec2] = try MeshOutline.annularSector(inner: inner, outer: outer, from: phi - half,
                                                                to: phi + half, steps: steps)
            meshes.append(try Mesh.flatPrism(outline: outline, depth: heights[j],
                                             centre: Vec3(base.x, base.y + heights[j] / 2, base.z)))
        }
        return try Mesh.merged(meshes)
    }
}
