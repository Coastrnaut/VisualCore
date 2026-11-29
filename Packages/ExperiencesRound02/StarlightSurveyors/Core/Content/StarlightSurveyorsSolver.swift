// StarlightSurveyorsSolver — feature 542 (R02-G25-02) T-R02G2502-003 (FR-R02G2502-002; clarification Q3; research R3,
// R5). The source's "finite camera-angle/target quantization search and analytic projective ray intersection": a
// breadth-first search by turns and zooms over the states (pose, checkpoints locked), visited across all depths. Layer
// 0 holds the start with none locked; the states of a layer are settled in discovery order and settling one counts one
// unit of work; a settled state with every checkpoint locked wins and the first one ends the search; otherwise, when
// the next checkpoint passes at the state's pose (feature 541's exact checkpoint report: every pair projected, inside
// the viewport and its lens, no glare), the state with one more lock joins the same layer (a lock is free; a failing
// lock is never taken, as it can never be repaired), and the turns and zooms in the puzzle contract's order (feature
// 541, research R15) add unvisited states to the next layer (reachability, never pruning by outcome). The search
// stops at the given depth, never beyond the level's budget. The pass verdict (with the loss it comes from) is
// memoised per (checkpoint, pose) inside one search. The nearest miss is the state settled below the plan's length
// with the smallest `StarlightSurveyorsLoss`, the earliest settled on ties. The plan's moves are replayed through the
// play, which must win with the solver's own report. Work is counted and bounded at 486,031 (spec Assumptions), never
// timed. Integers only; no clock. Modelled on `CrystalQuarrySolver` (feature 532).

/// The breadth-first solver of Starlight Surveyors.
public enum StarlightSurveyorsSolver {
    /// The largest number of states settled per search (a guard, counted): 7 zoom settings × 9,919 gimbal offsets
    /// within 19 turns × 7 lock counts.
    public static let workBound: Int = 486_031

    /// A search state: the pose and the number of checkpoints locked (the locked poses no longer matter once passed).
    struct State: Hashable {
        /// The pose.
        let pose: StarlightSurveyorsPose
        /// The checkpoints locked.
        let locked: Int
    }

    /// The key of the pass memo: a checkpoint judged at a pose.
    struct PassKey: Hashable {
        /// The checkpoint index.
        let checkpoint: Int
        /// The pose.
        let pose: StarlightSurveyorsPose
    }

    /// The turns and zooms of the puzzle contract, in its order: turn x −1 … z +1, zoom −1, zoom +1.
    static let steps: [StarlightSurveyorsMove] = {
        var result: [StarlightSurveyorsMove] = []
        for move in StarlightSurveyorsPuzzle.candidates where move != .lock { result.append(move) }
        return result
    }()

    /// Whether checkpoint `checkpoint` of `level` passes at `pose`: every pair projected beyond the near depth, inside
    /// the viewport and inside its lens, and no bright star glaring through a lens it uses (false for a checkpoint the
    /// level does not have).
    public static func passes(_ level: StarlightSurveyorsLevel, checkpoint: Int, pose: StarlightSurveyorsPose) -> Bool {
        guard (0..<level.checkpoints.count).contains(checkpoint) else { return false }
        return loss(level, locked: checkpoint, pose: pose).failing == 0
    }

    /// The loss of a state of `level` with `locked` checkpoints locked at `pose`: the checkpoints unlocked, then the
    /// failing pairs and glare entries of the next checkpoint at `pose` and the failing pairs' aperture errors (none
    /// when every checkpoint is locked).
    public static func loss(_ level: StarlightSurveyorsLevel, locked: Int,
                            pose: StarlightSurveyorsPose) -> StarlightSurveyorsLoss {
        let total: Int = level.checkpoints.count
        guard locked >= 0 && locked < total else {
            return StarlightSurveyorsLoss(unlocked: max(0, total - locked), failing: 0, errors: [])
        }
        let report: StarlightSurveyorsCheckpointReport =
            StarlightSurveyorsSky.checkpointReport(level, checkpoint: locked, pose: pose, locked: false)
        var failing: Int = report.glare.count
        var errors: [StarlightSurveyorsFraction] = []
        for pair in report.pairs where !(pair.projected && pair.insideViewport && pair.insideLens) {
            failing += 1
            errors.append(pair.error)
        }
        return StarlightSurveyorsLoss(unlocked: total - locked, failing: failing, errors: errors)
    }

    /// A minimal winning plan of at most `maxDepth` turns and zooms (never beyond the level's budget), or nil when
    /// none exists within that depth or the work bound, or the plan does not win through the play with the solver's
    /// report.
    public static func solve(_ level: StarlightSurveyorsLevel, maxDepth: Int) -> StarlightSurveyorsSolution? {
        let puzzle = StarlightSurveyorsPuzzle(level: level)
        let total: Int = level.checkpoints.count
        let limit: Int = min(maxDepth, level.budget)
        guard limit >= 0 else { return nil }
        var memo: [PassKey: StarlightSurveyorsLoss] = [:]
        var parents: [State: (state: State, move: StarlightSurveyorsMove)] = [:]
        let start = State(pose: level.start, locked: 0)
        var visited: Set<State> = [start]
        var layer: [State] = [start]
        var work: Int = 0
        var counts: [Int] = []
        var poseSet: Set<StarlightSurveyorsPose> = []
        var poses: [StarlightSurveyorsPose] = []
        var best: (loss: StarlightSurveyorsLoss, state: State)?
        var depth: Int = 0
        while true {
            var layerBest: (loss: StarlightSurveyorsLoss, state: State)?
            var next: [State] = []
            var index: Int = 0
            while index < layer.count {
                let state: State = layer[index]
                index += 1
                work += 1
                if work > workBound { return nil }
                if poseSet.insert(state.pose).inserted { poses.append(state.pose) }
                if state.locked == total {
                    let missLoss: StarlightSurveyorsLoss
                    let missState: State
                    if let best {
                        missLoss = best.loss
                        missState = best.state
                    } else {
                        missLoss = cachedLoss(level, State(pose: level.start, locked: 0), &memo)
                        missState = State(pose: level.start, locked: 0)
                    }
                    var passing: [Int] = []
                    for checkpoint in 0..<total {
                        var count: Int = 0
                        for pose in poses {
                            if cachedLoss(level, State(pose: pose, locked: checkpoint), &memo).failing == 0 {
                                count += 1
                            }
                        }
                        passing.append(count)
                    }
                    return solution(level, puzzle: puzzle, moves: path(to: state, parents),
                                    nearestMiss: path(to: missState, parents), missLoss: missLoss, work: work,
                                    counts: counts, poses: poses.count, passing: passing)
                }
                let stateLoss: StarlightSurveyorsLoss = cachedLoss(level, state, &memo)
                if let current = layerBest {
                    if stateLoss < current.loss { layerBest = (stateLoss, state) }
                } else {
                    layerBest = (stateLoss, state)
                }
                if stateLoss.failing == 0 {
                    let lockedState = State(pose: state.pose, locked: state.locked + 1)
                    if visited.insert(lockedState).inserted {
                        parents[lockedState] = (state, .lock)
                        layer.append(lockedState)
                    }
                }
                if depth < limit {
                    for move in steps {
                        guard let pose = stepped(puzzle, state.pose, move) else { continue }
                        let child = State(pose: pose, locked: state.locked)
                        if visited.insert(child).inserted {
                            parents[child] = (state, move)
                            next.append(child)
                        }
                    }
                }
            }
            counts.append(layer.count)
            if let found = layerBest {
                if let current = best {
                    if found.loss < current.loss { best = found }
                } else {
                    best = found
                }
            }
            if depth >= limit || next.isEmpty { return nil }
            layer = next
            depth += 1
        }
    }

    /// The play actions of `moves`: `turn`, `zoom` and `lock` as the play's actions of the same names, then `commit`.
    public static func actions(_ moves: [StarlightSurveyorsMove]) -> [StarlightSurveyorsAction] {
        var result: [StarlightSurveyorsAction] = []
        for move in moves { result.append(StarlightSurveyorsPuzzle.action(move)) }
        result.append(.commit)
        return result
    }

    /// The report of a play of `level` that wins with `actions` (begin, dismissTutorial when the level has one, then
    /// each action naming the current fingerprint), or nil when an action is refused or the play is not won.
    static func replay(_ level: StarlightSurveyorsLevel, _ actions: [StarlightSurveyorsAction])
        -> StarlightSurveyorsReport? {
        var play = StarlightSurveyorsPlay(level: level)
        do {
            try play.handle(.begin)
            if play.stage == .tutorial { try play.handle(.dismissTutorial) }
            for action in actions { try play.apply(action, expecting: play.fingerprint) }
        } catch {
            return nil
        }
        return play.stage == .won ? play.report : nil
    }

    /// The position the puzzle reaches from the start with `moves`, or nil when a move is refused.
    static func position(_ level: StarlightSurveyorsLevel,
                         _ moves: [StarlightSurveyorsMove]) -> StarlightSurveyorsPuzzle.Position? {
        let puzzle = StarlightSurveyorsPuzzle(level: level)
        var state: StarlightSurveyorsPuzzle.Position = puzzle.initialState
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Internal

    /// The loss of `state` through the memo of (checkpoint, pose).
    static func cachedLoss(_ level: StarlightSurveyorsLevel, _ state: State,
                           _ memo: inout [PassKey: StarlightSurveyorsLoss]) -> StarlightSurveyorsLoss {
        let key = PassKey(checkpoint: state.locked, pose: state.pose)
        if let known = memo[key] { return known }
        let value: StarlightSurveyorsLoss = loss(level, locked: state.locked, pose: state.pose)
        memo[key] = value
        return value
    }

    /// The pose after the turn or zoom `move` from `pose`, or nil when the play would refuse it (budget aside).
    static func stepped(_ puzzle: StarlightSurveyorsPuzzle, _ pose: StarlightSurveyorsPose,
                        _ move: StarlightSurveyorsMove) -> StarlightSurveyorsPose? {
        switch move {
        case .turn(let axis, let step): puzzle.turned(pose, axis: axis, step: step)
        case .zoom(let step): puzzle.zoomed(pose, step: step)
        case .lock: nil
        }
    }

    /// The moves from the start to `state` along the parent links.
    static func path(to state: State,
                     _ parents: [State: (state: State, move: StarlightSurveyorsMove)]) -> [StarlightSurveyorsMove] {
        var moves: [StarlightSurveyorsMove] = []
        var cursor: State = state
        while let link = parents[cursor] {
            moves.append(link.move)
            cursor = link.state
        }
        moves.reverse()
        return moves
    }

    /// The solution of the winning `moves`, or nil when they do not solve the puzzle or do not win through the play
    /// with the same report.
    static func solution(_ level: StarlightSurveyorsLevel, puzzle: StarlightSurveyorsPuzzle,
                         moves: [StarlightSurveyorsMove], nearestMiss: [StarlightSurveyorsMove],
                         missLoss: StarlightSurveyorsLoss, work: Int, counts: [Int], poses: Int,
                         passing: [Int]) -> StarlightSurveyorsSolution? {
        guard let final = position(level, moves), puzzle.isSolved(final) else { return nil }
        let actions: [StarlightSurveyorsAction] = Self.actions(moves)
        let report: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: final.pose,
                                                                           locks: final.locks)
        guard let played = replay(level, actions), played == report else { return nil }
        var failure: StarlightSurveyorsFailure?
        if let miss = position(level, nearestMiss), miss.locks.count < level.checkpoints.count {
            var locks: [StarlightSurveyorsPose] = miss.locks
            locks.append(miss.pose)
            failure = StarlightSurveyorsSky.report(level, pose: miss.pose, locks: locks).failure
        }
        return StarlightSurveyorsSolution(moves: moves, actions: actions, work: work, countsByDepth: counts,
                                          posesSettled: poses, passing: passing, nearestMissLoss: missLoss,
                                          nearestMiss: nearestMiss, nearestMissFailure: failure)
    }
}
