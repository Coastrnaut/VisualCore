// CheapestDialSearchTests — feature R03-G11-02 T-R03G1102-002 (SC-R03G1102-009; research S1; contract
// specs/r03-g11-02-deterministic-solver-proof-and-repl/contracts/sinewave-sculptor-solver.md). The shared
// search-and-keep step against the hand composition the garden solver wrote (RingTurns.costRows → CheapestSolution →
// ProductSearch.run with every solution recorded → RingTurns.steps): equal outcomes on a sweep of fixed shapes and on
// 200 shapes from a fixed linear congruential generator, equal unfinished outcomes for budgets 1 … 8, nil before any
// work for malformed dials, the shared search's refusals rethrown unchanged, and steps nil exactly when best is nil.
// One worked example is computed by hand in a comment. No clock; every generator has a literal seed.
import Testing
import VisualCoreMath
@testable import VisualCoreSimulation

/// What the hand composition yields: the same parts as ``CheapestDialOutcome``.
private struct HandOutcome {
    let search: ProductSearchOutcome
    let best: [Int]?
    let bestCost: Int
    let bestChanged: Int
    let steps: [(index: Int, delta: Int)]?
}

/// A constraint rule over a prefix of domain indices, chosen by `kind`; the parameters are read per kind.
private struct DialRule {
    /// 0 forbidden pair, 1 forbidden sum (full prefix only), 2 always nil, 3 always 0, 4 prefix cap (first two
    /// entries, partial prefixes too), 5 forbidden value at the deepest assigned entry of a prefix of length `a`.
    let kind: Int
    let a: Int
    let b: Int
    let c: Int
    let d: Int
    /// The entry count of the dials the rule judges.
    let count: Int

    func violated(_ prefix: [Int]) -> Int? {
        switch kind {
        case 0:
            // Entries a < b, values c and d: violated once both are assigned and match.
            guard a < count, b < count, prefix.count > max(a, b) else { return nil }
            return prefix[a] == c && prefix[b] == d ? 0 : nil
        case 1:
            guard prefix.count == count else { return nil }
            var sum: Int = 0
            for value in prefix { sum += value }
            return sum == a ? 1 : nil
        case 2:
            return nil
        case 3:
            return 0
        case 4:
            guard prefix.count >= 2 else { return nil }
            return prefix[0] + prefix[1] > a ? 3 : nil
        default:
            guard prefix.count == a, a >= 1 else { return nil }
            return prefix[a - 1] == b ? 4 : nil
        }
    }
}

/// The hand composition of the garden solver: nil when the cost rows are nil, else the search with every solution
/// recorded into the keeper, and the steps of the kept vector.
private func handCompose(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int,
                         rule: DialRule) -> Result<HandOutcome?, ProductSearchError> {
    guard let costs = RingTurns.costRows(from: start, sizes: sizes, wraps: wraps) else { return .success(nil) }
    var keeper: CheapestSolution = CheapestSolution(start: start, costs: costs)
    let search: ProductSearchOutcome
    do {
        search = try ProductSearch.run(
            domainSizes: sizes, budget: budget, keepLimit: keepLimit,
            violated: { (prefix: [Int]) -> Int? in rule.violated(prefix) },
            onSolution: { (values: [Int]) -> Void in _ = keeper.record(values) })
    } catch {
        return .failure(error)
    }
    guard let best = keeper.best else {
        return .success(HandOutcome(search: search, best: nil, bestCost: 0, bestChanged: 0, steps: nil))
    }
    let steps: [(index: Int, delta: Int)]? = RingTurns.steps(from: start, to: best, sizes: sizes, wraps: wraps)
    return .success(HandOutcome(search: search, best: best, bestCost: keeper.bestCost,
                                bestChanged: keeper.bestChanged, steps: steps))
}

/// The shared step under test, with its typed error caught into a result.
private func shared(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int,
                    rule: DialRule) -> Result<CheapestDialOutcome?, ProductSearchError> {
    Result<CheapestDialOutcome?, ProductSearchError> { () throws(ProductSearchError) -> CheapestDialOutcome? in
        try CheapestDialSearch.run(sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: keepLimit,
                                   violated: { (prefix: [Int]) -> Int? in rule.violated(prefix) })
    }
}

/// Whether two step lists are equal element by element (tuples are not Equatable).
private func sameSteps(_ left: [(index: Int, delta: Int)]?, _ right: [(index: Int, delta: Int)]?) -> Bool {
    guard let left, let right else { return left == nil && right == nil }
    guard left.count == right.count else { return false }
    for position in 0..<left.count {
        if left[position].index != right[position].index || left[position].delta != right[position].delta {
            return false
        }
    }
    return true
}

/// Whether the shared outcome equals the hand outcome in every part, and steps are nil exactly when best is nil.
private func agrees(_ outcome: CheapestDialOutcome?, _ hand: HandOutcome?) -> Bool {
    guard let outcome, let hand else { return outcome == nil && hand == nil }
    guard outcome.search == hand.search else { return false }
    guard outcome.best == hand.best, outcome.bestCost == hand.bestCost,
          outcome.bestChanged == hand.bestChanged else { return false }
    guard (outcome.steps == nil) == (outcome.best == nil) else { return false }
    if let steps = outcome.steps, steps.count != outcome.bestCost { return false }
    return sameSteps(outcome.steps, hand.steps)
}

/// Runs both and reports whether they agree (equal results, or the same refusal).
private func compare(sizes: [Int], start: [Int], wraps: [Bool], budget: Int, keepLimit: Int,
                     rule: DialRule) -> Bool {
    let mine: Result<CheapestDialOutcome?, ProductSearchError> = shared(
        sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: keepLimit, rule: rule)
    let theirs: Result<HandOutcome?, ProductSearchError> = handCompose(
        sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: keepLimit, rule: rule)
    switch (mine, theirs) {
    case let (.success(outcome), .success(hand)): return agrees(outcome, hand)
    case let (.failure(left), .failure(right)): return left == right
    default: return false
    }
}

/// A rule of `kind` for the dials `sizes`, with parameters fixed by `salt` so the sweep varies them.
private func sweepRule(kind: Int, sizes: [Int], salt: Int) -> DialRule {
    let count: Int = sizes.count
    var total: Int = 0
    for size in sizes { total += size - 1 }
    let first: Int = sizes.isEmpty ? 1 : sizes[0]
    let last: Int = sizes.isEmpty ? 1 : sizes[count - 1]
    switch kind {
    case 0: return DialRule(kind: 0, a: 0, b: count - 1, c: salt % first, d: (salt / 3) % last, count: count)
    case 1: return DialRule(kind: 1, a: total == 0 ? 0 : salt % (total + 1), b: 0, c: 0, d: 0, count: count)
    case 4: return DialRule(kind: 4, a: salt % 5, b: 0, c: 0, d: 0, count: count)
    case 5: return DialRule(kind: 5, a: 1 + salt % max(count, 1), b: salt % 3, c: 0, d: 0, count: count)
    default: return DialRule(kind: kind, a: 0, b: 0, c: 0, d: 0, count: count)
    }
}

/// Every list of `length` sizes with entries in 1 ... `maxSize`, in odometer order.
private func sizeLists(length: Int, maxSize: Int) -> [[Int]] {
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
private func startLists(_ sizes: [Int]) -> [[Int]] {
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

/// Every wraps mix of `length` entries: bit v of the mask is entry v.
private func wrapsMix(_ mask: Int, length: Int) -> [Bool] {
    var result: [Bool] = []
    for entry in 0..<length { result.append((mask >> entry) & 1 == 1) }
    return result
}

/// A 64-bit linear congruential generator (Knuth's MMIX constants), literal seed, upper bits used.
private struct DialLCG {
    var state: UInt64

    mutating func next(_ bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }
}

@Suite struct CheapestDialSearchTests {
    /// Worked by hand. sizes [3, 3], start [0, 0], entry 0 a ring, entry 1 a line; the full setting [0, 0] is
    /// forbidden by a forbidden pair (entry 0 = 0 and entry 1 = 0).
    /// Cost rows: ring from 0 on 3 → [0, 1, 1]; line from 0 → [0, 1, 2]. Nothing is pruned before full depth, so the
    /// work is 1 + 3 + 9 = 13 nodes and the solutions are the 8 settings other than [0, 0]. The cheapest cost is 1,
    /// reached by [0, 1] and then [1, 0] in odometer order, both with 1 changed entry: the first, [0, 1], is kept.
    /// Its steps are one +1 move on entry 1.
    @Test func workedExampleByHand() throws {
        let rule: DialRule = DialRule(kind: 0, a: 0, b: 1, c: 0, d: 0, count: 2)
        let outcome: CheapestDialOutcome? = try CheapestDialSearch.run(
            sizes: [3, 3], start: [0, 0], wraps: [true, false], budget: 100, keepLimit: 100,
            violated: { (prefix: [Int]) -> Int? in rule.violated(prefix) })
        let result: CheapestDialOutcome = try #require(outcome)
        #expect(result.search.work == 13)
        #expect(result.search.finished)
        #expect(result.search.solutionCount == 8)
        #expect(result.best == [0, 1])
        #expect(result.bestCost == 1)
        #expect(result.bestChanged == 1)
        let steps: [(index: Int, delta: Int)] = try #require(result.steps)
        #expect(steps.count == 1)
        #expect(steps.first?.index == 1)
        #expect(steps.first?.delta == 1)
        #expect(result.search.refutation?.entries.count == 9)  // 1 dead end [0, 0] + 8 solutions
    }

    /// Every list of 1 … 3 sizes in 1 … 5, every wraps mix and every start, each with one of the six rules in turn.
    @Test func fixedShapesUpToThreeEntriesAgreeWithTheHandComposition() {
        var cases: Int = 0
        var mismatches: Int = 0
        for length in 1...3 {
            for sizes in sizeLists(length: length, maxSize: 5) {
                for mask in 0..<(1 << length) {
                    let wraps: [Bool] = wrapsMix(mask, length: length)
                    for start in startLists(sizes) {
                        let rule: DialRule = sweepRule(kind: cases % 6, sizes: sizes, salt: cases)
                        if !compare(sizes: sizes, start: start, wraps: wraps, budget: 100_000, keepLimit: 1_000,
                                    rule: rule) {
                            mismatches += 1
                        }
                        cases += 1
                    }
                }
            }
        }
        #expect(mismatches == 0)
        #expect(cases == 2 * 15 + 4 * 225 + 8 * 3_375)  // Σ starts per length is 15^length
    }

    /// Lists of 4 entries: to keep the run within seconds, the constant size lists 1 … 4 and two mixed lists, with
    /// every wraps mix and every start, each with one of the six rules in turn.
    @Test func fixedShapesOfFourEntriesAgreeWithTheHandComposition() {
        let lists: [[Int]] = [[1, 1, 1, 1], [2, 2, 2, 2], [3, 3, 3, 3], [4, 4, 4, 4], [5, 1, 3, 2], [2, 5, 4, 1]]
        var cases: Int = 0
        var mismatches: Int = 0
        for sizes in lists {
            for mask in 0..<16 {
                let wraps: [Bool] = wrapsMix(mask, length: 4)
                for start in startLists(sizes) {
                    let rule: DialRule = sweepRule(kind: cases % 6, sizes: sizes, salt: cases)
                    if !compare(sizes: sizes, start: start, wraps: wraps, budget: 100_000, keepLimit: 1_000,
                                rule: rule) {
                        mismatches += 1
                    }
                    cases += 1
                }
            }
        }
        #expect(mismatches == 0)
        #expect(cases == 16 * (1 + 16 + 81 + 256 + 30 + 40))
    }

    /// 200 shapes from a fixed generator: 1 … 5 entries of size 1 … 5, random wraps, start, rule, budget and keep
    /// limit (small keep limits drop the certificate, small budgets stop the search).
    @Test func generatedShapesAgreeWithTheHandComposition() {
        var generator: DialLCG = DialLCG(state: 0x5EED_1102)
        var mismatches: Int = 0
        var unfinished: Int = 0
        var withoutCertificate: Int = 0
        for _ in 0..<200 {
            let length: Int = 1 + generator.next(5)
            var sizes: [Int] = []
            var start: [Int] = []
            var wraps: [Bool] = []
            for _ in 0..<length {
                let size: Int = 1 + generator.next(5)
                sizes.append(size)
                start.append(generator.next(size))
                wraps.append(generator.next(2) == 1)
            }
            let kind: Int = generator.next(6)
            let rule: DialRule = sweepRule(kind: kind, sizes: sizes, salt: generator.next(1_000))
            let budget: Int = generator.next(4) == 0 ? 1 + generator.next(200) : 1_000_000
            let keepLimit: Int = generator.next(4) == 0 ? generator.next(30) : 100_000
            if !compare(sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: keepLimit, rule: rule) {
                mismatches += 1
            }
            let mine: Result<CheapestDialOutcome?, ProductSearchError> = shared(
                sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: keepLimit, rule: rule)
            if case let .success(outcome?) = mine {
                if !outcome.search.finished { unfinished += 1 }
                if outcome.search.refutation == nil { withoutCertificate += 1 }
            }
        }
        #expect(mismatches == 0)
        #expect(unfinished > 0)
        #expect(withoutCertificate > 0)
    }

    /// Budgets 1 … 8 stop the search early; the unfinished outcomes, with or without a kept best, agree too.
    @Test func smallBudgetsAgreeWithTheHandComposition() {
        let shapes: [[Int]] = [[1], [2, 3], [3, 1, 2], [2, 2, 2, 2]]
        var mismatches: Int = 0
        var unfinished: Int = 0
        var unfinishedWithBest: Int = 0
        for sizes in shapes {
            for mask in 0..<(1 << sizes.count) {
                let wraps: [Bool] = wrapsMix(mask, length: sizes.count)
                for start in startLists(sizes) {
                    for kind in 0..<6 {
                        let rule: DialRule = sweepRule(kind: kind, sizes: sizes, salt: mask + kind)
                        for budget in 1...8 {
                            if !compare(sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: 1_000,
                                        rule: rule) {
                                mismatches += 1
                            }
                            let mine: Result<CheapestDialOutcome?, ProductSearchError> = shared(
                                sizes: sizes, start: start, wraps: wraps, budget: budget, keepLimit: 1_000,
                                rule: rule)
                            if case let .success(outcome?) = mine, !outcome.search.finished {
                                unfinished += 1
                                if outcome.best != nil { unfinishedWithBest += 1 }
                            }
                        }
                    }
                }
            }
        }
        #expect(mismatches == 0)
        #expect(unfinished > 0)
        #expect(unfinishedWithBest > 0)
    }

    /// Malformed dials give nil before any work: `violated` is never called, even with a budget or keep limit the
    /// search would refuse.
    @Test func malformedDialsGiveNilWithoutWork() throws {
        let sizesList: [[Int]] = [[3, 3], [3], [3, 0], [3, 3], [3, 3], [3, 3], [], [2]]
        let startList: [[Int]] = [[0], [0, 0], [0, 0], [-1, 0], [0, 3], [0, 0], [0], [0]]
        let wrapsList: [[Bool]] = [[true, true], [true], [true, true], [true, false], [false, true], [true],
                                   [], [true, false]]
        for position in 0..<sizesList.count {
            for budget in [0, 10] {
                var calls: Int = 0
                let outcome: CheapestDialOutcome? = try CheapestDialSearch.run(
                    sizes: sizesList[position], start: startList[position], wraps: wrapsList[position],
                    budget: budget, keepLimit: -1,
                    violated: { (_: [Int]) -> Int? in
                        calls += 1
                        return nil
                    })
                #expect(outcome == nil, "case \(position)")
                #expect(calls == 0, "case \(position)")
            }
        }
    }

    /// The shared search's refusals come back unchanged: a budget of 0, a negative keep limit, too many entries.
    @Test func searchRefusalsAreRethrownUnchanged() {
        let rule: DialRule = DialRule(kind: 2, a: 0, b: 0, c: 0, d: 0, count: 2)
        let zeroBudget: Result<CheapestDialOutcome?, ProductSearchError> = shared(
            sizes: [2, 3], start: [1, 2], wraps: [true, false], budget: 0, keepLimit: 10, rule: rule)
        #expect(zeroBudget.refusal == .budget(0))
        let negativeKeep: Result<CheapestDialOutcome?, ProductSearchError> = shared(
            sizes: [2, 3], start: [1, 2], wraps: [true, false], budget: 10, keepLimit: -1, rule: rule)
        #expect(negativeKeep.refusal == .keepLimit(-1))
        let count: Int = ProductSearch.maxVariables + 1
        let tooMany: Result<CheapestDialOutcome?, ProductSearchError> = shared(
            sizes: Array(repeating: 1, count: count), start: Array(repeating: 0, count: count),
            wraps: Array(repeating: true, count: count), budget: 10, keepLimit: 10,
            rule: DialRule(kind: 2, a: 0, b: 0, c: 0, d: 0, count: count))
        #expect(tooMany.refusal == .variables(count))
    }

    /// With no solution (always 0) best, cost, changed and steps are empty; a full sweep (always nil) keeps the
    /// start itself at cost 0 with no steps.
    @Test func stepsAreNilExactlyWhenNoBestIsKept() throws {
        let noneRun: CheapestDialOutcome? = try CheapestDialSearch.run(
            sizes: [3, 2], start: [2, 1], wraps: [true, false], budget: 100, keepLimit: 100,
            violated: { (_: [Int]) -> Int? in 0 })
        let none: CheapestDialOutcome = try #require(noneRun)
        #expect(none.best == nil)
        #expect(none.steps == nil)
        #expect(none.bestCost == 0)
        #expect(none.bestChanged == 0)
        #expect(none.search.work == 1)
        #expect(none.search.solutionCount == 0)
        let allRun: CheapestDialOutcome? = try CheapestDialSearch.run(
            sizes: [3, 2], start: [2, 1], wraps: [true, false], budget: 100, keepLimit: 100,
            violated: { (_: [Int]) -> Int? in nil })
        let all: CheapestDialOutcome = try #require(allRun)
        #expect(all.best == [2, 1])
        #expect(all.bestCost == 0)
        #expect(all.bestChanged == 0)
        #expect(all.steps?.count == 0)
        #expect(all.search.solutionCount == 6)
        #expect(all.search.work == 1 + 3 + 6)
    }
}

private extension Result {
    /// The failure, or nil for a success.
    var refusal: Failure? {
        if case let .failure(error) = self { return error }
        return nil
    }
}
