// CyclicOrderTests — feature R03-G11-01 T-R03G1101-004 (contract
// specs/r03-g11-01-domain-rules-normalized-action-cont/contracts/sinewave-sculptor-core.md, section
// "VisualCoreMath.CyclicOrder"; research S2).
// The shared cyclic in-order match against brute force: for every count 1 … 8, every target count 0 … 4 and 300
// predicate tables from a fixed linear congruential sequence (seed 1), the result equals an enumeration of every start
// and every increasing choice of distinct samples (first start in sample order, its lexicographically first samples,
// the best count); meets is called only in range and at most count² times; targets 0, targets > count and refused
// arguments; ordered and reversed targets on a loop of 24 samples. Explicit types and plain loops (CI type-check
// rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct CyclicOrderTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// The first increasing choice of offsets (lexicographic order) from `from` on that meets targets `target` …
    /// targets − 1 in order from `start`, appended to `chosen`; false when there is none.
    private static func firstChoice(
        table: [[Bool]], count: Int, targets: Int, start: Int, from: Int, target: Int, chosen: inout [Int]
    ) -> Bool {
        if target == targets { return true }
        var offset: Int = from
        while offset < count {
            let sample: Int = (start + offset) % count
            if table[sample][target] {
                chosen.append(sample)
                if firstChoice(
                    table: table, count: count, targets: targets, start: start, from: offset + 1, target: target + 1,
                    chosen: &chosen)
                {
                    return true
                }
                chosen.removeLast()
            }
            offset += 1
        }
        return false
    }

    /// The most targets met in order by any increasing choice of offsets from `from` on, starting at `target`.
    private static func longest(table: [[Bool]], count: Int, targets: Int, start: Int, from: Int, target: Int) -> Int {
        if target == targets { return 0 }
        var most: Int = 0
        var offset: Int = from
        while offset < count {
            let sample: Int = (start + offset) % count
            if table[sample][target] {
                let reached: Int = 1 + longest(
                    table: table, count: count, targets: targets, start: start, from: offset + 1, target: target + 1)
                most = max(most, reached)
            }
            offset += 1
        }
        return most
    }

    /// The brute-force match: every start in order, every increasing choice of distinct samples.
    private static func bruteForce(table: [[Bool]], count: Int, targets: Int) -> CyclicOrderMatch {
        var best: Int = 0
        for start in 0..<count {
            var chosen: [Int] = []
            if firstChoice(table: table, count: count, targets: targets, start: start, from: 0, target: 0,
                           chosen: &chosen) {
                return CyclicOrderMatch(start: start, samples: chosen, best: targets)
            }
            best = max(best, longest(table: table, count: count, targets: targets, start: start, from: 0, target: 0))
        }
        return CyclicOrderMatch(start: nil, samples: [], best: best)
    }

    @Test func matchEqualsBruteForceOnEveryShape() {
        var state: UInt64 = 1
        var mismatches: Int = 0
        var badCalls: Int = 0
        var successes: Int = 0
        var failures: Int = 0
        var first: String = ""
        for count in 1...8 {
            for targets in 0...4 {
                for tableIndex in 0..<300 {
                    // A density of 1 … 4 in 5 for each table, so sparse and dense tables both occur.
                    let density: Int = 1 + Self.draw(&state, below: 4)
                    var table: [[Bool]] = []
                    for _ in 0..<count {
                        var row: [Bool] = []
                        for _ in 0..<targets {
                            row.append(Self.draw(&state, below: 5) < density)
                        }
                        table.append(row)
                    }
                    var calls: Int = 0
                    var outOfRange: Bool = false
                    let result: CyclicOrderMatch = CyclicOrder.match(count: count, targets: targets) { sample, target in
                        calls += 1
                        guard sample >= 0, sample < count, target >= 0, target < targets else {
                            outOfRange = true
                            return false
                        }
                        return table[sample][target]
                    }
                    let expected: CyclicOrderMatch = Self.bruteForce(table: table, count: count, targets: targets)
                    if result != expected {
                        mismatches += 1
                        if first.isEmpty { first = "count \(count) targets \(targets) table \(tableIndex) \(table)" }
                    }
                    if outOfRange || calls > count * count { badCalls += 1 }
                    if expected.start != nil { successes += 1 } else { failures += 1 }
                }
            }
        }
        #expect(mismatches == 0, "first mismatch: \(first)")
        #expect(badCalls == 0)
        // Both outcomes occur often, so the comparison is not vacuous.
        #expect(successes > 1_000)
        #expect(failures > 1_000)
    }

    @Test func zeroTargetsMatchAtStartZero() {
        for count in 1...8 {
            var calls: Int = 0
            let result: CyclicOrderMatch = CyclicOrder.match(count: count, targets: 0) { _, _ in
                calls += 1
                return true
            }
            #expect(result == CyclicOrderMatch(start: 0, samples: [], best: 0))
            #expect(calls == 0)
        }
    }

    @Test func moreTargetsThanSamplesNeverMatch() {
        for count in 1...8 {
            for extra in 1...3 {
                let result: CyclicOrderMatch = CyclicOrder.match(count: count, targets: count + extra) { _, _ in true }
                #expect(result.start == nil)
                #expect(result.samples.isEmpty)
                #expect(result.best == count)
            }
        }
    }

    @Test func refusedArgumentsNeverCallMeets() {
        let shapes: [[Int]] = [[0, 0], [0, 3], [-1, 2], [4, -1], [Int.min, 1]]
        for shape in shapes {
            var calls: Int = 0
            let result: CyclicOrderMatch = CyclicOrder.match(count: shape[0], targets: shape[1]) { _, _ in
                calls += 1
                return true
            }
            #expect(result == CyclicOrderMatch(start: nil, samples: [], best: 0), "\(shape)")
            #expect(calls == 0, "\(shape)")
        }
    }

    @Test func reversedTargetsOnALoopOf24() {
        let positions: [Int] = [3, 9, 15, 21]
        let reversed: [Int] = [21, 15, 9, 3]
        // Forward samples meet the forward list from start 0.
        let forward: CyclicOrderMatch = CyclicOrder.match(count: 24, targets: 4) { sample, target in
            sample == positions[target]
        }
        #expect(forward == CyclicOrderMatch(start: 0, samples: [3, 9, 15, 21], best: 4))
        // A rotation of the list matches from the first start that leaves room for the wrap.
        let rotated: [Int] = [15, 21, 3, 9]
        let rotation: CyclicOrderMatch = CyclicOrder.match(count: 24, targets: 4) { sample, target in
            sample == rotated[target]
        }
        #expect(rotation == CyclicOrderMatch(start: 10, samples: [15, 21, 3, 9], best: 4))
        // Forward samples never meet the reversed list: at most two targets in order.
        let against: CyclicOrderMatch = CyclicOrder.match(count: 24, targets: 4) { sample, target in
            sample == reversed[target]
        }
        #expect(against == CyclicOrderMatch(start: nil, samples: [], best: 2))
        // Samples that run the other way round the loop (sample i at position 23 − i) meet the reversed list.
        let backward: CyclicOrderMatch = CyclicOrder.match(count: 24, targets: 4) { sample, target in
            23 - sample == reversed[target]
        }
        #expect(backward == CyclicOrderMatch(start: 0, samples: [2, 8, 14, 20], best: 4))
        let backwardAgainst: CyclicOrderMatch = CyclicOrder.match(count: 24, targets: 4) { sample, target in
            23 - sample == positions[target]
        }
        #expect(backwardAgainst.start == nil)
        #expect(backwardAgainst.best == 2)
    }
}
