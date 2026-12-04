// ProductRefutationTests — feature R03-G03-02 T-R03G0302-002 (FR-R03G0302-006, -007; clarifications 6–8; research
// D1, D4). The shared product search visits nodes in odometer order and counts work per node; its certificate is
// accepted by the independent checker, and six tampered certificates are refused, each with the rule it breaks.
// Test data uses explicit types and plain loops (CI type-check rule).
import Foundation
import Testing
@testable import VisualCoreSimulation

/// Runs the search with no solution callback of interest; fails the test on a refusal.
fileprivate func search(_ sizes: [Int], budget: Int = 1_000, keepLimit: Int = 1_000,
                        violated: (_ prefix: [Int]) -> Int?) -> ProductSearchOutcome? {
    let result = Result<ProductSearchOutcome, ProductSearchError> { () throws(ProductSearchError) -> ProductSearchOutcome in
        try ProductSearch.run(domainSizes: sizes, budget: budget, keepLimit: keepLimit,
                              violated: violated, onSolution: { _ in })
    }
    switch result {
    case let .success(outcome): return outcome
    case let .failure(error):
        Issue.record("unexpected refusal \(error.reasonCode)")
        return nil
    }
}

/// The refusal of a search, nil when it runs.
fileprivate func searchRefusal(_ sizes: [Int], budget: Int, keepLimit: Int) -> ProductSearchError? {
    let result = Result<ProductSearchOutcome, ProductSearchError> { () throws(ProductSearchError) -> ProductSearchOutcome in
        try ProductSearch.run(domainSizes: sizes, budget: budget, keepLimit: keepLimit,
                              violated: { _ in nil }, onSolution: { _ in })
    }
    if case let .failure(error) = result { return error }
    return nil
}

/// The checker's verdict: the solution count, or the refusal.
fileprivate func check(_ refutation: ProductRefutation,
                       violates: (_ prefix: [Int], _ constraint: Int) -> Bool,
                       solves: (_ setting: [Int]) -> Bool) -> Result<Int, RefutationError> {
    Result<Int, RefutationError> { () throws(RefutationError) -> Int in
        try RefutationChecker.verify(refutation, violates: violates, solves: solves)
    }
}

/// Every setting of [2, 3, 2] in odometer order (last variable fastest).
fileprivate func odometerSettings() -> [[Int]] {
    var settings: [[Int]] = []
    for a in 0..<2 {
        for b in 0..<3 {
            for c in 0..<2 { settings.append([a, b, c]) }
        }
    }
    return settings
}

/// The two-constraint fixture: constraint 1 violated by prefix [0, 1], constraint 0 by prefix [1].
fileprivate func twoConstraintViolation(_ prefix: [Int]) -> Int? {
    if prefix.count == 1 && prefix[0] == 1 { return 0 }
    if prefix.count == 2 && prefix[0] == 0 && prefix[1] == 1 { return 1 }
    return nil
}

/// The checker's judgements matching ``twoConstraintViolation(_:)``.
fileprivate func twoConstraintViolates(_ prefix: [Int], _ constraint: Int) -> Bool {
    twoConstraintViolation(prefix) == constraint
}

fileprivate func twoConstraintSolves(_ setting: [Int]) -> Bool {
    setting.count == 3 && setting[0] == 0 && setting[1] != 1
}

// MARK: - Search

@Test func productSearchVisitsEveryNodeInOdometerOrder() {
    var seen: [[Int]] = []
    let result = Result<ProductSearchOutcome, ProductSearchError> { () throws(ProductSearchError) -> ProductSearchOutcome in
        try ProductSearch.run(domainSizes: [2, 3, 2], budget: 1_000, keepLimit: 1_000,
                              violated: { _ in nil }, onSolution: { seen.append($0) })
    }
    guard case let .success(outcome) = result else {
        Issue.record("search refused")
        return
    }
    let expected: [[Int]] = odometerSettings()
    #expect(outcome.work == 21)
    #expect(outcome.finished)
    #expect(outcome.solutionCount == 12)
    #expect(seen == expected)
    #expect(outcome.refutation?.entries.count == 12)
    #expect(outcome.refutation?.solutions == expected)
    let sizes: [Int] = [2, 3, 2]
    #expect(outcome.refutation?.domainSizes == sizes)
}

@Test func productSearchDeadEndCoversItsBlock() {
    guard let outcome = search([2, 3, 2], violated: { $0 == [1] ? 0 : nil }) else { return }
    #expect(outcome.work == 12)
    #expect(outcome.finished)
    #expect(outcome.solutionCount == 6)
    let entries: [RefutationEntry] = outcome.refutation?.entries ?? []
    #expect(entries.count == 7)
    let last: RefutationEntry = .deadEnd(prefix: [1], constraint: 0)
    #expect(entries.last == last)
}

@Test func productSearchRootViolationIsOneEmptyDeadEnd() {
    guard let outcome = search([2, 3, 2], violated: { _ in 7 }) else { return }
    #expect(outcome.work == 1)
    #expect(outcome.finished)
    #expect(outcome.solutionCount == 0)
    let expected: [RefutationEntry] = [.deadEnd(prefix: [], constraint: 7)]
    #expect(outcome.refutation?.entries == expected)
}

@Test func productSearchWithNoVariablesHasOneSetting() {
    guard let outcome = search([], violated: { _ in nil }) else { return }
    #expect(outcome.work == 1)
    #expect(outcome.solutionCount == 1)
    let expected: [RefutationEntry] = [.solution([])]
    #expect(outcome.refutation?.entries == expected)
}

@Test func productSearchBudgetStopsUnfinished() {
    guard let stopped = search([2, 3, 2], budget: 5, violated: { _ in nil }) else { return }
    #expect(stopped.work == 5)
    #expect(!stopped.finished)
    #expect(stopped.refutation == nil)
    guard let exact = search([2, 3, 2], budget: 21, violated: { _ in nil }) else { return }
    #expect(exact.work == 21)
    #expect(exact.finished)
    #expect(exact.refutation != nil)
    guard let short = search([2, 3, 2], budget: 20, violated: { _ in nil }) else { return }
    #expect(short.work == 20)
    #expect(!short.finished)
    #expect(short.solutionCount == 11)
}

@Test func productSearchCountSaturates() {
    let limit: Int = 1 << 62
    #expect(ProductSearch.countLimit == limit)
    #expect(ProductSearch.saturatingIncrement(0) == 1)
    #expect(ProductSearch.saturatingIncrement(limit - 1) == limit)
    #expect(ProductSearch.saturatingIncrement(limit) == limit)
}

@Test func productSearchKeepLimitDropsRefutationButCounts() {
    guard let dropped = search([2, 3, 2], keepLimit: 3, violated: { _ in nil }) else { return }
    #expect(dropped.finished)
    #expect(dropped.solutionCount == 12)
    #expect(dropped.work == 21)
    #expect(dropped.refutation == nil)
    guard let kept = search([2, 3, 2], keepLimit: 12, violated: { _ in nil }) else { return }
    #expect(kept.refutation?.entries.count == 12)
}

@Test func productSearchRefusesInvalidInputs() {
    let tooMany: [Int] = Array(repeating: 1, count: 65)
    let domain = searchRefusal([2, 0, 3], budget: 10, keepLimit: 10)
    let variables = searchRefusal(tooMany, budget: 10, keepLimit: 10)
    let budget = searchRefusal([2], budget: 0, keepLimit: 10)
    let keepLimit = searchRefusal([2], budget: 10, keepLimit: -1)
    #expect(domain == .domain(index: 1))
    #expect(domain?.reasonCode == "vc.search.domain")
    #expect(variables == .variables(65))
    #expect(variables?.reasonCode == "vc.search.variables")
    #expect(budget == .budget(0))
    #expect(budget?.reasonCode == "vc.search.budget")
    #expect(keepLimit == .keepLimit(-1))
    #expect(keepLimit?.reasonCode == "vc.search.keepLimit")
    let sixtyFour: [Int] = Array(repeating: 1, count: 64)
    #expect(searchRefusal(sixtyFour, budget: 100, keepLimit: 0) == nil)
}

// MARK: - Checker

@Test func refutationCheckerAcceptsEverySearchRefutation() {
    var refutations: [ProductRefutation] = []
    var expectedCounts: [Int] = []
    let plain = search([2, 3, 2], violated: { _ in nil })
    let pruned = search([2, 3, 2], violated: { $0 == [1] ? 0 : nil })
    let root = search([2, 3, 2], violated: { _ in 7 })
    let two = search([2, 3, 2], violated: twoConstraintViolation)
    let none = search([], violated: { _ in nil })
    let outcomes: [ProductSearchOutcome?] = [plain, pruned, root, two, none]
    for outcome in outcomes {
        guard let refutation = outcome?.refutation else {
            Issue.record("no refutation")
            continue
        }
        refutations.append(refutation)
        expectedCounts.append(outcome?.solutionCount ?? -1)
    }
    for (refutation, expected) in zip(refutations, expectedCounts) {
        let verdict = check(refutation,
                            violates: { prefix, constraint in
                                if constraint == 7 { return prefix.isEmpty }
                                if constraint == 0 { return prefix == [1] }
                                return twoConstraintViolates(prefix, constraint)
                            },
                            solves: { _ in true })
        #expect(verdict == .success(expected))
    }
}

@Test func refutationCheckerRefusesTamperedCertificates() {
    guard let outcome = search([2, 3, 2], violated: twoConstraintViolation),
          let honest = outcome.refutation else { return }
    // Entries: [0,0,0], [0,0,1], dead [0,1], [0,2,0], [0,2,1], dead [1].
    #expect(honest.entries.count == 6)
    #expect(check(honest, violates: twoConstraintViolates, solves: twoConstraintSolves) == .success(4))

    let wrongCount = ProductRefutation(domainSizes: [2, 3], entries: honest.entries)
    let size = check(wrongCount, violates: twoConstraintViolates, solves: twoConstraintSolves)
    #expect(size == .failure(.size("setting")))

    var removed: [RefutationEntry] = honest.entries
    removed.remove(at: 2)
    let gap = check(ProductRefutation(domainSizes: honest.domainSizes, entries: removed),
                    violates: twoConstraintViolates, solves: twoConstraintSolves)
    #expect(gap == .failure(.gap(entry: 2)))

    var repeated: [RefutationEntry] = honest.entries
    repeated.insert(honest.entries[2], at: 3)
    let overlap = check(ProductRefutation(domainSizes: honest.domainSizes, entries: repeated),
                        violates: twoConstraintViolates, solves: twoConstraintSolves)
    #expect(overlap == .failure(.overlap(entry: 3)))

    var shortened: [RefutationEntry] = honest.entries
    shortened.removeLast()
    let incomplete = check(ProductRefutation(domainSizes: honest.domainSizes, entries: shortened),
                           violates: twoConstraintViolates, solves: twoConstraintSolves)
    #expect(incomplete == .failure(.incomplete))

    let notViolated = check(honest, violates: { prefix, constraint in constraint != 1 && prefix == [1] },
                            solves: twoConstraintSolves)
    #expect(notViolated == .failure(.notViolated(entry: 2)))

    let notSolved = check(honest, violates: twoConstraintViolates, solves: { setting in setting != [0, 2, 1] })
    #expect(notSolved == .failure(.notSolved(entry: 4)))

    let codes: [RefutationError] = [.size(""), .gap(entry: 0), .overlap(entry: 0), .incomplete,
                                    .notViolated(entry: 0), .notSolved(entry: 0)]
    let names: [String] = ["size", "gap", "overlap", "incomplete", "notViolated", "notSolved"]
    for (code, name) in zip(codes, names) { #expect(code.reasonCode == "vc.refutation." + name) }
}

@Test func refutationCheckerRefusesEntriesAfterFullCoverageAndBadValues() {
    let afterEnd: [RefutationEntry] = [.deadEnd(prefix: [], constraint: 0), .solution([0])]
    let overlap = check(ProductRefutation(domainSizes: [2], entries: afterEnd),
                        violates: { _, _ in true }, solves: { _ in true })
    #expect(overlap == .failure(.overlap(entry: 1)))

    let outOfRange: [RefutationEntry] = [.solution([0]), .solution([2])]
    let value = check(ProductRefutation(domainSizes: [2], entries: outOfRange),
                      violates: { _, _ in true }, solves: { _ in true })
    #expect(value == .failure(.size("value")))

    let empty: [RefutationEntry] = []
    let nothing = check(ProductRefutation(domainSizes: [2], entries: empty),
                        violates: { _, _ in true }, solves: { _ in true })
    #expect(nothing == .failure(.incomplete))

    let zeroDomain = check(ProductRefutation(domainSizes: [0], entries: empty),
                           violates: { _, _ in true }, solves: { _ in true })
    #expect(zeroDomain == .failure(.size("domain")))
}

@Test func refutationRoundTripsThroughJSON() throws {
    guard let outcome = search([2, 3, 2], violated: twoConstraintViolation),
          let honest = outcome.refutation else { return }
    let data = try JSONEncoder().encode(honest)
    let decoded = try JSONDecoder().decode(ProductRefutation.self, from: data)
    #expect(decoded == honest)
}
