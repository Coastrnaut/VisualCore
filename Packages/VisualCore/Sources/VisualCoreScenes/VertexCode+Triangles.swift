// VertexCode+Triangles — feature R03-G07-06 T-R03G0706-004 (agent A) (research D8, lift L9; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The triangles of a
// coded mesh (`VertexCode.coded(_:runs:scale:)`) whose part codes lie in a range, so a game can pick or mask one coded
// part of a merged mesh (Bessel Fountain's dial pickables, through `Mesh.subMesh(triangles:)`) without decoding uv.x
// by hand. A triangle counts when all three of its vertices decode, through `VertexCode.code(uvx:scale:)`, into the
// range. Pure; no clock, no randomness, no UIKit.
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
}
