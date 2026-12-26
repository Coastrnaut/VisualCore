// LatticeRefraction — feature R04-F03 K4 (FR-R04F03-007, FR-R04F03-008, FR-R04F03-009, FR-R04F03-011; SC-R04F03-004;
// clarification Q5; research N6, N7). CONTRACT STUB (plan step): signatures and documentation; the bodies are written
// at implement.
//
// Integer direction d, integer normal n against it (s = d·n < 0) and ratio η = p/q = n₁/n₂. With D = |d|², N = |n|²:
//   K = q²·D·N − p²·(D·N − s²)          K < 0 total internal reflection, K = 0 the exact critical angle
//   T = 2²⁰·(p·N·d − p·s·n) − round(√(K·2⁴⁰))·n     a positive multiple of the refracted direction (one rounding)
//   Q = round(T · 2¹⁵ / max|Tᵢ|)        the lattice direction, largest component exactly 2¹⁵ (half away from zero)
//   R = N·d − 2·s·n                     the exact mirror direction (a positive multiple, N times the unit-normal form)
// Bounds with |components| ≤ 2¹⁵ and p, q ≤ 2¹⁰: D, N ≤ 3·2³⁰; K < 2⁸⁴; K·2⁴⁰ < 2¹²⁴; |T| < 2⁸⁰ (`Int128`);
// |Q·max| < 2⁹⁵; |R| < 2⁴⁸ (`Int`). Angle bound of Q from the true direction (first order):
// 1 / (2²¹ · q · √(D·N)) + √3 · 2⁻¹⁶ radians. No floating point and no platform function in the decision path; one
// exact integer square root (round to nearest) on `UInt128`.

/// The input field a ``RefractionError`` names.
public enum RefractionField: String, Sendable, Equatable, CaseIterable {
    /// The incoming direction d.
    case direction
    /// The surface normal n.
    case normal
    /// The ratio numerator p (n₁).
    case numerator
    /// The ratio denominator q (n₂).
    case denominator
}

/// Why a refraction request was refused (checked in this order, before any arithmetic).
public enum RefractionError: Error, Sendable, Equatable {
    /// A component of the named vector beyond ±2¹⁵ (``LatticeRefraction/componentLimit``).
    case component(RefractionField)
    /// The named ratio term outside 1 … 1,024 (``LatticeRefraction/ratioLimit``).
    case ratio(RefractionField)
    /// The named vector is zero.
    case zero(RefractionField)
    /// The direction does not enter the surface: d·n ≥ 0 (leaving it, or grazing at d·n = 0).
    case notIncoming
}

/// Exact refraction and reflection of an integer ray at a facet with an integer normal and a rational index ratio.
///
/// Range: direction and normal components within ±2¹⁵, both non-zero, d·n < 0; ratio p/q = n₁/n₂ with p, q in 1 …
/// 1,024. Exact: the total-internal-reflection verdict, the critical angle (K = 0) and ``reflection``; the refracted
/// lattice direction is within 1 / (2²¹ · q · √(|d|²·|n|²)) + √3 · 2⁻¹⁶ radians of the true direction (first order;
/// measured at most 0.59 of it on the model grid). Cost: O(1), one 128-bit integer square root.
public struct LatticeRefraction: Sendable, Equatable {
    /// The largest accepted |component| of the direction and the normal: 32,768 (2¹⁵).
    public static let componentLimit: Int = 1 << 15
    /// The largest accepted ratio term p or q: 1,024.
    public static let ratioLimit: Int = 1_024
    /// The largest component of a refracted lattice direction, exactly: 32,768 (2¹⁵), the direction limit of
    /// ``HalfSpace/firstExits(from:along:planes:)``.
    public static let directionScale: Int = 1 << 15

    /// The result of the refraction test.
    public enum Outcome: Sendable, Equatable {
        /// The beam passes the surface along this lattice direction (largest |component| exactly 2¹⁵).
        case refracted(GridPoint)
        /// The beam is totally reflected (K < 0, decided exactly).
        case totalInternalReflection
    }

    /// Refracted or totally reflected.
    public let outcome: Outcome
    /// The exact mirror direction N·d − 2·(d·n)·n, returned in both outcomes; |components| < 2⁴⁸.
    public let reflection: GridPoint

    /// Refracts and reflects `direction` at a surface with `normal` for the ratio `numerator` / `denominator`.
    ///
    /// - Throws: ``RefractionError/component(_:)``, then ``RefractionError/ratio(_:)``, then
    ///   ``RefractionError/zero(_:)``, then ``RefractionError/notIncoming``; nothing is returned on a refusal.
    /// - Complexity: O(1).
    public init(direction: GridPoint, normal: GridPoint, numerator: Int, denominator: Int) throws(RefractionError) {
        fatalError("R04-F03 contract stub")
    }

    /// The canonical bytes of this result, 7 little-endian `Int64` values: the verdict (0 refracted, 1 total internal
    /// reflection), the lattice direction (0, 0, 0 when totally reflected) and the reflection. Cost: 56 bytes.
    public var canonicalBytes: [UInt8] {
        fatalError("R04-F03 contract stub")
    }

    /// The nearest integer to √k (ties cannot occur for integers), exact on `UInt128` without floating point.
    /// Cost: O(log k) Newton steps.
    static func squareRootNearest(_ k: UInt128) -> UInt128 {
        fatalError("R04-F03 contract stub: \(k)")
    }

    /// num / den rounded half away from zero, exact (den > 0). Cost: O(1).
    static func roundedQuotient(_ num: Int128, _ den: Int128) -> Int128 {
        fatalError("R04-F03 contract stub: \(num) \(den)")
    }
}
