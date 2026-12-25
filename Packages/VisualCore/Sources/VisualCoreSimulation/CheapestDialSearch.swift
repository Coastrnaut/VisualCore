// CheapestDialSearch — feature R03-G11-02 T-R03G1102-003 (research S1, clarify Q1; contract
// specs/r03-g11-02-deterministic-solver-proof-and-repl/contracts/sinewave-sculptor-solver.md), tested by
// T-R03G1102-002. The search-and-keep step that the round-three dial solvers composed by hand (Standing Wave Garden
// first): the cost rows of a list of rings and lines (RingTurns), the shared product search with every solution
// recorded into the shared keeper of the cheapest solution, and the single moves from the start to the kept vector.
// It adds no rule of its own: the game's constraints come in through `violated`. Game-free; no clock, no random
// source.
import VisualCoreMath

/// The result of ``CheapestDialSearch/run(sizes:start:wraps:budget:keepLimit:violated:)``: the shared search's
/// outcome unchanged, and the cheapest solution kept from it with its single moves from the start.
///
/// Deterministic: equal inputs and a deterministic `violated` give an equal outcome on every platform.
public struct CheapestDialOutcome: Sendable {
    /// The outcome of ``ProductSearch/run(domainSizes:budget:keepLimit:violated:onSolution:)``, unchanged: work,
    /// whether the search finished, the saturating solution count and the refutation certificate.
    public let search: ProductSearchOutcome
    /// The kept solution, one domain index per entry: the least total cost from the start, then the fewest changed
    /// entries, the first in odometer order of an equal pair; nil when the search recorded no solution (for an
    /// unfinished search, none before it stopped).
    public let best: [Int]?
    /// The total cost of ``best`` over the cost rows (ring or line distance from the start per entry), ≥ 0; 0 when
    /// ``best`` is nil.
    public let bestCost: Int
    /// The number of entries in which ``best`` differs from the start, 0 … the entry count; 0 when ``best`` is nil.
    public let bestChanged: Int
    /// The single moves from the start to ``best`` from ``RingTurns/steps(from:to:sizes:wraps:)``: entry by entry in
    /// index order, each delta +1 or −1, as many moves as ``bestCost``; nil exactly when ``best`` is nil.
    public let steps: [(index: Int, delta: Int)]?

    /// Stores the parts as given. O(1) plus the copies.
    init(search: ProductSearchOutcome, best: [Int]?, bestCost: Int, bestChanged: Int,
         steps: [(index: Int, delta: Int)]?) {
        self.search = search
        self.best = best
        self.bestCost = bestCost
        self.bestChanged = bestChanged
        self.steps = steps
    }
}

/// The cheapest solution of a product of dials (rings that wrap and lines that stop at their ends) under a game's
/// constraints, by exhaustive search in odometer order, with the moves that reach it.
public enum CheapestDialSearch {
    /// Searches every setting of `sizes` with ``ProductSearch/run(domainSizes:budget:keepLimit:violated:onSolution:)``
    /// and keeps the cheapest solution with ``CheapestSolution`` over the rows of
    /// ``RingTurns/costRows(from:sizes:wraps:)``.
    ///
    /// Returns nil, before any work and without calling `violated`, exactly when
    /// `RingTurns.costRows(from: start, sizes: sizes, wraps: wraps)` is nil: unequal lengths, a size below 1 or a
    /// start index outside 0 ..< size. Otherwise every solution the search finds is recorded into the keeper, and
    /// for a finished or unfinished search alike the outcome carries the keeper's best, cost and changed count, and
    /// the best vector's ``RingTurns/steps(from:to:sizes:wraps:)``.
    ///
    /// - Parameters:
    ///   - sizes: the domain size of each entry, ≥ 1, at most ``ProductSearch/maxVariables`` entries.
    ///   - start: the start domain index of each entry, in 0 ..< `sizes[v]`.
    ///   - wraps: per entry, true for a ring (a ±1 turn wraps), false for a line.
    ///   - budget: the most search nodes to visit, ≥ 1.
    ///   - keepLimit: the most certificate entries to keep, ≥ 0.
    ///   - violated: the first violated constraint of a prefix of domain indices, or nil; called once per visited
    ///     node, never escaping.
    /// - Returns: the outcome, or nil for malformed dials.
    /// - Throws: the shared search's ``ProductSearchError`` unchanged (budget below 1, negative keep limit, more
    ///   than ``ProductSearch/maxVariables`` entries).
    /// - Complexity: the search's O(work × entries) plus the closure's cost, plus O(Σ sizes) for the rows and
    ///   O(entries + Σ steps) for the moves. Deterministic for a deterministic `violated`.
    public static func run(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?) throws(ProductSearchError) -> CheapestDialOutcome? {
        guard let costs = RingTurns.costRows(from: start, sizes: sizes, wraps: wraps) else { return nil }
        var keeper: CheapestSolution = CheapestSolution(start: start, costs: costs)
        let search: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: budget, keepLimit: keepLimit, violated: violated,
            onSolution: { (values: [Int]) -> Void in _ = keeper.record(values) })
        guard let best = keeper.best else {
            return CheapestDialOutcome(search: search, best: nil, bestCost: 0, bestChanged: 0, steps: nil)
        }
        // The search yields only indices inside their domains, so the moves exist whenever a best is kept.
        let steps: [(index: Int, delta: Int)]? = RingTurns.steps(from: start, to: best, sizes: sizes, wraps: wraps)
        return CheapestDialOutcome(search: search, best: best, bestCost: keeper.bestCost,
                                   bestChanged: keeper.bestChanged, steps: steps)
    }
}
