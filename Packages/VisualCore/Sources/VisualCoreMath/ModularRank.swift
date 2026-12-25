// ModularRank — feature R03-G13-03 T-R03G1303-005 (contract
// specs/r03-g13-03-procedural-level-compiler-and-autho/contracts/modular-rank-transpose.md, section
// "VisualCoreMath/ModularRank.swift"). Exact linear algebra over the integers modulo n: the rank of an integer matrix
// over the prime field GF(p), and whether its columns are independent over Zₙ (no non-zero vector x with rows · x ≡ 0
// (mod n)). Lifted here because every round-three constraint-grid game asks the same column-independence question
// (research.md D1). Pure, deterministic, exact integer arithmetic.

/// Rank and column independence of integer matrices modulo an integer.
///
/// A matrix is given as its rows, each an `[Int]` of the same length (the column count). Entries may be any `Int`,
/// negative or large; they are reduced into 0 ..< modulus first, so no intermediate value exceeds modulus² and the
/// arithmetic never overflows. Moduli are limited to 2 ... 46,340 (the largest m with m² below 2³¹), so the same
/// results hold on any Swift integer width. Deterministic; no allocation beyond one copy of the matrix.
public enum ModularRank {
    /// The largest modulus either function accepts: 46,340, the largest m with m² < 2³¹.
    private static let largestModulus: Int = 46_340

    /// The rank of `rows` over GF(prime), with every entry reduced into 0 ..< prime first.
    ///
    /// Range: nil when `prime` < 2, `prime` > 46,340, `prime` is not prime, or the rows have different
    /// lengths. An empty matrix (no rows, or rows of no columns) has rank 0. Otherwise the result is in
    /// 0 ... min(row count, column count).
    /// Cost: O(r · c · min(r, c)) for r rows and c columns, plus O(√prime) for the primality check.
    /// Determinism: exact Gaussian elimination in integer arithmetic; the same input gives the same result.
    public static func rank(_ rows: [[Int]], modulo prime: Int) -> Int? {
        guard isPrime(prime) else { return nil }
        guard let columns: Int = columnCount(rows) else { return nil }
        return eliminatedRank(rows, columns: columns, prime: prime)
    }

    /// True when no non-zero vector x of Zₙ^c (c the column count) has rows · x ≡ 0 (mod n), the columns being then
    /// independent over Zₙ; computed as rank == c over GF(p) for every distinct prime p dividing n.
    ///
    /// Why the primes suffice: write n = ∏ pᵉ. By the Chinese remainder theorem Zₙ ≅ ∏ Z_{pᵉ}, so a non-zero kernel
    /// vector modulo n exists exactly when one exists modulo some pᵉ. Modulo a prime power: if y ≢ 0 (mod p) has
    /// rows · y ≡ 0 (mod p), then x = p^{e−1} · y is non-zero modulo pᵉ and rows · x ≡ 0 (mod pᵉ). Conversely, if
    /// x ≢ 0 (mod pᵉ) is a kernel vector, let pᵏ (k < e) be the largest power of p dividing every entry of x and
    /// x = pᵏ · y; then rows · y ≡ 0 (mod p^{e−k}), hence modulo p, and y ≢ 0 (mod p). So Z_{pᵉ} has a kernel
    /// vector exactly when GF(p) does, that is when the rank over GF(p) is below c.
    ///
    /// Range: nil when n < 2, n > 46,340 or the rows have different lengths. A matrix of no columns
    /// (including one of no rows, whose column count is 0) gives true; rows of c ≥ 1 columns with rank below c give
    /// false.
    /// Cost: O(√n) to factor n plus O(r · c · min(r, c)) per distinct prime factor (at most 6 below the limit).
    /// Determinism: exact integer arithmetic; the same input gives the same result.
    public static func columnsIndependent(_ rows: [[Int]], modulo n: Int) -> Bool? {
        guard n >= 2, n <= largestModulus else { return nil }
        guard let columns: Int = columnCount(rows) else { return nil }
        if columns == 0 { return true }
        for prime in distinctPrimeFactors(of: n) {
            let rank: Int = eliminatedRank(rows, columns: columns, prime: prime)
            if rank < columns { return false }
        }
        return true
    }

    /// The common row length, 0 for no rows, or nil when two rows differ in length.
    private static func columnCount(_ rows: [[Int]]) -> Int? {
        guard let first: [Int] = rows.first else { return 0 }
        let columns: Int = first.count
        for row in rows where row.count != columns { return nil }
        return columns
    }

    /// Whether `value` is a prime in 2 ... 46,340, by trial division.
    private static func isPrime(_ value: Int) -> Bool {
        guard value >= 2, value <= largestModulus else { return false }
        if value < 4 { return true }
        if value % 2 == 0 { return false }
        var divisor: Int = 3
        while divisor * divisor <= value {
            if value % divisor == 0 { return false }
            divisor += 2
        }
        return true
    }

    /// The distinct prime factors of `value` (≥ 2) in increasing order, by trial division.
    private static func distinctPrimeFactors(of value: Int) -> [Int] {
        var factors: [Int] = []
        var remaining: Int = value
        var divisor: Int = 2
        while divisor * divisor <= remaining {
            if remaining % divisor == 0 {
                factors.append(divisor)
                while remaining % divisor == 0 { remaining /= divisor }
            }
            divisor += divisor == 2 ? 1 : 2
        }
        if remaining > 1 { factors.append(remaining) }
        return factors
    }

    /// `value` reduced into 0 ..< modulus; never overflows because |value % modulus| < modulus.
    private static func reduced(_ value: Int, _ modulus: Int) -> Int {
        let remainder: Int = value % modulus
        return remainder < 0 ? remainder + modulus : remainder
    }

    /// The inverse of `value` (1 ..< prime) modulo `prime`, by the extended Euclidean algorithm.
    private static func inverse(_ value: Int, _ prime: Int) -> Int {
        var oldRemainder: Int = value
        var remainder: Int = prime
        var oldCoefficient: Int = 1
        var coefficient: Int = 0
        while remainder != 0 {
            let quotient: Int = oldRemainder / remainder
            (oldRemainder, remainder) = (remainder, oldRemainder - quotient * remainder)
            (oldCoefficient, coefficient) = (coefficient, oldCoefficient - quotient * coefficient)
        }
        return reduced(oldCoefficient, prime)
    }

    /// The rank over GF(prime) of rectangular `rows` of `columns` entries; `prime` already validated.
    private static func eliminatedRank(_ rows: [[Int]], columns: Int, prime: Int) -> Int {
        if rows.isEmpty || columns == 0 { return 0 }
        var matrix: [[Int]] = []
        matrix.reserveCapacity(rows.count)
        for row in rows {
            var reducedRow: [Int] = []
            reducedRow.reserveCapacity(columns)
            for value in row { reducedRow.append(reduced(value, prime)) }
            matrix.append(reducedRow)
        }
        var rank: Int = 0
        for column in 0..<columns {
            if rank == matrix.count { break }
            var pivot: Int? = nil
            for row in rank..<matrix.count where matrix[row][column] != 0 {
                pivot = row
                break
            }
            guard let pivotRow: Int = pivot else { continue }
            matrix.swapAt(rank, pivotRow)
            let scale: Int = inverse(matrix[rank][column], prime)
            for entry in column..<columns {
                matrix[rank][entry] = matrix[rank][entry] * scale % prime
            }
            for row in (rank + 1)..<matrix.count {
                let factor: Int = matrix[row][column]
                if factor == 0 { continue }
                for entry in column..<columns {
                    let product: Int = factor * matrix[rank][entry] % prime
                    matrix[row][entry] = reduced(matrix[row][entry] - product, prime)
                }
            }
            rank += 1
        }
        return rank
    }
}
