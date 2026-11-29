// CrystalQuarryDifficulty — feature 532 (R02-G24-02) T-R02G2402-003 (FR-R02G2402-002, 003; clarifications Q3,
// Q4). The solver's result and the difficulty metrics stored with every catalog level, shared by the solver, the
// generator and the witness without a cycle. Modelled on `ErosionPainterDifficulty` (feature 522).

/// What the solver found: the minimal plan and its proof.
public struct CrystalQuarrySolution: Sendable, Equatable {
    /// The plan's puzzle moves from the start, in the order the search found them.
    public let moves: [CrystalQuarryMove]
    /// The play actions of the plan: a `select` before each split on a plane other than the selected one, the splits
    /// and lifts, then `commit`.
    public let actions: [CrystalQuarryAction]
    /// The plans judged, the start included.
    public let work: Int
    /// The plans at each depth below the plan's length, every one judged and none winning.
    public let countsByDepth: [Int]
    /// The smallest loss among the plans judged at smaller depths, the start included.
    public let nearestMissLoss: Int
    /// The plan of that nearest miss.
    public let nearestMiss: CrystalQuarryPlan
    /// The nearest miss's first failure.
    public let nearestMissFailure: CrystalQuarryFailure?

    /// A solution of these values.
    public init(moves: [CrystalQuarryMove], actions: [CrystalQuarryAction], work: Int, countsByDepth: [Int],
                nearestMissLoss: Int, nearestMiss: CrystalQuarryPlan, nearestMissFailure: CrystalQuarryFailure?) {
        self.moves = moves
        self.actions = actions
        self.work = work
        self.countsByDepth = countsByDepth
        self.nearestMissLoss = nearestMissLoss
        self.nearestMiss = nearestMiss
        self.nearestMissFailure = nearestMissFailure
    }

    /// The plan's length in planning actions (splits and lifts; selects and the commit excluded).
    public var length: Int { moves.count }

    /// The plan the moves build on `level` from its start, or nil when a move is refused.
    public func plan(_ level: CrystalQuarryLevel) -> CrystalQuarryPlan? {
        let puzzle = CrystalQuarryPuzzle(level: level)
        var state: CrystalQuarryPuzzle.Position = puzzle.initialState
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state.plan
    }
}

/// The difficulty metrics of a catalog level, from the level and the solver's actual work.
public struct CrystalQuarryDifficulty: Sendable, Hashable, Codable {
    /// The witness length in planning actions (splits and lifts).
    public let witnessLength: Int
    /// The lattice cells, width × height.
    public let latticeCells: Int
    /// The chunks (one per seed).
    public let chunks: Int
    /// The cleavage planes.
    public let planes: Int
    /// The gem nodes.
    public let gemNodes: Int
    /// The target nodes.
    public let targets: Int
    /// The nodes of kind critical (targets counted apart).
    public let criticalNodes: Int
    /// The critical seams.
    public let criticalSeams: Int
    /// The energy left after the witness commit.
    public let energySlack: Int
    /// The legal moves from the start.
    public let moveSpace: Int
    /// The plans judged at depths below the witness length.
    public let searchedBelow: Int
    /// The plans the solver judged in all.
    public let work: Int
    /// The nearest miss's loss.
    public let nearestMiss: Int

    /// Difficulty metrics of these values.
    public init(witnessLength: Int, latticeCells: Int, chunks: Int, planes: Int, gemNodes: Int, targets: Int,
                criticalNodes: Int, criticalSeams: Int, energySlack: Int, moveSpace: Int, searchedBelow: Int,
                work: Int, nearestMiss: Int) {
        self.witnessLength = witnessLength
        self.latticeCells = latticeCells
        self.chunks = chunks
        self.planes = planes
        self.gemNodes = gemNodes
        self.targets = targets
        self.criticalNodes = criticalNodes
        self.criticalSeams = criticalSeams
        self.energySlack = energySlack
        self.moveSpace = moveSpace
        self.searchedBelow = searchedBelow
        self.work = work
        self.nearestMiss = nearestMiss
    }

    /// The metrics of `level` and its `solution` (the energy slack is the energy left by the commit of the plan the
    /// solution's moves build; the level's whole energy when a move is refused).
    public init(level: CrystalQuarryLevel, solution: CrystalQuarrySolution) {
        let puzzle = CrystalQuarryPuzzle(level: level)
        var targets: Int = 0
        var critical: Int = 0
        for node in level.nodes {
            switch node.kind {
            case .target: targets += 1
            case .critical: critical += 1
            case .plain: break
            }
        }
        var criticalSeams: Int = 0
        for seam in level.seams where seam.critical { criticalSeams += 1 }
        var slack: Int = level.energy
        if let plan = solution.plan(level) { slack = CrystalQuarryRock.report(level, plan: plan).energyLeft }
        var searched: Int = 0
        for count in solution.countsByDepth { searched += count }
        self.init(witnessLength: solution.length, latticeCells: level.width * level.height,
                  chunks: level.seeds.count, planes: level.planes.count, gemNodes: level.nodes.count,
                  targets: targets, criticalNodes: critical, criticalSeams: criticalSeams, energySlack: slack,
                  moveSpace: puzzle.moves(in: puzzle.initialState).count, searchedBelow: searched,
                  work: solution.work, nearestMiss: solution.nearestMissLoss)
    }
}
