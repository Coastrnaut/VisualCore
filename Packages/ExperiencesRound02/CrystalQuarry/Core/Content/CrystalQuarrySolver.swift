// CrystalQuarrySolver — feature 532 (R02-G24-02) T-R02G2402-003 (FR-R02G2402-002; clarification Q3; research R3, R5).
// The source's "seeded lattice graph with cut-set path planning and exposed target constraints": a breadth-first
// search over plans by the number of actions from the start (a plan is its splits in order and its lifts as a set, so
// lifts in another order are one plan), each judged on discovery by feature 531's exact commit report; the first
// winning plan ends the search. Within a depth the plans are expanded in ascending loss (ties keep their discovery
// order) and the puzzle contract's move order (feature 531, research R15); plans already reached at any depth are
// skipped (reachability, never pruning by outcome). Loss = 16 × the targets buried + 1 024 when the commit fails
// `energy`, `gem` or `collapse`. The plan's actions (a `select` before each split on a plane other than the selected
// one, the splits and lifts, then `commit`) are replayed through the play, whose report must agree. Work is the plans
// judged, counted and bounded at 50 000, never timed. Integers only. Modelled on `ErosionPainterSolver` (feature 522).

/// The breadth-first solver of Crystal Quarry.
public enum CrystalQuarrySolver {
    /// The largest number of plans judged per search (a guard, counted).
    public static let workBound = 50_000

    /// The commit loss, zero exactly when the commit wins: 16 × the target nodes not exposed, plus 1 024 when the
    /// commit fails `energy`, `gem` (cleaved or carried) or `collapse`.
    public static func loss(_ level: CrystalQuarryLevel, _ report: CrystalQuarryReport) -> Int {
        let exposed: Set<Int> = Set(report.exposedNodes)
        var buried: Int = 0
        for index in 0..<level.nodes.count where level.nodes[index].kind == .target && !exposed.contains(index) {
            buried += 1
        }
        var total: Int = 16 * buried
        if let failure = report.failure {
            switch failure {
            case .energy, .cleaved, .carried, .collapse: total += 1_024
            case .buried: break
            }
        }
        return total
    }

    /// A minimal plan of at most `maxDepth` planning actions, or nil when none exists within that depth or the work
    /// bound, the start already wins, or the plan does not win through the play with the same report.
    public static func solve(_ level: CrystalQuarryLevel, maxDepth: Int) -> CrystalQuarrySolution? {
        let puzzle = CrystalQuarryPuzzle(level: level)
        let start: CrystalQuarryPlan = level.start
        let startReport: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: start)
        if startReport.wins { return nil }
        var parents: [CrystalQuarryPlan: (plan: CrystalQuarryPlan, move: CrystalQuarryMove)] = [:]
        var visited: Set<CrystalQuarryPlan> = [start]
        var work: Int = 1
        var counts: [Int] = [1]
        var bestLoss: Int = loss(level, startReport)
        var best: CrystalQuarryPlan = start
        var bestFailure: CrystalQuarryFailure? = startReport.failure
        var layer: [(plan: CrystalQuarryPlan, loss: Int)] = [(start, bestLoss)]
        for depth in 0..<max(0, maxDepth) {
            var order: [Int] = Array(0..<layer.count)
            order.sort { a, b in layer[a].loss != layer[b].loss ? layer[a].loss < layer[b].loss : a < b }
            var next: [(plan: CrystalQuarryPlan, loss: Int)] = []
            var nextBest: (loss: Int, plan: CrystalQuarryPlan, failure: CrystalQuarryFailure?)?
            for index in order {
                let plan: CrystalQuarryPlan = layer[index].plan
                let state = CrystalQuarryPuzzle.Position(plan: plan, actionsSpent: depth)
                for move in puzzle.moves(in: state) {
                    guard let after = puzzle.apply(move, to: state) else { continue }
                    let child: CrystalQuarryPlan = after.plan
                    if visited.contains(child) { continue }
                    visited.insert(child)
                    work += 1
                    if work > workBound { return nil }
                    parents[child] = (plan, move)
                    let report: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: child)
                    if report.wins {
                        var moves: [CrystalQuarryMove] = []
                        var cursor: CrystalQuarryPlan = child
                        while let link = parents[cursor] {
                            moves.insert(link.move, at: 0)
                            cursor = link.plan
                        }
                        let actions: [CrystalQuarryAction] = Self.actions(level, moves)
                        guard replay(level, actions) == report else { return nil }
                        return CrystalQuarrySolution(moves: moves, actions: actions, work: work, countsByDepth: counts,
                                                     nearestMissLoss: bestLoss, nearestMiss: best,
                                                     nearestMissFailure: bestFailure)
                    }
                    let childLoss: Int = loss(level, report)
                    next.append((child, childLoss))
                    if nextBest == nil || childLoss < (nextBest?.loss ?? Int.max) {
                        nextBest = (childLoss, child, report.failure)
                    }
                }
            }
            if next.isEmpty { return nil }
            counts.append(next.count)
            if let candidate = nextBest, candidate.loss < bestLoss {
                bestLoss = candidate.loss
                best = candidate.plan
                bestFailure = candidate.failure
            }
            layer = next
        }
        return nil
    }

    /// The play actions of `moves` on `level`: from the level's first plane selected, a `select(plane)` before each
    /// split whose plane is not the selected one, `split(cell)` or `lift(cell)` for each move, then `commit`.
    public static func actions(_ level: CrystalQuarryLevel, _ moves: [CrystalQuarryMove]) -> [CrystalQuarryAction] {
        var selected: CrystalQuarryPlane = level.planes[0]
        var actions: [CrystalQuarryAction] = []
        for move in moves {
            switch move {
            case .split(let cell, let plane):
                if plane != selected {
                    actions.append(.select(plane))
                    selected = plane
                }
                actions.append(.split(cell))
            case .lift(let cell):
                actions.append(.lift(cell))
            }
        }
        actions.append(.commit)
        return actions
    }

    /// The report of a play of `level` that wins with `actions` (begin, dismissTutorial when the level has one, then
    /// each action naming the current fingerprint), or nil when an action is refused or the play is not won.
    static func replay(_ level: CrystalQuarryLevel, _ actions: [CrystalQuarryAction]) -> CrystalQuarryReport? {
        var play = CrystalQuarryPlay(level: level)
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
