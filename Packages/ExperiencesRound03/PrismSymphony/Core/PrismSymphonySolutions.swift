// PrismSymphonySolutions — feature R03-G03-08 T-R03G0308-022 (agent F) (research D2; clarification 4;
// contracts/persistence.md). Prism Symphony's kept solutions over the shared rules of VisualCoreSimulation
// (`KeptSolution`, `ActionTrace`, `KeptSolutions`): a kept solution is the effective turns and sets of a winning play
// since its last restart, not undone, in order, then the solving commit, with ticks renumbered 1 … n. The action's
// trace roles mirror the play's snapshot stacks: a turn and a set are moves (one move each), an undo and a redo move
// one entry, a restart returns the start settings with no move spent, a commit judges. A stored solution is verified
// by replay on a fresh play of its level; a stored list is reconciled against the catalog (unknown level, failed
// replay, over-long or a duplicate level: dropped and counted). Integers only; no clock, no random source.
import Foundation
import VisualCoreSimulation

extension PrismSymphonyAction: TraceableAction {
    /// The role of the action in the play's undo and redo stacks: a turn and a set are moves; undo, redo, restart
    /// and commit are themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .turn, .set: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick unchanged. Exact; cost O(1).
    public func renumbered(tick: Int) -> PrismSymphonyAction {
        switch self {
        case .turn(let prism, let by, _): .turn(prism: prism, by: by, tick: tick)
        case .set(let prism, let index, _): .set(prism: prism, index: index, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
    // `static func commit(tick:)` is met by the enum case `commit(tick:)`.
}

/// A kept solution of one Prism Symphony level: the effective turns and sets of a winning play, then the solving
/// commit, ticks 1 … n; `moves` is the winning state's moves spent.
public typealias PrismKeptSolution = KeptSolution<PrismSymphonyAction>

/// The trace of one Prism Symphony play: feed it every accepted action; it builds the kept solution on a solve.
public typealias PrismTrace = ActionTrace<PrismSymphonyAction>

/// Verifying and reconciling Prism Symphony's kept solutions (clarification 4; research D2).
public enum PrismSolutions {
    /// Whether `solution` is a valid solution of `level`: its level id is the level's id, it holds 1 …
    /// ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order, and the final
    /// state is solved with exactly `solution.moves` moves spent. A certified-impossible level never verifies (its
    /// commit fails). The shared replay ``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``.
    /// Deterministic; cost O(actions × prisms) plus the commits' judgements.
    public static func verifies(_ solution: PrismKeptSolution, level: PrismSymphonyLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> PrismSymphonyPlay in PrismSymphonyPlay(level: level) },
            apply: { (play: inout PrismSymphonyPlay, action: PrismSymphonyAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: PrismSymphonyPlay) -> Int? in
                play.state.status == .solved ? play.state.movesSpent : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``: a level map in catalog order, the
    /// first id winning). A solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its
    /// level id is not in the catalog, when it does not verify, or when an earlier solution of the same level was
    /// kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [PrismKeptSolution], catalog: PrismCurriculum)
        -> (kept: [PrismKeptSolution], dropped: Int) {
        let levels: [(id: String, level: PrismSymphonyLevel)] = catalog.entries.map { entry in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: PrismKeptSolution, level: PrismSymphonyLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
