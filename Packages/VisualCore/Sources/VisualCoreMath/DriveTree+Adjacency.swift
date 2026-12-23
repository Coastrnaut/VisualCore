// DriveTree+Adjacency — feature R03-G16-01 T-R03G1601-005 (contract
// specs/r03-g16-01-domain-rules-normalized-action-cont/contracts/color-vaults-core.md; research S2). The pairs of
// nodes that touch in a nested layout: every parent with each of its children and every two children of one parent.
// Color Vaults draws its walls from them; shared and game-free (owner reuse ruling 2026-12-03). Roots are never
// paired. Exact integer arithmetic only; standard library only (no Foundation). Pure, deterministic, value semantics.

extension DriveTree {
    /// Every parent–child pair and every pair of nodes sharing a parent, as (lower, higher) node indices, sorted by
    /// lower then higher. Roots are never paired with each other.
    ///
    /// Range: each pair has 0 ≤ lower < higher < ``count``; no pair repeats; empty for zero or one node. The link signs
    /// do not change the result. A node with c children contributes c parent–child pairs and c · (c − 1) / 2 sibling
    /// pairs. Deterministic; cost O(count²) at most (O(count + pairs) plus a sort of each node's short list).
    public func adjacentPairs() -> [(lower: Int, higher: Int)] {
        var children: [[Int]] = Array(repeating: [], count: count)
        for node in 0 ..< count {
            if let parent: Int = parents[node] { children[parent].append(node) }
        }
        var pairs: [(lower: Int, higher: Int)] = []
        for lower in 0 ..< count {
            var highers: [Int] = children[lower]
            if let parent: Int = parents[lower] {
                for sibling in children[parent] where sibling > lower { highers.append(sibling) }
            }
            highers.sort()
            for higher in highers { pairs.append((lower: lower, higher: higher)) }
        }
        return pairs
    }
}
