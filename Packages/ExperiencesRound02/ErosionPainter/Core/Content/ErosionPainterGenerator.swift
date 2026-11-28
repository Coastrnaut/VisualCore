// ErosionPainterGenerator — feature 522 (R02-G23-02) T-R02G2302-003 (FR-R02G2302-001, 005, 007; clarification Q2;
// research R2, R4, R7). Builds each catalog level from its manifest entry: candidate c of entry n draws from
// `SeededRandom(seed: SeedDerivation.derive(plannedSeed, index: c))`, in this order — the outlet's column on the bottom
// edge (the grid is the band's side W = H, the floor 0 and the ceiling 40), one seeded bump 0 … relief per cell row by
// row for the table-land start heights (10 + 2 · (row distance to the bottom) + (column distance to the outlet) +
// bump, clamped to the ceiling), the editable cells, the rain sites, the fixed rain cell, the rain amount, the erosion
// rate, the capacity, the epochs, the plan (the band's length p, the emphasised kind first, the rest uniformly among
// the kinds still possible, never two edits that cancel) and then the ridge count, the basin count and the tolerances
// t_d and t_h. The winning arrangement is the plan; it is run on a probe level (no ridges or basin, a placeholder
// canyon) and the canyon, ridges and basin are taken from that run: the canyon is the cells other than the outlet that
// drain toward a neighbour on the final heights and carried flow in the last epoch, ascending, at most the band's
// canyon length and always including the one whose height changed most from the level's start (ties by cell order),
// each with its final drain and height as target; the ridges are the first cells, ascending, other than the outlet,
// canyon and editable cells, whose height never fell in the run, guarded at their lowest height; the basin is the
// first cells, other than the outlet, ridges, canyon and editable cells, that never were a pit receiving water. A
// candidate is skipped when the level rules refuse it (a start that already wins included), its grid (start heights,
// outlet, editable cells, rain sites) equals the previous level's, the solver's minimal plan is not p actions long or
// the plan does not win through the play; at most 1 024 candidates, then `generation(n)`. The catalog is built once
// per process and cached. Integers only; no clock. Modelled on `MyceliumArchitectGenerator` (feature 512).
import Synchronization
import VisualCoreSimulation

/// A generated catalog level with its certificate.
public struct ErosionPainterGeneratedLevel: Sendable, Equatable {
    /// The manifest entry.
    public let entry: ErosionPainterManifestEntry
    /// The level.
    public let level: ErosionPainterLevel
    /// The solver's minimal plan and proof.
    public let solution: ErosionPainterSolution
    /// The difficulty metrics.
    public let difficulty: ErosionPainterDifficulty
    /// The candidates skipped before this one.
    public let skipped: Int

    /// A generated level of these values.
    public init(entry: ErosionPainterManifestEntry, level: ErosionPainterLevel, solution: ErosionPainterSolution,
                difficulty: ErosionPainterDifficulty, skipped: Int) {
        self.entry = entry
        self.level = level
        self.solution = solution
        self.difficulty = difficulty
        self.skipped = skipped
    }
}

/// The band profiles of clarification Q2.
public struct ErosionPainterBandProfile: Sendable, Hashable {
    /// The grid width and height W = H.
    public let side: Int
    /// The largest seeded bump added to a start height.
    public let relief: Int
    /// The editable cell count.
    public let editableCells: Int
    /// The rain site count.
    public let rainSites: Int
    /// The rain amount range a.
    public let rain: ClosedRange<Int>
    /// The erosion rate range k.
    public let rate: ClosedRange<Int>
    /// The capacity factor range q (never below the drawn k).
    public let capacity: ClosedRange<Int>
    /// The epoch range E.
    public let epochs: ClosedRange<Int>
    /// The material reserve.
    public let reserve: Int
    /// The longest canyon.
    public let canyonLength: Int
    /// The ridge count range (fewer when fewer cells qualify).
    public let ridges: ClosedRange<Int>
    /// The basin cell count range (fewer when fewer cells qualify).
    public let basinCells: ClosedRange<Int>
    /// The drainage tolerance range t_d.
    public let drainageTolerance: ClosedRange<Int>
    /// The depth tolerance range t_h.
    public let depthTolerance: ClosedRange<Int>
    /// The plan length p.
    public let plan: Int

    /// A profile of these values.
    public init(side: Int, relief: Int, editableCells: Int, rainSites: Int, rain: ClosedRange<Int>,
                rate: ClosedRange<Int>, capacity: ClosedRange<Int>, epochs: ClosedRange<Int>, reserve: Int,
                canyonLength: Int, ridges: ClosedRange<Int>, basinCells: ClosedRange<Int>,
                drainageTolerance: ClosedRange<Int>, depthTolerance: ClosedRange<Int>, plan: Int) {
        self.side = side
        self.relief = relief
        self.editableCells = editableCells
        self.rainSites = rainSites
        self.rain = rain
        self.rate = rate
        self.capacity = capacity
        self.epochs = epochs
        self.reserve = reserve
        self.canyonLength = canyonLength
        self.ridges = ridges
        self.basinCells = basinCells
        self.drainageTolerance = drainageTolerance
        self.depthTolerance = depthTolerance
        self.plan = plan
    }

    /// The profile of `band` (1 … 5).
    public static func band(_ band: Int) -> ErosionPainterBandProfile {
        switch band {
        case 1:
            ErosionPainterBandProfile(side: 6, relief: 1, editableCells: 3, rainSites: 2, rain: 2...3, rate: 1...1,
                                      capacity: 2...3, epochs: 4...6, reserve: 4, canyonLength: 6, ridges: 1...1,
                                      basinCells: 1...1, drainageTolerance: 0...0, depthTolerance: 1...1, plan: 1)
        case 2:
            ErosionPainterBandProfile(side: 7, relief: 2, editableCells: 4, rainSites: 3, rain: 2...3, rate: 1...2,
                                      capacity: 2...4, epochs: 5...7, reserve: 6, canyonLength: 8, ridges: 1...2,
                                      basinCells: 1...2, drainageTolerance: 0...1, depthTolerance: 1...1, plan: 2)
        case 3:
            ErosionPainterBandProfile(side: 8, relief: 2, editableCells: 5, rainSites: 3, rain: 2...4, rate: 1...2,
                                      capacity: 2...4, epochs: 5...8, reserve: 8, canyonLength: 10, ridges: 2...2,
                                      basinCells: 2...2, drainageTolerance: 0...1, depthTolerance: 0...1, plan: 3)
        case 4:
            ErosionPainterBandProfile(side: 9, relief: 3, editableCells: 6, rainSites: 4, rain: 3...4, rate: 1...2,
                                      capacity: 3...5, epochs: 2...4, reserve: 10, canyonLength: 12, ridges: 2...3,
                                      basinCells: 2...2, drainageTolerance: 0...1, depthTolerance: 0...1, plan: 3)
        default:
            ErosionPainterBandProfile(side: 10, relief: 3, editableCells: 6, rainSites: 4, rain: 3...5, rate: 1...2,
                                      capacity: 3...6, epochs: 1...3, reserve: 12, canyonLength: 12, ridges: 3...3,
                                      basinCells: 2...3, drainageTolerance: 0...0, depthTolerance: 0...1, plan: 4)
        }
    }
}

/// The seeded generator and the catalog.
public enum ErosionPainterGenerator {
    /// The catalog id of the digest.
    public static let catalogID = "erosion-painter"
    /// The candidates tried per entry before `generation(n)`.
    public static let candidateBound = 4096
    /// The bedrock floor of every catalog level.
    public static let floor = 0
    /// The ceiling of every catalog level.
    public static let ceiling = 40

    /// The kind of one plan action.
    enum Kind: CaseIterable { case raise, lower, spillway, rain }

    /// The catalog, built once per process.
    private static let cache = Mutex<Result<[ErosionPainterGeneratedLevel], ErosionPainterError>?>(nil)

    /// The level of `entry`, certified, or `generation(number)`.
    public static func generate(_ entry: ErosionPainterManifestEntry, previous: ErosionPainterLevel?)
        throws(ErosionPainterError) -> ErosionPainterGeneratedLevel {
        try generate(entry, previous: previous, profile: nil)
    }

    /// The level of `entry` built with `profile` in place of the band's (nil: the band's), or `generation(number)`.
    static func generate(_ entry: ErosionPainterManifestEntry, previous: ErosionPainterLevel?,
                         profile: ErosionPainterBandProfile?) throws(ErosionPainterError)
        -> ErosionPainterGeneratedLevel {
        for index in 0..<candidateBound {
            if let generated = candidate(entry, index: index, previous: previous, profile: profile) {
                return generated
            }
        }
        throw .generation(entry.number)
    }

    /// The whole catalog in manifest order, built on the first call and cached for the process.
    public static func catalog() throws(ErosionPainterError) -> [ErosionPainterGeneratedLevel] {
        let result = cache.withLock { (value: inout Result<[ErosionPainterGeneratedLevel], ErosionPainterError>?)
            -> Result<[ErosionPainterGeneratedLevel], ErosionPainterError> in
            if let value { return value }
            let built = Result { () throws(ErosionPainterError) -> [ErosionPainterGeneratedLevel] in try build() }
            value = built
            return built
        }
        return try result.get()
    }

    /// The whole catalog in manifest order, built now.
    static func build() throws(ErosionPainterError) -> [ErosionPainterGeneratedLevel] {
        var levels: [ErosionPainterGeneratedLevel] = []
        var previous: ErosionPainterLevel?
        for entry in ErosionPainterManifest.entries {
            let generated = try generate(entry, previous: previous)
            levels.append(generated)
            previous = generated.level
        }
        return levels
    }

    /// The catalog digest over the level fingerprints in manifest order (R02-F24).
    public static func digest(_ levels: [ErosionPainterLevel]) -> String {
        PuzzleCatalog<ErosionPainterPuzzle>.digest(id: catalogID, identities: levels.map(\.fingerprint))
    }

    /// The level id of manifest number `number`: "erosion-painter-NNN".
    static func id(_ number: Int) -> String {
        var digits = String(number)
        while digits.count < 3 { digits = "0" + digits }
        return "erosion-painter-" + digits
    }

    /// Whether two levels share a grid: start heights, outlets, editable cells and rain sites (FR-R02G2302-007).
    static func sameBoard(_ a: ErosionPainterLevel, _ b: ErosionPainterLevel) -> Bool {
        a.heights == b.heights && a.outlets == b.outlets && a.editable == b.editable && a.rainSites == b.rainSites
    }

    /// Candidate `index` of `entry`, or nil when it does not qualify.
    static func candidate(_ entry: ErosionPainterManifestEntry, index: Int, previous: ErosionPainterLevel?,
                          profile: ErosionPainterBandProfile? = nil) -> ErosionPainterGeneratedLevel? {
        try? attempt(entry, index: index, previous: previous, profile: profile).get()
    }

    /// Why a candidate was skipped.
    enum Skip: String, Error, CaseIterable {
        /// A draw found no free cell or no possible plan action.
        case draw
        /// The probe level was refused, a plan action was refused or the run had no epoch.
        case probe
        /// No cell qualified for the canyon.
        case canyon
        /// The level rules refused the level (a start that already wins included).
        case refused
        /// The grid equals the previous level's.
        case sameBoard
        /// The plan without one of its actions already wins, so the minimal plan is shorter than p (the solver
        /// would find it; this check only answers sooner).
        case shorter
        /// The solver found no plan of exactly p actions within the work bound.
        case notMinimal
        /// The plan does not win through the play.
        case replay
    }

    /// Candidate `index` of `entry`: the certified level, or why it was skipped.
    /// `profile` replaces the band's profile (tests of the skip rules and of `generation(n)`).
    static func attempt(_ entry: ErosionPainterManifestEntry, index: Int, previous: ErosionPainterLevel?,
                        profile given: ErosionPainterBandProfile? = nil) -> Result<ErosionPainterGeneratedLevel, Skip> {
        let profile = given ?? ErosionPainterBandProfile.band(entry.band)
        var random = SeededRandom(seed: SeedDerivation.derive(entry.plannedSeed, index: UInt64(index)))
        let side: Int = profile.side
        let outlet = ErosionPainterCell(column: random.int(1...(side - 2)), row: side - 1)
        var heights: [[Int]] = []
        for row in 0..<side {
            var line: [Int] = []
            for column in 0..<side {
                let base: Int = 10 + 2 * (side - 1 - row) + abs(column - outlet.column)
                line.append(min(ceiling, base + random.int(0...profile.relief)))
            }
            heights.append(line)
        }
        func drawCells(_ count: Int, excluding: Set<ErosionPainterCell>,
                       _ random: inout SeededRandom) -> [ErosionPainterCell]? {
            var cells: [ErosionPainterCell] = []
            var taken: Set<ErosionPainterCell> = excluding
            for _ in 0..<count {
                var drawn: ErosionPainterCell?
                for _ in 0..<64 {
                    let cell = ErosionPainterCell(column: random.int(0...(side - 1)), row: random.int(0...(side - 1)))
                    if !taken.contains(cell) {
                        drawn = cell
                        break
                    }
                }
                guard let drawn else { return nil }
                taken.insert(drawn)
                cells.append(drawn)
            }
            return cells.sorted()
        }
        guard let editable = drawCells(profile.editableCells, excluding: [outlet], &random),
              let sites = drawCells(profile.rainSites, excluding: [outlet], &random),
              let fixed = drawCells(1, excluding: Set(sites + [outlet]), &random) else { return .failure(.draw) }
        let rainAmount: Int = random.int(profile.rain)
        let rate: Int = random.int(profile.rate)
        let capacity: Int = random.int(max(rate, profile.capacity.lowerBound)...profile.capacity.upperBound)
        let epochs: Int = random.int(profile.epochs)
        // The plan: the band's p actions, the emphasised kind first, never two edits on a cell in opposite directions.
        var plan: [ErosionPainterAction] = []
        var direction: [ErosionPainterCell: Int] = [:]
        var freeSites: [ErosionPainterCell] = sites
        var rains: Int = 0
        for step in 0..<profile.plan {
            let raisable = editable.filter { (direction[$0] ?? 0) >= 0 }
            let lowerable = editable.filter { (direction[$0] ?? 0) <= 0 }
            var kinds: [Kind] = []
            if !raisable.isEmpty { kinds.append(.raise) }
            if !lowerable.isEmpty { kinds.append(.lower); kinds.append(.spillway) }
            if !freeSites.isEmpty { kinds.append(.rain) }
            guard !kinds.isEmpty else { return .failure(.draw) }
            var kind: Kind = kinds[random.int(0...(kinds.count - 1))]
            if step == 0 {
                let emphasised: Kind? = switch entry.emphasis {
                case "raise terrain": .raise
                case "lower terrain": .lower
                case "dig spillway": .spillway
                case "place rain": .rain
                default: nil
                }
                if let emphasised, kinds.contains(emphasised) { kind = emphasised }
            }
            switch kind {
            case .raise:
                let cell = raisable[random.int(0...(raisable.count - 1))]
                direction[cell] = 1
                plan.append(.raise(cell))
            case .lower, .spillway:
                let cell = lowerable[random.int(0...(lowerable.count - 1))]
                direction[cell] = -1
                plan.append(kind == .lower ? .lower(cell) : .spillway(cell))
            case .rain:
                let site = freeSites.remove(at: random.int(0...(freeSites.count - 1)))
                rains += 1
                plan.append(.rain(site))
            }
        }
        let ridgeCount: Int = random.int(profile.ridges)
        let basinCount: Int = random.int(profile.basinCells)
        let drainageTolerance: Int = random.int(profile.drainageTolerance)
        let depthTolerance: Int = random.int(profile.depthTolerance)
        let maxClouds: Int = min(6, rains + 1)
        // The probe: no ridges or basin, a placeholder canyon on (0, 0) (never the outlet, which is on the bottom row).
        let corner = ErosionPainterCell(column: 0, row: 0)
        guard let probe = try? ErosionPainterLevel(
            id: "probe", seed: 0, difficulty: entry.band, width: side, height: side, heights: heights, floor: floor,
            ceiling: ceiling, outlets: [outlet], ridges: [], basin: [],
            canyon: [ErosionPainterCanyonCell(cell: corner, drain: .east, targetHeight: heights[0][0])],
            drainageTolerance: drainageTolerance, depthTolerance: depthTolerance, editable: editable,
            reserve: profile.reserve, maxClouds: maxClouds, fixedRain: fixed, rainAmount: rainAmount,
            erosionRate: rate, capacity: capacity, epochs: epochs, budget: 24, tutorial: false, refusingAWin: false,
            rainSites: sites) else { return .failure(.probe) }
        var winning: ErosionPainterArrangement = probe.start
        for action in plan {
            guard let next = try? ErosionPainterPlay.changed(probe, winning, by: action) else {
                return .failure(.probe)
            }
            winning = next
        }
        // The probe run, through the lean judge (its tracked values equal what the report's epochs show).
        let run = ErosionPainterJudge.outcome(probe, arrangement: winning, tracking: true)
        guard let track = run.track else { return .failure(.probe) }
        // The canyon: wet cells draining toward a neighbour on the final heights, always with the most-changed one.
        var wet: [ErosionPainterCanyonCell] = []
        var most: ErosionPainterCanyonCell?
        var mostChange: Int = -1
        for row in 0..<side {
            for column in 0..<side {
                let i: Int = row * side + column
                guard i != outlet.row * side + outlet.column, track.lastFlow[i] > 0, run.drains[i] < 4,
                      let drain = ErosionPainterDirection(rawValue: run.drains[i]) else { continue }
                let target = ErosionPainterCanyonCell(cell: ErosionPainterCell(column: column, row: row), drain: drain,
                                                      targetHeight: run.heights[i])
                wet.append(target)
                let change: Int = abs(run.heights[i] - heights[row][column])
                if change > mostChange {
                    mostChange = change
                    most = target
                }
            }
        }
        guard let most else { return .failure(.canyon) }
        var canyon: [ErosionPainterCanyonCell] = Array(wet.prefix(profile.canyonLength))
        if !canyon.contains(most) { canyon[canyon.count - 1] = most }
        let canyonSet: Set<ErosionPainterCell> = Set(canyon.map(\.cell))
        let editableSet: Set<ErosionPainterCell> = Set(editable)
        // The ridges: heights that never fell in the run, guarded at their lowest height.
        var ridges: [ErosionPainterRidge] = []
        var ridgeSet: Set<ErosionPainterCell> = []
        for row in 0..<side {
            for column in 0..<side where ridges.count < ridgeCount {
                let cell = ErosionPainterCell(column: column, row: row)
                let i: Int = row * side + column
                if cell == outlet || canyonSet.contains(cell) || editableSet.contains(cell) || track.fell[i] {
                    continue
                }
                ridges.append(ErosionPainterRidge(cell: cell, guardHeight: track.lowest[i]))
                ridgeSet.insert(cell)
            }
        }
        // The basin: cells never a pit receiving water.
        var basin: [ErosionPainterCell] = []
        for row in 0..<side {
            for column in 0..<side where basin.count < basinCount {
                let cell = ErosionPainterCell(column: column, row: row)
                if cell == outlet || ridgeSet.contains(cell) || canyonSet.contains(cell)
                    || editableSet.contains(cell) || track.wetPit[row * side + column] { continue }
                basin.append(cell)
            }
        }
        // The level rules; the "already won" rule through the lean judge (the same verdict as the public
        // initialiser's report).
        guard let level = try? ErosionPainterLevel(
            id: id(entry.number), seed: entry.plannedSeed, difficulty: entry.band, width: side, height: side,
            heights: heights, floor: floor, ceiling: ceiling, outlets: [outlet], ridges: ridges, basin: basin,
            canyon: canyon, drainageTolerance: drainageTolerance, depthTolerance: depthTolerance, editable: editable,
            reserve: profile.reserve, maxClouds: maxClouds, fixedRain: fixed, rainAmount: rainAmount,
            erosionRate: rate, capacity: capacity, epochs: epochs, budget: entry.budget,
            tutorial: entry.number <= 3, refusingAWin: false, rainSites: sites) else { return .failure(.refused) }
        if ErosionPainterJudge.outcome(level, arrangement: level.start).wins { return .failure(.refused) }
        if let previous, sameBoard(previous, level) { return .failure(.sameBoard) }
        for skippedIndex in plan.indices where profile.plan > 1 {
            var shorter: ErosionPainterArrangement? = level.start
            for (i, action) in plan.enumerated() where i != skippedIndex {
                if let current = shorter { shorter = try? ErosionPainterPlay.changed(level, current, by: action) }
            }
            if let shorter, ErosionPainterJudge.outcome(level, arrangement: shorter).wins {
                return .failure(.shorter)
            }
        }
        guard let solution = ErosionPainterSolver.solve(level, maxDepth: profile.plan),
              solution.length == profile.plan else { return .failure(.notMinimal) }
        guard replayWins(level, solution.actions) else { return .failure(.replay) }
        return .success(ErosionPainterGeneratedLevel(entry: entry, level: level, solution: solution,
                                            difficulty: ErosionPainterDifficulty(level: level, solution: solution),
                                            skipped: index))
    }

    /// Whether `actions` win `level` through the play (begin, dismissTutorial when the level has one, each action).
    static func replayWins(_ level: ErosionPainterLevel, _ actions: [ErosionPainterAction]) -> Bool {
        ErosionPainterSolver.replay(level, actions) != nil
    }
}
