// BoundedStacks — feature R03-G05-02 T-R03G0502-003 (FR-R03G0502-011; contract
// specs/r03-g05-02-deterministic-solver-proof-and-repl/contracts). Shared, game-free arithmetic on bounded stacks:
// every stack of at most `maxHeight` symbols drawn from an alphabet of `alphabet` symbols 0 … alphabet − 1, listed
// shorter first and, within one length, lexicographically with the bottom (index 0) symbol most significant; rank 0
// is the empty stack. The ranking turns a stack into one integer domain value for a product search, and the edit
// gives the fewest single pops and pushes between two stacks. Exact integer arithmetic with overflow checks; any
// count above 2⁶² is refused with nil. Standard library only (no Foundation).

/// Ranking and editing of bounded stacks: sequences (bottom first) of at most `maxHeight` symbols, each symbol in
/// 0 ..< `alphabet`.
///
/// The order lists the empty stack first (rank 0), then every stack of length 1, then every stack of length 2, and
/// so on up to `maxHeight`; within one length the stacks are in lexicographic order with index 0 (the bottom) most
/// significant. With alphabet k and height H there are 1 + k + k² + … + k^H stacks. Every member is pure and
/// deterministic. Preconditions: `alphabet` ≥ 1 and `maxHeight` ≥ 0 wherever they are parameters.
public enum BoundedStacks {
    /// The largest count these functions accept: 2⁶² = 4,611,686,018,427,387,904.
    private static let limit: Int = 1 << 62

    /// The number of stacks of height at most `maxHeight` over `alphabet` symbols:
    /// 1 + alphabet + … + alphabet^maxHeight.
    ///
    /// Range: `alphabet` ≥ 1 and `maxHeight` ≥ 0 (preconditions). Returns nil when the count, or any partial power or
    /// sum on the way, would exceed 2⁶²; otherwise a value in 1 … 2⁶² (maxHeight + 1 when `alphabet` is 1, and 1 when
    /// `maxHeight` is 0). Overflow-checked, exact and deterministic; cost O(maxHeight), no allocation.
    public static func count(alphabet: Int, maxHeight: Int) -> Int? {
        precondition(alphabet >= 1, "a stack alphabet has at least one symbol")
        precondition(maxHeight >= 0, "a stack height is not negative")
        var total: Int = 1
        var power: Int = 1
        for _ in 0..<maxHeight {
            let (nextPower, powerOverflow): (Int, Bool) = power.multipliedReportingOverflow(by: alphabet)
            if powerOverflow || nextPower > limit { return nil }
            power = nextPower
            let (nextTotal, totalOverflow): (Int, Bool) = total.addingReportingOverflow(power)
            if totalOverflow || nextTotal > limit { return nil }
            total = nextTotal
        }
        return total
    }

    /// The stack (bottom first) at `rank` in the order shorter first, then lexicographic from the bottom; rank 0 is
    /// the empty stack.
    ///
    /// Range: `alphabet` ≥ 1 and `maxHeight` ≥ 0 (preconditions); any `rank`. Returns nil when
    /// ``count(alphabet:maxHeight:)`` is nil or `rank` lies outside 0 ..< count; otherwise a stack of length
    /// 0 … maxHeight whose symbols lie in 0 ..< alphabet, and ``rank(of:alphabet:maxHeight:)`` of it is `rank`. Exact
    /// and deterministic; cost O(maxHeight) plus the returned array.
    public static func stack(at rank: Int, alphabet: Int, maxHeight: Int) -> [Int]? {
        guard let total = count(alphabet: alphabet, maxHeight: maxHeight), rank >= 0, rank < total else { return nil }
        // Every power and partial sum below is bounded by the count (≤ 2⁶²), so no operation overflows.
        var remaining: Int = rank
        var length: Int = 0
        var block: Int = 1
        while remaining >= block {
            remaining -= block
            length += 1
            block *= alphabet
        }
        var result: [Int] = Array(repeating: 0, count: length)
        var index: Int = length - 1
        while index >= 0 {
            result[index] = remaining % alphabet
            remaining /= alphabet
            index -= 1
        }
        return result
    }

    /// The rank of `stack` (bottom first) in the order shorter first, then lexicographic from the bottom.
    ///
    /// Range: `alphabet` ≥ 1 and `maxHeight` ≥ 0 (preconditions); any `stack`. Returns nil when `stack` is taller than
    /// `maxHeight`, holds a symbol outside 0 ..< alphabet, or ``count(alphabet:maxHeight:)`` is nil; otherwise a value
    /// in 0 ..< count, and ``stack(at:alphabet:maxHeight:)`` of it is `stack`. Exact and deterministic; cost
    /// O(maxHeight), no allocation.
    public static func rank(of stack: [Int], alphabet: Int, maxHeight: Int) -> Int? {
        guard count(alphabet: alphabet, maxHeight: maxHeight) != nil, stack.count <= maxHeight else { return nil }
        // The count fits 2⁶², so every offset and value below is smaller than it and no operation overflows.
        var offset: Int = 0
        var block: Int = 1
        for _ in 0..<stack.count {
            offset += block
            block *= alphabet
        }
        var value: Int = 0
        for symbol in stack {
            guard symbol >= 0, symbol < alphabet else { return nil }
            value = value * alphabet + symbol
        }
        return offset + value
    }

    /// The fewest single pops and pushes that turn `from` into `to` (both bottom first): pop down to the longest
    /// common bottom part, then push the rest of `to` bottom up.
    ///
    /// Range: any two stacks (symbols are compared, never range-checked). With c the length of the longest common
    /// bottom part, `pops` is from.count − c and `pushes` is to[c...] in order; both are empty exactly when the stacks
    /// are equal. No shorter sequence of pops and pushes exists, since a symbol below the first difference must be
    /// popped to change it. Deterministic; cost O(|from| + |to|).
    public static func edit(from: [Int], to: [Int]) -> (pops: Int, pushes: [Int]) {
        var common: Int = 0
        let shorter: Int = min(from.count, to.count)
        while common < shorter, from[common] == to[common] { common += 1 }
        return (pops: from.count - common, pushes: Array(to[common...]))
    }

    /// The number of single pops and pushes of ``edit(from:to:)``: pops + pushes.count.
    ///
    /// Range: any two stacks; the result lies in 0 … |from| + |to|, is 0 exactly when the stacks are equal, and is
    /// symmetric in `from` and `to`. Deterministic; cost O(|from| + |to|), no allocation.
    public static func distance(from: [Int], to: [Int]) -> Int {
        var common: Int = 0
        let shorter: Int = min(from.count, to.count)
        while common < shorter, from[common] == to[common] { common += 1 }
        return (from.count - common) + (to.count - common)
    }
}
