// IndexPermutationsTests — feature R03-G21-03 T-R03G2103-003 (agent A) (FR-R03G2103-007, -012; lift L1; contract
// specs/r03-g21-03-procedural-level-compiler-and-autho/contracts/lifts.md §Tests). ``IndexPermutations/all(count:)``
// equals a brute-force enumeration (every word over 0 ..< n with no repeated index, in ascending lexicographic order)
// for n = 0 … 6 (1 + 1 + 2 + 6 + 24 + 120 + 720 = 874 orders) and equals iterating ``IndexPermutations/next(after:)``
// from the identity for n = 0 … 8; n = 8 gives 40,320 orders, the identity first and the reversal last;
// `next(after:)` steps every distinct order of a multiset once and ends with nil; refusals of out-of-range counts.
// Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct IndexPermutationsTests {
    /// Every word of length `count` over 0 ..< `count` without a repeated index, in ascending lexicographic order (an
    /// odometer over all `count`^`count` words, the first index most significant, keeping the repetition-free ones).
    static func bruteForce(_ count: Int) -> [[Int]] {
        var result: [[Int]] = []
        var word: [Int] = Array(repeating: 0, count: count)
        while true {
            if Set(word).count == count { result.append(word) }
            var position: Int = count - 1
            while position >= 0 && word[position] == count - 1 {
                word[position] = 0
                position -= 1
            }
            if position < 0 { break }
            word[position] += 1
        }
        return result
    }

    /// Equal to brute force for n = 0 … 6: 1, 1, 2, 6, 24, 120 and 720 orders, 874 in all; equal to stepping
    /// `next(after:)` from the identity for n = 0 … 8; n = 8 runs from the identity to the reversal in 40,320 orders.
    @Test func allEqualsBruteForce() {
        let expectedCounts: [Int] = [1, 1, 2, 6, 24, 120, 720]
        var total: Int = 0
        for count in 0...6 {
            let found: [[Int]] = IndexPermutations.all(count: count)
            #expect(found == Self.bruteForce(count), "count \(count)")
            #expect(found.count == expectedCounts[count], "count \(count)")
            total += found.count
        }
        #expect(total == 874)
        for count in 0...8 {
            var order: [Int] = Array(0..<count)
            var stepped: [[Int]] = [order]
            while let following = IndexPermutations.next(after: order) {
                stepped.append(following)
                order = following
            }
            #expect(IndexPermutations.all(count: count) == stepped, "count \(count)")
        }
        let eight: [[Int]] = IndexPermutations.all(count: 8)
        let identity: [Int] = Array(0..<8)
        let reversal: [Int] = Array(identity.reversed())
        #expect(eight.count == 40_320)
        #expect(eight.first == identity)
        #expect(eight.last == reversal)
    }

    /// The successor walks every distinct order of a multiset once, ascending, and ends with nil.
    @Test func nextStepsMultisetsAndEnds() {
        var order: [Int] = [0, 0, 1, 2]
        var seen: [[Int]] = [order]
        while let following = IndexPermutations.next(after: order) {
            seen.append(following)
            order = following
        }
        #expect(seen.count == 12)
        #expect(seen.first == [0, 0, 1, 2] && seen.last == [2, 1, 0, 0])
        for index in 1..<seen.count {
            #expect(seen[index - 1].lexicographicallyPrecedes(seen[index]), "step \(index)")
        }
        #expect(IndexPermutations.next(after: []) == nil)
        #expect(IndexPermutations.next(after: [7]) == nil)
        #expect(IndexPermutations.next(after: [3, 3, 3]) == nil)
        #expect(IndexPermutations.next(after: [1, 0]) == nil)
        #expect(IndexPermutations.next(after: [0, 1]) == [1, 0])
    }

    /// Counts outside 0 … 8 give no order.
    @Test func refusesOutOfRangeCounts() {
        #expect(IndexPermutations.all(count: -1).isEmpty)
        #expect(IndexPermutations.all(count: 9).isEmpty)
        #expect(IndexPermutations.all(count: Int.min).isEmpty)
        #expect(IndexPermutations.all(count: Int.max).isEmpty)
        #expect(IndexPermutations.all(count: 0) == [[]])
    }
}
