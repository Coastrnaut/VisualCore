// BesselFountainRegression — feature R03-G07-09 T-R03G0709-005 (agent A) (FR-R03G0709-001 … 003;
// SC-R03G0709-001, 002; research D2, D3; analysis amendment A3; data-model.md §RegressionFailure; contract
// specs/r03-g07-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Bessel Fountain curriculum: every stored witness is replayed as a player would play it, every level is re-solved,
// and each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (the level's id, "bf-" and index + 1 in three digits): `witness` when the stored step count
// differs from the stored step list's length, or the play opened on the level refuses one of the actions of
// `BesselFountainReplay.actions(for:)` built from the stored steps (each stored `FountainMove` as
// `.step(slot:dial:direction:control:tick:)` with the canonical control `BesselFountainAction.controlID(slot:dial:)`
// on ticks 1 … n, then `.commit(control: "commit", tick: n + 1)`), or the commit does not leave the status solved
// with exactly `stepCount` steps spent, or the final setting differs from the stored target; `budget` when the
// level's step budget is below the stored step count; `fewest` when `BesselFountainSolver.solve` at `defaultBudget`
// (2,000,000) from the level's start is refused, undecided or unsolvable, or its step count or changed-slot count
// differs from the stored `stepCount` or `changedSlots`; `moves` when the solver's step list differs from the stored
// `steps`; `unique` when the solver counts other than one raising setting; `target` when the solver's target, or the
// replay's final setting, differs from the stored target. `moves`, `unique` and the solver's `target` are judged only
// when the solve gives a witness (a trivial result's witness included). Each part is reported at most once per level.
// Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the expected digest.
// Failures are sorted by level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience: `catalog(_:digest:pinned:check:)` (the digest part,
// every entry, sorted), `entry(level:failing:)` (each part at most once, sorted) and `replay(from:moves:action:commit:
// apply:solved:movesSpent:expected:)`. The shared replay places move i on tick i and the commit on tick n; the
// Fountain's witness actions already carry their ticks 1 … n and n + 1 (`BesselFountainReplay.actions(for:)`, the
// ticks the play and the experience core see), so the step actions are passed as the moves with `action` returning
// each action unchanged and `commit` returning the witness's own commit (the play checks ticks only for
// monotonicity). Modelled on Gradient Locksmith (R03-G06-09). Integers and fixed strings only; no clock, no random
// source.

import VisualCoreExperience

/// The regression check of the Bessel Fountain curriculum (see the file header for the parts).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum FountainRegression {
    /// The pinned SHA-256 of the shipped curriculum (`FountainCurriculum.load().digest` of R03-G07-03): the one pin of
    /// the curriculum digest, equal to the value the R03-G07-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "0fad941534227e9b86996385b464ca28843120f8a57cd9da363c6081f244fbcf"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "moves", "unique", "target",
                                         RegressionCheck.digestPart]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``FountainCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts. Built on
    /// ``RegressionCheck/catalog(_:digest:pinned:check:)`` (recomputed digest, then the expected one).
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of its steps and one solve within
    /// `BesselFountainSolver.defaultBudget` (2,000,000) visited nodes. Deterministic.
    public static func check(catalog: FountainCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, moves, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the entry's level id ("bf-" and index + 1 in three digits).
    /// Built on ``RegressionCheck/entry(level:failing:)``.
    ///
    /// Cost: one replay of `stepCount` steps and one commit judgement, plus one solve within
    /// `BesselFountainSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: FountainCurriculumEntry) -> [RegressionFailure] {
        let replayed: FountainSetting? = replay(entry)
        let targetReached: Bool = replayed == entry.target
        var targetDiffers: Bool = replayed != nil && !targetReached
        var fewest: Bool = true
        var moves: Bool = false
        var unique: Bool = false
        if let witness = solved(entry.level) {
            fewest = witness.stepCount != entry.stepCount || witness.changedSlots != entry.changedSlots
            moves = witness.steps != entry.steps
            unique = witness.raisingSettings != 1
            if witness.target != entry.target { targetDiffers = true }
        }
        return RegressionCheck.entry(level: entry.level.id, failing: [
            (part: "witness", failed: !targetReached),
            (part: "budget", failed: entry.level.budget < entry.stepCount),
            (part: "fewest", failed: fewest),
            (part: "moves", failed: moves),
            (part: "unique", failed: unique),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The witness of the stored entry, as ``BesselFountainReplay/actions(for:)`` reads it: the stored target, steps,
    /// changed slots, raising settings and contrast (work 0, no certificate; the actions use only the steps).
    /// Exact; O(steps).
    static func storedWitness(_ entry: FountainCurriculumEntry) -> FountainWitness {
        FountainWitness(target: entry.target, steps: entry.steps, changedSlots: entry.changedSlots,
                        raisingSettings: entry.raisingSettings, work: 0, contrast: entry.contrast, certificate: nil)
    }

    /// The final setting of the entry's witness played as a player would (a fresh play, the step actions of
    /// ``BesselFountainReplay/actions(for:)`` on ticks 1 … n, then its commit on tick n + 1), or nil when the step
    /// count differs from the step list's length, a step or the commit is refused, the commit does not solve or the
    /// steps spent differ from `stepCount`. The caller compares the setting with the stored target. Built on
    /// ``RegressionCheck/replay(from:moves:action:commit:apply:solved:movesSpent:expected:)``.
    /// Cost: O(steps · slots) plus one judgement.
    static func replay(_ entry: FountainCurriculumEntry) -> FountainSetting? {
        guard entry.steps.count == entry.stepCount else { return nil }
        let actions: [BesselFountainAction] = BesselFountainReplay.actions(for: storedWitness(entry))
        let stepActions: [BesselFountainAction] = Array(actions.dropLast())
        let commitAction: BesselFountainAction = actions.last ?? .commit(control: "commit", tick: 1)
        let played: BesselFountainPlay? = RegressionCheck.replay(
            from: BesselFountainPlay(level: entry.level), moves: stepActions,
            action: { (action: BesselFountainAction, _: Int) -> BesselFountainAction in action },
            commit: { (_: Int) -> BesselFountainAction in commitAction },
            apply: { (play: inout BesselFountainPlay, action: BesselFountainAction)
                -> Result<BesselFountainState, ActionRejected> in
                play.apply(action)
            },
            solved: { (play: BesselFountainPlay) -> Bool in play.state.status == .solved },
            movesSpent: { (play: BesselFountainPlay) -> Int in play.state.movesSpent },
            expected: entry.stepCount)
        return played?.state.setting
    }

    /// The solver's witness from the level's start within `BesselFountainSolver.defaultBudget` (a trivial result's
    /// witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: BesselFountainLevel) -> FountainWitness? {
        let result: FountainSolverResult
        do {
            result = try BesselFountainSolver.solve(level, start: nil, budget: BesselFountainSolver.defaultBudget)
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
