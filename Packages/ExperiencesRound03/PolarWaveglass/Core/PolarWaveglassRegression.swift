// PolarWaveglassRegression — feature R03-G09-09 T-R03G0909-019 (agent B) (FR-R03G0909-001 … 003;
// SC-R03G0909-001, 002; research D2, D3; data-model.md §RegressionFailure; contract
// specs/r03-g09-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Polar Waveglass curriculum: every stored witness is replayed as a player would play it, every level is re-solved,
// and each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (the level's id, "pw-" and index + 1 in three digits): `witness` when the stored move count
// differs from the stored move list's length, or the play opened on the level refuses one of the actions of
// `PolarWaveglassReplay.actions(for:)` built from the stored moves (each stored `PolarWaveglassPuzzle.Move` as
// `.step(control: "lens<i>.<dial>", direction:, tick:)` on ticks 1 … n, then `.commit(tick: n + 1)`), or the commit
// does not leave the outcome solved with exactly `moveCount` moves spent, or the final setting differs from the
// stored target; `budget` when the level's move budget is below the stored move count; `fewest` when
// `PolarWaveglassSolver.solve` at `defaultBudget` (4,000,000) from the level's start is refused, undecided or
// unsolvable, or its move count or changed-variable count differs from the stored `moveCount` or `changedVariables`;
// `moves` when the solver's move list differs from the stored `moves`; `unique` when the solver counts other than one
// solving setting; `target` when the solver's target, or the replay's final setting, differs from the stored target.
// `moves`, `unique` and the solver's `target` are judged only when the solve gives a witness (a trivial result's
// witness included). Each part is reported at most once per level. A level marked `certifiedImpossible` (none of the
// 100) commits to `impossible`, so its replay fails `witness`.
// Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the expected digest.
// Failures are sorted by level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience: `catalog(_:digest:pinned:check:)` (the digest part,
// every entry, sorted), `entry(level:failing:)` (each part at most once, sorted) and `replay(from:moves:action:commit:
// apply:solved:movesSpent:expected:)`. The shared replay places move i on tick i and the commit on tick n; Polar
// Waveglass's witness actions already carry their ticks 1 … n and n + 1 (`PolarWaveglassReplay.actions(for:)`, the
// ticks the play and the experience core see; a fresh play has no tick, so tick 1 is the first accepted), so
// `actions.dropLast()` is passed as the moves with `action` returning each action unchanged and `commit` returning
// `actions.last` (the play checks ticks only for strict increase). Modelled on Phase Prism (R03-G08-09). Integers and
// fixed strings only; no clock, no random source.

import VisualCoreExperience

/// The regression check of the Polar Waveglass curriculum (see the file header for the parts).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum PolarRegression {
    /// The pinned SHA-256 of the shipped curriculum (`PolarCurriculum.load().digest` of R03-G09-03): the one pin of
    /// the curriculum digest, equal to the value the R03-G09-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part: witness, budget, fewest,
    /// moves, unique, target, digest. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "moves", "unique", "target",
                                         RegressionCheck.digestPart]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``PolarCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts. Built on
    /// ``RegressionCheck/catalog(_:digest:pinned:check:)`` (recomputed digest, then the expected one).
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of its moves and one solve within
    /// `PolarWaveglassSolver.defaultBudget` (4,000,000) visited nodes. Deterministic.
    public static func check(catalog: PolarCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, moves, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the entry's level id ("pw-" and index + 1 in three digits).
    /// Built on ``RegressionCheck/entry(level:failing:)``.
    ///
    /// Cost: one replay of `moveCount` moves and one commit judgement, plus one solve within
    /// `PolarWaveglassSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: PolarCurriculumEntry) -> [RegressionFailure] {
        let replayed: PolarSetting? = replay(entry)
        let targetReached: Bool = replayed == entry.target
        var targetDiffers: Bool = replayed != nil && !targetReached
        var fewest: Bool = true
        var moves: Bool = false
        var unique: Bool = false
        if let witness = solved(entry.level) {
            fewest = witness.moveCount != entry.moveCount || witness.changedVariables != entry.changedVariables
            moves = witness.moves != entry.moves
            unique = witness.solutionCount != 1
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

    /// The witness of the stored entry, as ``PolarWaveglassReplay/actions(for:)`` reads it: the stored target, moves,
    /// changed variables, solution count, work and contrast (no certificate, no flag contradiction; the actions use
    /// only the moves). Exact; O(moves).
    static func storedWitness(_ entry: PolarCurriculumEntry) -> PolarWitness {
        PolarWitness(target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                     solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                     certificate: nil, contradictsFlag: false)
    }

    /// The final setting of the entry's witness played as a player would (a fresh play, the dial steps of
    /// ``PolarWaveglassReplay/actions(for:)`` on ticks 1 … n, then its commit on tick n + 1), or nil when the move
    /// count differs from the move list's length, a step or the commit is refused, the commit does not solve or the
    /// moves spent differ from `moveCount`. The caller compares the setting with the stored target. Built on
    /// ``RegressionCheck/replay(from:moves:action:commit:apply:solved:movesSpent:expected:)``.
    /// Cost: O(moves) play actions plus one judgement.
    static func replay(_ entry: PolarCurriculumEntry) -> PolarSetting? {
        guard entry.moves.count == entry.moveCount else { return nil }
        let actions: [PolarWaveglassAction] = PolarWaveglassReplay.actions(for: storedWitness(entry))
        let moveActions: [PolarWaveglassAction] = Array(actions.dropLast())
        let commitAction: PolarWaveglassAction = actions.last ?? .commit(tick: 1)
        let played: PolarWaveglassPlay? = RegressionCheck.replay(
            from: PolarWaveglassPlay(level: entry.level), moves: moveActions,
            action: { (action: PolarWaveglassAction, _: Int) -> PolarWaveglassAction in action },
            commit: { (_: Int) -> PolarWaveglassAction in commitAction },
            apply: { (play: inout PolarWaveglassPlay, action: PolarWaveglassAction)
                -> Result<PolarWaveglassPlay.Outcome, ActionRejected> in
                play.apply(action)
            },
            solved: { (play: PolarWaveglassPlay) -> Bool in play.outcome == .solved },
            movesSpent: { (play: PolarWaveglassPlay) -> Int in play.moves },
            expected: entry.moveCount)
        return played?.setting
    }

    /// The solver's witness from the level's start within `PolarWaveglassSolver.defaultBudget` (a trivial result's
    /// witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: PolarWaveglassLevel) -> PolarWitness? {
        let result: PolarSolverResult
        do {
            result = try PolarWaveglassSolver.solve(level, start: nil, budget: PolarWaveglassSolver.defaultBudget)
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
