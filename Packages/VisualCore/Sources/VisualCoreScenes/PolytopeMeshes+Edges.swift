// PolytopeMeshes+Edges.swift — feature R04-F04 T-R04F04-011 (lift L2; FR-R04F04-003, FR-R04F04-004, FR-R04F04-005,
// FR-R04F04-010; contract specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l2-polytope-edges.md). The
// converted vertices and the unique edges of an exact polytope as public values, and tubes along chosen edges. A
// contact region that is an edge or a vertex has no faces, so `mesh(_:)` and `edgeTubes(_:radius:sides:budget:)` draw
// nothing for it; its `points(_:)` can be drawn as a capsule or a sphere. The conversion and the edge list are the
// module's own helpers, not copies. Pure and deterministic.

import VisualCoreMath

/// One edge of an `ExactPolytope`, named by the indices of its two end points in `ExactPolytope.vertices`.
///
/// The initialiser orders the indices, so (4, 2) and (2, 4) are the same edge. Whether the pair is an edge of a given
/// polytope is checked where it is used, by ``PolytopeMeshes/edgeTubes(_:edges:radius:sides:budget:)``. Exact integers.
/// Cost: O(1) to build, compare and hash. Not stored: rebuild the list from the polytope.
public struct PolytopeEdge: Sendable, Equatable, Hashable {
    /// The lower vertex index; `first` ≤ `second` always holds. Exact; O(1).
    public let first: Int
    /// The higher vertex index. Exact; O(1).
    public let second: Int

    /// The edge between the vertices `a` and `b`, given in either order.
    ///
    /// Range: any two integers; nothing is refused here, not even a = b or an index no polytope has. Exact. Cost: O(1).
    public init(_ a: Int, _ b: Int) {
        first = min(a, b)
        second = max(a, b)
    }
}

extension PolytopeMeshes {
    /// The vertices of `polytope` as world points, in `ExactPolytope.vertices` order.
    ///
    /// Range: any polytope. A segment gives 2 points, a single point 1, an empty polytope none; the indices of
    /// ``edges(_:)`` count into this list.
    /// - Exactness: each coordinate is `Double(x) / Double(w)`, bit-equal to the positions ``mesh(_:)`` uses (relative
    ///   error below 2⁻⁵¹).
    /// - Complexity: O(V) time and memory.
    public static func points(_ polytope: ExactPolytope) -> [Vec3] {
        polytope.vertices.map(converted)
    }

    /// The edges of `polytope`, each once, sorted by `first`, then `second`.
    ///
    /// They are the pairs of neighbouring vertices of the faces, the edges
    /// ``edgeTubes(_:radius:sides:budget:)`` draws. Range: any polytope. A flat polygon's edges appear once although
    /// its two opposite faces hold them; a polytope without faces (a segment, a point, an empty one) has none.
    /// - Exactness: integer indices only, nothing rounded. Every edge has `first` < `second`.
    /// - Complexity: O(Σ k log Σ k) for the Σ k corners of all faces.
    public static func edges(_ polytope: ExactPolytope) -> [PolytopeEdge] {
        let pairs: [(Int, Int)] = uniqueEdges(polytope)
        var result: [PolytopeEdge] = []
        result.reserveCapacity(pairs.count)
        for pair in pairs { result.append(PolytopeEdge(pair.0, pair.1)) }
        return result
    }

    /// One open tube per edge in `edges`, in the given order, merged into one mesh.
    ///
    /// Each edge becomes `Mesh.tube(samples:radius:sides:caps:budget:)` without caps, from its lower to its higher
    /// vertex, and the tubes are merged with `Mesh.merged(_:budget:)`; tube k holds the vertices
    /// k · 2 · (sides + 1) and following. With `edges` = ``edges(_:)`` the result is that of
    /// ``edgeTubes(_:radius:sides:budget:)``. The tubes are open: `MeshRenderer` culls their inside.
    ///
    /// - Parameters:
    ///   - edges: edges of `polytope`, each at most once.
    ///   - radius: finite and positive, in world units.
    ///   - sides: 3…32 sides per tube.
    ///   - budget: the limit for the merged mesh.
    /// - Returns: E · 2 · (sides + 1) vertices and E · 6 · sides indices for E edges; the empty mesh for no edges.
    /// - Throws: in this order, with no mesh: `MeshError.invalidInput` for a radius that is not finite and positive,
    ///   for sides outside 3…32, and, edge by edge in the given order, for a pair that "is not an edge of the polytope"
    ///   (also an unknown index or two equal ones) or an edge that "is repeated"; `MeshError.budget` when the merged
    ///   counts exceed `budget` (checked before any tube is built); `MeshError.invalidInput` for an edge whose two
    ///   end points coincide within the curve-sample tolerance, 1e-9 × (1 + extent) per component.
    /// - Exactness: end points as in ``points(_:)``; ring positions within the rounding of `Mesh.tube`. Equal inputs
    ///   give bit-equal meshes.
    /// - Complexity: O(Σ k log Σ k + E · sides).
    public static func edgeTubes(_ polytope: ExactPolytope, edges: [PolytopeEdge], radius: Double, sides: Int,
                                 budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        guard radius.isFinite, radius > 0 else { throw .invalidInput("edge tube radius must be finite and positive") }
        guard sideRange.contains(sides) else { throw .invalidInput("edge tube sides must lie in 3…32") }
        if edges.isEmpty { return Mesh(positions: [], normals: [], uvs: [], indices: []) }
        let known: Set<PolytopeEdge> = Set(Self.edges(polytope))
        var used: Set<PolytopeEdge> = []
        for edge in edges {
            guard known.contains(edge) else {
                throw .invalidInput("(\(edge.first), \(edge.second)) is not an edge of the polytope")
            }
            guard used.insert(edge).inserted else {
                throw .invalidInput("edge (\(edge.first), \(edge.second)) is repeated")
            }
        }
        let vertexTotal: Int = edges.count * 2 * (sides + 1)
        let indexTotal: Int = edges.count * 6 * sides
        if vertexTotal > budget.maxVertices || indexTotal > budget.maxIndices {
            throw .budget(vertices: vertexTotal, indices: indexTotal, budget: budget)
        }
        let ends: [Vec3] = points(polytope)
        var tubes: [Mesh] = []
        tubes.reserveCapacity(edges.count)
        for edge in edges {
            let samples: CurveSamples = try CurveSamples(positions: [ends[edge.first], ends[edge.second]],
                                                         closed: false)
            tubes.append(try Mesh.tube(samples: samples, radius: radius, sides: sides, caps: false, budget: budget))
        }
        return try Mesh.merged(tubes, budget: budget)
    }
}
