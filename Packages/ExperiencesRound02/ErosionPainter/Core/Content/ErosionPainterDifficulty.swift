// ErosionPainterDifficulty — feature 522 (R02-G23-02) T-R02G2302-003 (FR-R02G2302-002, 003; clarifications Q3,
// Q4). The solver's result and the difficulty metrics stored with every catalog level, shared by the solver, the
// generator and the witness without a cycle. Modelled on `MyceliumArchitectDifficulty` (feature 512).

/// What the solver found: the minimal plan and its proof.
public struct ErosionPainterSolution: Sendable, Equatable {
    /// The plan's arrangement actions, then `run`.
    public let actions: [ErosionPainterAction]
    /// The arrangements judged, the start included.
    public let work: Int
    /// The arrangements at each depth below the plan's length, every one judged and none winning.
    public let countsByDepth: [Int]
    /// The smallest loss among the arrangements judged at smaller depths, the start included.
    public let nearestMissLoss: Int
    /// The arrangement of that nearest miss.
    public let nearestMiss: ErosionPainterArrangement
    /// The nearest miss's first failure.
    public let nearestMissFailure: ErosionPainterFailure?

    /// A solution of these values.
    public init(actions: [ErosionPainterAction], work: Int, countsByDepth: [Int], nearestMissLoss: Int,
                nearestMiss: ErosionPainterArrangement, nearestMissFailure: ErosionPainterFailure?) {
        self.actions = actions
        self.work = work
        self.countsByDepth = countsByDepth
        self.nearestMissLoss = nearestMissLoss
        self.nearestMiss = nearestMiss
        self.nearestMissFailure = nearestMissFailure
    }

    /// The plan's length in arrangement actions (the run excluded).
    public var length: Int { actions.count - 1 }
}

/// The difficulty metrics of a catalog level, from the level and the solver's actual work.
public struct ErosionPainterDifficulty: Sendable, Hashable, Codable {
    /// The witness length in arrangement actions.
    public let witnessLength: Int
    /// The target canyon's cells.
    public let canyonCells: Int
    /// The board's cells, width × height.
    public let boardCells: Int
    /// The protected ridges.
    public let ridges: Int
    /// The flood basin cells.
    public let basinCells: Int
    /// The editable cells.
    public let editableCells: Int
    /// The rain sites (0 when the level declares none).
    public let rainSites: Int
    /// The legal moves from the start.
    public let moveSpace: Int
    /// The arrangements judged at depths below the witness length.
    public let searchedBelow: Int
    /// The arrangements the solver judged in all.
    public let work: Int
    /// The nearest miss's loss.
    public let nearestMiss: Int

    /// Difficulty metrics of these values.
    public init(witnessLength: Int, canyonCells: Int, boardCells: Int, ridges: Int, basinCells: Int,
                editableCells: Int, rainSites: Int, moveSpace: Int, searchedBelow: Int, work: Int, nearestMiss: Int) {
        self.witnessLength = witnessLength
        self.canyonCells = canyonCells
        self.boardCells = boardCells
        self.ridges = ridges
        self.basinCells = basinCells
        self.editableCells = editableCells
        self.rainSites = rainSites
        self.moveSpace = moveSpace
        self.searchedBelow = searchedBelow
        self.work = work
        self.nearestMiss = nearestMiss
    }

    /// The metrics of `level` and its `solution`.
    public init(level: ErosionPainterLevel, solution: ErosionPainterSolution) {
        let puzzle = ErosionPainterPuzzle(level: level)
        self.init(witnessLength: solution.length, canyonCells: level.canyon.count,
                  boardCells: level.width * level.height, ridges: level.ridges.count, basinCells: level.basin.count,
                  editableCells: level.editable.count, rainSites: level.rainSites?.count ?? 0,
                  moveSpace: puzzle.moves(in: puzzle.initialState).count,
                  searchedBelow: solution.countsByDepth.reduce(0, +), work: solution.work,
                  nearestMiss: solution.nearestMissLoss)
    }
}
