// ExactPolytope+Placement — feature R04-F03 K2 (FR-R04F03-003, FR-R04F03-004, FR-R04F03-009, FR-R04F03-011;
// SC-R04F03-002; research N3, N4). Exact placement of an exact polytope by a proper lattice rotation and an integer
// translation.
//
// A proper lattice rotation is a signed permutation matrix of determinant +1: image axis j reads source axis π(j) with
// sign s_j, v′[j] = s_j · v[π(j)] (the linear part of `LatticeSymmetry`, without its box offset). The 24 rotations are
// the proper elements of `LatticeSymmetry.symmetries(of:)` for a cube, in that order (permutations 012, 021, 102, 120,
// 201, 210, masks 0 … 7 ascending, improper ones removed); index 0 is the identity. Placement maps every plane
// (n, d) to (R·n, d + (R·n)·t) and every vertex (x, y, z, w) to (R·(x, y, z) + w·t, w) — already reduced, because a
// signed permutation and adding a multiple of w keep the gcd — and rebuilds the canonical form with
// `ExactPolytope.rebuilt` (incidences, faces and order recomputed). The mapped box planes are again an axis box, first
// in the plane list, so the R03-F03 overflow proof holds for the placed solid once its box lies within ±2¹⁵ and every
// offset within ±2³⁰; both are checked before any vertex is mapped (fail closed, no partial result).
//
// Overflow: placed offsets are computed in `Int128` (|d| ≤ 2³⁰ plus three products of |n| ≤ 2¹⁵ and |t| < 2⁶³, below
// 2⁸⁰), so any `GridPoint` translation is checked without a trap. Once the box check passes, the old and new box both
// lie within ±2¹⁵, so |t| ≤ 2¹⁶ per axis and a mapped vertex numerator is below 2⁶³ + 2⁴⁸ · 2¹⁶ < 2⁶⁵ in `Int128`.

/// Why a placement of an ``ExactPolytope`` was refused.
public enum PlacementError: Error, Sendable, Equatable {
    /// A rotation index outside 0 … 23 (the value given).
    case rotationIndex(Int)
    /// A lattice symmetry with determinant −1 (a mirror); only proper rotations keep a solid's handedness.
    case improper
    /// The placed box would leave ±2¹⁵ (32,768) on some axis.
    case box
    /// A placed plane offset d + n·t would leave ±2³⁰.
    case offset
}

extension LatticeSymmetry {
    /// The 24 proper rotations of the cubic lattice in the order of ``symmetries(of:)`` for a cube with the 24
    /// improper elements removed; element 0 is ``identity``.
    ///
    /// Range: exactly 24 pairwise distinct elements, closed under composition. Exact: signed permutations. Cost: built
    /// once (O(48)).
    public static let properRotations: [LatticeSymmetry] =
        symmetries(of: GridPoint(x: 1, y: 1, z: 1)).filter { $0.isProper }

    /// True when this symmetry's linear part (v′[j] = ±v[π(j)]) has determinant +1: the permutation's sign times the
    /// product of the reversal signs.
    ///
    /// Exact; cost O(1).
    public var isProper: Bool {
        var inversions: Int = 0
        for i in 0..<3 {
            for j in (i + 1)..<3 where permutation[i] > permutation[j] { inversions += 1 }
        }
        var negative: Bool = inversions % 2 == 1
        for flag in reversals where flag { negative.toggle() }
        return !negative
    }

    /// The linear part applied to an integer vector: v′[j] = −v[π(j)] when `reversals[j]`, else v[π(j)].
    ///
    /// Range: any `Int128` components whose negation does not overflow (every caller passes values below 2⁸⁰). Exact;
    /// cost O(1).
    func rotated(_ v: (Int128, Int128, Int128)) -> (Int128, Int128, Int128) {
        let source: [Int128] = [v.0, v.1, v.2]
        var out: [Int128] = [0, 0, 0]
        for axis in 0..<3 {
            let value: Int128 = source[permutation[axis]]
            out[axis] = reversals[axis] ? -value : value
        }
        return (out[0], out[1], out[2])
    }
}

extension ExactPolytope {
    /// The number of proper lattice rotations that ``placed(rotation:translation:)`` accepts: 24 (indices 0 … 23).
    public static let rotationCount: Int = 24

    /// This solid turned by proper rotation `index` (0 … 23, the order of ``LatticeSymmetry/properRotations``) about
    /// the origin and moved by `translation`, exactly.
    ///
    /// Range: the placed box within ±2¹⁵ and every placed offset within ±2³⁰. Exact: integer signed permutation and
    /// translation; the result is canonical and equal to the solid built in place. An empty solid stays empty.
    ///
    /// - Throws: ``PlacementError/rotationIndex(_:)`` outside 0 … 23, then ``PlacementError/box``, then
    ///   ``PlacementError/offset``; nothing is returned on a refusal.
    /// - Complexity: O(V log V + V·P) for V vertices and P ≤ 140 planes.
    public func placed(rotation index: Int, translation: GridPoint) throws(PlacementError) -> ExactPolytope {
        guard index >= 0, index < ExactPolytope.rotationCount else { throw .rotationIndex(index) }
        return try placed(by: LatticeSymmetry.properRotations[index], translation: translation)
    }

    /// This solid turned by the linear part of `symmetry` and moved by `translation`, exactly.
    ///
    /// Range and exactness as ``placed(rotation:translation:)``; the result keeps ``cutCount``.
    ///
    /// - Throws: ``PlacementError/improper`` for a mirror symmetry, then ``PlacementError/box``, then
    ///   ``PlacementError/offset``.
    /// - Complexity: O(V log V + V·P).
    public func placed(by symmetry: LatticeSymmetry, translation: GridPoint) throws(PlacementError)
        -> ExactPolytope {
        guard symmetry.isProper else { throw .improper }
        let shift: (Int128, Int128, Int128) = (Int128(translation.x), Int128(translation.y), Int128(translation.z))
        var normals: [(Int128, Int128, Int128)] = []
        var offsets: [Int128] = []
        normals.reserveCapacity(planes.count)
        offsets.reserveCapacity(planes.count)
        for plane in planes {
            let n: (Int128, Int128, Int128) = symmetry.rotated((Int128(plane.a), Int128(plane.b), Int128(plane.c)))
            let moved: Int128 = n.0 * shift.0 + n.1 * shift.1 + n.2 * shift.2
            normals.append(n)
            offsets.append(Int128(plane.d) + moved)
        }
        // The first six planes are the box planes (one per axis direction); their offsets are the box bounds.
        let boxLimit: Int128 = Int128(HalfSpace.coefficientLimit)
        for index in 0..<min(6, offsets.count) where offsets[index] > boxLimit || offsets[index] < -boxLimit {
            throw .box
        }
        let offsetLimit: Int128 = Int128(HalfSpace.offsetLimit)
        for offset in offsets where offset > offsetLimit || offset < -offsetLimit { throw .offset }
        var placedPlanes: [HalfSpace] = []
        placedPlanes.reserveCapacity(planes.count)
        for index in 0..<planes.count {
            let n: (Int128, Int128, Int128) = normals[index]
            placedPlanes.append(HalfSpace(unchecked: Int32(n.0), Int32(n.1), Int32(n.2), Int64(offsets[index])))
        }
        var placedPoints: [RationalPoint] = []
        placedPoints.reserveCapacity(vertices.count)
        for point in vertices {
            let r: (Int128, Int128, Int128) = symmetry.rotated((point.x, point.y, point.z))
            placedPoints.append(RationalPoint(reducing: r.0 + point.w * shift.0, r.1 + point.w * shift.1,
                                              r.2 + point.w * shift.2, point.w))
        }
        return ExactPolytope.rebuilt(points: placedPoints, planes: placedPlanes, cutCount: cutCount)
    }
}
