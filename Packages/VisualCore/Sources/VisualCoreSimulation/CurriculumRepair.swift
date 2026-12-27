// CurriculumRepair — feature R03-G10-03 T-R03G1003-005 (US5; research D1; contracts/curriculum-lifts.md). The repair
// loop the curriculum compilers shared after drawing a recipe, lifted from Polar Waveglass's `repaired` (and the same
// loop in Bessel Fountain and Phase Prism): probe the recipe; stop when it is settled; while it is ambiguous, take the
// certificate's first solution other than the goal as the competitor and let the game repair the recipe against it,
// at most a given number of rounds. The game keeps its level build, its solver, its domain vector and its repair; the
// loop draws no random value, so a game that forwards to it keeps its compiled curriculum byte for byte.

/// The answer of a curriculum repair probe for one recipe.
public enum CurriculumProbe: Sendable, Equatable {
    /// Nothing to repair: the level is unique, not solved, or its goal has no domain vector. The loop stops and
    /// returns the recipe as it stands.
    case settled
    /// More than one setting solves the level: the goal as domain indices and the certificate's solutions in its
    /// entry order (each a domain-index vector).
    case ambiguous(goal: [Int], solutions: [[Int]])
}

/// The game-free repair loop the curriculum compilers shared (research D1). A namespace; no state.
public enum CurriculumRepair {
    /// `recipe` after at most `maxRounds` repair rounds.
    ///
    /// Each round calls `probe(current)`: a failure is returned unchanged; ``CurriculumProbe/settled`` returns
    /// `.success(current)`; ``CurriculumProbe/ambiguous(goal:solutions:)`` returns
    /// `.failure(CurriculumRejection(reason: "ambiguous"))` when `maxRounds` rounds were already made, when
    /// ``CurriculumDraw/competitor(goal:solutions:)`` is nil, or when `repair(current, competitor)` is nil (checked in
    /// that order, so `repair` is not called once the rounds are spent); otherwise `current` becomes the repaired
    /// recipe and the next round starts.
    ///
    /// Range: any recipe; `maxRounds` any `Int` (below 0 behaves as 0: an ambiguous first probe is refused).
    /// Deterministic: draws no random value; the result depends only on the arguments and the closures' answers.
    /// Cost: at most `max(0, maxRounds) + 1` `probe` calls and `max(0, maxRounds)` `repair` calls, plus one
    /// competitor scan, O(solutions · length), per ambiguous round.
    /// - Parameters:
    ///   - recipe: The drawn recipe.
    ///   - maxRounds: The largest number of repairs.
    ///   - probe: Builds and solves the recipe's level; a failure (for example "invalidLevel" or "uncertified") ends
    ///     the loop with that rejection.
    ///   - repair: The recipe changed so that `competitor` (domain indices) no longer solves it; nil when the game has
    ///     no separator.
    /// - Returns: The settled recipe, or the first rejection.
    public static func repaired<Recipe>(_ recipe: Recipe, maxRounds: Int,
                                        probe: (Recipe) -> Result<CurriculumProbe, CurriculumRejection>,
                                        repair: (Recipe, _ competitor: [Int]) -> Recipe?)
        -> Result<Recipe, CurriculumRejection> {
        let limit: Int = max(0, maxRounds)
        var current: Recipe = recipe
        var rounds: Int = 0
        while true {
            let answer: CurriculumProbe
            switch probe(current) {
            case .success(let value): answer = value
            case .failure(let rejection): return .failure(rejection)
            }
            guard case .ambiguous(let goal, let solutions) = answer else { return .success(current) }
            guard rounds < limit,
                  let rival = CurriculumDraw.competitor(goal: goal, solutions: solutions),
                  let next = repair(current, rival) else {
                return .failure(CurriculumRejection(reason: "ambiguous"))
            }
            current = next
            rounds += 1
        }
    }
}

// R03-G24-04 T-R03G2404-006 (contracts/lift.md L4): the repair by locks, lifted from Snowflake Foundry's and Geode
// Locksmith's compilers. Both added one lock a round at the place that leaves the fewest solutions; how they count
// solutions, when a draft is settled and which places are free stays with them, in `probe` and `variables`.
extension CurriculumRepair {
    /// `initial` with locks added until the probe is settled, each at the place that leaves the fewest solutions.
    ///
    /// Runs ``repaired(_:maxRounds:probe:repair:)`` on the locks. In a round, `probe` has answered
    /// ``CurriculumProbe/ambiguous(goal:solutions:)``, and the competitor is its first solution other than the goal. Of
    /// the `variables` whose place differs between competitor and goal, in their order, the first with the fewest
    /// solutions that agree with the goal at that place gives its lock, and the locks with it, ascending, are probed
    /// next. A lock already held is not checked for: offer only places whose lock is free, or places where all the
    /// probe's solutions agree with the goal once locked.
    ///
    /// Range: any locks and limits (`maxRounds` below 0 behaves as 0); each `place` offered must index the goal and
    /// every solution of the probe before it, else the array access stops. The rounds made are the result's count
    /// minus the initial count. Locks settled at the first probe are returned as given. Deterministic: draws no random
    /// value. Cost: at most `max(0, maxRounds) + 1` `probe` calls, and per round one `variables` call and
    /// O(variables · solutions).
    /// - Parameters:
    ///   - initial: The locks before the first round.
    ///   - maxRounds: The largest number of locks to add.
    ///   - mostLocked: The largest number of locks in all; a round that finds this many or more is refused.
    ///   - probe: Counts the solutions under the given locks; its failure ends the loop unchanged.
    ///   - variables: The places of the goal vector that may be locked under the given locks, each with its lock.
    /// - Returns: The settled locks; the failure of `probe`; or the rejection "ambiguous" when the rounds are spent,
    ///   the most locks are held, no solution differs from the goal or no variable separates the competitor from it.
    public static func locked(
        _ initial: [Int], maxRounds: Int, mostLocked: Int,
        probe: (_ locks: [Int]) -> Result<CurriculumProbe, CurriculumRejection>,
        variables: (_ locks: [Int]) -> [(place: Int, lock: Int)]
    ) -> Result<[Int], CurriculumRejection> {
        // The shared loop hands on the competitor alone, so the probe's last ambiguous answer is kept for the count.
        var goal: [Int] = []
        var solutions: [[Int]] = []
        return repaired(
            initial, maxRounds: maxRounds,
            probe: { (locks: [Int]) -> Result<CurriculumProbe, CurriculumRejection> in
                let answer: Result<CurriculumProbe, CurriculumRejection> = probe(locks)
                if case .success(.ambiguous(let intended, let found)) = answer {
                    goal = intended
                    solutions = found
                }
                return answer
            },
            repair: { (locks: [Int], competitor: [Int]) -> [Int]? in
                guard locks.count < mostLocked else { return nil }
                var best: (left: Int, lock: Int)? = nil
                for variable in variables(locks) where competitor[variable.place] != goal[variable.place] {
                    var left: Int = 0
                    for solution in solutions where solution[variable.place] == goal[variable.place] { left += 1 }
                    if let current = best, current.left <= left { continue }
                    best = (left: left, lock: variable.lock)
                }
                guard let best else { return nil }
                return (locks + [best.lock]).sorted()
            })
    }
}
