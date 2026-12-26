# Contract K4: LatticeRefraction (VisualCoreMath)

File: `Packages/VisualCore/Sources/VisualCoreMath/LatticeRefraction.swift` (agent D). Stub:
[LatticeRefraction.swift](LatticeRefraction.swift). Requirements: FR-R04F03-007, -008, -009, -011; SC-R04F03-004,
-005. Research N6, N7, N10.

```swift
public enum RefractionField: String, Sendable, Equatable, CaseIterable {
    case direction, normal, numerator, denominator
}
public enum RefractionError: Error, Sendable, Equatable {
    case component(RefractionField), ratio(RefractionField), zero(RefractionField), notIncoming
}
public struct LatticeRefraction: Sendable, Equatable {
    public static let componentLimit: Int                                 // 32,768
    public static let ratioLimit: Int                                     // 1,024
    public static let directionScale: Int                                 // 32,768
    public enum Outcome: Sendable, Equatable { case refracted(GridPoint), totalInternalReflection }
    public let outcome: Outcome
    public let reflection: GridPoint                                      // N·d − 2·(d·n)·n, exact
    public init(direction: GridPoint, normal: GridPoint, numerator: Int, denominator: Int) throws(RefractionError)
    public var canonicalBytes: [UInt8] { get }                            // 7 Int64
}
// internal
extension LatticeRefraction {
    static func squareRootNearest(_ k: UInt128) -> UInt128
    static func roundedQuotient(_ num: Int128, _ den: Int128) -> Int128  // half away from zero
}
```

No `Int128` or `UInt128` appears in a public signature (clarification Q5).

## Behaviour

- **Refusal order:**
  1. component (direction, then normal);
  2. ratio (numerator, then denominator);
  3. zero (direction, then normal);
  4. `notIncoming` (d·n ≥ 0).
- **Verdict:** K = q²·D·N − p²·(D·N − s²). K < 0 gives `.totalInternalReflection`; otherwise `.refracted(Q)` with
  T = 2²⁰·(p·N·d − p·s·n) − round(√(K·2⁴⁰))·n and Q = round(T·2¹⁵ / max|T|).
- **Reflection:** returned in both outcomes.
- **Bound:** the angle of Q from the true direction is ≤ 1 / (2²¹ · q · √(D·N)) + √3 · 2⁻¹⁶ rad.

## Fixtures (model)

| Case | d | n | p / q | K | Outcome Q | R |
|---|---|---|---|---|---|---|
| straight | (1, −1, 0) | (0, 1, 0) | 1 / 1 | 1 | (32768, −32768, 0) | (1, 1, 0) |
| air-to-glass-45 | (1, −1, 0) | (0, 1, 0) | 2 / 3 | 14 | (17515, −32768, 0) | (1, 1, 0) |
| glass-to-air-45-tir | (1, −1, 0) | (0, 1, 0) | 3 / 2 | −1 | total internal reflection | (1, 1, 0) |
| glass-to-air-skew | (2, −3, 1) | (0, 1, 0) | 3 / 2 | 11 | (32768, −18113, 16384) | (2, 3, 1) |
| critical-exact | (3, −4, 0) | (0, 1, 0) | 5 / 3 | 0 | (32768, 0, 0) | (3, 4, 0) |
| air-to-diamond-tilted | (−3, −1, −4) | (1, 2, 2) | 50 / 121 | 3263494 | (−19969, −22013, −32768) | (−1, 43, 16) |
| large-components | (32768, −20000, 12345) | (−7, 32768, 3) | 1000 / 1021 | 503853214777079100333738 | (32768, −21656, 12345) | (35175196256602, 21487440579776, 13259276847336) |
| normal-incidence | (0, −5, 0) | (0, 1, 0) | 2 / 3 | 225 | (0, −32768, 0) | (0, 5, 0) |

Golden hash over the 8 cases: `bc34a3407f872dd5d18b445fb4c4b2e8058ad48204a80e52805894cf4e43562a`.

Refusals (7):

| Case | d | n | p / q | Error |
|---|---|---|---|---|
| outgoing | (1, 1, 0) | (0, 1, 0) | 2 / 3 | `notIncoming` |
| grazing | (1, 0, 0) | (0, 1, 0) | 2 / 3 | `notIncoming` |
| zero direction | (0, 0, 0) | (0, 1, 0) | 2 / 3 | `zero(.direction)` |
| zero normal | (1, −1, 0) | (0, 0, 0) | 2 / 3 | `zero(.normal)` |
| ratio zero | (1, −1, 0) | (0, 1, 0) | 0 / 3 | `ratio(.numerator)` |
| ratio large | (1, −1, 0) | (0, 1, 0) | 2 / 1025 | `ratio(.denominator)` |
| component | (32769, −1, 0) | (0, 1, 0) | 2 / 3 | `component(.direction)` |

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/LatticeRefractionTests.swift`, agent D)

- The 8 fixtures: outcome, reflection and the golden hash.
- The 7 refusals.
- The grid: dx, dz ∈ −4 … 4, dy ∈ −4 … −1, n = (0, 1, 0), η ∈ {3/2, 5/3, 2/1, 121/50}; 1,296 cases.
  - The verdict equals the independent test p²·(dx² + dz²) > q²·D in every case.
  - Every refracted Q is within the bound, measured in `Double` against the closed-form direction; 0 violations.
- `squareRootNearest` on 0, 1, 2, 3, 2¹²⁴ − 1 and on squares ± 1; `roundedQuotient` on ties of both signs.
