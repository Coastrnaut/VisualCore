// CyclicProfile+WeightedSum — feature R03-G15-01 T-R03G1501-005 (contract
// specs/r03-g15-01-domain-rules-normalized-action-cont/contracts/interference-orchard-core.md; research S1). The point
// form Σᵢ wᵢ · table[kᵢ mod n] that `harmonicSum` evaluates inside its loop and Interference Orchard needs at one spot
// with indices k · dᵢ + 2φᵢ that follow no single sample index, shared and game-free (owner reuse ruling 2026-12-03).
// Every product and sum is checked with the reporting-overflow operations, so an overflow answers nil instead of
// trapping. Exact integer arithmetic only; standard library only (no Foundation).

extension CyclicProfile {
    /// The weighted table sum Σᵢ weights[i] · table[indices[i] mod n], n = table.count, each index wrapped by
    /// `RingTurns.wrapped` (negative indices and indices beyond n allowed). nil for an empty table, lists of unequal
    /// length or an overflow; empty lists give 0. Exact and deterministic; cost O(terms).
    ///
    /// Range: any `Int` entries, weights and indices. An overflow in weights[i] · table[…] or in the running sum gives
    /// nil, never a trap. The terms are added in list order; the integer result does not depend on that order whenever
    /// no overflow occurs. Equal to entry x of ``harmonicSum(table:amplitudes:frequencies:offsets:)`` when
    /// indices[i] = frequencies[i] · x + offsets[i]. No allocation.
    public static func weightedSum(table: [Int], weights: [Int], indices: [Int]) -> Int? {
        let count: Int = table.count
        let terms: Int = weights.count
        guard count > 0, indices.count == terms else { return nil }
        var sum: Int = 0
        for term in 0..<terms {
            let entry: Int = table[RingTurns.wrapped(indices[term], count: count)]
            let product: (partialValue: Int, overflow: Bool) = weights[term].multipliedReportingOverflow(by: entry)
            if product.overflow { return nil }
            let total: (partialValue: Int, overflow: Bool) = sum.addingReportingOverflow(product.partialValue)
            if total.overflow { return nil }
            sum = total.partialValue
        }
        return sum
    }
}
