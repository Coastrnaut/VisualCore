// CyclicOrder — feature R03-G11-01 T-R03G1101-005 (contract
// specs/r03-g11-01-domain-rules-normalized-action-cont/contracts/sinewave-sculptor-core.md, section
// "VisualCoreMath.CyclicOrder"; research S2).
// The in-order match of k ordered targets on a cycle of n samples by distinct samples, from any start. For each start
// the walk visits each sample once and takes the earliest sample that meets the current target; greedy earliest
// matching is optimal for a subsequence match, so a start succeeds exactly when the greedy walk does. Shared and
// game-free (owner reuse ruling 2026-12-03). Integer indices only, no floating point; standard library only (no
// Foundation).

/// The result of ``CyclicOrder/match(count:targets:meets:)``.
///
/// A plain value; equal inputs give equal results on every runtime.
public struct CyclicOrderMatch: Sendable, Hashable {
    /// The first start, in sample order 0 … count − 1, from which every target is met in order; nil when none is.
    public let start: Int?
    /// The samples used by that start, one per target in target order, each in 0 ..< count and all distinct; empty
    /// when `start` is nil.
    public let samples: [Int]
    /// The most targets any start meets in order, in 0 … targets (equal to the target count when `start` is set).
    public let best: Int

    /// A match from its fields, stored as given (no validation). Cost: O(samples.count) to copy. Deterministic.
    public init(start: Int?, samples: [Int], best: Int) {
        self.start = start
        self.samples = samples
        self.best = best
    }
}

/// The in-order match of ordered targets on a cycle of samples.
///
/// Pure and deterministic: the result depends only on the arguments and the answers of `meets`.
public enum CyclicOrder {
    /// The in-order match of `targets` ordered targets on a cycle of `count` samples by distinct samples: for each
    /// start s in 0 ..< count, in order, sample (s + t) mod count for t in 0 ..< count meets the current target when
    /// `meets(sample, target)` holds, and then the next target is sought (greedy earliest matching per start). The
    /// first start that meets every target is returned with the samples it used and best = targets; otherwise start
    /// is nil, samples are empty and best is the most targets any start met.
    ///
    /// Range: with targets = 0 and count ≥ 1 the result is start 0, no samples, best 0. When count < 1 or
    /// targets < 0 the result is start nil, no samples, best 0, and `meets` is never called. With targets > count no
    /// start can succeed. `meets` is called only with a sample in 0 ..< count and a target in 0 ..< targets.
    /// Cost: at most count² calls of `meets` and one array of at most `targets` entries. Deterministic when `meets`
    /// is.
    public static func match(count: Int, targets: Int, meets: (_ sample: Int, _ target: Int) -> Bool)
        -> CyclicOrderMatch {
        guard count >= 1, targets >= 0 else { return CyclicOrderMatch(start: nil, samples: [], best: 0) }
        if targets == 0 { return CyclicOrderMatch(start: 0, samples: [], best: 0) }
        var best: Int = 0
        var used: [Int] = []
        used.reserveCapacity(min(targets, count))
        for start in 0..<count {
            used.removeAll(keepingCapacity: true)
            var offset: Int = 0
            while offset < count && used.count < targets {
                // (start + offset) mod count without forming a sum that could exceed Int.max.
                let sample: Int = offset < count - start ? start + offset : offset - (count - start)
                if meets(sample, used.count) { used.append(sample) }
                offset += 1
            }
            if used.count == targets { return CyclicOrderMatch(start: start, samples: used, best: targets) }
            best = max(best, used.count)
        }
        return CyclicOrderMatch(start: nil, samples: [], best: best)
    }
}
