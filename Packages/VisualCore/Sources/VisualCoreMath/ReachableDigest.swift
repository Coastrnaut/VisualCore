// ReachableDigest — feature R03-G07-01 T-R03G0701-022 (convergence; owner reuse ruling 2026-12-03). The bounded
// breadth-first digest walk that Gradient Locksmith, Color Alchemy Spires and Bessel Fountain each wrote by hand:
// every board reachable from a start, visited once in breadth-first order with successors in the caller's order, one
// text line per board, hashed with `StableHash`; nil as soon as more boards are reached than the limit. Game-free and
// pure; standard library only.

/// The SHA-256 of the canonical lines of every board reachable from a start, walked breadth-first under a board
/// limit: the judgement digest of the round-three puzzle kernels.
///
/// Deterministic: the same start, limit and closures give the same digest in every process and on every platform,
/// provided both closures are deterministic.
public enum ReachableDigest {
    /// `StableHash.sha256Hex` (64 lower-case hexadecimal digits) of the UTF-8 concatenation of `line(board)` for every
    /// board reachable from `start` by `successors`, in breadth-first order: `start` first, then each board's
    /// successors in the order `successors` lists them, each new board once (compared with `==` and hashing). Nil as
    /// soon as more than `limit` boards have been reached (the start counts as one), so the walk never visits more
    /// than `limit` + 1 boards; a `limit` below 1 always gives nil. `line` should end each line with LF; nothing is
    /// added between lines.
    ///
    /// Cost: O(boards · (successors + line)) time and O(boards) memory, boards ≤ `limit` + 1. Neither closure escapes.
    ///
    /// - Parameters:
    ///   - start: The first board.
    ///   - limit: The largest number of distinct boards that still gives a digest.
    ///   - line: The canonical text of one board.
    ///   - successors: The boards one move away, in move order (repeats and already-seen boards are skipped).
    /// - Returns: The digest, or nil when more than `limit` boards are reachable.
    public static func sha256<Board: Hashable>(from start: Board, limit: Int, line: (Board) -> String,
                                               successors: (Board) -> [Board]) -> String? {
        guard limit >= 1 else { return nil }
        var seen: Set<Board> = [start]
        var queue: [Board] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let board: Board = queue[head]
            head += 1
            text += line(board)
            for next in successors(board) {
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}
