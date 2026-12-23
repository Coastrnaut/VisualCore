// BodyContact — feature R03-G19-01 T-R03G1901-004 (FR-R03G1901-005; research S1, contract
// specs/r03-g19-01-domain-rules-normalized-action-cont/contracts/pendulum-timeglass-core.md §VisualCoreMath). The first
// contact among bodies on integer positions: two bodies on one position, or two bodies that exchanged positions
// between two ticks. Pendulum Timeglass judges its bobs with it and Time-Lock Labyrinth (R03-G20) would copy it (owner
// reuse ruling 2026-12-03). Game-free; exact integer comparison only; standard library only (no Foundation).

/// A contact between two bodies: ``first`` < ``second`` normally (as ``first(previous:current:)`` returns them), and
/// ``swapped`` tells whether they exchanged positions (true) or share one (false).
///
/// Encodes as {"first": …, "second": …, "swapped": …}. Value type; exact and deterministic.
public struct BodyContact: Sendable, Hashable, Codable {
    /// The lower body index.
    public let first: Int
    /// The higher body index.
    public let second: Int
    /// True: the two bodies exchanged positions between the previous and the current tick; false: they share one
    /// position at the current tick.
    public let swapped: Bool

    /// A contact between bodies `first` and `second`. Stores the values as given (no check). Cost O(1).
    public init(first: Int, second: Int, swapped: Bool) {
        self.first = first
        self.second = second
        self.swapped = swapped
    }

    /// The first contact among bodies on integer positions, pairs (i, j) with i < j in order (0, 1), (0, 2), …,
    /// (0, n − 1), (1, 2), …: for each pair first the shared-position test current[i] == current[j] (swapped false),
    /// then, only when `previous` is given with the same count as `current`, the swap test previous[i] == current[j]
    /// and previous[j] == current[i] (swapped true). Nil when no pair touches.
    ///
    /// Range: any lists; an empty or one-body `current` gives nil; a `previous` of another count is ignored (no swap
    /// test), never a trap. Exact and deterministic; cost O(n²) comparisons for n bodies, no allocation.
    public static func first(previous: [Int]?, current: [Int]) -> BodyContact? {
        let count: Int = current.count
        guard count >= 2 else { return nil }
        let before: [Int]? = previous.flatMap { $0.count == count ? $0 : nil }
        for i in 0..<(count - 1) {
            for j in (i + 1)..<count {
                if current[i] == current[j] { return BodyContact(first: i, second: j, swapped: false) }
                if let before, before[i] == current[j], before[j] == current[i] {
                    return BodyContact(first: i, second: j, swapped: true)
                }
            }
        }
        return nil
    }
}
