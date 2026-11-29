// ErosionPainterPicker — feature 524 (R02-G23-04) T-R02G2304-003 (FR-R02G2304-003, 004, 007, 010; SC-R02G2304-001;
// clarifications Q1, Q2, Q4; research R1, R2). Analytic, deterministic picking of a touch on the drawn Erosion Painter
// table-land. Everything is projected through the drawn camera (`ErosionPainterViewOrbit.camera(aspect:)`, orbit
// included, with the view's aspect width / height) into view points (origin top left, x right, y down; the size is the
// view's size in points). A world extent e at a centre c becomes e / (depth · tan(fovY / 2)) · height / 2 view points,
// depth c's distance from the eye along the view axis. Of several hits the target drawn last wins, in the reverse of
// the scene's painter's order (clarification Q1, research R1):
//   1. the actions bars and the pip row are empty space: the finger cast onto the plane z = 0 inside an actions bar's
//      drawn rectangle (bar i centred at `ErosionPainterSceneGeometry.actionsBar(i, _)`, 0.8 · 1.9 / budget wide,
//      0.035 tall) or inside a drawn pip's square (half min(0.018, 0.3 · slot step) on the row y −1.24);
//   2. the ledger gauge: the finger cast onto z = 0 inside the plate rectangle x −0.95 … 0.95, y −1.12 ± 0.045;
//   3. a cloud, placed or fixed (later-drawn clouds first, the reverse of the clouds' far-to-near drawing order):
//      within its main dome's projected radius 0.3·s grown by ``ErosionPainterPicker/allowance`` (12) points of the
//      projected centre of the dome's base, over its cell at z = 1.42;
//   4. a cell (research R2): the projected square of its top (half 0.5·s about the cell centre) at z(shown height)
//      contains the finger, cells tested in the reverse of their drawing order
//      (`ErosionPainterSceneGeometry.cellOrder(width:height:)`), so a tall mesa in front hides the cell behind it as
//      drawn;
//   5. anything else, and unusable input (a non-finite point, a size that is not finite and positive), is empty space.
// ``ErosionPainterPicker/cell(_:viewSize:snapshot:orbit:)`` is the same rule with the clouds skipped (the target of a
// cloud drag, clarification Q4). The gauge maps a cast x to the shown epoch clamp(round((x + 0.95) / 1.9 · epochs run),
// 0, epochs run), halves away from zero (clarification Q2). The orbit passed is the drawn one (the presenter passes the
// orbit it draws the snapshot with, `snapshot.orbit`). Presentation only: the picker reads the snapshot and the view
// orbit and never changes the kernel. Modelled on `MyceliumArchitectPicker` (feature 514).
import Foundation
import VisualCoreMath

/// What a touch picked on the Erosion Painter table-land (feature 524, clarification Q1).
public enum ErosionPainterPickTarget: Sendable, Hashable {
    /// Nothing: unusable input, the actions bars, the pip row, or outside every target.
    case empty
    /// The ledger gauge: the finger cast onto the plane z = 0 inside its plate.
    case gauge
    /// The cloud over a cell: within ``ErosionPainterPicker/allowance`` of its main dome's projected radius; `fixed`
    /// when the level fixes it (a placed cloud otherwise).
    case cloud(ErosionPainterCell, fixed: Bool)
    /// A board cell: the finger inside the projected square of its top at its shown height.
    case cell(ErosionPainterCell)
}

/// The analytic picker of the Erosion Painter table-land (see the file header).
public enum ErosionPainterPicker {
    /// How many view points a cloud reaches beyond its main dome's projected radius, 12 (feature 514's).
    public static let allowance: Double = 12

    /// Whether `size` is usable: both components finite and positive.
    static func usable(_ size: Vec2) -> Bool {
        size.x.isFinite && size.y.isFinite && size.x > 0 && size.y > 0
    }

    /// The drawn camera of a view of `viewSize` points from `orbit` (clamped): aspect width / height. Nil for a size
    /// that is not finite and positive.
    public static func camera(viewSize: Vec2, orbit: ErosionPainterViewOrbit) -> ErosionPainterCamera? {
        guard usable(viewSize) else { return nil }
        return orbit.camera(aspect: viewSize.x / viewSize.y)
    }

    /// World `point` in view points (origin top left, x right, y down) of a view of `viewSize` points seen through
    /// `camera`: ``ErosionPainterSceneGeometry/project(_:camera:)`` scaled by the size. Nil when the point is not
    /// finite or behind the eye, or the size is not finite and positive.
    public static func viewPoint(_ point: SIMD3<Double>, viewSize: Vec2, camera: ErosionPainterCamera) -> Vec2? {
        guard usable(viewSize), let v = ErosionPainterSceneGeometry.project(point, camera: camera) else { return nil }
        let p: Vec2 = Vec2(v.x * viewSize.x, v.y * viewSize.y)
        guard p.x.isFinite, p.y.isFinite else { return nil }
        return p
    }

    /// The length in view points of a world extent `extent` at `centre` seen through `camera` in a view of `viewSize`
    /// points: extent / (depth · tan(fovY / 2)) · height / 2, depth the centre's distance along the view axis. Nil when
    /// the centre is not in front of the eye or the size is unusable.
    public static func projectedExtent(_ extent: Double, at centre: SIMD3<Double>, viewSize: Vec2,
                                       camera: ErosionPainterCamera) -> Double? {
        typealias G = ErosionPainterSceneGeometry
        guard usable(viewSize) else { return nil }
        let forward: SIMD3<Double> = G.viewBasis(camera).forward
        let depth: Double = G.dot(centre - camera.eye, forward)
        let tanHalf: Double = tan(camera.fovY / 2)
        guard depth.isFinite, depth > 0, tanHalf.isFinite, tanHalf > 0 else { return nil }
        let r: Double = extent / (depth * tanHalf) * viewSize.y / 2
        return r.isFinite ? r : nil
    }

    /// The pick of `point` (view points, origin top left, y down) in a view of `viewSize` points showing `snapshot`
    /// from the camera of `orbit` (clamped), in the order of the file header: the actions bars and the pip row
    /// (empty), the gauge, the clouds (later-drawn first), the cells (reverse drawing order), else
    /// ``ErosionPainterPickTarget/empty`` (also for a non-finite point or a size that is not finite and positive).
    /// Deterministic.
    public static func pick(_ point: Vec2, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                            orbit: ErosionPainterViewOrbit) -> ErosionPainterPickTarget {
        resolve(point, viewSize: viewSize, snapshot: snapshot, orbit: orbit, clouds: true)
    }

    /// The cell under `point` by the rule of ``pick(_:viewSize:snapshot:orbit:)`` with the clouds skipped (the target
    /// of a cloud drag, clarification Q4): nil on the actions bars, the pip row, the gauge, off the board, and for
    /// unusable input. Deterministic.
    public static func cell(_ point: Vec2, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                            orbit: ErosionPainterViewOrbit) -> ErosionPainterCell? {
        if case .cell(let cell) = resolve(point, viewSize: viewSize, snapshot: snapshot, orbit: orbit, clouds: false) {
            return cell
        }
        return nil
    }

    /// The pick of `point` with or without the clouds (see ``pick(_:viewSize:snapshot:orbit:)``).
    static func resolve(_ point: Vec2, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                        orbit: ErosionPainterViewOrbit, clouds: Bool) -> ErosionPainterPickTarget {
        guard point.x.isFinite, point.y.isFinite, let view = camera(viewSize: viewSize, orbit: orbit) else {
            return .empty
        }
        if let c = cast(point, viewSize: viewSize, orbit: orbit) {
            if onEmptyRow(c, snapshot) { return .empty }
            if onGauge(c) { return .gauge }
        }
        if clouds {
            let rain: [(cell: ErosionPainterCell, fixed: Bool)] = ErosionPainterSceneGeometry.rainCells(snapshot)
            var index: Int = rain.count - 1
            while index >= 0 {
                let entry: (cell: ErosionPainterCell, fixed: Bool) = rain[index]
                index -= 1
                if hitsCloud(point, cell: entry.cell, viewSize: viewSize, snapshot: snapshot, camera: view) {
                    return .cloud(entry.cell, fixed: entry.fixed)
                }
            }
        }
        let order: [ErosionPainterCell] = ErosionPainterSceneGeometry.cellOrder(width: snapshot.level.width,
                                                                              height: snapshot.level.height)
        var index: Int = order.count - 1
        while index >= 0 {
            let cell: ErosionPainterCell = order[index]
            index -= 1
            if hitsTop(point, cell: cell, viewSize: viewSize, snapshot: snapshot, camera: view) { return .cell(cell) }
        }
        return .empty
    }

    /// The point of the plane z = 0 under view point `point` (origin top left, y down) of a view of `viewSize` points
    /// seen from the camera of `orbit` (clamped), in world units (x, y): the ray from the eye through the point cast
    /// onto the plane. Nil for a non-finite point, an unusable size, or a ray that does not meet the plane in front of
    /// the eye.
    public static func cast(_ point: Vec2, viewSize: Vec2, orbit: ErosionPainterViewOrbit) -> Vec2? {
        typealias G = ErosionPainterSceneGeometry
        guard point.x.isFinite, point.y.isFinite, let view = camera(viewSize: viewSize, orbit: orbit) else {
            return nil
        }
        let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = G.viewBasis(view)
        let tanHalf: Double = tan(view.fovY / 2)
        let x: Double = (2 * point.x / viewSize.x - 1) * tanHalf * view.aspect
        let y: Double = (1 - 2 * point.y / viewSize.y) * tanHalf
        let ray: SIMD3<Double> = basis.forward + basis.right * x + basis.up * y
        guard ray.z.isFinite, ray.z < 0 else { return nil }
        let t: Double = -view.eye.z / ray.z
        guard t.isFinite, t > 0 else { return nil }
        let hit: SIMD3<Double> = view.eye + ray * t
        guard hit.x.isFinite, hit.y.isFinite else { return nil }
        return Vec2(hit.x, hit.y)
    }

    /// The epoch the gauge shows at plane x `x` (clarification Q2): clamp(round((x + 0.95) / 1.9 · epochsRun), 0,
    /// epochsRun), halves away from zero; 0 for a non-finite x or epochs run below 1.
    public static func epoch(atPlaneX x: Double, epochsRun: Int) -> Int {
        guard x.isFinite, epochsRun > 0 else { return 0 }
        let raw: Double = ((x + 0.95) / 1.9 * Double(epochsRun)).rounded(.toNearestOrAwayFromZero)
        guard raw.isFinite else { return 0 }
        if raw <= 0 { return 0 }
        if raw >= Double(epochsRun) { return epochsRun }
        return Int(raw)
    }

    /// Whether plane point `c` lies inside the ledger gauge's plate: x −0.95 … 0.95, y −1.12 ± 0.045.
    public static func onGauge(_ c: Vec2) -> Bool {
        typealias G = ErosionPainterSceneGeometry
        return c.x >= G.plateLeft && c.x <= G.plateRight && abs(c.y - G.gaugeY) <= G.plateHalf
    }

    /// Whether plane point `c` lies on an actions bar's drawn rectangle or a drawn pip's square of `snapshot` (empty
    /// space, clarification Q1).
    static func onEmptyRow(_ c: Vec2, _ snapshot: ErosionPainterSceneSnapshot) -> Bool {
        typealias G = ErosionPainterSceneGeometry
        let halfWidth: Double = G.barFill * G.actionsSlot(snapshot) / 2
        let halfHeight: Double = G.actionsHeight / 2
        for bar in 0..<max(snapshot.budget, 0) {
            let centre: SIMD3<Double> = G.actionsBar(bar, snapshot)
            if abs(c.x - centre.x) <= halfWidth && abs(c.y - centre.y) <= halfHeight { return true }
        }
        let row: (pips: [(slot: Int, filled: Bool, kind: Double)], slots: Int) = G.pips(snapshot)
        let half: Double = min(G.pipHalf, 0.3 * G.pipSlotStep(row.slots))
        for pip in row.pips {
            let centre: SIMD3<Double> = G.pipCentre(pip.slot, slots: row.slots)
            if abs(c.x - centre.x) <= half && abs(c.y - centre.y) <= half { return true }
        }
        return false
    }

    /// Whether `point` lies within the projected radius 0.3·s grown by ``allowance`` of the projected centre of the
    /// main dome's base of the cloud over `cell`, seen through `camera` in a view of `viewSize` points.
    static func hitsCloud(_ point: Vec2, cell: ErosionPainterCell, viewSize: Vec2,
                          snapshot: ErosionPainterSceneSnapshot, camera: ErosionPainterCamera) -> Bool {
        typealias G = ErosionPainterSceneGeometry
        let centre: SIMD3<Double> = G.cloudCentre(cell, snapshot)
        guard let p = viewPoint(centre, viewSize: viewSize, camera: camera),
              let r = projectedExtent(G.cloudRadii[0] * snapshot.fitScale, at: centre, viewSize: viewSize,
                                      camera: camera) else { return false }
        let dx: Double = point.x - p.x
        let dy: Double = point.y - p.y
        return (dx * dx + dy * dy).squareRoot() <= r + allowance
    }

    /// The four corners of `cell`'s top square (half 0.5·s about its centre) at its shown height, in order around the
    /// square.
    public static func topCorners(_ cell: ErosionPainterCell,
                                  _ snapshot: ErosionPainterSceneSnapshot) -> [SIMD3<Double>] {
        let top: SIMD3<Double> = ErosionPainterSceneGeometry.topCentre(cell, snapshot)
        let h: Double = 0.5 * snapshot.fitScale
        return [SIMD3(top.x - h, top.y - h, top.z), SIMD3(top.x + h, top.y - h, top.z),
                SIMD3(top.x + h, top.y + h, top.z), SIMD3(top.x - h, top.y + h, top.z)]
    }

    /// Whether `point` lies inside (or on the edge of) the projected top square of `cell` seen through `camera` in a
    /// view of `viewSize` points; false when a corner is behind the eye.
    static func hitsTop(_ point: Vec2, cell: ErosionPainterCell, viewSize: Vec2,
                        snapshot: ErosionPainterSceneSnapshot, camera: ErosionPainterCamera) -> Bool {
        var corners: [Vec2] = []
        for corner in topCorners(cell, snapshot) {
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
