// PrismSymphonyRegression — feature R03-G03-09 T-R03G0309-011 (agent F) (FR-R03G0309-001 … 003; research D2, D3;
// analysis amendments A2, A3; contract specs/r03-g03-09-unit-integration-simulator-and-shad/contracts/regression.md).
// The pure regression check of the Prism Symphony curriculum: every stored witness is replayed as a player would set
// it, every level is re-solved, and each disagreement is returned as a shared `RegressionFailure` named
// "level <id> <part>", through the shared `RegressionCheck` skeleton.
//
// Parts, per catalog entry (id "ps-" and index + 1 in three digits, `PrismProgress.id(of:)`; amendment A2): `witness`
// when the stored target does not hold one index per prism, or the play opened on the level refuses one of the sets
// (one `set(prism: p, index: target[p], tick: t)` per prism p whose target index differs from its start, in prism
// order at ticks 0, 1, 2, …), or the commit after them, or the commit does not leave the status solved, or the moves
// spent (one per set, amendment A3) differ from the stored fewest sets; `budget` when the level's move budget is below
// the stored fewest sets (the play then also refuses the last set, so `witness` comes with it); `fewest` when
// `PrismSymphonySolver.solve` at `defaultBudget` from the level's start is refused, undecided or unsolvable
// (fail-closed), or its fewest sets differ from the stored ones; `turns` when the solver's turn count differs from the
// stored one (the stored ±1 turns are checked only through this count, amendment A3); `unique` when the solver counts
// other than exactly one solving setting; `target` when the solver's target differs from the stored target, or the
// witness replay solved but its final settings differ from the stored target. A trivial solve (the start solves) is
// compared through its witness (0 turns, 0 sets, the start as target). Each part is reported at most once per level.
// Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the expected digest.
// Failures are sorted by level, then part. Integers and fixed strings only; no clock, no random source.
//
// R03-G04-09 T-R03G0409-008 (agent E) (research D9, lift L2): the witness replay runs through the shared
// `RegressionCheck.replay`; the sets already carry their ticks 0, 1, 2, …, so each is passed as it is.
import VisualCoreExperience
import VisualCoreSimulation

/// The regression check of the Prism Symphony curriculum (see the file header for the parts).
///
/// Deterministic: equal catalogs and digests give equal failures on every platform. Pure: nothing is stored, read or
/// written.
public enum PrismRegression {
    /// The pinned SHA-256 of the shipped curriculum (`PrismCurriculum.digest` of R03-G03-03): the one pin of the
    /// curriculum digest, equal to the value the R03-G03-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "d6850559af3f60a1156144d097dfcab0b3f381e57b011cea1baedb11cc456f65"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "turns", "unique", "target", "digest"]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``PrismCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts.
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of at most `prisms` sets and one solve
    /// within `PrismSymphonySolver.defaultBudget` (1,000,000) visited nodes; the shipped levels hold at most 22,500
    /// settings each. Deterministic.
    public static func check(catalog: PrismCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, turns, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the catalog id of `entry.index` ("ps-" and index + 1 in three
    /// digits).
    ///
    /// Cost: one replay of at most `prisms` sets and one commit judgement, plus one solve within
    /// `PrismSymphonySolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: PrismCurriculumEntry) -> [RegressionFailure] {
        let id: String = PrismProgress.id(of: entry.index + 1)
        let replayed: PrismSettings? = replay(entry)
        var targetDiffers: Bool = false
        if let settings = replayed, settings != entry.target { targetDiffers = true }
        var fewest: Bool = true
        var turns: Bool = false
        var unique: Bool = false
        if let witness = solved(entry.level) {
            fewest = witness.fewestSets != entry.fewestSets
            turns = witness.turnCount != entry.turnCount
            unique = witness.solvingSettings != 1
            if witness.target != entry.target { targetDiffers = true }
        }
        return RegressionCheck.entry(level: id, failing: [
            (part: "witness", failed: replayed == nil),
            (part: "budget", failed: entry.level.budget < entry.fewestSets),
            (part: "fewest", failed: fewest),
            (part: "turns", failed: turns),
            (part: "unique", failed: unique),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The sets of the entry's witness in play order: one `set(prism: p, index: target[p], tick: t)` per prism p whose
    /// stored target index differs from its start, prisms ascending, ticks 0, 1, 2, …; nil when the target does not
    /// hold one index per prism. Cost: O(prisms).
    static func witnessActions(_ entry: PrismCurriculumEntry) -> [PrismSymphonyAction]? {
        let start: PrismSettings = entry.level.startSettings
        guard entry.target.indices.count == start.indices.count else { return nil }
        var actions: [PrismSymphonyAction] = []
        for prism in 0..<start.indices.count where entry.target.indices[prism] != start.indices[prism] {
            actions.append(.set(prism: prism, index: entry.target.indices[prism], tick: actions.count))
        }
        return actions
    }

    /// The final settings of the entry's witness played as a player would (a fresh play, the sets of
    /// ``witnessActions(_:)``, then one commit at the next tick), or nil when the target does not hold one index per
    /// prism, a set or the commit is refused, the commit does not solve or the moves spent differ from the stored
    /// fewest sets. Cost: O(prisms) plus one judgement.
    static func replay(_ entry: PrismCurriculumEntry) -> PrismSettings? {
        guard let actions = witnessActions(entry) else { return nil }
        let played: PrismSymphonyPlay? = RegressionCheck.replay(
            from: PrismSymphonyPlay(level: entry.level), moves: actions,
            action: { (action: PrismSymphonyAction, _: Int) -> PrismSymphonyAction in action },
            commit: { (tick: Int) -> PrismSymphonyAction in .commit(tick: tick) },
            apply: { (play: inout PrismSymphonyPlay, action: PrismSymphonyAction) in play.apply(action) },
            solved: { (play: PrismSymphonyPlay) -> Bool in play.state.status == .solved },
            movesSpent: { (play: PrismSymphonyPlay) -> Int in play.state.movesSpent }, expected: entry.fewestSets)
        return played?.state.settings
    }

    /// The solver's witness from the level's start within `PrismSymphonySolver.defaultBudget` (a trivial result's
    /// witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: PrismSymphonyLevel) -> PrismWitness? {
        let result: PrismSolverResult
        do {
            result = try PrismSymphonySolver.solve(level, budget: PrismSymphonySolver.defaultBudget)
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
