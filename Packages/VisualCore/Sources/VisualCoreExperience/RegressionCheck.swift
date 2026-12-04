// RegressionCheck — feature R03-G03-09 T-R03G0309-003 (agent A) (FR-R03G0309-012; research D9; contract
// specs/r03-g03-09-unit-integration-simulator-and-shad/contracts/regression.md). The per-level regression checker
// skeleton that Ripple Clockwork and Harmonic Helix each held (Ripple Core regression 42-79, Helix 48-85), lifted so
// every puzzle game runs its curriculum regression the same way: a digest failure (level "catalog", part "digest")
// when the recomputed digest differs from the pinned one, then every entry's failures, each part at most once per
// entry, all sorted by level then part (``RegressionFailure`` ordering). The game keeps its replay and solve bodies
// and passes them in through the `check` closure and the `failing` list. Fixed strings only; no clock, no random
// source; no Foundation.
//
// R03-G04-09 T-R03G0409-003 (agent A) (research D9, lift L2): `replay(from:moves:action:commit:apply:solved:
// movesSpent:expected:)`, the pure witness replay Prism Symphony, Ripple Clockwork and Harmonic Helix each held (Core
// regression P 99-108, R 81-93, H 88-99) and Harmonic Archipelago would have copied: a fresh play, the witness moves
// as actions at ticks 0, 1, 2, …, one commit at the next tick, then the solved status and the moves spent. The game
// keeps its count guard and reads its final state from the returned play.

/// The shared skeleton of a curriculum regression check (see the file header).
///
/// Deterministic: equal inputs give equal failures on every platform. Pure: nothing is stored, read or written; the
/// only work beyond the sort is what the caller's `check` closure does.
public enum RegressionCheck {
    /// The catalog-wide item name of a digest failure: "catalog" (it sorts before level ids such as "rc-001").
    /// Cost: O(1).
    public static let catalogItem: String = "catalog"
    /// The part name of a curriculum digest failure: "digest". Cost: O(1).
    public static let digestPart: String = "digest"

    /// The failures of a whole catalog: `level catalog digest` when `digest` (the catalog's recomputed digest)
    /// differs from `pinned` (the expected digest), then the failures `check` returns for each of `entries` in
    /// order, all sorted by level then part; empty when everything passes. Failures of different entries are kept as
    /// they are (two entries with one level id both report).
    ///
    /// A game's `check(catalog:digest:)` becomes `catalog(catalog.entries, digest: catalog.digest, pinned: digest,
    /// check: check(entry:))` with byte-identical results.
    ///
    /// Cost: one string comparison, one call of `check` per entry, and one O(n log n) sort of the n failures.
    /// Deterministic when `check` is.
    public static func catalog<Entry>(_ entries: [Entry], digest: String, pinned: String,
                                      check: (Entry) -> [RegressionFailure]) -> [RegressionFailure] {
        var failures: [RegressionFailure] = []
        if digest != pinned {
            failures.append(RegressionFailure(level: catalogItem, part: digestPart))
        }
        for entry in entries {
            failures.append(contentsOf: check(entry))
        }
        failures.sort()
        return failures
    }

    /// The failures of one entry named `level`: one ``RegressionFailure`` for each part of `parts` whose `failed` is
    /// true, each part name at most once (a part listed again is ignored), sorted by part; empty when no part failed.
    /// Parts may be listed in any order and with any names (a game may add parts of its own).
    ///
    /// Cost: O(p²) string comparisons for p listed parts (p is 4 for the shipped games) plus the sort.
    /// Deterministic.
    public static func entry(level: String, failing parts: [(part: String, failed: Bool)]) -> [RegressionFailure] {
        var names: [String] = []
        for item in parts where item.failed && !names.contains(item.part) {
            names.append(item.part)
        }
        var failures: [RegressionFailure] = []
        for name in names {
            failures.append(RegressionFailure(level: level, part: name))
        }
        failures.sort()
        return failures
    }

    /// The play after a witness played as a player would, or nil when the witness fails: starting from `play` (a
    /// fresh play of the level), move i of `moves` (0-based) is applied as `action(move, i)` at tick i, then
    /// `commit(moves.count)` at the next tick. Nil as soon as `apply` refuses an action (`.failure`; the remaining
    /// actions are not applied), when it refuses the commit, when `solved` is false after the commit or when
    /// `movesSpent` differs from `expected`; otherwise the final play, from which the game reads its final state.
    ///
    /// A game's replay becomes, for example (Harmonic Helix):
    /// `replay(from: HarmonicHelixPlay(level: entry.level), moves: entry.turns, action: { move, tick in
    /// .turn(dial: move.dial, by: move.delta, tick: tick) }, commit: { .commit(tick: $0) }, apply: { $0.apply($1) },
    /// solved: { $0.state.status == .solved }, movesSpent: { $0.state.movesSpent }, expected: entry.moves)?
    /// .state.steps`, with the game's own count guard kept before it. A game whose witness is already a list of
    /// actions at ticks 0, 1, 2, … passes it as `moves` with `action: { action, _ in action }`.
    ///
    /// Cost: one `action` and one `apply` call per move, one `commit`, `apply`, `solved` and `movesSpent` call, plus
    /// one copy of `play`. Pure and deterministic when the closures are; nothing is stored, read or written.
    public static func replay<Play, Move, Action, Outcome, Rejection: Error>(
        from play: Play, moves: [Move], action: (Move, Int) -> Action, commit: (Int) -> Action,
        apply: (inout Play, Action) -> Result<Outcome, Rejection>, solved: (Play) -> Bool,
        movesSpent: (Play) -> Int, expected: Int
    ) -> Play? {
        var current: Play = play
        var tick: Int = 0
        for move in moves {
            if case .failure = apply(&current, action(move, tick)) { return nil }
            tick += 1
        }
        if case .failure = apply(&current, commit(tick)) { return nil }
        guard solved(current), movesSpent(current) == expected else { return nil }
        return current
    }
}
