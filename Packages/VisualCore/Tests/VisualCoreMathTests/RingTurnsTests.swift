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
}
