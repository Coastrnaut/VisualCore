// HarmonicHelixRegression — feature R03-G01-09 T-R03G0109-005 (agent A) (FR-R03G0109-001 … 003, 012;
// SC-R03G0109-001, 002; clarification 2; analysis amendment A2; data-model.md §HelixRegressionFailure; contract
// specs/r03-g01-09-unit-integration-simulator-and-shad/contracts/regression.md). The pure regression check of the
// Harmonic Helix curriculum: every stored witness is replayed as a player would play it, every level is re-solved, and
// each disagreement is returned as a named failure "level <id> <part>".
//
// Parts, per catalog entry (id "hh-" and index + 1 in three digits): `witness` when the stored turn count differs from
// the stored move count, or the play opened on the level refuses one of the turns (at ticks 0, 1, 2, …) or the
// commit after them, or the commit does not leave the status solved; `budget` when the level's move budget is below
// the stored move count; `fewest` when `HarmonicHelixSolver.solve` at `defaultBudget` from the level's start does not
// give exactly the stored move count (undecided, unsolvable, a refused solve or a different count; a trivial start
// counts as 0 moves); `target` when the solver's target (the start for a trivial result) differs from the stored
// target, or the witness replay solved but its final dials differ from the stored target. Each part is reported at
// most once per level. Catalog part: `digest` (level "catalog") when the catalog's recomputed digest differs from the
// expected digest. Failures are sorted by level, then part. Integers and fixed strings only; no clock, no random
// source.

/// One regression failure: the item that failed and the part of the check that failed.
///
/// Ordering: by `level`, then `part` (plain string order, so "catalog" comes before every "hh-" id). Cost: O(1).
/// Deterministic: equal inputs give equal failures.
public struct HelixRegressionFailure: Sendable, Equatable, Comparable {
    /// The catalog id of the level ("hh-001" … "hh-100"), or "catalog" for the curriculum digest.
    public let level: String
    /// The failed part: "witness", "fewest", "budget", "target" or "digest".
    public let part: String

    /// A failure of `part` for `level`; values are not checked. Cost: O(1).
    public init(level: String, part: String) {
        self.level = level
        self.part = part
    }

    /// The name printed by the regression: "level <level> <part>", for example "level hh-037 budget". Cost: O(1).
    public var text: String {
        "level " + level + " " + part
    }

    /// Whether `lhs` sorts before `rhs`: by level, then by part. Cost: O(length).
    public static func < (lhs: HelixRegressionFailure, rhs: HelixRegressionFailure) -> Bool {
        if lhs.level != rhs.level { return lhs.level < rhs.level }
        return lhs.part < rhs.part
    }
}

/// The regression check of the Harmonic Helix curriculum (see the file header for the parts).
public enum HelixRegression {
    /// The pinned SHA-256 of the shipped curriculum (`HelixCurriculum.digest` of R03-G01-03): the one pin of the
    /// curriculum digest, equal to the value the R03-G01-03 curriculum tests pin.
    public static let pinnedCurriculumDigest: String =
        "de1d4917ebed5c00ca88b9e3dabc335819b8df9a095376cd6a7cdedc48b80cb2"
    /// The catalog-wide item name of a digest failure: "catalog".
    public static let catalogItem: String = "catalog"
    /// The part names in the order they are checked per level.
    public static let parts: [String] = ["witness", "budget", "fewest", "target", "digest"]

    /// The failures of `catalog` against the expected curriculum `digest`, sorted by level then part; empty when the
    /// catalog passes. An in-memory copy built with ``HelixCurriculum/init(id:seed:entries:rejections:)`` may be
    /// checked; pass its own `digest` to check only the per-level parts.
    ///
    /// Cost: one digest, plus per entry one replay of its turns and one solve within
    /// `HarmonicHelixSolver.defaultBudget` work. Deterministic.
    public static func check(catalog: HelixCurriculum, digest: String) -> [HelixRegressionFailure] {
        var failures: [HelixRegressionFailure] = []
        if catalog.digest != digest {
            failures.append(HelixRegressionFailure(level: catalogItem, part: "digest"))
        }
        for entry in catalog.entries {
            failures.append(contentsOf: check(entry: entry))
        }
        failures.sort()
        return failures
    }

    /// The failures of one catalog entry (parts witness, budget, fewest and target), sorted by part. The level name
    /// is the catalog id of `entry.index`.
    ///
    /// Cost: one replay of the entry's turns plus one solve within `HarmonicHelixSolver.defaultBudget`.
    /// Deterministic.
    public static func check(entry: HelixCurriculumEntry) -> [HelixRegressionFailure] {
        let id: String = HelixProgress.id(of: entry.index + 1)
        var parts: [String] = []
        let replayed: [Int]? = replay(entry)
        if replayed == nil { parts.append("witness") }
        if entry.level.budget < entry.moves { parts.append("budget") }
        var targetDiffers: Bool = false
        if let steps = replayed, steps != entry.target { targetDiffers = true }
        switch solved(entry.level) {
        case .some(let answer):
            if answer.moves != entry.moves { parts.append("fewest") }
            if answer.target != entry.target { targetDiffers = true }
        case .none:
            parts.append("fewest")
        }
        if targetDiffers { parts.append("target") }
        var failures: [HelixRegressionFailure] = []
        for part in parts { failures.append(HelixRegressionFailure(level: id, part: part)) }
        failures.sort()
        return failures
    }

    // MARK: Internals

    /// The final dials of the entry's witness played as a player would (a fresh play, each turn at ticks 0, 1, 2, …,
    /// then one commit), or nil when the turn count differs from the move count, an action is refused or the commit
    /// does not solve. Cost: O(turns) plus one judgement.
    static func replay(_ entry: HelixCurriculumEntry) -> [Int]? {
        guard entry.turns.count == entry.moves else { return nil }
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        var tick: Int = 0
        for move in entry.turns {
            if case .failure = play.apply(.turn(dial: move.dial, by: move.delta, tick: tick)) { return nil }
            tick += 1
        }
        if case .failure = play.apply(.commit(tick: tick)) { return nil }
        guard play.state.status == .solved, play.state.movesSpent == entry.moves else { return nil }
        return play.state.steps
    }

    /// The fewest moves and target the solver finds from the level's start within its default budget, or nil when the
    /// result is undecided, unsolvable or the solve is refused. A trivial start gives 0 moves and the start dials.
    /// Cost: one solve.
    static func solved(_ level: HarmonicHelixLevel) -> (moves: Int, target: [Int])? {
        let result: HelixSolveResult
        do {
            result = try HarmonicHelixSolver.solve(level, budget: HarmonicHelixSolver.defaultBudget)
        } catch {
            return nil
        }
        switch result {
        case .solved(let witness):
            return (witness.moves, witness.target)
        case .trivial:
            var start: [Int] = []
            for dial in level.dials { start.append(dial.start) }
            return (0, start)
        case .unsolvable, .undecided:
            return nil
        }
    }
}
