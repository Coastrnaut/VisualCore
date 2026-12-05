// ColorAlchemySpiresSolutions — feature R03-G05-08 T-R03G0508-021 (agent E) (research D2; clarification 5;
// contracts/persistence.md). Color Alchemy Spires' kept solutions over the shared rules of VisualCoreSimulation
// (`KeptSolution`, `ActionTrace`, `KeptSolutions`): a kept solution is the effective places and lifts of a winning
// play since its last restart, not undone, in order, then the solving commit, with ticks renumbered 1 … n. The
// action's trace roles mirror the play's snapshot stacks: a place and a lift are moves (one move each), an undo and a
// redo move one entry, a restart returns the start stacks with no move spent, a commit judges. A kept action is stored
// in the action's own Codable form (for example {"place":{"cell":4,"kind":1,"tick":1}}). A stored solution is
// verified by replay on a fresh play of its level (`KeptSolutions.verifies`); a stored list is reconciled against the
// catalog (`KeptSolutions.reconcile(_:levels:verifies:)`: unknown level, failed replay, over-long or a duplicate
// level: dropped and counted). Integers only; no clock, no random source.
import Foundation
import VisualCoreSimulation

extension ColorAlchemySpiresAction: TraceableAction {
    /// The role of the action in the play's undo and redo stacks: a place and a lift are moves; undo, redo, restart
    /// and commit are themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .place, .lift: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick unchanged. Exact; cost O(1).
    public func renumbered(tick: Int) -> ColorAlchemySpiresAction {
        switch self {
        case .place(let cell, let kind, _): .place(cell: cell, kind: kind, tick: tick)
        case .lift(let cell, _): .lift(cell: cell, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
    // `static func commit(tick:)` is met by the enum case `commit(tick:)`.
}

/// A kept solution of one Color Alchemy Spires level: the effective places and lifts of a winning play, then the
/// solving commit, ticks 1 … n; `moves` is the winning state's moves spent. Encoded with the keys `level`, `actions`
/// and `moves`. Deterministic; cost O(actions) to compare or encode.
public typealias SpireKeptSolution = KeptSolution<ColorAlchemySpiresAction>

/// The trace of one Color Alchemy Spires play: feed it every accepted action; it builds the kept solution on a solve
/// (nil after a restore, whose history it never saw). Deterministic; cost O(1) amortized per action.
public typealias SpireTrace = ActionTrace<ColorAlchemySpiresAction>

/// Verifying and reconciling Color Alchemy Spires' kept solutions (clarification 5; research D2). Deterministic.
public enum SpireSolutions {
    /// Whether `solution` is a valid solution of `level`
    /// (``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``): its level id is the level's id, it holds
    /// 1 … ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order, and the
    /// final state is solved with exactly `solution.moves` moves spent. A
    /// certified-impossible level never verifies (its commit fails). Deterministic; cost O(actions · cells · heights)
    /// plus the level fingerprint and the commits' judgements.
    public static func verifies(_ solution: SpireKeptSolution, level: ColorAlchemySpiresLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> ColorAlchemySpiresPlay in ColorAlchemySpiresPlay(level: level) },
            apply: { (play: inout ColorAlchemySpiresPlay, action: ColorAlchemySpiresAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: ColorAlchemySpiresPlay) -> Int? in
                play.state.status == .solved ? play.state.movesSpent : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``, catalog order, first id wins). A
    /// solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its level id is not in
    /// the catalog, when it does not verify, or when an earlier solution of the same level was kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [SpireKeptSolution], catalog: SpireCurriculum)
        -> (kept: [SpireKeptSolution], dropped: Int) {
        let levels: [(id: String, level: ColorAlchemySpiresLevel)] = catalog.entries.map {
            (entry: SpireCurriculumEntry) -> (id: String, level: ColorAlchemySpiresLevel) in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: SpireKeptSolution, level: ColorAlchemySpiresLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
