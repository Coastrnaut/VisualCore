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
    ///   memory per discovered state: the state once, a 4-byte parent index, a 4-byte move index, its 8-byte hash
    ///   and two to four 4-byte slots (an open-addressing table of indexes into the state list, at most half full),
    ///   plus the move list. The moves of the found path are read back from `moves(in:)` of each parent.
    ///   Deterministic, as ``PuzzleRules`` are pure, provided `isGoal` is.
    public static func search<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, budget: Int,
                                                  isGoal: (Rules.State) -> Bool)
        throws(ShortestPathError) -> ShortestPathOutcome<Rules> {
        guard budget >= 1 else { throw .budget(budget) }
        if isGoal(start) { return .found(moves: [], target: start, explored: 1) }
        var states: [Rules.State] = [start]
        var table: StateTable = StateTable()
        table.insert(index: 0, hash: start.hashValue)
        var parents: [Int32] = [-1]
        var arrivals: [Int32] = [-1]
        var head: Int = 0
        while head < states.count {
            let current: Rules.State = states[head]
            let currentIndex: Int = head
            head += 1
            let moves: [Rules.Move] = rules.moves(in: current)
            for (moveIndex, move) in moves.enumerated() {
                guard let next: Rules.State = rules.apply(move, to: current) else { continue }
                let hash: Int = next.hashValue
                if table.contains(hash: hash, where: { states[$0] == next }) { continue }
                if states.count == budget { return .unfinished(explored: budget) }
                let nextIndex: Int = states.count
                states.append(next)
                table.insert(index: nextIndex, hash: hash)
                parents.append(Int32(truncatingIfNeeded: currentIndex))
                arrivals.append(Int32(truncatingIfNeeded: moveIndex))
                if isGoal(next) {
                    return .found(moves: movePath(rules, to: nextIndex, states: states, parents: parents,
                                                  arrivals: arrivals),
                                  target: next, explored: states.count)
                }
            }
        }
        return .exhausted(explored: states.count)
    }

    /// The moves from the start (index 0) to the state at `target`, read back along the parent chain (each move
    /// re-listed by `moves(in:)` of its parent and picked by its index) and reversed into play order.
    /// O(path length · the cost of `moves(in:)`).
    private static func movePath<Rules: PuzzleRules>(_ rules: Rules, to target: Int, states: [Rules.State],
                                                     parents: [Int32], arrivals: [Int32]) -> [Rules.Move] {
        var reversed: [Rules.Move] = []
        var cursor: Int = target
        while cursor > 0 {
            let parent: Int = Int(parents[cursor])
            reversed.append(rules.moves(in: states[parent])[Int(arrivals[cursor])])
            cursor = parent
        }
        return Array(reversed.reversed())
    }

    /// The visited set of the search: an open-addressing table (linear probing) of indexes into the state list,
    /// keyed by the states' hash values, kept at most half full and doubled when it would pass that. Equality is
    /// decided by the caller's closure on the stored state, so a hash collision never merges two states.
    /// Memory 4 bytes per slot and 8 per stored hash. Deterministic in its answers: Swift's per-process hash seed
    /// changes only the slot order, never which states are found or their discovery order.
    private struct StateTable {
        private var slots: [Int32] = Array(repeating: -1, count: 16)
        private var hashes: [Int] = []
        private var count: Int = 0

        /// Whether a stored state with this hash satisfies `matches` (the caller compares the stored state).
        func contains(hash: Int, where matches: (Int) -> Bool) -> Bool {
            let mask: Int = slots.count - 1
            var slot: Int = hash & mask
            while true {
                let stored: Int32 = slots[slot]
                if stored < 0 { return false }
                if hashes[Int(stored)] == hash && matches(Int(stored)) { return true }
                slot = (slot + 1) & mask
            }
        }

        /// Stores the state index `index` (the next index, in order) under `hash`, doubling the table first when it
        /// would be more than half full.
        mutating func insert(index: Int, hash: Int) {
            hashes.append(hash)
            count += 1
            if count * 2 > slots.count { grow() } else { place(index: index, hash: hash) }
        }

        private mutating func place(index: Int, hash: Int) {
            let mask: Int = slots.count - 1
            var slot: Int = hash & mask
            while slots[slot] >= 0 { slot = (slot + 1) & mask }
            slots[slot] = Int32(truncatingIfNeeded: index)
        }

        private mutating func grow() {
            slots = Array(repeating: -1, count: slots.count * 2)
            for stored in 0..<hashes.count { place(index: stored, hash: hashes[stored]) }
        }
    }
}
