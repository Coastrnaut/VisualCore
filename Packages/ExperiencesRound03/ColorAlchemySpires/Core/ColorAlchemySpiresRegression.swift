// ColorAlchemySpiresRegression — feature R03-G05-09 T-R03G0509-013 (agent A) (FR-R03G0509-001 … 003;
// SC-R03G0509-001, 002; research §0, D2, D3; analysis amendment A3; data-model.md §RegressionFailure; contract
// specs/r03-g05-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Color Alchemy Spires curriculum: every stored witness is replayed as a player would play it, every level is
// re-solved, and each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (the level's id, "cas-" and index + 1 in three digits): `witness` when the stored move count
// differs from the stored move list's length, or the play opened on the level refuses one of the moves (a place `[cell,
// kind]` as `.place(cell:kind:tick:)`, a lift `[cell, -1]` as `.lift(cell:tick:)`, at ticks 0, 1, 2, …) or the commit
// after them, or the commit does not leave the status solved with exactly `moveCount` moves spent, or the final stacks
// differ from the stored target; `budget` when the level's move budget is below the stored move count; `fewest` when
// `ColorAlchemySpiresSolver.solve` at `defaultBudget` (1,000,000) from the level's start is refused, undecided or
// unsolvable, or its move count or changed-plinth count differs from the stored `moveCount` or `changedPlinths`;
// `moves` when the solver's move list differs from the stored `moves`; `unique` when the solver counts other than one
// solving stacking; `target` when the solver's target, or the replay's final stacks, differ from the stored target.
// `moves`, `unique` and the solver's `target` are judged only when the solve gives a witness (a trivial result's
// witness included). Each part is reported at most once per level. Catalog part: `digest` (level "catalog") when the
// catalog's recomputed digest differs from the expected digest. Failures are sorted by level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience: `catalog(_:digest:pinned:check:)` (the digest part,
// every entry, sorted), `entry(level:failing:)` (each part at most once, sorted) and `replay(from:moves:action:commit:
// apply:solved:movesSpent:expected:)` (the witness at ticks 0, 1, 2, …, then the commit). Modelled on Harmonic
// Archipelago (R03-G04-09). Integers and fixed strings only; no clock, no random source.

import VisualCoreExperience

/// The regression check of the Color Alchemy Spires curriculum (see the file header for the parts).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum SpireRegression {
    /// The pinned SHA-256 of the shipped curriculum (`SpireCurriculum.digest` of R03-G05-03): the one pin of the
    /// curriculum digest, equal to the value the R03-G05-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "9b05a9f4fd6cb3520afed89bcbd14310774162a2432b765fd076cf30ac9484a3"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "moves", "unique", "target",
                                         RegressionCheck.digestPart]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``SpireCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts. Built on
    /// ``RegressionCheck/catalog(_:digest:pinned:check:)`` (recomputed digest, then the expected one).
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of its moves and one solve within
    /// `ColorAlchemySpiresSolver.defaultBudget` (1,000,000) visited nodes. Deterministic.
    public static func check(catalog: SpireCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, moves, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the entry's level id ("cas-" and index + 1 in three digits).
    /// Built on ``RegressionCheck/entry(level:failing:)``.
    ///
    /// Cost: one replay of `moveCount` moves and one commit judgement, plus one solve within
    /// `ColorAlchemySpiresSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: SpireCurriculumEntry) -> [RegressionFailure] {
        let replayed: SpireStacks? = replay(entry)
        let targetReached: Bool = replayed == entry.target
        var targetDiffers: Bool = replayed != nil && !targetReached
        var fewest: Bool = true
        var moves: Bool = false
        var unique: Bool = false
        if let witness = solved(entry.level) {
            fewest = witness.moveCount != entry.moveCount || witness.changedPlinths != entry.changedPlinths
            moves = witness.moves != entry.moves
            unique = witness.solvingStackings != 1
            if witness.target != entry.target { targetDiffers = true }
        }
        return RegressionCheck.entry(level: entry.level.id, failing: [
            (part: "witness", failed: !targetReached),
            (part: "budget", failed: entry.level.budget < entry.moveCount),
            (part: "fewest", failed: fewest),
            (part: "moves", failed: moves),
            (part: "unique", failed: unique),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The play action of one stored move at `tick`: `.place(cell:kind:tick:)` for a place (stored `[cell, kind]`),
    /// `.lift(cell:tick:)` for a lift (stored `[cell, -1]`). Exact; O(1).
    static func action(_ move: SpireMove, tick: Int) -> ColorAlchemySpiresAction {
        switch move {
        case .place(let cell, let kind): .place(cell: cell, kind: kind, tick: tick)
        case .lift(let cell): .lift(cell: cell, tick: tick)
        }
    }

    /// The final stacks of the entry's witness played as a player would (a fresh play, each stored move at ticks 0,
    /// 1, 2, …, then one commit at the next tick), or nil when the move count differs from the move list's length, a
    /// move or the commit is refused, the commit does not solve or the moves spent differ from `moveCount`. The caller
    /// compares the stacks with the stored target. Built on
    /// ``RegressionCheck/replay(from:moves:action:commit:apply:solved:movesSpent:expected:)``.
    /// Cost: O(moves · (cells · heights + kinds)) plus one judgement.
    static func replay(_ entry: SpireCurriculumEntry) -> SpireStacks? {
        guard entry.moves.count == entry.moveCount else { return nil }
        let played: ColorAlchemySpiresPlay? = RegressionCheck.replay(
            from: ColorAlchemySpiresPlay(level: entry.level), moves: entry.moves,
            action: { (move: SpireMove, tick: Int) -> ColorAlchemySpiresAction in
                Self.action(move, tick: tick)
            },
            commit: { (tick: Int) -> ColorAlchemySpiresAction in .commit(tick: tick) },
            apply: { (play: inout ColorAlchemySpiresPlay, action: ColorAlchemySpiresAction)
                -> Result<ColorAlchemySpiresState, ActionRejected> in
                play.apply(action)
            },
            solved: { (play: ColorAlchemySpiresPlay) -> Bool in play.state.status == .solved },
            movesSpent: { (play: ColorAlchemySpiresPlay) -> Int in play.state.movesSpent },
            expected: entry.moveCount)
        return played?.state.stacks
    }

    /// The solver's witness from the level's start within `ColorAlchemySpiresSolver.defaultBudget` (a trivial
    /// result's witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: ColorAlchemySpiresLevel) -> SpireWitness? {
        let result: SpireSolverResult
        do {
            result = try ColorAlchemySpiresSolver.solve(level, start: nil,
                                                        budget: ColorAlchemySpiresSolver.defaultBudget)
        } catch {
            return nil
        }
        switch result {
        case .solved(let witness), .trivial(let witness):
            return witness
        case .unsolvable, .undecided:
            return nil
        }
    }
}
