// PickShape+Codes — feature R03-G09-06 T-R03G0906-004 (agent A) (research D8, lift L1; contract
// specs/r03-g09-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The pick shape of one
// coded part of a merged mesh (`VertexCode.coded(_:runs:scale:)`), so a game names a dial, gate or shard of a merged
// part without building the box or the sub-mesh by hand:
//   - L1a `codedBox(_:codes:scale:)`: the `.box` of `VertexCode.bounds(of:codes:scale:)`, lifted from Phase Prism
//     Picking's private `codedBox(_:code:scale:)` (one code widened to a range), which becomes a call to it;
//   - L1b `codedMesh(_:codes:scale:)`: the `.mesh` of the triangles `VertexCode.triangles(of:codes:scale:)` keeps,
//     through `Mesh.subMesh(triangles:)`, for a part whose box would swallow its neighbours (Polar Waveglass).
// Pure; no clock, no randomness, no UIKit.
import VisualCoreMath

extension PickShape {
    /// L1a: the solid `.box(min:max:)` of the vertices of the triangles of `mesh` whose three vertex codes lie in
    /// `codes` (``VertexCode/bounds(of:codes:scale:)``: finite corners only), or nil when that bound is `.empty`.
    ///
    /// - Parameters:
    ///   - mesh: A coded mesh (uv.x = code ÷ scale per vertex).
    ///   - codes: The codes to keep, inclusive; a single code is `code...code`.
    ///   - scale: The coding scale, 2 … 256 (clamped as ``VertexCode/code(uvx:scale:)`` does).
    /// - Returns: A box with min ≤ max per component, or nil when no triangle qualifies or none of its corners is
    ///   finite.
    /// - Complexity: O(triangles). Deterministic.
    public static func codedBox(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape? {
        switch VertexCode.bounds(of: mesh, codes: codes, scale: scale) {
        case .empty:
            return nil
        case .box(let low, let high):
            return .box(min: low, max: high)
        }
    }

    /// L1b: the two-sided `.mesh` of `mesh` with only the triangles whose three vertex codes lie in `codes` kept
    /// (``VertexCode/triangles(of:codes:scale:)`` through `Mesh.subMesh(triangles:)`, ascending triangle order);
    /// every vertex attribute is unchanged. Nil when no triangle qualifies.
    ///
    /// - Parameters:
    ///   - mesh: A coded mesh (uv.x = code ÷ scale per vertex).
    ///   - codes: The codes to keep, inclusive; a single code is `code...code`.
    ///   - scale: The coding scale, 2 … 256 (clamped as ``VertexCode/code(uvx:scale:)`` does).
    /// - Returns: The sub-mesh shape, or nil. ``ScenePicker`` validates the mesh (finite positions, in-range indices)
    ///   at pick time as for any `.mesh`.
    /// - Complexity: O(triangles). Deterministic.
    public static func codedMesh(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> PickShape? {
        let triangles: [Int] = VertexCode.triangles(of: mesh, codes: codes, scale: scale)
        guard !triangles.isEmpty else { return nil }
        return .mesh(mesh.subMesh(triangles: triangles))
    }
}
