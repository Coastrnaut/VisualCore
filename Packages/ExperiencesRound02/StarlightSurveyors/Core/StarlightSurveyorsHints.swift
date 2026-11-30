// StarlightSurveyorsHints — feature 545 (R02-G25-05) T-R02G2505-002 (FR-R02G2505-002, 003, 008, 009, 010;
// SC-R02G2505-002, 003; clarifications Q1, Q3; research R1 … R5). Progressive hints computed from the current state of
// a play, and the plain-English explanation of a failed commit.
//
// While a play is `playing`, the plan is empty when the report already wins (every checkpoint locked, no failure).
// Otherwise, while the play's pose and locked poses equal those of the position after the first k of the certified
// witness's m puzzle moves (k = 0 … m − 1; turns, zooms and locks applied with `StarlightSurveyorsPuzzle.apply(_:to:)`
// from its initial state; the actions spent never compared) and the actions left cover the turns and zooms among moves
// k + 1 … m, the plan is the remaining witness moves k + 1 … m. Exact hints from a level's start therefore replay the
// certified witness's action list with no search (the positions along a minimal plan are distinct, so k is unique).
//
// Otherwise, when a checkpoint already locked does not pass at its locked pose (`StarlightSurveyorsSolver.passes`), no
// completion can win (turns never change locked poses and a hint never suggests unlock): there is no plan. Else a
// bounded breadth-first search over the states (pose, checkpoints locked) from the current pose and lock count, on the
// certifying solver's rules: per layer the states are settled in discovery order (one unit of work each, the start
// included; a state already reached is not reached again); a settled state with every checkpoint locked is the goal
// and the first one ends the search; when the next checkpoint passes at the state's pose the state with one more lock
// joins the same layer; the turns and zooms of the solver's `steps` in the puzzle contract's order (turn x −1 … z +1,
// zoom −1, zoom +1; a refused step skipped by the solver's `stepped(_:_:_:)`) add unreached states to the next layer,
// at most min(actions left, 8) layers deep. Never unlock, never the commit, never a refused step. The pass verdict is
// memoised per (checkpoint, pose) inside one search. The work is bounded at 15,000 states settled (above 2,737 poses
// within 8 turns and zooms × 5 lock counts = 13,685, so a catalog search is never truncated); the plan is nil when no
// goal is found or more would be settled.
//
// The first move of the plan gives the hint: level 1 names the kind ("Turn a gimbal", "Change the zoom", "Lock the
// checkpoint"); level 2 adds which ("Turn gimbal y down", "Zoom out" or "Zoom in", "Lock checkpoint 2"); level 3 the
// exact step in the level's words ("Turn gimbal y down to −15°", "Zoom out to 2×", "Lock checkpoint 2 at x 30°,
// y −15°, z 0°, zoom 2.5×"). With an empty plan the hint is the commit; with no plan it is `stuck`. A failed play (or
// one in `result` after a failure) gets `retry`; loading, tutorial, paused, won and `result` after a win have no hint.
// Hints never change a play, are unlimited and do not affect stars; the hint level is presentation.
//
// The failure explanation is the level's own `failureDescription` (depth, edge, aperture, glare or unfinished with its
// checkpoint, star, lens, edge, depth, near depth, overshoot, residual and allowed in their reduced words), its first
// letter capitalised, then ". " and "Undo the last action or retry the level.". Integers and strings only; no clock,
// no random source; work is counted, never measured. Modelled on `CrystalQuarryHints` (feature 535).
import Foundation

/// The plan of a play from its current state (clarification Q1): the certified witness's moves still to do, or the
/// first winning completion's turns, zooms and locks. The first move gives the hint; an empty plan means the report
/// already wins.
public struct StarlightSurveyorsHintPlan: Sendable, Equatable {
    /// The puzzle moves in order: turns, zooms and locks; never unlock or the commit.
    public let moves: [StarlightSurveyorsMove]

    /// A plan of the given moves (not checked).
    public init(moves: [StarlightSurveyorsMove]) {
        self.moves = moves
    }
}

/// What a hint suggests (clarification Q1).
public enum StarlightSurveyorsHintKind: String, Sendable, Codable {
    /// Turn a gimbal one step.
    case turn
    /// Move to the neighbouring zoom setting.
    case zoom
    /// Lock the next checkpoint at the current pose.
    case lock
    /// Every checkpoint is locked and every required star lies inside its lens: commit the alignment.
    case commit
    /// No way to win was found in the actions left: undo or unlock, or retry.
    case stuck
    /// The commit failed: undo or retry.
    case retry
}

/// One hint of a play (clarification Q1). The suggested action is the same at every level; only the text reveals more.
public struct StarlightSurveyorsHint: Sendable, Equatable {
    /// The hint level, 1 … 3: 1 names the kind of step, 2 adds which, 3 the exact step.
    public let level: Int
    /// What the hint suggests.
    public let kind: StarlightSurveyorsHintKind
    /// The suggested action: a turn, zoom or lock, `.commit` for `commit`, nil for `stuck` and `retry`.
    public let action: StarlightSurveyorsAction?
    /// The hint in plain English.
    public var text: String

    /// The text of the hint when the report already wins, at every level.
    public static let commitText: String =
        "Every checkpoint is locked and every required star lies inside its lens: commit the alignment"
    /// The text of a failed play's hint, at every level.
    public static let failedText: String = "Undo the last action or retry the level."
    /// The text shown when no way to win was found in the actions left, at every level.
    public static let stuckText: String =
        "No way to win was found in the actions left: undo or unlock, or retry the level."

    /// A hint of the given values (`level` clamped to 1 … 3) and text.
    init(level: Int, kind: StarlightSurveyorsHintKind, action: StarlightSurveyorsAction?, text: String) {
        self.level = min(3, max(1, level))
        self.kind = kind
        self.action = action
        self.text = text
    }

    /// The kind of `action`: `turn`, `zoom`, `lock` or `commit`; nil for unlock, which a hint never suggests.
    public static func kind(of action: StarlightSurveyorsAction) -> StarlightSurveyorsHintKind? {
        switch action {
        case .turn: .turn
        case .zoom: .zoom
        case .lock: .lock
        case .commit: .commit
        case .unlock: nil
        }
    }

    /// The text of the hint for `move` at `level` (clamped to 1 … 3) from `position` on `board`; nil when the rules
    /// refuse the move there (`StarlightSurveyorsPuzzle.apply(_:to:)`). Turn: "Turn a gimbal", "Turn gimbal y down"
    /// (step −1 "down", +1 "up"), "Turn gimbal y down to −15°" (the angle reached; x and z wrapped to 0 … 355°); zoom:
    /// "Change the zoom", "Zoom out" (step −1) or "Zoom in" (+1), "Zoom out to 2×" (the setting reached); lock: "Lock
    /// the checkpoint", "Lock checkpoint 2" (the locks so far + 1), "Lock checkpoint 2 at x 30°, y −15°, z 0°, zoom
    /// 2.5×" (`StarlightSurveyorsPose.words` of the pose locked).
    public static func moveText(level: Int, move: StarlightSurveyorsMove,
                                position: StarlightSurveyorsPuzzle.Position,
                                on board: StarlightSurveyorsLevel) -> String? {
        guard let next = StarlightSurveyorsPuzzle(level: board).apply(move, to: position) else { return nil }
        let clamped: Int = min(3, max(1, level))
        switch move {
        case .turn(let axis, let step):
            let which: String = "Turn " + axis.words + (step == .down ? " down" : " up")
            switch clamped {
            case 1: return "Turn a gimbal"
            case 2: return which
            default: return which + " to " + StarlightSurveyorsPose.degrees(next.pose.angle(axis))
            }
        case .zoom(let step):
            let which: String = step == .down ? "Zoom out" : "Zoom in"
            switch clamped {
            case 1: return "Change the zoom"
            case 2: return which
            default: return which + " to " + StarlightSurveyorsPose.zoomWords(next.pose.zoom)
            }
        case .lock:
            let which: String = "Lock checkpoint " + String(position.locks.count + 1)
            switch clamped {
            case 1: return "Lock the checkpoint"
            case 2: return which
            default: return which + " at " + position.pose.words
            }
        }
    }
}

/// The hint engine of Starlight Surveyors (clarification Q1).
public enum StarlightSurveyorsHints {
    /// The bound on states settled per hint search.
    public static let workBound: Int = 15_000

    /// The most turns and zooms a searched plan holds.
    public static let maxActions: Int = 8

    /// The number of turns and zooms among `moves`.
    static func actionCount(_ moves: ArraySlice<StarlightSurveyorsMove>) -> Int {
        var count: Int = 0
        for move in moves where move != .lock { count += 1 }
        return count
    }

    /// The positions after the first k of `certified`'s moves from `level`'s initial state, k = 0 … m, each applied
    /// with the puzzle contract; nil when it refuses one.
    static func prefixPositions(_ level: StarlightSurveyorsLevel,
                                certified: [StarlightSurveyorsMove]) -> [StarlightSurveyorsPuzzle.Position]? {
        let puzzle: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: level)
        var current: StarlightSurveyorsPuzzle.Position = puzzle.initialState
        var positions: [StarlightSurveyorsPuzzle.Position] = [current]
        for move in certified {
            guard let next = puzzle.apply(move, to: current) else { return nil }
            positions.append(next)
            current = next
        }
        return positions
    }

    /// The certified witness's moves still to do from `play`: when its pose and locks equal those after the first k
    /// of the witness's m moves, k = 0 … m − 1 (the largest such k), the moves k + 1 … m; nil when they equal none of
    /// them, the witness is empty or the puzzle contract refuses a witness move. The budget is not checked here.
    static func remainingCertified(_ play: StarlightSurveyorsPlay,
                                   certified: [StarlightSurveyorsMove]) -> ArraySlice<StarlightSurveyorsMove>? {
        let m: Int = certified.count
        guard m >= 1, let prefixes = prefixPositions(play.level, certified: certified) else { return nil }
        var k: Int = m - 1
        while k >= 0 {
            if prefixes[k].pose == play.pose && prefixes[k].locks == play.locks { return certified[k...] }
            k -= 1
        }
        return nil
    }

    /// Whether every checkpoint locked in `play` passes at its locked pose.
    static func locksPass(_ play: StarlightSurveyorsPlay) -> Bool {
        for index in play.locks.indices where index < play.level.checkpoints.count {
            if !StarlightSurveyorsSolver.passes(play.level, checkpoint: index, pose: play.locks[index]) {
                return false
            }
        }
        return true
    }

    /// The bounded breadth-first search of ``plan(_:certified:workBound:)`` from `play`'s pose and lock count over the
    /// states (pose, checkpoints locked): the first path to a settled state with every checkpoint locked within
    /// `min(actions left, 8)` turns and zooms, and the states settled. Nil plan (no work) when a locked checkpoint
    /// fails at its locked pose; nil when no goal is found or more than `workBound` states would be settled (the work
    /// then stops at the bound).
    static func search(_ play: StarlightSurveyorsPlay,
                       workBound: Int) -> (plan: StarlightSurveyorsHintPlan?, work: Int) {
        let level: StarlightSurveyorsLevel = play.level
        guard locksPass(play) else { return (nil, 0) }
        let total: Int = level.checkpoints.count
        let limit: Int = min(maxActions, max(0, play.actionsLeft))
        let puzzle: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: level)
        typealias State = StarlightSurveyorsSolver.State
        var memo: [StarlightSurveyorsSolver.PassKey: Bool] = [:]
        var parents: [State: (state: State, move: StarlightSurveyorsMove)] = [:]
        let start: State = State(pose: play.pose, locked: min(play.locks.count, total))
        var reached: Set<State> = [start]
        var layer: [State] = [start]
        var work: Int = 0
        var depth: Int = 0
        while true {
            var next: [State] = []
            var index: Int = 0
            while index < layer.count {
                let state: State = layer[index]
                index += 1
                guard work < workBound else { return (nil, work) }
                work += 1
                if state.locked == total {
                    return (StarlightSurveyorsHintPlan(moves: StarlightSurveyorsSolver.path(to: state, parents)), work)
                }
                let key: StarlightSurveyorsSolver.PassKey =
                    StarlightSurveyorsSolver.PassKey(checkpoint: state.locked, pose: state.pose)
                let passing: Bool
                if let known = memo[key] {
                    passing = known
                } else {
                    passing = StarlightSurveyorsSolver.passes(level, checkpoint: state.locked, pose: state.pose)
                    memo[key] = passing
                }
                if passing {
                    let locked: State = State(pose: state.pose, locked: state.locked + 1)
                    if reached.insert(locked).inserted {
                        parents[locked] = (state, .lock)
                        layer.append(locked)
                    }
                }
                if depth < limit {
                    for move in StarlightSurveyorsSolver.steps {
                        guard let pose = StarlightSurveyorsSolver.stepped(puzzle, state.pose, move) else { continue }
                        let child: State = State(pose: pose, locked: state.locked)
                        if reached.insert(child).inserted {
                            parents[child] = (state, move)
                            next.append(child)
                        }
                    }
                }
            }
            if depth >= limit || next.isEmpty { return (nil, work) }
            layer = next
            depth += 1
        }
    }

    /// The plan of `play` while `playing`: empty when the report already wins; else the certified witness's remaining
    /// moves while the play's pose and locks equal those after a prefix of the witness (`certified`: the certified
    /// plan's puzzle moves, `solution.moves`, turns, zooms and locks, no commit) and the actions left cover their turns
    /// and zooms; else the first winning path of the bounded (pose, locked) search within `min(actions left, 8)` turns
    /// and zooms. Nil in every other stage, when a locked checkpoint fails at its locked pose, when no winning path is
    /// found and when more than `workBound` states would be settled. The play is not changed.
    public static func plan(_ play: StarlightSurveyorsPlay, certified: [StarlightSurveyorsMove]?,
                            workBound: Int = workBound) -> StarlightSurveyorsHintPlan? {
        guard play.stage == .playing else { return nil }
        if play.report.wins { return StarlightSurveyorsHintPlan(moves: []) }
        if let certified, let remaining = remainingCertified(play, certified: certified), !remaining.isEmpty,
           actionCount(remaining) <= play.actionsLeft {
            return StarlightSurveyorsHintPlan(moves: Array(remaining))
        }
        return search(play, workBound: workBound).plan
    }

    /// The hint of `level` (clamped to 1 … 3) for `play` with the certified plan's puzzle moves `certified`: while
    /// `playing`, `commit` with ``StarlightSurveyorsHint/commitText`` when the plan is empty; for the plan's first
    /// move `turn`, `zoom` or `lock` with the text of ``StarlightSurveyorsHint/moveText(level:move:position:on:)``;
    /// `stuck` with ``StarlightSurveyorsHint/stuckText`` when there is no plan; when `failed` (or `result` after a
    /// failure), `retry` with ``StarlightSurveyorsHint/failedText``; nil in every other stage (loading, tutorial,
    /// paused, won, result after a win). The same action is returned at every level; the play is not changed.
    public static func hint(level: Int, play: StarlightSurveyorsPlay,
                            certified: [StarlightSurveyorsMove]?) -> StarlightSurveyorsHint? {
        switch play.stage {
        case .playing:
            break
        case .failed:
            return StarlightSurveyorsHint(level: level, kind: .retry, action: nil,
                                          text: StarlightSurveyorsHint.failedText)
        case .result:
            guard play.failure != nil else { return nil }
            return StarlightSurveyorsHint(level: level, kind: .retry, action: nil,
                                          text: StarlightSurveyorsHint.failedText)
        case .loading, .tutorial, .paused, .won:
            return nil
        }
        let stuck: StarlightSurveyorsHint =
            StarlightSurveyorsHint(level: level, kind: .stuck, action: nil, text: StarlightSurveyorsHint.stuckText)
        guard let found = plan(play, certified: certified) else { return stuck }
        guard let first = found.moves.first else {
            return StarlightSurveyorsHint(level: level, kind: .commit, action: .commit,
                                          text: StarlightSurveyorsHint.commitText)
        }
        let position: StarlightSurveyorsPuzzle.Position =
            StarlightSurveyorsPuzzle.Position(pose: play.pose, locks: play.locks, actionsSpent: play.actionsSpent)
        guard let text = StarlightSurveyorsHint.moveText(level: level, move: first, position: position,
                                                         on: play.level) else { return stuck }
        let action: StarlightSurveyorsAction = StarlightSurveyorsPuzzle.action(first)
        guard let kind = StarlightSurveyorsHint.kind(of: action) else { return stuck }
        return StarlightSurveyorsHint(level: level, kind: kind, action: action, text: text)
    }
}

/// The plain-English explanation of a failed commit (FR-R02G2505-003; clarification Q3), from the play's failure.
public struct StarlightSurveyorsFailureExplanation: Sendable, Equatable {
    /// Why the commit failed.
    public let failure: StarlightSurveyorsFailure
    /// The explanation: the sentence, one space and ``advice``.
    public var text: String

    /// The advice that ends every explanation.
    public static let advice: String = "Undo the last action or retry the level."

    /// The explanation of `play`'s failure, or nil unless the play is `failed` (or `result` after a failure): the
    /// level's words for it (``sentence(_:level:)``), one space and ``advice``.
    public init?(play: StarlightSurveyorsPlay) {
        guard play.stage == .failed || play.stage == .result, let failure = play.failure else { return nil }
        self.failure = failure
        text = Self.sentence(failure, level: play.level) + " " + Self.advice
    }

    /// The sentence of `failure` on `level`: the level's `failureDescription`, its first letter capitalised, then a
    /// full stop — depth "Checkpoint 1: star 5 depth 12, not beyond near depth 16." (a negative depth with a true minus
    /// sign); edge "Checkpoint 2: star 3 projects 1/8 beyond the right edge."; aperture "Checkpoint 2: star 3 outside
    /// lens 2, residual 5/16 of 1/64 allowed."; glare "Checkpoint 1: bright star 4 glares through lens 1, residual
    /// 1/512 within 1/256."; unfinished "Checkpoint 3 not locked: 2 of 3 locked.".
    public static func sentence(_ failure: StarlightSurveyorsFailure, level: StarlightSurveyorsLevel) -> String {
        let words: String = level.failureDescription(failure)
        return String(words.prefix(1)).uppercased() + String(words.dropFirst()) + "."
    }
}
