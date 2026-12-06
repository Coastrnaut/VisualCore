// GradientLocksmithRegression — feature R03-G06-09 T-R03G0609-008 (agent A) (FR-R03G0609-001 … 003;
// SC-R03G0609-001, 002; research §0, D2, D3; analysis amendment A3; data-model.md §RegressionFailure; contract
// specs/r03-g06-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Gradient Locksmith curriculum: every stored witness is replayed as a player would play it, every level is re-solved,
// and each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (the level's id, "gl-" and index + 1 in three digits): `witness` when the stored turn count
// differs from the stored turn list's length, or the play opened on the level refuses one of the turns (each stored
// `LockMove` as `.turn(wheel:direction:control:tick:)` with the canonical control `wheel.<wheel>`, at ticks 0, 1, 2,
// …) or the commit after them (control `commit`), or the commit does not leave the status solved with exactly
// `turnCount` moves spent, or the final offsets differ from the stored target; `budget` when the level's move budget
// is below the stored turn count; `fewest` when `GradientLocksmithSolver.solve` at `defaultBudget` (1,000,000) from the
// level's start is refused, undecided or unsolvable, or its turn count or changed-wheel count differs from the stored
// `turnCount` or `changedWheels`; `moves` when the solver's turn list differs from the stored `turns`; `unique` when
// the solver counts other than one opening setting; `target` when the solver's target, or the replay's final offsets,
// differ from the stored target. `moves`, `unique` and the solver's `target` are judged only when the solve gives a
// witness (a trivial result's witness included). Each part is reported at most once per level. Catalog part: `digest`
// (level "catalog") when the catalog's recomputed digest differs from the expected digest. Failures are sorted by
// level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience: `catalog(_:digest:pinned:check:)` (the digest part,
// every entry, sorted), `entry(level:failing:)` (each part at most once, sorted) and `replay(from:moves:action:commit:
// apply:solved:movesSpent:expected:)` (the witness at ticks 0, 1, 2, …, then the commit). Modelled on Color Alchemy
// Spires (R03-G05-09). Integers and fixed strings only; no clock, no random source.

import VisualCoreExperience

/// The regression check of the Gradient Locksmith curriculum (see the file header for the parts).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum LockRegression {
    /// The pinned SHA-256 of the shipped curriculum (`LockCurriculum.digest` of R03-G06-03): the one pin of the
    /// curriculum digest, equal to the value the R03-G06-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "86a647185391f4b99ed1193fc8267f733a5542d9b90bf9c411e54df80a36cc80"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "moves", "unique", "target",
                                         RegressionCheck.digestPart]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``LockCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts. Built on
    /// ``RegressionCheck/catalog(_:digest:pinned:check:)`` (recomputed digest, then the expected one).
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of its turns and one solve within
    /// `GradientLocksmithSolver.defaultBudget` (1,000,000) visited nodes. Deterministic.
    public static func check(catalog: LockCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, moves, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the entry's level id ("gl-" and index + 1 in three digits).
    /// Built on ``RegressionCheck/entry(level:failing:)``.
    ///
    /// Cost: one replay of `turnCount` turns and one commit judgement, plus one solve within
    /// `GradientLocksmithSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: LockCurriculumEntry) -> [RegressionFailure] {
        let replayed: LockOffsets? = replay(entry)
        let targetReached: Bool = replayed == entry.target
        var targetDiffers: Bool = replayed != nil && !targetReached
        var fewest: Bool = true
        var moves: Bool = false
        var unique: Bool = false
        if let witness = solved(entry.level) {
            fewest = witness.turnCount != entry.turnCount || witness.changedWheels != entry.changedWheels
            moves = witness.turns != entry.turns
            unique = witness.openingSettings != 1
            if witness.target != entry.target { targetDiffers = true }
        }
        return RegressionCheck.entry(level: entry.level.id, failing: [
            (part: "witness", failed: !targetReached),
            (part: "budget", failed: entry.level.budget < entry.turnCount),
            (part: "fewest", failed: fewest),
            (part: "moves", failed: moves),
            (part: "unique", failed: unique),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The play action of one stored turn at `tick`: `.turn(wheel:direction:control:tick:)` with the canonical
    /// control `wheel.<wheel>` (``GradientLocksmithAction/controlID(wheel:)``; the play refuses any other). Exact;
    /// O(digits).
    static func action(_ move: LockMove, tick: Int) -> GradientLocksmithAction {
        .turn(wheel: move.wheel, direction: move.direction,
              control: GradientLocksmithAction.controlID(wheel: move.wheel), tick: tick)
    }

    /// The final offsets of the entry's witness played as a player would (a fresh play, each stored turn at ticks 0,
    /// 1, 2, …, then one commit at the next tick), or nil when the turn count differs from the turn list's length, a
    /// turn or the commit is refused, the commit does not solve or the moves spent differ from `turnCount`. The
    /// caller compares the offsets with the stored target. Built on
    /// ``RegressionCheck/replay(from:moves:action:commit:apply:solved:movesSpent:expected:)``.
    /// Cost: O(turns · wheels · depth) plus one judgement.
    static func replay(_ entry: LockCurriculumEntry) -> LockOffsets? {
        guard entry.turns.count == entry.turnCount else { return nil }
        let played: GradientLocksmithPlay? = RegressionCheck.replay(
            from: GradientLocksmithPlay(level: entry.level), moves: entry.turns,
            action: { (move: LockMove, tick: Int) -> GradientLocksmithAction in
                Self.action(move, tick: tick)
            },
            commit: { (tick: Int) -> GradientLocksmithAction in .commit(control: "commit", tick: tick) },
            apply: { (play: inout GradientLocksmithPlay, action: GradientLocksmithAction)
                -> Result<GradientLocksmithState, ActionRejected> in
                play.apply(action)
            },
            solved: { (play: GradientLocksmithPlay) -> Bool in play.state.status == .solved },
            movesSpent: { (play: GradientLocksmithPlay) -> Int in play.state.movesSpent },
            expected: entry.turnCount)
        return played?.state.offsets
    }

    /// The solver's witness from the level's start within `GradientLocksmithSolver.defaultBudget` (a trivial
    /// result's witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: GradientLocksmithLevel) -> LockWitness? {
        let result: LockSolverResult
        do {
            result = try GradientLocksmithSolver.solve(level, start: nil,
                                                       budget: GradientLocksmithSolver.defaultBudget)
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
