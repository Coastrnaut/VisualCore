// MeshOutline+Star — feature R03-G22-04 T-R03G2204-005 (clarify Q4; contract
// specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/star-outline.md §1; owner ruling 2026-12-03: reusable
// logic lives in VisualCore). The closed outline of a star with alternating outer and inner corners, for every scene
// that extrudes a star; its angles are those of `polar(radii:samples:from:)` alone.
//
// Every function is pure and deterministic (IEEE 754 arithmetic, no fused multiply-add assumed).

import VisualCoreMath

extension MeshOutline {
    /// The counter-clockwise outline of a star with `points` tips: 2 · `points` corners at equal angles from π ÷ 2, the
    /// first at radius `outer`, then `inner` and `outer` in turn.
    ///
    /// Exactly `polar(radii: [outer, inner] × points, samples: 1, from: Double.pi / 2)`. `outer` need not be the larger
    /// radius; the two are not ordered here.
    ///
    /// Range: 2 points or more; finite, positive radii. Cost: O(points). Deterministic: equal inputs give bit-equal
    /// points.
    /// - Throws: `.invalidInput`, for fewer than 2 points (checked first, before any list is made), or from `polar` for
    ///   a radius that is not finite and positive; no outline is returned.
    public static func star(points: Int, outer: Double, inner: Double) throws(MeshError) -> [Vec2] {
        guard points >= 2 else { throw .invalidInput("a star outline needs at least 2 points") }
        var radii: [Double] = []
        radii.reserveCapacity(2 * points)
        for _ in 0..<points {
            radii.append(outer)
            radii.append(inner)
        }
        return try polar(radii: radii, samples: 1, from: Double.pi / 2)
    }
}
