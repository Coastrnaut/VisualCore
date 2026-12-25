// CyclicProfile+Rests — feature R03-G14-03 T-R03G1403-005 (contract
// specs/r03-g14-03-procedural-level-compiler-and-autho/contracts/shared-steps.md, section "CyclicProfile+Rests.swift";
// tests in CyclicProfileRestsTests). The rest map of a closed integer profile: where a marker dropped at each index
// comes to rest under the steepest strict descent, or nil where it teeters on a ridge. Shared and game-free (owner
// reuse ruling 2026-12-03): Surface Sonata's level compiler reads it as a geometry key and a probe of the target
// membrane. Defined through ``CyclicProfile/descent(_:from:)`` so the two can never drift. Exact integer comparisons
// only; standard library only (no Foundation).

extension CyclicProfile {
    /// The rest of the strict steepest descent from every index of a closed profile; nil where that descent teeters.
    ///
    /// Range: any `Int` values (heights are compared, never subtracted, so no overflow is possible). Fewer than 3
    /// values give `[]`. Otherwise the result has exactly `values.count` entries, and entry i is nil when
    /// `descent(values, from: i)` teeters (both neighbours of i lower by the same amount) and that descent's
    /// ``CyclicDescent/rest`` (an index in 0 ..< values.count) otherwise. Exact and deterministic: the same values give
    /// the same map on every run and platform. Cost O(values.count²) at most (one descent per index, each at most
    /// values.count steps); one result array plus each descent's path.
    public static func rests(_ values: [Int]) -> [Int?] {
        let count: Int = values.count
        guard count >= 3 else { return [] }
        var result: [Int?] = []
        result.reserveCapacity(count)
        for start in 0..<count {
            guard let walk: CyclicDescent = descent(values, from: start) else {
                preconditionFailure("descent is defined for every start of a profile of at least 3 values")
            }
            result.append(walk.teeters ? nil : walk.rest)
        }
        return result
    }
}
