// ColorVaultsRegression — feature R03-G16-09 T-R03G1609-014 (agent C) (FR-R03G1609-001, 002; SC-R03G1609-001, 002;
// research D2; data-model.md §1 … §3; contract
// specs/r03-g16-09-unit-integration-simulator-and-shad/contracts/regression.md §1). The pure regression check of the
// Color Vaults curriculum: every stored witness is replayed as a player would play it, every vault is solved again,
// and each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry: `witness` when the turn count is not the stored move count, a turn or the check is
// refused, the check does not end `solved`, the moves spent are not the stored count or the end setting is not the
// stored target; `budget` when the level's budget is below the stored move count; `fewest` when
// `ColorVaultsSolver.solve` from the level's start at `defaultBudget` is refused, undecided or unsolvable, or its move
// count or changed-gate count differs from the stored witness's; `moves` when the solver's turns differ from the
// stored turns; `unique` when the solver counts other than one solving setting or the stored count is not 1; `target`
// when the solver's target or contrast differs from the stored one, or the replay solves at another setting.
// `moves`, `unique` and the solver's half of `target` are judged only when the solve gives a witness: a thrown,
// undecided or unsolvable solve is `fewest`, never a pass. A level marked `certifiedImpossible` (none of the 100) ends
// its check `impossible`, so it fails `witness`. Catalog part: `digest` (item "catalog") when the recomputed digest
// differs from the expected one. Failures are sorted by level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience. Its `replay` applies `commit` after the last of
// `moves`, and `ColorVaultsReplay.actions(for:in:)` already ends with the check on tick n + 1, so `moves` is
// `actions.dropLast()`, `action` returns each action as it is (with its own tick) and `commit` returns `actions.last`,
// as in Polar Waveglass (R03-G09-09). Integers and fixed strings only; no clock, no random source.

import VisualCoreExperience

/// The regression check of the Color Vaults curriculum: named failures "level <id> <part>" (see the file header).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum ColorVaultsRegression {
    /// The pinned SHA-256 of `ColorVaultsCurriculum.load().digest` (the R03-G16-03 pin). Range: 64 lowercase hex
    /// characters. Cost: O(1). Deterministic.
    public static let pinnedCurriculumDigest: String =
        "933083ea729d12b33b6a0353efe9b30479f7d4c5d5dffe13f7ce35da78a03498"
    /// The catalog-wide item name: "catalog" (``RegressionCheck/catalogItem``). Cost: O(1). Deterministic.
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in check order: witness, budget, fewest, moves, unique, target, digest. Cost: O(1).
    /// Deterministic.
    public static let parts: [String] = ["witness", "budget", "fewest", "moves", "unique", "target",
                                         RegressionCheck.digestPart]

    /// Every failure of `catalog` against the expected `digest`, sorted by level, then part; empty when it passes.
    /// Pass a copy's own `digest` to judge only the per-level parts.
    ///
    /// Range: any catalog, checked or not. Cost: one digest (O(entries · level size)) plus, per entry, one replay and
    /// one solve within `ColorVaultsSolver.defaultBudget` (4,000,000) visited nodes. Deterministic.
    public static func check(catalog: ColorVaultsCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one entry (every part but `digest`), sorted by part; empty when it passes. The item name is the
    /// entry's level id.
    ///
    /// Range: any entry, checked or not. Cost: one replay of its turns plus one solve within
    /// `ColorVaultsSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: VaultCurriculumEntry) -> [RegressionFailure] {
        let stored: VaultWitness = ColorVaultsCurriculum.witness(entry)
        let replayed: VaultSetting? = replay(entry)
        let reached: Bool = replayed == entry.target
        var targetDiffers: Bool = replayed != nil && !reached
        var fewest: Bool = true
        var moves: Bool = false
        var unique: Bool = false
        if let solution = solved(entry.level) {
            fewest = solution.moveCount != entry.moveCount || solution.changedEntries != stored.changedEntries
            moves = solution.moves != entry.turns
            unique = solution.solutionCount != 1 || entry.solutionCount != 1
            if solution.target != entry.target || solution.contrast != entry.contrast { targetDiffers = true }
        }
        return RegressionCheck.entry(level: entry.level.id, failing: [
            (part: "witness", failed: !reached),
            (part: "budget", failed: entry.level.budget < entry.moveCount),
            (part: "fewest", failed: fewest),
            (part: "moves", failed: moves),
            (part: "unique", failed: unique),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The final setting of the stored witness played as a player would, or nil when the replay fails: the turn count
    /// is not `moveCount`, a turn or the check is refused, the outcome is not `solved`, or the moves spent are not
    /// `moveCount`. The caller compares the setting with the stored target. Cost: O(turns) play actions plus one
    /// judgement. Deterministic.
    static func replay(_ entry: VaultCurriculumEntry) -> VaultSetting? {
        guard entry.turns.count == entry.moveCount else { return nil }
        let actions: [ColorVaultsAction] = ColorVaultsReplay.actions(for: ColorVaultsCurriculum.witness(entry),
                                                                     in: entry.level)
        let turnActions: [ColorVaultsAction] = Array(actions.dropLast())
        let checkAction: ColorVaultsAction = actions.last ?? .commit(tick: 1)
        let played: ColorVaultsPlay? = RegressionCheck.replay(
            from: ColorVaultsPlay(level: entry.level), moves: turnActions,
            action: { (action: ColorVaultsAction, _: Int) -> ColorVaultsAction in action },
            commit: { (_: Int) -> ColorVaultsAction in checkAction },
            apply: { (play: inout ColorVaultsPlay, action: ColorVaultsAction) in play.apply(action) },
            solved: { (play: ColorVaultsPlay) -> Bool in play.outcome == .solved },
            movesSpent: { (play: ColorVaultsPlay) -> Int in play.moves },
            expected: entry.moveCount)
        return played?.setting
    }

    /// The solver's witness from the level's start within `ColorVaultsSolver.defaultBudget`, or nil when the solve is
    /// refused, undecided or unsolvable. Cost: one solve. Deterministic.
    static func solved(_ level: ColorVaultsLevel) -> VaultWitness? {
        let result: VaultSolverResult
        do {
            result = try ColorVaultsSolver.solve(level, start: nil, budget: ColorVaultsSolver.defaultBudget)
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
