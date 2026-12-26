// CheapestDialSearchUnitTests — feature R03-G21-02 T-R03G2102-003 (FR-R03G2102-013, SC-R03G2102-009; clarify C1;
// contract specs/r03-g21-02-deterministic-solver-proof-and-repl/contracts/solver.md §Tests). The unit-cost overload
// of the shared search-and-keep step (any change of an entry costs 1; one move per changed entry) against the
// synthetic table of the gate's independent model (`lift.py`, cases A … H), the ring-and-line overload on the same
// dials (A-line, read only), nil before any work for malformed dials, the shared search's refusals rethrown unchanged,
// and a hand composition (ProductSearch.run + CheapestSolution over 0/1 rows + one move per changed entry) on a sweep
// of every small shape and start and on budgets 1 … 8. Literal fixtures only: no seed, no clock.
import Testing
import VisualCoreMath
@testable import VisualCoreSimulation

/// The synthetic judge of the model: constraint 0 first (a full vector whose sum is not a multiple of 5), then
/// constraint 1 (two neighbouring decided entries equal), else nil. O(prefix); deterministic.
private func unitJudge(_ prefix: [Int], entryCount: Int) -> Int? {
    if prefix.count == entryCount {
        var sum: Int = 0
        for value in prefix { sum += value }
        if sum % 5 != 0 { return 0 }
    }
    if prefix.count >= 2 {
        for position in 1..<prefix.count where prefix[position] == prefix[position - 1] { return 1 }
    }
    return nil
}

/// What the hand composition yields: the same parts as ``CheapestDialOutcome``.
private struct UnitHandOutcome {
    let search: ProductSearchOutcome
    let best: [Int]?
    let bestCost: Int
    let bestChanged: Int
    let steps: [(index: Int, delta: Int)]?
}

/// The hand composition of the unit-cost search: nil for malformed dials, else 0/1 rows into the keeper, the shared
/// search with every solution recorded, and one move per changed entry in index order.
private func unitHandCompose(sizes: [Int], start: [Int], budget: Int,
                             keepLimit: Int) -> Result<UnitHandOutcome?, ProductSearchError> {
    guard sizes.count == start.count else { return .success(nil) }
    var costs: [[Int]] = []
    for entry in 0..<sizes.count {
        guard sizes[entry] >= 1, start[entry] >= 0, start[entry] < sizes[entry] else { return .success(nil) }
        var row: [Int] = []
        for value in 0..<sizes[entry] { row.append(value == start[entry] ? 0 : 1) }
        costs.append(row)
    }
    var keeper: CheapestSolution = CheapestSolution(start: start, costs: costs)
    let entryCount: Int = sizes.count
    let search: ProductSearchOutcome
    do {
        search = try ProductSearch.run(
            domainSizes: sizes, budget: budget, keepLimit: keepLimit,
            violated: { (prefix: [Int]) -> Int? in unitJudge(prefix, entryCount: entryCount) },
            onSolution: { (values: [Int]) -> Void in _ = keeper.record(values) })
    } catch {
        return .failure(error)
    }
    guard let best = keeper.best else {
        return .success(UnitHandOutcome(search: search, best: nil, bestCost: 0, bestChanged: 0, steps: nil))
    }
    var steps: [(index: Int, delta: Int)] = []
    for entry in 0..<entryCount where best[entry] != start[entry] {
        steps.append((index: entry, delta: best[entry] - start[entry]))
    }
    return .success(UnitHandOutcome(search: search, best: best, bestCost: keeper.bestCost,
                                    bestChanged: keeper.bestChanged, steps: steps))
}

/// The unit-cost overload under test with the synthetic judge, its typed error caught into a result.
private func unitShared(sizes: [Int], start: [Int], budget: Int,
                        keepLimit: Int) -> Result<CheapestDialOutcome?, ProductSearchError> {
    let entryCount: Int = sizes.count
    return Result<CheapestDialOutcome?, ProductSearchError> { () throws(ProductSearchError) -> CheapestDialOutcome? in
        try CheapestDialSearch.run(sizes: sizes, start: start, budget: budget, keepLimit: keepLimit,
                                   violated: { (prefix: [Int]) -> Int? in unitJudge(prefix, entryCount: entryCount) })
    }
}

/// The steps as flat `[index, delta, index, delta, …]`, or nil (tuples are not Equatable; nil stays apart from []).
private func flatSteps(_ steps: [(index: Int, delta: Int)]?) -> [Int]? {
    guard let steps else { return nil }
    var result: [Int] = []
    for step in steps {
        result.append(step.index)
        result.append(step.delta)
    }
    return result
}

/// Whether the overload's outcome equals the hand outcome field by field, with `bestCost == bestChanged ==
/// steps.count` whenever a best is kept and steps nil exactly when best is nil.
private func unitAgrees(_ outcome: CheapestDialOutcome?, _ hand: UnitHandOutcome?) -> Bool {
    guard let outcome, let hand else { return outcome == nil && hand == nil }
    guard outcome.search.work == hand.search.work, outcome.search.finished == hand.search.finished,
          outcome.search.solutionCount == hand.search.solutionCount,
          outcome.search.refutation == hand.search.refutation else { return false }
    guard outcome.best == hand.best, outcome.bestCost == hand.bestCost,
          outcome.bestChanged == hand.bestChanged else { return false }
    guard flatSteps(outcome.steps) == flatSteps(hand.steps) else { return false }
    guard (outcome.steps == nil) == (outcome.best == nil) else { return false }
    if let steps = outcome.steps {
        if outcome.bestCost != outcome.bestChanged || steps.count != outcome.bestCost { return false }
    }
    return true
}

/// Runs both and reports whether they agree (equal outcomes, or the same refusal).
private func unitCompare(sizes: [Int], start: [Int], budget: Int, keepLimit: Int) -> Bool {
    let mine: Result<CheapestDialOutcome?, ProductSearchError> = unitShared(
        sizes: sizes, start: start, budget: budget, keepLimit: keepLimit)
    let theirs: Result<UnitHandOutcome?, ProductSearchError> = unitHandCompose(
        sizes: sizes, start: start, budget: budget, keepLimit: keepLimit)
    switch (mine, theirs) {
    case let (.success(outcome), .success(hand)): return unitAgrees(outcome, hand)
    case let (.failure(left), .failure(right)): return left == right
    default: return false
    }
}

/// Every list of `length` sizes with entries in 1 ... `maxSize`, in odometer order.
private func unitSizeLists(length: Int, maxSize: Int) -> [[Int]] {
    var result: [[Int]] = []
    var values: [Int] = Array(repeating: 1, count: length)
    while true {
        result.append(values)
        var position: Int = length - 1
        while position >= 0 {
            values[position] += 1
            if values[position] <= maxSize { break }
            values[position] = 1
            position -= 1
        }
        if position < 0 { return result }
    }
}

/// Every start vector of `sizes` (each index in 0 ..< size), in odometer order.
private func unitStartLists(_ sizes: [Int]) -> [[Int]] {
    var result: [[Int]] = []
    var values: [Int] = Array(repeating: 0, count: sizes.count)
    while true {
        result.append(values)
        var position: Int = sizes.count - 1
        while position >= 0 {
            values[position] += 1
            if values[position] < sizes[position] { break }
            values[position] = 0
            position -= 1
        }
        if position < 0 { return result }
    }
}

/// The dead ends of a certificate per constraint, as flat `[constraint, count, …]` with constraints ascending.
private func deadEndCounts(_ refutation: ProductRefutation?) -> [Int] {
    var counts: [Int] = [0, 0]
    for entry in refutation?.entries ?? [] {
        if case let .deadEnd(_, constraint) = entry {
            while counts.count <= constraint { counts.append(0) }
            counts[constraint] += 1
        }
    }
    var result: [Int] = []
    for constraint in 0..<counts.count where counts[constraint] > 0 {
        result.append(constraint)
        result.append(counts[constraint])
    }
    return result
}

/// The unit-cost overload with the synthetic judge for `sizes`, unwrapped (a refusal or nil fails the caller).
private func unitRun(_ sizes: [Int], _ start: [Int], budget: Int = 4_000_000,
                     keepLimit: Int = 65_536) throws -> CheapestDialOutcome {
    let entryCount: Int = sizes.count
    let outcome: CheapestDialOutcome? = try CheapestDialSearch.run(
        sizes: sizes, start: start, budget: budget, keepLimit: keepLimit,
        violated: { (prefix: [Int]) -> Int? in unitJudge(prefix, entryCount: entryCount) })
    return try #require(outcome)
}

@Suite struct CheapestDialSearchUnitTests {
    /// A: sizes [5, 5, 5] from [4, 3, 2]. The model: finished after 131 nodes, 16 solutions, 105 certificate
    /// entries (80 dead ends of constraint 0, 9 of constraint 1), the first solution entry 5 = [0, 1, 4]; the
    /// cheapest is [0, 3, 2] (one changed entry), reached by one move (0, −4).
    @Test func caseAFindsTheOneChangeSolution() throws {
        let result: CheapestDialOutcome = try unitRun([5, 5, 5], [4, 3, 2])
        #expect(result.search.work == 131)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 16)
        let refutation: ProductRefutation = try #require(result.search.refutation)
        #expect(refutation.entries.count == 105)
        #expect(deadEndCounts(refutation) == [0, 80, 1, 9])
        var firstSolution: Int = -1
        for position in 0..<refutation.entries.count {
            if case .solution = refutation.entries[position] {
                firstSolution = position
                break
            }
        }
        #expect(firstSolution == 5)
        #expect(refutation.entries[5] == .solution([0, 1, 4]))
        #expect(result.best == [0, 3, 2])
        #expect(result.bestCost == 1)
        #expect(result.bestChanged == 1)
        #expect(flatSteps(result.steps) == [0, -4])
    }

    /// A-line: the ring-and-line overload with every entry a line on the same dials reads the same search but keeps
    /// [4, 2, 4] (line distance 3, two changed entries), moved by ±1 steps (1, −1), (2, +1), (2, +1).
    @Test func caseALineKeepsTheLineDistanceSolution() throws {
        let outcome: CheapestDialOutcome? = try CheapestDialSearch.run(
            sizes: [5, 5, 5], start: [4, 3, 2], wraps: [false, false, false], budget: 4_000_000, keepLimit: 65_536,
            violated: { (prefix: [Int]) -> Int? in unitJudge(prefix, entryCount: 3) })
        let result: CheapestDialOutcome = try #require(outcome)
        #expect(result.search.work == 131)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 16)
        #expect(result.search.refutation?.entries.count == 105)
        #expect(deadEndCounts(result.search.refutation) == [0, 80, 1, 9])
        #expect(result.best == [4, 2, 4])
        #expect(result.bestCost == 3)
        #expect(result.bestChanged == 2)
        #expect(flatSteps(result.steps) == [1, -1, 2, 1, 2, 1])
    }

    /// B: a start that is itself a solution ([0, 1, 4]) keeps the start at cost 0 with no moves; the search is A's.
    @Test func caseBKeepsASolvedStart() throws {
        let result: CheapestDialOutcome = try unitRun([5, 5, 5], [0, 1, 4])
        #expect(result.search.work == 131)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 16)
        #expect(result.search.refutation?.entries.count == 105)
        #expect(deadEndCounts(result.search.refutation) == [0, 80, 1, 9])
        #expect(result.best == [0, 1, 4])
        #expect(result.bestCost == 0)
        #expect(result.bestChanged == 0)
        #expect(flatSteps(result.steps) == [])
    }

    /// C, D, E: budgets 130, 9 and 1 stop the search; the keeper's best so far is kept (none at budget 1).
    @Test func casesCDEStopAtTheBudget() throws {
        let caseC: CheapestDialOutcome = try unitRun([5, 5, 5], [4, 3, 2], budget: 130)
        #expect(caseC.search.work == 130)
        #expect(!caseC.search.finished)
        #expect(caseC.search.solutionCount == 16)
        #expect(caseC.search.refutation == nil)
        #expect(caseC.best == [0, 3, 2])
        #expect(caseC.bestCost == 1)
        #expect(caseC.bestChanged == 1)
        #expect(flatSteps(caseC.steps) == [0, -4])

        let caseD: CheapestDialOutcome = try unitRun([5, 5, 5], [4, 3, 2], budget: 9)
        #expect(caseD.search.work == 9)
        #expect(!caseD.search.finished)
        #expect(caseD.search.solutionCount == 1)
        #expect(caseD.search.refutation == nil)
        #expect(caseD.best == [0, 1, 4])
        #expect(caseD.bestCost == 3)
        #expect(caseD.bestChanged == 3)
        #expect(flatSteps(caseD.steps) == [0, -4, 1, -2, 2, 2])

        let caseE: CheapestDialOutcome = try unitRun([5, 5, 5], [4, 3, 2], budget: 1)
        #expect(caseE.search.work == 1)
        #expect(!caseE.search.finished)
        #expect(caseE.search.solutionCount == 0)
        #expect(caseE.search.refutation == nil)
        #expect(caseE.best == nil)
        #expect(caseE.bestCost == 0)
        #expect(caseE.bestChanged == 0)
        #expect(caseE.steps == nil)
    }

    /// F: a keep limit of 10 drops the certificate but the search finishes and keeps A's best.
    @Test func caseFDropsTheCertificatePastTheKeepLimit() throws {
        let result: CheapestDialOutcome = try unitRun([5, 5, 5], [4, 3, 2], keepLimit: 10)
        #expect(result.search.work == 131)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 16)
        #expect(result.search.refutation == nil)
        #expect(result.best == [0, 3, 2])
        #expect(result.bestCost == 1)
        #expect(result.bestChanged == 1)
        #expect(flatSteps(result.steps) == [0, -4])
    }

    /// G: mixed sizes [3, 4, 2, 5] from [2, 3, 1, 0]: 104 nodes, 11 solutions, 77 entries (56 dead ends of
    /// constraint 0, 10 of constraint 1), best [1, 3, 1, 0] by one move (0, −1).
    @Test func caseGMixedSizes() throws {
        let result: CheapestDialOutcome = try unitRun([3, 4, 2, 5], [2, 3, 1, 0])
        #expect(result.search.work == 104)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 11)
        #expect(result.search.refutation?.entries.count == 77)
        #expect(deadEndCounts(result.search.refutation) == [0, 56, 1, 10])
        #expect(result.best == [1, 3, 1, 0])
        #expect(result.bestCost == 1)
        #expect(result.bestChanged == 1)
        #expect(flatSteps(result.steps) == [0, -1])
    }

    /// H: no entries, budget 1, keep limit 1: the root is the single full setting [], a solution at cost 0.
    @Test func caseHNoEntries() throws {
        let result: CheapestDialOutcome = try unitRun([], [], budget: 1, keepLimit: 1)
        #expect(result.search.work == 1)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 1)
        #expect(result.search.refutation?.entries.count == 1)
        #expect(result.best == [])
        #expect(result.bestCost == 0)
        #expect(result.bestChanged == 0)
        #expect(flatSteps(result.steps) == [])
    }

    /// Malformed dials (unequal lengths, a start index at or past its size, a negative start, a size of 0) give nil
    /// before any work: the counting judge is never called.
    @Test func malformedDialsGiveNilWithoutCallingTheJudge() throws {
        let sizesList: [[Int]] = [[5, 5], [5, 5], [5, 5], [5, 0]]
        let startList: [[Int]] = [[0], [0, 5], [0, -1], [0, 0]]
        var calls: Int = 0
        for position in 0..<sizesList.count {
            let outcome: CheapestDialOutcome? = try CheapestDialSearch.run(
                sizes: sizesList[position], start: startList[position], budget: 10, keepLimit: 10,
                violated: { (prefix: [Int]) -> Int? in
                    calls += 1
                    return unitJudge(prefix, entryCount: 2)
                })
            #expect(outcome == nil, "case \(position)")
        }
        #expect(calls == 0)
    }

    /// The shared search's refusals come back unchanged: budget 0, 65 entries of size 1, keep limit −1.
    @Test func searchRefusalsAreRethrownUnchanged() {
        let zeroBudget: Result<CheapestDialOutcome?, ProductSearchError> = unitShared(
            sizes: [5, 5, 5], start: [4, 3, 2], budget: 0, keepLimit: 10)
        #expect(unitRefusal(zeroBudget) == .budget(0))
        let tooMany: Result<CheapestDialOutcome?, ProductSearchError> = unitShared(
            sizes: Array(repeating: 1, count: 65), start: Array(repeating: 0, count: 65), budget: 10, keepLimit: 10)
        #expect(unitRefusal(tooMany) == .variables(65))
        let negativeKeep: Result<CheapestDialOutcome?, ProductSearchError> = unitShared(
            sizes: [5, 5, 5], start: [4, 3, 2], budget: 10, keepLimit: -1)
        #expect(unitRefusal(negativeKeep) == .keepLimit(-1))
    }

    /// Every list of 0 … 3 sizes in 1 … 4 and every start (1 + 10 + 100 + 1,000 = 1,111 pairs) agrees with the hand
    /// composition field by field.
    @Test func sweepAgreesWithTheHandComposition() {
        var cases: Int = 0
        var mismatches: Int = 0
        var withBest: Int = 0
        for length in 0...3 {
            for sizes in unitSizeLists(length: length, maxSize: 4) {
                for start in unitStartLists(sizes) {
                    if !unitCompare(sizes: sizes, start: start, budget: 4_000_000, keepLimit: 65_536) {
                        mismatches += 1
                    }
                    if case let .success(outcome?) = unitShared(sizes: sizes, start: start, budget: 4_000_000,
                                                                keepLimit: 65_536), outcome.best != nil {
                        withBest += 1
                    }
                    cases += 1
                }
            }
        }
        #expect(cases == 1_111)
        #expect(mismatches == 0)
        #expect(withBest > 0)
    }

    /// Budgets 1 … 8 on four small shapes, every start: the unfinished outcomes agree with the hand composition too.
    @Test func smallBudgetsAgreeWithTheHandComposition() {
        let shapes: [[Int]] = [[1], [2, 3], [3, 1, 2], [2, 2, 2, 2]]
        var mismatches: Int = 0
        var unfinished: Int = 0
        for sizes in shapes {
            for start in unitStartLists(sizes) {
                for budget in 1...8 {
                    if !unitCompare(sizes: sizes, start: start, budget: budget, keepLimit: 65_536) {
                        mismatches += 1
                    }
                    if case let .success(outcome?) = unitShared(sizes: sizes, start: start, budget: budget,
                                                                keepLimit: 65_536), !outcome.search.finished {
                        unfinished += 1
                    }
                }
            }
        }
        #expect(mismatches == 0)
        #expect(unfinished > 0)
    }
}

/// The failure of a result, or nil for a success.
private func unitRefusal(_ result: Result<CheapestDialOutcome?, ProductSearchError>) -> ProductSearchError? {
    if case let .failure(error) = result { return error }
    return nil
}
