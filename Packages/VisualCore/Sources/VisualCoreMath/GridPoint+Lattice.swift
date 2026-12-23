// GridPoint+Lattice — feature R03-G17-01 T-R03G1701-005 (contract
// specs/r03-g17-01-domain-rules-normalized-action-cont/contracts/photon-orchard-core.md, section "VisualCoreMath").
// One lattice step along a ``LatticeAxis`` and the box test of a lattice of a given size: the beam walk Photon Orchard
// traces cell by cell, shared and game-free (owner reuse ruling 2026-12-03). The step reports overflow as nil instead
// of trapping; the box test is false for every size with a side ≤ 0. Exact integer arithmetic only; standard library
// only (no Foundation).

extension GridPoint {
    /// The point one unit step along `axis`: self plus `axis.unit`, or nil when a coordinate would overflow `Int`.
    ///
    /// Range: every point and axis; nil only for x = `Int.max` along +x, x = `Int.min` along −x and likewise for y and
    /// z (each coordinate is added with `addingReportingOverflow`). Exact and deterministic; cost O(1), no allocation.
    public func stepped(along axis: LatticeAxis) -> GridPoint? {
        let unit: GridPoint = axis.unit
        let nextX: (partialValue: Int, overflow: Bool) = x.addingReportingOverflow(unit.x)
        let nextY: (partialValue: Int, overflow: Bool) = y.addingReportingOverflow(unit.y)
        let nextZ: (partialValue: Int, overflow: Bool) = z.addingReportingOverflow(unit.z)
        if nextX.overflow || nextY.overflow || nextZ.overflow { return nil }
        return GridPoint(x: nextX.partialValue, y: nextY.partialValue, z: nextZ.partialValue)
    }

    /// Whether self lies in the lattice box of `size`: 0 ≤ x < size.x, 0 ≤ y < size.y and 0 ≤ z < size.z.
    ///
    /// Range: every point and size; false whenever any side of `size` is ≤ 0 (the box is empty). Exact and
    /// deterministic; cost O(1), six comparisons, no allocation.
    public func isInside(size: GridPoint) -> Bool {
        guard size.x > 0, size.y > 0, size.z > 0 else { return false }
        return x >= 0 && x < size.x && y >= 0 && y < size.y && z >= 0 && z < size.z
    }
}
