// PolarWaveglassSolutions — feature R03-G09-08 T-R03G0908-019 (agent C) (research D2; contracts/persistence.md).
// Polar Waveglass's kept solutions over the shared rules of VisualCoreSimulation (`KeptSolution`, `ActionTrace`,
// `KeptSolutions`): a kept solution is the effective dial steps of a winning play since its last restart, not undone,
// in order, then the solving commit, with ticks renumbered 1 … n. The action's trace roles mirror the play's undo and
// redo lists: a dial step is a move (one move each), an undo and a redo move one entry, a restart returns the start
// setting with no move spent, a commit judges and records nothing (`commitEntersHistory` false). A kept action is
// stored in the action's own Codable form (for example {"step":{"control":"lens0.petals","direction":1,"tick":1}}).
// A stored solution is verified by replay on a fresh play of its level (`KeptSolutions.verifies`); a stored list is
// reconciled against the catalog (`KeptSolutions.reconcile(_:levels:verifies:)`: unknown level, failed replay,
// over-long or a duplicate level: dropped and counted). Honest kept solutions of this catalog hold at most 15 actions
// (budget ≤ 14, then the commit), within the shared limit of 64. Integers only; no clock, no random source.
import VisualCoreSimulation

extension PolarWaveglassAction: TraceableAction {
    /// The role of the action in the play's undo and redo lists: a dial step is a move; undo, redo, restart and commit
    /// are themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .step: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick (a step's control and direction) unchanged.
    /// Exact; cost O(1).
    public func renumbered(tick: Int) -> PolarWaveglassAction {
        switch self {
        case .step(let control, let direction, _): .step(control: control, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
    // `static func commit(tick:)` is met by the enum case `commit(tick:)`.

    /// False: Polar Waveglass's play records nothing for a commit (a failed commit leaves the setting, the moves and
    /// the history unchanged), so an undo after a failed commit pops the last dial step and the trace must not push
    /// the commit (R03-G08-08 L2). Cost: O(1).
    public static var commitEntersHistory: Bool { false }
}

/// A kept solution of one Polar Waveglass level: the effective dial steps of a winning play, then the solving commit,
/// ticks 1 … n; `moves` is the winning play's moves spent. Encoded with the keys `level`, `actions` and `moves`.
/// Deterministic; cost O(actions) to compare or encode.
public typealias PolarKeptSolution = KeptSolution<PolarWaveglassAction>

/// The trace of one Polar Waveglass play: feed it every accepted action; it builds the kept solution on a solve (nil
/// after a restore, whose history it never saw). Deterministic; cost O(1) amortized per action.
public typealias PolarTrace = ActionTrace<PolarWaveglassAction>

/// Verifying and reconciling Polar Waveglass's kept solutions (research D2). Deterministic.
public enum PolarSolutions {
    /// Whether `solution` is a valid solution of `level`
    /// (``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``): its level id is the level's id, it holds
    /// 1 … ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order, and the
    /// final outcome is solved with exactly `solution.moves` moves spent. A certified-impossible level never verifies
    /// (its commit gives `impossible`, not `solved`). Deterministic; cost O(actions · lenses) plus the level
    /// fingerprint and the commits' judgements.
    public static func verifies(_ solution: PolarKeptSolution, level: PolarWaveglassLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> PolarWaveglassPlay in PolarWaveglassPlay(level: level) },
            apply: { (play: inout PolarWaveglassPlay, action: PolarWaveglassAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: PolarWaveglassPlay) -> Int? in
                play.outcome == .solved ? play.moves : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``, catalog order, first id wins). A
    /// solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its level id is not in
    /// the catalog, when it does not verify, or when an earlier solution of the same level was kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [PolarKeptSolution], catalog: PolarCurriculum)
        -> (kept: [PolarKeptSolution], dropped: Int) {
        let levels: [(id: String, level: PolarWaveglassLevel)] = catalog.entries.map {
            (entry: PolarCurriculumEntry) -> (id: String, level: PolarWaveglassLevel) in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: PolarKeptSolution, level: PolarWaveglassLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
