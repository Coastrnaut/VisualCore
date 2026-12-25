// MinimumSpan.swift — feature R03-G10-04 T-R03G1004-004 (research D0, copy check 1; owner ruling 2026-12-03: reusable
// logic lives in VisualCore). An interval widened about its middle to a minimum length, lifted from Polar Waveglass's
// gate posts and shard bands (R03-G09-04), which Standing Wave Garden's sockets and thorn bands need as well.

import Foundation

/// Widens a closed interval about its middle so that it is never shorter than a given length.
public enum MinimumSpan {
    /// The interval `low` … `high` widened about its middle to at least `minimumLength`.
    ///
    /// The pair is swapped when `low` > `high`; a negative `minimumLength` counts as 0. With c = (low + high) ÷ 2 and
    /// h = max((high − low) ÷ 2, minimumLength ÷ 2) the result is (c − h) … (c + h): an interval at least
    /// `minimumLength` long is returned unchanged in length, a shorter one keeps its middle and grows to
    /// `minimumLength`.
    ///
    /// Bit-identity with integer grids: when `low` and `high` are integers (magnitude below 2⁵²) divided by a power of
    /// two, as Polar Waveglass's lo ÷ 64 and hi ÷ 64, the sum, the difference and both halvings are exact, so c and h
    /// equal bit for bit the older expressions (lo + hi) ÷ 128 and max((hi − lo) ÷ 128, minimum ÷ 2); halving a
    /// literal (0.12 → 0.06, 0.06 → 0.03) is exact as well, so the halves equal the older literal constants.
    ///
    /// Range: `low`, `high` and `minimumLength` finite (any order of `low` and `high`); a non-finite input gives
    /// 0 … 0 instead of trapping. Cost: O(1). Deterministic: IEEE 754 arithmetic, equal inputs give bit-equal bounds.
    public static func widened(low: Double, high: Double, minimumLength: Double) -> ClosedRange<Double> {
        guard low.isFinite, high.isFinite, minimumLength.isFinite else { return 0...0 }
        let a: Double = low <= high ? low : high
        let b: Double = low <= high ? high : low
        let minimum: Double = max(minimumLength, 0)
        let centre: Double = (a + b) / 2
        let half: Double = max((b - a) / 2, minimum / 2)
        let lower: Double = centre - half
        let upper: Double = centre + half
        guard lower <= upper else { return centre...centre }
        return lower...upper
    }
}
