// MeshOutline — feature R03-G06-04 T-R03G0604-003 (research D10; owner ruling 2026-12-03: reusable logic lives in
// VisualCore). Planar outlines for `Mesh.extrusion` and `Mesh.flatPrism`: the annular sector (a ring segment, or a
// pie slice when the inner radius is 0), first needed by Gradient Locksmith's wheel teeth; no game owned a copy.
//
// Every function is pure and deterministic (IEEE 754 arithmetic, no fused multiply-add assumed).

import Foundation
import VisualCoreMath

/// Planar outlines in the XY plane, counter-clockwise. A namespace; no state.
public enum MeshOutline {
    /// The outline of the ring segment between radii `inner` and `outer` and angles `from` … `to` (radians,
    /// counter-clockwise from +x).
    ///
    /// With n = `steps` and a(k) = from + (to − from) · k ÷ n: n + 1 outer points (outer cos a(k), outer sin a(k))
    /// for k = 0 … n, then n + 1 inner points (inner cos a(k), inner sin a(k)) for k = n … 0, so the outline is
    /// counter-clockwise (positive area) and its first point is the outer point at `from`, its last the inner point
    /// at `from`. When `inner` is 0 the inner points would all be the origin; a single origin point is emitted
    /// instead (a pie slice of n + 2 points). A full turn (to − from = 2π) is accepted, but its two seam edges
    /// overlap, which `Mesh.extrusion` may refuse; a prism wants a span below 2π.
    ///
    /// Range: `inner`, `outer` finite with 0 ≤ inner < outer; `from`, `to` finite with 0 < to − from ≤ 2π;
    /// `steps` ≥ 1. Points 2 · steps + 2 (steps + 2 when inner is 0). Cost: O(steps). Deterministic: equal inputs
    /// give bit-equal points.
    /// - Throws: `.invalidInput` naming the radii, the angles or the step count when it is out of range.
    public static func annularSector(inner: Double, outer: Double, from: Double, to: Double,
                                     steps: Int) throws(MeshError) -> [Vec2] {
        guard inner.isFinite, outer.isFinite, inner >= 0, inner < outer else {
            throw .invalidInput("sector radii must be finite with 0 <= inner < outer")
        }
        guard from.isFinite, to.isFinite else { throw .invalidInput("sector angles must be finite") }
        let span: Double = to - from
        guard span > 0, span <= 2 * Double.pi else {
            throw .invalidInput("sector angles must satisfy 0 < to - from <= 2 pi")
        }
        guard steps >= 1 else { throw .invalidInput("a sector needs at least 1 step") }
        var angles: [Double] = []
        angles.reserveCapacity(steps + 1)
        for k in 0...steps { angles.append(from + span * Double(k) / Double(steps)) }
        var points: [Vec2] = []
        points.reserveCapacity(inner > 0 ? 2 * steps + 2 : steps + 2)
        for a in angles { points.append(Vec2(outer * cos(a), outer * sin(a))) }
        if inner > 0 {
            for a in angles.reversed() { points.append(Vec2(inner * cos(a), inner * sin(a))) }
        } else {
            points.append(Vec2(0, 0))
        }
        return points
    }
}
