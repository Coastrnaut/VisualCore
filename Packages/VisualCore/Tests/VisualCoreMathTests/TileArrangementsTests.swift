// TileArrangementsTests — feature R03-G12-01 T-R03G1201-003 (contract
// specs/r03-g12-01-domain-rules-normalized-action-cont/contracts/neon-mosaic-route-core.md, section
// "VisualCoreMath.TileArrangements"; research S1). The shared multinomial count against brute force: every multiset of
// 0 … 8 items over the values 0 … 2 counted by enumerating its distinct permutations; the empty list; the limit
// boundary on six distinct items; 36 distinct items refused without trapping; 18 + 18 items with limit Int.max; the
// item type irrelevant; 200 lists from a fixed linear congruential sequence (seed 1) against the exact multinomial
// computed in the test. Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct TileArrangementsTests {
    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// Rearranges `values` into the next lexicographic permutation; false (and unchanged) at the last one.
    private static func nextPermutation(_ values: inout [Int]) -> Bool {
        guard values.count >= 2 else { return false }
        var i: Int = values.count - 2
        while i >= 0 && values[i] >= values[i + 1] {
            i -= 1
        }
        if i < 0 { return false }
        var j: Int = values.count - 1
        while values[j] <= values[i] {
            j -= 1
        }
        values.swapAt(i, j)
        var low: Int = i + 1
        var high: Int = values.count - 1
        while low < high {
            values.swapAt(low, high)
            low += 1
            high -= 1
        }
        return true
    }

    /// Brute force: the number of distinct permutations of `values`, enumerated from the sorted order.
    private static func enumeratedCount(_ values: [Int]) -> Int {
        var current: [Int] = values.sorted()
        var count: Int = 1
        while nextPermutation(&current) {
            count += 1
        }
        return count
    }

    /// The exact multinomial n! / Π kᵢ! of `values` with full factorials (n ≤ 20 keeps 20! inside Int).
    private static func multinomial(_ values: [Int]) -> Int {
        var counts: [Int: Int] = [:]
        for value in values {
            counts[value, default: 0] += 1
        }
        var numerator: Int = 1
        var factor: Int = 1
        while factor <= values.count {
            numerator *= factor
            factor += 1
        }
        var result: Int = numerator
        for (_, multiplicity) in counts {
            var denominator: Int = 1
            var k: Int = 1
            while k <= multiplicity {
                denominator *= k
                k += 1
            }
            #expect(result % denominator == 0)
            result /= denominator
        }
        return result
    }

    @Test func everySmallMultisetMatchesEnumeration() {
        var checked: Int = 0
        for zeros in 0...8 {
            for ones in 0...(8 - zeros) {
                for twos in 0...(8 - zeros - ones) {
                    // Interleave the values so the argument is not sorted.
                    var items: [Int] = []
                    var left: [Int] = [zeros, ones, twos]
                    var value: Int = 2
                    while left[0] + left[1] + left[2] > 0 {
                        if left[value] > 0 {
                            items.append(value)
                            left[value] -= 1
                        }
                        value = (value + 1) % 3
                    }
                    let expected: Int = Self.enumeratedCount(items)
                    let counted: Int? = TileArrangements.count(of: items, limit: 1_000_000)
                    #expect(counted == expected, "\(zeros) zeros, \(ones) ones, \(twos) twos")
                    checked += 1
                }
            }
        }
        #expect(checked == 165)
    }

    @Test func emptyListHasOneArrangement() {
        let empty: [Int] = []
        #expect(TileArrangements.count(of: empty, limit: 1) == 1)
        #expect(TileArrangements.count(of: empty, limit: Int.max) == 1)
        #expect(TileArrangements.count(of: empty, limit: 0) == nil)
        #expect(TileArrangements.count(of: empty, limit: -1) == nil)
    }

    @Test func limitBoundaryOnSixDistinctItems() {
        let items: [Int] = [5, 3, 0, 4, 1, 2]
        let limits: [Int] = [0, 1, 5, 719]
        for limit in limits {
            #expect(TileArrangements.count(of: items, limit: limit) == nil, "limit \(limit)")
        }
        #expect(TileArrangements.count(of: items, limit: 720) == 720)
        #expect(TileArrangements.count(of: items, limit: 721) == 720)
        #expect(TileArrangements.count(of: items, limit: Int.min) == nil)
    }

    @Test func hugeCountsDoNotTrap() {
        var distinct: [Int] = []
        var halves: [Int] = []
        for index in 0..<36 {
            distinct.append(index)
            halves.append(index % 2)
        }
        #expect(TileArrangements.count(of: distinct, limit: 1_000_000) == nil)
        #expect(TileArrangements.count(of: distinct, limit: Int.max) == nil)
        #expect(TileArrangements.count(of: halves, limit: Int.max) == 9_075_135_300)
        #expect(TileArrangements.count(of: halves, limit: 9_075_135_300) == 9_075_135_300)
        #expect(TileArrangements.count(of: halves, limit: 9_075_135_299) == nil)
        #expect(TileArrangements.count(of: halves, limit: 1_000_000) == nil)
    }

    @Test func itemTypeDoesNotMatter() {
        let numbers: [Int] = [3, 1, 3, 0, 1, 3, 2]
        let words: [String] = ["d", "b", "d", "a", "b", "d", "c"]
        let fromNumbers: Int? = TileArrangements.count(of: numbers, limit: 1_000_000)
        #expect(fromNumbers == 420)
        #expect(TileArrangements.count(of: words, limit: 1_000_000) == fromNumbers)
    }

    @Test func randomListsMatchTheExactMultinomial() {
        var state: UInt64 = 1
        for round in 0..<200 {
            let length: Int = Self.draw(&state, below: 13)
            var items: [Int] = []
            for _ in 0..<length {
                items.append(Self.draw(&state, below: 4))
            }
            let expected: Int = Self.multinomial(items)
            #expect(TileArrangements.count(of: items, limit: 1_000_000) == expected, "round \(round): \(items)")
            #expect(TileArrangements.count(of: items, limit: expected) == expected, "round \(round)")
            #expect(TileArrangements.count(of: items, limit: expected - 1) == nil, "round \(round)")
        }
    }
}
