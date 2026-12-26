// ExactPolytope+Contact — feature R04-F03 K1 (FR-R04F03-001, FR-R04F03-002, FR-R04F03-009, FR-R04F03-011;
// SC-R04F03-001; clarification Q2; research N1, N2).
//
// The contact of two exact polytopes P and Q is decided from the canonical form of P ∩ Q, which is P cut by every plane
// of Q (box and cuts, up to 70) on the internal path `ExactPolytope.cut(by:)` without the 64-cut guard: at most 140
// planes for inputs built by `init(boxMin:boxMax:)`, `clipped(by:)` and `placed(...)`. Every vertex of P ∩ Q lies in
// P's box, so R03-F03's overflow proof (ExactPolytope.swift header, every intermediate below 2¹¹¹) holds for any number
// of planes; the plane count bounds only the cost. Class rule (exact, no tolerance): 0 vertices disjoint, 1 vertex, 2
// edge; 3 or more with a pair of opposite reduced face planes (a, b, c, d) and (−a, −b, −c, −d) face (the region is
// flat); otherwise overlap (positive volume).

/// How two convex solids meet, decided exactly from their intersection.
///
/// Range: the five cases below; `rawValue` is the code in the canonical bytes (0 … 4). Exact: decided by the vertex
/// count and the face planes of the canonical intersection, never by a tolerance. Cost: O(1) to read.
public enum ContactClass: Int, Sendable, Equatable, CaseIterable {
    /// No common point (the intersection is empty).
    case disjoint = 0
    /// The solids share exactly one point.
    case vertex = 1
    /// The solids share a segment of positive length and nothing more.
    case edge = 2
    /// The solids share a flat polygon (3 or more vertices on one plane) and no volume.
    case face = 3
    /// The solids share a region of positive volume.
    case overlap = 4
}

/// The exact contact of two ``ExactPolytope`` values: the class and the shared region.
///
/// Range: every pair of valid polytopes (no refusal; the intersection path accepts any plane count, 140 for inputs
/// built by the public initialiser, ``ExactPolytope/clipped(by:)`` and placement). Exact: the region is the canonical
/// polytope of the intersection, so `PolytopeContact(p, q) == PolytopeContact(q, p)`. Cost: O(Q · (V·P + V²)) for the
/// Q planes of the second solid, P ≤ 140 planes and V vertices of the running intersection; a few milliseconds for two
/// 64-cut solids on the host.
public struct PolytopeContact: Sendable, Equatable {
    /// The contact class (disjoint, vertex, edge, face or overlap).
    public let contactClass: ContactClass
    /// The exact intersection of the two solids in canonical form; empty when ``contactClass`` is `.disjoint`. Its
    /// cut count is the sum of the first solid's cuts and the second solid's planes, so a further
    /// ``ExactPolytope/clipped(by:)`` is refused with ``PolytopeError/tooManyCuts`` once that sum reaches 64.
    public let region: ExactPolytope

    /// The contact of `first` and `second`, exactly; independent of the argument order.
    ///
    /// Never throws and never traps for valid polytopes (overflow proof in the file header). Cost: see the type.
    public init(_ first: ExactPolytope, _ second: ExactPolytope) {
        let region: ExactPolytope = first.intersection(with: second)
        self.contactClass = PolytopeContact.classify(region)
        self.region = region
    }

    /// The canonical bytes of this result: the class code as a little-endian `Int64`, then
    /// ``ExactPolytope/canonicalBytes()`` of ``region``. A fixture hash is `StableHash.sha256Hex` over the
    /// concatenated bytes of its pairs in order.
    ///
    /// - Throws: ``PolytopeError/hashRange`` (unreachable under the limits). Cost: O(V + F).
    public func canonicalBytes() throws(PolytopeError) -> [UInt8] {
        var bytes: [UInt8] = []
        let code: UInt64 = UInt64(contactClass.rawValue)
        for shift in 0..<8 { bytes.append(UInt8(truncatingIfNeeded: code >> (UInt64(shift) * 8))) }
        bytes.append(contentsOf: try region.canonicalBytes())
        return bytes
    }

    /// The class of a canonical intersection by the rule in the file header. Cost: O(F log F).
    static func classify(_ region: ExactPolytope) -> ContactClass {
        switch region.vertices.count {
        case 0: return .disjoint
        case 1: return .vertex
        case 2: return .edge
        default: break
        }
        var planes: Set<HalfSpace> = []
        for face in region.faces { planes.insert(face.plane) }
        for plane in planes {
            // Reduced coefficients obey |a|, |b|, |c| ≤ 2¹⁵ and |d| ≤ 2³⁰, so negation cannot overflow.
            let opposite: HalfSpace = HalfSpace(unchecked: -plane.a, -plane.b, -plane.c, -plane.d)
            if planes.contains(opposite) { return .face }
        }
        return .overlap
    }
}

extension ExactPolytope {
    /// The planes the contact path accepts at most for inputs built by the public API: 2 × (6 + 64) = 140.
    static let contactPlaneLimit: Int = 140

    /// This polytope cut by every plane of `other` in order on the unguarded internal path (`cut(by:)`); exact.
    /// Cost: O(other.planes.count · (V·P + V²)). A K1 region passed in again is accepted (plan O1): every vertex
    /// still lies in the first box, so the overflow proof holds and only the cost grows with its plane count.
    func intersection(with other: ExactPolytope) -> ExactPolytope {
        var result: ExactPolytope = self
        for plane in other.planes { result = result.cut(by: plane) }
        return result
    }
}
