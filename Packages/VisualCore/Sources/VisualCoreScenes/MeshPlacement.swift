// MeshPlacement — feature R03-G02-04 (owner ruling 2026-12-03: reusable logic lives in VisualCore). Closed spheres and
// capsules built from the shared revolution, a mesh moved by an offset, and the orthonormal frame that turns a
// revolution's y axis onto a direction. Lifted from the scene compilers of Harmonic Helix (R03-G01-04) and Ripple
// Clockwork (R03-G02-04), which had each grown a private copy; new experiences use these instead.
//
// `laidFlat()`: feature R03-G05-04 T-R03G0504-003 (research D8), lifted from Harmonic Archipelago's crown, which laid
// an extruded outline flat on the ground plane.
//
// `flatPrism(outline:depth:centre:budget:)`: feature R03-G06-04 T-R03G0604-003 (research D10), lifted from Color
// Alchemy Spires' `prism`, which Gradient Locksmith needs as well.
//
// `band(inner:outer:bottom:top:segments:budget:)`: feature R03-G07-04 T-R03G0704-003 (research D2), lifted on its
// first use by Bessel Fountain (rim, crown sleeves, lid slabs, plinths, columns, discs); any round scene would copy it.
//
// Every function is pure and deterministic (IEEE 754 arithmetic, no fused multiply-add assumed); the meshes validate
// closed with the shared `validate(requireClosed:)` because the revolution poles sit on the axis.

import Foundation
import VisualCoreMath

extension Mesh {
    /// This mesh with every position moved by `offset`; normals, texture coordinates and indices are unchanged.
    ///
    /// Range: finite `offset`. Cost: O(vertices). Deterministic: equal inputs give bit-equal positions.
    public func translated(by offset: Vec3) -> Mesh {
        var moved: Mesh = self
        for i in 0..<moved.positions.count { moved.positions[i] = moved.positions[i] + offset }
        return moved
    }

    /// This mesh laid flat: every position and normal mapped (x, y, z) → (x, z, −y), a quarter turn about +x
    /// (determinant +1, so the winding and outward normals are kept); texture coordinates and indices are unchanged.
    ///
    /// An extrusion along z thus stands along y, its outline's +y pointing to world −z. Four applications give back
    /// the original exactly (the map only swaps and negates components). Range: any mesh; positions and normals
    /// are mapped each on their own, so differing counts never trap. Cost: O(vertices). Deterministic: equal inputs
    /// give bit-equal results.
    public func laidFlat() -> Mesh {
        var mesh: Mesh = self
        for k in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[k]
            mesh.positions[k] = Vec3(p.x, p.z, -p.y)
        }
        for k in 0..<mesh.normals.count {
            let n: Vec3 = mesh.normals[k]
            mesh.normals[k] = Vec3(n.x, n.z, -n.y)
        }
        return mesh
    }

    /// `outline` extruded `depth` with caps, laid flat and moved to `centre`: `Mesh.extrusion(outline:depth:caps:
    /// true, budget:)`, then ``laidFlat()``, then ``translated(by:)``.
    ///
    /// The prism stands along y from centre.y − depth ÷ 2 to centre.y + depth ÷ 2; the outline's x stays x and its
    /// y points to world −z. Range: as `Mesh.extrusion` (at least 3 distinct finite points, no self-intersection,
    /// `depth` finite and positive); finite `centre`. Cost: O(outline points). Deterministic: equal inputs give
    /// bit-equal meshes. - Throws: the extrusion's `MeshError` (`.invalidInput`, `.budget`).
    public static func flatPrism(outline: [Vec2], depth: Double, centre: Vec3,
                                 budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        let mesh: Mesh = try Mesh.extrusion(outline: outline, depth: depth, caps: true, budget: budget)
        return mesh.laidFlat().translated(by: centre)
    }

    /// The closed solid of revolution of the rectangle `inner` … `outer` × `bottom` … `top` about +y: a solid
    /// cylinder when `inner` == 0, else a band (a thick ring with a hole).
    ///
    /// The cylinder revolves the profile (0, bottom), (outer, bottom), (outer, top), (0, top): two poles on the axis
    /// and two rings, 2 (s + 1) + 2 vertices. The band revolves (inner, bottom), (outer, bottom), (outer, top),
    /// (inner, top), (inner, bottom), whose first point is repeated at the end so the last ring meets the first:
    /// 5 (s + 1) vertices, closed after the validation's weld by position (the rule `bevelledBox` relies on). Here s
    /// is `segments` clamped to `segmentRange`, as `Mesh.revolution(profile:segments:budget:)` clamps it. Normals come
    /// from the profile tangent, so the outer wall's normals point away from the axis.
    ///
    /// Range: every value finite, 0 ≤ `inner` < `outer`, `bottom` < `top`. Cost: O(segments). Deterministic: equal
    /// inputs give bit-equal meshes. - Throws: `.invalidInput` for a value out of range; the revolution's
    /// `.budget` when the counts exceed `budget`.
    public static func band(inner: Double, outer: Double, bottom: Double, top: Double, segments: Int,
                            budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        guard inner.isFinite, outer.isFinite, bottom.isFinite, top.isFinite else {
            throw .invalidInput("band values must be finite")
        }
        guard inner >= 0 else { throw .invalidInput("band inner radius must not be negative") }
        guard inner < outer else { throw .invalidInput("band inner radius must be below the outer radius") }
        guard bottom < top else { throw .invalidInput("band bottom must be below its top") }
        let profile: [Vec2]
        if inner == 0 {
            profile = [Vec2(0, bottom), Vec2(outer, bottom), Vec2(outer, top), Vec2(0, top)]
        } else {
            profile = [Vec2(inner, bottom), Vec2(outer, bottom), Vec2(outer, top), Vec2(inner, top),
                       Vec2(inner, bottom)]
        }
        return try Mesh.revolution(profile: profile, segments: segments, budget: budget)
    }

    /// Two unit vectors e1, e2 such that (e1, `direction`, e2) is right-handed and orthonormal.
    ///
    /// e1 is built from the world axis least aligned with `direction` (ties: x, then y, then z), so it is never
    /// degenerate. Range: `direction` of unit length. Cost: O(1). Deterministic.
    public static func orthonormalFrame(_ direction: Vec3) -> (e1: Vec3, e2: Vec3) {
        let ax: Double = abs(direction.x), ay: Double = abs(direction.y), az: Double = abs(direction.z)
        let helper: Vec3
        if ax <= ay && ax <= az {
            helper = Vec3(1, 0, 0)
        } else if ay <= az {
            helper = Vec3(0, 1, 0)
        } else {
            helper = Vec3(0, 0, 1)
        }
        let e1: Vec3 = direction.cross(helper).normalized
        let e2: Vec3 = e1.cross(direction)
        return (e1, e2)
    }

    /// A closed sphere of `radius` at `centre`: a revolved semicircle of 2 × `segments` arc steps, 2 × `segments`
    /// steps around the axis, then moved to `centre`.
    ///
    /// Range: `radius` finite and positive; `segments` ≥ 2 (each hemisphere's arc steps). Vertices
    /// 4 · segments² + 1: one vertex at each pole and 2 · segments − 1 rings of 2 · segments + 1 (the shared
    /// revolution makes an axis point one vertex and repeats each ring's seam). Cost: O(segments²).
    /// Deterministic. - Throws: the revolution's `MeshError` (`.invalidInput`, `.budget`).
    public static func sphere(centre: Vec3, radius: Double, segments: Int,
                              budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        guard radius.isFinite, radius > 0 else { throw .invalidInput("sphere radius must be finite and positive") }
        guard segments >= 2 else { throw .invalidInput("a sphere needs at least 2 segments") }
        let steps: Int = 2 * segments
        var profile: [Vec2] = [Vec2(0, -radius)]
        for i in 1..<steps {
            let angle: Double = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            profile.append(Vec2(radius * cos(angle), radius * sin(angle)))
        }
        profile.append(Vec2(0, radius))
        let mesh: Mesh = try Mesh.revolution(profile: profile, segments: 2 * segments, budget: budget)
        return mesh.translated(by: centre)
    }

    /// A closed capsule of `radius` around the segment from `a` to `b`; a sphere at the midpoint when the segment is
    /// shorter than `minimumLength`.
    ///
    /// The profile runs bottom pole, quarter arc, side, quarter arc, top pole (counter-clockwise, so the revolution's
    /// normals face outward); vertices and normals are turned by the frame (e1, axis, e2) of
    /// ``orthonormalFrame(_:)``, which keeps the winding, and moved to the midpoint. Range: finite points; `radius`
    /// finite and positive; `segments` ≥ 2 (arc steps per hemisphere); `minimumLength` ≥ 0. Cost: O(segments²).
    /// Deterministic. - Throws: the revolution's `MeshError` (`.invalidInput`, `.budget`).
    public static func capsule(from a: Vec3, to b: Vec3, radius: Double, segments: Int, minimumLength: Double = 0,
                               budget: MeshBudget = .default) throws(MeshError) -> Mesh {
        guard a.isFinite, b.isFinite else { throw .invalidInput("capsule end points must be finite") }
        guard radius.isFinite, radius > 0 else { throw .invalidInput("capsule radius must be finite and positive") }
        guard segments >= 2 else { throw .invalidInput("a capsule needs at least 2 segments") }
        let midpoint: Vec3 = (a + b) * 0.5
        let axis: Vec3 = b - a
        let length: Double = axis.length
        if length <= 0 || length < minimumLength {
            return try sphere(centre: midpoint, radius: radius, segments: segments, budget: budget)
        }
        let direction: Vec3 = axis / length
        let half: Double = length / 2
        var profile: [Vec2] = [Vec2(0, -half - radius)]
        for i in 1..<segments {
            let angle: Double = -Double.pi / 2 + (Double.pi / 2) * Double(i) / Double(segments)
            profile.append(Vec2(radius * cos(angle), -half + radius * sin(angle)))
        }
        profile.append(Vec2(radius, -half))
        profile.append(Vec2(radius, half))
        for i in 1..<segments {
            let angle: Double = (Double.pi / 2) * Double(i) / Double(segments)
            profile.append(Vec2(radius * cos(angle), half + radius * sin(angle)))
        }
        profile.append(Vec2(0, half + radius))
        var mesh: Mesh = try Mesh.revolution(profile: profile, segments: 2 * segments, budget: budget)
        let frame: (e1: Vec3, e2: Vec3) = orthonormalFrame(direction)
        for i in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[i]
            mesh.positions[i] = midpoint + frame.e1 * p.x + direction * p.y + frame.e2 * p.z
            let n: Vec3 = mesh.normals[i]
            mesh.normals[i] = frame.e1 * n.x + direction * n.y + frame.e2 * n.z
        }
        return mesh
    }
}
