// CrystalQuarryPicker — feature 534 (R02-G24-04) T-R02G2404-003 (FR-R02G2404-007; SC-R02G2404-001; clarification Q1;
// research R1–R3). Analytic, deterministic picking of a touch on the drawn Crystal Quarry slab. Everything is projected
// through the drawn camera (`CrystalQuarryViewOrbit.camera(aspect:)`, orbit included, with the view's aspect width /
// height) into view points (origin top left, x right, y down; the size is the view's size in points). A world extent e
// at a centre c becomes e / (depth · tan(fovY / 2)) · height / 2 view points, depth c's distance from the eye along the
// view axis. Of several hits the target drawn last wins, in the reverse of feature 533's painter's order
// (`CrystalQuarrySceneGeometry.paintOrder(_:)`; clarification Q1, research R1):
//   1. the gauges are empty space: the finger cast onto the plate's plane y = −0.34 inside the plate x −0.95 … 0.95,
//      z −0.36 … 0.0 (the energy bar, its ticks, the pip row and the actions bars all lie on the plate);
//   2. a lifted piece (pieces in the reverse of their drawing order, lowest row from H − 1 up, ties by name): for each,
//      its gems first (drawn after its cells; later nodes first) as in 3, then the projected front-face square of one
//      of its cells (half 0.5·s about the cell's front-face centre at its drawn height, 0.05 while planning and
//      0.45 · f after a commit; cells in the reverse of their drawing order) gives
//      ``CrystalQuarryPickTarget/lifted(_:)`` with that cell;
//   3. a gem of a remaining piece (later nodes first): within its projected radius (target 0.32·s, critical ring
//      0.3·s, plain 0.14·s) grown by ``CrystalQuarryPicker/allowance`` (12) points of its projected centre (0.006 in
//      front of its cell's front face) gives ``CrystalQuarryPickTarget/gem(node:cell:)``;
//   4. a cell of a remaining piece (bedrock included): its projected front-face square contains the finger, cells in
//      the reverse of their drawing order (`CrystalQuarrySceneGeometry.cellOrder(width:height:)`);
//   5. anything else, and unusable input (a non-finite point, a size that is not finite and positive), is empty space.
// Seams, plane lines, outlines, sparkle and dust are never targets (thin, and drawn on cells). A finger point is read
// on the slab by ``CrystalQuarryPicker/lattice(_:viewSize:snapshot:orbit:)``: the ray from the eye through the point cast
// onto the front plane y = −0.2 and converted to fractional cell-centre coordinates c = x / s + W/2 − 0.5,
// r = H − 0.5 − (z − 0.1) / s, so directions and planes never depend on the orbit (research R3). Presentation only:
// the picker reads the snapshot and the view orbit and never changes the kernel. Modelled on `ErosionPainterPicker`
// (feature 524).
import Foundation
import VisualCoreMath

/// What a touch picked on the Crystal Quarry slab (feature 534, clarification Q1).
public enum CrystalQuarryPickTarget: Sendable, Hashable {
    /// Nothing: unusable input, the gauges, or outside every target.
    case empty
    /// A lifted piece: the finger inside the projected front-face square of this cell of the piece at its drawn
    /// height.
    case lifted(CrystalQuarryCell)
    /// A gem: within ``CrystalQuarryPicker/allowance`` of the projected radius of node `node`, whose cell is `cell`
    /// (of a remaining or a lifted piece).
    case gem(node: Int, cell: CrystalQuarryCell)
    /// A cell of a remaining piece (bedrock included): the finger inside its projected front-face square.
    case cell(CrystalQuarryCell)
}

/// The analytic picker of the Crystal Quarry slab (see the file header).
public enum CrystalQuarryPicker {
    /// How many view points a gem reaches beyond its projected radius, 12 (feature 524's).
    public static let allowance: Double = 12

    /// Whether `size` is usable: both components finite and positive.
    static func usable(_ size: Vec2) -> Bool {
        size.x.isFinite && size.y.isFinite && size.x > 0 && size.y > 0
    }

    /// The drawn camera of a view of `viewSize` points from `orbit`: aspect width / height. Nil for a size that is not
    /// finite and positive.
    static func camera(viewSize: Vec2, orbit: CrystalQuarryViewOrbit) -> CrystalQuarryCamera? {
        guard usable(viewSize) else { return nil }
        return orbit.camera(aspect: viewSize.x / viewSize.y)
    }

    /// The unit view axis, right and up directions of `camera`, read from the rows of its view matrix.
    static func basis(_ camera: CrystalQuarryCamera)
        -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let v: Mat4 = camera.view
        let right: SIMD3<Double> = SIMD3(v.c0.x, v.c1.x, v.c2.x)
        let up: SIMD3<Double> = SIMD3(v.c0.y, v.c1.y, v.c2.y)
        let forward: SIMD3<Double> = SIMD3(-v.c0.z, -v.c1.z, -v.c2.z)
        return (forward: forward, right: right, up: up)
    }

    /// World `point` in view points (origin top left, x right, y down) of a view of `viewSize` points seen through
    /// `camera`: `CrystalQuarrySceneGeometry.project(_:camera:)` scaled by the size. Nil when the point is not finite
    /// or behind the eye, or the size is not finite and positive.
    static func viewPoint(_ point: SIMD3<Double>, viewSize: Vec2, camera: CrystalQuarryCamera) -> Vec2? {
        guard usable(viewSize), let v = CrystalQuarrySceneGeometry.project(point, camera: camera) else { return nil }
        let p: Vec2 = Vec2(v.x * viewSize.x, v.y * viewSize.y)
        guard p.x.isFinite, p.y.isFinite else { return nil }
        return p
    }

    /// The length in view points of a world extent `extent` at `centre` seen through `camera` in a view of `viewSize`
    /// points: extent / (depth · tan(fovY / 2)) · height / 2. Nil when the centre is not in front of the eye or the
    /// size is unusable.
    static func projectedExtent(_ extent: Double, at centre: SIMD3<Double>, viewSize: Vec2,
                                camera: CrystalQuarryCamera) -> Double? {
        guard usable(viewSize) else { return nil }
        let depth: Double = CrystalQuarrySceneGeometry.dot(centre - camera.eye, basis(camera).forward)
        let tanHalf: Double = tan(camera.fovY / 2)
        guard depth.isFinite, depth > 0, tanHalf.isFinite, tanHalf > 0 else { return nil }
        let r: Double = extent / (depth * tanHalf) * viewSize.y / 2
        return r.isFinite ? r : nil
    }

    /// The pick of `point` (view points, origin top left, y down) in a view of `viewSize` points showing `snapshot`
    /// from the camera of `orbit`, in the order of the file header: the gauges (empty), the lifted pieces (reverse
    /// drawing order, each with its gems first), the gems of remaining pieces (later nodes first), the remaining cells
    /// (reverse drawing order), else ``CrystalQuarryPickTarget/empty`` (also for a non-finite point or a size that is
    /// not finite and positive). Deterministic.
    public static func pick(_ point: Vec2, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                            orbit: CrystalQuarryViewOrbit) -> CrystalQuarryPickTarget {
        guard point.x.isFinite, point.y.isFinite, let view = camera(viewSize: viewSize, orbit: orbit) else {
            return .empty
        }
        typealias G = CrystalQuarrySceneGeometry
        if let hit = cast(point, viewSize: viewSize, camera: view, planeY: G.plateY),
           hit.x >= G.plateLeft, hit.x <= G.plateRight, hit.y >= G.plateLow, hit.y <= G.plateHigh {
            return .empty
        }
        let layout: G.Layout = G.Layout(snapshot)
        let nodes: [CrystalQuarryNode] = snapshot.level.nodes
        var piece: Int = layout.liftedOrder.count - 1
        while piece >= 0 {
            let name: CrystalQuarryCell = layout.liftedOrder[piece]
            piece -= 1
            var node: Int = nodes.count - 1
            while node >= 0 {
                if layout.isLifted(nodes[node].cell), layout.pieceOf(nodes[node].cell) == name,
                   hitsGem(point, node: node, viewSize: viewSize, layout: layout, camera: view) {
                    return .gem(node: node, cell: nodes[node].cell)
                }
                node -= 1
            }
            let cells: [CrystalQuarryCell] = layout.pieceCells[name] ?? []
            var index: Int = cells.count - 1
            while index >= 0 {
                if hitsFace(point, cell: cells[index], viewSize: viewSize, layout: layout, camera: view) {
                    return .lifted(cells[index])
                }
                index -= 1
            }
        }
        var node: Int = nodes.count - 1
        while node >= 0 {
            if !layout.isLifted(nodes[node].cell),
               hitsGem(point, node: node, viewSize: viewSize, layout: layout, camera: view) {
                return .gem(node: node, cell: nodes[node].cell)
            }
            node -= 1
        }
        var index: Int = layout.order.count - 1
        while index >= 0 {
            let cell: CrystalQuarryCell = layout.order[index]
            index -= 1
            if !layout.isLifted(cell), hitsFace(point, cell: cell, viewSize: viewSize, layout: layout, camera: view) {
                return .cell(cell)
            }
        }
        return .empty
    }

    /// The fractional cell-centre coordinates (c, r) of `point` (view points, origin top left, y down) read on the
    /// slab's front plane y = −0.2 of `snapshot` from the camera of `orbit` (clarification Q1): the ray from the eye
    /// through the point cast onto the plane at (x, z), then c = x / s + W/2 − 0.5 and r = H − 0.5 − (z − 0.1) / s
    /// (cell (c, r)'s centre at (c, r); not clipped to the slab). Nil for a non-finite point, a size that is not finite
    /// and positive, or a ray that does not meet the plane in front of the eye. Deterministic.
    public static func lattice(_ point: Vec2, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                               orbit: CrystalQuarryViewOrbit) -> SIMD2<Double>? {
        typealias G = CrystalQuarrySceneGeometry
        guard let view = camera(viewSize: viewSize, orbit: orbit),
              let hit = cast(point, viewSize: viewSize, camera: view, planeY: G.frontY) else { return nil }
        let s: Double = snapshot.fitScale
        guard s.isFinite, s > 0 else { return nil }
        let c: Double = hit.x / s + Double(snapshot.level.width) / 2 - 0.5
        let r: Double = Double(snapshot.level.height) - 0.5 - (hit.y - G.slabBase) / s
        guard c.isFinite, r.isFinite else { return nil }
        return SIMD2(c, r)
    }

    /// The point (x, z) of the vertical plane y = `planeY` under view point `point` of a view of `viewSize` points
    /// seen through `camera`: the ray from the eye through the point cast onto the plane. Nil for a non-finite point,
    /// an unusable size, or a ray that does not meet the plane in front of the eye.
    static func cast(_ point: Vec2, viewSize: Vec2, camera: CrystalQuarryCamera, planeY: Double) -> SIMD2<Double>? {
        guard point.x.isFinite, point.y.isFinite, usable(viewSize) else { return nil }
        let b: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = basis(camera)
        let tanHalf: Double = tan(camera.fovY / 2)
        let x: Double = (2 * point.x / viewSize.x - 1) * tanHalf * camera.aspect
        let y: Double = (1 - 2 * point.y / viewSize.y) * tanHalf
        let ray: SIMD3<Double> = b.forward + b.right * x + b.up * y
        guard ray.y.isFinite, ray.y != 0 else { return nil }
        let t: Double = (planeY - camera.eye.y) / ray.y
        guard t.isFinite, t > 0 else { return nil }
        let hit: SIMD3<Double> = camera.eye + ray * t
        guard hit.x.isFinite, hit.z.isFinite else { return nil }
        return SIMD2(hit.x, hit.z)
    }

    /// The drawn radius of a gem of `kind` as a share of s: target 0.32, critical 0.3 (the ring), plain 0.14.
    static func gemRadius(_ kind: CrystalQuarryNode.Kind) -> Double {
        typealias G = CrystalQuarrySceneGeometry
        switch kind {
        case .target: return G.targetRadius
        case .critical: return G.ringRadius
        case .plain: return G.plainRadius
        }
    }

    /// Whether `point` lies within the projected radius of node `node`'s gem grown by ``allowance`` of its projected
    /// centre at its drawn height, seen through `camera` in a view of `viewSize` points.
    static func hitsGem(_ point: Vec2, node: Int, viewSize: Vec2, layout: CrystalQuarrySceneGeometry.Layout,
                        camera: CrystalQuarryCamera) -> Bool {
        let nodes: [CrystalQuarryNode] = layout.snapshot.level.nodes
        guard nodes.indices.contains(node), layout.contains(nodes[node].cell) else { return false }
        let centre: SIMD3<Double> = layout.gemCentre(node)
        guard let p = viewPoint(centre, viewSize: viewSize, camera: camera),
              let r = projectedExtent(gemRadius(nodes[node].kind) * layout.s, at: centre, viewSize: viewSize,
                                      camera: camera) else { return false }
        let dx: Double = point.x - p.x
        let dy: Double = point.y - p.y
        return (dx * dx + dy * dy).squareRoot() <= r + allowance
    }

    /// The four corners of `cell`'s front-face square (half 0.5·s about its front-face centre at its drawn height, in
    /// the plane y = −0.2), in order around the square.
    static func faceCorners(_ cell: CrystalQuarryCell, _ layout: CrystalQuarrySceneGeometry.Layout) -> [SIMD3<Double>] {
        let f: SIMD3<Double> = layout.front(cell)
        let h: Double = 0.5 * layout.s
        return [SIMD3(f.x - h, f.y, f.z - h), SIMD3(f.x + h, f.y, f.z - h), SIMD3(f.x + h, f.y, f.z + h),
                SIMD3(f.x - h, f.y, f.z + h)]
    }

    /// Whether `point` lies inside (or on the edge of) the projected front-face square of `cell` seen through `camera`
    /// in a view of `viewSize` points; false when a corner is behind the eye.
    static func hitsFace(_ point: Vec2, cell: CrystalQuarryCell, viewSize: Vec2,
                         layout: CrystalQuarrySceneGeometry.Layout, camera: CrystalQuarryCamera) -> Bool {
        var corners: [Vec2] = []
        for corner in faceCorners(cell, layout) {
            guard let p = viewPoint(corner, viewSize: viewSize, camera: camera) else { return false }
            corners.append(p)
        }
        return insideConvex(point, corners)
    }

    /// Whether `p` lies inside or on the edge of the convex polygon `polygon` (either winding); false for fewer than
    /// three corners or a polygon of no area (seen edge on).
    static func insideConvex(_ p: Vec2, _ polygon: [Vec2]) -> Bool {
        guard polygon.count >= 3 else { return false }
        var area: Double = 0
        for index in polygon.indices {
            let a: Vec2 = polygon[index]
            let b: Vec2 = polygon[(index + 1) % polygon.count]
            area += a.x * b.y - b.x * a.y
        }
        guard area.isFinite, abs(area) > 1e-9 else { return false }
        var positive: Bool = false
        var negative: Bool = false
        for index in polygon.indices {
            let a: Vec2 = polygon[index]
            let b: Vec2 = polygon[(index + 1) % polygon.count]
            let side: Double = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
            if side > 0 { positive = true }
            if side < 0 { negative = true }
            if positive && negative { return false }
        }
        return true
    }
}
