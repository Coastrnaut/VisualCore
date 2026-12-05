// RippleClockworkSolutions — feature R03-G02-08 (FR-R03G0208-005, 006, 011; clarifications 4 and 8; research D2;
// contracts/persistence.md). Ripple Clockwork's kept solutions over the shared rules of VisualCoreSimulation
// (`KeptSolution`, `ActionTrace`, `KeptSolutions`): a kept solution is the effective turns, sets and shifts of a
// winning play since its last restart, not undone, in order, then the solving commit, with ticks renumbered 1 … n.
// The action's trace roles mirror the play's snapshot stacks: a turn, a set and a shift are moves (one move each), an
// undo and a redo move one entry, a restart returns the start settings with no move spent, a commit judges. A stored
// solution is verified by replay on a fresh play of its level; a stored list is reconciled against the catalog
// (unknown level, failed replay or a duplicate level: dropped and counted). Integers only; no clock, no random source.
import Foundation
import VisualCoreSimulation

extension RippleClockworkAction: TraceableAction {
    /// The role of the action in the play's undo and redo stacks: a turn, a set and a shift are moves; undo, redo,
    /// restart and commit are themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .turn, .set, .shift: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick unchanged. Exact; cost O(1).
    public func renumbered(tick: Int) -> RippleClockworkAction {
        switch self {
        case .turn(let dial, let by, _): .turn(dial: dial, by: by, tick: tick)
        case .set(let dial, let step, _): .set(dial: dial, step: step, tick: tick)
        case .shift(let selector, let by, _): .shift(selector: selector, by: by, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// A kept solution of one Ripple Clockwork level: the effective turns, sets and shifts of a winning play, then the
/// solving commit, ticks 1 … n; `moves` is the winning state's moves spent.
public typealias ClockKeptSolution = KeptSolution<RippleClockworkAction>

/// The trace of one Ripple Clockwork play: feed it every accepted action; it builds the kept solution on a solve.
public typealias ClockTrace = ActionTrace<RippleClockworkAction>

/// Verifying and reconciling Ripple Clockwork's kept solutions (clarification 4; research D2).
public enum ClockSolutions {
    /// Whether `solution` is a valid solution of `level`: its level id is the level's id, it holds 1 …
    /// ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order, and the final
    /// state is solved with exactly `solution.moves` moves spent. A certified-impossible level never verifies (its
    /// commit fails). The shared replay ``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``.
    /// Deterministic; cost O(actions × controls) plus the commits' judgements.
    public static func verifies(_ solution: ClockKeptSolution, level: RippleClockworkLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> RippleClockworkPlay in RippleClockworkPlay(level: level) },
            apply: { (play: inout RippleClockworkPlay, action: RippleClockworkAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: RippleClockworkPlay) -> Int? in
                play.state.status == .solved ? play.state.movesSpent : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``: a level map in catalog order, the
    /// first id winning). A solution is dropped when its level id is not in the catalog, when it does not verify, or
    /// when an earlier solution of the same level was kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [ClockKeptSolution], catalog: ClockCurriculum)
        -> (kept: [ClockKeptSolution], dropped: Int) {
        let levels: [(id: String, level: RippleClockworkLevel)] = catalog.entries.map { entry in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: ClockKeptSolution, level: RippleClockworkLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
