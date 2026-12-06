// GuideHintRoute — feature R03-G06-07 T-R03G0607-003 (agent A) (research D2; contracts/guide.md §L1; plan §Hint
// route). The hint dispatch that Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
// Alchemy Spires each held as their own copy, lifted so that Gradient Locksmith is not the sixth: below hint level 1
// no hint; an ended play names its end; otherwise the game's solver runs once and its outcome is routed to "press
// Check", "no answer in time", "no answer at all", "not enough moves" or a solving witness at the capped ladder level.
// A game maps its solver's result onto ``GuideSolveOutcome`` and the route onto its own hint enum and sentences; what
// a witness hint names (a cell, a turn, a target) stays with the game. Pure functions of their inputs; no clock, no
// random source.

/// What a game's bounded solver found from the current position, without the game's payloads.
///
/// Range: any witness. Cost: O(1) to build and compare (plus the witness's own `==`). Deterministic. Equatable when
/// `Witness` is.
public enum GuideSolveOutcome<Witness: Sendable>: Sendable {
    /// A solving witness from the current position.
    case solved(Witness)
    /// The current position already meets the goal: committing it solves the level.
    case trivial
    /// The search proved that no answer exists from the current position.
    case unsolvable
    /// The search budget ran out before an answer or a proof was found.
    case undecided
}

extension GuideSolveOutcome: Equatable where Witness: Equatable {}

/// How a play ended, for the plays that have: solved, or failed with the game's failure.
///
/// Range: any failure. Cost: O(1). Deterministic.
public enum GuidePlayEnd<Failure: Sendable & Equatable>: Sendable, Equatable {
    /// The play is solved.
    case solved
    /// The play failed with `Failure` (e.g. no moves left).
    case failed(Failure)
}

/// The route of one hint request: which kind of hint a game shows, before the game words it.
///
/// Range: `witness` levels 1 … ``HintLadder/maximumLevel``. Cost: O(1) to build and compare (plus the payloads' own
/// `==`). Deterministic. Equatable when `Witness` is (`Failure` always is).
public enum GuideHintRoute<Witness: Sendable, Failure: Sendable & Equatable>: Sendable {
    /// No hint: the ladder level is below 1.
    case none
    /// The play is already solved.
    case solvedAlready
    /// The play has failed with the given failure.
    case failed(Failure)
    /// The current position already solves the level: the player should press Check.
    case ready
    /// The solver's budget ran out, or the solver refused (threw): no answer is claimed.
    case undecided
    /// The solver proved that no answer exists from the current position.
    case unsolvable
    /// An answer exists, but its cost exceeds the moves left.
    case notEnoughMoves
    /// A solving witness that fits the moves left, shown at `level`, 1 … ``HintLadder/maximumLevel``.
    case witness(Witness, level: Int)

    /// The route of a hint request at hint level `ladderLevel` (the shared `HintLadder.level`).
    ///
    /// In order: `ladderLevel` < 1 → ``none``; `ended` `.solved` → ``solvedAlready``; `ended` `.failed(f)` →
    /// ``failed(_:)`` with `f`; otherwise `solve()` runs exactly once: a throw or `.undecided` → ``undecided``,
    /// `.unsolvable` → ``unsolvable``, `.trivial` → ``ready``, `.solved(w)` → ``notEnoughMoves`` when `cost(w)` >
    /// `movesLeft`, else ``witness(_:level:)`` with `w` at `min(ladderLevel, HintLadder.maximumLevel)`. `solve` is
    /// not called below level 1 or for an ended play; `cost` is called at most once, only for a solved outcome.
    ///
    /// Range: any `ladderLevel` (above 3 is taken as 3), any `movesLeft` (a negative count refuses every witness of
    /// non-negative cost). Cost: one `solve()` plus one `cost(_:)` at most, plus O(1). Deterministic when `solve` and
    /// `cost` are.
    public static func route(ladderLevel: Int, ended: GuidePlayEnd<Failure>?, movesLeft: Int,
                             cost: (Witness) -> Int,
                             solve: () throws -> GuideSolveOutcome<Witness>) -> GuideHintRoute {
        guard ladderLevel >= 1 else { return .none }
        switch ended {
        case .solved?: return .solvedAlready
        case .failed(let failure)?: return .failed(failure)
        case nil: break
        }
        let outcome: GuideSolveOutcome<Witness>
        do {
            outcome = try solve()
        } catch {
            // A refusing solver claims no answer.
            return .undecided
        }
        switch outcome {
        case .undecided: return .undecided
        case .unsolvable: return .unsolvable
        case .trivial: return .ready
        case .solved(let witness):
            if cost(witness) > movesLeft { return .notEnoughMoves }
            return .witness(witness, level: min(ladderLevel, HintLadder.maximumLevel))
        }
    }
}

extension GuideHintRoute: Equatable where Witness: Equatable {}
