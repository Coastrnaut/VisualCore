// IndexPermutations — feature R03-G21-03 T-R03G2103-004 (agent A) (FR-R03G2103-007, -012; lift L1; spec clarify
// session "clarify", Q2; contract specs/r03-g21-03-procedural-level-compiler-and-autho/contracts/lifts.md §L1).
// Every order of the indices 0 ..< n in ascending lexicographic order, and the next order after a given one
// (duplicates allowed), so a level compiler can key a layout by its least image over every relabeling of its pieces
// and a test can enumerate every arrangement of a multiset. Exact integers; standard library only.

/// Lexicographic permutations of small index lists: every permutation of 0 ..< n, and the successor of a given order.
///
/// A namespace without state: every member is pure and deterministic, identical on every platform.
public enum IndexPermutations {
    /// Every permutation of the indices 0 ..< `count`, in ascending lexicographic order: the identity first, the
    /// reversal last, `count`! orders in all (1 order, the empty one, for `count` 0).
    ///
    /// Range: `count` 0 … 8 (at most 40,320 orders of 8 indices); any other `count` gives []. Equal to starting at the
    /// identity and calling ``next(after:)`` until it gives nil. Determinism: exact, no state. Cost: O(`count`! ·
    /// `count`) time and memory.
    public static func all(count: Int) -> [[Int]] {
        guard count >= 0, count <= 8 else { return [] }
        var order: [Int] = Array(0..<count)
        var result: [[Int]] = [order]
        while let following = next(after: order) {
            result.append(following)
            order = following
        }
        return result
    }

    /// The next order of `values` in ascending lexicographic order (repeated values allowed, so each distinct order of
    /// a multiset appears once), or nil when `values` is already the last order (non-increasing, also for 0 or 1
    /// values).
    ///
    /// Range: any values. The step is the standard one: the rightmost i with values[i] < values[i + 1], the rightmost
    /// j > i with values[j] > values[i], swap them and reverse the suffix after i. Determinism: exact, no state. Cost:
    /// O(`values.count`).
    public static func next(after values: [Int]) -> [Int]? {
        var result: [Int] = values
        var pivot: Int = result.count - 2
        while pivot >= 0 && result[pivot] >= result[pivot + 1] { pivot -= 1 }
        guard pivot >= 0 else { return nil }
        var swap: Int = result.count - 1
        while result[swap] <= result[pivot] { swap -= 1 }
        result.swapAt(pivot, swap)
        var low: Int = pivot + 1
        var high: Int = result.count - 1
        while low < high {
            result.swapAt(low, high)
            low += 1
            high -= 1
        }
        return result
    }
}
