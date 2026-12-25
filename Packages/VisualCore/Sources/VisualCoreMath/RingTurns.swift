// RingTurns — feature R03-G04-02 T-R03G0402-003 (FR-R03G0402-011; second-pass clarification Q4; contract
// specs/r03-g04-02-deterministic-solver-proof-and-repl/contracts/harmonic-archipelago-solver.md). The ring arithmetic
// that Harmonic Helix, Ripple Clockwork and Prism Symphony each wrote in their solvers, shared and game-free (owner
// reuse ruling 2026-12-03): on a ring of `count` positions, the circular distance min(d, count − d) for
// d = (to − from) mod count with a non-negative remainder, and the shorter-way plan of single ±1 turns, + on an exact
// half and (+1, 0) when nothing moves. Exact integer arithmetic only; standard library only (no Foundation).
//
// R03-G09-08 T-R03G0908-004 (lift L1, specs/r03-g09-08-persistence-privacy-and-offline-pai/research.md D1):
// ``holds(moves:sizes:distances:)``, the walk-parity rule that Phase Prism's restore check wrote privately and Polar
// Waveglass's would copy — whether a product of independent rings is reached by an exact-length walk of ±1 turns.

/// Shortest-way arithmetic on a ring of `count` positions 0 … count − 1, where a ±1 turn wraps modulo `count`.
///
/// Positions may be any `Int` (taken modulo `count`, with a non-negative remainder); `count` ≥ 1 is a precondition.
/// Every member is pure and deterministic, with no allocation. Cost: O(1).
public enum RingTurns {
    /// The circular distance from `from` to `to` on a ring of `count` positions: min(d, count − d), where
    /// d = ((to − from) mod count + count) mod count lies in 0 … count − 1.
    ///
    /// Range: `count` ≥ 1 (a precondition); any `from` and `to` whose difference fits an `Int` (a larger difference
    /// traps, as the integer subtraction does). The result lies in 0 … count / 2 (rounded down); it is 0 exactly when
    /// `from` and `to` agree modulo `count`, and always 0 when `count` is 1. Symmetric in `from` and `to`. Exact and
    /// deterministic; cost O(1).
    public static func distance(from: Int, to: Int, count: Int) -> Int {
        precondition(count >= 1, "a ring has at least one position")
        let forward: Int = ((to - from) % count + count) % count
        return min(forward, count - forward)
    }

    /// The shorter-way plan of single turns from `from` to `to` on a ring of `count` positions: `count` turns of
    /// `delta` each, which together wrap `from` onto `to` modulo the ring size.
    ///
    /// With d = ((to − from) mod count + count) mod count, `delta` is +1 when d ≤ count − d (so a tie at exactly half
    /// the ring and d = 0 both give +1) and −1 otherwise; the returned `count` is min(d, count − d), equal to
    /// ``distance(from:to:count:)``. Hence d = 0 gives (+1, 0), a ring of 2 always turns +1 and a ring of 1 always
    /// gives (+1, 0).
    ///
    /// Range: `count` ≥ 1 (a precondition); any `from` and `to` whose difference fits an `Int`. `delta` is +1 or −1;
    /// the returned `count` lies in 0 … count / 2 (rounded down). Exact and deterministic; cost O(1).
    public static func plan(from: Int, to: Int, count: Int) -> (delta: Int, count: Int) {
        precondition(count >= 1, "a ring has at least one position")
        let forward: Int = ((to - from) % count + count) % count
        let backward: Int = count - forward
        if forward <= backward { return (delta: 1, count: forward) }
        return (delta: -1, count: backward)
    }

    /// The position `value` taken onto the ring of `count` positions: ((value mod count) + count) mod count, the
    /// non-negative remainder that the ring games each wrote by hand (lifted for R03-G08-01, owner reuse ruling).
    ///
    /// Range: `count` ≥ 1 (a precondition); any `value`. The result lies in 0 … count − 1 and agrees with `value`
    /// modulo `count`; it is always 0 when `count` is 1. Exact and deterministic; cost O(1).
    public static func wrapped(_ value: Int, count: Int) -> Int {
        precondition(count >= 1, "a ring has at least one position")
        return (value % count + count) % count
    }

    /// The position one turn of `direction` from `position` on a ring of `count` positions:
    /// ``wrapped(_:count:)`` of position + direction, so the last position steps +1 onto 0 and 0 steps −1 onto
    /// count − 1.
    ///
    /// Range: `count` ≥ 1 (a precondition); `direction` is normally +1 or −1, though any value whose sum with
    /// `position` fits an `Int` is wrapped the same way. The result lies in 0 … count − 1. Exact and deterministic;
    /// cost O(1).
    public static func stepped(_ position: Int, direction: Int, count: Int) -> Int {
        wrapped(position + direction, count: count)
    }
}

// Lists of rings — feature R03-G09-02 T-R03G0902-003 (clarification Q1, research W1, contract
// specs/r03-g09-02-deterministic-solver-proof-and-repl/contracts/polar-waveglass-solver.md). The cost rows and the
// step expansion that Phase Prism, Harmonic Archipelago and Gradient Locksmith each wrote in their solvers, shared:
// they check their inputs and answer nil instead of trapping, then use only distance(from:to:count:) and
// plan(from:to:count:).
extension RingTurns {
    /// The cost rows of a list of rings: row v has `sizes[v]` entries, and entry i is
    /// ``distance(from:to:count:)`` from `start[v]` to i on a ring of `sizes[v]` positions.
    ///
    /// Range: `start` and `sizes` of equal length (empty lists give an empty result), every size ≥ 1 and every
    /// `start[v]` in 0 ..< sizes[v]; otherwise nil, never a trap. Each entry lies in 0 … sizes[v] / 2 (rounded down)
    /// and entry start[v] is 0. Exact and deterministic; cost O(n + Σ sizes) time and memory for n rings.
    public static func costRows(from start: [Int], sizes: [Int]) -> [[Int]]? {
        guard start.count == sizes.count else { return nil }
        for ring in 0..<sizes.count {
            guard sizes[ring] >= 1, start[ring] >= 0, start[ring] < sizes[ring] else { return nil }
        }
        var rows: [[Int]] = []
        rows.reserveCapacity(sizes.count)
        for ring in 0..<sizes.count {
            let size: Int = sizes[ring]
            var row: [Int] = []
            row.reserveCapacity(size)
            for position in 0..<size {
                row.append(distance(from: start[ring], to: position, count: size))
            }
            rows.append(row)
        }
        return rows
    }

    /// The single turns from `start` to `target` on a list of rings: ring by ring in index order,
    /// ``plan(from:to:count:)``'s delta repeated its count, each turn tagged with its ring's index. A tie at exactly
    /// half a ring turns +1; a ring whose start equals its target adds nothing, so equal lists give an empty result.
    ///
    /// Range: `start`, `target` and `sizes` of equal length, every size ≥ 1 and every `start[v]` and `target[v]` in
    /// 0 ..< sizes[v]; otherwise nil, never a trap. Every delta is +1 or −1; the result has Σ
    /// ``distance(from:to:count:)`` entries, and applying them wraps `start` onto `target`. Exact and deterministic;
    /// cost O(n + Σ steps) for n rings.
    public static func steps(from start: [Int], to target: [Int], sizes: [Int]) -> [(index: Int, delta: Int)]? {
        guard start.count == sizes.count, target.count == sizes.count else { return nil }
        for ring in 0..<sizes.count {
            let size: Int = sizes[ring]
            guard size >= 1, start[ring] >= 0, start[ring] < size, target[ring] >= 0, target[ring] < size else {
                return nil
            }
        }
        var result: [(index: Int, delta: Int)] = []
        for ring in 0..<sizes.count {
            let turn: (delta: Int, count: Int) = plan(from: start[ring], to: target[ring], count: sizes[ring])
            for _ in 0..<turn.count { result.append((index: ring, delta: turn.delta)) }
        }
        return result
    }

    /// Whether independent rings of `sizes`, each at ring distance `distances[i]` from its start, are reached by a
    /// walk of exactly `moves` single turns, each turn moving one ring by ±1 (wrapping).
    ///
    /// The rule: with no ring, only `moves` 0; otherwise, with d = Σ `distances`, `moves` ≥ d and the excess
    /// `moves` − d either even, or odd with some ring of odd size c whose distance δ has c − 2δ ≤ excess. Why: a
    /// walk of w turns on one ring of size c ends at distance δ ≤ w; on an even ring w − δ is always even (every
    /// turn flips the position's parity), on an odd ring the long way round costs c − 2δ extra turns, which is odd;
    /// any even excess is spent as +1/−1 pairs. Proven equal to a breadth-first walk enumeration by
    /// `RingTurnsHoldsTests`.
    ///
    /// Range: `sizes` and `distances` of equal length, every size ≥ 2 and every distance in 0 … size / 2 (rounded
    /// down); otherwise false, never a trap; a negative `moves` is false. Exact and deterministic; cost O(n) for n
    /// rings, no allocation.
    public static func holds(moves: Int, sizes: [Int], distances: [Int]) -> Bool {
        guard moves >= 0, sizes.count == distances.count else { return false }
        var total: Int = 0
        for ring in 0..<sizes.count {
            let size: Int = sizes[ring]
            let distance: Int = distances[ring]
            guard size >= 2, distance >= 0, distance <= size / 2 else { return false }
            total += distance
        }
        if sizes.isEmpty { return moves == 0 }
        guard moves >= total else { return false }
        let excess: Int = moves - total
        if excess % 2 == 0 { return true }
        for ring in 0..<sizes.count where sizes[ring] % 2 == 1 && sizes[ring] - 2 * distances[ring] <= excess {
            return true
        }
        return false
    }
}

// Lists of rings and lines — feature R03-G10-02 T-R03G1002-003 (clarification Q1, SC-R03G1002-009, contract
// specs/r03-g10-02-deterministic-solver-proof-and-repl/contracts/standing-wave-garden-solver.md). The same cost rows
// and step expansion where each entry is either a ring (a ±1 turn wraps) or a line (a ±1 move stops at its ends), so
// a game whose dials mix wrapping and bounded ones shares them instead of writing its own. They check their inputs
// and answer nil instead of trapping; a ring entry uses only distance(from:to:count:) and plan(from:to:count:).
extension RingTurns {
    /// The cost rows of a list of rings and lines: row v has `sizes[v]` entries, and entry i is
    /// ``distance(from:to:count:)`` from `start[v]` to i on a ring of `sizes[v]` positions when `wraps[v]`, else the
    /// line distance |i − start[v]|.
    ///
    /// Range: `start`, `sizes` and `wraps` of equal length (empty lists give an empty result), every size ≥ 1 and
    /// every `start[v]` in 0 ..< sizes[v]; otherwise nil, never a trap. A ring entry lies in 0 … sizes[v] / 2
    /// (rounded down), a line entry in 0 … sizes[v] − 1, and entry start[v] is 0. With every `wraps[v]` true the
    /// result equals ``costRows(from:sizes:)``. Exact and deterministic; cost O(n + Σ sizes) time and memory for n
    /// entries.
    public static func costRows(from start: [Int], sizes: [Int], wraps: [Bool]) -> [[Int]]? {
        guard start.count == sizes.count, wraps.count == sizes.count else { return nil }
        for entry in 0..<sizes.count {
            guard sizes[entry] >= 1, start[entry] >= 0, start[entry] < sizes[entry] else { return nil }
        }
        var rows: [[Int]] = []
        rows.reserveCapacity(sizes.count)
        for entry in 0..<sizes.count {
            let size: Int = sizes[entry]
            let origin: Int = start[entry]
            var row: [Int] = []
            row.reserveCapacity(size)
            for position in 0..<size {
                if wraps[entry] {
                    row.append(distance(from: origin, to: position, count: size))
                } else {
                    row.append(position >= origin ? position - origin : origin - position)
                }
            }
            rows.append(row)
        }
        return rows
    }

    /// The single moves from `start` to `target` on a list of rings and lines: entry by entry in index order, each
    /// move tagged with its entry's index. A ring entry (`wraps[v]` true) adds ``plan(from:to:count:)``'s delta
    /// repeated its count, so a tie at exactly half a ring turns +1; a line entry adds +1 repeated
    /// target[v] − start[v] times when the target lies above the start, −1 repeated start[v] − target[v] times when
    /// it lies below, so the index never leaves 0 ..< sizes[v]. An entry whose start equals its target adds nothing,
    /// so equal lists give an empty result.
    ///
    /// Range: `start`, `target`, `sizes` and `wraps` of equal length, every size ≥ 1 and every `start[v]` and
    /// `target[v]` in 0 ..< sizes[v]; otherwise nil, never a trap. Every delta is +1 or −1; the result has as many
    /// entries as the matching ``costRows(from:sizes:wraps:)`` entries sum to, and applying them (wrapping on a ring)
    /// takes `start` onto `target`. With every `wraps[v]` true the result equals ``steps(from:to:sizes:)``. Exact
    /// and deterministic; cost O(n + Σ steps) for n entries.
    public static func steps(
        from start: [Int], to target: [Int], sizes: [Int], wraps: [Bool]
    ) -> [(index: Int, delta: Int)]? {
        guard start.count == sizes.count, target.count == sizes.count, wraps.count == sizes.count else { return nil }
        for entry in 0..<sizes.count {
            let size: Int = sizes[entry]
            guard size >= 1, start[entry] >= 0, start[entry] < size, target[entry] >= 0, target[entry] < size else {
                return nil
            }
        }
        var result: [(index: Int, delta: Int)] = []
        for entry in 0..<sizes.count {
            let move: (delta: Int, count: Int)
            if wraps[entry] {
                move = plan(from: start[entry], to: target[entry], count: sizes[entry])
            } else if target[entry] >= start[entry] {
                move = (delta: 1, count: target[entry] - start[entry])
            } else {
                move = (delta: -1, count: start[entry] - target[entry])
            }
            for _ in 0..<move.count { result.append((index: entry, delta: move.delta)) }
        }
        return result
    }
}
