// HarmonicArchipelagoSolutions — feature R03-G04-08 T-R03G0408-010/020 (agent E) (research D2; clarification 4;
// contracts/persistence.md). Harmonic Archipelago's kept solutions over the shared rules of VisualCoreSimulation
// (`KeptSolution`, `ActionTrace`, `KeptSolutions`): a kept solution is the effective tunes and sets of a winning play
// since its last restart, not undone, in order, then the solving commit, with ticks renumbered 1 … n. The action's
// trace roles mirror the play's snapshot stacks: a mode or phase tune and a mode or phase set are moves (one move
// each), an undo and a redo move one entry, a restart returns the start settings with no move spent, a commit judges.
// A stored solution is verified by replay on a fresh play of its level; a stored list is reconciled against the
// catalog (unknown level, failed replay, over-long or a duplicate level: dropped and counted). Integers only; no
// clock, no random source. R03-G05-08 T-R03G0508-008 (agent D): `verifies` and `reconcile` forward to the shared
// `KeptSolutions.verifies(_:levelID:fresh:apply:solvedMoves:)` and `reconcile(_:levels:verifies:)` (research D1 L2).
import Foundation
import VisualCoreSimulation

extension HarmonicArchipelagoAction: TraceableAction {
    /// The role of the action in the play's undo and redo stacks: a mode or phase tune and a mode or phase set are
    /// moves; undo, redo, restart and commit are themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .tuneMode, .tunePhase, .setMode, .setPhase: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick unchanged. Exact; cost O(1).
    public func renumbered(tick: Int) -> HarmonicArchipelagoAction {
        switch self {
        case .tuneMode(let island, let by, _): .tuneMode(island: island, by: by, tick: tick)
        case .tunePhase(let island, let by, _): .tunePhase(island: island, by: by, tick: tick)
        case .setMode(let island, let index, _): .setMode(island: island, index: index, tick: tick)
        case .setPhase(let island, let step, _): .setPhase(island: island, step: step, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
    // `static func commit(tick:)` is met by the enum case `commit(tick:)`.
}

/// A kept solution of one Harmonic Archipelago level: the effective tunes and sets of a winning play, then the
/// solving commit, ticks 1 … n; `moves` is the winning state's moves spent. Encoded with the keys `level`, `actions`
/// and `moves`. Deterministic; cost O(actions) to compare or encode.
public typealias ArchipelagoKeptSolution = KeptSolution<HarmonicArchipelagoAction>

/// The trace of one Harmonic Archipelago play: feed it every accepted action; it builds the kept solution on a solve
/// (nil after a restore, whose history it never saw). Deterministic; cost O(1) amortized per action.
public typealias ArchipelagoTrace = ActionTrace<HarmonicArchipelagoAction>

/// Verifying and reconciling Harmonic Archipelago's kept solutions (clarification 4; research D2). Deterministic.
public enum ArchipelagoSolutions {
    /// Whether `solution` is a valid solution of `level`: its level id is the level's id, it holds 1 …
    /// ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order, and the final
    /// state is solved with exactly `solution.moves` moves spent (the shared
    /// ``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``, R03-G05-08 research D1 L2). A
    /// certified-impossible level never verifies (its commit fails). Deterministic; cost O(actions × islands) plus
    /// the level fingerprint and the commits' judgements.
    public static func verifies(_ solution: ArchipelagoKeptSolution, level: HarmonicArchipelagoLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> HarmonicArchipelagoPlay in HarmonicArchipelagoPlay(level: level) },
            apply: { (play: inout HarmonicArchipelagoPlay, action: HarmonicArchipelagoAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: HarmonicArchipelagoPlay) -> Int? in
                play.state.status == .solved ? play.state.movesSpent : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``: the level map in catalog order,
    /// first id wins). A solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its
    /// level id is not in the catalog, when it does not verify, or when an earlier solution of the same level was
    /// kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [ArchipelagoKeptSolution], catalog: ArchipelagoCurriculum)
        -> (kept: [ArchipelagoKeptSolution], dropped: Int) {
        let levels: [(id: String, level: HarmonicArchipelagoLevel)] = catalog.entries.map {
            (entry: ArchipelagoCurriculumEntry) -> (id: String, level: HarmonicArchipelagoLevel) in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: ArchipelagoKeptSolution, level: HarmonicArchipelagoLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
