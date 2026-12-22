// CellGrid+Pairs — feature R03-G13-01 T-R03G1301-005 (contract
// specs/r03-g13-01-domain-rules-normalized-action-cont/contracts/spectrum-garden-core.md, section
// "VisualCoreMath.CellGrid.pairs(between:and:)"; research S1). The neighbour pairs of a ``CellGrid`` with one cell in
// each of two cell sets (lamps and flowers, or one set twice for the pairs inside it), lifted here so no game keeps a
// private pair filter. A walk over ``CellGrid/pairs`` keeping the pairs that join the two sets. Pure, deterministic.

extension CellGrid {
    /// The pairs of ``pairs`` with one cell in `a` and the other in `b`, in ``pairs`` order (row-major, east before
    /// south), each kept as (smaller, larger). Cells of `a` or `b` outside the grid (−1, ``count`` and beyond) are
    /// ignored. With `a == b` it is the neighbour pairs inside one set; swapping `a` and `b` gives the same list; an
    /// empty set gives an empty list.
    ///
    /// Method: walk ``pairs`` and keep a pair when (first ∈ a and second ∈ b) or (first ∈ b and second ∈ a); a pair
    /// is kept once. Deterministic; cost O(rows · columns) time, O(result) memory.
    public func pairs(between a: Set<Int>, and b: Set<Int>) -> [CellPair] {
        if a.isEmpty || b.isEmpty { return [] }
        var result: [CellPair] = []
        for pair in pairs {
            let forward: Bool = a.contains(pair.first) && b.contains(pair.second)
            if forward || (b.contains(pair.first) && a.contains(pair.second)) {
                result.append(pair)
            }
        }
        return result
    }
}
