// PolytopePlacementTests — feature R04-F03 T-R04F03-005 (contract
// specs/r04-f03-mathematical-kernels-and-bounded-nu/contracts/k2-polytope-placement.md; FR-R04F03-003, -004, -009,
// -011; SC-R04F03-002, -005). Exact lattice placement of an ``ExactPolytope``: the 24 proper rotations in the model's
// order (determinant +1, identity first, closed under composition), the 24 mirrors refused, the model piece placed by
// all 24 rotations with translation (1, −2, 3) against three oracles (the direct vertex map, the public re-clip
// construction and the exact volume 19/3 by a fan sum computed here), the pairwise distinct results, the golden hash
// of the independent model, the four refusals in order with no partial result, and the edge cases (empty stays empty,
// rotation 0 with no translation is the identity). Every expectation is computed by plain loops here or written
// literally. Explicit types and plain loops (CI type-check rule); no wall-clock asserts.
import Testing
@testable import VisualCoreMath

@Suite struct PolytopePlacementTests {
    /// The model's K2 hash: SHA-256 over k = 0 … 23 of the little-endian `Int64` k followed by the canonical bytes of
    /// the piece placed by rotation k and translation (1, −2, 3) (r04f03_model.py, out.txt).
    static let goldenPlacementHash: String = "d5bc8cb9ce88190e80e4a860006f6480e2ab2481b594ad5c320fe5d1e84f38a4"

    /// The model's translation for the 24 placements.
    static let translation: GridPoint = GridPoint(x: 1, y: -2, z: 3)

    /// An exact rational number num / den with den > 0, reduced; small values only (test oracle).
    struct Fraction: Equatable {
        /// The numerator.
        let num: Int128
        /// The denominator, positive.
        let den: Int128

        /// num / den reduced to lowest terms with a positive denominator.
        init(_ num: Int128, _ den: Int128) {
            var a: Int128 = num < 0 ? -num : num
            var b: Int128 = den < 0 ? -den : den
            while b != 0 {
                let r: Int128 = a % b
                a = b
                b = r
            }
            let g: Int128 = a == 0 ? 1 : a
            let sign: Int128 = den < 0 ? -1 : 1
            self.num = num / g * sign
            self.den = den / g * sign
        }

        /// The exact sum.
        static func + (lhs: Fraction, rhs: Fraction) -> Fraction {
            Fraction(lhs.num * rhs.den + rhs.num * lhs.den, lhs.den * rhs.den)
        }
    }

    // MARK: - Helpers

    /// The model's piece: the box [0, 4] × [0, 2] × [0, 1] cut by x + y + z ≤ 5, then by x − z ≤ 3.
    private func piece() throws -> ExactPolytope {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (4, 2, 1))
        for cut in try pieceCuts() { solid = try solid.clipped(by: cut) }
        return solid
    }

    /// The two cuts of the piece.
    private func pieceCuts() throws -> [HalfSpace] {
        [try HalfSpace(a: 1, b: 1, c: 1, d: 5), try HalfSpace(a: 1, b: 0, c: -1, d: 3)]
    }

    /// The linear part of `symmetry` applied to v: v′[j] = s_j · v[π(j)], written here independently.
    private func rotate(_ symmetry: LatticeSymmetry, _ v: [Int128]) -> [Int128] {
        var out: [Int128] = [0, 0, 0]
        for j in 0..<3 {
            let value: Int128 = v[symmetry.permutation[j]]
            out[j] = symmetry.reversals[j] ? -value : value
        }
        return out
    }

    /// The model's 24 proper rotations as (permutation, reversal flags): permutations 012, 021, 102, 120, 201, 210,
    /// masks 0 … 7 ascending (flags 4, 2, 1), kept when the permutation sign times the reversal signs is +1.
    private func modelRotations() -> [([Int], [Bool])] {
        let perms: [[Int]] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
        var result: [([Int], [Bool])] = []
        for perm in perms {
            var inversions: Int = 0
            for i in 0..<3 {
                for j in (i + 1)..<3 where perm[i] > perm[j] { inversions += 1 }
            }
            for mask in 0..<8 {
                let flags: [Bool] = [mask & 4 != 0, mask & 2 != 0, mask & 1 != 0]
                var negatives: Int = inversions
                for flag in flags where flag { negatives += 1 }
                if negatives % 2 == 0 { result.append((perm, flags)) }
            }
        }
        return result
    }

    /// The integer determinant of the linear part (columns are the images of the unit vectors).
    private func determinant(_ symmetry: LatticeSymmetry) -> Int128 {
        let c0: [Int128] = rotate(symmetry, [1, 0, 0])
        let c1: [Int128] = rotate(symmetry, [0, 1, 0])
        let c2: [Int128] = rotate(symmetry, [0, 0, 1])
        let first: Int128 = c0[0] * (c1[1] * c2[2] - c2[1] * c1[2])
        let second: Int128 = c1[0] * (c0[1] * c2[2] - c2[1] * c0[2])
        let third: Int128 = c2[0] * (c0[1] * c1[2] - c1[1] * c0[2])
        return first - second + third
    }

    /// The exact volume by a fan sum over the counter-clockwise faces: Σ det(p₀, pᵢ, pᵢ₊₁) / 6.
    private func volume(_ solid: ExactPolytope) -> Fraction {
        var total: Fraction = Fraction(0, 1)
        let points: [RationalPoint] = solid.vertices
        for face in solid.faces {
            let ring: [Int] = face.vertices
            if ring.count < 3 { continue }
            for i in 1..<(ring.count - 1) {
                let p: RationalPoint = points[ring[0]]
                let q: RationalPoint = points[ring[i]]
                let r: RationalPoint = points[ring[i + 1]]
                let first: Int128 = p.x * (q.y * r.z - q.z * r.y)
                let second: Int128 = p.y * (q.x * r.z - q.z * r.x)
                let third: Int128 = p.z * (q.x * r.y - q.y * r.x)
                total = total + Fraction(first - second + third, 6 * p.w * q.w * r.w)
            }
        }
        return total
    }

    /// The direct vertex map: (R·(x, y, z) + w·t, w), reduced.
    private func directVertices(_ solid: ExactPolytope, _ symmetry: LatticeSymmetry, _ t: GridPoint)
        -> Set<RationalPoint> {
        var result: Set<RationalPoint> = []
        let shift: [Int128] = [Int128(t.x), Int128(t.y), Int128(t.z)]
        for v in solid.vertices {
            let r: [Int128] = rotate(symmetry, [v.x, v.y, v.z])
            result.insert(RationalPoint(reducing: r[0] + shift[0] * v.w, r[1] + shift[1] * v.w,
                                        r[2] + shift[2] * v.w, v.w))
        }
        return result
    }

    /// The public re-clip construction: the image box built with `init(boxMin:boxMax:)`, then each mapped cut
    /// (R·n, d + (R·n)·t) applied with `clipped(by:)`.
    private func reclipped(_ symmetry: LatticeSymmetry, _ t: GridPoint) throws -> ExactPolytope {
        let lows: [Int] = [0, 0, 0]
        let highs: [Int] = [4, 2, 1]
        let shift: [Int] = [t.x, t.y, t.z]
        var newLows: [Int32] = [0, 0, 0]
        var newHighs: [Int32] = [0, 0, 0]
        for j in 0..<3 {
            let source: Int = symmetry.permutation[j]
            if symmetry.reversals[j] {
                newLows[j] = Int32(-highs[source] + shift[j])
                newHighs[j] = Int32(-lows[source] + shift[j])
            } else {
                newLows[j] = Int32(lows[source] + shift[j])
                newHighs[j] = Int32(highs[source] + shift[j])
            }
        }
        var solid: ExactPolytope = try ExactPolytope(boxMin: (newLows[0], newLows[1], newLows[2]),
                                                     boxMax: (newHighs[0], newHighs[1], newHighs[2]))
        for cut in try pieceCuts() {
            let n: [Int128] = rotate(symmetry, [Int128(cut.a), Int128(cut.b), Int128(cut.c)])
            let d: Int128 = Int128(cut.d) + n[0] * Int128(shift[0]) + n[1] * Int128(shift[1])
                + n[2] * Int128(shift[2])
            let mapped: HalfSpace = try HalfSpace(a: Int32(n[0]), b: Int32(n[1]), c: Int32(n[2]), d: Int64(d))
            solid = try solid.clipped(by: mapped)
        }
        return solid
    }

    /// Appends `value` as 8 little-endian bytes.
    private func appendLE(_ value: Int64, to bytes: inout [UInt8]) {
        let bits: UInt64 = UInt64(bitPattern: value)
        for shift in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: bits >> (UInt64(shift) * 8))) }
    }

    /// The refusal thrown by `body`, or nil when it returned (no partial result can be observed on a throw).
    private func refusal(_ body: () throws(PlacementError) -> ExactPolytope) -> PlacementError? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    // MARK: - Rotations

    @Test func properRotationsMatchTheModelOrder() {
        let rotations: [LatticeSymmetry] = LatticeSymmetry.properRotations
        let expected: [([Int], [Bool])] = modelRotations()
        #expect(rotations.count == 24)
        #expect(expected.count == 24)
        #expect(ExactPolytope.rotationCount == 24)
        #expect(rotations.first == LatticeSymmetry.identity)
        for index in 0..<min(rotations.count, expected.count) {
            #expect(rotations[index].permutation == expected[index].0)
            #expect(rotations[index].reversals == expected[index].1)
            #expect(rotations[index].isProper)
            #expect(determinant(rotations[index]) == 1)
        }
        #expect(Set(rotations).count == 24)
    }

    @Test func properRotationsAreClosedUnderComposition() {
        let rotations: [LatticeSymmetry] = LatticeSymmetry.properRotations
        let basis: [[Int128]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        var pairs: Int = 0
        for first in rotations {
            for second in rotations {
                var images: [[Int128]] = []
                for e in basis { images.append(rotate(first, rotate(second, e))) }
                var found: Bool = false
                for candidate in rotations {
                    var same: Bool = true
                    for axis in 0..<3 where rotate(candidate, basis[axis]) != images[axis] { same = false }
                    if same { found = true }
                }
                #expect(found)
                pairs += 1
            }
        }
        #expect(pairs == 576)
    }

    @Test func improperElementsOfTheCubeAreRefused() throws {
        let solid: ExactPolytope = try piece()
        let all: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: GridPoint(x: 1, y: 1, z: 1))
        #expect(all.count == 48)
        var improper: Int = 0
        for symmetry in all where !symmetry.isProper {
            improper += 1
            #expect(determinant(symmetry) == -1)
            let error: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
                try solid.placed(by: symmetry, translation: PolytopePlacementTests.translation)
            }
            #expect(error == .improper)
        }
        #expect(improper == 24)
    }

    // MARK: - The 24 placements

    @Test func pieceMatchesTheModel() throws {
        let solid: ExactPolytope = try piece()
        #expect(solid.vertices.count == 8)
        #expect(solid.faces.count == 7)
        #expect(volume(solid) == Fraction(19, 3))
    }

    @Test func placementsMatchTheOraclesAndTheGoldenHash() throws {
        let solid: ExactPolytope = try piece()
        let t: GridPoint = PolytopePlacementTests.translation
        var bytes: [UInt8] = []
        var distinct: Set<[UInt8]> = []
        for k in 0..<24 {
            let symmetry: LatticeSymmetry = LatticeSymmetry.properRotations[k]
            let placed: ExactPolytope = try solid.placed(rotation: k, translation: t)
            let viaSymmetry: ExactPolytope = try solid.placed(by: symmetry, translation: t)
            #expect(placed == viaSymmetry)
            #expect(Set(placed.vertices) == directVertices(solid, symmetry, t))
            #expect(placed.vertices.count == 8)
            #expect(placed.faces.count == 7)
            #expect(placed.cutCount == solid.cutCount)
            let rebuilt: ExactPolytope = try reclipped(symmetry, t)
            #expect(placed == rebuilt)
            #expect(volume(placed) == Fraction(19, 3))
            let blob: [UInt8] = try placed.canonicalBytes()
            distinct.insert(blob)
            appendLE(Int64(k), to: &bytes)
            bytes.append(contentsOf: blob)
        }
        #expect(distinct.count == 24)
        let digest: String = StableHash.sha256Hex(bytes)
        print("R04-F03 K2 placement hash \(digest)")
        #expect(digest == PolytopePlacementTests.goldenPlacementHash)
    }

    // MARK: - Refusals

    @Test func rotationIndexOutsideRangeIsRefused() throws {
        let solid: ExactPolytope = try piece()
        let t: GridPoint = PolytopePlacementTests.translation
        let high: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(rotation: 24, translation: t)
        }
        #expect(high == .rotationIndex(24))
        let low: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(rotation: -1, translation: t)
        }
        #expect(low == .rotationIndex(-1))
    }

    @Test func mirrorIsRefused() throws {
        let solid: ExactPolytope = try piece()
        let mirror: LatticeSymmetry = LatticeSymmetry.symmetries(of: GridPoint(x: 1, y: 1, z: 1))[1]
        #expect(mirror.permutation == [0, 1, 2])
        #expect(mirror.reversals == [false, false, true])
        #expect(!mirror.isProper)
        let error: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(by: mirror, translation: PolytopePlacementTests.translation)
        }
        #expect(error == .improper)
    }

    @Test func boxBeyondTheLimitIsRefused() throws {
        let solid: ExactPolytope = try piece()
        let error: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(rotation: 0, translation: GridPoint(x: 32_766, y: 0, z: 0))
        }
        #expect(error == .box)
        // The largest accepted move on x: the box [32764, 32768] lies within ±2¹⁵.
        let edge: ExactPolytope = try solid.placed(rotation: 0, translation: GridPoint(x: 32_764, y: 0, z: 0))
        #expect(edge.vertices.count == 8)
    }

    @Test func offsetBeyondTheLimitIsRefused() throws {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
        solid = try solid.clipped(by: try HalfSpace(a: 32_768, b: 32_768, c: 0, d: 65_536))
        // d + n·t = 65536 + 2 · 32768 · 32767 = 2³¹, beyond 2³⁰; the moved box [32767, 32768] is within ±2¹⁵.
        let error: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(rotation: 0, translation: GridPoint(x: 32_767, y: 32_767, z: 0))
        }
        #expect(error == .offset)
    }

    @Test func refusalOrderIsIndexThenImproperThenBoxThenOffset() throws {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
        solid = try solid.clipped(by: try HalfSpace(a: 32_768, b: 32_768, c: 0, d: 65_536))
        let far: GridPoint = GridPoint(x: 1 << 40, y: 1 << 40, z: 0)
        let index: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(rotation: 99, translation: far)
        }
        #expect(index == .rotationIndex(99))
        let mirror: LatticeSymmetry = LatticeSymmetry.symmetries(of: GridPoint(x: 1, y: 1, z: 1))[1]
        let improper: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(by: mirror, translation: far)
        }
        #expect(improper == .improper)
        let box: PlacementError? = refusal { () throws(PlacementError) -> ExactPolytope in
            try solid.placed(rotation: 5, translation: far)
        }
        #expect(box == .box)
    }

    // MARK: - Edge cases

    @Test func identityWithoutTranslationReturnsAnEqualSolid() throws {
        let solid: ExactPolytope = try piece()
        let placed: ExactPolytope = try solid.placed(rotation: 0, translation: GridPoint(x: 0, y: 0, z: 0))
        #expect(placed == solid)
        let placedHash: String = try placed.hash()
        let solidHash: String = try solid.hash()
        #expect(placedHash == solidHash)
        #expect(placed.cutCount == solid.cutCount)
    }

    @Test func emptySolidStaysEmpty() throws {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (1, 1, 1))
        solid = try solid.clipped(by: try HalfSpace(a: 1, b: 0, c: 0, d: -1))
        #expect(solid.isEmpty)
        for k in 0..<24 {
            let placed: ExactPolytope = try solid.placed(rotation: k, translation: PolytopePlacementTests.translation)
            #expect(placed.isEmpty)
            #expect(placed.faces.isEmpty)
            #expect(placed.cutCount == 1)
        }
    }
}
