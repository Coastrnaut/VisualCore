// PolytopeMeshes.swift — feature R03-F04 T-R03F04-003, T-R03F04-005, T-R03F04-007 (FR-R03F04-001 to FR-R03F04-006;
// research D2, D3, D4, D6; clarifications 1–4). Exact convex polytopes (R03-F03 `ExactPolytope`) become faceted
// meshes, exact chamfers and open edge tubes. Exact rational vertices are converted to `Double` once, as
// `Double(x) / Double(w)`; everything drawn is built from those converted points, so a vertex shared by several faces
// has bit-identical coordinates in every face. The chamfer stays in exact integers from start to end.
import VisualCoreMath

/// Why a polytope chamfer was refused.
public enum PolytopeMeshError: Error, Sendable, Equatable {
    /// The depth lies outside 1…32,768; the value is the refused depth.
    case depth(Int)
    /// A face of the original polytope has disappeared (fewer than 3 vertices remain on its plane), including a
    /// chamfer that shrinks the solid to a segment or a single point.
    case faceRemoved
    /// No point of the solid remains.
    case emptied
    /// The cuts already applied plus one cut per edge exceed the 64-cut limit of `ExactPolytope`, or a chamfer plane's
    /// summed coefficients leave the exact `HalfSpace` range (|a|, |b|, |c| ≤ 2¹⁵, |d| ≤ 2³⁰).
    case cutLimit
}

/// Faceted meshes, exact chamfers and edge tubes of an ``ExactPolytope``.
///
/// Pure and deterministic: equal polytopes give bit-identical results on every platform.
public enum PolytopeMeshes {
    /// The accepted chamfer depths.
    static let depthRange: ClosedRange<Int> = 1...32_768
    /// The accepted edge-tube side counts.
    static let sideRange: ClosedRange<Int> = 3...32

    /// The faceted mesh of `polytope` (clarifications 1 and 2; research D2).
    ///
    /// For each face, in ``ExactPolytope/faces`` order, its k vertices are duplicated with the face normal
    /// (the plane's (a, b, c) normalised) and k − 2 triangles fan from the face's first vertex in the stored
    /// counter-clockwise order, so they wind counter-clockwise seen from outside. Texture coordinates are planar: the
    /// position projected onto the coordinate plane least parallel to the normal (the axis with the largest |a|, |b|
    /// or |c| is dropped, the lower axis on a tie), offset by the polytope's bounding-box minimum and divided by its
    /// largest box extent, so they keep the world-unit aspect, are seam-free within a face and lie in 0…1 as
    /// `Mesh.validate` requires.
    ///
    /// - Returns: Σ k vertices (twice the edge count) and Σ (k − 2) triangles; the empty mesh for an empty polytope or
    ///   one without faces (a segment or a point). A zero-volume polygon gives its two opposite faces.
    /// - Exactness: each coordinate is `Double(x) / Double(w)` from the reduced `Int128` values (|x| < 2⁶³,
    ///   w < 2⁴⁸): at most one rounding per conversion and one for the division (relative error below 2⁻⁵¹).
    ///   Normals are unit within one rounding of the square root.
    /// - Complexity: O(V + Σ k) time and memory.
    public static func mesh(_ polytope: ExactPolytope) -> Mesh {
        var result: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        if polytope.isEmpty || polytope.faces.isEmpty { return result }
        let points: [Vec3] = polytope.vertices.map(converted)
        var low: Vec3 = points[0]
        var high: Vec3 = points[0]
        for p in points {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
        let largest: Double = max(high.x - low.x, high.y - low.y, high.z - low.z)
        let extent: Double = largest > 0 ? largest : 1
        for face in polytope.faces {
            let plane: HalfSpace = face.plane
            let normal: Vec3 = Vec3(Double(plane.a), Double(plane.b), Double(plane.c)).normalized
            let dropped: Int = dominantAxis(plane)
            let base: UInt32 = UInt32(result.positions.count)
            for index in face.vertices {
                let p: Vec3 = points[index]
                result.positions.append(p)
                result.normals.append(normal)
                result.uvs.append(planarUV(p - low, dropped: dropped, extent: extent))
            }
            for k in 1..<(face.vertices.count - 1) {
                result.indices += [base, base + UInt32(k), base + UInt32(k + 1)]
            }
        }
        return result
    }

    /// `polytope` with every edge chamfered by `depth`, exactly (clarification 3; research D3).
    ///
    /// Edges are the pairs of faces sharing at least two vertices, taken in ascending (first face, second face) index
    /// order of ``ExactPolytope/faces``. Each edge of faces a₁x + b₁y + c₁z ≤ d₁ and a₂x + b₂y + c₂z ≤ d₂ (their
    /// reduced planes) is cut by (a₁ + a₂)x + (b₁ + b₂)y + (c₁ + c₂)z ≤ d₁ + d₂ − depth: a plane between the two faces,
    /// the true bisector only when both normals have equal length. All cut planes come from the original faces, so
    /// the result is the exact intersection, independent of the cut order.
    ///
    /// - Parameter depth: 1…32,768, in the units of the plane offsets (for an axis-aligned box edge the cut removes
    ///   the corner region x + y > d₁ + d₂ − depth).
    /// - Throws: ``PolytopeMeshError/depth(_:)`` for a depth outside 1…32,768; ``PolytopeMeshError/cutLimit`` when the
    ///   existing cuts plus the edges exceed 64 (``PolytopeError/tooManyCuts`` from the clip) or a chamfer plane
    ///   leaves the `HalfSpace` range; ``PolytopeMeshError/emptied`` when no point remains (also for an empty input
    ///   and for two opposite faces of a zero-volume polygon, whose summed normal is zero and whose cut is empty);
    ///   ``PolytopeMeshError/faceRemoved`` when the result is not empty but an original face plane no longer carries
    ///   a face (for example the box [0, 4]³ at depth 2 or more, which depth 4 shrinks to the single point (2, 2, 2)).
    /// - Exactness: integer arithmetic only, nothing rounded.
    /// - Complexity: O(F² · k) to find the edges plus one ``ExactPolytope/clipped(by:)`` per edge.
    public static func chamfered(_ polytope: ExactPolytope, depth: Int) throws(PolytopeMeshError) -> ExactPolytope {
        guard depthRange.contains(depth) else { throw .depth(depth) }
        let faces: [ExactPolytope.Face] = polytope.faces
        var cuts: [HalfSpace] = []
        for first in 0..<faces.count {
            let members: Set<Int> = Set(faces[first].vertices)
            for second in (first + 1)..<faces.count {
                var shared: Int = 0
                for vertex in faces[second].vertices where members.contains(vertex) { shared += 1 }
                if shared < 2 { continue }
                cuts.append(try chamferPlane(faces[first].plane, faces[second].plane, depth: depth))
            }
        }
        var result: ExactPolytope = polytope
        for cut in cuts {
            do {
                result = try result.clipped(by: cut)
            } catch {
                throw .cutLimit
            }
        }
        if result.isEmpty { throw .emptied }
        var survivors: Set<HalfSpace> = []
        for face in result.faces { survivors.insert(face.plane) }
        for face in faces where !survivors.contains(face.plane) { throw .faceRemoved }
        return result
    }

    /// One open tube per unique edge of `polytope`, merged into one mesh (clarification 4; research D4).
    ///
    /// Edges are the vertex-index pairs (i, j) with i < j that bound a face, each once, sorted by i, then j. Each
    /// becomes `Mesh.tube(samples:radius:sides:caps:budget:)` over the two converted end points with no caps and no
    /// joint, and the tubes are merged in edge order with `Mesh.merged(_:budget:)`.
    ///
    /// - Parameters:
    ///   - radius: finite and positive, in world units.
    ///   - sides: 3…32 sides per tube.
    ///   - budget: the limit for the merged mesh.
    /// - Returns: E · 2 · (sides + 1) vertices and E · sides · 2 triangles for E edges; the empty mesh for an empty
    ///   polytope or one without faces.
    /// - Throws: `MeshError.invalidInput` for a radius that is not finite and positive, sides outside 3…32 or two end
    ///   points closer than the curve-sample tolerance; `MeshError.budget` when the merged counts exceed `budget`
    ///   (checked before any tube is built).
    /// - Exactness: end points as in ``mesh(_:)``; ring positions within the rounding of `Mesh.tube`.
    /// - Complexity: O(Σ k + E · sides).
    public static func edgeTubes(_ polytope: ExactPolytope, radius: Double, sides: Int,
                                 budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        guard radius.isFinite, radius > 0 else { throw .invalidInput("edge tube radius must be finite and positive") }
        guard sideRange.contains(sides) else { throw .invalidInput("edge tube sides must lie in 3…32") }
        let edges: [(Int, Int)] = uniqueEdges(polytope)
        if edges.isEmpty { return Mesh(positions: [], normals: [], uvs: [], indices: []) }
        let vertexTotal: Int = edges.count * 2 * (sides + 1)
        let indexTotal: Int = edges.count * 6 * sides
        if vertexTotal > budget.maxVertices || indexTotal > budget.maxIndices {
            throw .budget(vertices: vertexTotal, indices: indexTotal, budget: budget)
        }
        let points: [Vec3] = polytope.vertices.map(converted)
        var tubes: [Mesh] = []
        tubes.reserveCapacity(edges.count)
        for edge in edges {
            let samples: CurveSamples = try CurveSamples(positions: [points[edge.0], points[edge.1]], closed: false)
            tubes.append(try Mesh.tube(samples: samples, radius: radius, sides: sides, caps: false, budget: budget))
        }
        return try Mesh.merged(tubes, budget: budget)
    }

    // MARK: - Helpers

    /// The rational point as `Double(x) / Double(w)` per coordinate (clarification 2). Cost: O(1).
    static func converted(_ point: RationalPoint) -> Vec3 {
        let w: Double = Double(point.w)
        return Vec3(Double(point.x) / w, Double(point.y) / w, Double(point.z) / w)
    }

    /// The axis (0 = x, 1 = y, 2 = z) with the largest |coefficient| of the plane normal, the lower one on a tie.
    static func dominantAxis(_ plane: HalfSpace) -> Int {
        let ax: Int64 = abs(Int64(plane.a))
        let by: Int64 = abs(Int64(plane.b))
        let cz: Int64 = abs(Int64(plane.c))
        if ax >= by && ax >= cz { return 0 }
        return by >= cz ? 1 : 2
    }

    /// The planar texture coordinate of `offset` (position minus box minimum) with axis `dropped` removed.
    static func planarUV(_ offset: Vec3, dropped: Int, extent: Double) -> Vec2 {
        switch dropped {
        case 0: return Vec2(offset.y / extent, offset.z / extent)
        case 1: return Vec2(offset.x / extent, offset.z / extent)
        default: return Vec2(offset.x / extent, offset.y / extent)
        }
    }

    /// The chamfer half-space of two adjacent face planes (clarification 3).
    static func chamferPlane(_ p: HalfSpace, _ q: HalfSpace, depth: Int) throws(PolytopeMeshError) -> HalfSpace {
        let a: Int64 = Int64(p.a) + Int64(q.a)
        let b: Int64 = Int64(p.b) + Int64(q.b)
        let c: Int64 = Int64(p.c) + Int64(q.c)
        let d: Int64 = p.d + q.d - Int64(depth)
        // Opposite faces sharing two vertices are the two sides of a flat polygon: d₁ + d₂ = 0, so 0 ≤ −depth is empty.
        if a == 0 && b == 0 && c == 0 { throw .emptied }
        let limit: Int64 = HalfSpace.coefficientLimit
        for value in [a, b, c] where value > limit || value < -limit { throw .cutLimit }
        guard d <= HalfSpace.offsetLimit, d >= -HalfSpace.offsetLimit else { throw .cutLimit }
        do {
            return try HalfSpace(a: Int32(a), b: Int32(b), c: Int32(c), d: d)
        } catch {
            throw .cutLimit
        }
    }

    /// The unique vertex-index edges (i < j) of the faces' boundaries, sorted by i, then j. Cost: O(Σ k log Σ k).
    static func uniqueEdges(_ polytope: ExactPolytope) -> [(Int, Int)] {
        var seen: Set<Int> = []
        var edges: [(Int, Int)] = []
        let width: Int = max(1, polytope.vertices.count)
        for face in polytope.faces {
            let ring: [Int] = face.vertices
            for k in 0..<ring.count {
                let u: Int = ring[k]
                let v: Int = ring[(k + 1) % ring.count]
                let i: Int = min(u, v)
                let j: Int = max(u, v)
                if seen.insert(i * width + j).inserted { edges.append((i, j)) }
            }
        }
        edges.sort { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 < $1.1 }
        return edges
    }
}
