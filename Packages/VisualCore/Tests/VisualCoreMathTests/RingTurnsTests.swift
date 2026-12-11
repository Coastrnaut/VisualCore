// RingTurnsTests — feature R03-G04-02 T-R03G0402-002 (FR-R03G0402-011; second-pass clarification Q4).
// The shared ring arithmetic against brute force: for every ring size n = 1 … 16 and every from, to in −2n … 2n, the
// distance equals the shortest ±1 walk found by breadth-first search, the plan has that count with delta +1 exactly
// when d ≤ n − d, and applying the plan's turns wraps `from` onto `to` modulo n. Exact cases pin the tie (+1 on an
// exact half), the ring of 2 (always +1), d = 0 ((+1, 0)) and the ring of 1 (always 0). Explicit types, plain loops.
import Testing
@testable import VisualCoreMath

@Suite struct RingTurnsTests {
    /// The non-negative remainder of `value` modulo `n` (n ≥ 1).
    private static func wrapped(_ value: Int, _ n: Int) -> Int {
        let remainder: Int = value % n
        return remainder < 0 ? remainder + n : remainder
    }

    /// The length of the shortest walk of single ±1 steps (wrapping modulo `n`) from `from` to `to`, by breadth-first
    /// search over the n positions.
    private static func shortestWalk(from: Int, to: Int, n: Int) -> Int {
        let start: Int = wrapped(from, n)
        let goal: Int = wrapped(to, n)
        var depth: [Int] = Array(repeating: -1, count: n)
        var queue: [Int] = [start]
        depth[start] = 0
        var head: Int = 0
        while head < queue.count {
            let position: Int = queue[head]
            head += 1
            if position == goal { return depth[position] }
            let neighbours: [Int] = [wrapped(position + 1, n), wrapped(position - 1, n)]
            for next in neighbours where depth[next] < 0 {
                depth[next] = depth[position] + 1
                queue.append(next)
            }
        }
        return -1
    }

    @Test func distanceAndPlanMatchBruteForce() {
        for n in 1...16 {
            for from in (-2 * n)...(2 * n) {
                for to in (-2 * n)...(2 * n) {
                    let walk: Int = Self.shortestWalk(from: from, to: to, n: n)
                    let distance: Int = RingTurns.distance(from: from, to: to, count: n)
                    #expect(distance == walk, "n \(n) from \(from) to \(to): distance \(distance), walk \(walk)")
                    let plan: (delta: Int, count: Int) = RingTurns.plan(from: from, to: to, count: n)
                    #expect(plan.count == walk, "n \(n) from \(from) to \(to): plan count \(plan.count)")
                    let forward: Int = Self.wrapped(to - from, n)
                    let expectedDelta: Int = forward <= n - forward ? 1 : -1
                    #expect(plan.delta == expectedDelta, "n \(n) from \(from) to \(to): delta \(plan.delta)")
                }
            }
        }
    }

    @Test func applyingThePlanReachesTheTarget() {
        for n in 1...16 {
            for from in (-2 * n)...(2 * n) {
                for to in (-2 * n)...(2 * n) {
                    let plan: (delta: Int, count: Int) = RingTurns.plan(from: from, to: to, count: n)
                    var position: Int = Self.wrapped(from, n)
                    for _ in 0..<plan.count { position = Self.wrapped(position + plan.delta, n) }
                    #expect(position == Self.wrapped(to, n), "n \(n) from \(from) to \(to): ends at \(position)")
                }
            }
        }
    }

    @Test func exactHalfTurnsPlus() {
        let plan: (delta: Int, count: Int) = RingTurns.plan(from: 0, to: 2, count: 4)
        #expect(plan.delta == 1)
        #expect(plan.count == 2)
        #expect(RingTurns.distance(from: 0, to: 2, count: 4) == 2)
        let back: (delta: Int, count: Int) = RingTurns.plan(from: 2, to: 0, count: 4)
        #expect(back.delta == 1)
        #expect(back.count == 2)
        let shorter: (delta: Int, count: Int) = RingTurns.plan(from: 0, to: 3, count: 4)
        #expect(shorter.delta == -1)
        #expect(shorter.count == 1)
    }

    @Test func ringOfTwoAlwaysTurnsPlus() {
        for from in -4...4 {
            for to in -4...4 {
                let plan: (delta: Int, count: Int) = RingTurns.plan(from: from, to: to, count: 2)
                #expect(plan.delta == 1, "from \(from) to \(to)")
                #expect(plan.count == Self.wrapped(to - from, 2), "from \(from) to \(to)")
            }
        }
    }

    @Test func zeroDifferenceGivesPlusZero() {
        for n in 1...16 {
            for from in (-2 * n)...(2 * n) {
                let same: (delta: Int, count: Int) = RingTurns.plan(from: from, to: from, count: n)
                #expect(same.delta == 1, "n \(n) from \(from)")
                #expect(same.count == 0, "n \(n) from \(from)")
                let lapped: (delta: Int, count: Int) = RingTurns.plan(from: from, to: from + n, count: n)
                #expect(lapped.delta == 1, "n \(n) from \(from) lapped")
                #expect(lapped.count == 0, "n \(n) from \(from) lapped")
                #expect(RingTurns.distance(from: from, to: from - n, count: n) == 0, "n \(n) from \(from)")
            }
        }
    }

    @Test func ringOfOneIsAlwaysZero() {
        for from in -3...3 {
            for to in -3...3 {
                #expect(RingTurns.distance(from: from, to: to, count: 1) == 0, "from \(from) to \(to)")
                let plan: (delta: Int, count: Int) = RingTurns.plan(from: from, to: to, count: 1)
                #expect(plan.delta == 1, "from \(from) to \(to)")
                #expect(plan.count == 0, "from \(from) to \(to)")
            }
        }
    }

    @Test func wrappedIsTheNonNegativeRemainder() {
        for n in 1...16 {
            for value in (-3 * n)...(3 * n) {
                let w: Int = RingTurns.wrapped(value, count: n)
                #expect(w >= 0 && w < n, "n \(n) value \(value)")
                #expect((value - w) % n == 0, "n \(n) value \(value)")
                #expect(w == Self.wrapped(value, n), "n \(n) value \(value)")
            }
        }
        #expect(RingTurns.wrapped(-1, count: 4) == 3)
        #expect(RingTurns.wrapped(-9, count: 1) == 0)
    }

    @Test func steppedWrapsAndAgreesWithPlan() {
        for n in 1...16 {
            for position in 0..<n {
                let forward: Int = RingTurns.stepped(position, direction: 1, count: n)
                let backward: Int = RingTurns.stepped(position, direction: -1, count: n)
                #expect(forward == (position + 1) % n, "n \(n) position \(position)")
                #expect(backward == (position + n - 1) % n, "n \(n) position \(position)")
                #expect(RingTurns.stepped(forward, direction: -1, count: n) == position, "n \(n) position \(position)")
                // Walking the plan's turns lands on the target.
                for target in 0..<n {
                    let plan: (delta: Int, count: Int) = RingTurns.plan(from: position, to: target, count: n)
                    var at: Int = position
                    for _ in 0..<plan.count { at = RingTurns.stepped(at, direction: plan.delta, count: n) }
                    #expect(at == target, "n \(n) from \(position) to \(target)")
                }
            }
        }
        #expect(RingTurns.stepped(3, direction: 1, count: 4) == 0)
        #expect(RingTurns.stepped(0, direction: -1, count: 4) == 3)
    }

    // MARK: Lists of rings — feature R03-G09-02 T-R03G0902-002 (clarification Q1, research W1, SC-R03G0902-009).
    // costRows and steps against hand-written loops for ring sizes 1 … 6 and 24 in lists of 1 … 3 entries. Every
    // position of every ring is tried, except that the multi-entry step lists and the three-entry rows bound a ring of
    // 24 to the positions 0, 1, 11, 12, 13 and 23, and the three-entry step lists use sizes 1, 2, 4 and 24 with a ring
    // of 24 at 0, 12 and 23 only, so the two loops run about 65,000 cases together. Mismatches are counted and checked
    // once, with the first one described.

    /// Every position 0 ..< n, or for a ring of 24 the given sample when there is one.
    private static func positions(_ n: Int, sampleOf24: [Int]?) -> [Int] {
        if n == 24, let sample = sampleOf24 { return sample }
        var result: [Int] = []
        for position in 0..<n { result.append(position) }
        return result
    }

    /// The six sampled positions of a ring of 24: both ends, both neighbours of the half and the half itself.
    private static let wide24: [Int] = [0, 1, 11, 12, 13, 23]

    /// Calls `body` with every vector whose entry k is one of `choices[k]`, in odometer order (last entry fastest).
    private static func forEachVector(_ choices: [[Int]], _ body: ([Int]) -> Void) {
        for list in choices where list.isEmpty { return }
        var digits: [Int] = Array(repeating: 0, count: choices.count)
        while true {
            var vector: [Int] = []
            for k in 0..<choices.count { vector.append(choices[k][digits[k]]) }
            body(vector)
            var k: Int = choices.count - 1
            while k >= 0 {
                digits[k] += 1
                if digits[k] < choices[k].count { break }
                digits[k] = 0
                k -= 1
            }
            if k < 0 { return }
        }
    }

    /// The hand-written cost rows: row v, entry i is distance(from: start[v], to: i, count: sizes[v]).
    private static func expectedRows(_ start: [Int], _ sizes: [Int]) -> [[Int]] {
        var rows: [[Int]] = []
        for v in 0..<sizes.count {
            var row: [Int] = []
            for i in 0..<sizes[v] { row.append(RingTurns.distance(from: start[v], to: i, count: sizes[v])) }
            rows.append(row)
        }
        return rows
    }

    /// The hand-written step expansion, flattened as index, delta, index, delta, …: index by index, plan(...)'s delta
    /// repeated its count.
    private static func expectedSteps(_ start: [Int], _ target: [Int], _ sizes: [Int]) -> [Int] {
        var flat: [Int] = []
        for v in 0..<sizes.count {
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: start[v], to: target[v], count: sizes[v])
            for _ in 0..<plan.count {
                flat.append(v)
                flat.append(plan.delta)
            }
        }
        return flat
    }

    /// A step list flattened as index, delta, index, delta, …
    private static func flattened(_ steps: [(index: Int, delta: Int)]) -> [Int] {
        var flat: [Int] = []
        for step in steps {
            flat.append(step.index)
            flat.append(step.delta)
        }
        return flat
    }

    @Test func costRowsMatchHandWrittenLoops() {
        let pool: [Int] = [1, 2, 3, 4, 5, 6, 24]
        var cases: Int = 0
        var mismatches: Int = 0
        var first: String = ""
        for length in 1...3 {
            let sizeChoices: [[Int]] = Array(repeating: pool, count: length)
            Self.forEachVector(sizeChoices) { (sizes: [Int]) in
                var startChoices: [[Int]] = []
                for n in sizes { startChoices.append(Self.positions(n, sampleOf24: length == 3 ? Self.wide24 : nil)) }
                Self.forEachVector(startChoices) { (start: [Int]) in
                    cases += 1
                    let rows: [[Int]]? = RingTurns.costRows(from: start, sizes: sizes)
                    if rows != Self.expectedRows(start, sizes) {
                        mismatches += 1
                        if first.isEmpty { first = "sizes \(sizes) start \(start): \(String(describing: rows))" }
                    }
                }
            }
        }
        #expect(cases == 45 + 2_025 + 19_683)
        #expect(mismatches == 0, "\(mismatches) mismatches; first \(first)")
    }

    @Test func stepsMatchHandWrittenLoops() {
        var cases: Int = 0
        var mismatches: Int = 0
        var first: String = ""
        for length in 1...3 {
            let pool: [Int] = length == 3 ? [1, 2, 4, 24] : [1, 2, 3, 4, 5, 6, 24]
            let sample: [Int]? = length == 1 ? nil : (length == 2 ? Self.wide24 : [0, 12, 23])
            let sizeChoices: [[Int]] = Array(repeating: pool, count: length)
            Self.forEachVector(sizeChoices) { (sizes: [Int]) in
                var choices: [[Int]] = []
                for n in sizes { choices.append(Self.positions(n, sampleOf24: sample)) }
                choices += choices
                Self.forEachVector(choices) { (pair: [Int]) in
                    cases += 1
                    let start: [Int] = Array(pair[0..<length])
                    let target: [Int] = Array(pair[length...])
                    let expected: [Int] = Self.expectedSteps(start, target, sizes)
                    guard let steps: [(index: Int, delta: Int)] = RingTurns.steps(from: start, to: target,
                                                                                    sizes: sizes) else {
                        mismatches += 1
                        if first.isEmpty { first = "sizes \(sizes) start \(start) target \(target): nil" }
                        return
                    }
                    // Applying the steps lands on the target; the count is the summed distance.
                    var at: [Int] = start
                    var total: Int = 0
                    for step in steps { at[step.index] = RingTurns.stepped(at[step.index], direction: step.delta,
                                                                          count: sizes[step.index]) }
                    for v in 0..<length { total += RingTurns.distance(from: start[v], to: target[v], count: sizes[v]) }
                    if Self.flattened(steps) != expected || at != target || steps.count != total {
                        mismatches += 1
                        if first.isEmpty { first = "sizes \(sizes) start \(start) target \(target): \(steps)" }
                    }
                }
            }
        }
        #expect(cases == 667 + 127 * 127 + 30 * 30 * 30)
        #expect(mismatches == 0, "\(mismatches) mismatches; first \(first)")
    }

    @Test func listCasesPinTheTieAndTheOrder() {
        let half: [(index: Int, delta: Int)]? = RingTurns.steps(from: [0], to: [2], sizes: [4])
        #expect(half.map { Self.flattened($0) } == [0, 1, 0, 1])
        let mixed: [(index: Int, delta: Int)]? = RingTurns.steps(from: [0, 5, 1], to: [3, 5, 23], sizes: [4, 6, 24])
        #expect(mixed.map { Self.flattened($0) } == [0, -1, 2, -1, 2, -1])
        let same: [(index: Int, delta: Int)]? = RingTurns.steps(from: [1, 2], to: [1, 2], sizes: [3, 24])
        #expect(same.map { $0.isEmpty } == true)
        #expect(RingTurns.costRows(from: [1], sizes: [4]) == [[1, 0, 1, 2]])
        #expect(RingTurns.costRows(from: [0, 0], sizes: [1, 2]) == [[0], [0, 1]])
        #expect(RingTurns.costRows(from: [], sizes: []) == [])
        #expect(RingTurns.steps(from: [], to: [], sizes: []).map { $0.isEmpty } == true)
    }

    @Test func listsRefuseBadInputWithNil() {
        // Unequal lengths.
        #expect(RingTurns.costRows(from: [0], sizes: [2, 2]) == nil)
        #expect(RingTurns.costRows(from: [0, 0], sizes: [2]) == nil)
        #expect(RingTurns.steps(from: [0], to: [0, 0], sizes: [2, 2]) == nil)
        #expect(RingTurns.steps(from: [0, 0], to: [0], sizes: [2, 2]) == nil)
        #expect(RingTurns.steps(from: [0, 0], to: [0, 0], sizes: [2]) == nil)
        // A size of 0 or −1.
        for size in [0, -1] {
            #expect(RingTurns.costRows(from: [0], sizes: [size]) == nil, "size \(size)")
            #expect(RingTurns.costRows(from: [0, 0], sizes: [3, size]) == nil, "size \(size)")
            #expect(RingTurns.steps(from: [0], to: [0], sizes: [size]) == nil, "size \(size)")
            #expect(RingTurns.steps(from: [0, 0], to: [1, 0], sizes: [3, size]) == nil, "size \(size)")
        }
        // An index of −1 or equal to its ring's size.
        for size in [1, 2, 5, 24] {
            for bad in [-1, size] {
                #expect(RingTurns.costRows(from: [bad], sizes: [size]) == nil, "size \(size) index \(bad)")
                #expect(RingTurns.costRows(from: [0, bad], sizes: [2, size]) == nil, "size \(size) index \(bad)")
                #expect(RingTurns.steps(from: [bad], to: [0], sizes: [size]) == nil, "size \(size) start \(bad)")
                #expect(RingTurns.steps(from: [0], to: [bad], sizes: [size]) == nil, "size \(size) target \(bad)")
                #expect(RingTurns.steps(from: [1, bad], to: [0, 0], sizes: [2, size]) == nil,
                        "size \(size) start \(bad)")
                #expect(RingTurns.steps(from: [1, 0], to: [0, bad], sizes: [2, size]) == nil,
                        "size \(size) target \(bad)")
            }
        }
    }
}
