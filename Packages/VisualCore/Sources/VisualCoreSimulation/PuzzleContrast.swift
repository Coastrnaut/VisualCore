// PuzzleContrast — feature R03-G07-02 T-R03G0702-004 (clarification on the repeated contrast search; research D11;
// contracts/bessel-fountain-solver.md), tested by T-R03G0702-003. The contrast search the round-three puzzle solvers
// wrote by hand, shared: the first accepted move from a solved target whose result no longer solves, with the reason
// the game gives. Game-free; no clock, no random source.

/// Shared, game-free contrast search for puzzle experiences: one move away from a target, the first result that fails
/// and why. A pure function of its inputs.
public enum PuzzleContrast {
    /// The first move of `rules.moves(in: target)`, in that order, that `rules.apply(_:to:)` accepts and whose result
    /// `reason` judges failing (non-nil), together with that reason. Moves that `apply` refuses are skipped, wherever
    /// they are listed. Nil when every accepted move still solves (`reason` nil for each result) and when
    /// `moves(in:)` lists no move. Moves after the first failing one are not looked at.
    ///
    /// Deterministic, as ``PuzzleRules`` are pure, provided `reason` is. Cost O(moves · (apply + reason)) plus one
    /// `moves(in:)`. The closure does not escape.
    ///
    /// - Parameters:
    ///   - rules: The rules the moves come from.
    ///   - target: The state to move away from, usually a solved one.
    ///   - reason: The game's judgement of a state: nil when it solves, otherwise why it fails.
    /// - Returns: The first failing move and its reason, or nil.
    public static func first<Rules: PuzzleRules, Reason>(_ rules: Rules, from target: Rules.State,
                                                         reason: (Rules.State) -> Reason?)
        -> (move: Rules.Move, reason: Reason)? {
        for move in rules.moves(in: target) {
            guard let next: Rules.State = rules.apply(move, to: target) else { continue }
            if let why: Reason = reason(next) { return (move: move, reason: why) }
        }
        return nil
    }
}
