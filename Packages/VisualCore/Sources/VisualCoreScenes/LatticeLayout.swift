// LatticeLayout.swift — feature R03-G18-04 T-R03G1804-004 (research D0, contract §1; owner ruling 2026-12-03:
// reusable logic lives in VisualCore). The fixed lattice layout and the bed under it, lifted from Photon Orchard's
// scene compiler (R03-G17-04) for every round-three lattice game: the same operations in the same order, so the
// placed points and the bed mesh are bit-identical to the expressions they replace.

import Foundation
import VisualCoreMath

/// The fixed lattice layout shared by the round-three lattice games: pitch 1, lattice x → world x, lattice y → world
/// −z, lattice z → world up (a proper rotation), layers lifted by `lift`; and the bed under the lattice.
public enum LatticeLayout {
    /// The world centre of `cell` in a lattice of `size`: (x − (s_x − 1) ÷ 2, lift + z, (s_y − 1) ÷ 2 − y).
    ///
    /// Range: total for any integers (no check; a cell outside the lattice is placed by the same formula; exact for
    /// |coordinate| ≤ 2⁵³). Cost: O(1). Deterministic: four IEEE 754 operations per axis, equal inputs give bit-equal
    /// points on every platform.
    public static func cellCentre(_ cell: GridPoint, size: GridPoint, lift: Double) -> Vec3 {
        Vec3(Double(cell.x) - Double(size.x - 1) / 2, lift + Double(cell.z), Double(size.y - 1) / 2 - Double(cell.y))
    }

    /// The bed: the closed flat prism of the rectangle ±(s_x ÷ 2 + margin) × ±(s_y ÷ 2 + margin), from y 0 to
    /// `thickness` (centre (0, thickness ÷ 2, 0)); 24 vertices, 12 triangles.
    ///
    /// The counter-clockwise outline (−hx, −hz), (hx, −hz), (hx, hz), (−hx, hz) with hx = s_x ÷ 2 + margin and
    /// hz = s_y ÷ 2 + margin goes to `Mesh.flatPrism(outline:depth:centre:)`; `size.z` is not used. Range: sides
    /// `size.x`, `size.y` ≥ 1, `margin` finite and ≥ 0, `thickness` finite and positive. Cost: O(1). Deterministic:
    /// equal inputs give bit-equal meshes.
    /// - Throws: `.invalidInput` when a side is below 1 or `margin` is not finite or below 0 (before any point is
    ///   made); `Mesh.flatPrism`'s refusal of a `thickness` that is not finite and positive.
    public static func bed(size: GridPoint, margin: Double, thickness: Double) throws(MeshError) -> Mesh {
        guard size.x >= 1, size.y >= 1 else { throw .invalidInput("lattice bed sides must be at least 1") }
        guard margin.isFinite, margin >= 0 else { throw .invalidInput("lattice bed margin must be finite and >= 0") }
        let halfX: Double = Double(size.x) / 2 + margin
        let halfZ: Double = Double(size.y) / 2 + margin
        let outline: [Vec2] = [Vec2(-halfX, -halfZ), Vec2(halfX, -halfZ), Vec2(halfX, halfZ), Vec2(-halfX, halfZ)]
        return try Mesh.flatPrism(outline: outline, depth: thickness, centre: Vec3(0, thickness / 2, 0))
    }
}
