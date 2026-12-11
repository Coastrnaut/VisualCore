// KeptSolutions — feature R03-G02-08 T-R03G0208 (agent A) (clarification 4; research D2, D3;
// contracts/persistence.md §VisualCoreSimulation). The game-independent kept-solution logic lifted from Harmonic Helix
// (R03-G01-08) so Ripple Clockwork and Harmonic Helix share one rule. A game supplies only its action type through
// ``TraceableAction``.
//
// A kept solution is the effective actions of a winning play since its last restart: the accepted moves not undone,
// in order, then one solving commit, with ticks renumbered 1 … n so the trace is tick-independent. ``ActionTrace``
// mirrors the play's undo and redo stacks from the accepted actions alone: every accepted move, restart and commit is
// pushed (the play pushes a snapshot for each of them) and clears the redo list; an undo moves the last entry to the
// redo list and a redo moves it back. Restarts and commits stay in the list so an undo of a restart or of a blocked
// commit pops exactly what the play pops (an undone restart brings back the moves before it); they are dropped only
// when the solution is built: the entries after the last restart are taken, the commits among them are left out, and
// one commit is appended. The trace is returned only when its moves number exactly the moves spent, which refuses a
// play restored from a save (its history before the restore is unknown), and only when it holds at most
// ``KeptSolutions/maxActions`` actions. ``KeptSolutions`` decides which solution is kept (fewer moves; a tie keeps the
// old one) and reconciles a stored list with a caller-supplied check; ``SolutionWatch`` steps through a kept solution
// ("Step p of n"). A game whose commit records nothing in its play's history declares
// ``TraceableAction/commitEntersHistory`` false (R03-G08-08 L2), and its commits are then not traced at all.
// Integers only; no clock, no random source.
import Foundation

/// The role an action plays in the undo and redo stacks of a play.
///
/// Cost: O(1). Deterministic.
public enum TraceKind: Sendable, Equatable {
    /// A move: spends one move and is kept in a solution (a turn, a set, a shift).
    case move
    /// An undo: moves the last entry of the trace to the redo list.
    case undo
    /// A redo: moves the last undone entry back to the trace.
    case redo
    /// A restart: returns the play to its start with no move spent; a solution starts after the last one.
    case restart
    /// A commit: judges the play; a solution ends with exactly one.
    case commit
}

/// A game action that can be traced into a kept solution.
///
/// Range: `renumbered(tick:)` and `commit(tick:)` take ticks ≥ 1. Cost: O(1) per call. Deterministic.
public protocol TraceableAction: Sendable, Equatable, Codable {
    /// The role of this action in the play's undo and redo stacks.
    var traceKind: TraceKind { get }
    /// The same action at tick `tick` (every other field unchanged).
    func renumbered(tick: Int) -> Self
    /// The commit action at tick `tick`.
    static func commit(tick: Int) -> Self
    /// Whether the play pushes a snapshot for an accepted commit, so an undo after it pops the commit (feature
    /// R03-G08-08 L2). True by default; a game whose commit records nothing (an undo after it pops the last move)
    /// declares false, and ``ActionTrace`` then does not push its commits nor clear the redo list on them.
    static var commitEntersHistory: Bool { get }
}

extension TraceableAction {
    /// True: the play pushes a snapshot for each accepted commit (every game before R03-G08-08). Cost: O(1).
    public static var commitEntersHistory: Bool { true }
}

/// A kept solution of one level: the effective actions of a winning play, replayable on a fresh play.
///
/// Encoded with exactly the keys `level`, `actions` and `moves`. Cost: O(actions) to compare or encode.
/// Deterministic.
public struct KeptSolution<Action: TraceableAction>: Sendable, Equatable, Codable {
    /// The id of the level solved.
    public let level: String
    /// The effective moves in order, then the solving commit; ticks 1 … n.
    public let actions: [Action]
    /// The moves spent by the winning state.
    public let moves: Int

    /// A kept solution of `level` made of `actions` that spends `moves` moves. Not checked; a game verifies it by
    /// replay on a fresh play. Cost: O(1). Deterministic.
    public init(level: String, actions: [Action], moves: Int) {
        self.level = level
        self.actions = actions
        self.moves = moves
    }
}

/// Records the accepted actions of one play and builds its kept solution on a solve.
///
/// Feed it only actions the play accepted, in order. Every accepted move, restart and commit is pushed and clears the
/// redo list; an accepted undo moves the last entry to the redo list and an accepted redo moves it back, exactly as
/// the play's own snapshot stacks do. Cost: O(1) per action (amortized); memory O(accepted pushes). Deterministic.
public struct ActionTrace<Action: TraceableAction>: Sendable, Equatable {
    /// The entries the play's undo stack stands for, oldest first.
    private var effective: [Action] = []
    /// The entries the play's redo stack stands for, most recent last.
    private var undone: [Action] = []

    /// An empty trace, for a play at its start (or freshly restored: its trace then starts empty). Cost: O(1).
    public init() {}

    /// Records `action`, which the play accepted. A move, restart or commit is pushed and clears the redo list; an
    /// undo moves the last entry to the redo list; a redo moves it back. An undo or redo with nothing to move (a play
    /// restored from a save has history the trace never saw) changes nothing. Cost: O(1) amortized, O(undone) when
    /// a push clears the redo list. Deterministic.
    public mutating func record(_ action: Action) {
        switch action.traceKind {
        case .commit where !Action.commitEntersHistory:
            break
        case .move, .restart, .commit:
            effective.append(action)
            undone.removeAll()
        case .undo:
            if let last = effective.popLast() { undone.append(last) }
        case .redo:
            if let next = undone.popLast() { effective.append(next) }
        }
    }

    /// The kept solution of `level` for a solved play that spent `movesSpent` moves, or nil when the effective moves
    /// since the last restart do not number exactly `movesSpent` (the play did not start where the trace started, as
    /// after a restore) or when the solution would exceed ``KeptSolutions/maxActions`` actions. The actions are those
    /// moves in order, then one commit; ticks are renumbered 1 … n. The caller checks that the play is solved.
    /// Cost: O(entries). Deterministic.
    public func solution(level: String, movesSpent: Int) -> KeptSolution<Action>? {
        var start: Int = 0
        for (index, entry) in effective.enumerated() where entry.traceKind == .restart {
            start = index + 1
        }
        var actions: [Action] = []
        for entry in effective[start...] where entry.traceKind == .move {
            actions.append(entry.renumbered(tick: actions.count + 1))
        }
        guard actions.count == movesSpent else { return nil }
        actions.append(Action.commit(tick: actions.count + 1))
        guard actions.count <= KeptSolutions.maxActions else { return nil }
        return KeptSolution(level: level, actions: actions, moves: movesSpent)
    }
}

/// Keeping and reconciling kept solutions (clarification 4).
///
/// Cost: see each member. Deterministic.
public enum KeptSolutions {
    /// The most actions a kept solution may hold: 64. A longer trace is not kept and a longer stored one is dropped.
    public static let maxActions: Int = 64

    /// Whether `new` replaces `old`: true when there is no old solution or `new` spends fewer moves; a tie keeps the
    /// old one. Cost: O(1). Deterministic.
    public static func keeps<A>(_ new: KeptSolution<A>, over old: KeptSolution<A>?) -> Bool {
        guard let old else { return true }
        return new.moves < old.moves
    }

    /// The solutions of `kept` that pass `verifies`, one per level, sorted by level id, and the number dropped. A
    /// solution is dropped when it has more than ``maxActions`` actions, when `verifies` refuses it (an unknown level,
    /// a failed replay) or when an earlier solution (in the order of `kept`) of the same level was already kept;
    /// `verifies` is not called for an over-long solution or a duplicate.
    /// Cost: O(k log k) plus Σ `verifies`. Deterministic when `verifies` is.
    public static func reconcile<A>(_ kept: [KeptSolution<A>], verifies: (KeptSolution<A>) -> Bool)
        -> (kept: [KeptSolution<A>], dropped: Int) {
        var seen: Set<String> = []
        var result: [KeptSolution<A>] = []
        var dropped: Int = 0
        for solution in kept {
            guard solution.actions.count <= maxActions, !seen.contains(solution.level), verifies(solution) else {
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

/// Watching a kept solution: the solution and the number of its actions applied so far.
///
/// Range: `index` 0 … `count`. Cost: O(1) per member. Deterministic.
public struct SolutionWatch<Action: TraceableAction>: Sendable, Equatable {
    /// The kept solution being watched.
    public let solution: KeptSolution<Action>
    /// The number of actions applied so far (0 … ``count``).
    public private(set) var index: Int

    /// A watch of `solution` before its first action (index 0). Cost: O(1).
    public init(solution: KeptSolution<Action>) {
        self.solution = solution
        self.index = 0
    }

    /// The solution's action count.
    public var count: Int { solution.actions.count }

    /// The next action to apply, or nil when every action was applied.
    public var next: Action? {
        index < count ? solution.actions[index] : nil
    }

    /// The watch after one more action, or nil when every action was already applied (past the end).
    /// Cost: O(1). Deterministic.
    public func advanced() -> SolutionWatch<Action>? {
        guard index < count else { return nil }
        var copy: SolutionWatch<Action> = self
        copy.index += 1
        return copy
    }

    /// The watching value shown and read aloud: "Step p of n" (p actions applied of n).
    public var text: String { Self.text(step: index, count: count) }

    /// "Step `step` of `count`", the integers printed as given. Cost: O(1). Deterministic.
    public static func text(step: Int, count: Int) -> String {
        "Step \(step) of \(count)"
    }
}

// Addition — feature R03-G03-08 T-R03G0308-006 (agent B) (research D1; contracts/persistence.md
// §VisualCoreSimulation): the keep-and-merge Ripple Clockwork and Harmonic Helix each wrote out, lifted unchanged.
extension KeptSolutions {
    /// Keeps `new` in `kept` when ``keeps(_:over:)`` prefers it to the solution of the same level already there (or
    /// when there is none): an old solution is replaced in place, a new level is appended and the list re-sorted by
    /// level id (ascending `<` on the id). A tie or a longer `new` leaves `kept` unchanged. `kept` is expected to be
    /// sorted by level id with at most one solution per level, as ``reconcile(_:verifies:)`` returns it; the first
    /// solution of the level is the one compared and replaced. Returns whether `new` was kept.
    /// Cost: O(k) to find, O(k log k) when a level is added. Deterministic.
    @discardableResult
    public static func merge<A>(_ new: KeptSolution<A>, into kept: inout [KeptSolution<A>]) -> Bool {
        let index: Int? = kept.firstIndex { (other: KeptSolution<A>) -> Bool in other.level == new.level }
        let old: KeptSolution<A>? = index.map { (position: Int) -> KeptSolution<A> in kept[position] }
        guard keeps(new, over: old) else { return false }
        if let index {
            kept[index] = new
        } else {
            kept.append(new)
            kept.sort { (lhs: KeptSolution<A>, rhs: KeptSolution<A>) -> Bool in lhs.level < rhs.level }
        }
        return true
    }
}

// Addition — feature R03-G05-08 T-R03G0508-005 (agent A) (research D1 L2; contracts/persistence.md
// §VisualCoreSimulation): the kept-solution replay and the catalog reconcile Prism Symphony, Ripple Clockwork and
// Harmonic Archipelago each wrote out (`<Game>Solutions.verifies` and `reconcile`), lifted with the same checks in the
// same order.
extension KeptSolutions {
    /// Whether `solution` replays to a solve of level `levelID`: its id equals `levelID`, it holds 1 …
    /// ``maxActions`` actions, `apply` accepts every action in order on the play `fresh()` returns (a refusal fails
    /// the check at once), and `solvedMoves` of the play at the end (nil unless it is solved) equals `solution.moves`.
    ///
    /// - Parameters:
    ///   - solution: the kept solution to replay.
    ///   - levelID: the id of the level it must solve.
    ///   - fresh: a fresh play of that level at its start (called once, after the id and length checks).
    ///   - apply: carries out one action on the play; false when the play refuses it.
    ///   - solvedMoves: the moves spent by a solved play, or nil when the play is not solved.
    /// Cost: O(actions) plus the play's own work. Deterministic when the closures are.
    public static func verifies<A: TraceableAction, P>(_ solution: KeptSolution<A>, levelID: String,
                                                       fresh: () -> P, apply: (inout P, A) -> Bool,
                                                       solvedMoves: (P) -> Int?) -> Bool {
        guard solution.level == levelID, (1...maxActions).contains(solution.actions.count) else { return false }
        var play: P = fresh()
        for action in solution.actions {
            guard apply(&play, action) else { return false }
        }
        guard let moves = solvedMoves(play) else { return false }
        return moves == solution.moves
    }

    /// ``reconcile(_:verifies:)`` against a catalog: a level map is built from `levels` in their order (catalog
    /// order; the first level of an id wins), then a solution whose level is not in the map is dropped, and one whose
    /// level is in it passes when `verifies(solution, level)` is true. The result is sorted by level id, one solution
    /// per level, with the number dropped.
    ///
    /// Cost: O(levels) for the map plus ``reconcile(_:verifies:)``. Deterministic when `verifies` is.
    public static func reconcile<A: TraceableAction, L>(_ kept: [KeptSolution<A>], levels: [(id: String, level: L)],
                                                        verifies: (KeptSolution<A>, L) -> Bool)
        -> (kept: [KeptSolution<A>], dropped: Int) {
        var map: [String: L] = [:]
        for entry in levels where map[entry.id] == nil {
            map[entry.id] = entry.level
        }
        return reconcile(kept) { (solution: KeptSolution<A>) -> Bool in
            guard let level = map[solution.level] else { return false }
            return verifies(solution, level)
        }
    }
}
