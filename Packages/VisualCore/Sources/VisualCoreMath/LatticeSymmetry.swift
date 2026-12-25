// LatticeSymmetry — feature R03-G17-03 T-R03G1703-003 (contract
// specs/r03-g17-03-procedural-level-compiler-and-autho/contracts/curriculum.md, section "LatticeSymmetry.swift";
// spec clarify Q1 and Q7). The symmetries of a box lattice of a given ``GridPoint`` size: a permutation of the three
// axes among sides of equal length and a reversal flag per axis, acting on the cells of the box and on the six
// ``LatticeAxis`` directions. Lifted here so a lattice level compiler can recognise and collapse symmetric layouts
// without a private copy (owner reuse ruling 2026-12-03); the 3D counterpart of ``GridSymmetry``. Pure,
// deterministic, exact integer arithmetic; standard library only (no Foundation).

/// One symmetry of a box lattice: image axis j reads source axis `permutation[j]` and counts from the far side when
/// `reversals[j]` is set.
///
/// The only values are ``identity`` and the elements of ``symmetries(of:)``; there is no public initializer, so a
/// value always holds a permutation of [0, 1, 2] and three flags. Not `Codable` (a symmetry is never stored; images
/// are). Axes are numbered 0 x, 1 y, 2 z. Every member is pure and deterministic. Cost: O(1) per map.
public struct LatticeSymmetry: Sendable, Hashable {
    /// The axis permutation π: image axis j reads source axis `permutation[j]` (0 x, 1 y, 2 z).
    ///
    /// Range: always a permutation of [0, 1, 2], three elements.
    public let permutation: [Int]

    /// The reversal flags: `reversals[j]` makes image axis j count from the far side of the box.
    ///
    /// Range: always three flags, for the image axes x, y and z in that order.
    public let reversals: [Bool]

    /// The six axis permutations in lexicographic order: 012, 021, 102, 120, 201, 210.
    private static let permutations: [[Int]] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]

    /// The symmetry with `permutation` and `reversals`; callers pass a permutation of [0, 1, 2] and three flags.
    private init(permutation: [Int], reversals: [Bool]) {
        self.permutation = permutation
        self.reversals = reversals
    }

    /// The identity: permutation [0, 1, 2], no reversal; it fixes every cell of every box and every axis.
    ///
    /// Always the first element of ``symmetries(of:)``. Deterministic; cost O(1).
    public static let identity: LatticeSymmetry =
        LatticeSymmetry(permutation: [0, 1, 2], reversals: [false, false, false])

    /// The symmetries that map the box of `size` onto itself: every permutation π in the order 012, 021, 102, 120,
    /// 201, 210 with size[π(j)] = size[j] for j = 0, 1, 2, each followed by its 8 reversal masks m = 0 … 7 ascending,
    /// where m = 4 · rx + 2 · ry + rz.
    ///
    /// Range: any size is accepted (an empty or negative box still lists its symmetries but has no cell image).
    /// 8 elements for three different sides, 16 for exactly two equal sides, 48 for a cube; ``identity`` is always
    /// first; the elements are pairwise distinct. On a box with a side of 1 some elements share a cell map but never an
    /// axis map. Exact and deterministic; cost O(48).
    public static func symmetries(of size: GridPoint) -> [LatticeSymmetry] {
        let sides: [Int] = [size.x, size.y, size.z]
        var result: [LatticeSymmetry] = []
        for candidate in permutations {
            var keeps: Bool = true
            for axis in 0..<3 where sides[candidate[axis]] != sides[axis] {
                keeps = false
            }
            guard keeps else { continue }
            for mask in 0..<8 {
                let flags: [Bool] = [mask & 4 != 0, mask & 2 != 0, mask & 1 != 0]
                result.append(LatticeSymmetry(permutation: candidate, reversals: flags))
            }
        }
        return result
    }

    /// The cell that `point` moves to in the same box of `size`: p′[j] = size[j] − 1 − p[π(j)] when `reversals[j]`,
    /// else p[π(j)]; nil when `point.isInside(size:)` is false or this symmetry does not map the box onto itself
    /// (size[π(j)] ≠ size[j] for some j).
    ///
    /// Range: every point and size; the result, when present, lies inside the box, and for an element of
    /// `symmetries(of: size)` the map is a bijection on the box's cells that keeps lattice adjacency
    /// (stepping along a then mapping equals mapping then stepping along `image(of: a)`). Exact integer arithmetic;
    /// deterministic; cost O(1).
    public func image(of point: GridPoint, in size: GridPoint) -> GridPoint? {
        guard point.isInside(size: size) else { return nil }
        let sides: [Int] = [size.x, size.y, size.z]
        let coordinates: [Int] = [point.x, point.y, point.z]
        var mapped: [Int] = [0, 0, 0]
        for axis in 0..<3 {
            let source: Int = permutation[axis]
            guard sides[source] == sides[axis] else { return nil }
            let value: Int = coordinates[source]
            mapped[axis] = reversals[axis] ? sides[axis] - 1 - value : value
        }
        return GridPoint(x: mapped[0], y: mapped[1], z: mapped[2])
    }

    /// The direction that `axis` turns into: for raw value r with i = r mod 3 and sign s = (r ≥ 3), the image axis j
    /// with π(j) = i, negative (raw value j + 3) exactly when s XOR `reversals[j]`, else raw value j.
    ///
    /// Range: every axis; a bijection on the six axes with `image(of: a.opposite) == image(of: a).opposite`, and
    /// independent of any box size. Exact and deterministic; cost O(1).
    public func image(of axis: LatticeAxis) -> LatticeAxis {
        let raw: Int = axis.rawValue
        let source: Int = raw % 3
        let negative: Bool = raw >= 3
        var target: Int = 0
        for index in 0..<3 where permutation[index] == source {
            target = index
        }
        let flipped: Bool = negative != reversals[target]
        guard let result: LatticeAxis = LatticeAxis(rawValue: flipped ? target + 3 : target) else {
            preconditionFailure("an image raw value lies in 0 … 5")
        }
        return result
    }
}
