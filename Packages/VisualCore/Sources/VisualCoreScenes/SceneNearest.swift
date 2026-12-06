// SceneNearest — feature R03-G07-06 T-R03G0706-004 (agent A) (research D8, lift L2; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The nearest of n
// candidates with ties to the lower index, lifted from Color Alchemy Spires' `slot(atWorldX:kinds:)` (1-D, absolute
// distance), Gradient Locksmith's `pin(nearest:level:)` (3-D, squared distance) and Prism Symphony's
// `occurrence(prism:near:level:)` (3-D, Euclidean length) so Bessel Fountain's crown, slab and ring splits do not
// copy it. Every form scans in index order and keeps a candidate only when its distance is strictly below the best so
// far, which is the earlier copies' loop; a non-finite query gives nil and a non-finite entry is skipped (its index is
// never returned, the others keep theirs). Pure Double arithmetic; no clock, no randomness, no UIKit.
import VisualCoreMath

/// The nearest of n candidates, ties to the lower index (see the file header).
///
/// Range: any input. Cost: O(n) per call. Deterministic: pure functions of their arguments.
public enum SceneNearest {
    /// The index i minimising |values[i] − value|, ties to the lower index.
    ///
    /// Non-finite entries are skipped. With finite entries this is Color Alchemy Spires' `slot(atWorldX:kinds:)` rule
    /// over its slot centres (which answers 0 where this answers nil).
    ///
    /// Range: nil for an empty list, a list without a finite entry or a non-finite `value`; otherwise an index of
    /// `values`. Cost: O(n). Deterministic.
    public static func index(of value: Double, among values: [Double]) -> Int? {
        guard value.isFinite else { return nil }
        var best: (index: Int, distance: Double)? = nil
        for (index, entry) in values.enumerated() where entry.isFinite {
            let distance: Double = abs(value - entry)
            if let current = best, distance >= current.distance { continue }
            best = (index, distance)
        }
        return best?.index
    }

    /// The index i minimising the squared distance |points[i] − point|², ties to the lower index.
    ///
    /// The squared distance is o.x · o.x + o.y · o.y + o.z · o.z with o = points[i] − point, Gradient Locksmith's
    /// `pin(nearest:level:)` sum. Non-finite entries are skipped (a caller whose candidate is missing passes a
    /// non-finite point in its place so the other indices keep theirs).
    ///
    /// Range: nil for an empty list, a list without a finite entry or a non-finite `point`; otherwise an index of
    /// `points`. Cost: O(n). Deterministic.
    public static func index(of point: Vec3, among points: [Vec3]) -> Int? {
        guard point.isFinite else { return nil }
        var best: (index: Int, distance: Double)? = nil
        for (index, entry) in points.enumerated() where entry.isFinite {
            let offset: Vec3 = entry - point
            let distance: Double = offset.x * offset.x + offset.y * offset.y + offset.z * offset.z
            if let current = best, distance >= current.distance { continue }
            best = (index, distance)
        }
        return best?.index
    }

    /// The index of the span holding `value` (distance 0), else of the span whose nearer end is nearest; ties (two
    /// spans holding `value`, or equal distances) to the lower index.
    ///
    /// The distance to a span lo … hi is lo − value below it, value − hi above it and 0 within it (both ends count as
    /// within). Infinite ends are allowed (−∞ … hi holds every value up to hi).
    ///
    /// Range: nil for an empty list or a non-finite `value`; otherwise an index of `spans`. Cost: O(n).
    /// Deterministic.
    public static func index(of value: Double, spans: [ClosedRange<Double>]) -> Int? {
        guard value.isFinite else { return nil }
        var best: (index: Int, distance: Double)? = nil
        for (index, span) in spans.enumerated() {
            let distance: Double
            if value < span.lowerBound {
                distance = span.lowerBound - value
            } else if value > span.upperBound {
                distance = value - span.upperBound
            } else {
                distance = 0
            }
            if let current = best, distance >= current.distance { continue }
            best = (index, distance)
        }
        return best?.index
    }

    /// The distance of `point` from the world y axis: √(x² + z²), computed as (x · x + z · z).squareRoot().
    ///
    /// Range: ≥ 0 for a finite point; NaN or +∞ for a non-finite one. Cost: O(1). Deterministic.
    public static func radial(_ point: Vec3) -> Double {
        (point.x * point.x + point.z * point.z).squareRoot()
    }
}
