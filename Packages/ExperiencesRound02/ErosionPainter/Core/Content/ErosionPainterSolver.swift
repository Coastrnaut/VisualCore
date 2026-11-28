// ErosionPainterSolver — feature 522 (R02-G23-02) T-R02G2302-003 (FR-R02G2302-002; clarification Q3; research R3, R5).
// The source's "iterative heightfield transport with deterministic hydraulic approximations and seed replay": a
// breadth-first search over arrangements by the number of actions from the start (the shortest path in the graph of
// arrangements), each judged on discovery by feature 521's epoch-by-epoch erosion (through its lean form
// `ErosionPainterJudge`, whose outcome equals the report's); the first winning arrangement ends the search. Within a
// depth the arrangements are expanded in ascending loss (ties keep their discovery order) and the puzzle contract's
// move order; arrangements already reached at any depth are skipped (reachability, never pruning by outcome). The plan
// (its path of moves, then `run`) is replayed through the play, whose report must agree. Work is the arrangements
// judged, counted and bounded at 20 000, never timed. Integers only. Modelled on `MyceliumArchitectSolver` (feature
// 512).

/// The breadth-first solver of Erosion Painter.
public enum ErosionPainterSolver {
    /// The largest number of arrangements judged per search (a guard, counted).
    public static let workBound = 20_000

    /// The erosion loss, zero exactly when the run wins: 16 × max(0, (the canyon cells draining elsewhere than their
    /// target on the final heights) − t_d), plus 4 × Σ over canyon cells of max(0, |h − target| − t_h), plus 1 024 when
    /// the run fails `flood` or `ridge`.
    public static func loss(_ level: ErosionPainterLevel, _ report: ErosionPainterReport) -> Int {
        var mismatches: Int = 0
        var depth: Int = 0
        for target in level.canyon {
            let row: Int = target.cell.row
            let column: Int = target.cell.column
            if report.finalDrains[row][column] != .toward(target.drain) { mismatches += 1 }
            depth += max(0, abs(report.finalHeights[row][column] - target.targetHeight) - level.depthTolerance)
        }
        var total: Int = 16 * max(0, mismatches - level.drainageTolerance) + 4 * depth
        if let failure = report.failure {
            switch failure {
            case .flood, .ridge: total += 1_024
            case .drainage, .depth: break
            }
        }
        return total
    }

    /// The erosion loss of a lean outcome, equal to ``loss(_:_:)`` of the report of the same arrangement.
    static func loss(_ level: ErosionPainterLevel, _ outcome: ErosionPainterOutcome) -> Int {
        var mismatches: Int = 0
        var depth: Int = 0
        for target in level.canyon {
            let i: Int = target.cell.row * level.width + target.cell.column
            if outcome.drains[i] != target.drain.rawValue { mismatches += 1 }
            depth += max(0, abs(outcome.heights[i] - target.targetHeight) - level.depthTolerance)
        }
        var total: Int = 16 * max(0, mismatches - level.drainageTolerance) + 4 * depth
        if let failure = outcome.failure {
            switch failure {
            case .flood, .ridge: total += 1_024
            case .drainage, .depth: break
            }
        }
        return total
    }

    /// A minimal plan of at most `maxDepth` arrangement actions, or nil when none exists within that depth or the
    /// work bound, the start already wins, or the plan does not win through the play with the same report.
    public static func solve(_ level: ErosionPainterLevel, maxDepth: Int) -> ErosionPainterSolution? {
        let puzzle = ErosionPainterPuzzle(level: level)
        let start = level.start
        let startReport = ErosionPainterJudge.outcome(level, arrangement: start)
        if startReport.wins { return nil }
        var parents: [ErosionPainterArrangement: (ErosionPainterArrangement, ErosionPainterAction)] = [:]
        var visited: Set<ErosionPainterArrangement> = [start]
        var work: Int = 1
        var counts: [Int] = [1]
        var bestLoss: Int = loss(level, startReport)
        var best: ErosionPainterArrangement = start
        var bestFailure: ErosionPainterFailure? = startReport.failure
        var layer: [(arrangement: ErosionPainterArrangement, loss: Int)] = [(start, bestLoss)]
        for depth in 0..<maxDepth {
            let ordered = layer.enumerated().sorted { a, b in
                a.element.loss != b.element.loss ? a.element.loss < b.element.loss : a.offset < b.offset
            }.map(\.element.arrangement)
            var next: [(arrangement: ErosionPainterArrangement, loss: Int)] = []
            var nextBest: (Int, ErosionPainterArrangement, ErosionPainterFailure?)?
            for arrangement in ordered {
                let state = ErosionPainterPuzzle.Position(arrangement: arrangement, actionsSpent: depth)
                for move in puzzle.moves(in: state) {
                    guard let after = puzzle.apply(move, to: state) else { continue }
                    let child = after.arrangement
                    if visited.contains(child) { continue }
                    visited.insert(child)
                    work += 1
                    if work > workBound { return nil }
                    parents[child] = (arrangement, move)
                    let report = ErosionPainterJudge.outcome(level, arrangement: child)
                    if report.wins {
                        var actions: [ErosionPainterAction] = [.run]
                        var cursor = child
                        while let (parent, action) = parents[cursor] {
                            actions.insert(action, at: 0)
                            cursor = parent
                        }
                        guard replay(level, actions) == ErosionPainterErosion.report(level, arrangement: child) else {
                            return nil
                        }
                        return ErosionPainterSolution(actions: actions, work: work, countsByDepth: counts,
                                                      nearestMissLoss: bestLoss, nearestMiss: best,
                                                      nearestMissFailure: bestFailure)
                    }
                    let childLoss = loss(level, report)
                    next.append((child, childLoss))
                    if nextBest == nil || childLoss < nextBest!.0 { nextBest = (childLoss, child, report.failure) }
                }
            }
            if next.isEmpty { return nil }
            counts.append(next.count)
            if let candidate = nextBest, candidate.0 < bestLoss {
                bestLoss = candidate.0
                best = candidate.1
                bestFailure = candidate.2
            }
            layer = next
        }
        return nil
    }

    /// The report of a play of `level` that wins with `actions` (begin, dismissTutorial when the level has one, then
    /// each action naming the current fingerprint), or nil when an action is refused or the play is not won.
    static func replay(_ level: ErosionPainterLevel, _ actions: [ErosionPainterAction]) -> ErosionPainterReport? {
        var play = ErosionPainterPlay(level: level)
        do {
            try play.handle(.begin)
            if play.stage == .tutorial { try play.handle(.dismissTutorial) }
            for action in actions { try play.apply(action, expecting: play.fingerprint) }
        } catch {
            return nil
        }
        return play.stage == .won ? play.report : nil
    }
}
