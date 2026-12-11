// VertexCode+Triangles — feature R03-G07-06 T-R03G0706-004 (agent A) (research D8, lift L9; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The triangles of a
// coded mesh (`VertexCode.coded(_:runs:scale:)`) whose part codes lie in a range, so a game can pick or mask one coded
// part of a merged mesh (Bessel Fountain's dial pickables, through `Mesh.subMesh(triangles:)`) without decoding uv.x
// by hand. A triangle counts when all three of its vertices decode, through `VertexCode.code(uvx:scale:)`, into the
// range. Pure; no clock, no randomness, no UIKit.
//
// `bounds(of:codes:scale:)`: feature R03-G08-06 T-R03G0806-004 (agent A) (research D8, lift M5; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes), lifted from Bessel
// Fountain Picking's `codedPoints` + `box` so Phase Prism's ring and cage frames share it.
import VisualCoreMath

extension VertexCode {
    /// The indices (into the triangle list, ascending) of the triangles of `mesh` whose three vertices' codes
    /// `code(uvx: uv.x, scale:)` all lie in `codes`.
    ///
    /// A triangle with a vertex index outside `mesh.uvs` is left out, as are the trailing one or two indices of an
    /// index count that is not a multiple of 3. A `scale` outside 2 … 256 is clamped as ``code(uvx:scale:)`` does.
    ///
    /// - Parameters:
    ///   - mesh: A coded mesh (uv.x = code ÷ scale per vertex).
    ///   - codes: The codes to keep, inclusive.
    ///   - scale: The coding scale, 2 … 256.
    /// - Returns: Ascending triangle indices, each in 0 ..< mesh.triangleCount; empty when no triangle qualifies.
    /// - Complexity: O(triangles). Deterministic.
    public static func triangles(of mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> [Int] {
        var result: [Int] = []
        for triangle in 0..<(mesh.indices.count / 3) {
            var inside: Bool = true
            for corner in 0..<3 {
                let vertex: Int = Int(mesh.indices[triangle * 3 + corner])
                guard vertex < mesh.uvs.count,
                      codes.contains(code(uvx: mesh.uvs[vertex].x, scale: scale)) else {
                    inside = false
                    break
                }
            }
            if inside { result.append(triangle) }
        }
        return result
    }

    /// The finite-only axis-aligned box of the vertices of the triangles ``triangles(of:codes:scale:)`` returns:
    /// every corner of those triangles, in triangle order, whose index lies inside `mesh.positions` and whose
    /// position is finite, folded with component-wise min and max from the first such corner (the arithmetic of
    /// Bessel Fountain Picking's `codedPoints` + `box`). `.empty` when no triangle qualifies or no such corner is
    /// finite.
    ///
    /// - Parameters:
    ///   - mesh: A coded mesh (uv.x = code ÷ scale per vertex).
    ///   - codes: The codes to keep, inclusive.
    ///   - scale: The coding scale, 2 … 256 (clamped as ``code(uvx:scale:)`` does).
    /// - Returns: `.box(min:max:)` with min ≤ max per component, or `.empty`.
    /// - Complexity: O(triangles). Deterministic.
    public static func bounds(of mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> MeshBounds {
        let count: Int = mesh.positions.count
        var low: Vec3? = nil
        var high: Vec3? = nil
        for triangle in triangles(of: mesh, codes: codes, scale: scale) {
            for corner in 0..<3 {
                let slot: Int = triangle * 3 + corner
                guard slot >= 0, slot < mesh.indices.count else { continue }
                let vertex: Int = Int(mesh.indices[slot])
                guard vertex < count else { continue }
                let point: Vec3 = mesh.positions[vertex]
                guard point.isFinite else { continue }
                guard let lo = low, let hi = high else {
                    low = point
                    high = point
                    continue
                }
                low = Vec3(Swift.min(lo.x, point.x), Swift.min(lo.y, point.y), Swift.min(lo.z, point.z))
                high = Vec3(Swift.max(hi.x, point.x), Swift.max(hi.y, point.y), Swift.max(hi.z, point.z))
            }
        }
        guard let low, let high else { return .empty }
        return .box(min: low, max: high)
    }
}
