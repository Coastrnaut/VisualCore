// PuzzleReplay — feature R03-G06-02 T-R03G0602-003 (FR-R03G0602-010, 011; second-pass clarification 5;
// contracts/gradient-locksmith-solver.md), tested by T-R03G0602-002. The replay loop the round-three puzzle games
// wrote by hand, shared: the `FingerprintChain` digest of a value-type play over a list of actions, and the state a
// `PuzzleRules` reaches by a list of moves. Game-free; no clock, no random source.

/// Shared, game-free replay helpers for puzzle experiences: a replay digest over any value-type play and the state
/// reached by a move list under any ``PuzzleRules``. Both are pure functions of their inputs.
public enum PuzzleReplay {
    /// The ``FingerprintChain`` digest (SHA-256, 64 lower-case hexadecimal digits) of `fingerprint(start)`, then of
    /// `fingerprint(play)` after `apply` of each action of `actions` in order, so `actions.count + 1` fingerprints.
    /// An action that `apply` refuses (leaving the play unchanged) still appends a fingerprint, which then repeats the
    /// previous one; an empty `actions` hashes the start alone. Any action list is allowed.
    ///
    /// Deterministic: the same start, actions and closures give the same digest in every process and on every
    /// platform, provided `apply` and `fingerprint` are deterministic. Cost O(actions · (apply + fingerprint)) plus
    /// hashing linear in the total fingerprint length. Neither closure escapes.
    ///
    /// - Parameters:
    ///   - start: The play before the first action; copied, never mutated.
    ///   - actions: The actions to apply in order.
    ///   - apply: Applies one action to the play in place (a refusal leaves it as it was).
    ///   - fingerprint: The state fingerprint of a play.
    /// - Returns: The digest of the `actions.count + 1` fingerprints.
    public static func digest<Play, Action>(from start: Play, actions: [Action],
                                            apply: (inout Play, Action) -> Void,
                                            fingerprint: (Play) -> String) -> String {
        var play: Play = start
        var chain: FingerprintChain = FingerprintChain()
        chain.append(fingerprint(play))
        for action in actions {
            apply(&play, action)
            chain.append(fingerprint(play))
        }
        return chain.digest
    }

    /// The state `rules` reaches from `start` by applying `moves` in order, or nil at the first move that
    /// `rules.moves(in:)` does not list for the current state (compared with `==`) or that `rules.apply(_:to:)`
    /// refuses; `start` itself for an empty `moves`. Moves after the first failing one are not looked at.
    ///
    /// Deterministic, as ``PuzzleRules`` are pure. Cost O(moves · (moves(in:) + apply)), the listing check being linear
    /// in the number of legal moves.
    ///
    /// - Parameters:
    ///   - rules: The rules to replay under.
    ///   - moves: The moves to apply in order.
    ///   - start: The state before the first move.
    /// - Returns: The reached state, or nil when a move is not listed or is refused.
    public static func replayed<Rules: PuzzleRules>(_ rules: Rules, moves: [Rules.Move],
                                                    from start: Rules.State) -> Rules.State? {
        var state: Rules.State = start
        for move in moves {
            guard rules.moves(in: state).contains(move) else { return nil }
            guard let next: Rules.State = rules.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }
}
