// ShadingVector.swift — the vector steps the round 4 shader twins share (feature R04-F05 T-R04F05-004; FR-R04F05-004,
// FR-R04F05-006; contract specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §0).
//
// Internal. Products and sums run left to right as written, without a fused multiply-add and without `SIMD.sum()`, so
// that `DispersionShading` (vc/disperse.glsl) and `VertexMotion` (vc/motion.glsl) give the same bits on every run. An
// equal formula in another order is a defect: the twin digest would move. `LitShading` keeps its own private copy.

/// The vector steps shared by the twins of P2 and P4, each in one fixed order.
///
/// Range: stated per function. Cost: O(1) each, no allocation. Deterministic.
enum ShadingVector {
    /// a.x · b.x + a.y · b.y + a.z · b.z, left to right.
    ///
    /// Range: any; overflow gives infinity or NaN. Cost: O(1). Deterministic.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let xy: Double = a.x * b.x + a.y * b.y
        return xy + a.z * b.z
    }

    /// The cross product a × b.
    ///
    /// Range: any; overflow gives infinity or NaN. Cost: O(1). Deterministic.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        let x: Double = a.y * b.z - a.z * b.y
        let y: Double = a.z * b.x - a.x * b.z
        let z: Double = a.x * b.y - a.y * b.x
        return SIMD3<Double>(x, y, z)
    }

    /// `v` divided by its length, or nil when the squared length is not finite or below 1e-20.
    ///
    /// Range: lengths from about 1e-10 to about 1e154. Cost: O(1), one square root. Deterministic.
    static func unit(_ v: SIMD3<Double>) -> SIMD3<Double>? {
        let lengthSquared: Double = dot(v, v)
        guard lengthSquared.isFinite, lengthSquared >= LitShading.zeroLengthSquared else { return nil }
        return v / lengthSquared.squareRoot()
    }

    /// `v` turned about the unit `axis`: v · cos + (axis × v) · sin + axis · ((axis · v) · (1 − cos)).
    ///
    /// Range: a unit `axis` and the cosine and sine of one angle; not checked. Right-handed. Cost: O(1).
    /// Deterministic.
    static func turned(_ v: SIMD3<Double>, axis: SIMD3<Double>, cosine: Double, sine: Double) -> SIMD3<Double> {
        let along: Double = dot(axis, v) * (1 - cosine)
        return v * cosine + cross(axis, v) * sine + axis * along
    }
}
