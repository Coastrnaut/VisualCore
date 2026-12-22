// IntervalModes — feature R03-G10-01 T-R03G1001-004 (contract
// specs/r03-g10-01-domain-rules-normalized-action-cont/contracts/standing-wave-garden-core.md, section
// "VisualCoreMath.IntervalModes"; spec decision 2, FR-R03G1001-004).
// Integer standing-wave modes on an interval of whole cells: a scaled sine table over one full turn, read as the
// shared cosine table of CyclicProfile a quarter turn later, the rounded table index of sin(π · mode · position /
// length), and the table sample at that index. Shared and game-free (owner reuse ruling 2026-12-03): the table comes
// from CyclicProfile.cosineTable(steps:scale:), the rounding from GridPoint.roundedQuotient. Exact integer arithmetic
// only, no floating point; standard library only (no Foundation).

/// Integer helpers for standing-wave modes on an interval: mode m on an interval of `length` cells has the shape
/// sin(π · m · position / length), which is zero at both ends.
///
/// Every member is pure and deterministic, with no floating point: the same input gives the same bits on every
/// runtime.
public enum IntervalModes {
    /// The largest half-turn step count, 32,768 (a full turn of 65,536 steps, one per `HarmonicKernel` phase unit).
    private static let maxHalfTurnSteps: Int = 32_768

    /// The scaled sine table over one full turn: the 2 · halfTurnSteps entries round-half-even(scale · sin(π · k /
    /// halfTurnSteps)), k = 0 ..< 2 · halfTurnSteps, taken as entry (k − halfTurnSteps / 2) mod (2 · halfTurnSteps) of
    /// ``CyclicProfile/cosineTable(steps:scale:)`` at 2 · halfTurnSteps steps.
    ///
    /// Range: `halfTurnSteps` even, 2 … 32,768, and `scale` 1 … 2²⁰; nil outside either range. Each entry lies in
    /// −scale … scale with the accuracy of the cosine table; entry 0 and entry halfTurnSteps are 0, entry
    /// halfTurnSteps / 2 is `scale`. The half-turn shift is exact (entry k + halfTurnSteps is −entry k). Exact and
    /// deterministic; cost O(halfTurnSteps) CORDIC evaluations and two arrays of 2 · halfTurnSteps entries.
    public static func sineTable(halfTurnSteps: Int, scale: Int) -> [Int]? {
        guard halfTurnSteps >= 2, halfTurnSteps <= maxHalfTurnSteps, halfTurnSteps % 2 == 0 else { return nil }
        let count: Int = 2 * halfTurnSteps
        guard let cosine: [Int] = CyclicProfile.cosineTable(steps: count, scale: scale) else { return nil }
        let quarter: Int = halfTurnSteps / 2
        var table: [Int] = []
        table.reserveCapacity(count)
        for k in 0..<count {
            table.append(cosine[(k - quarter + count) % count])
        }
        return table
    }

    /// The index of sin(π · mode · position / length) in a table of ``sineTable(halfTurnSteps:scale:)``:
    /// round-half-away-from-zero(halfTurnSteps · mode · position / length), computed with
    /// ``GridPoint/roundedQuotient(_:_:)``. The index is not reduced; take it modulo 2 · halfTurnSteps to read a table.
    ///
    /// Range: `length` ≥ 1, `mode` ≥ 0, 0 ≤ `position` ≤ `length` and `halfTurnSteps` ≥ 1; nil outside, and nil when
    /// the product halfTurnSteps · mode · position overflows `Int` (checked with overflow-reporting multiplication).
    /// The result is in 0 … halfTurnSteps · mode; position 0 gives 0 and position `length` gives halfTurnSteps · mode
    /// exactly. Exact and deterministic; cost O(1), two multiplications and one division, no allocation.
    public static func phaseIndex(mode: Int, position: Int, length: Int, halfTurnSteps: Int) -> Int? {
        guard length >= 1, mode >= 0, position >= 0, position <= length, halfTurnSteps >= 1 else { return nil }
        let first: (partialValue: Int, overflow: Bool) = halfTurnSteps.multipliedReportingOverflow(by: mode)
        guard !first.overflow else { return nil }
        let second: (partialValue: Int, overflow: Bool) = first.partialValue.multipliedReportingOverflow(by: position)
        guard !second.overflow else { return nil }
        let rounded: Int64 = GridPoint.roundedQuotient(Int64(second.partialValue), Int64(length))
        return Int(rounded)
    }

    /// The table value of mode `mode` at `position` on an interval of `length` cells:
    /// table[phaseIndex(mode:position:length:halfTurnSteps: table.count / 2) mod table.count].
    ///
    /// Range: `table` of even, non-zero size (normally from ``sineTable(halfTurnSteps:scale:)``) and the ranges of
    /// ``phaseIndex(mode:position:length:halfTurnSteps:)``; nil when the table is empty or of odd size or the index is
    /// nil. With a sine table the value is 0 at position 0 and at position `length`. Exact and deterministic; cost
    /// O(1), no allocation.
    public static func sample(_ table: [Int], mode: Int, position: Int, length: Int) -> Int? {
        let count: Int = table.count
        guard count > 0, count % 2 == 0 else { return nil }
        guard let index: Int = phaseIndex(mode: mode, position: position, length: length, halfTurnSteps: count / 2)
        else { return nil }
        return table[index % count]
    }
}
