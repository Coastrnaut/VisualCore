// BinaryBlockSearchTests — feature R03-G20-02 T-R03G2002-005 (agent B) (FR-R03G2002-001, FR-R03G2002-013,
// SC-R03G2002-009; contracts/solver.md §Tests; model .autonomy/private/lead-scripts/g2002/lift.py). The shared block
// search on a synthetic judge of 3 blocks of 3 entries: work, judge runs through a ``BlockJudgementMemo`` and through
// a plain judge, solutions, certificate, best, cost and toggles; budgets 700 and 701 around the finishing work; the
// empty board; nil before any work for malformed shapes and starts; the shared search's refusals rethrown unchanged;
// and the toggle guard (count, entry order, direction) on every outcome with a best. Expected values are the model's.
// Literals only; no seed, no clock.
import Testing
@testable import VisualCoreSimulation

/// The synthetic judge of the model (`lift.py` `toy_judge`): only whole blocks of `blockSize` are judged; 0 when a
/// decided block is all 0, 1 when two neighbouring decided blocks are equal, else nil. O(prefix); deterministic.
private func toyJudge(_ prefix: [Int], blockSize: Int) -> Int? {
    let decided: Int = prefix.count / blockSize
    var blocks: [[Int]] = []
    for index in 0..<decided {
        blocks.append(Array(prefix[(index * blockSize)..<((index + 1) * blockSize)]))
    }
    for block in blocks {
        var sum: Int = 0
        for value in block { sum += value }
        if sum == 0 { return 0 }
    }
    if blocks.count >= 2 {
        for index in 0..<(blocks.count - 1) where blocks[index] == blocks[index + 1] { return 1 }
    }
    return nil
}

/// One run of the search on the synthetic judge, with what the tests observe around it.
private struct ToyRun {
    /// The outcome; nil for a malformed shape or start.
    let outcome: BinaryBlockOutcome?
    /// Calls of the synthetic judge.
    let judgeCalls: Int
    /// The memo's kept count after the run (0 for the plain judge).
    let keptCount: Int
    /// The largest kept count seen at any visited node (0 for the plain judge).
    let maxKept: Int
}

/// Runs ``BinaryBlockSearch/run(blockSize:blocks:start:budget:keepLimit:violated:)`` on the synthetic judge, through
/// a ``BlockJudgementMemo`` when `memo` is true. Keep limit 65,536 (the solvers' certificate limit). Deterministic.
private func toyRun(blockSize: Int, blocks: Int, start: [Int], budget: Int,
                    memo useMemo: Bool) throws(ProductSearchError) -> ToyRun {
    var memo: BlockJudgementMemo = BlockJudgementMemo(blockSize: blockSize, blocks: blocks)
    var calls: Int = 0
    var maxKept: Int = 0
    func counted(_ prefix: [Int]) -> Int? {
        calls += 1
        return toyJudge(prefix, blockSize: blockSize)
    }
    func violated(_ prefix: [Int]) -> Int? {
        guard useMemo else { return counted(prefix) }
        let judgement: Int? = memo.judge(prefix, using: counted)
        maxKept = max(maxKept, memo.keptCount)
        return judgement
    }
    let outcome: BinaryBlockOutcome? = try BinaryBlockSearch.run(
        blockSize: blockSize, blocks: blocks, start: start, budget: budget, keepLimit: 65_536, violated: violated)
    return ToyRun(outcome: outcome, judgeCalls: calls, keptCount: useMemo ? memo.keptCount : 0, maxKept: maxKept)
}

/// Dead ends per constraint (index = constraint) and solutions in a certificate. O(entries).
private func certificateCounts(_ refutation: ProductRefutation) -> (deadEnds: [Int], solutions: Int) {
    var deadEnds: [Int] = []
    var solutions: Int = 0
    for entry in refutation.entries {
        switch entry {
        case .deadEnd(_, let constraint):
            while deadEnds.count <= constraint { deadEnds.append(0) }
            deadEnds[constraint] += 1
        case .solution:
            solutions += 1
        }
    }
    return (deadEnds, solutions)
}

/// The toggle guard (plan §Reasons row 5 at the lift level): whenever `dial.best` is non-nil, `toggles` is non-nil
/// with `dial.bestCost` toggles in strictly increasing entry order, each `opens` equal to the start entry being 0,
/// and the start with every toggle applied equals the best. Records issues; O(entries).
private func checkToggles(_ outcome: BinaryBlockOutcome, start: [Int], blockSize: Int,
                          sourceLocation: SourceLocation = #_sourceLocation) {
    guard let best = outcome.dial.best else {
        #expect(outcome.toggles == nil, sourceLocation: sourceLocation)
        return
    }
    guard let toggles = outcome.toggles else {
        Issue.record("toggles nil with a best", sourceLocation: sourceLocation)
        return
    }
    #expect(toggles.count == outcome.dial.bestCost, sourceLocation: sourceLocation)
    var applied: [Int] = start
    var previous: Int = -1
    for toggle in toggles {
        let entry: Int = toggle.block * blockSize + toggle.slot
        #expect(toggle.slot >= 0 && toggle.slot < blockSize, sourceLocation: sourceLocation)
        #expect(entry > previous && entry < start.count, sourceLocation: sourceLocation)
        guard entry > previous, entry >= 0, entry < start.count else { return }
        #expect(toggle.opens == (start[entry] == 0), sourceLocation: sourceLocation)
        applied[entry] = toggle.opens ? 1 : 0
        previous = entry
    }
    #expect(applied == best, sourceLocation: sourceLocation)
}

/// One expected row of contract §Tests (3 blocks of 3, synthetic judge), from the model's printed values.
private struct ToyRow {
    let label: String
    let start: [Int]
    let budget: Int
    let finished: Bool
    let work: Int
    let memoRuns: Int
    let solutions: Int
    /// Certificate entries; nil when the certificate is nil (unfinished).
    let entries: Int?
    /// Dead ends per constraint in the certificate; nil when the certificate is nil.
    let deadEnds: [Int]?
    let best: [Int]
    let cost: Int
    let toggles: [BlockToggle]
}

@Suite("BinaryBlockSearch: the shared block search (R03-G20-02)")
struct BinaryBlockSearchTests {
    /// `000|111|010` and `100|010|001`, the model's two starts.
    static let startA: [Int] = [0, 0, 0, 1, 1, 1, 0, 1, 0]
    static let startB: [Int] = [1, 0, 0, 0, 1, 0, 0, 0, 1]
    /// The model's best from start A: `001|111|010`.
    static let bestA: [Int] = [0, 0, 1, 1, 1, 1, 0, 1, 0]

    /// The rows of contract §Tests, built in a loop from literals.
    private static func rows() -> [ToyRow] {
        let labels: [String] = ["000|111|010", "100|010|001", "budget 700", "budget 701"]
        let starts: [[Int]] = [startA, startB, startA, startA]
        let budgets: [Int] = [4_000_000, 4_000_000, 700, 701]
        let finished: [Bool] = [true, true, false, true]
        let works: [Int] = [701, 701, 700, 701]
        let memoRuns: [Int] = [401, 401, 400, 401]
        let entries: [Int?] = [351, 351, nil, 351]
        let deadEnds: [[Int]?] = [[50, 49], [50, 49], nil, [50, 49]]
        let bests: [[Int]] = [bestA, startB, bestA, bestA]
        let costs: [Int] = [1, 0, 1, 1]
        let opened: BlockToggle = BlockToggle(block: 0, slot: 2, opens: true)
        let toggles: [[BlockToggle]] = [[opened], [], [opened], [opened]]
        var rows: [ToyRow] = []
        for index in 0..<labels.count {
            rows.append(ToyRow(label: labels[index], start: starts[index], budget: budgets[index],
                               finished: finished[index], work: works[index], memoRuns: memoRuns[index],
                               solutions: 252, entries: entries[index], deadEnds: deadEnds[index],
                               best: bests[index], cost: costs[index], toggles: toggles[index]))
        }
        return rows
    }

    @Test("3 × 3 rows: memo and plain judge agree; counts, certificate, best and toggles as the model")
    func toyRows() throws {
        for row in Self.rows() {
            let memoRun: ToyRun = try toyRun(blockSize: 3, blocks: 3, start: row.start, budget: row.budget, memo: true)
            let plainRun: ToyRun = try toyRun(blockSize: 3, blocks: 3, start: row.start, budget: row.budget,
                                              memo: false)
            guard let memo = memoRun.outcome, let plain = plainRun.outcome else {
                Issue.record("\(row.label): nil outcome")
                continue
            }
            #expect(memo.dial.search.finished == row.finished, "\(row.label)")
            #expect(memo.dial.search.work == row.work, "\(row.label)")
            #expect(memoRun.judgeCalls == row.memoRuns, "\(row.label)")
            #expect(memoRun.maxKept <= 3 && memoRun.keptCount <= 3, "\(row.label)")
            #expect(memo.dial.search.solutionCount == row.solutions, "\(row.label)")
            if let expected = row.entries {
                if let refutation = memo.dial.search.refutation {
                    #expect(refutation.entries.count == expected, "\(row.label)")
                    #expect(refutation.domainSizes == Array(repeating: 2, count: 9), "\(row.label)")
                    let counts: (deadEnds: [Int], solutions: Int) = certificateCounts(refutation)
                    #expect(counts.deadEnds == row.deadEnds, "\(row.label)")
                    #expect(counts.solutions == row.solutions, "\(row.label)")
                } else {
                    Issue.record("\(row.label): certificate nil")
                }
            } else {
                #expect(memo.dial.search.refutation == nil, "\(row.label)")
            }
            #expect(memo.dial.best == row.best, "\(row.label)")
            #expect(memo.dial.bestCost == row.cost, "\(row.label)")
            #expect(memo.dial.bestChanged == row.cost, "\(row.label)")
            #expect(memo.toggles == row.toggles, "\(row.label)")
            checkToggles(memo, start: row.start, blockSize: 3)
            // The plain judge: one call per visited node, and the same search, best and toggles.
            #expect(plainRun.judgeCalls == row.work, "\(row.label)")
            #expect(plain.dial.search == memo.dial.search, "\(row.label)")
            #expect(plain.dial.best == memo.dial.best, "\(row.label)")
            #expect(plain.dial.bestCost == memo.dial.bestCost, "\(row.label)")
            #expect(plain.toggles == memo.toggles, "\(row.label)")
            checkToggles(plain, start: row.start, blockSize: 3)
        }
    }

    @Test("0 blocks from []: finished, work 1, one judge run, one solution, nothing kept, no toggles")
    func emptyBoard() throws {
        let run: ToyRun = try toyRun(blockSize: 3, blocks: 0, start: [], budget: 10, memo: true)
        guard let outcome = run.outcome else {
            Issue.record("nil outcome for the empty board")
            return
        }
        #expect(outcome.dial.search.finished)
        #expect(outcome.dial.search.work == 1)
        #expect(run.judgeCalls == 1)
        #expect(outcome.dial.search.solutionCount == 1)
        #expect(run.keptCount == 0 && run.maxKept == 0)
        #expect(outcome.dial.best == [])
        #expect(outcome.dial.bestCost == 0)
        #expect(outcome.toggles == [])
        checkToggles(outcome, start: [], blockSize: 3)
    }

    @Test("nil before any work for malformed shapes and starts; the judge is never called")
    func malformed() throws {
        var badStart: [Int] = Self.startA
        badStart[0] = 2
        let labels: [String] = ["start of 8", "value 2", "blockSize 0", "blocks -1", "overflow"]
        let blockSizes: [Int] = [3, 3, 0, 3, 2]
        let blockCounts: [Int] = [3, 3, 3, -1, Int.max]
        let starts: [[Int]] = [Array(Self.startA.prefix(8)), badStart, Self.startA, [], Self.startA]
        for index in 0..<labels.count {
            var calls: Int = 0
            func counted(_ prefix: [Int]) -> Int? {
                calls += 1
                return nil
            }
            let outcome: BinaryBlockOutcome? = try BinaryBlockSearch.run(
                blockSize: blockSizes[index], blocks: blockCounts[index], start: starts[index], budget: 10,
                keepLimit: 65_536, violated: counted)
            #expect(outcome == nil, "\(labels[index])")
            #expect(calls == 0, "\(labels[index])")
        }
    }

    @Test("the shared search's refusals are rethrown unchanged: variables(65), budget(0)")
    func refusals() {
        let labels: [String] = ["13 blocks of 5", "budget 0"]
        let blockSizes: [Int] = [5, 3]
        let blockCounts: [Int] = [13, 3]
        let starts: [[Int]] = [Array(repeating: 0, count: 65), Self.startA]
        let budgets: [Int] = [10, 0]
        let expected: [ProductSearchError] = [.variables(65), .budget(0)]
        for index in 0..<labels.count {
            var thrown: ProductSearchError?
            do {
                _ = try toyRun(blockSize: blockSizes[index], blocks: blockCounts[index], start: starts[index],
                               budget: budgets[index], memo: true)
            } catch {
                thrown = error
            }
            #expect(thrown == expected[index], "\(labels[index])")
        }
    }

    @Test("BlockToggle: equal parts are equal and hash alike; a different part differs")
    func toggleValue() {
        let toggle: BlockToggle = BlockToggle(block: 1, slot: 2, opens: false)
        #expect(toggle.block == 1 && toggle.slot == 2 && !toggle.opens)
        let set: Set<BlockToggle> = [toggle, BlockToggle(block: 1, slot: 2, opens: false)]
        #expect(set.count == 1)
        #expect(toggle != BlockToggle(block: 1, slot: 2, opens: true))
        #expect(toggle != BlockToggle(block: 2, slot: 1, opens: false))
    }
}
