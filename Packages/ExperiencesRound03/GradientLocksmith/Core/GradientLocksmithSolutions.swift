// GradientLocksmithSolutions — feature R03-G06-08 (agent E) (research D2; contracts/persistence.md). Gradient
// Locksmith's kept solutions over the shared rules of VisualCoreSimulation (`KeptSolution`, `ActionTrace`,
// `KeptSolutions`): a kept solution is the effective turns of a winning play since its last restart, not undone, in
// order, then the solving commit, with ticks renumbered 1 … n. The action's trace roles mirror the play's undo and
// redo lists: a turn is a move (one move however many geared wheels it drags), an undo and a redo move one entry, a
// restart returns the start offsets with no move spent, a commit judges. A kept action is stored in the action's own
// Codable form, its control id included (for example {"turn":{"control":"wheel.1","direction":1,"tick":1,"wheel":1}}),
// so a replay on a fresh play checks the control as any play does. A stored solution is verified by replay on a fresh
// play of its level (`KeptSolutions.verifies`); a stored list is reconciled against the catalog
// (`KeptSolutions.reconcile(_:levels:verifies:)`: unknown level, failed replay, over-long or a duplicate level:
// dropped and counted). Integers only; no clock, no random source.
import Foundation
import VisualCoreSimulation

extension GradientLocksmithAction: TraceableAction {
    /// The role of the action in the play's undo and redo lists: a turn is a move; undo, redo, restart and commit are
    /// themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .turn: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick (wheel, direction and control) unchanged. Exact;
    /// cost O(1).
    public func renumbered(tick: Int) -> GradientLocksmithAction {
        switch self {
        case .turn(let wheel, let direction, let control, _):
            .turn(wheel: wheel, direction: direction, control: control, tick: tick)
        case .undo(let control, _): .undo(control: control, tick: tick)
        case .redo(let control, _): .redo(control: control, tick: tick)
        case .restart(let control, _): .restart(control: control, tick: tick)
        case .commit(let control, _): .commit(control: control, tick: tick)
        }
    }

    /// The commit action at tick `tick` with its canonical control id `commit`. A static function, not the enum
    /// case, because the case also carries a control. Exact; cost O(1).
    public static func commit(tick: Int) -> GradientLocksmithAction {
        .commit(control: "commit", tick: tick)
    }
}

/// A kept solution of one Gradient Locksmith level: the effective turns of a winning play, then the solving commit,
/// ticks 1 … n; `moves` is the winning state's moves spent. Encoded with the keys `level`, `actions` and `moves`.
/// Deterministic; cost O(actions) to compare or encode.
public typealias LockKeptSolution = KeptSolution<GradientLocksmithAction>

/// The trace of one Gradient Locksmith play: feed it every accepted action; it builds the kept solution on a solve
/// (nil after a restore, whose history it never saw). Deterministic; cost O(1) amortized per action.
public typealias LockTrace = ActionTrace<GradientLocksmithAction>

/// Verifying and reconciling Gradient Locksmith's kept solutions (research D2). Deterministic.
public enum LockSolutions {
    /// Whether `solution` is a valid solution of `level`
    /// (``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``): its level id is the level's id, it holds
    /// 1 … ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order (canonical
    /// controls included), and the final state is solved with exactly `solution.moves` moves spent. A
    /// certified-impossible level never verifies (its commit fails). Deterministic; cost O(actions · wheels · depth)
    /// plus the level fingerprint and the commits' judgements.
    public static func verifies(_ solution: LockKeptSolution, level: GradientLocksmithLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> GradientLocksmithPlay in GradientLocksmithPlay(level: level) },
            apply: { (play: inout GradientLocksmithPlay, action: GradientLocksmithAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: GradientLocksmithPlay) -> Int? in
                play.state.status == .solved ? play.state.movesSpent : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``, catalog order, first id wins). A
    /// solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its level id is not in
    /// the catalog, when it does not verify, or when an earlier solution of the same level was kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [LockKeptSolution], catalog: LockCurriculum)
        -> (kept: [LockKeptSolution], dropped: Int) {
        let levels: [(id: String, level: GradientLocksmithLevel)] = catalog.entries.map {
            (entry: LockCurriculumEntry) -> (id: String, level: GradientLocksmithLevel) in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: LockKeptSolution, level: GradientLocksmithLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
