// CyclicProfile+Descent — feature R03-G14-01 T-R03G1401-005 (contract
// specs/r03-g14-01-domain-rules-normalized-action-cont/contracts/surface-sonata-core.md; research S2). The steepest
// strict descent of a marker on a closed integer profile (a bead rolling on a ring of heights), shared and game-free
// (owner reuse ruling 2026-12-03). The walk compares neighbour heights directly instead of subtracting them, so no
// value of `Int` can overflow: both neighbours lower by the same amount is the same as both neighbours equal and
// lower, and the larger drop is the lower neighbour. Exact integer arithmetic only; standard library only.

/// The steepest strict descent of a marker on a closed integer profile, as computed by
/// ``CyclicProfile/descent(_:from:)``.
///
/// `path` starts with the start index and lists every index moved to, each strictly lower than the one before; it is
/// never empty and has at most as many entries as the profile has values. Pure value; deterministic.
public struct CyclicDescent: Sendable, Hashable {
    /// The start first, then every index moved to, each in 0 ..< values.count and strictly lower in value than the
    /// one before. Never empty.
    public let path: [Int]
    /// True when the marker stopped because both neighbours are lower by the same amount (it balances on a ridge);
    /// false when it came to rest with neither neighbour strictly lower.
    public let teeters: Bool

    /// The index where the marker stopped: the last entry of ``path``. Cost O(1).
    public var rest: Int { path[path.count - 1] }

    /// A descent with the given path (non-empty, a precondition) and stop kind; made only by
    /// ``CyclicProfile/descent(_:from:)``.
    init(path: [Int], teeters: Bool) {
        precondition(!path.isEmpty, "a descent path holds at least its start")
        self.path = path
        self.teeters = teeters
    }
}

extension CyclicProfile {
    /// From `start`, move to the strictly lower neighbour (index ± 1, wrapped), or to the lower of two lower
    /// neighbours; stop at rest when neither neighbour is strictly lower, or teetering when both are lower by the
    /// same amount. nil for fewer than 3 values or a start outside 0 ..< values.count. Each step strictly lowers the
    /// value, so the path has at most values.count entries. Deterministic; cost O(values.count).
    ///
    /// Range: any `Int` values (heights are compared, never subtracted, so no overflow is possible). The neighbours of
    /// index 0 are the last index and 1; those of the last index are the one before and 0. One neighbour lower and the
    /// other equal or higher moves to the lower one. The result's path starts at `start`; ``CyclicDescent/rest`` is
    /// its last entry. One path array, no other allocation.
    public static func descent(_ values: [Int], from start: Int) -> CyclicDescent? {
        let count: Int = values.count
        guard count >= 3, start >= 0, start < count else { return nil }
        var path: [Int] = [start]
        var position: Int = start
        while true {
            let here: Int = values[position]
            let leftIndex: Int = RingTurns.wrapped(position - 1, count: count)
            let rightIndex: Int = RingTurns.wrapped(position + 1, count: count)
            let left: Int = values[leftIndex]
            let right: Int = values[rightIndex]
            let leftLower: Bool = left < here
            let rightLower: Bool = right < here
            if !leftLower && !rightLower { return CyclicDescent(path: path, teeters: false) }
            if leftLower && rightLower && left == right { return CyclicDescent(path: path, teeters: true) }
            let goesLeft: Bool = leftLower && (!rightLower || left < right)
            position = goesLeft ? leftIndex : rightIndex
            path.append(position)
        }
    }
}
