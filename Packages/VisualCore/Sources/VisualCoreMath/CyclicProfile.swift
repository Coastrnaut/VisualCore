// CyclicProfile — feature R03-G09-01 T-R03G0901-004 (contract
// specs/r03-g09-01-domain-rules-normalized-action-cont/contracts/polar-waveglass-core.md; research W1; analyze A2, A3).
// Integer arithmetic on cyclic profiles (a list of values read around a ring of positions): a scaled cosine table
// derived from HarmonicKernel.sinCos(phase:), the strict cyclic crests of a profile, the value span swept by one
// segment between neighbouring positions, and whether two closed ranges meet. Shared and game-free (owner reuse
// ruling 2026-12-03). Table entries are round-half-even(scale · c / 2³⁰) of the Q30 cosine c at phase
// round-half-up(m · 65,536 / steps); the product scale · c stays below 2²⁰ · 2³⁰ = 2⁵⁰ in magnitude, so it fits Int64
// (analyze A3). Exact integer arithmetic only, no floating point; standard library only (no Foundation).

/// Integer helpers for cyclic profiles: values at positions 0 … count − 1 of a ring, where the last position is
/// followed by position 0.
///
/// Every member is pure and deterministic, with no floating point: the same input gives the same bits on every
/// runtime.
public enum CyclicProfile {
    /// The largest number of table steps, 65,536 (one per phase unit of `HarmonicKernel`).
    private static let maxSteps: Int = 65_536
    /// The largest table scale, 2²⁰, which keeps scale · 2³⁰ below 2⁵¹ so the product fits `Int64`.
    private static let maxScale: Int = 1 << 20

    /// The cosine table of `steps` entries at the given `scale`: entry m (m in 0 ..< steps) is
    /// round-half-even(scale · c / 2³⁰), where c is the Q30 cosine of ``HarmonicKernel/sinCos(phase:)`` at phase
    /// round(m · 65,536 / steps), the phase rounded half up (exact whenever `steps` divides 65,536).
    ///
    /// Range: `steps` 1 … 65,536 and `scale` 1 … 2²⁰; nil outside either range. Each entry lies in −scale … scale
    /// and within 1/2 + scale · 2⁻²⁶ of scale · cos(2π · phase / 65,536); the quarter turns are exact (entry 0 is
    /// `scale`). At an exact tie of the true value the CORDIC error (``HarmonicKernel/sinCosBound``) may decide the
    /// side. Exact and deterministic; cost O(steps) CORDIC evaluations and one array of `steps` entries.
    public static func cosineTable(steps: Int, scale: Int) -> [Int]? {
        guard steps >= 1, steps <= maxSteps, scale >= 1, scale <= maxScale else { return nil }
        let units: Int64 = 65_536
        let count: Int64 = Int64(steps)
        let wide: Int64 = Int64(scale)
        let mask: Int64 = HarmonicKernel.one - 1
        let half: Int64 = HarmonicKernel.one >> 1
        var table: [Int] = []
        table.reserveCapacity(steps)
        for m in 0..<count {
            let phase: Int64 = (2 * m * units + count) / (2 * count)
            let product: Int64 = wide * HarmonicKernel.sinCos(phase: phase).cos
            var quotient: Int64 = product >> 30
            let remainder: Int64 = product & mask
            if remainder > half || (remainder == half && quotient & 1 == 1) { quotient += 1 }
            table.append(Int(quotient))
        }
        return table
    }

    /// The crests of a cyclic profile: the indices i with values[i] > values[i − 1] and values[i] > values[i + 1],
    /// both neighbours taken modulo the count (index 0 compares with the last index and the last with index 0).
    ///
    /// Range: any list; fewer than 3 values give []. A plateau (equal neighbours) has no crest. The result is strictly
    /// ascending and lies in 0 ..< count. Exact and deterministic; cost O(count) and one result array.
    public static func crests(_ values: [Int]) -> [Int] {
        let count: Int = values.count
        guard count >= 3 else { return [] }
        var result: [Int] = []
        for index in 0..<count {
            let previous: Int = values[index == 0 ? count - 1 : index - 1]
            let next: Int = values[index == count - 1 ? 0 : index + 1]
            if values[index] > previous && values[index] > next { result.append(index) }
        }
        return result
    }

    /// The span swept by `segment`: min … max of values[segment] and values[(segment + 1) mod count], so the last
    /// segment runs from the last value back to values[0].
    ///
    /// Range: nil for an empty list or a `segment` outside 0 ..< count; a single value gives that value's one-point
    /// range. Exact and deterministic; cost O(1), no allocation.
    public static func sweep(_ values: [Int], segment: Int) -> ClosedRange<Int>? {
        let count: Int = values.count
        guard count > 0, segment >= 0, segment < count else { return nil }
        let first: Int = values[segment]
        let second: Int = values[segment == count - 1 ? 0 : segment + 1]
        return min(first, second)...max(first, second)
    }

    /// Whether the closed ranges `a` and `b` share at least one value (touching ends count).
    ///
    /// Range: any two closed ranges; symmetric in `a` and `b`. True exactly when a.lowerBound ≤ b.upperBound and
    /// b.lowerBound ≤ a.upperBound. Exact and deterministic; cost O(1), no allocation.
    public static func meets(_ a: ClosedRange<Int>, _ b: ClosedRange<Int>) -> Bool {
        a.lowerBound <= b.upperBound && b.lowerBound <= a.upperBound
    }
}
