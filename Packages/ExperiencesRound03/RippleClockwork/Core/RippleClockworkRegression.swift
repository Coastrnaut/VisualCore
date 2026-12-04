// RippleClockworkRegression — feature R03-G02-09 T-R03G0209-010 (agent F) (FR-R03G0209-001 … 003, 012;
// SC-R03G0209-001, 002; counterexample 2; analysis amendment A3; contract
// specs/r03-g02-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Ripple Clockwork curriculum: every stored witness is replayed as a player would play it, every level is re-solved,
// and each disagreement is returned as a shared `RegressionFailure` named "level <id> <part>".
//
// Parts, per catalog entry (id "rc-" and index + 1 in three digits): `witness` when the stored move count differs
// from the number of stored moves, or the play opened on the level refuses one of the moves (at ticks 0, 1, 2, …; a
// move of a control below the level's dial count is `turn(dial: control, by: delta)`, any other is
// `shift(selector: control − dials, by: delta)`, the mapping of `RippleClockworkReplay`) or the commit after them, or
// the commit does not leave the status solved, or the moves spent differ from the stored count; `budget` when the
// level's move budget is below the stored move count (the play then also refuses the last move, so `witness` comes
// with it); `fewest` when `RippleClockworkSolver.solve` at `defaultBudget` from the level's start does not give
// exactly the stored move count (undecided, unsolvable, a refused solve or a different count; a trivial start counts
// as 0 moves); `target` when the solver's target (the start for a trivial result) differs from the stored target, or
// the witness replay solved but its final settings differ from the stored target. Each part is reported at most once
// per level. Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the expected
// digest. Failures are sorted by level, then part. Integers and fixed strings only; no clock, no random source.
// R03-G03-09 T-R03G0309-007 (agent D): adopts the shared `RegressionCheck` (VisualCoreExperience) for the digest
// part, the per-entry part list and the sort; the replay and solve bodies stay here.
// R03-G04-09 T-R03G0409-009 (agent F): the witness replay runs through the shared `RegressionCheck.replay`; the
// move-to-action mapping and the count guard stay here.
import VisualCoreExperience
import VisualCoreSimulation

/// The regression check of the Ripple Clockwork curriculum (see the file header for the parts).
///
/// Deterministic: equal catalogs and digests give equal failures on every platform. Pure: nothing is stored, read or
/// written.
public enum RippleRegression {
    /// The pinned SHA-256 of the shipped curriculum (`ClockCurriculum.digest` of R03-G02-03): the one pin of the
    /// curriculum digest, equal to the value the R03-G02-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "e32f845485b4b54cb8f809625c7e437440819cd273508c84ed0051c454ed5d91"
    /// The catalog-wide item name of a digest failure: "catalog" (`RegressionCheck.catalogItem`). Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "target", "digest"]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``ClockCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts.
    ///
    /// Cost: one digest, plus per entry one replay of its moves and one solve within
    /// `RippleClockworkSolver.defaultBudget` work. Deterministic.
    public static func check(catalog: ClockCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest,
                                check: { (entry: ClockCurriculumEntry) -> [RegressionFailure] in check(entry: entry) })
    }

    /// The failures of one catalog entry (parts witness, budget, fewest and target), sorted by part; empty when the
    /// entry passes. The level name is the catalog id of `entry.index` ("rc-" and index + 1 in three digits).
    ///
    /// Cost: one replay of the entry's moves plus one solve within `RippleClockworkSolver.defaultBudget`.
    /// Deterministic.
    public static func check(entry: ClockCurriculumEntry) -> [RegressionFailure] {
        let id: String = ClockProgress.id(of: entry.index + 1)
        let replayed: ClockSettings? = replay(entry)
        var targetDiffers: Bool = false
        if let settings = replayed, settings != entry.target { targetDiffers = true }
        var fewestDiffers: Bool = false
        switch solved(entry.level) {
        case .some(let answer):
            if answer.moves != entry.moveCount { fewestDiffers = true }
            if answer.target != entry.target { targetDiffers = true }
        case .none:
            fewestDiffers = true
        }
        return RegressionCheck.entry(level: id, failing: [
            (part: "witness", failed: replayed == nil),
            (part: "budget", failed: entry.level.budget < entry.moveCount),
            (part: "fewest", failed: fewestDiffers),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The final settings of the entry's witness played as a player would (a fresh play, each move at ticks 0, 1,
    /// 2, … mapped by `RippleClockworkReplay.action(for:in:tick:)`, then one commit), or nil when the move count
    /// differs from the number of moves, an action is refused, the commit does not solve or the moves spent differ
    /// from the move count. Cost: O(moves) plus one judgement.
    static func replay(_ entry: ClockCurriculumEntry) -> ClockSettings? {
        guard entry.moves.count == entry.moveCount else { return nil }
        return RegressionCheck.replay(
            from: RippleClockworkPlay(level: entry.level), moves: entry.moves,
            action: { (move: ClockMove, tick: Int) -> RippleClockworkAction in
                RippleClockworkReplay.action(for: move, in: entry.level, tick: tick)
            },
            commit: { (tick: Int) -> RippleClockworkAction in .commit(tick: tick) },
            apply: { (play: inout RippleClockworkPlay, action: RippleClockworkAction)
                -> Result<RippleClockworkState, ActionRejected> in play.apply(action) },
            solved: { (play: RippleClockworkPlay) -> Bool in play.state.status == .solved },
            movesSpent: { (play: RippleClockworkPlay) -> Int in play.state.movesSpent },
            expected: entry.moveCount
        )?.state.settings
    }

    /// The fewest moves and target the solver finds from the level's start within its default budget, or nil when
    /// the result is undecided, unsolvable or the solve is refused. A trivial start gives 0 moves and the start
    /// settings (the trivial witness's target). Cost: one solve.
    static func solved(_ level: RippleClockworkLevel) -> (moves: Int, target: ClockSettings)? {
        let result: ClockSolveResult
        do {
            result = try RippleClockworkSolver.solve(level, budget: RippleClockworkSolver.defaultBudget)
        } catch {
            return nil
        }
        switch result {
        case .solved(let witness):
            return (witness.moveCount, witness.target)
        case .trivial:
            return (0, level.startSettings)
        case .unsolvable, .undecided:
            return nil
        }
    }
}
