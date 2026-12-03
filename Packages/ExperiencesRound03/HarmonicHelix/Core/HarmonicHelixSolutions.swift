// HarmonicHelixSolutions — feature R03-G01-08 (FR-R03G0108-005, 006, 011; clarification 4; research D5;
// contracts/persistence.md); since R03-G02-08 (research D3; contracts/persistence.md, last paragraph) the
// game-independent rule lives in VisualCoreSimulation's `KeptSolutions` and Helix keeps only its action's trace roles
// and its replay. Kept solutions: the effective actions of a winning play since its last restart, the accepted turns
// and sets not undone, in order, then the solving commit, with ticks renumbered 1 … n so the trace is
// tick-independent. `HelixTraceRecorder` (the shared `ActionTrace`) mirrors the play's undo and redo stacks from the
// accepted actions alone: every accepted turn, set, restart and commit is pushed (the play pushes a snapshot for each
// of them) and clears the redo list; an undo moves the last entry to the redo list and a redo moves it back. Restarts
// and commits stay in the list so an undo of a restart or of a blocked commit pops exactly what the play pops; they
// are dropped only when the solution is built: the entries after the last restart are taken (a restart returns the
// start dials with no move spent), the commits among them are left out (a blocked commit changes neither the steps
// nor the moves, and a failed commit ends the level, so no earlier commit can remain), and one commit is appended.
// The trace is returned only when it accounts for every move spent (one move per turn or set), which refuses a play
// restored from a save (its history before the restore is unknown). `HelixSolutions` decides which solution is kept
// (fewer moves; a tie keeps the old one), verifies one by replay on a fresh play and reconciles a stored list against
// the catalog. Integers only; no clock, no random source.
import Foundation
import VisualCoreSimulation

/// A kept solution of one level: the effective actions of a winning play, replayable on a fresh play (the shared
/// ``KeptSolution``; encoded with exactly the keys `level`, `actions` and `moves`). Not checked on creation; see
/// ``HelixSolutions/verifies(_:level:)``.
public typealias HelixKeptSolution = KeptSolution<HarmonicHelixAction>

/// Records the accepted actions of one play and builds its kept solution on a solve (research D5): the shared
/// ``ActionTrace`` over Helix actions, with the Helix entry points of the extension below.
public typealias HelixTraceRecorder = ActionTrace<HarmonicHelixAction>

/// Watching a kept solution step by step ("Step p of n"): the shared ``SolutionWatch`` over Helix actions.
public typealias HelixSolutionWatch = SolutionWatch<HarmonicHelixAction>

extension HarmonicHelixAction: TraceableAction {
    /// A turn or set is a move; undo, redo, restart and commit play their own roles. Cost: O(1).
    public var traceKind: TraceKind {
        switch self {
        case .turn, .set: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`. Cost: O(1).
    public func renumbered(tick: Int) -> HarmonicHelixAction {
        switch self {
        case .turn(let dial, let by, _): .turn(dial: dial, by: by, tick: tick)
        case .set(let dial, let step, _): .set(dial: dial, step: step, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

extension ActionTrace where Action == HarmonicHelixAction {
    /// Records `action`, which the play accepted with the resulting `state` (see ``ActionTrace/record(_:)``).
    /// `state` is not needed to mirror the stacks; it is part of the call so the caller passes the accepted result.
    /// Cost: O(1) amortized.
    public mutating func record(_ action: HarmonicHelixAction, accepted state: HarmonicHelixState) {
        record(action)
    }

    /// The kept solution of `level` for the solved `state`, or nil when the state is not solved, when the effective
    /// turns and sets since the last restart do not number exactly the moves spent (the play did not start where the
    /// recorder started, as after a restore), or when the trace would exceed ``HelixSolutions/maxActions``. The
    /// actions are those turns and sets in order, then a commit; ticks are renumbered 1 … n. Cost: O(entries).
    public func solution(level: String, solved state: HarmonicHelixState) -> HelixKeptSolution? {
        guard state.status == .solved else { return nil }
        return solution(level: level, movesSpent: state.movesSpent)
    }
}

/// Keeping, verifying and reconciling kept solutions (clarification 4; research D5); keeping and reconciling forward
/// to the shared ``KeptSolutions``, the replay is Helix's own.
public enum HelixSolutions {
    /// The most actions a kept solution may hold (``KeptSolutions/maxActions``, 64); honest traces hold at most
    /// 32 moves + 1 commit = 33.
    public static let maxActions: Int = KeptSolutions.maxActions

    /// Whether `new` replaces `old`: true when there is no old solution or `new` spends fewer moves; a tie keeps
    /// the old one. Cost O(1).
    public static func keeps(_ new: HelixKeptSolution, over old: HelixKeptSolution?) -> Bool {
        KeptSolutions.keeps(new, over: old)
    }

    /// Whether `solution` is a valid solution of `level`: its level id is the level's, it holds 1 … ``maxActions``
    /// actions, every action is accepted by a fresh play of the level in order, and the final state is solved with
    /// exactly `moves` moves spent. Deterministic; cost O(actions × dials) plus the commits' judgements.
    public static func verifies(_ solution: HelixKeptSolution, level: HarmonicHelixLevel) -> Bool {
        guard solution.level == level.id, (1...maxActions).contains(solution.actions.count) else { return false }
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
        for action in solution.actions {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.movesSpent == solution.moves
    }

    /// The kept solutions of `kept` that name a catalog level and verify against it, one per level, sorted by level
    /// id, and the number dropped. A solution is dropped when its level id is not in `catalog`, when it does not
    /// verify, or when an earlier solution (in the order of `kept`) of the same level was already kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [HelixKeptSolution], catalog: HelixCurriculum)
        -> (kept: [HelixKeptSolution], dropped: Int) {
        var levels: [String: HarmonicHelixLevel] = [:]
        for entry in catalog.entries where levels[entry.level.id] == nil {
            levels[entry.level.id] = entry.level
        }
        return KeptSolutions.reconcile(kept) { (solution: HelixKeptSolution) -> Bool in
            guard let level = levels[solution.level] else { return false }
            return verifies(solution, level: level)
        }
    }
}
