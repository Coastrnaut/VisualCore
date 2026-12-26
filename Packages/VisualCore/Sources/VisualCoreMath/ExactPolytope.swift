// ExactPolytope.swift — feature R03-F03 T-R03F03-007 (FR-R03F03-007 to FR-R03F03-009; SC-R03F03-004; clarifications
// Q4 and Q5; research D4, D5). An exact convex polytope: an axis-aligned integer box clipped by up to 64 integer
// half-spaces a·x + b·y + c·z ≤ d. Nothing is rounded: every vertex is the point where three planes meet, computed by
// Cramer's rule as three numerators and one positive denominator in `Int128`, and every predicate is the exact sign of
// a·X + b·Y + c·Z − d·W (the 4 × 4 determinant of the three defining planes and the tested plane, up to the positive
// factor of the denominator). Degeneracies are decided exactly: a plane through a vertex adds no vertex, a plane
// equal to a face changes nothing, duplicate vertices merge, faces with fewer than 3 distinct vertices (zero area) are
// dropped and a plane that removes everything leaves the empty polytope. The canonical bytes hashed by `hash()` follow
// clarification 5.
//
// Overflow proof (all magnitudes, with A = 2¹⁵ the coefficient limit, Δ = 2³⁰ the offset limit, and box coordinates
// |x|, |y|, |z| ≤ 2¹⁵ so that box planes obey the same limits):
// 1. The denominator D = det(n₁, n₂, n₃) of three plane normals is a sum of 6 products of 3 coefficients:
//    |D| ≤ 6·A³ = 6·2⁴⁵ < 2⁴⁸.
// 2. A numerator replaces one normal column by the offsets: 6 products of A·A·Δ, so |X|, |Y|, |Z| ≤ 6·2⁶⁰ < 2⁶³.
//    Dividing out the greatest common divisor only shrinks them, so every stored vertex keeps these bounds.
// 3. A predicate a·X + b·Y + c·Z − d·W is at most 3·A·6·2⁶⁰ + Δ·6·2⁴⁵ = 18·2⁷⁵ + 6·2⁷⁵ = 24·2⁷⁵ < 2⁸⁰ < 2⁸².
// 4. A rational comparison X₁·W₂ against X₂·W₁ is at most 6·2⁶⁰ · 6·2⁴⁵ = 36·2¹⁰⁵ < 2¹¹¹.
// 5. Normal cross products and the orientation determinant det(n_H, n_F, n_G) use only coefficients: ≤ 2·A² = 2³¹ and
//    ≤ 6·A³ < 2⁴⁸.
// Every intermediate value is therefore below 2¹¹¹, far inside `Int128` (2¹²⁷); no operation can trap. Every vertex
// lies in the starting box, so |X| ≤ 2¹⁵·W < 2¹⁵·2⁴⁸ = 2⁶³ and the reduced point always fits four `Int64` for the hash
// (`PolytopeError.hashRange` is a guard that the stated limits make unreachable).

/// A closed half-space a·x + b·y + c·z ≤ d with integer coefficients, the cutting tool of ``ExactPolytope``.
///
/// Range: |a|, |b|, |c| ≤ 32,768 (2¹⁵), not all zero, and |d| ≤ 2³⁰ (``coefficientLimit``, ``offsetLimit``). Exact:
/// stored as given, never scaled or rounded. Cost: O(1) to build.
public struct HalfSpace: Sendable, Equatable, Hashable {
    /// The largest accepted |a|, |b| and |c|: 32,768 (2¹⁵).
    public static let coefficientLimit: Int64 = 32_768
    /// The largest accepted |d|: 1,073,741,824 (2³⁰).
    public static let offsetLimit: Int64 = 1 << 30

    /// The x coefficient of the outward normal, |a| ≤ 2¹⁵.
    public let a: Int32
    /// The y coefficient of the outward normal, |b| ≤ 2¹⁵.
    public let b: Int32
    /// The z coefficient of the outward normal, |c| ≤ 2¹⁵.
    public let c: Int32
    /// The offset, |d| ≤ 2³⁰; the inside is a·x + b·y + c·z ≤ d.
    public let d: Int64

    /// The half-space a·x + b·y + c·z ≤ d, checked against the exact range.
    ///
    /// - Throws: ``PolytopeError/zeroNormal`` when a = b = c = 0; ``PolytopeError/coefficient`` when |a|, |b| or |c|
    ///   exceeds 2¹⁵ or |d| exceeds 2³⁰. Cost: O(1).
    public init(a: Int32, b: Int32, c: Int32, d: Int64) throws(PolytopeError) {
        let limit: Int64 = HalfSpace.coefficientLimit
        for value in [Int64(a), Int64(b), Int64(c)] where value > limit || value < -limit { throw .coefficient }
        guard d <= HalfSpace.offsetLimit, d >= -HalfSpace.offsetLimit else { throw .coefficient }
        guard a != 0 || b != 0 || c != 0 else { throw .zeroNormal }
        self.init(unchecked: a, b, c, d)
    }

    /// A half-space whose coefficients the caller has already checked (box planes and reduced faces).
    init(unchecked a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) {
        self.a = a
        self.b = b
        self.c = c
        self.d = d
    }

    /// The same half-space with a, b, c and d divided by their greatest common divisor: the unique primitive form of
    /// the plane and its inside, so geometrically equal half-spaces compare equal. Cost: O(log 2³⁰).
    var reduced: HalfSpace {
        var g: Int64 = ExactPolytope.gcd(Int64(a).magnitude, Int64(b).magnitude)
        g = ExactPolytope.gcd(UInt64(g), Int64(c).magnitude)
        g = ExactPolytope.gcd(UInt64(g), d.magnitude)
        if g <= 1 { return self }
        return HalfSpace(unchecked: Int32(Int64(a) / g), Int32(Int64(b) / g), Int32(Int64(c) / g), d / g)
    }

    /// The normal (a, b, c) widened to `Int64`.
    var normal: (Int64, Int64, Int64) { (Int64(a), Int64(b), Int64(c)) }

    /// True when this plane is ordered before `other` lexicographically by (a, b, c, d): the canonical face order.
    func precedes(_ other: HalfSpace) -> Bool {
        if a != other.a { return a < other.a }
        if b != other.b { return b < other.b }
        if c != other.c { return c < other.c }
        return d < other.d
    }
}

/// An exact rational point (x / w, y / w, z / w) in homogeneous integer coordinates.
///
/// Range: w > 0; for a vertex of an ``ExactPolytope``, w < 2⁴⁸ and |x|, |y|, |z| < 2⁶³. Exact: always stored reduced
/// (the greatest common divisor of x, y, z and w is 1), so two equal points have equal fields. Cost: O(1) to read.
public struct RationalPoint: Sendable, Equatable, Hashable {
    /// The x numerator.
    public let x: Int128
    /// The y numerator.
    public let y: Int128
    /// The z numerator.
    public let z: Int128
    /// The common denominator, always positive.
    public let w: Int128

    /// The point (x / w, y / w, z / w) normalised to w > 0 and reduced by the greatest common divisor; `w` must not be
    /// zero. Cost: O(log |w|).
    init(reducing x: Int128, _ y: Int128, _ z: Int128, _ w: Int128) {
        precondition(w != 0, "RationalPoint needs a non-zero denominator")
        let sign: Int128 = w < 0 ? -1 : 1
        var g: UInt128 = ExactPolytope.gcd(x.magnitude, y.magnitude)
        g = ExactPolytope.gcd(g, z.magnitude)
        g = ExactPolytope.gcd(g, w.magnitude)
        let divisor: Int128 = Int128(g) * sign
        self.x = x / divisor
        self.y = y / divisor
        self.z = z / divisor
        self.w = w / divisor
    }

    /// True when this point precedes `other` by exact rational comparison of x, then y, then z (cross-multiplied
    /// numerators below 2¹¹¹, overflow proof step 4). Cost: O(1).
    func precedes(_ other: RationalPoint) -> Bool {
        let lx: Int128 = x * other.w, rx: Int128 = other.x * w
        if lx != rx { return lx < rx }
        let ly: Int128 = y * other.w, ry: Int128 = other.y * w
        if ly != ry { return ly < ry }
        return z * other.w < other.z * w
    }
}

/// Why an exact polytope operation was refused.
public enum PolytopeError: Error, Sendable, Equatable {
    /// A half-space with a = b = c = 0.
    case zeroNormal
    /// A coefficient beyond the exact range: |a|, |b| or |c| > 2¹⁵ or |d| > 2³⁰.
    case coefficient
    /// A cut beyond the 64th (``ExactPolytope`` bounds every product by allowing at most 64 cuts).
    case tooManyCuts
    /// A starting box with min ≥ max on some axis or a coordinate beyond ±2¹⁵.
    case box
    /// A reduced vertex whose numerators or denominator do not fit `Int64` for the canonical bytes (unreachable under
    /// the stated limits; kept as a guard).
    case hashRange
}

/// An exact convex polytope: an axis-aligned integer box clipped by at most 64 ``HalfSpace``s.
///
/// Range: box coordinates within ±2¹⁵, cut coefficients within the ``HalfSpace`` limits, at most ``maximumCuts`` cuts.
/// Exact: vertices are rational points from plane triples by Cramer's rule in `Int128`; every side test is an exact
/// integer sign (no tolerance anywhere). The result is the exact closed set, so a cut may leave a polygon, a segment or
/// a single point (zero volume, still not empty); ``isEmpty`` is true only when no point remains. Values are canonical:
/// vertices are sorted by exact rational comparison and faces by their reduced plane, so two polytopes describing the
/// same set are equal (`==` compares ``vertices`` and ``faces`` only, not the cut history) and hash alike.
public struct ExactPolytope: Sendable, Equatable {
    /// A face: a reduced plane of the polytope and its vertices in counter-clockwise order seen from outside.
    ///
    /// Range: at least 3 distinct vertices (zero-area faces are dropped). Exact: `plane` is the cutting or box plane
    /// divided by the greatest common divisor of its coefficients; `vertices` index ``ExactPolytope/vertices`` and
    /// start at the smallest index.
    public struct Face: Sendable, Equatable {
        /// The plane the face lies on, in reduced form, with the polytope on its inside.
        public let plane: HalfSpace
        /// Indices into ``ExactPolytope/vertices``, counter-clockwise around the outward normal.
        public let vertices: [Int]
    }

    /// The most cuts one polytope accepts: 64.
    static let maximumCuts: Int = 64

    /// The box planes followed by the cuts in the order applied (internal for R04-F03's contact and placement).
    let planes: [HalfSpace]
    /// The canonical vertices.
    private let points: [RationalPoint]
    /// For each vertex, the indices of every plane in `planes` it lies on (ascending).
    private let incidence: [[Int]]
    /// The canonical faces.
    private let faceList: [Face]
    /// How many cuts have been applied: 0 … 64 for a cut solid; an R04-F03 contact region adds the other solid's.
    let cutCount: Int

    /// The box [minX, maxX] × [minY, maxY] × [minZ, maxZ]: 8 vertices and 6 faces.
    ///
    /// - Throws: ``PolytopeError/box`` when min ≥ max on an axis or a coordinate lies beyond ±2¹⁵ (32,768).
    ///   Cost: O(1).
    public init(boxMin: (Int32, Int32, Int32), boxMax: (Int32, Int32, Int32)) throws(PolytopeError) {
        let lows: [Int64] = [Int64(boxMin.0), Int64(boxMin.1), Int64(boxMin.2)]
        let highs: [Int64] = [Int64(boxMax.0), Int64(boxMax.1), Int64(boxMax.2)]
        let limit: Int64 = HalfSpace.coefficientLimit
        for axis in 0..<3 {
            guard lows[axis] < highs[axis], lows[axis] >= -limit, highs[axis] <= limit else { throw .box }
        }
        let boxPlanes: [HalfSpace] = [
            HalfSpace(unchecked: 1, 0, 0, highs[0]), HalfSpace(unchecked: -1, 0, 0, -lows[0]),
            HalfSpace(unchecked: 0, 1, 0, highs[1]), HalfSpace(unchecked: 0, -1, 0, -lows[1]),
            HalfSpace(unchecked: 0, 0, 1, highs[2]), HalfSpace(unchecked: 0, 0, -1, -lows[2]),
        ]
        var corners: [RationalPoint] = []
        for x in [lows[0], highs[0]] {
            for y in [lows[1], highs[1]] {
                for z in [lows[2], highs[2]] {
                    corners.append(RationalPoint(reducing: Int128(x), Int128(y), Int128(z), 1))
                }
            }
        }
        self = ExactPolytope.rebuilt(points: corners, planes: boxPlanes, cutCount: 0)
    }

    private init(planes: [HalfSpace], points: [RationalPoint], incidence: [[Int]], faces: [Face], cutCount: Int) {
        self.planes = planes
        self.points = points
        self.incidence = incidence
        self.faceList = faces
        self.cutCount = cutCount
    }

    /// True when no point remains (a cut removed everything). Cost: O(1).
    public var isEmpty: Bool { points.isEmpty }

    /// The vertices, sorted by exact rational comparison of x, then y, then z; each appears once. Cost: O(1).
    public var vertices: [RationalPoint] { points }

    /// The faces with at least 3 distinct vertices, sorted by their reduced plane (a, b, c, d); one face per geometric
    /// plane, however many cuts coincide with it. Cost: O(1).
    public var faces: [Face] { faceList }

    /// This polytope intersected with `h`, exactly.
    ///
    /// Each vertex is classified by the exact sign of a·x + b·y + c·z − d·w; vertices inside or on the plane stay; each
    /// edge (two vertices whose shared planes include two non-parallel ones) with one end strictly inside and one
    /// strictly outside gains the vertex where its two shared planes meet `h`; equal points merge; faces are rebuilt
    /// from the plane incidences and the cut plane's face appears when it has 3 or more vertices. A cut that misses,
    /// touches a vertex or equals a face leaves an equal polytope (it still counts as a cut).
    ///
    /// - Throws: ``PolytopeError/tooManyCuts`` for a 65th cut (also on an empty polytope).
    /// - Complexity: O(V·P + V² + Σ k²) for V vertices, P ≤ 70 planes and faces of k vertices; at most a few hundred
    ///   thousand `Int128` operations at 64 cuts.
    public func clipped(by h: HalfSpace) throws(PolytopeError) -> ExactPolytope {
        guard cutCount < ExactPolytope.maximumCuts else { throw .tooManyCuts }
        return cut(by: h)
    }

    /// This polytope intersected with `h` without the 64-cut guard: the body of ``clipped(by:)``, also used by the
    /// R04-F03 contact path (at most 140 planes). Exact; cost as ``clipped(by:)``.
    func cut(by h: HalfSpace) -> ExactPolytope {
        let allPlanes: [HalfSpace] = planes + [h]
        if points.isEmpty {
            return ExactPolytope(planes: allPlanes, points: [], incidence: [], faces: [], cutCount: cutCount + 1)
        }
        var signs: [Int] = []
        signs.reserveCapacity(points.count)
        for point in points { signs.append(Int(ExactPolytope.side(h, point).signum())) }
        var kept: [RationalPoint] = []
        for index in 0..<points.count where signs[index] <= 0 { kept.append(points[index]) }
        for inner in 0..<points.count where signs[inner] < 0 {
            for outer in 0..<points.count where signs[outer] > 0 {
                guard let edge = edgePlanes(incidence[inner], incidence[outer]) else { continue }
                // The edge line meets h strictly between its ends, so the three normals are independent (D ≠ 0).
                if let point = ExactPolytope.meet(planes[edge.0], planes[edge.1], h) { kept.append(point) }
            }
        }
        return ExactPolytope.rebuilt(points: kept, planes: allPlanes, cutCount: cutCount + 1)
    }

    /// The SHA-256 of the canonical bytes (clarification 5), as 64 lower-case hexadecimal digits.
    ///
    /// Layout, every value a little-endian `Int64`: the vertex count and the face count (they make the split between
    /// the two lists unambiguous); then each vertex in ``vertices`` order as x, y, z, w (reduced, w > 0); then each
    /// face in ``faces`` order as its reduced plane a, b, c, d. The empty polytope hashes 16 zero bytes.
    ///
    /// - Throws: ``PolytopeError/hashRange`` when a reduced vertex does not fit `Int64` (unreachable under the limits).
    /// - Complexity: O(V + F) bytes, 32 per vertex and per face.
    public func hash() throws(PolytopeError) -> String {
        StableHash.sha256Hex(try canonicalBytes())
    }

    /// The canonical bytes that ``hash()`` digests (layout in ``hash()``), for callers that hash several results
    /// together.
    ///
    /// - Throws: ``PolytopeError/hashRange`` when a reduced vertex does not fit `Int64` (unreachable under the limits).
    /// - Complexity: O(V + F); 16 + 32 · (V + F) bytes.
    public func canonicalBytes() throws(PolytopeError) -> [UInt8] {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(16 + 32 * (points.count + faceList.count))
        ExactPolytope.append(Int64(points.count), to: &bytes)
        ExactPolytope.append(Int64(faceList.count), to: &bytes)
        for point in points {
            for value in [point.x, point.y, point.z, point.w] {
                guard let narrow = Int64(exactly: value) else { throw .hashRange }
                ExactPolytope.append(narrow, to: &bytes)
            }
        }
        for face in faceList {
            let p: HalfSpace = face.plane
            for value in [Int64(p.a), Int64(p.b), Int64(p.c), p.d] { ExactPolytope.append(value, to: &bytes) }
        }
        return bytes
    }

    /// Polytopes are equal when their canonical vertices and faces are equal; the cut history is ignored.
    public static func == (lhs: ExactPolytope, rhs: ExactPolytope) -> Bool {
        lhs.points == rhs.points && lhs.faceList == rhs.faceList
    }

    // MARK: - Exact kernels

    /// The canonical polytope on `points` bounded by `planes`: points sorted and merged, incidences found, faces
    /// rebuilt and ordered. Cost: O(V log V + V·P + Σ k²·t²) with t the planes per vertex.
    static func rebuilt(points raw: [RationalPoint], planes: [HalfSpace], cutCount: Int) -> ExactPolytope {
        let sorted: [RationalPoint] = raw.sorted { $0.precedes($1) }
        var points: [RationalPoint] = []
        for point in sorted where points.last != point { points.append(point) }
        var incidence: [[Int]] = []
        var onPlane: [[Int]] = Array(repeating: [], count: planes.count)
        for (vertexIndex, point) in points.enumerated() {
            var tight: [Int] = []
            for (planeIndex, plane) in planes.enumerated() where side(plane, point) == 0 {
                tight.append(planeIndex)
                onPlane[planeIndex].append(vertexIndex)
            }
            incidence.append(tight)
        }
        var seen: Set<HalfSpace> = []
        var faces: [Face] = []
        for planeIndex in 0..<planes.count where onPlane[planeIndex].count >= 3 {
            let key: HalfSpace = planes[planeIndex].reduced
            if seen.contains(key) { continue }
            seen.insert(key)
            let ring: [Int] = cycle(onPlane[planeIndex], face: planes[planeIndex], planes: planes,
                                    incidence: incidence)
            faces.append(Face(plane: key, vertices: ring))
        }
        faces.sort { $0.plane.precedes($1.plane) }
        return ExactPolytope(planes: planes, points: points, incidence: incidence, faces: faces, cutCount: cutCount)
    }

    /// The vertices of one face in counter-clockwise order around its outward normal, starting at the smallest index.
    ///
    /// Two vertices of a face are neighbours exactly when they share two planes with non-parallel normals (the
    /// smallest face of a convex polytope holding both is then an edge), so every face vertex has exactly two
    /// neighbours. The direction is exact: for an edge u → v on face F with a non-parallel shared plane G, any plane H
    /// through u but not v satisfies n_H · (v − u) < 0, and the traversal is counter-clockwise exactly when it runs
    /// along n_F × n_G, that is when det(n_H, n_F, n_G) < 0 (integers below 2⁴⁸). Cost: O(k²·t²).
    private static func cycle(_ members: [Int], face: HalfSpace, planes: [HalfSpace], incidence: [[Int]]) -> [Int] {
        var neighbours: [Int: [Int]] = [:]
        for u in members {
            var list: [Int] = []
            for v in members where v != u && sharesEdge(incidence[u], incidence[v], planes: planes) { list.append(v) }
            precondition(list.count == 2, "a face vertex of a convex polytope has two neighbours on the face")
            neighbours[u] = list
        }
        let start: Int = members[0]
        let pair: [Int] = neighbours[start] ?? []
        var previous: Int = start
        var current: Int = isCounterClockwise(from: start, to: pair[0], face: face, planes: planes,
                                              incidence: incidence) ? pair[0] : pair[1]
        var ring: [Int] = [start]
        while current != start && ring.count < members.count {
            ring.append(current)
            let next: [Int] = neighbours[current] ?? []
            let step: Int = next[0] == previous ? next[1] : next[0]
            previous = current
            current = step
        }
        precondition(ring.count == members.count && current == start, "a face boundary is one closed cycle")
        return ring
    }

    /// True when the edge u → v runs counter-clockwise around the outward normal of `face` (see `cycle`). Cost: O(t²).
    private static func isCounterClockwise(from u: Int, to v: Int, face: HalfSpace, planes: [HalfSpace],
                                           incidence: [[Int]]) -> Bool {
        let shared: [Int] = incidence[u].filter { incidence[v].contains($0) }
        var g: (Int64, Int64, Int64) = face.normal
        for index in shared where !isZero(cross(planes[index].normal, face.normal)) {
            g = planes[index].normal
            break
        }
        var h: (Int64, Int64, Int64) = face.normal
        for index in incidence[u] where !incidence[v].contains(index) {
            h = planes[index].normal
            break
        }
        let n: (Int64, Int64, Int64) = cross(face.normal, g)
        let orientation: Int64 = h.0 * n.0 + h.1 * n.1 + h.2 * n.2
        return orientation < 0
    }

    /// True when vertices with plane incidences `u` and `v` share two planes with non-parallel normals. Cost: O(t²).
    private static func sharesEdge(_ u: [Int], _ v: [Int], planes: [HalfSpace]) -> Bool {
        let shared: [Int] = u.filter { v.contains($0) }
        if shared.count < 2 { return false }
        for i in 0..<shared.count {
            for j in (i + 1)..<shared.count where !isZero(cross(planes[shared[i]].normal, planes[shared[j]].normal)) {
                return true
            }
        }
        return false
    }

    /// The first pair of shared, non-parallel planes of two vertices, nil when they do not span an edge. Cost: O(t²).
    private func edgePlanes(_ u: [Int], _ v: [Int]) -> (Int, Int)? {
        let shared: [Int] = u.filter { v.contains($0) }
        if shared.count < 2 { return nil }
        for i in 0..<shared.count {
            for j in (i + 1)..<shared.count where !ExactPolytope.isZero(ExactPolytope.cross(
                planes[shared[i]].normal, planes[shared[j]].normal)) {
                return (shared[i], shared[j])
            }
        }
        return nil
    }

    /// The point where three planes meet, by Cramer's rule in `Int128` (|D| < 2⁴⁸, numerators < 2⁶³; overflow proof
    /// steps 1–2); nil when the normals are dependent. Cost: O(1).
    static func meet(_ p: HalfSpace, _ q: HalfSpace, _ r: HalfSpace) -> RationalPoint? {
        let pa: Int128 = Int128(p.a), pb: Int128 = Int128(p.b), pc: Int128 = Int128(p.c), pd: Int128 = Int128(p.d)
        let qa: Int128 = Int128(q.a), qb: Int128 = Int128(q.b), qc: Int128 = Int128(q.c), qd: Int128 = Int128(q.d)
        let ra: Int128 = Int128(r.a), rb: Int128 = Int128(r.b), rc: Int128 = Int128(r.c), rd: Int128 = Int128(r.d)
        let det: Int128 = det3(pa, pb, pc, qa, qb, qc, ra, rb, rc)
        if det == 0 { return nil }
        let x: Int128 = det3(pd, pb, pc, qd, qb, qc, rd, rb, rc)
        let y: Int128 = det3(pa, pd, pc, qa, qd, qc, ra, rd, rc)
        let z: Int128 = det3(pa, pb, pd, qa, qb, qd, ra, rb, rd)
        return RationalPoint(reducing: x, y, z, det)
    }

    /// The 3 × 3 determinant of the rows (a, b, c), (d, e, f), (g, h, i) by cofactor expansion. Cost: O(1).
    private static func det3(_ a: Int128, _ b: Int128, _ c: Int128, _ d: Int128, _ e: Int128, _ f: Int128,
                             _ g: Int128, _ h: Int128, _ i: Int128) -> Int128 {
        let first: Int128 = a * (e * i - f * h)
        let second: Int128 = b * (d * i - f * g)
        let third: Int128 = c * (d * h - e * g)
        return first - second + third
    }

    /// a·X + b·Y + c·Z − d·W for `point`: negative inside, zero on, positive outside the plane (w > 0), below 2⁸⁰
    /// (overflow proof step 3). Cost: O(1).
    static func side(_ h: HalfSpace, _ point: RationalPoint) -> Int128 {
        let ax: Int128 = Int128(h.a) * point.x
        let by: Int128 = Int128(h.b) * point.y
        let cz: Int128 = Int128(h.c) * point.z
        return ax + by + cz - Int128(h.d) * point.w
    }

    /// The cross product of two integer normals (components ≤ 2³¹). Cost: O(1).
    private static func cross(_ n: (Int64, Int64, Int64), _ m: (Int64, Int64, Int64)) -> (Int64, Int64, Int64) {
        (n.1 * m.2 - n.2 * m.1, n.2 * m.0 - n.0 * m.2, n.0 * m.1 - n.1 * m.0)
    }

    private static func isZero(_ v: (Int64, Int64, Int64)) -> Bool { v.0 == 0 && v.1 == 0 && v.2 == 0 }

    /// Appends `value` as 8 little-endian bytes.
    private static func append(_ value: Int64, to bytes: inout [UInt8]) {
        let bits: UInt64 = UInt64(bitPattern: value)
        for shift in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: bits >> (UInt64(shift) * 8))) }
    }

    /// The greatest common divisor of two magnitudes (Euclid); gcd(0, 0) = 0.
    static func gcd(_ a: UInt128, _ b: UInt128) -> UInt128 {
        var m: UInt128 = a, n: UInt128 = b
        while n != 0 { (m, n) = (n, m % n) }
        return m
    }

    /// The greatest common divisor of two 64-bit magnitudes as a non-negative `Int64` (inputs ≤ 2³⁰ here).
    static func gcd(_ a: UInt64, _ b: UInt64) -> Int64 {
        var m: UInt64 = a, n: UInt64 = b
        while n != 0 { (m, n) = (n, m % n) }
        return Int64(m)
    }
}
