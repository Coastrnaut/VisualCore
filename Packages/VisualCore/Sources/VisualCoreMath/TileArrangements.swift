// TileArrangements — feature R03-G12-01 T-R03G1201-005 (contract
// specs/r03-g12-01-domain-rules-normalized-action-cont/contracts/neon-mosaic-route-core.md, section
// "VisualCoreMath.TileArrangements"; research S1). The number of distinct orderings of a multiset of tiles, the
// multinomial n! / Π kᵢ!, lifted here so every tile, token or bead game bounds its state space with one rule. Computed
// as a product of binomials over the sorted multiplicities, each built exactly and compared with the caller's limit
// before every multiplication, so no intermediate overflows. Pure integer arithmetic, deterministic.

/// Counting of the distinct orderings (arrangements) of a list of items in which equal items are interchangeable.
///
/// A namespace without cases. Every function is pure, deterministic and exact integer arithmetic.
public enum TileArrangements {
    /// The number of distinct orderings of `items`: the multinomial n! / Π kᵢ! over the multiplicities kᵢ of equal
    /// items (n = `items.count`); 1 for an empty list. nil when the count exceeds `limit`, and nil for any
    /// `limit` < 0.
    ///
    /// Method: the multiplicities are sorted ascending (any order gives the same value; sorting makes the steps
    /// independent of hashing order) and the count is Π C(k₁ + … + kⱼ, kⱼ). Each binomial C(m, r) is built with
    /// r' = min(r, m − r) as C(m, i) = C(m, i − 1) · (m − i + 1) / i, reduced by a greatest common divisor first so
    /// every step is exact and no step exceeds its result; the binomials grow with i, so a step above `limit` ends the
    /// count with nil. The running product is compared with `limit` before every multiplication (and the
    /// multiplication is also overflow-checked), so nothing traps for any input, including `limit` = `Int.max`.
    /// Range: the result lies in 1 … `limit`. Cost: O(n) hashing plus O(m log m) for m distinct items, O(n log n) at
    /// most; deterministic.
    public static func count<Item: Hashable>(of items: [Item], limit: Int) -> Int? {
        guard limit >= 1 else { return nil }
        var multiplicityOf: [Item: Int] = [:]
        for item in items {
            multiplicityOf[item, default: 0] += 1
        }
        let multiplicities: [Int] = multiplicityOf.values.sorted()
        var product: Int = 1
        var total: Int = 0
        for multiplicity in multiplicities {
            total += multiplicity
            guard let factor: Int = binomial(total, multiplicity, limit: limit) else { return nil }
            // Compare before multiplying: product · factor > limit ⇔ factor > limit / product (integer division).
            guard factor <= limit / product else { return nil }
            let next: (partialValue: Int, overflow: Bool) = product.multipliedReportingOverflow(by: factor)
            guard !next.overflow, next.partialValue <= limit else { return nil }
            product = next.partialValue
        }
        return product
    }

    /// C(`n`, `r`) for 0 ≤ r ≤ n, or nil when it exceeds `limit` (≥ 1). Exact: each step reduces by the greatest
    /// common divisor before multiplying, so no intermediate exceeds the step's result. Cost: O(min(r, n − r) · log n).
    private static func binomial(_ n: Int, _ r: Int, limit: Int) -> Int? {
        let steps: Int = min(r, n - r)
        var value: Int = 1
        var i: Int = 1
        while i <= steps {
            // C(n, i) = C(n, i − 1) · (n − i + 1) / i; with g = gcd(C(n, i − 1), i), i / g divides n − i + 1.
            let divisor: Int = greatestCommonDivisor(value, i)
            let left: Int = value / divisor
            let right: Int = (n - i + 1) / (i / divisor)
            guard right <= limit / left else { return nil }
            let next: (partialValue: Int, overflow: Bool) = left.multipliedReportingOverflow(by: right)
            guard !next.overflow, next.partialValue <= limit else { return nil }
            value = next.partialValue
            i += 1
        }
        return value
    }

    /// The greatest common divisor of two positive integers (Euclid). Cost: O(log min(a, b)).
    private static func greatestCommonDivisor(_ a: Int, _ b: Int) -> Int {
        var x: Int = a
        var y: Int = b
        while y != 0 {
            let remainder: Int = x % y
            x = y
            y = remainder
        }
        return x
    }
}
