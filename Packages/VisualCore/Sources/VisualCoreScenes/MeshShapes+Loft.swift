// MeshShapes+Loft.swift — feature R04-F04 T-R04F04-017 (lift L4; FR-R04F04-008, FR-R04F04-009, FR-R04F04-010; contract
// specs/r04-f04-procedural-surface-ribbon-and-shape/contracts/l4-loft.md). The flat side wall between two point loops
// of equal count: light shafts from a lamp-side outline to its shadow, and penumbra bands. Unlike `Mesh.surface` it
// keeps every corner sharp (each quad has its own four vertices), and unlike `Mesh.revolution` the loops need not be
// round. Pure and deterministic.

import VisualCoreMath

extension Mesh {
    /// The wall of flat quads that joins `lower` to `upper`, point by point; no caps.
    ///
    /// For n points per loop there are q = n quads when `closed`, else q = n − 1. Quad k has the corners a = lower[k],
    /// b = lower[k + 1], c = upper[k + 1], d = upper[k] (indices modulo n) as four vertices of its own, the triangles
    /// (a, b, c) and (a, c, d), and the one normal normalize((b − a) × (d − a)). Texture u is the fraction of the lower
    /// loop's length at a and b (exactly 1 at the end of the last quad), v is 0 on `lower` and 1 on `upper`.
    ///
    /// Facing: the wall is seen from the side (b − a) × (d − a) points to, and `MeshRenderer` culls the other side. For
    /// a shaft that rises along +y, a lower loop running counter-clockwise seen from above faces outward. The caller
    /// chooses the loop direction. In a quad that is not flat the normal is that of the triangle (a, b, d), and the
    /// triangle (a, c, d) is lit with it too.
    ///
    /// - Parameters:
    ///   - lower: the first loop, finite points, no two neighbours equal; at least 2 points, 3 when `closed`.
    ///   - upper: the second loop, as many points as `lower`, also finite and without equal neighbours.
    ///   - closed: whether the last point joins back to the first (do not repeat the first point).
    ///   - budget: the limit for 4 · q vertices and 6 · q indices.
    /// - Returns: 4 · q vertices and 6 · q indices; an open surface.
    /// - Throws: in this order, with no mesh: `MeshError.invalidInput` for loops of different count, too few points or
    ///   a non-finite point; `MeshError.budget` when the counts exceed `budget`, before anything is built;
    ///   `MeshError.invalidInput` for a lower loop whose length is not finite (points about 1e155 or more apart
    ///   overflow it), and for a quad in which either triangle has no area, naming the quad: |(b − a) × (d − a)| or
    ///   |(c − a) × (d − a)| is 0 or not finite. A loop collapsed to one point (a pyramid) is therefore refused,
    ///   whichever loop it is. `Mesh.validate` is stricter: it also reports triangles whose area is tiny against the
    ///   mesh's size, so a nearly collapsed loop is built here and reported there.
    /// - Exactness: positions are the input's, bit for bit; each normal is unit within rounding while
    ///   |(b − a) × (d − a)| lies in 1e-150 … 1e150. Equal inputs give bit-equal meshes.
    /// - Complexity: O(n) time and memory.
    public static func loft(lower: [Vec3], upper: [Vec3], closed: Bool,
                            budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        let n: Int = lower.count
        guard upper.count == n else {
            throw .invalidInput("loft loops must have equal counts, got \(n) and \(upper.count)")
        }
        guard n >= (closed ? 3 : 2) else {
            throw .invalidInput(closed ? "a closed loft needs at least 3 points" : "a loft needs at least 2 points")
        }
        for k in 0..<n {
            guard lower[k].isFinite, upper[k].isFinite else { throw .invalidInput("loft point \(k) is not finite") }
        }
        let quads: Int = closed ? n : n - 1
        try checkBudget(vertices: 4 * quads, indices: 6 * quads, budget: budget)

        var lengths: [Double] = [0]
        lengths.reserveCapacity(quads + 1)
        for k in 0..<quads { lengths.append(lengths[k] + (lower[(k + 1) % n] - lower[k]).length) }
        let total: Double = lengths[quads]
        guard total.isFinite else { throw .invalidInput("loft lower loop length is not finite") }

        var mesh: Mesh = Mesh(positions: [], normals: [], uvs: [], indices: [])
        mesh.positions.reserveCapacity(4 * quads)
        mesh.normals.reserveCapacity(4 * quads)
        mesh.uvs.reserveCapacity(4 * quads)
        mesh.indices.reserveCapacity(6 * quads)
        for k in 0..<quads {
            let a: Vec3 = lower[k]
            let b: Vec3 = lower[(k + 1) % n]
            let c: Vec3 = upper[(k + 1) % n]
            let d: Vec3 = upper[k]
            let first: Vec3 = (b - a).cross(d - a)
            // (c − a) × (d − a) is needed too: with the upper loop at one point the first product is not zero.
            let firstArea: Double = first.length
            let secondArea: Double = (c - a).cross(d - a).length
            guard firstArea.isFinite, firstArea > 0, secondArea.isFinite, secondArea > 0 else {
                throw .invalidInput("loft quad \(k) has a triangle without area")
            }
            let normal: Vec3 = first.normalized
            let u0: Double = lengths[k] / total
            let u1: Double = k + 1 == quads ? 1 : lengths[k + 1] / total
            let base: UInt32 = UInt32(4 * k)
            mesh.positions += [a, b, c, d]
            mesh.normals += [normal, normal, normal, normal]
            mesh.uvs += [Vec2(u0, 0), Vec2(u1, 0), Vec2(u1, 1), Vec2(u0, 1)]
            mesh.indices += [base, base + 1, base + 2, base, base + 2, base + 3]
        }
        return mesh
    }
}
