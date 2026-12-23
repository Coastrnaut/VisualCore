// HalfSpace+Ray — feature R03-G23-01 T-R03G2301-004 (contract
// specs/r03-g23-01-domain-rules-normalized-action-cont/contracts/aurora-geode-core.md §Shared; research S1; analysis
// A3). Three game-free lattice queries on the existing exact half-space a·x + b·y + c·z ≤ d of R03-F03: the slack
// d − n·p at a grid point, a strict-inside test over a list of planes, and the planes an integer ray meets first.
// Nothing is rounded and no float exists: a first exit is the least t = s / k (s the slack, k = n·v > 0), compared as
// s₁·k₂ against s₂·k₁ in `Int128`.
//
// Overflow bound (coefficients |a|, |b|, |c| ≤ 2¹⁵ and |d| ≤ 2³⁰ from ``HalfSpace``):
// 1. `slack(at:)` for any `Int` point: |a·x| ≤ 2¹⁵·2⁶³ = 2⁷⁸, so |d − n·p| ≤ 3·2⁷⁸ + 2³⁰ < 2⁸⁰, inside `Int128`.
// 2. `firstExits` with |point| ≤ 2³¹ and |direction| ≤ 2¹⁵: |s| ≤ 3·2⁴⁶ + 2³⁰ < 2⁴⁸ and 0 < k ≤ 3·2³⁰ < 2³²,
//    so every cross product s₁·k₂ is below 2⁸⁰ < 2⁸⁴, far inside `Int128` (2¹²⁷). No operation can trap.
// Outside the stated point and direction ranges `isStrictlyInside` returns false and `firstExits` returns [] (fail
// closed); `slack(at:)` has no limit.

extension HalfSpace {
    /// Largest |x|, |y|, |z| of a point accepted by `firstExits` (and `isStrictlyInside`): 2³¹.
    public static let rayPointLimit: Int = 1 << 31
    /// Largest |x|, |y|, |z| of a direction accepted by `firstExits`: 2¹⁵.
    public static let rayDirectionLimit: Int = 1 << 15

    /// d − (a·x + b·y + c·z) at `point`, exact in Int128 for every Int point: > 0 strictly inside, 0 on the plane,
    /// < 0 outside.
    ///
    /// Range: every `GridPoint` (no limit; |result| < 2⁸⁰). Exact: integer arithmetic in `Int128`, never rounded.
    /// Cost: O(1), three products.
    public func slack(at point: GridPoint) -> Int128 {
        let dot: Int128 = Int128(a) * Int128(point.x) + Int128(b) * Int128(point.y) + Int128(c) * Int128(point.z)
        return Int128(d) - dot
    }

    /// True when every plane's slack at `point` is positive (true for an empty list).
    ///
    /// Range: false (fail closed) when |x|, |y| or |z| of `point` exceeds ``rayPointLimit``, checked before the list
    /// (so also for an empty list). Exact: the sign of ``slack(at:)``. Cost: O(planes.count), no allocation.
    public static func isStrictlyInside(_ point: GridPoint, planes: [HalfSpace]) -> Bool {
        guard HalfSpace.withinLimit(point, HalfSpace.rayPointLimit) else { return false }
        for plane in planes where plane.slack(at: point) <= 0 { return false }
        return true
    }

    /// The indices (ascending) of the planes that the ray point + t·direction, t > 0, meets first: among the planes
    /// with n·direction > 0, those with the least t = slack / (n·direction), compared exactly by cross-multiplication
    /// in Int128; several on a tie (a corner or an edge). [] when no plane has n·direction > 0, when the direction is
    /// zero, or when a coordinate is beyond `rayPointLimit` / `rayDirectionLimit` (fail closed).
    ///
    /// Range: |point| ≤ ``rayPointLimit`` and |direction| ≤ ``rayDirectionLimit`` per coordinate; a point outside a
    /// plane (negative slack) is accepted and simply gives a negative t, compared like any other. Parallel planes
    /// with the same normal are told apart by their slack, so only the nearer is listed. Exact: every product below
    /// 2⁸⁴ (header bound), no float. Cost: O(planes.count) time; the result holds at most planes.count indices.
    public static func firstExits(from point: GridPoint, along direction: GridPoint, planes: [HalfSpace]) -> [Int] {
        guard HalfSpace.withinLimit(point, HalfSpace.rayPointLimit),
              HalfSpace.withinLimit(direction, HalfSpace.rayDirectionLimit) else { return [] }
        guard direction.x != 0 || direction.y != 0 || direction.z != 0 else { return [] }
        let vx: Int128 = Int128(direction.x), vy: Int128 = Int128(direction.y), vz: Int128 = Int128(direction.z)
        var best: [Int] = []
        var bestSlack: Int128 = 0
        var bestRate: Int128 = 1
        for (index, plane) in planes.enumerated() {
            let rate: Int128 = Int128(plane.a) * vx + Int128(plane.b) * vy + Int128(plane.c) * vz
            guard rate > 0 else { continue }
            let slack: Int128 = plane.slack(at: point)
            if best.isEmpty {
                best = [index]
                bestSlack = slack
                bestRate = rate
                continue
            }
            let lhs: Int128 = slack * bestRate
            let rhs: Int128 = bestSlack * rate
            if lhs < rhs {
                best = [index]
                bestSlack = slack
                bestRate = rate
            } else if lhs == rhs {
                best.append(index)
            }
        }
        return best
    }

    /// True when |x|, |y| and |z| of `point` are at most `limit` (compared by magnitude, so `Int.min` never traps).
    private static func withinLimit(_ point: GridPoint, _ limit: Int) -> Bool {
        let bound: UInt = UInt(limit)
        return point.x.magnitude <= bound && point.y.magnitude <= bound && point.z.magnitude <= bound
    }
}
