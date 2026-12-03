// HarmonicHelixSolutions — feature R03-G01-08 (FR-R03G0108-005, 006, 011; clarification 4; research D5;
// contracts/persistence.md). Kept solutions: the effective actions of a winning play since its last restart, the
// accepted turns and sets not undone, in order, then the solving commit, with ticks renumbered 1 … n so the trace is
// tick-independent. `HelixTraceRecorder` mirrors the play's undo and redo stacks from the accepted actions alone:
// every accepted turn, set, restart and commit is pushed (the play pushes a snapshot for each of them) and clears the
// redo list; an undo moves the last entry to the redo list and a redo moves it back. Restarts and commits stay in the
// list so an undo of a restart or of a blocked commit pops exactly what the play pops; they are dropped only when the
// solution is built: the entries after the last restart are taken (a restart returns the start dials with no move
// spent), the commits among them are left out (a blocked commit changes neither the steps nor the moves, and a
// failed commit ends the level, so no earlier commit can remain), and one commit is appended. The trace is returned
// only when it accounts for every move spent (one move per turn or set), which refuses a play restored from a save
// (its history before the restore is unknown). `HelixSolutions` decides which solution is kept (fewer moves; a tie
// keeps the old one), verifies one by replay on a fresh play and reconciles a stored list against the catalog.
// Integers only; no clock, no random source.
import Foundation

/// A kept solution of one level: the effective actions of a winning play, replayable on a fresh play.
public struct HelixKeptSolution: Sendable, Equatable, Codable {
    /// The id of the level solved.
    public let level: String
    /// The effective turns and sets in order, then the solving commit; ticks 1 … n.
    public let actions: [HarmonicHelixAction]
    /// The moves spent by the winning state.
    public let moves: Int

    /// A kept solution of `level` made of `actions` that spends `moves` moves. Not checked; see
    /// ``HelixSolutions/verifies(_:level:)``.
    public init(level: String, actions: [HarmonicHelixAction], moves: Int) {
        self.level = level
        self.actions = actions
        self.moves = moves
    }
}

/// Records the accepted actions of one play and builds its kept solution on a solve (research D5).
///
/// Feed it only actions the play accepted, in order. Every accepted turn, set, restart and commit is pushed and clears
/// the redo list; an accepted undo moves the last entry to the redo list and an accepted redo moves it back, exactly
/// as the play's own snapshot stacks do. Cost: O(1) per action (amortized); memory O(accepted pushes).
public struct HelixTraceRecorder: Sendable, Equatable {
    /// The entries the play's undo stack stands for, oldest first.
    private var effective: [HarmonicHelixAction] = []
    /// The entries the play's redo stack stands for, most recent last.
    private var undone: [HarmonicHelixAction] = []

    /// An empty recorder, for a play at its start (or freshly restored: its trace then starts empty).
    public init() {}

    /// Records `action`, which the play accepted with the resulting `state`. A turn, set, restart or commit is pushed
    /// and clears the redo list; an undo moves the last entry to the redo list; a redo moves it back. An undo or redo
    /// with nothing to move (a play restored from a save has history the recorder never saw) changes nothing.
    /// `state` is not needed to mirror the stacks; it is part of the call so the caller passes the accepted result.
    public mutating func record(_ action: HarmonicHelixAction, accepted state: HarmonicHelixState) {
        switch action {
        case .turn, .set, .restart, .commit:
            effective.append(action)
            undone.removeAll()
        case .undo:
            if let last = effective.popLast() { undone.append(last) }
        case .redo:
            if let next = undone.popLast() { effective.append(next) }
        }
    }

    /// The kept solution of `level` for the solved `state`, or nil when the state is not solved, when the effective
    /// turns and sets since the last restart do not number exactly the moves spent (the play did not start where the
    /// recorder started, as after a restore), or when the trace would exceed ``HelixSolutions/maxActions``. The
    /// actions are those turns and sets in order, then a commit; ticks are renumbered 1 … n. Cost: O(entries).
    public func solution(level: String, solved state: HarmonicHelixState) -> HelixKeptSolution? {
        guard state.status == .solved else { return nil }
        var start: Int = 0
        for (index, entry) in effective.enumerated() {
            if case .restart = entry { start = index + 1 }
        }
        var actions: [HarmonicHelixAction] = []
        for entry in effective[start...] {
            let tick: Int = actions.count + 1
            switch entry {
            case .turn(let dial, let by, _): actions.append(.turn(dial: dial, by: by, tick: tick))
            case .set(let dial, let step, _): actions.append(.set(dial: dial, step: step, tick: tick))
            case .undo, .redo, .restart, .commit: break
            }
        }
        guard actions.count == state.movesSpent else { return nil }
        actions.append(.commit(tick: actions.count + 1))
        guard actions.count <= HelixSolutions.maxActions else { return nil }
        return HelixKeptSolution(level: level, actions: actions, moves: state.movesSpent)
    }
}

/// Keeping, verifying and reconciling kept solutions (clarification 4; research D5).
public enum HelixSolutions {
    /// The most actions a kept solution may hold; honest traces hold at most 32 moves + 1 commit = 33.
    public static let maxActions: Int = 64

    /// Whether `new` replaces `old`: true when there is no old solution or `new` spends fewer moves; a tie keeps
    /// the old one. Cost O(1).
    public static func keeps(_ new: HelixKeptSolution, over old: HelixKeptSolution?) -> Bool {
        guard let old else { return true }
        return new.moves < old.moves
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
        var seen: Set<String> = []
        var result: [HelixKeptSolution] = []
        var dropped: Int = 0
        for solution in kept {
            guard !seen.contains(solution.level), let level = levels[solution.level],
                  verifies(solution, level: level) else {
                dropped += 1
                continue
            }
            seen.insert(solution.level)
            result.append(solution)
        }
        result.sort { $0.level < $1.level }
        return (kept: result, dropped: dropped)
    }
}
