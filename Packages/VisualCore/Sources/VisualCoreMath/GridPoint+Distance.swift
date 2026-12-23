// GridPoint+Distance — feature R03-G15-01 T-R03G1501-005 (contract
// specs/r03-g15-01-domain-rules-normalized-action-cont/contracts/interference-orchard-core.md; research S2). The
// Manhattan (taxicab) distance that `GridGraph.estimate(to:)`, Chrono Constellator's adjacency test and Interference
// Orchard's travel each write by hand, shared on the integer grid point (owner reuse ruling 2026-12-03). Differences,
// magnitudes and sums are checked, so an overflow answers nil instead of trapping. Exact integer arithmetic only.

extension GridPoint {
    /// The Manhattan distance |x − other.x| + |y − other.y| + |z − other.z| in grid units; nil when a difference, its
    /// magnitude or the sum overflows `Int`. Symmetric, 0 only for equal points, obeys the triangle inequality.
    ///
    /// Range: any coordinates; every pair of points within ±2⁶⁰ per axis has a distance (three magnitudes of at most
    /// 2⁶¹ sum below 2⁶³). A difference of exactly `Int.min` has no `Int` magnitude and gives nil. Exact and
    /// deterministic; cost O(1), no allocation.
    public func manhattanDistance(to other: GridPoint) -> Int? {
        guard let dx: Int = Self.axisDistance(x, other.x), let dy: Int = Self.axisDistance(y, other.y),
              let dz: Int = Self.axisDistance(z, other.z) else { return nil }
        let partial: (partialValue: Int, overflow: Bool) = dx.addingReportingOverflow(dy)
        if partial.overflow { return nil }
        let total: (partialValue: Int, overflow: Bool) = partial.partialValue.addingReportingOverflow(dz)
        if total.overflow { return nil }
        return total.partialValue
    }

    /// |a − b|, or nil when the difference overflows or is `Int.min` (no `Int` magnitude). Cost O(1).
    private static func axisDistance(_ a: Int, _ b: Int) -> Int? {
        let difference: (partialValue: Int, overflow: Bool) = a.subtractingReportingOverflow(b)
        if difference.overflow || difference.partialValue == Int.min { return nil }
        return abs(difference.partialValue)
    }
}
