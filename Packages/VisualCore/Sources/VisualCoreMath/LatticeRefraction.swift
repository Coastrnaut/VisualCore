// LatticeRefraction — feature R04-F03 K4 (FR-R04F03-007, FR-R04F03-008, FR-R04F03-009, FR-R04F03-011; SC-R04F03-004;
// clarification Q5; research N6, N7). Standard library only (no Foundation); integer arithmetic only.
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
        let limit: Int = Self.componentLimit
        if !Self.within(direction, limit) { throw .component(.direction) }
        if !Self.within(normal, limit) { throw .component(.normal) }
        if numerator < 1 || numerator > Self.ratioLimit { throw .ratio(.numerator) }
        if denominator < 1 || denominator > Self.ratioLimit { throw .ratio(.denominator) }
        let d: [Int] = [direction.x, direction.y, direction.z]
        let n: [Int] = [normal.x, normal.y, normal.z]
        // |components| ≤ 2¹⁵: D, N, s fit `Int` (≤ 3·2³⁰).
        let bigD: Int = d[0] * d[0] + d[1] * d[1] + d[2] * d[2]
        let bigN: Int = n[0] * n[0] + n[1] * n[1] + n[2] * n[2]
        if bigD == 0 { throw .zero(.direction) }
        if bigN == 0 { throw .zero(.normal) }
        let s: Int = d[0] * n[0] + d[1] * n[1] + d[2] * n[2]
        if s >= 0 { throw .notIncoming }
        // R = N·d − 2·s·n: |N·d| ≤ 3·2⁴⁵, |2·s·n| ≤ 3·2⁴⁶, so |R| < 2⁴⁸ in `Int`.
        reflection = GridPoint(x: bigN * d[0] - 2 * s * n[0], y: bigN * d[1] - 2 * s * n[1],
                               z: bigN * d[2] - 2 * s * n[2])
        // K = q²·D·N − p²·(D·N − s²) in `Int128`: q²·D·N ≤ 2²⁰·9·2⁶⁰ < 2⁸⁴.
        let p: Int128 = Int128(numerator)
        let q: Int128 = Int128(denominator)
        let dn: Int128 = Int128(bigD) * Int128(bigN)
        let s128: Int128 = Int128(s)
        let k: Int128 = q * q * dn - p * p * (dn - s128 * s128)
        if k < 0 {
            outcome = .totalInternalReflection
            return
        }
        // √(K·2⁴⁰) rounded once: K·2⁴⁰ < 2¹²⁴, the root < 2⁶².
        let root: Int128 = Int128(Self.squareRootNearest(UInt128(k) << (2 * Self.guardBits)))
        let pN: Int128 = p * Int128(bigN)
        let ps: Int128 = p * s128
        var t: [Int128] = [0, 0, 0]
        var largest: Int128 = 0
        for i in 0..<3 {
            // |T| < 2⁸⁰: |p·N·d − p·s·n| ≤ 2¹⁰·(3·2⁴⁵ + 3·2⁴⁵) < 2⁵⁸, times 2²⁰; |root·n| < 2⁷⁷.
            let value: Int128 = ((pN * Int128(d[i]) - ps * Int128(n[i])) << Self.guardBits) - root * Int128(n[i])
            t[i] = value
            let magnitude: Int128 = value < 0 ? -value : value
            if magnitude > largest { largest = magnitude }
        }
        // T is a positive multiple of the refracted direction and never zero (its component along −n is
        // p·(−s)·N·2²⁰ + root·N > 0), so largest > 0. |T·2¹⁵| < 2⁹⁵.
        let scale: Int128 = Int128(Self.directionScale)
        let x: Int128 = Self.roundedQuotient(t[0] * scale, largest)
        let y: Int128 = Self.roundedQuotient(t[1] * scale, largest)
        let z: Int128 = Self.roundedQuotient(t[2] * scale, largest)
        outcome = .refracted(GridPoint(x: Int(x), y: Int(y), z: Int(z)))
    }

    /// The binary digits carried below the unit for the square root: T is computed times 2²⁰.
    static let guardBits: Int = 20

    /// True when every component of `point` lies within ±`limit` (no `abs`, so `Int.min` cannot trap). Cost: O(1).
    static func within(_ point: GridPoint, _ limit: Int) -> Bool {
        point.x >= -limit && point.x <= limit && point.y >= -limit && point.y <= limit
            && point.z >= -limit && point.z <= limit
    }

    /// The canonical bytes of this result, 7 little-endian `Int64` values: the verdict (0 refracted, 1 total internal
    /// reflection), the lattice direction (0, 0, 0 when totally reflected) and the reflection. Cost: 56 bytes.
    public var canonicalBytes: [UInt8] {
        var values: [Int64] = []
        switch outcome {
        case .refracted(let q):
            values = [0, Int64(q.x), Int64(q.y), Int64(q.z)]
        case .totalInternalReflection:
            values = [1, 0, 0, 0]
        }
        values.append(Int64(reflection.x))
        values.append(Int64(reflection.y))
        values.append(Int64(reflection.z))
        var bytes: [UInt8] = []
        bytes.reserveCapacity(56)
        for value in values {
            let bits: UInt64 = UInt64(bitPattern: value)
            for shift in stride(from: 0, to: 64, by: 8) {
                bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(shift)))
            }
        }
        return bytes
    }

    /// The nearest integer to √k (ties cannot occur for integers), exact on `UInt128` without floating point.
    /// Cost: O(log k) Newton steps.
    static func squareRootNearest(_ k: UInt128) -> UInt128 {
        if k < 2 { return k }
        // Newton from 2^⌈bits/2⌉ ≥ √k decreases monotonically to ⌊√k⌋; x + k/x ≤ 2⁶⁵, no overflow.
        let bits: Int = UInt128.bitWidth - k.leadingZeroBitCount
        var x: UInt128 = UInt128(1) << ((bits + 1) / 2)
        var y: UInt128 = (x + k / x) / 2
        while y < x {
            x = y
            y = (x + k / x) / 2
        }
        // x = ⌊√k⌋. √k ≥ x + ½ exactly when k ≥ x² + x + ¼, that is k − x² > x for integers (no overflow).
        return k - x * x > x ? x + 1 : x
    }

    /// num / den rounded half away from zero, exact (den > 0). Cost: O(1).
    static func roundedQuotient(_ num: Int128, _ den: Int128) -> Int128 {
        if num < 0 { return -((2 * -num + den) / (2 * den)) }
        return (2 * num + den) / (2 * den)
    }
}
