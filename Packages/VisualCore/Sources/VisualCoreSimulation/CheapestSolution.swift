// CheapestSolution — feature R03-G07-02 T-R03G0702-004 (clarification on the repeated keeper; research D10;
// contracts/bessel-fountain-solver.md), tested by T-R03G0702-002. The keeper of the cheapest solution that the
// round-three puzzle solvers wrote by hand as a private `Tracker`, shared: the solution vector of least total cost,
// then fewest changed positions, the first of a tie kept. Game-free; no clock, no random source.

/// Keeps the cheapest of the solution vectors a search records: the least total cost, then the fewest positions
/// changed from the start, and of an equal pair the first recorded. Solutions recorded in odometer order therefore keep
/// the lexicographically least among ties. It also counts the accepted records and the fewest changed positions seen.
///
/// A value type: copying it copies the kept state. Deterministic: the same records in the same order give the same
/// state on every platform.
public struct CheapestSolution: Sendable, Equatable {
    /// The start value of each position, against which changed positions are counted. Any values; `record` refuses
    /// every vector when its count differs from `costs.count`.
    public let start: [Int]
    /// The cost of each value of each position: `costs[p][v]` is what value `v` costs at position `p`, so the values
    /// allowed at `p` are 0 ..< `costs[p].count`. Any integers; sums are taken without overflow checks beyond Swift's.
    public let costs: [[Int]]
    /// The kept vector: nil before the first accepted record, otherwise one value per position.
    public private(set) var best: [Int]?
    /// The total cost Σ `costs[p][best[p]]` of the kept vector; `Int.max` before the first accepted record.
    public private(set) var bestCost: Int
    /// The positions where the kept vector differs from `start` (0 … positions); `Int.max` before the first accepted
    /// record.
    public private(set) var bestChanged: Int
    /// The fewest changed positions over every accepted record (0 … positions), which may be below `bestChanged` when
    /// a costlier vector changes fewer positions; `Int.max` before the first accepted record.
    public private(set) var fewestChanged: Int
    /// The number of accepted records (0 or more); refused records are not counted.
    public private(set) var recorded: Int

    /// A keeper with nothing kept yet: `best` nil, `bestCost`, `bestChanged` and `fewestChanged` `Int.max`,
    /// `recorded` 0. The inputs are not checked here: `record` refuses what does not fit. Cost O(1) beyond copying
    /// the arrays' references.
    ///
    /// - Parameters:
    ///   - start: The start value of each position.
    ///   - costs: Per position, the cost of each allowed value.
    public init(start: [Int], costs: [[Int]]) {
        self.start = start
        self.costs = costs
        self.best = nil
        self.bestCost = Int.max
        self.bestChanged = Int.max
        self.fewestChanged = Int.max
        self.recorded = 0
    }

    /// Records the solution `values`, one value per position.
    ///
    /// Returns false, and changes nothing, when `values.count ≠ start.count`, `start.count ≠ costs.count`, or some
    /// `values[p]` lies outside 0 ..< `costs[p].count`. Otherwise returns true, counts the record, lowers
    /// `fewestChanged` to the vector's changed positions when smaller, and keeps the vector when nothing is kept yet
    /// or (cost, changed) is strictly smaller than (`bestCost`, `bestChanged`) in lexicographic order, so the first
    /// of an equal pair stays kept.
    ///
    /// Deterministic. Cost O(positions).
    ///
    /// - Parameter values: The solution's value at each position.
    /// - Returns: Whether the record was accepted.
    @discardableResult
    public mutating func record(_ values: [Int]) -> Bool {
        guard values.count == start.count, start.count == costs.count else { return false }
        var cost: Int = 0
        var changed: Int = 0
        for position in 0..<values.count {
            let value: Int = values[position]
            guard value >= 0, value < costs[position].count else { return false }
            cost += costs[position][value]
            if value != start[position] { changed += 1 }
        }
        recorded += 1
        if changed < fewestChanged { fewestChanged = changed }
        if best != nil {
            if cost > bestCost { return true }
            if cost == bestCost && changed >= bestChanged { return true }
        }
        best = values
        bestCost = cost
        bestChanged = changed
        return true
    }
}
