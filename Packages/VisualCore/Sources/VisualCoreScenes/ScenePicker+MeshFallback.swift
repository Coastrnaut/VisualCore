// ScenePicker+MeshFallback — feature R03-G03-06 (FR-R03G0306-002; plan.md §Implementation decisions). The screen
// fallback for mesh pickables, lifted from Prism Symphony's picking so every game whose parts are closed meshes shares
// it (owner ruling 2026-12-03: as much logic as possible in VisualCore). The picker's own fallback in
// `pick(touch:viewport:viewProjection:among:touchRadius:)` covers only capsules, tubes and ribbons; a game that wants a
// near miss on a mesh to count calls this after a pick that found no surface:
//   - every vertex of each eligible `.mesh` pickable is projected with `ScreenProjection.project`; a triangle with a
//     vertex behind the camera is skipped;
//   - the screen distance from the touch to each projected triangle (0 inside it, else to its nearest edge) is
//     measured, and the mesh whose nearest triangle lies within the radius wins;
//   - equal distances within 1e-9 · max(1, d) (the picker's tie rule) go to the lower id;
//   - the result carries the world point of the nearest triangle point (barycentric weights carried back to the
//     unprojected vertices).
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no GPU state.
import VisualCoreMath

extension ScenePicker {
    /// The nearest mesh near a touch: the pickable id and the world point of the nearest projected triangle point.
    ///
    /// Range: `id` is the id of an eligible `.mesh` pickable; `point` lies on that mesh. Cost: O(1). Deterministic.
    public struct MeshScreenHit: Sendable, Equatable {
        /// The id of the mesh pickable that came nearest the touch.
        public let id: Int
        /// The screen distance in points from the touch to the mesh's nearest projected triangle (0 inside it).
        public let screenDistance: Double
        /// The world point of the nearest triangle point.
        public let point: Vec3

        /// A hit of mesh `id` at `screenDistance` points with world point `point`. Cost: O(1).
        public init(id: Int, screenDistance: Double, point: Vec3) {
            self.id = id
            self.screenDistance = screenDistance
            self.point = point
        }
    }

    /// The screen fallback for mesh pickables: the eligible `.mesh` pickable whose projected triangles come nearest
    /// `touch` within `radius`, or nil when none is within reach (the file header). Pickables of other shapes and
    /// those `eligible` refuses take no part; a non-finite touch or radius gives nil.
    ///
    /// Range: any input; `radius` in screen points (the caller applies ``minimumTouchRadius``). Cost: one projection
    /// per vertex plus O(triangles) per eligible mesh. Deterministic.
    public static func nearestProjectedMesh(touch: Vec2, viewport: Vec2, viewProjection: Mat4,
                                            among pickables: [Pickable], radius: Double,
                                            eligible: (Int) -> Bool = { (_: Int) -> Bool in true })
        -> MeshScreenHit? {
        guard touch.x.isFinite, touch.y.isFinite, radius.isFinite, radius >= 0 else { return nil }
        var best: MeshScreenHit?
        for pickable in pickables where eligible(pickable.id) {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            var screens: [Vec2?] = []
            screens.reserveCapacity(mesh.positions.count)
            for position in mesh.positions {
                screens.append(ScreenProjection.project(position, viewProjection: viewProjection,
                                                        viewport: viewport)?.point)
            }
            var own: (screen: Double, point: Vec3)?
            var corner: Int = 0
            while corner + 2 < mesh.indices.count {
                let i0: Int = Int(mesh.indices[corner])
                let i1: Int = Int(mesh.indices[corner + 1])
                let i2: Int = Int(mesh.indices[corner + 2])
                corner += 3
                guard i0 < screens.count, i1 < screens.count, i2 < screens.count,
                      let a = screens[i0], let b = screens[i1], let c = screens[i2] else { continue }
                let near: (distance: Double, weights: Vec3) = screenClosest(touch, a, b, c)
                guard near.distance.isFinite, near.distance <= radius else { continue }
                if let current = own, near.distance >= current.screen { continue }
                let point: Vec3 = mesh.positions[i0] * near.weights.x + mesh.positions[i1] * near.weights.y
                    + mesh.positions[i2] * near.weights.z
                own = (near.distance, point)
            }
            guard let found = own else { continue }
            if let current = best {
                let scale: Double = max(1, max(found.screen, current.screenDistance))
                if abs(found.screen - current.screenDistance) <= tieTolerance * scale {
                    if pickable.id >= current.id { continue }
                } else if found.screen > current.screenDistance {
                    continue
                }
            }
            best = MeshScreenHit(id: pickable.id, screenDistance: found.screen, point: found.point)
        }
        return best
    }

    /// The screen distance from `p` to the triangle `a`, `b`, `c` and the barycentric weights of its nearest point
    /// (0 and the point's own weights inside; else the nearest point of the nearest edge). A degenerate triangle is
    /// measured by its edges. Cost: O(1). Deterministic.
    static func screenClosest(_ p: Vec2, _ a: Vec2, _ b: Vec2, _ c: Vec2) -> (distance: Double, weights: Vec3) {
        let area: Double = (b - a).cross(c - a)
        if area != 0, area.isFinite {
            let wa: Double = (b - p).cross(c - p) / area
            let wb: Double = (c - p).cross(a - p) / area
            let wc: Double = 1 - wa - wb
            if wa >= 0, wb >= 0, wc >= 0 { return (0, Vec3(wa, wb, wc)) }
        }
        let ab: (distance: Double, u: Double) = screenSegment(p, a, b)
        let bc: (distance: Double, u: Double) = screenSegment(p, b, c)
        let ca: (distance: Double, u: Double) = screenSegment(p, c, a)
        var result: (distance: Double, weights: Vec3) = (ab.distance, Vec3(1 - ab.u, ab.u, 0))
        if bc.distance < result.distance { result = (bc.distance, Vec3(0, 1 - bc.u, bc.u)) }
        if ca.distance < result.distance { result = (ca.distance, Vec3(ca.u, 0, 1 - ca.u)) }
        return result
    }

    /// The screen distance from `p` to the segment `a`–`b` and the parameter u ∈ [0, 1] of its nearest point
    /// a + u (b − a). Cost: O(1). Deterministic.
    static func screenSegment(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> (distance: Double, u: Double) {
        let span: Vec2 = b - a
        let length2: Double = span.dot(span)
        let u: Double = length2 > 0 ? min(1, max(0, (p - a).dot(span) / length2)) : 0
        return ((p - (a + span * u)).length, u)
    }
}
