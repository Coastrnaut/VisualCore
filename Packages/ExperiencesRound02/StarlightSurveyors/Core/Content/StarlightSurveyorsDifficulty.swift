// StarlightSurveyorsDifficulty — feature 542 (R02-G25-02) T-R02G2502-003 (FR-R02G2502-002, 003; clarifications Q3,
// Q4; research R3, R5). The solver's result, the nearest-miss loss and the difficulty metrics stored with every
// catalog level, shared by the solver, the generator and the witness without a cycle. The loss keeps each failing
// pair's aperture error as an exact reduced fraction (pair order) and compares the sums over a common denominator in
// `Int128`, the two cross products in 256 bits (`multipliedFullWidth`), so no sum overflows and no rounding decides an
// order. Integers only. Modelled on `CrystalQuarryDifficulty` (feature 532).

/// The nearest-miss loss of a solver state: the checkpoints still unlocked, then the failing pairs and glare entries
/// of its next checkpoint at its pose, then the exact sum of those pairs' aperture errors.
public struct StarlightSurveyorsLoss: Sendable, Hashable, Codable, Comparable {
    /// The checkpoints not yet locked.
    public let unlocked: Int
    /// The failing pairs (depth, edge or aperture) plus the glare entries of the next checkpoint at the pose.
    public let failing: Int
    /// The aperture intersection error of each failing pair, reduced, in pair order (glare entries carry none).
    public let errors: [StarlightSurveyorsFraction]

    /// A loss of these values.
    public init(unlocked: Int, failing: Int, errors: [StarlightSurveyorsFraction]) {
        self.unlocked = unlocked
        self.failing = failing
        self.errors = errors
    }

    /// Orders losses by the checkpoints unlocked, then the failing count, then the exact error sum (losses with equal
    /// sums but different errors are neither smaller nor larger than each other).
    public static func < (a: StarlightSurveyorsLoss, b: StarlightSurveyorsLoss) -> Bool {
        if a.unlocked != b.unlocked { return a.unlocked < b.unlocked }
        if a.failing != b.failing { return a.failing < b.failing }
        return compareSums(a.errors, b.errors) < 0
    }

    /// The exact sum of `fractions` as a numerator over the least common denominator, both in `Int128`.
    static func sum(_ fractions: [StarlightSurveyorsFraction]) -> (numerator: Int128, denominator: Int128) {
        var denominator: Int128 = 1
        for fraction in fractions {
            let d: Int128 = Int128(fraction.denominator)
            denominator = denominator / gcd(denominator, d) * d
        }
        var numerator: Int128 = 0
        for fraction in fractions {
            numerator += Int128(fraction.numerator) * (denominator / Int128(fraction.denominator))
        }
        return (numerator, denominator)
    }

    /// The sign of sum(a) − sum(b): −1, 0 or 1, cross-multiplied in 256 bits.
    static func compareSums(_ a: [StarlightSurveyorsFraction], _ b: [StarlightSurveyorsFraction]) -> Int {
        let left: (numerator: Int128, denominator: Int128) = sum(a)
        let right: (numerator: Int128, denominator: Int128) = sum(b)
        let l: (high: Int128, low: UInt128) = left.numerator.multipliedFullWidth(by: right.denominator)
        let r: (high: Int128, low: UInt128) = right.numerator.multipliedFullWidth(by: left.denominator)
        if l.high != r.high { return l.high < r.high ? -1 : 1 }
        if l.low != r.low { return l.low < r.low ? -1 : 1 }
        return 0
    }

    /// The greatest common divisor of two positive numbers.
    static func gcd(_ a: Int128, _ b: Int128) -> Int128 {
        var p: Int128 = a
        var q: Int128 = b
        while q != 0 {
            let r: Int128 = p % q
            p = q
            q = r
        }
        return p == 0 ? 1 : p
    }
}

/// What the solver found: the minimal plan, its proof and the nearest miss.
public struct StarlightSurveyorsSolution: Sendable, Equatable {
    /// The plan's puzzle moves from the start (turns, zooms and locks), in the order the search found them.
    public let moves: [StarlightSurveyorsMove]
    /// The moves as play actions, then `commit`.
    public let actions: [StarlightSurveyorsAction]
    /// The states settled, the start included (one unit each).
    public let work: Int
    /// The states settled at each depth (turns and zooms) below the plan's length, none with every checkpoint locked.
    public let countsByDepth: [Int]
    /// The distinct poses among the states settled, the plan's own depth included up to the winning state.
    public let posesSettled: Int
    /// Per checkpoint, how many of those poses pass it (every pair inside its lens, no glare).
    public let passing: [Int]
    /// The smallest loss among the states settled below the plan's length, the start included.
    public let nearestMissLoss: StarlightSurveyorsLoss
    /// The moves from the start to that nearest miss.
    public let nearestMiss: [StarlightSurveyorsMove]
    /// The kernel's first failure with the nearest miss's pose locked for its next checkpoint.
    public let nearestMissFailure: StarlightSurveyorsFailure?

    /// A solution of these values.
    public init(moves: [StarlightSurveyorsMove], actions: [StarlightSurveyorsAction], work: Int, countsByDepth: [Int],
                posesSettled: Int, passing: [Int], nearestMissLoss: StarlightSurveyorsLoss,
                nearestMiss: [StarlightSurveyorsMove], nearestMissFailure: StarlightSurveyorsFailure?) {
        self.moves = moves
        self.actions = actions
        self.work = work
        self.countsByDepth = countsByDepth
        self.posesSettled = posesSettled
        self.passing = passing
        self.nearestMissLoss = nearestMissLoss
        self.nearestMiss = nearestMiss
        self.nearestMissFailure = nearestMissFailure
    }

    /// The plan's length: its turns and zooms (locks are free).
    public var length: Int {
        var count: Int = 0
        for move in moves where move != .lock { count += 1 }
        return count
    }
}

/// The difficulty metrics of a catalog level, from the level and the solver's actual work.
public struct StarlightSurveyorsDifficulty: Sendable, Hashable, Codable {
    /// The witness length in turns and zooms.
    public let witnessLength: Int
    /// The witness's turns.
    public let turns: Int
    /// The witness's zooms.
    public let zooms: Int
    /// The checkpoints.
    public let checkpoints: Int
    /// The required pairs over all checkpoints.
    public let pairs: Int
    /// The plain stars.
    public let plainStars: Int
    /// The designated stars.
    public let designatedStars: Int
    /// The bright stars.
    public let brightStars: Int
    /// The lenses.
    public let lenses: Int
    /// The smallest lens radius.
    public let smallestRadius: Int
    /// The turnable gimbals.
    public let turnable: Int
    /// The zoom settings.
    public let zoomSettings: Int
    /// The distinct poses the solver settled within the witness length.
    public let posesSettled: Int
    /// Per checkpoint, the poses among them that pass it.
    public let passing: [Int]
    /// The budget minus the witness length.
    public let budgetSlack: Int
    /// The states settled at each depth below the witness length.
    public let countsByDepth: [Int]
    /// The states the solver settled in all.
    public let work: Int
    /// The nearest miss's loss.
    public let nearestMiss: StarlightSurveyorsLoss

    /// Difficulty metrics of these values.
    public init(witnessLength: Int, turns: Int, zooms: Int, checkpoints: Int, pairs: Int, plainStars: Int,
                designatedStars: Int, brightStars: Int, lenses: Int, smallestRadius: Int, turnable: Int,
                zoomSettings: Int, posesSettled: Int, passing: [Int], budgetSlack: Int, countsByDepth: [Int],
                work: Int, nearestMiss: StarlightSurveyorsLoss) {
        self.witnessLength = witnessLength
        self.turns = turns
        self.zooms = zooms
        self.checkpoints = checkpoints
        self.pairs = pairs
        self.plainStars = plainStars
        self.designatedStars = designatedStars
        self.brightStars = brightStars
        self.lenses = lenses
        self.smallestRadius = smallestRadius
        self.turnable = turnable
        self.zoomSettings = zoomSettings
        self.posesSettled = posesSettled
        self.passing = passing
        self.budgetSlack = budgetSlack
        self.countsByDepth = countsByDepth
        self.work = work
        self.nearestMiss = nearestMiss
    }

    /// The metrics of `level` and its `solution`.
    public init(level: StarlightSurveyorsLevel, solution: StarlightSurveyorsSolution) {
        var turns: Int = 0
        var zooms: Int = 0
        for move in solution.moves {
            switch move {
            case .turn: turns += 1
            case .zoom: zooms += 1
            case .lock: break
            }
        }
        var pairs: Int = 0
        for checkpoint in level.checkpoints { pairs += checkpoint.count }
        var plain: Int = 0
        var designated: Int = 0
        var bright: Int = 0
        for star in level.stars {
            switch star.kind {
            case .plain: plain += 1
            case .designated: designated += 1
            case .bright: bright += 1
            }
        }
        var smallest: Int = Int.max
        for lens in level.lenses { smallest = min(smallest, lens.radius) }
        self.init(witnessLength: solution.length, turns: turns, zooms: zooms, checkpoints: level.checkpoints.count,
                  pairs: pairs, plainStars: plain, designatedStars: designated, brightStars: bright,
                  lenses: level.lenses.count, smallestRadius: smallest, turnable: level.turnable.count,
                  zoomSettings: level.zooms.count, posesSettled: solution.posesSettled, passing: solution.passing,
                  budgetSlack: level.budget - solution.length, countsByDepth: solution.countsByDepth,
                  work: solution.work, nearestMiss: solution.nearestMissLoss)
    }
}
