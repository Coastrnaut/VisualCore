// LoopPeriod — feature R03-G02-04 (owner ruling 2026-12-03: reusable logic lives in VisualCore). The minimal period of
// a closed sample loop: a periodic path sampled over a whole cycle may run its loop several times (a harmonic sum
// whose frequencies share a factor), and a closed tube or polyline drawn through every lap welds into non-manifold
// edges. Drawing samples 0 … p − 1 shows every sample once.

/// The minimal period of a closed loop of samples.
public enum LoopPeriod {
    /// The smallest divisor p of `samples.count` with `samples[t] == samples[t mod p]` for every t; the count itself
    /// when no smaller divisor repeats, and 0 for an empty list.
    ///
    /// Exact (uses `==` only). Range: any count. Cost: O(count) per divisor tried, at most O(count · divisors).
    /// Deterministic.
    public static func minimal<Sample: Equatable>(_ samples: [Sample]) -> Int {
        let count: Int = samples.count
        if count == 0 { return 0 }
        var p: Int = 1
        while p < count {
            if count % p == 0 && repeats(samples, every: p) { return p }
            p += 1
        }
        return count
    }

    /// Whether every sample equals the one `p` places earlier (`p` ≥ 1). Cost: O(count). Deterministic.
    static func repeats<Sample: Equatable>(_ samples: [Sample], every p: Int) -> Bool {
        var t: Int = p
        while t < samples.count {
            if samples[t] != samples[t - p] { return false }
            t += 1
        }
        return true
    }
}
