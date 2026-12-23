// CyclicProfile+Harmonics — feature R03-G14-01 T-R03G1401-005 (contract
// specs/r03-g14-01-domain-rules-normalized-action-cont/contracts/surface-sonata-core.md; research S1). The summed
// table profile Σᵢ aᵢ · table[(fᵢ · x + oᵢ) mod n] that Polar Waveglass (offset −twist), Sinewave Sculptor (offset p)
// and Surface Sonata (offset 2φ) each compute, shared and game-free (owner reuse ruling 2026-12-03). Every product and
// sum is checked with the reporting-overflow operations, so an overflow answers nil instead of trapping. Exact integer
// arithmetic only; standard library only (no Foundation).

extension CyclicProfile {
    /// The profile Σᵢ amplitudes[i] · table[(frequencies[i] · x + offsets[i]) mod n] at every x in 0 ..< n, n =
    /// table.count, the index wrapped by `RingTurns.wrapped` (negative offsets allowed). nil for an empty table,
    /// lists of unequal length or an overflow; an empty term list gives n zeros. Exact and deterministic; cost
    /// O(n · terms).
    ///
    /// Range: any `Int` entries, amplitudes, frequencies and offsets; the result has `table.count` entries, entry x
    /// being the sum above. An overflow in frequencies[i] · x + offsets[i], in amplitudes[i] · table[…] or in the
    /// running sum gives nil, never a trap. The terms are added in list order; the integer result does not depend on
    /// that order whenever no overflow occurs. One result array, no other allocation.
    public static func harmonicSum(table: [Int], amplitudes: [Int], frequencies: [Int], offsets: [Int]) -> [Int]? {
        let count: Int = table.count
        let terms: Int = amplitudes.count
        guard count > 0, frequencies.count == terms, offsets.count == terms else { return nil }
        var result: [Int] = []
        result.reserveCapacity(count)
        for x in 0..<count {
            var sum: Int = 0
            for term in 0..<terms {
                let scaled: (partialValue: Int, overflow: Bool) = frequencies[term].multipliedReportingOverflow(by: x)
                if scaled.overflow { return nil }
                let shifted: (partialValue: Int, overflow: Bool) =
                    scaled.partialValue.addingReportingOverflow(offsets[term])
                if shifted.overflow { return nil }
                let entry: Int = table[RingTurns.wrapped(shifted.partialValue, count: count)]
                let product: (partialValue: Int, overflow: Bool) =
                    amplitudes[term].multipliedReportingOverflow(by: entry)
                if product.overflow { return nil }
                let total: (partialValue: Int, overflow: Bool) = sum.addingReportingOverflow(product.partialValue)
                if total.overflow { return nil }
                sum = total.partialValue
            }
            result.append(sum)
        }
        return result
    }
}
