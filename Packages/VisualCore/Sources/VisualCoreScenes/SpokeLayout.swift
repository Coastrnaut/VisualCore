// SpokeLayout.swift — feature R03-G21-04 T-R03G2104-008 (clarify Q2; contract
// specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/spoke-layout.md). The point on one of n equal spokes
// around a centre, the convention of `Mesh.sectorRing`: spoke 0 north (−z), clockwise seen from above. The expressions
// and their order are Pendulum Timeglass's dial pointer (R03-G19-04), which forwards here with its digests unchanged.

import Foundation
import VisualCoreMath

/// Positions on equal spokes around a centre in the ground plane.
///
/// Range: see ``point(around:radius:spoke:of:y:)``. Cost: O(1). Deterministic.
public enum SpokeLayout {
    /// The point at `radius` on spoke `spoke` of `count` around `centre`, at height `y`: with
    /// θ = 2π · spoke ÷ max(count, 1), (centre.x + radius · sin θ, y, centre.z − radius · cos θ).
    ///
    /// Spoke 0 points to −z and spokes run clockwise seen from above, as the sectors of
    /// `Mesh.sectorRing(around:inner:outer:heights:share:firstSpoke:steps:)` do. `centre.y` is unused.
    ///
    /// Range: finite `centre`, `radius` and `y`; any `spoke` (a spoke outside 0 ..< count wraps by the angle); a
    /// `count` below 1 counts as 1. Cost: one sine and one cosine. Deterministic on one platform (libm).
    public static func point(around centre: Vec3, radius: Double, spoke: Int, of count: Int, y: Double) -> Vec3 {
        let theta: Double = 2 * Double.pi * Double(spoke) / Double(max(count, 1))
        return Vec3(centre.x + radius * sin(theta), y, centre.z - radius * cos(theta))
    }
}
