// LightPlane — feature R03-G05-05 T-R03G0505-037 (agent K) (CLAUDE.md rule 13). The light-plane helpers of the lit
// look tests, lifted from the copies in Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Ripple Clockwork
// and Harmonic Helix: a normal and a viewer swept through the plane of the key light and a perpendicular, on a grid of
// angles, with channel checks of the shaded colour. The arithmetic is the copies' term for term (same operations in
// the same order), so every swept value is bit-equal. Color Alchemy Spires' normalisation returns the zero vector
// below `LitShading.zeroLengthSquared`; that variant is the `zeroBelow` parameter. Test-only: evidence, never shipped.
import Foundation

/// Sweeps of directions in the plane of a light and colour channel checks for the lit look tests.
///
/// Range: any `SIMD3<Double>`; see each function. Cost: O(1) per call. Deterministic: pure functions, bit-equal on
/// every platform.
public enum LightPlane {
    /// The up vector the perpendicular is crossed with: (0, 1, 0).
    public static let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)

    /// The unit vector of `v`: `v / √(x² + y² + z²)`.
    ///
    /// - Parameters:
    ///   - v: Any vector.
    ///   - zeroBelow: When given, a squared length not at least this value (NaN included) gives the zero vector (the
    ///     Color Alchemy Spires variant, with `LitShading.zeroLengthSquared`); when nil, a zero vector gives NaN.
    /// - Returns: The unit vector, the zero vector or NaN as above.
    /// - Complexity: O(1): one square root. Deterministic.
    public static func normalized(_ v: SIMD3<Double>, zeroBelow: Double? = nil) -> SIMD3<Double> {
        let squared: Double = v.x * v.x + v.y * v.y + v.z * v.z
        if let zeroBelow, !(squared >= zeroBelow) { return SIMD3<Double>(0, 0, 0) }
        return v / squared.squareRoot()
    }

    /// The cross product a × b.
    ///
    /// Range: any vectors. Cost: O(1). Deterministic.
    public static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3<Double>(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }

    /// A unit vector perpendicular to `l` (`normalized(l × up)`), so that `l` and it span the light's plane.
    ///
    /// - Parameters:
    ///   - l: The light direction; not parallel to (0, 1, 0).
    ///   - zeroBelow: As in ``normalized(_:zeroBelow:)``.
    /// - Complexity: O(1). Deterministic.
    public static func perpendicular(to l: SIMD3<Double>, zeroBelow: Double? = nil) -> SIMD3<Double> {
        normalized(cross(l, up), zeroBelow: zeroBelow)
    }

    /// The direction at angle `angle` from `l` towards `p`: `l · cos(angle) + p · sin(angle)`.
    ///
    /// Range: any vectors and finite angle in radians. Cost: O(1). Deterministic.
    public static func inPlane(_ l: SIMD3<Double>, _ p: SIMD3<Double>, angle: Double) -> SIMD3<Double> {
        l * cos(angle) + p * sin(angle)
    }

    /// The angle of grid index `i` of `count` points spread over `span`: `span · i / (count − 1)`.
    ///
    /// Color Alchemy Spires sweeps π (front and back of the light), the other games π/2.
    ///
    /// - Parameters:
    ///   - i: The grid index, 0 … count − 1.
    ///   - span: The angle of the last index, in radians.
    ///   - count: The number of grid points, ≥ 2.
    /// - Complexity: O(1). Deterministic.
    public static func gridAngle(_ i: Int, span: Double, count: Int) -> Double {
        span * Double(i) / Double(count - 1)
    }

    /// True when every channel is finite and within 0 … 1.
    ///
    /// Range: any colour. Cost: O(1). Deterministic.
    public static func inUnitRange(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite && c.x >= 0 && c.x <= 1 && c.y >= 0 && c.y <= 1
            && c.z >= 0 && c.z <= 1
    }

    /// True when every channel is finite.
    ///
    /// Range: any colour. Cost: O(1). Deterministic.
    public static func isFinite(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite
    }
}
