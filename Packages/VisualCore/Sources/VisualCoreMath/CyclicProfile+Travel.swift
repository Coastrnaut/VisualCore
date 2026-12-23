// CyclicProfile+Travel — feature R03-G18-01 T-R03G1801-004 (contract
// specs/r03-g18-01-domain-rules-normalized-action-cont/contracts/wavefront-weaver-core.md, section "VisualCoreMath";
// research S1; FR-004). The travel index k · d + o of a wave of wave number k that has travelled d cells from a source
// of phase offset o, shared and game-free (owner reuse ruling 2026-12-03): Wavefront Weaver reads it at every cell,
// and Interference Orchard's private `tableIndex` (k · d + 2 · phase) is a candidate second user. Product and sum are
// checked with the reporting-overflow operations, so an overflow answers nil instead of trapping. Exact integer
// arithmetic only; standard library only (no Foundation).

extension CyclicProfile {
    /// The travel index waveNumber · distance + offset, unwrapped: the caller reduces it to a table index with
    /// `RingTurns.wrapped(_:count:)` or passes it to ``weightedSum(table:weights:indices:)``, which wraps it.
    ///
    /// Range: any `Int` wave number, distance and offset (negative values allowed). nil when the product
    /// waveNumber · distance or the sum with `offset` overflows `Int`, never a trap; every other result is the exact
    /// integer value (so `Int.max` and `Int.min` themselves are returned when reached exactly). Users: Wavefront
    /// Weaver's arrivals (R03-G18); Interference Orchard's private `tableIndex` may adopt it later. Exact and
    /// deterministic; cost O(1); no allocation.
    public static func travelIndex(waveNumber: Int, distance: Int, offset: Int) -> Int? {
        let product: (partialValue: Int, overflow: Bool) = waveNumber.multipliedReportingOverflow(by: distance)
        if product.overflow { return nil }
        let total: (partialValue: Int, overflow: Bool) = product.partialValue.addingReportingOverflow(offset)
        if total.overflow { return nil }
        return total.partialValue
    }
}
