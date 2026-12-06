// DrumModes — feature R03-G07-01 T-R03G0701-004 (FR-R03G0701-004, 012; contract
// specs/r03-g07-01-domain-rules-normalized-action-cont/contracts/bessel-fountain-core.md). The radial modes of a
// circular membrane fixed at its rim, as a pinned integer table, shared and game-free (owner reuse ruling 2026-12-03):
// for R + 1 rings 0 … R (R one of 8, 12, 16) and mode n in 1 … 5, D_R(n, k) = round(1,024 · J₀(j₀,ₙ · k / R)),
// rounded half away from zero, where j₀,ₙ is the n-th positive zero of the Bessel function J₀. The 195 integers are
// literals checked by DrumModesTests against a power series of J₀; nothing is computed with Bessel, sine or cosine at
// run time. Exact integer arithmetic only; standard library only (no Foundation). Pure, deterministic.

/// One radial drum mode with a signed amplitude level, a term of ``DrumModes/profile(rings:terms:)``.
///
/// Range: any `Int` values are stored; ``DrumModes`` accepts a mode in ``DrumModes/modeRange`` (1 … 5) and refuses
/// any other. A positive level lifts the centre, a negative level (the same mode in opposite phase) sinks it.
/// Deterministic value type; cost O(1).
public struct DrumTerm: Sendable, Hashable, Codable {
    /// The mode n, 1 … 5 where used (checked by ``DrumModes``).
    public let mode: Int
    /// The signed amplitude level in table units; the term contributes level · D_R(mode, k) at ring k.
    public let level: Int

    /// A term with the given mode and level, stored as given (no check). Deterministic; cost O(1).
    public init(mode: Int, level: Int) {
        self.mode = mode
        self.level = level
    }
}

/// The pinned table of radial drum modes D_R(n, k) for R in ``ringCounts`` and n in ``modeRange``, and the profiles
/// summed from it.
///
/// Every row starts at ``scale`` (k = 0, the centre) and ends at 0 (k = R, the fixed rim). Every query is a table
/// lookup or exact integer arithmetic, identical on every platform. Pure and deterministic.
public enum DrumModes {
    /// The supported ring counts R: 8, 12 and 16 (a basin has rings 0 … R). Cost O(1).
    public static let ringCounts: [Int] = [8, 12, 16]

    /// The supported modes n: 1 … 5. Cost O(1).
    public static let modeRange: ClosedRange<Int> = 1...5

    /// The table's unit, D_R(n, 0) for every R and n: 1,024. Cost O(1).
    public static let scale: Int = 1_024

    /// The first five positive zeros j₀,₁ … j₀,₅ of J₀, in mode order. They give a renderer the drum's own frequencies
    /// (proportional to j₀,ₙ); the integer table never reads them at run time. Constants; cost O(1).
    public static let zeros: [Double] = [
        2.404825557695773, 5.520078110286311, 8.653727912911013, 11.79153443901428, 14.93091770848779
    ]

    /// The rows of the table: index (position of R in ``ringCounts``) · 5 + (n − 1), each of length R + 1.
    static let table: [[Int]] = [
        // R = 8: modes 1 … 5, rings 0 … 8.
        [1024, 1001, 934, 826, 686, 522, 346, 168, 0],
        [1024, 906, 592, 188, -172, -382, -393, -237, 0],
        [1024, 746, 134, -340, -365, -39, 265, 262, 0],
        [1024, 539, -248, -346, 124, 289, -52, -253, 0],
        [1024, 309, -410, 27, 277, -168, -137, 216, 0],
        // R = 12: modes 1 … 5, rings 0 … 12.
        [1024, 1014, 983, 934, 866, 783, 686, 579, 464, 346, 227, 110, 0],
        [1024, 971, 819, 592, 324, 57, -172, -333, -408, -393, -303, -162, 0],
        [1024, 895, 557, 134, -224, -402, -365, -166, 84, 265, 301, 192, 0],
        [1024, 791, 250, -248, -410, -211, 124, 304, 208, -52, -240, -207, 0],
        [1024, 664, -44, -410, -190, 212, 277, -16, -250, -137, 140, 209, 0],
        // R = 16: modes 1 … 5, rings 0 … 16.
        [1024, 1018, 1001, 973, 934, 884, 826, 760, 686, 606, 522, 435, 346, 257, 168, 82, 0],
        [1024, 994, 906, 768, 592, 393, 188, -5, -172, -301, -382, -412, -393, -332, -237, -122, 0],
        [1024, 950, 746, 453, 134, -148, -340, -412, -365, -225, -39, 140, 265, 307, 262, 148, 0],
        [1024, 890, 539, 107, -248, -408, -346, -127, 124, 285, 289, 149, -52, -211, -253, -165, 0],
        [1024, 813, 309, -189, -410, -285, 27, 271, 277, 71, -168, -255, -137, 78, 216, 175, 0]
    ]

    /// The table row index of ring count `rings` and `mode`, or nil when either is unknown. Cost O(1).
    private static func rowIndex(rings: Int, mode: Int) -> Int? {
        guard modeRange.contains(mode) else { return nil }
        for position in 0 ..< ringCounts.count where ringCounts[position] == rings {
            return position * modeRange.count + (mode - modeRange.lowerBound)
        }
        return nil
    }

    /// The shape D_R(mode, 0 … R) of `mode` on a basin of `rings` = R rings: R + 1 integers in −1,024 … 1,024, the
    /// first ``scale`` and the last 0. Nil when `rings` is not in ``ringCounts`` or `mode` not in ``modeRange``.
    ///
    /// Deterministic table lookup; cost O(R) (the copy).
    public static func shape(rings: Int, mode: Int) -> [Int]? {
        guard let index: Int = rowIndex(rings: rings, mode: mode) else { return nil }
        return table[index]
    }

    /// The profile h(0 … R) = Σ level · D_R(mode, k) over `terms` on a basin of `rings` = R rings, R + 1 integers
    /// (all 0 for no terms). Nil when `rings` is not in ``ringCounts`` or any term's mode is not in ``modeRange``.
    ///
    /// Callers keep Σ |level| below `Int.max` / 1,024, so no sum overflows. Exact integer arithmetic, independent of
    /// the order of `terms`; deterministic; cost O(R · terms.count).
    public static func profile(rings: Int, terms: [DrumTerm]) -> [Int]? {
        guard ringCounts.contains(rings) else { return nil }
        var heights: [Int] = [Int](repeating: 0, count: rings + 1)
        for term in terms {
            guard let index: Int = rowIndex(rings: rings, mode: term.mode) else { return nil }
            let row: [Int] = table[index]
            for ring in 0 ... rings { heights[ring] += term.level * row[ring] }
        }
        return heights
    }

    /// |D_R(mode, ring)|, the largest height `mode` reaches at `ring` per unit level, in 0 … 1,024. Nil when `rings`
    /// is not in ``ringCounts``, `mode` not in ``modeRange`` or `ring` outside 0 … R.
    ///
    /// Deterministic table lookup; cost O(1).
    public static func peak(rings: Int, mode: Int, ring: Int) -> Int? {
        guard ring >= 0, ring <= rings, let index: Int = rowIndex(rings: rings, mode: mode) else { return nil }
        let value: Int = table[index][ring]
        return value < 0 ? -value : value
    }
}
