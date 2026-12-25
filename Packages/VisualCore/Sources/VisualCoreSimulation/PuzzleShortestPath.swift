// PuzzleShortestPath — feature R03-G12-02 T-R03G1202-004 (agent A) (research S1, clarify Q1; contract
// specs/r03-g12-02-deterministic-solver-proof-and-repl/contracts/puzzle-shortest-path.md), tested by
// T-R03G1202-003. The breadth-first shortest move list over any `PuzzleRules`, shared: the start discovered and tested
// first, states expanded in discovery order, each state's moves in `moves(in:)` order, refused and known results
// skipped, every new state tested by the caller's goal at once, and the first-discovery parents giving the move list.
// It adds no rule and no judgement of its own. Game-free; no clock, no random source.

/// Why ``PuzzleShortestPath/search(_:from:budget:isGoal:)`` refused to start.
///
/// Cost: O(1) per member. Deterministic.
public enum ShortestPathError: ReasonCodedError, Sendable, Equatable {
    /// The budget is below 1; the payload is the budget.
    case budget(Int)

    /// The stable reason code: `vc.shortest.budget`.
    public var reasonCode: String {
        switch self {
        case .budget: "vc.shortest.budget"
        }
    }
}

/// The result of ``PuzzleShortestPath/search(_:from:budget:isGoal:)``. Every `explored` counts the discovered states,
/// the start included: 1 … the budget.
///
/// Deterministic: equal rules, start, budget and a deterministic goal give an equal outcome on every platform.
public enum ShortestPathOutcome<Rules: PuzzleRules>: Sendable, Equatable {
    /// A goal state was discovered. `moves` is the lexicographically first shortest move list from the start to any
    /// goal state (by index in each state's move list), empty when the start is a goal; `target` is the goal state it
    /// reaches; `explored` is the number of states discovered up to and including `target`.
    case found(moves: [Rules.Move], target: Rules.State, explored: Int)
    /// Every state reachable from the start was discovered within the budget and none is a goal; `explored` is the
    /// size of the reachable set.
    case exhausted(explored: Int)
    /// Discovering one more state would have exceeded the budget; `explored` equals the budget.
    case unfinished(explored: Int)
}

/// Shared, game-free breadth-first search for puzzle experiences: the shortest move list from a start to the first
/// state a caller's goal accepts. A pure function of its inputs.
public enum PuzzleShortestPath {
    /// Breadth-first search from `start`: the start is discovered first and tested; discovered states are expanded
    /// in discovery order, each state's moves in `rules.moves(in:)` order; a move whose `apply` is nil or reaches a
    /// discovered state is skipped; every newly discovered state records its parent and move and is tested by
    /// `isGoal` at once. `explored` counts discovered states, the start included, and never exceeds `budget`.
    /// The moves of `found` are the lexicographically first shortest list (by index in each state's move list).
    ///
    /// A new state found when `budget` states are already discovered ends the search with `unfinished(budget)`; it
    /// is neither recorded nor tested. A queue emptied without a goal gives `exhausted` with the reachable count.
    ///
    /// - Parameters:
    ///   - rules: The rules the moves come from; only `moves(in:)` and `apply(_:to:)` are used (not `isSolved`).
    ///   - start: The state to search from.
    ///   - budget: The most states to discover, the start included, ≥ 1.
    ///   - isGoal: The caller's goal; called once per discovered state, in discovery order, never escaping.
    /// - Returns: `found`, `exhausted` or `unfinished`.
    /// - Throws: `.budget(budget)` when `budget` < 1, before any work and without calling `isGoal`.
    /// - Complexity: O(explored · (branching + state hashing)) plus the cost of `moves(in:)`, `apply` and `isGoal`;
    ///   memory one entry per discovered state (the state, its index, its parent and its move), plus the move list.
    ///   Deterministic, as ``PuzzleRules`` are pure, provided `isGoal` is.
    public static func search<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, budget: Int,
                                                  isGoal: (Rules.State) -> Bool)
        throws(ShortestPathError) -> ShortestPathOutcome<Rules> {
        guard budget >= 1 else { throw .budget(budget) }
        if isGoal(start) { return .found(moves: [], target: start, explored: 1) }
        var states: [Rules.State] = [start]
        var index: [Rules.State: Int] = [start: 0]
        var parents: [Int] = [-1]
        var arrivals: [Rules.Move?] = [nil]
        var head: Int = 0
        while head < states.count {
            let current: Rules.State = states[head]
            let currentIndex: Int = head
            head += 1
            for move in rules.moves(in: current) {
                guard let next: Rules.State = rules.apply(move, to: current) else { continue }
                if index[next] != nil { continue }
                if states.count == budget { return .unfinished(explored: budget) }
                let nextIndex: Int = states.count
                states.append(next)
                index[next] = nextIndex
                parents.append(currentIndex)
                arrivals.append(move)
                if isGoal(next) {
                    return .found(moves: movePath(to: nextIndex, parents: parents, arrivals: arrivals),
                                  target: next, explored: states.count)
                }
            }
        }
        return .exhausted(explored: states.count)
    }

    /// The moves from the start (index 0) to the state at `target`, read back along the parent chain and reversed
    /// into play order. O(path length).
    private static func movePath<Move>(to target: Int, parents: [Int], arrivals: [Move?]) -> [Move] {
        var reversed: [Move] = []
        var cursor: Int = target
        while cursor > 0 {
            if let move: Move = arrivals[cursor] { reversed.append(move) }
            cursor = parents[cursor]
        }
        return Array(reversed.reversed())
    }
}
