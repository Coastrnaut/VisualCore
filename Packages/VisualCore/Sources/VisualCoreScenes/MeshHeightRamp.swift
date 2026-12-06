// MeshHeightRamp — feature R03-G07-05 T-R03G0705-004 (agent A) (research D1; contracts/look.md). The normalised
// height of a vertex carried in uv.x, shared by every round-three look that colours a surface by its height, lifted
// from Ripple Clockwork (ClockRippleSheet's inline loop after `Mesh.surface`) so the next game does not copy it. For
// a vertex p, an axis a, a plane and a scale: h = p.x · a.x + p.y · a.y + p.z · a.z (in that order),
// s = scale > 0 ? min(max((h − plane) ÷ scale, −1), 1) : 0 and uv.x = (s + 1) ÷ 2; uv.y, positions, normals and
// indices are kept. For finite inputs and the axes (0, 0, 1) and (0, 1, 0) the dot product equals the coordinate
// exactly (the finite products with 0 are signed zeros), so the written uv.x is bit-equal to Ripple Clockwork's rule.
// A non-finite or non-positive scale, and a non-finite s (a NaN height), give 0.5, never NaN. Foundation and
// VisualCoreMath only; no new dependency.
import Foundation
import VisualCoreMath

/// The normalised height of each vertex along an axis, written to uv.x (see the file header).
///
/// Range: any axis (unit in practice), any plane, any scale; every result lies in 0 … 1.
/// Cost: O(vertices) for ``ramped(_:axis:plane:scale:)``, O(1) for ``ramp(_:plane:scale:)``.
/// Deterministic: pure functions of their arguments; no time, randomness or global state.
public enum MeshHeightRamp {
    /// The ramp value of one height: (s + 1) ÷ 2 with s = clamp((`value` − `plane`) ÷ `scale`, −1, 1).
    ///
    /// For finite inputs this is bit-equal to `amplitude > 0 ? min(max((z - planeZ) / amplitude, -1), 1) : 0`
    /// followed by `(s + 1) / 2`. A `scale` that is ≤ 0, NaN or infinite counts as no scale (s = 0); a non-finite s
    /// (a NaN `value` or `plane`) counts as 0 too, so the result is 0.5 and never NaN. Infinite values with a finite
    /// positive scale clamp to 0 or 1.
    ///
    /// - Parameters:
    ///   - value: The height along the axis.
    ///   - plane: The height that maps to 0.5.
    ///   - scale: The height difference that maps to 0 (below) and 1 (above).
    /// - Returns: A value in 0 … 1.
    /// - Complexity: O(1). Deterministic.
    public static func ramp(_ value: Double, plane: Double, scale: Double) -> Double {
        var s: Double = scale > 0 && scale.isFinite ? min(max((value - plane) / scale, -1), 1) : 0
        if !s.isFinite {
            s = 0
        }
        return (s + 1) / 2
    }

    /// A copy of `mesh` whose uv.x for vertex i is ``ramp(_:plane:scale:)`` of h = p.x · a.x + p.y · a.y + p.z · a.z
    /// (p the position of vertex i, a = `axis`); uv.y, positions, normals and indices are kept bit-equal.
    ///
    /// The result has one uv per position: uv.y is taken from `mesh.uvs[i]` where it exists and is 0 for a vertex
    /// without one; uvs beyond the position count are dropped. A mesh whose uv count equals its position count (every
    /// mesh built by VisualCoreScenes) keeps its uv count. A non-finite position gives 0.5 (see `ramp`).
    ///
    /// - Parameters:
    ///   - mesh: Any mesh.
    ///   - axis: The height direction, for example (0, 0, 1); not normalised here.
    ///   - plane: The height that maps to 0.5.
    ///   - scale: The height difference that maps to 0 and 1; ≤ 0 or non-finite gives 0.5 everywhere.
    /// - Returns: The ramped copy.
    /// - Complexity: O(vertices). Deterministic.
    public static func ramped(_ mesh: Mesh, axis: Vec3, plane: Double, scale: Double) -> Mesh {
        var copy: Mesh = mesh
        let count: Int = mesh.positions.count
        var uvs: [Vec2] = []
        uvs.reserveCapacity(count)
        for index in 0..<count {
            let p: Vec3 = mesh.positions[index]
            let height: Double = p.x * axis.x + p.y * axis.y + p.z * axis.z
            let v: Double = index < mesh.uvs.count ? mesh.uvs[index].y : 0
            uvs.append(Vec2(ramp(height, plane: plane, scale: scale), v))
        }
        copy.uvs = uvs
        return copy
    }
}
