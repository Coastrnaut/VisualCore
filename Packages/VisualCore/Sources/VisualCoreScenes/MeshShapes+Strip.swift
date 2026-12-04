// MeshShapes+Strip.swift — feature R03-G04-04 T-R03G0404-003 (FR-R03G0404-004; research D8). A flat strip: an
// elliptical cross section swept along a path whose wide side stays perpendicular to a fixed `up` direction, so the
// flat face of the strip faces `up`. Lifted into VisualCore (owner ruling 2026-12-03: reusable logic lives here) for
// the membranes of Harmonic Archipelago. Built through `MeshBuilder` with the conventions of `tube`: triangles wound
// counter-clockwise seen from outside, unit normals, texture coordinates in 0…1, exact counts checked against the
// budget before anything is built (no partial mesh), and a pure, deterministic function of its description.
import Foundation
import VisualCoreMath

extension Mesh {
    /// Allowed sides for `strip`; values outside are clamped.
    static let stripSideRange = 4...256

    // MARK: - Strip (FR-R03G0404-004; research D8)

    /// A strip of elliptical cross section, `width` across and `thickness` deep, swept along `path` with its wide
    /// axis perpendicular to `up`.
    ///
    /// Repeated consecutive points are dropped (within the weld tolerance, as in `tube`). At distinct point i the
    /// tangent T is `normalize(p[i+1] − p[i−1])` (one-sided at the ends), side = `normalize(T × up)` and
    /// normal = `side × T`. Section point j of `sides` (clamped 4…256) is
    /// `p + side · (width / 2) · cos θ_j + normal · (thickness / 2) · sin θ_j` with θ_j = 2πj / sides, so the
    /// centre of ring i is the i-th distinct point and θ = π/2 faces the `up` side. Vertex normals are the ellipse's
    /// outward normals `normalize(side · cos θ / (width / 2) + normal · sin θ / (thickness / 2))`. Rings duplicate
    /// their seam vertex; texture u is the fraction around, v the arc-length fraction along the path. With `caps`
    /// each end gets a fan (a centre vertex and its own ring) with flat normals ∓ the end tangent, and the mesh
    /// validates closed.
    ///
    /// Counts, for m distinct points and n clamped sides: `m · (n + 1) + (caps ? 2 · (n + 1) : 0)` vertices and
    /// `6 · n · (m − 1) + (caps ? 6 · n : 0)` indices. Cost O(m · n) time and memory; the same inputs always give
    /// an equal mesh.
    ///
    /// - Throws: `.invalidInput` for a non-finite point, a `width` or `thickness` that is not finite and positive,
    ///   an `up` that is zero or not finite, fewer than 2 distinct points, a path that folds straight back onto
    ///   itself (a zero central difference), or a tangent parallel to `up` (|T × up| < 1e-9 with `up` normalized);
    ///   `.budget` when the exact counts exceed `budget`.
    public static func strip(path: [Vec3], width: Double, thickness: Double, up: Vec3, sides: Int, caps: Bool,
                             budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        guard path.allSatisfy(\.isFinite) else { throw .invalidInput("strip path has a non-finite point") }
        guard width.isFinite, width > 0 else { throw .invalidInput("strip width must be finite and positive") }
        guard thickness.isFinite, thickness > 0 else {
            throw .invalidInput("strip thickness must be finite and positive")
        }
        guard up.isFinite, up.length > 0 else { throw .invalidInput("strip up must be finite and non-zero") }
        let points = distinct(path)
        guard points.count >= 2 else { throw .invalidInput("strip path needs at least 2 distinct points") }
        let m = points.count
        let n = min(max(sides, stripSideRange.lowerBound), stripSideRange.upperBound)
        let vertexTotal = m * (n + 1) + (caps ? 2 * (n + 1) : 0)
        let indexTotal = 6 * n * (m - 1) + (caps ? 6 * n : 0)
        try checkBudget(vertices: vertexTotal, indices: indexTotal, budget: budget)

        let upUnit = up.normalized
        var tangents: [Vec3] = []
        var sideAxes: [Vec3] = []
        var normalAxes: [Vec3] = []
        tangents.reserveCapacity(m); sideAxes.reserveCapacity(m); normalAxes.reserveCapacity(m)
        for i in 0..<m {
            let chord = points[min(i + 1, m - 1)] - points[max(i - 1, 0)]
            guard chord.length > 0 else { throw .invalidInput("strip path folds back at point \(i)") }
            let t = chord.normalized
            let across = t.cross(upUnit)
            guard across.length >= 1e-9 else { throw .invalidInput("strip tangent is parallel to up at point \(i)") }
            let side = across.normalized
            tangents.append(t); sideAxes.append(side); normalAxes.append(side.cross(t))
        }

        let a = width / 2, b = thickness / 2
        let around: [(Double, Double)] = angleTable(n)
        var lengths = [0.0]
        for i in 1..<m { lengths.append(lengths[i - 1] + (points[i] - points[i - 1]).length) }
        let total = lengths[m - 1]

        var builder = MeshBuilder(budget: budget)
        var map: [UInt32] = []
        map.reserveCapacity(vertexTotal)
        func section(_ i: Int, _ k: Int) -> Vec3 {
            let (sine, cosine) = around[k]
            return points[i] + sideAxes[i] * (a * cosine) + normalAxes[i] * (b * sine)
        }
        for i in 0..<m {
            for k in 0...n {
                let (sine, cosine) = around[k]
                let outward = (sideAxes[i] * (cosine / a) + normalAxes[i] * (sine / b)).normalized
                map.append(try builder.vertex(section(i, k), normal: outward,
                                              uv: Vec2(Double(k) / Double(n), lengths[i] / total)))
            }
        }
        // side × normal = −T, so the section runs clockwise about T; the quads are wound to face outward.
        var triangles: [Int] = []
        triangles.reserveCapacity(indexTotal)
        for i in 0..<(m - 1) {
            for k in 0..<n {
                let p = i * (n + 1) + k, q = p + 1, r = p + n + 1, s = r + 1
                triangles += [p, s, q, p, r, s]
            }
        }
        if caps {
            for end in [0, m - 1] {
                let outward = end == 0 ? -tangents[end] : tangents[end]
                let centre = map.count
                map.append(try builder.vertex(points[end], normal: outward, uv: Vec2(0.5, 0.5)))
                for k in 0..<n {
                    let (sine, cosine) = around[k]
                    map.append(try builder.vertex(section(end, k), normal: outward,
                                                  uv: Vec2(0.5 + 0.5 * cosine, 0.5 + 0.5 * sine)))
                }
                for k in 0..<n {
                    let p = centre + 1 + k, q = centre + 1 + (k + 1) % n
                    triangles += end == 0 ? [centre, p, q] : [centre, q, p]
                }
            }
        }
        var k = 0
        while k + 2 < triangles.count {
            try builder.triangle(map[triangles[k]], map[triangles[k + 1]], map[triangles[k + 2]])
            k += 3
        }
        return builder.build()
    }
}
