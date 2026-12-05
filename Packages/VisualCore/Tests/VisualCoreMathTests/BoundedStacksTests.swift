// BoundedStacksTests — feature R03-G05-02 T-R03G0502-002 (FR-R03G0502-011; contract
// specs/r03-g05-02-deterministic-solver-proof-and-repl/contracts). The shared bounded-stack arithmetic against brute
// force: for alphabets 1 … 6 and heights 0 … 3 the count equals the length of an independent listing (lengths 0 … H,
// tuples in lexicographic order), `stack(at:)` returns that listing entry by entry and `rank(of:)` round-trips it;
// out-of-range ranks, symbols and heights give nil and an over-large count is nil; exact cases pin the order; and the
// edit and distance equal a breadth-first push/pop search for every pair of stacks of alphabet 3 and height 2.
// Explicit types, plain loops.
import Testing
@testable import VisualCoreMath

@Suite struct BoundedStacksTests {
    /// Every stack of height at most `height` over `alphabet` symbols, shorter first, then each length's tuples in
    /// lexicographic order (index 0 most significant), produced by an odometer that advances the last index first.
    private static func listing(alphabet: Int, height: Int) -> [[Int]] {
        var result: [[Int]] = []
        for length in 0...height {
            var tuple: [Int] = Array(repeating: 0, count: length)
            while true {
                result.append(tuple)
                var index: Int = length - 1
                while index >= 0 && tuple[index] == alphabet - 1 {
                    tuple[index] = 0
                    index -= 1
                }
                if index < 0 { break }
                tuple[index] += 1
            }
        }
        return result
    }

    /// The fewest single pushes (symbols 0 ..< alphabet, up to `height`) and pops from `from` to `to`, by
    /// breadth-first search over every stack of height at most `height`.
    private static func shortestEdit(from: [Int], to: [Int], alphabet: Int, height: Int) -> Int {
        var depth: [[Int]: Int] = [from: 0]
        var queue: [[Int]] = [from]
        var head: Int = 0
        while head < queue.count {
            let current: [Int] = queue[head]
            head += 1
            let here: Int = depth[current] ?? 0
            if current == to { return here }
            var neighbours: [[Int]] = []
            if !current.isEmpty { neighbours.append(Array(current.dropLast())) }
            if current.count < height {
                for symbol in 0..<alphabet { neighbours.append(current + [symbol]) }
            }
            for next in neighbours where depth[next] == nil {
                depth[next] = here + 1
                queue.append(next)
            }
        }
        return -1
    }

    @Test func countAndStackMatchBruteForceListing() {
        for alphabet in 1...6 {
            for height in 0...3 {
                let expected: [[Int]] = Self.listing(alphabet: alphabet, height: height)
                let total: Int? = BoundedStacks.count(alphabet: alphabet, maxHeight: height)
                #expect(total == expected.count, "count k=\(alphabet) H=\(height)")
                for rank in 0..<expected.count {
                    let stack: [Int]? = BoundedStacks.stack(at: rank, alphabet: alphabet, maxHeight: height)
                    #expect(stack == expected[rank], "stack k=\(alphabet) H=\(height) rank=\(rank)")
                }
            }
        }
    }

    @Test func rankRoundTripsEveryListedStack() {
        for alphabet in 1...6 {
            for height in 0...3 {
                let expected: [[Int]] = Self.listing(alphabet: alphabet, height: height)
                for rank in 0..<expected.count {
                    let found: Int? = BoundedStacks.rank(of: expected[rank], alphabet: alphabet, maxHeight: height)
                    #expect(found == rank, "rank k=\(alphabet) H=\(height) stack=\(expected[rank])")
                }
            }
        }
    }

    @Test func outOfRangeGivesNil() {
        for alphabet in 1...6 {
            for height in 0...3 {
                let total: Int = BoundedStacks.count(alphabet: alphabet, maxHeight: height) ?? -1
                #expect(BoundedStacks.stack(at: -1, alphabet: alphabet, maxHeight: height) == nil)
                #expect(BoundedStacks.stack(at: total, alphabet: alphabet, maxHeight: height) == nil)
                let tall: [Int] = Array(repeating: 0, count: height + 1)
                #expect(BoundedStacks.rank(of: tall, alphabet: alphabet, maxHeight: height) == nil)
                if height >= 1 {
                    #expect(BoundedStacks.rank(of: [alphabet], alphabet: alphabet, maxHeight: height) == nil)
                    #expect(BoundedStacks.rank(of: [-1], alphabet: alphabet, maxHeight: height) == nil)
                }
                if height >= 2 {
                    #expect(BoundedStacks.rank(of: [0, alphabet], alphabet: alphabet, maxHeight: height) == nil)
                    #expect(BoundedStacks.rank(of: [0, -1], alphabet: alphabet, maxHeight: height) == nil)
                }
            }
        }
        #expect(BoundedStacks.count(alphabet: 2, maxHeight: 62) == nil)
        #expect(BoundedStacks.stack(at: 0, alphabet: 2, maxHeight: 62) == nil)
        #expect(BoundedStacks.rank(of: [], alphabet: 2, maxHeight: 62) == nil)
        #expect(BoundedStacks.count(alphabet: 2, maxHeight: 61) == (1 << 62) - 1)
        #expect(BoundedStacks.count(alphabet: Int.max, maxHeight: 2) == nil)
    }

    @Test func exactCases() {
        #expect(BoundedStacks.count(alphabet: 6, maxHeight: 3) == 259)
        #expect(BoundedStacks.stack(at: 7, alphabet: 6, maxHeight: 3) == [0, 0])
        #expect(BoundedStacks.rank(of: [5, 5, 5], alphabet: 6, maxHeight: 3) == 258)
        #expect(BoundedStacks.rank(of: [], alphabet: 6, maxHeight: 3) == 0)
        #expect(BoundedStacks.count(alphabet: 1, maxHeight: 0) == 1)
        let edit: (pops: Int, pushes: [Int]) = BoundedStacks.edit(from: [0, 1, 2], to: [0, 2])
        #expect(edit.pops == 2)
        #expect(edit.pushes == [2])
        #expect(BoundedStacks.distance(from: [0, 1, 2], to: [0, 2]) == 3)
    }

    @Test func editAndDistanceMatchBreadthFirstSearch() {
        let stacks: [[Int]] = Self.listing(alphabet: 3, height: 2)
        #expect(stacks.count == 13)
        for from in stacks {
            for to in stacks {
                let shortest: Int = Self.shortestEdit(from: from, to: to, alphabet: 3, height: 2)
                let edit: (pops: Int, pushes: [Int]) = BoundedStacks.edit(from: from, to: to)
                #expect(edit.pops + edit.pushes.count == shortest, "edit \(from) -> \(to)")
                #expect(BoundedStacks.distance(from: from, to: to) == shortest, "distance \(from) -> \(to)")
                #expect(edit.pops <= from.count)
                var applied: [Int] = Array(from.dropLast(edit.pops))
                applied.append(contentsOf: edit.pushes)
                #expect(applied == to, "apply \(from) -> \(to)")
            }
        }
    }
}
