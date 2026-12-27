// Mesh+MergedOrFirst — feature R03-G17-06 T-R03G1706-005 (contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/shared.md §L4). Lifted from Color Vaults' picking
// (R03-G16-06: `ColorVaultsPicking.blockerMesh`). The shared picker refuses a query with a repeated id, so all parts
// that only block a touch become one mesh under one id. Pure value code, no GL.

extension Mesh {
    /// One mesh of several that share one role: nil for none, the mesh itself for one, `Mesh.merged` for more; the
    /// first alone when the merge is refused (over the default budget, or attribute arrays of different lengths).
    ///
    /// Range: any list. Cost: O(vertices). Deterministic.
    public static func mergedOrFirst(_ meshes: [Mesh]) -> Mesh? {
        guard meshes.count > 1 else { return meshes.first }
        do {
            return try Mesh.merged(meshes)
        } catch {
            return meshes.first
        }
    }
}
