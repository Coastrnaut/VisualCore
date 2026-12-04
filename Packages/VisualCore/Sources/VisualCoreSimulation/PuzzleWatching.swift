// PuzzleWatching — feature R03-G03-08 T-R03G0308-006 (agent B) (research D1; contracts/persistence.md
// §VisualCoreSimulation). The watching mode of a puzzle game, lifted from Ripple Clockwork's `ClockWatching`
// (R03-G02-08) and Harmonic Helix's `HelixWatching` (R03-G01-08) so every puzzle shares one shape: a
// ``SolutionWatch`` over a kept solution and the copy of the play it drives, a fresh play of the solution's level. A
// game supplies only its action and play types; the step that applies an action to the play is the game's closure.
// The play the player left is never touched: watching works on its own copy. Integers only; no clock, no random
// source.
import Foundation

/// Watching a kept solution: the ``SolutionWatch`` and the copy of the play its actions are applied to.
///
/// `Play` is the game's play value (a struct), started fresh on the solution's level by the game. Range: `index`
/// 0 … `count`. Cost: O(1) per member. Deterministic.
public struct PuzzleWatching<Action: TraceableAction, Play: Sendable>: Sendable {
    /// The kept solution being watched and the number of its actions applied.
    public var watch: SolutionWatch<Action>
    /// The copy of the level the solution is applied to.
    public var play: Play

    /// A watch `watch` driving `play`, normally `SolutionWatch(solution:)` (position 0) and a fresh play of the
    /// solution's level. Not checked. Cost: O(1). Deterministic.
    public init(watch: SolutionWatch<Action>, play: Play) {
        self.watch = watch
        self.play = play
    }

    /// The kept solution being watched.
    public var solution: KeptSolution<Action> { watch.solution }
    /// The watched level id.
    public var level: String { watch.solution.level }
    /// The number of actions applied so far (0 … ``count``).
    public var index: Int { watch.index }
    /// The solution's action count.
    public var count: Int { watch.count }
    /// The watching value shown and read aloud: "Step p of n" (``SolutionWatch/text``).
    public var text: String { watch.text }

    /// The watching after the next action is applied by `apply` to a copy of ``play``, or nil when every action was
    /// already applied (past the end). `apply` throws when the play refuses the action; the error is passed on and
    /// nothing is advanced. `self` is never changed (call sites assign the result). Cost: O(1) plus `apply`.
    /// Deterministic when `apply` is.
    public func stepped<Failure: Error>(apply: (inout Play, Action) throws(Failure) -> Void)
        throws(Failure) -> PuzzleWatching<Action, Play>? {
        guard let next = watch.next, let advanced = watch.advanced() else { return nil }
        var copy: PuzzleWatching<Action, Play> = self
        try apply(&copy.play, next)
        copy.watch = advanced
        return copy
    }
}

extension PuzzleWatching: Equatable where Play: Equatable {}
