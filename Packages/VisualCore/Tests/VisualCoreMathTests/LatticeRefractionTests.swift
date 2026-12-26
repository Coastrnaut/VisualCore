// LatticeRefractionTests — feature R04-F03 T-R04F03-009 (contract
// specs/r04-f03-mathematical-kernels-and-bounded-nu/contracts/k4-lattice-refraction.md; analysis A5). K4: the eight
// model fixtures (outcome, exact mirror direction, golden hash), the seven refusals in their stated order, the
// 1,296-case verdict grid computed in a loop with the exact integer test p²·(dx² + dz²) > q²·D and compared with the
// model's reference counts, the measured angle error of every refracted direction against the closed form in `Double`
// within the stated bound, and the two internal integer helpers. Plain loops and explicit types (CI rule); no
// wall-clock asserts (the grid time is printed).
import Testing
@testable import VisualCoreMath

@Suite struct LatticeRefractionTests {
    // MARK: - Helpers

    /// One model fixture: inputs and the expected lattice direction (nil for total internal reflection) and mirror.
    private struct Fixture {
        let name: String
        let direction: GridPoint
        let normal: GridPoint
        let numerator: Int
        let denominator: Int
        let refracted: GridPoint?
        let reflection: GridPoint
    }

    /// One refusal case of the contract.
    private struct Refusal {
        let name: String
        let direction: GridPoint
        let normal: GridPoint
        let numerator: Int
        let denominator: Int
        let error: RefractionError
    }

    private static func point(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The eight fixtures of the model (r04f03_model.py k4()), in hash order.
    private static let fixtures: [Fixture] = [
        Fixture(name: "straight", direction: point(1, -1, 0), normal: point(0, 1, 0), numerator: 1, denominator: 1,
                refracted: point(32_768, -32_768, 0), reflection: point(1, 1, 0)),
        Fixture(name: "air-to-glass-45", direction: point(1, -1, 0), normal: point(0, 1, 0), numerator: 2,
                denominator: 3, refracted: point(17_515, -32_768, 0), reflection: point(1, 1, 0)),
        Fixture(name: "glass-to-air-45-tir", direction: point(1, -1, 0), normal: point(0, 1, 0), numerator: 3,
                denominator: 2, refracted: nil, reflection: point(1, 1, 0)),
        Fixture(name: "glass-to-air-skew", direction: point(2, -3, 1), normal: point(0, 1, 0), numerator: 3,
                denominator: 2, refracted: point(32_768, -18_113, 16_384), reflection: point(2, 3, 1)),
        Fixture(name: "critical-exact", direction: point(3, -4, 0), normal: point(0, 1, 0), numerator: 5,
                denominator: 3, refracted: point(32_768, 0, 0), reflection: point(3, 4, 0)),
        Fixture(name: "air-to-diamond-tilted", direction: point(-3, -1, -4), normal: point(1, 2, 2), numerator: 50,
                denominator: 121, refracted: point(-19_969, -22_013, -32_768), reflection: point(-1, 43, 16)),
        Fixture(name: "large-components", direction: point(32_768, -20_000, 12_345), normal: point(-7, 32_768, 3),
                numerator: 1_000, denominator: 1_021, refracted: point(32_768, -21_656, 12_345),
                reflection: point(35_175_196_256_602, 21_487_440_579_776, 13_259_276_847_336)),
        Fixture(name: "normal-incidence", direction: point(0, -5, 0), normal: point(0, 1, 0), numerator: 2,
                denominator: 3, refracted: point(0, -32_768, 0), reflection: point(0, 5, 0)),
    ]

    /// The seven refusals of the contract.
    private static let refusals: [Refusal] = [
        Refusal(name: "outgoing", direction: point(1, 1, 0), normal: point(0, 1, 0), numerator: 2, denominator: 3,
                error: .notIncoming),
        Refusal(name: "grazing", direction: point(1, 0, 0), normal: point(0, 1, 0), numerator: 2, denominator: 3,
                error: .notIncoming),
        Refusal(name: "zero direction", direction: point(0, 0, 0), normal: point(0, 1, 0), numerator: 2,
                denominator: 3, error: .zero(.direction)),
        Refusal(name: "zero normal", direction: point(1, -1, 0), normal: point(0, 0, 0), numerator: 2,
                denominator: 3, error: .zero(.normal)),
        Refusal(name: "ratio zero", direction: point(1, -1, 0), normal: point(0, 1, 0), numerator: 0,
                denominator: 3, error: .ratio(.numerator)),
        Refusal(name: "ratio large", direction: point(1, -1, 0), normal: point(0, 1, 0), numerator: 2,
                denominator: 1_025, error: .ratio(.denominator)),
        Refusal(name: "component", direction: point(32_769, -1, 0), normal: point(0, 1, 0), numerator: 2,
                denominator: 3, error: .component(.direction)),
    ]

    /// Runs the kernel and returns the refusal, or nil when it succeeds (plain catch, CI rule).
    private static func refusal(_ direction: GridPoint, _ normal: GridPoint, _ p: Int, _ q: Int) -> RefractionError? {
        do {
            _ = try LatticeRefraction(direction: direction, normal: normal, numerator: p, denominator: q)
            return nil
        } catch {
            return error
        }
    }

    /// The closed-form refracted direction p·N·d − (p·s + √K)·n in `Double` (not normalized).
    private static func closedForm(_ d: GridPoint, _ n: GridPoint, _ p: Int, _ q: Int) -> [Double] {
        let dv: [Double] = [Double(d.x), Double(d.y), Double(d.z)]
        let nv: [Double] = [Double(n.x), Double(n.y), Double(n.z)]
        let bigD: Double = dv[0] * dv[0] + dv[1] * dv[1] + dv[2] * dv[2]
        let bigN: Double = nv[0] * nv[0] + nv[1] * nv[1] + nv[2] * nv[2]
        let s: Double = dv[0] * nv[0] + dv[1] * nv[1] + dv[2] * nv[2]
        let pd: Double = Double(p)
        let qd: Double = Double(q)
        let k: Double = qd * qd * bigD * bigN - pd * pd * (bigD * bigN - s * s)
        let root: Double = k > 0 ? k.squareRoot() : 0
        var result: [Double] = [0, 0, 0]
        for i in 0..<3 {
            result[i] = pd * bigN * dv[i] - (pd * s + root) * nv[i]
        }
        return result
    }

    /// The sine of the angle between `q` and `exact` (the angle to first order; all angles here are below 1e-4).
    private static func angleError(_ q: GridPoint, _ exact: [Double]) -> Double {
        let u: [Double] = [Double(q.x), Double(q.y), Double(q.z)]
        let cx: Double = u[1] * exact[2] - u[2] * exact[1]
        let cy: Double = u[2] * exact[0] - u[0] * exact[2]
        let cz: Double = u[0] * exact[1] - u[1] * exact[0]
        let nu: Double = (u[0] * u[0] + u[1] * u[1] + u[2] * u[2]).squareRoot()
        let ne: Double = (exact[0] * exact[0] + exact[1] * exact[1] + exact[2] * exact[2]).squareRoot()
        return (cx * cx + cy * cy + cz * cz).squareRoot() / (nu * ne)
    }

    /// The stated bound 1 / (2²¹·q·√(D·N)) + √3·2⁻¹⁶, with the model's 1.0001 slack for the `Double` measurement.
    private static func angleBound(_ d: GridPoint, _ n: GridPoint, _ q: Int) -> Double {
        let bigD: Double = Double(d.x * d.x + d.y * d.y + d.z * d.z)
        let bigN: Double = Double(n.x * n.x + n.y * n.y + n.z * n.z)
        let first: Double = 1.0 / (2_097_152.0 * Double(q) * (bigD * bigN).squareRoot())
        let second: Double = Double(3).squareRoot() / 65_536.0
        return 1.0001 * (first + second)
    }

    private static func largestMagnitude(_ g: GridPoint) -> Int {
        max(abs(g.x), max(abs(g.y), abs(g.z)))
    }

    // MARK: - Constants

    @Test func limitsAreStated() {
        #expect(LatticeRefraction.componentLimit == 32_768)
        #expect(LatticeRefraction.ratioLimit == 1_024)
        #expect(LatticeRefraction.directionScale == 32_768)
        #expect(RefractionField.allCases.count == 4)
        #expect(RefractionField.direction.rawValue == "direction")
    }

    // MARK: - Fixtures and golden hash

    @Test func fixturesMatchTheModel() throws {
        for fixture in Self.fixtures {
            let result: LatticeRefraction = try LatticeRefraction(
                direction: fixture.direction, normal: fixture.normal,
                numerator: fixture.numerator, denominator: fixture.denominator)
            #expect(result.reflection == fixture.reflection, "\(fixture.name)")
            if let expected: GridPoint = fixture.refracted {
                #expect(result.outcome == .refracted(expected), "\(fixture.name)")
                #expect(Self.largestMagnitude(expected) == LatticeRefraction.directionScale, "\(fixture.name)")
            } else {
                #expect(result.outcome == .totalInternalReflection, "\(fixture.name)")
            }
            #expect(result.canonicalBytes.count == 56, "\(fixture.name)")
        }
    }

    @Test func fixturesStayWithinTheAngleBound() throws {
        var worst: Double = 0
        for fixture in Self.fixtures {
            let result: LatticeRefraction = try LatticeRefraction(
                direction: fixture.direction, normal: fixture.normal,
                numerator: fixture.numerator, denominator: fixture.denominator)
            guard case .refracted(let q) = result.outcome else { continue }
            let exact: [Double] = Self.closedForm(fixture.direction, fixture.normal, fixture.numerator,
                                                  fixture.denominator)
            let error: Double = Self.angleError(q, exact)
            let bound: Double = Self.angleBound(fixture.direction, fixture.normal, fixture.denominator)
            #expect(error <= bound, "\(fixture.name) \(error) > \(bound)")
            worst = max(worst, error / bound)
        }
        print("LatticeRefraction fixtures worst angle error / bound: \(worst)")
    }

    @Test func goldenHash() throws {
        var bytes: [UInt8] = []
        for fixture in Self.fixtures {
            let result: LatticeRefraction = try LatticeRefraction(
                direction: fixture.direction, normal: fixture.normal,
                numerator: fixture.numerator, denominator: fixture.denominator)
            bytes.append(contentsOf: result.canonicalBytes)
        }
        let hash: String = StableHash.sha256Hex(bytes)
        print("LatticeRefraction K4 hash \(hash)")
        #expect(hash == "bc34a3407f872dd5d18b445fb4c4b2e8058ad48204a80e52805894cf4e43562a")
    }

    @Test func canonicalBytesLayout() throws {
        let tir: LatticeRefraction = try LatticeRefraction(
            direction: Self.point(1, -1, 0), normal: Self.point(0, 1, 0), numerator: 3, denominator: 2)
        var expected: [UInt8] = [UInt8](repeating: 0, count: 56)
        expected[0] = 1
        expected[32] = 1
        expected[40] = 1
        #expect(tir.canonicalBytes == expected)
        let mirror: LatticeRefraction = try LatticeRefraction(
            direction: Self.point(0, -5, 0), normal: Self.point(0, 1, 0), numerator: 2, denominator: 3)
        let bytes: [UInt8] = mirror.canonicalBytes
        // Q = (0, −32768, 0): bytes 16 … 23 hold −32,768 little-endian.
        #expect(Array(bytes[16..<24]) == [0x00, 0x80, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
    }

    // MARK: - Refusals

    @Test func refusalsNameTheirField() {
        for refusal in Self.refusals {
            let error: RefractionError? = Self.refusal(refusal.direction, refusal.normal, refusal.numerator,
                                                       refusal.denominator)
            #expect(error == refusal.error, "\(refusal.name)")
        }
    }

    @Test func refusalOrderIsComponentRatioZeroIncoming() {
        // Every rule broken at once: the component check wins, direction before normal.
        let big: GridPoint = Self.point(0, -32_769, 0)
        let zero: GridPoint = Self.point(0, 0, 0)
        #expect(Self.refusal(big, big, 0, 0) == .component(.direction))
        #expect(Self.refusal(zero, big, 0, 0) == .component(.normal))
        #expect(Self.refusal(zero, zero, 0, 0) == .ratio(.numerator))
        #expect(Self.refusal(zero, zero, 1, 1_025) == .ratio(.denominator))
        #expect(Self.refusal(zero, zero, 1, 1) == .zero(.direction))
        #expect(Self.refusal(Self.point(1, 0, 0), zero, 1, 1) == .zero(.normal))
        #expect(Self.refusal(Self.point(Int.min, 0, 0), zero, 1, 1) == .component(.direction))
        #expect(Self.refusal(Self.point(1, -1, 0), Self.point(0, 1, 0), 1_024, 1_024) == nil)
        #expect(Self.refusal(Self.point(32_768, 32_768, -32_768), Self.point(32_768, 32_768, -32_768),
                             1_024, 1) == .notIncoming)
    }

    @Test func extremeAntiParallelInputPassesStraightThrough() throws {
        // d = −n at the component limit with η = 1,024: K = q²·D·N, the largest magnitudes, no trap.
        let result: LatticeRefraction = try LatticeRefraction(
            direction: Self.point(-32_768, -32_768, 32_768), normal: Self.point(32_768, 32_768, -32_768),
            numerator: 1_024, denominator: 1)
        #expect(result.outcome == .refracted(Self.point(-32_768, -32_768, 32_768)))
        let n: Int = 3 * 32_768 * 32_768
        #expect(result.reflection == Self.point(n * 32_768, n * 32_768, -n * 32_768))
    }

    // MARK: - The 1,296-case verdict grid (analysis A5)

    @Test func verdictGridMatchesTheExactTestAndTheReference() throws {
        let ratios: [(Int, Int)] = [(3, 2), (5, 3), (2, 1), (121, 50)]
        // Total-internal-reflection counts per ratio from the model's 50-digit reference (r04f03_model.py k4()).
        let referenceCounts: [Int] = [256, 264, 288, 308]
        let normal: GridPoint = Self.point(0, 1, 0)
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        var total: Int = 0
        var disagreements: Int = 0
        var violations: Int = 0
        var worst: Double = 0
        var counts: [Int] = [0, 0, 0, 0]
        for dx in -4...4 {
            for dz in -4...4 {
                for dy in -4...(-1) {
                    for r in 0..<ratios.count {
                        let p: Int = ratios[r].0
                        let q: Int = ratios[r].1
                        let d: GridPoint = Self.point(dx, dy, dz)
                        let bigD: Int = dx * dx + dy * dy + dz * dz
                        let exactTIR: Bool = p * p * (dx * dx + dz * dz) > q * q * bigD
                        total += 1
                        let result: LatticeRefraction = try LatticeRefraction(
                            direction: d, normal: normal, numerator: p, denominator: q)
                        switch result.outcome {
                        case .totalInternalReflection:
                            counts[r] += 1
                            if !exactTIR { disagreements += 1 }
                        case .refracted(let lattice):
                            if exactTIR { disagreements += 1 }
                            if Self.largestMagnitude(lattice) != LatticeRefraction.directionScale { violations += 1 }
                            let exact: [Double] = Self.closedForm(d, normal, p, q)
                            let error: Double = Self.angleError(lattice, exact)
                            let bound: Double = Self.angleBound(d, normal, q)
                            if error > bound { violations += 1 }
                            worst = max(worst, error / bound)
                        }
                        let mirror: GridPoint = Self.point(dx, -dy, dz)
                        if result.reflection != mirror { violations += 1 }
                    }
                }
            }
        }
        let elapsed: Duration = clock.now - start
        print("LatticeRefraction grid: \(total) cases, \(disagreements) disagreements, \(violations) violations, "
              + "worst angle error / bound \(worst), \(elapsed)")
        #expect(total == 1_296)
        #expect(disagreements == 0)
        #expect(violations == 0)
        #expect(counts == referenceCounts)
        #expect(worst <= 1.0)
    }

    // MARK: - Internal helpers

    @Test func squareRootNearestSmallAndLarge() {
        #expect(LatticeRefraction.squareRootNearest(0) == 0)
        #expect(LatticeRefraction.squareRootNearest(1) == 1)
        #expect(LatticeRefraction.squareRootNearest(2) == 1)
        #expect(LatticeRefraction.squareRootNearest(3) == 2)
        let top: UInt128 = (UInt128(1) << 124) - 1
        // √(2¹²⁴ − 1) = 2⁶² − ε: nearest is 2⁶².
        #expect(LatticeRefraction.squareRootNearest(top) == UInt128(1) << 62)
        #expect(LatticeRefraction.squareRootNearest(UInt128.max) == UInt128(1) << 64)
    }

    @Test func squareRootNearestAroundSquares() {
        let roots: [UInt128] = [2, 3, 10, 1_000, 65_535, 4_294_967_295, (UInt128(1) << 61) + 12_345,
                                (UInt128(1) << 62) - 1]
        for m in roots {
            let square: UInt128 = m * m
            #expect(LatticeRefraction.squareRootNearest(square) == m)
            #expect(LatticeRefraction.squareRootNearest(square - 1) == m)
            #expect(LatticeRefraction.squareRootNearest(square + 1) == m)
            // m² + m is below (m + ½)², m² + m + 1 above it.
            #expect(LatticeRefraction.squareRootNearest(square + m) == m)
            #expect(LatticeRefraction.squareRootNearest(square + m + 1) == m + 1)
        }
    }

    @Test func roundedQuotientTiesAwayFromZero() {
        #expect(LatticeRefraction.roundedQuotient(5, 2) == 3)
        #expect(LatticeRefraction.roundedQuotient(-5, 2) == -3)
        #expect(LatticeRefraction.roundedQuotient(3, 2) == 2)
        #expect(LatticeRefraction.roundedQuotient(-3, 2) == -2)
        #expect(LatticeRefraction.roundedQuotient(7, 3) == 2)
        #expect(LatticeRefraction.roundedQuotient(-7, 3) == -2)
        #expect(LatticeRefraction.roundedQuotient(8, 3) == 3)
        #expect(LatticeRefraction.roundedQuotient(-8, 3) == -3)
        #expect(LatticeRefraction.roundedQuotient(0, 7) == 0)
        let big: Int128 = Int128(1) << 95
        #expect(LatticeRefraction.roundedQuotient(big + 1, 2) == (Int128(1) << 94) + 1)
        #expect(LatticeRefraction.roundedQuotient(-big - 1, 2) == -(Int128(1) << 94) - 1)
    }
}
