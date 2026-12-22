// CellGrid+Region — feature R03-G12-01 T-R03G1201-005 (contract
// specs/r03-g12-01-domain-rules-normalized-action-cont/contracts/neon-mosaic-route-core.md, section
// "VisualCoreMath.CellGrid.isConnected"). Whether a set of cells forms one 4-connected region of a ``CellGrid``, the
// check every grid game makes on its open squares, lifted here so no game keeps a private flood. A breadth-first
// flood over ``CellGrid/neighbours(of:)`` restricted to the set. Pure, deterministic.

extension CellGrid {
    /// True when `cells` is non-empty, every cell lies inside the grid (0 ..< ``count``), and the cells form one region
    /// under the 4-neighbourhood of ``neighbours(of:)`` restricted to `cells`; false otherwise (cells touching only at
    /// a corner are not connected).
    ///
    /// Method: a breadth-first flood from the smallest cell, stepping only onto cells of the set; true exactly when it
    /// reaches every cell. Any `Int` values are accepted (−1, ``count`` and beyond give false). Deterministic; cost
    /// O(|cells|) time and memory.
    public func isConnected(_ cells: Set<Int>) -> Bool {
        guard let start: Int = cells.min() else { return false }
        for cell in cells where !contains(cell) {
            return false
        }
        var reached: Set<Int> = [start]
        var queue: [Int] = [start]
        var head: Int = 0
        while head < queue.count {
            let cell: Int = queue[head]
            head += 1
            for neighbour in neighbours(of: cell) where cells.contains(neighbour) && !reached.contains(neighbour) {
                reached.insert(neighbour)
                queue.append(neighbour)
            }
        }
        return reached.count == cells.count
    }
}
