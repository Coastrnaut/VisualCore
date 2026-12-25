// PuzzleWalk — feature R03-G12-03 T-R03G1203-007 (clarification 7; contracts/grid-symmetry-walk.md), tested by
// T-R03G1203-006. The seeded walk a procedural level compiler uses to move a target state by n legal moves, never
// straight back to the state it just left. Game-free: any `PuzzleRules`, one `SeededRandom` draw per step.

/// A shared, game-free seeded walk over any ``PuzzleRules``: a list of legal moves drawn one per step with a
/// ``SeededRandom``, never returning to the state the walk was in just before its last move.
public enum PuzzleWalk {
    /// A walk of exactly `steps` moves from `start`, or nil when none can be drawn.
    ///
    /// Each step lists `rules.moves(in:)` for the current state, in their order, and keeps the moves whose
    /// `rules.apply(_:to:)` result is non-nil and is not the state the walk was in just before its last move (the
    /// first step keeps every move with a non-nil result). When none is kept the walk returns nil; otherwise one kept
    /// move is drawn with `random.int(0 ... count − 1)`, appended, and the walk advances to its result.
    ///
    /// Ranges: `steps` below 0 gives nil and `steps == 0` gives `[]`, both without drawing. A non-nil result has
    /// `steps` moves, and `PuzzleReplay.replayed(rules, moves: result, from: start)` is non-nil (every move is listed
    /// and accepted in the state it is applied to).
    ///
    /// Deterministic: the same rules, start, steps and `random` give the same result and leave `random` in the same
    /// state, as ``PuzzleRules`` are pure. Exactly one `random.int` draw per completed step; a walk that fails at
    /// step k has made k − 1 draws. Cost O(steps · (moves(in:) + count · apply)), count being the number of listed
    /// moves of a state.
    ///
    /// - Parameters:
    ///   - rules: The rules to walk under.
    ///   - start: The state before the first move.
    ///   - steps: The number of moves to draw.
    ///   - random: The random source; advanced by one `int` draw per step.
    /// - Returns: The drawn moves in order, or nil when `steps` is negative or a step has no kept move.
    public static func walk<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, steps: Int,
                                                random: inout SeededRandom) -> [Rules.Move]? {
        guard steps >= 0 else { return nil }
        var result: [Rules.Move] = []
        result.reserveCapacity(steps)
        var state: Rules.State = start
        var previous: Rules.State? = nil
        for _ in 0 ..< steps {
            var kept: [(move: Rules.Move, next: Rules.State)] = []
            for move in rules.moves(in: state) {
                guard let next: Rules.State = rules.apply(move, to: state) else { continue }
                if let previous, next == previous { continue }
                kept.append((move: move, next: next))
            }
            guard !kept.isEmpty else { return nil }
            let chosen: (move: Rules.Move, next: Rules.State) = kept[random.int(0 ... kept.count - 1)]
            result.append(chosen.move)
            previous = state
            state = chosen.next
        }
        return result
    }
}
