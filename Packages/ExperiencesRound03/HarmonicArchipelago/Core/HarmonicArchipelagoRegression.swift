// HarmonicArchipelagoRegression — feature R03-G04-09 T-R03G0409-013 (agent H) (FR-R03G0409-001 … 003;
// SC-R03G0409-001, 002; spec clarification 2; research D3; data-model.md §RegressionFailure; contract
// specs/r03-g04-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Harmonic Archipelago curriculum: every stored witness is replayed as a player would play it, every level is
// re-solved, and each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (id "ha-" and index + 1 in three digits): `witness` when the stored tune count differs from
// the stored tune list's length, or the play opened on the level refuses one of the ±1 tunes (`tuneMode` or
// `tunePhase` at ticks 0, 1, 2, …) or the commit after them, or the commit does not leave the status solved with
// exactly `tuneCount` moves spent; `budget` when the level's move budget is below the stored tune count; `fewest` when
// `HarmonicArchipelagoSolver.solve` at `defaultBudget` (1,000,000) from the level's start is refused, undecided or
// unsolvable, or its fewest moves differ from the stored `fewestMoves`; `tunes` when the solver's ±1 tune list differs
// from the stored `tunes`; `unique` when the solver counts other than one solving setting; `target` when the solver's
// target, or the replay's final setting, differs from the stored target. `tunes`, `unique` and the solver's `target`
// are judged only when the solve gives a witness (a trivial result's witness included). Each part is reported at most
// once per level. Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the
// expected digest. Failures are sorted by level, then part.
//
// Built on the shared `RegressionCheck` of VisualCoreExperience: `catalog(_:digest:pinned:check:)` (the digest part,
// every entry, sorted), `entry(level:failing:)` (each part at most once, sorted) and `replay(from:moves:action:commit:
// apply:solved:movesSpent:expected:)` (the witness at ticks 0, 1, 2, …, then the commit). Modelled on Harmonic Helix
// (R03-G01-09) and Prism Symphony (R03-G03-09). Integers and fixed strings only; no clock, no random source.

import VisualCoreExperience
import VisualCoreSimulation

/// The regression check of the Harmonic Archipelago curriculum (see the file header for the parts).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written.
public enum ArchipelagoRegression {
    /// The pinned SHA-256 of the shipped curriculum (`ArchipelagoCurriculum.digest` of R03-G04-03): the one pin of the
    /// curriculum digest, equal to the value the R03-G04-03 curriculum tests pin. Cost: O(1).
    public static let pinnedCurriculumDigest: String =
        "552e690df96243839420938270695ffc18610afce1f349d764dd2628af5c80b2"
    /// The catalog-wide item name of a digest failure: "catalog" (the shared ``RegressionCheck/catalogItem``).
    /// Cost: O(1).
    public static let catalogItem: String = RegressionCheck.catalogItem
    /// The part names in the order they are checked per level, then the catalog part. Cost: O(1).
    public static let parts: [String] = ["witness", "budget", "fewest", "tunes", "unique", "target",
                                         RegressionCheck.digestPart]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``ArchipelagoCurriculum/init(id:seed:entries:rejections:)`` may
    /// be checked; pass its own `digest` to check only the per-level parts. Built on
    /// ``RegressionCheck/catalog(_:digest:pinned:check:)`` (recomputed digest, then the expected one).
    ///
    /// Cost: one digest (O(entries · level size)), plus per entry one replay of its tunes and one solve within
    /// `HarmonicArchipelagoSolver.defaultBudget` (1,000,000) visited nodes. Deterministic.
    public static func check(catalog: ArchipelagoCurriculum, digest: String) -> [RegressionFailure] {
        RegressionCheck.catalog(catalog.entries, digest: catalog.digest, pinned: digest, check: check(entry:))
    }

    /// The failures of one catalog entry (parts witness, budget, fewest, tunes, unique and target), sorted by part;
    /// empty when the entry passes. The level name is the catalog id of `entry.index` ("ha-" and index + 1 in three
    /// digits). Built on ``RegressionCheck/entry(level:failing:)``.
    ///
    /// Cost: one replay of `tuneCount` tunes and one commit judgement, plus one solve within
    /// `HarmonicArchipelagoSolver.defaultBudget` visited nodes. Deterministic.
    public static func check(entry: ArchipelagoCurriculumEntry) -> [RegressionFailure] {
        let id: String = ArchipelagoProgress.id(of: entry.index + 1)
        let replayed: ArchipelagoSettings? = replay(entry)
        var targetDiffers: Bool = false
        if let settings = replayed, settings != entry.target { targetDiffers = true }
        var fewest: Bool = true
        var tunes: Bool = false
        var unique: Bool = false
        if let witness = solved(entry.level) {
            fewest = witness.fewestMoves != entry.fewestMoves
            tunes = witness.tunes != entry.tunes
            unique = witness.solvingSettings != 1
            if witness.target != entry.target { targetDiffers = true }
        }
        return RegressionCheck.entry(level: id, failing: [
            (part: "witness", failed: replayed == nil),
            (part: "budget", failed: entry.level.budget < entry.tuneCount),
            (part: "fewest", failed: fewest),
            (part: "tunes", failed: tunes),
            (part: "unique", failed: unique),
            (part: "target", failed: targetDiffers),
        ])
    }

    // MARK: Internals

    /// The play action of one stored ±1 tune at `tick`: `tunePhase` for a phase tune, else `tuneMode`. Exact; O(1).
    static func action(_ move: HarmonicArchipelagoPuzzle.Move, tick: Int) -> HarmonicArchipelagoAction {
        move.phase ? .tunePhase(island: move.island, by: move.by, tick: tick)
            : .tuneMode(island: move.island, by: move.by, tick: tick)
    }

    /// The final setting of the entry's witness played as a player would (a fresh play, each stored tune at ticks 0,
    /// 1, 2, …, then one commit at the next tick), or nil when the tune count differs from the tune list's length, a
    /// tune or the commit is refused, the commit does not solve or the moves spent differ from `tuneCount`. Built on
    /// ``RegressionCheck/replay(from:moves:action:commit:apply:solved:movesSpent:expected:)``.
    /// Cost: O(tunes · islands) plus one judgement.
    static func replay(_ entry: ArchipelagoCurriculumEntry) -> ArchipelagoSettings? {
        guard entry.tunes.count == entry.tuneCount else { return nil }
        let played: HarmonicArchipelagoPlay? = RegressionCheck.replay(
            from: HarmonicArchipelagoPlay(level: entry.level), moves: entry.tunes,
            action: { (move: HarmonicArchipelagoPuzzle.Move, tick: Int) -> HarmonicArchipelagoAction in
                Self.action(move, tick: tick)
            },
            commit: { (tick: Int) -> HarmonicArchipelagoAction in .commit(tick: tick) },
            apply: { (play: inout HarmonicArchipelagoPlay, action: HarmonicArchipelagoAction)
                -> Result<ArchipelagoStatus, ActionRejected> in
                play.apply(action)
            },
            solved: { (play: HarmonicArchipelagoPlay) -> Bool in play.state.status == .solved },
            movesSpent: { (play: HarmonicArchipelagoPlay) -> Int in play.state.movesSpent },
            expected: entry.tuneCount)
        return played?.state.settings
    }

    /// The solver's witness from the level's start within `HarmonicArchipelagoSolver.defaultBudget` (a trivial
    /// result's witness included), or nil when the solve is refused, undecided or unsolvable. Cost: one solve.
    static func solved(_ level: HarmonicArchipelagoLevel) -> ArchipelagoWitness? {
        let result: ArchipelagoSolverResult
        do {
            result = try HarmonicArchipelagoSolver.solve(level, start: nil,
                                                         budget: HarmonicArchipelagoSolver.defaultBudget)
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
