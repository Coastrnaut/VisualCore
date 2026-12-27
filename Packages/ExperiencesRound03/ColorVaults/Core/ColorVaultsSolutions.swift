// ColorVaultsSolutions — feature R03-G16-08 T-R03G1608-011 (agent C) (FR-R03G1608-005; research D8;
// contracts/persistence.md). Color Vaults' kept solutions over the shared rules of VisualCoreSimulation
// (`KeptSolution`, `ActionTrace`, `KeptSolutions`): a kept solution is the effective turns of a winning play since its
// last restart, not undone, in order, then the solving commit, with ticks renumbered 1 … n. The action's trace roles
// mirror the play's undo and redo lists: a turn is a move (one move each), an undo and a redo move one entry, a restart
// returns to the start setting with no move spent, a commit judges and records nothing (`commitEntersHistory` false).
// A kept action is stored in the action's own Codable form (for example
// {"turn":{"direction":1,"gate":"g1","tick":1}}).
// A stored solution is verified by replay on a fresh play of its level (`KeptSolutions.verifies`); a stored list is
// reconciled against the catalog (`KeptSolutions.reconcile(_:levels:verifies:)`: unknown level, failed replay,
// over-long or a duplicate level: dropped and counted). The shared limit is 64 actions; a level's budget is at most 60
// turns (`ColorVaultsLevel.maxBudget`), so every honest solution with its commit fits. Integers only; no clock, no
// random source.
import VisualCoreSimulation

extension ColorVaultsAction: TraceableAction {
    /// The role of the action in the play's undo and redo lists: a turn is a move; undo, redo, restart and commit are
    /// themselves. Exact; deterministic; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .turn: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick` (any integer; only a play checks it): every other field, a turn's gate and
    /// direction, unchanged. Exact; deterministic; cost O(1).
    public func renumbered(tick: Int) -> ColorVaultsAction {
        switch self {
        case .turn(let gate, let direction, _): .turn(gate: gate, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
    // `static func commit(tick:)` is met by the enum case `commit(tick:)`.

    /// False: a check, failed or not, records nothing in the play's undo list (a failed commit leaves the setting, the
    /// moves and the history unchanged), so an undo after a failed check takes back the last turn and the trace must
    /// not push the commit (R03-G08-08 L2). Range: fixed. Deterministic; cost O(1).
    public static var commitEntersHistory: Bool { false }
}

/// A kept solution of one Color Vaults level: the effective turns of a winning play since its last restart, then the
/// solving commit, ticks 1 … n (n ≤ 64 when valid); `moves` is the winning play's moves spent. Encoded with the keys
/// `level`, `actions` and `moves`. Deterministic; cost O(actions) to compare or encode.
public typealias VaultKeptSolution = KeptSolution<ColorVaultsAction>

/// The trace of one Color Vaults play: feed it every accepted action; it builds the kept solution on a solve (nil
/// after a restore, whose history it never saw). Range: any accepted actions. Deterministic; cost O(1) amortized per
/// action.
public typealias VaultTrace = ActionTrace<ColorVaultsAction>

/// Verifying and reconciling Color Vaults' kept solutions (FR-R03G1608-005).
///
/// Range: any solutions, valid or not. Cost: see each member. Deterministic; never traps.
public enum VaultSolutions {
    /// Whether `solution` is a valid solution of `level`
    /// (``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``): its level id is the level's id, it holds
    /// 1 … ``KeptSolutions/maxActions`` (64) actions, a fresh play of the level accepts every action in order, and the
    /// final outcome is solved with exactly `solution.moves` moves spent. A level marked `certifiedImpossible` never
    /// verifies (its commit gives `impossible`, not `solved`). Deterministic; cost O(actions · chambers) plus the level
    /// fingerprint and the commits' judgements.
    public static func verifies(_ solution: VaultKeptSolution, level: ColorVaultsLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> ColorVaultsPlay in ColorVaultsPlay(level: level) },
            apply: { (play: inout ColorVaultsPlay, action: ColorVaultsAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: ColorVaultsPlay) -> Int? in
                play.outcome == .solved ? play.moves : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped, 0 … `kept.count` (``KeptSolutions/reconcile(_:levels:verifies:)``, catalog order,
    /// first id wins). A solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its
    /// level id is not in the catalog, when it does not verify, or when an earlier solution of the same level was kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k) for k solutions.
    public static func reconcile(_ kept: [VaultKeptSolution], catalog: ColorVaultsCurriculum)
        -> (kept: [VaultKeptSolution], dropped: Int) {
        let levels: [(id: String, level: ColorVaultsLevel)] = catalog.entries.map {
            (entry: VaultCurriculumEntry) -> (id: String, level: ColorVaultsLevel) in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: VaultKeptSolution, level: ColorVaultsLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
