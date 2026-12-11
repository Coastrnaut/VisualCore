// PhasePrismRegression — feature R03-G08-09 T-R03G0809-016 (agent B) (FR-R03G0809-001 … 003;
// SC-R03G0809-001, 002; research D2, D3; analysis amendment L5; data-model.md §RegressionFailure; contract
// specs/r03-g08-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Phase Prism curriculum: every stored witness is replayed as a player would play it, every level is re-solved, and
// each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (the level's id, "pp-" and index + 1 in three digits): `witness` when the stored move count
// differs from the stored move list's length, or the play opened on the level refuses one of the actions of
// `PhasePrismReplay.actions(for:)` built from the stored moves (each stored `PrismMove` as
// `.phase(chamber:direction:tick:)` for a chamber dial or `.harmonic(packet:direction:tick:)` for a harmonic dial on
// ticks 1 … n, then `.commit(tick: n + 1)`), or the commit does not leave the outcome solved with exactly `moveCount`
// moves spent, or the final setting differs from the stored target; `budget` when the level's move budget is below
// the stored move count; `fewest` when `PhasePrismSolver.solve` at `defaultBudget` (4,000,000) from the level's start
// is refused, undecided or unsolvable, or its move count or changed-variable count differs from the stored
// `moveCount` or `changedVariables`; `moves` when the solver's move list differs from the stored `moves`; `unique`
// when the solver counts other than one solving setting; `target` when the solver's target, or the replay's final
// setting, differs from the stored target. `moves`, `unique` and the solver's `target` are judged only when the solve
// gives a witness (a trivial result's witness included). Each part is reported at most once per level. A level marked
// `certifiedImpossible` (none of the 100) commits to `impossible`, so its replay fails `witness`.
// Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the expected digest.
// Failures are sorted by level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience: `catalog(_:digest:pinned:check:)` (the digest part,
// every entry, sorted), `entry(level:failing:)` (each part at most once, sorted) and `replay(from:moves:action:commit:
// apply:solved:movesSpent:expected:)`. The shared replay places move i on tick i and the commit on tick n; a fresh
// play has `lastTick` 0 and refuses tick 0, while Phase Prism's witness actions already carry their ticks 1 … n and
// n + 1 (`PhasePrismReplay.actions(for:)`, the ticks the play and the experience core see), so `actions.dropLast()`
// is passed as the moves with `action` returning each action unchanged and `commit` returning `actions.last` (the play
// checks ticks only for strict increase). Modelled on Bessel Fountain (R03-G07-09). Integers and fixed strings only;
// no clock, no random source.

import VisualCoreExperience

/// The regression check of the Phase Prism curriculum (see the file header for the parts).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum PrismRegression {
    /// The pinned SHA-256 of the shipped curriculum (`PrismCurriculum.load().digest` of R03-G08-03): the one pin of
    /// the curriculum digest, equal to the value the R03-G08-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "moves", "unique", "target",
                                         RegressionCheck.digestPart]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``PrismCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts. Built on
    /// ``RegressionCheck/catalog(_:digest:pinned:check:)`` (recomputed digest, then the expected one).
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of its moves and one solve within
    /// `PhasePrismSolver.defaultBudget` (4,000,000) visited nodes. Deterministic.
    public static func check(catalog: PrismCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, moves, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the entry's level id ("pp-" and index + 1 in three digits).
    /// Built on ``RegressionCheck/entry(level:failing:)``.
    ///
    /// Cost: one replay of `moveCount` moves and one commit judgement, plus one solve within
    /// `PhasePrismSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: PrismCurriculumEntry) -> [RegressionFailure] {
        let replayed: PrismSetting? = replay(entry)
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

    /// The witness of the stored entry, as ``PhasePrismReplay/actions(for:)`` reads it: the stored target, moves,
    /// changed variables, solution count and contrast (work 0, no certificate, no flag contradiction; the actions use
    /// only the moves). Exact; O(moves).
    static func storedWitness(_ entry: PrismCurriculumEntry) -> PrismWitness {
        PrismWitness(target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                     solutionCount: entry.solutionCount, work: 0, contrast: entry.contrast, certificate: nil,
                     contradictsFlag: false)
    }

    /// The final setting of the entry's witness played as a player would (a fresh play, the dial actions of
    /// ``PhasePrismReplay/actions(for:)`` on ticks 1 … n, then its commit on tick n + 1), or nil when the move count
    /// differs from the move list's length, a move or the commit is refused, the commit does not solve or the moves
    /// spent differ from `moveCount`. The caller compares the setting with the stored target. Built on
    /// ``RegressionCheck/replay(from:moves:action:commit:apply:solved:movesSpent:expected:)``.
    /// Cost: O(moves) play actions plus one judgement.
    static func replay(_ entry: PrismCurriculumEntry) -> PrismSetting? {
        guard entry.moves.count == entry.moveCount else { return nil }
        let actions: [PhasePrismAction] = PhasePrismReplay.actions(for: storedWitness(entry))
        let moveActions: [PhasePrismAction] = Array(actions.dropLast())
        let commitAction: PhasePrismAction = actions.last ?? .commit(tick: 1)
        let played: PhasePrismPlay? = RegressionCheck.replay(
            from: PhasePrismPlay(level: entry.level), moves: moveActions,
            action: { (action: PhasePrismAction, _: Int) -> PhasePrismAction in action },
            commit: { (_: Int) -> PhasePrismAction in commitAction },
            apply: { (play: inout PhasePrismPlay, action: PhasePrismAction)
                -> Result<PrismPlayState, PrismRejection> in
                play.apply(action)
            },
            solved: { (play: PhasePrismPlay) -> Bool in play.state.outcome == .solved },
            movesSpent: { (play: PhasePrismPlay) -> Int in play.state.moves },
            expected: entry.moveCount)
        return played?.state.setting
    }

    /// The solver's witness from the level's start within `PhasePrismSolver.defaultBudget` (a trivial result's
    /// witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: PhasePrismLevel) -> PrismWitness? {
        let result: PrismSolverResult
        do {
            result = try PhasePrismSolver.solve(level, start: nil, budget: PhasePrismSolver.defaultBudget)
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
