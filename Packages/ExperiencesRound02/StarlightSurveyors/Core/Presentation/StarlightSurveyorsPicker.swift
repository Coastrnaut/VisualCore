// StarlightSurveyorsPicker — feature 544 (R02-G25-04) T-R02G2504-003 (FR-R02G2504-007; SC-R02G2504-001;
// clarification Q1; research R1–R6; data-model.md; contracts/api.md). Analytic, deterministic picking of a touch on the
// drawn observatory. Everything is projected through the drawn camera (`StarlightSurveyorsViewOrbit.camera(aspect:)`,
// orbit included, aspect width / height) into view points (origin top left, x right, y down; the size is the view's
// size in points): `StarlightSurveyorsSceneGeometry.project(_:camera:)` scaled by the size. A world extent e at a
// point of depth t along the view axis becomes e / (t · tan(fovY / 2)) · height / 2 view points, and n view points at
// depth t are n · 2 · t · tan(fovY / 2) / height scene units. Of several hits the target drawn last wins, in the
// reverse of feature 543's painter's order (research R2):
//   1. sprites, later kinds first and within a kind later items first (the sprite pieces of
//      `StarlightSurveyorsSceneGeometry.paintOrder(_:)` at the picked orbit's drawn eye, so the anchors the plate hides
//      are skipped): tray markers (half 0.025), edge markers (0.03), designated stars of drawn pairs inside the
//      viewport (0.035), bright stars with their halo (0.058), plain stars (0.016), drawn sky anchors (0.012); a
//      finger within the projected half size plus ``StarlightSurveyorsPicker/allowance`` (12) points of the projected
//      centre gives ``StarlightSurveyorsPickTarget/star(_:_:)`` with the drawn mark;
//   2. a checkpoint pip within its projected radius (min(0.06, 1.4 / (2 · count)) / 2) plus 12 points, the nearest
//      projected centre of several, ties to the lower index (research R3);
//   3. a zoom dial segment: the finger cast onto the gauge plane y = −0.002 (``StarlightSurveyorsPicker/gaugePoint(_:
//      viewSize:orbit:)``) at a distance 0.14 … 0.19 from the dial centre (−0.75, −0.9) widened by 12 points converted
//      at the dial centre's depth, at a bearing 0° … 180° about it, picks segment ⌊(180° − angle) / (180° / n)⌋ clamped
//      to 0 … n − 1, so each gap between segments is split between its neighbours;
//   4. the rest of the gauge plate (cast onto y = 0, x −1 … 1, z −1 … −0.5; the actions bars lie on it) is empty space;
//   5. a lens ring: the finger cast onto y = −0.002 within 0.004 (half the line width) plus 12 points (converted at the
//      lens centre's depth) of its circle, later lenses first (research R4);
//   6. the plate with its rim (cast onto y = 0, |x| ≤ 0.52 and |z − 1.0| ≤ 0.52) and the bezel annulus (cast onto
//      y = 0.002, 0.74 … 0.80 from O) are empty space and hide every ring part behind them (research R5);
//   7. a gimbal ring (research R6): its centre circle of radius `ringRadii[r]` in the kernel's x–y plane turned by
//      `ringRotation(r, pose:)` and mapped by `scene(_:)` around O, sampled every 1° (``StarlightSurveyorsPicker/
//      ringSamples`` = 360 chords), hit within the projected tube radius (0.025; ``StarlightSurveyorsPicker/
//      toothReach`` 0.045 on the outer side of the outer ring, for its teeth) plus 12 points of the nearest chord,
//      converted at that chord's nearest point; of several rings the nearest centre line wins, ties to the inner ring;
//      teeth, ticks and pivots count as their ring;
//   8. anything else — the backdrop, constellation lines, ray tubes, gap lines, ghost markers, glare crosses, stardust,
//      sparkle and glow are never targets and hide nothing — and unusable input (a non-finite point, a size that is not
//      finite and positive) is ``StarlightSurveyorsPickTarget/empty``.
// A ring drag is read around ``StarlightSurveyorsPicker/centre(viewSize:orbit:)``, the projection P of O = (0, 0, 1.0)
// (`StarlightSurveyorsSweep`). Presentation only: the picker reads the snapshot and the view orbit and never changes
// the kernel. Modelled on `CrystalQuarryPicker` (feature 534).
import Foundation
import VisualCoreMath

/// Which drawn mark of a star a touch picked (feature 544, clarification Q1); every mark inspects its star.
public enum StarlightSurveyorsStarMark: Sendable, Hashable {
    /// The star's tray marker (a designated star nearer than the near depth).
    case tray
    /// The star's edge marker on the plate's rim (a designated star projected outside the viewport).
    case edge
    /// The designated star drawn at its drawn pair's plate point.
    case designated
    /// A bright star with its halo.
    case bright
    /// A plain star.
    case plain
    /// A designated star's sky anchor.
    case anchor
}

/// What a touch picked on the observatory (feature 544, clarification Q1; research R2). Unusable input is
/// ``empty``.
public enum StarlightSurveyorsPickTarget: Sendable, Hashable {
    /// Nothing: unusable input, the plate, the bezel, the gauge plate, or outside every target.
    case empty
    /// Star `index` of the level through its drawn mark.
    case star(Int, StarlightSurveyorsStarMark)
    /// Lens `index` of the level (its ring).
    case lens(Int)
    /// The gimbal ring turning about `axis` (outer z, middle y, inner x), with its teeth, ticks and pivots.
    case ring(StarlightSurveyorsAxis)
    /// The pip of checkpoint `index` (0-based).
    case pip(Int)
    /// Zoom dial segment `index`: the position in the level's zoom list.
    case dial(Int)
}

/// The analytic picker of the observatory (see the file header).
public enum StarlightSurveyorsPicker {
    /// How many view points every target reaches beyond its drawn extent, 12 (feature 534's).
    public static let allowance: Double = 12
    /// How many chords sample a ring's centre circle, 360 (every 1°).
    public static let ringSamples: Int = 360
    /// The tube radius on the outer side of the outer ring, 0.045 (the tube's 0.025 plus the teeth's 0.02).
    public static let toothReach: Double = 0.045

    typealias G = StarlightSurveyorsSceneGeometry

    // MARK: Camera and projection

    /// Whether `size` is usable: both components finite and positive.
    static func usable(_ size: Vec2) -> Bool {
        size.x.isFinite && size.y.isFinite && size.x > 0 && size.y > 0
    }

    /// The drawn camera of a view of `viewSize` points from `orbit`: aspect width / height. Nil for a size that is not
    /// finite and positive.
    static func camera(viewSize: Vec2, orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsViewCamera? {
        guard usable(viewSize) else { return nil }
        return orbit.camera(aspect: viewSize.x / viewSize.y)
    }

    /// The unit view axis, right and up directions of `camera`, read from the rows of its view matrix.
    static func basis(_ camera: StarlightSurveyorsViewCamera)
        -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let v: Mat4 = camera.view
        let right: SIMD3<Double> = SIMD3(v.c0.x, v.c1.x, v.c2.x)
        let up: SIMD3<Double> = SIMD3(v.c0.y, v.c1.y, v.c2.y)
        let forward: SIMD3<Double> = SIMD3(-v.c0.z, -v.c1.z, -v.c2.z)
        return (forward: forward, right: right, up: up)
    }

    /// World `point` in view points (origin top left, x right, y down) of a view of `viewSize` points seen through
    /// `camera`: `StarlightSurveyorsSceneGeometry.project(_:camera:)` scaled by the size. Nil when the point is not
    /// finite or behind the eye, or the size is unusable.
    static func viewPoint(_ point: SIMD3<Double>, viewSize: Vec2, camera: StarlightSurveyorsViewCamera) -> Vec2? {
        guard usable(viewSize), let v = G.project(point, camera: camera) else { return nil }
        let p: Vec2 = Vec2(v.x * viewSize.x, v.y * viewSize.y)
        guard p.x.isFinite, p.y.isFinite else { return nil }
        return p
    }

    /// View points per scene unit at `point` seen through `camera` in a view of `viewSize` points:
    /// height / (2 · depth · tan(fovY / 2)). Nil when the point is not in front of the eye or the size is unusable.
    static func pointsPerUnit(at point: SIMD3<Double>, viewSize: Vec2,
                              camera: StarlightSurveyorsViewCamera) -> Double? {
        guard usable(viewSize) else { return nil }
        let depth: Double = G.dot(point - camera.eye, basis(camera).forward)
        let tanHalf: Double = tan(camera.fovY / 2)
        guard depth.isFinite, depth > 0, tanHalf.isFinite, tanHalf > 0 else { return nil }
        let scale: Double = viewSize.y / (2 * depth * tanHalf)
        return scale.isFinite && scale > 0 ? scale : nil
    }

    /// The point (x, z) of the plane y = `planeY` under view point `point` of a view of `viewSize` points seen through
    /// `camera`: the ray from the eye through the point cast onto the plane. Nil for a non-finite point, an unusable
    /// size, or a ray that does not meet the plane in front of the eye.
    static func cast(_ point: Vec2, viewSize: Vec2, camera: StarlightSurveyorsViewCamera,
                     planeY: Double) -> SIMD2<Double>? {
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

    /// The distance in view points between `a` and `b`.
    static func distance(_ a: Vec2, _ b: Vec2) -> Double {
        let dx: Double = a.x - b.x
        let dy: Double = a.y - b.y
        return (dx * dx + dy * dy).squareRoot()
    }

    // MARK: Picking

    /// The pick of `point` (view points, origin top left, y down) in a view of `viewSize` points showing `snapshot`
    /// from the camera of `orbit`, in the order of the file header: sprites, pips, dial segments, the gauge plate
    /// (empty), lens rings, the plate and the bezel (empty), gimbal rings, else ``StarlightSurveyorsPickTarget/empty``
    /// (also for a non-finite point or a size that is not finite and positive). Deterministic.
    public static func pick(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                            orbit: StarlightSurveyorsViewOrbit) -> StarlightSurveyorsPickTarget {
        guard point.x.isFinite, point.y.isFinite, let view = camera(viewSize: viewSize, orbit: orbit) else {
            return .empty
        }
        if let star = pickStar(point, viewSize: viewSize, snapshot: snapshot, orbit: orbit, camera: view) {
            return star
        }
        if let pip = pickPip(point, viewSize: viewSize, snapshot: snapshot, camera: view) { return .pip(pip) }
        if let segment = dial(point, viewSize: viewSize, snapshot: snapshot, camera: view) { return .dial(segment) }
        if onGaugePlate(point, viewSize: viewSize, camera: view) { return .empty }
        if let lens = pickLens(point, viewSize: viewSize, snapshot: snapshot, camera: view) { return .lens(lens) }
        if onPlateOrBezel(point, viewSize: viewSize, camera: view) { return .empty }
        if let axis = pickRing(point, viewSize: viewSize, pose: snapshot.pose, camera: view) { return .ring(axis) }
        return .empty
    }

    /// The mark and picked half size of a sprite kind that is a target: tray 0.025, edge 0.03, designated 0.035,
    /// bright 0.058 (the halo), plain 0.016, anchor 0.012; nil for the sprites that are never targets.
    static func mark(_ kind: StarlightSurveyorsElement.Kind) -> (mark: StarlightSurveyorsStarMark, half: Double)? {
        switch kind {
        case .trayMarker: return (.tray, G.trayHalf)
        case .edgeMarker: return (.edge, G.edgeHalf)
        case .designatedStar: return (.designated, G.designatedHalf)
        case .brightStar: return (.bright, G.haloHalf)
        case .plainStar: return (.plain, G.plainHalf)
        case .anchor: return (.anchor, G.anchorHalf)
        default: return nil
        }
    }

    /// The star mark under `point`: the sprite pieces of `snapshot` seen from `orbit` (its drawn eye hides anchors)
    /// in reverse drawing order, the first within its projected half size plus ``allowance``; nil when none.
    static func pickStar(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                         orbit: StarlightSurveyorsViewOrbit,
                         camera: StarlightSurveyorsViewCamera) -> StarlightSurveyorsPickTarget? {
        let seen: StarlightSurveyorsSceneSnapshot = snapshot.orbit == orbit.clamped()
            ? snapshot : snapshot.orbiting(orbit)
        let pieces: [G.Piece] = G.spritePieces(G.Layout(seen))
        var index: Int = pieces.count - 1
        while index >= 0 {
            let element: StarlightSurveyorsElement = pieces[index].element
            index -= 1
            guard let target = mark(element.kind),
                  let p = viewPoint(element.centre, viewSize: viewSize, camera: camera),
                  let scale = pointsPerUnit(at: element.centre, viewSize: viewSize, camera: camera) else { continue }
            if distance(point, p) <= target.half * scale + allowance { return .star(element.item, target.mark) }
        }
        return nil
    }

    /// The pip under `point`: of the pips whose projected radius plus ``allowance`` holds it, the nearest projected
    /// centre, ties to the lower index; nil when none.
    static func pickPip(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                        camera: StarlightSurveyorsViewCamera) -> Int? {
        let radius: Double = G.pipSize(snapshot) / 2
        var best: (index: Int, distance: Double)? = nil
        for index in snapshot.level.checkpoints.indices {
            let c: SIMD3<Double> = G.pip(index, snapshot)
            guard let p = viewPoint(c, viewSize: viewSize, camera: camera),
                  let scale = pointsPerUnit(at: c, viewSize: viewSize, camera: camera) else { continue }
            let d: Double = distance(point, p)
            guard d <= radius * scale + allowance else { continue }
            if let current = best, current.distance <= d { continue }
            best = (index, d)
        }
        return best?.index
    }

    /// The zoom dial segment under `point` seen through `camera` (file header, step 3); nil off the dial or for a level
    /// without zooms.
    static func dial(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                     camera: StarlightSurveyorsViewCamera) -> Int? {
        let count: Int = snapshot.level.zooms.count
        guard count > 0, let hit = cast(point, viewSize: viewSize, camera: camera, planeY: G.gaugeFrontY) else {
            return nil
        }
        let centre: SIMD3<Double> = SIMD3(G.dialCentre.x, G.gaugeFrontY, G.dialCentre.y)
        guard let scale = pointsPerUnit(at: centre, viewSize: viewSize, camera: camera) else { return nil }
        let widen: Double = allowance / scale
        let dx: Double = hit.x - G.dialCentre.x
        let dz: Double = hit.y - G.dialCentre.y
        let reach: Double = (dx * dx + dz * dz).squareRoot()
        guard reach >= G.currentInner - widen, reach <= G.currentOuter + widen else { return nil }
        let angle: Double = atan2(dz, dx)
        guard angle >= 0, angle <= Double.pi else { return nil }
        let step: Double = Double.pi / Double(count)
        let raw: Double = ((Double.pi - angle) / step).rounded(.down)
        guard raw.isFinite else { return nil }
        return min(max(Int(raw), 0), count - 1)
    }

    /// Whether `point` falls on the gauge plate (cast onto y = 0 inside x −1 … 1, z −1 … −0.5).
    static func onGaugePlate(_ point: Vec2, viewSize: Vec2, camera: StarlightSurveyorsViewCamera) -> Bool {
        guard let hit = cast(point, viewSize: viewSize, camera: camera, planeY: G.plateY) else { return false }
        return hit.x >= G.gaugeLeft && hit.x <= G.gaugeRight && hit.y >= G.gaugeLow && hit.y <= G.gaugeHigh
    }

    /// The lens whose ring lies under `point` (cast onto y = −0.002 within half the line width plus ``allowance`` at
    /// the lens centre's depth of its circle), later lenses first; nil when none.
    static func pickLens(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                         camera: StarlightSurveyorsViewCamera) -> Int? {
        guard let hit = cast(point, viewSize: viewSize, camera: camera, planeY: G.lensY) else { return nil }
        let lenses: [StarlightSurveyorsLens] = snapshot.level.lenses
        for index in lenses.indices.reversed() {
            let lens: StarlightSurveyorsLens = lenses[index]
            let c: SIMD3<Double> = G.lensCentre(lens)
            guard let scale = pointsPerUnit(at: c, viewSize: viewSize, camera: camera) else { continue }
            let dx: Double = hit.x - c.x
            let dz: Double = hit.y - c.z
            let off: Double = abs((dx * dx + dz * dz).squareRoot() - G.lensRadius(lens))
            if off <= G.lensLineWidth / 2 + allowance / scale { return index }
        }
        return nil
    }

    /// Whether `point` falls on the plate with its rim (cast onto y = 0, |x| ≤ 0.52, |z − 1.0| ≤ 0.52) or on the
    /// bezel (cast onto y = 0.002, 0.74 … 0.80 from O).
    static func onPlateOrBezel(_ point: Vec2, viewSize: Vec2, camera: StarlightSurveyorsViewCamera) -> Bool {
        let half: Double = G.plateHalf + G.rimWidth
        if let hit = cast(point, viewSize: viewSize, camera: camera, planeY: G.plateY),
           abs(hit.x - G.centre.x) <= half, abs(hit.y - G.centre.z) <= half {
            return true
        }
        if let hit = cast(point, viewSize: viewSize, camera: camera, planeY: G.bezelY) {
            let dx: Double = hit.x - G.centre.x
            let dz: Double = hit.y - G.centre.z
            let r: Double = (dx * dx + dz * dz).squareRoot()
            if r >= G.bezelInner && r <= G.bezelOuter { return true }
        }
        return false
    }

    /// The scene points of ring `ring`'s centre circle at `pose`, ``ringSamples`` of them every 1° from the local
    /// +x (the polyline closes from the last back to the first).
    static func ringSamplePoints(_ ring: Int, pose: StarlightSurveyorsPose) -> [SIMD3<Double>] {
        let m: [[Double]] = G.ringRotation(ring, pose: pose)
        let radius: Double = G.ringRadii[min(max(ring, 0), 2)]
        var points: [SIMD3<Double>] = []
        points.reserveCapacity(ringSamples)
        for k in 0..<ringSamples {
            let t: Double = 2 * Double.pi * Double(k) / Double(ringSamples)
            points.append(G.ringPoint(m, SIMD3(cos(t), sin(t), 0) * radius))
        }
        return points
    }

    /// The distance in view points from `point` to ring `ring`'s projected centre polyline at `pose` (the nearest
    /// chord, ties to the first) and whether it lies within that chord's reach: the tube radius (``toothReach`` on the
    /// outer side of the outer ring) converted at the chord's nearest point, plus ``allowance``. Nil when no chord is
    /// in front of the eye.
    static func ringDistance(_ ring: Int, _ point: Vec2, viewSize: Vec2, pose: StarlightSurveyorsPose,
                             camera: StarlightSurveyorsViewCamera) -> (distance: Double, hit: Bool)? {
        let world: [SIMD3<Double>] = ringSamplePoints(ring, pose: pose)
        var view: [Vec2?] = []
        view.reserveCapacity(world.count)
        for p in world { view.append(viewPoint(p, viewSize: viewSize, camera: camera)) }
        var best: (distance: Double, chord: Int, u: Double)? = nil
        for k in 0..<world.count {
            guard let a = view[k], let b = view[(k + 1) % world.count] else { continue }
            let ex: Double = b.x - a.x
            let ey: Double = b.y - a.y
            let length: Double = ex * ex + ey * ey
            var u: Double = 0
            if length > 0 { u = min(max(((point.x - a.x) * ex + (point.y - a.y) * ey) / length, 0), 1) }
            let d: Double = distance(point, Vec2(a.x + ex * u, a.y + ey * u))
            guard d.isFinite else { continue }
            if let current = best, current.distance <= d { continue }
            best = (d, k, u)
        }
        guard let nearest = best else { return nil }
        let a: SIMD3<Double> = world[nearest.chord]
        let b: SIMD3<Double> = world[(nearest.chord + 1) % world.count]
        let q: SIMD3<Double> = a + (b - a) * nearest.u
        guard let scale = pointsPerUnit(at: q, viewSize: viewSize, camera: camera) else { return nil }
        var tube: Double = G.ringTube
        if ring == 0, let q2 = viewPoint(q, viewSize: viewSize, camera: camera),
           let out = viewPoint(q + G.unit(q - G.centre) * toothReach, viewSize: viewSize, camera: camera) {
            let side: Double = (point.x - q2.x) * (out.x - q2.x) + (point.y - q2.y) * (out.y - q2.y)
            if side > 0 { tube = toothReach }
        }
        return (nearest.distance, nearest.distance <= tube * scale + allowance)
    }

    /// The gimbal ring under `point` at `pose`: of the rings within reach, the nearest centre line, ties to the inner
    /// ring; nil when none.
    static func pickRing(_ point: Vec2, viewSize: Vec2, pose: StarlightSurveyorsPose,
                         camera: StarlightSurveyorsViewCamera) -> StarlightSurveyorsAxis? {
        var best: (ring: Int, distance: Double)? = nil
        var ring: Int = 2
        while ring >= 0 {
            if let r = ringDistance(ring, point, viewSize: viewSize, pose: pose, camera: camera), r.hit {
                if best == nil || r.distance < best!.distance { best = (ring, r.distance) }
            }
            ring -= 1
        }
        guard let found = best else { return nil }
        return G.ringAxis(found.ring)
    }

    // MARK: Reading points

    /// P: the projection of O = (0, 0, 1.0) in view points through the camera of `orbit` in a view of `viewSize`
    /// points, the centre a ring drag is read around (research R7). Nil for a size that is not finite and positive.
    public static func centre(viewSize: Vec2, orbit: StarlightSurveyorsViewOrbit) -> Vec2? {
        guard let view = camera(viewSize: viewSize, orbit: orbit) else { return nil }
        return viewPoint(G.centre, viewSize: viewSize, camera: view)
    }

    /// The point (x, z) of the gauge plane y = −0.002 under `point` (view points) through the camera of `orbit` in a
    /// view of `viewSize` points. Nil for a non-finite point, a size that is not finite and positive, or a ray that
    /// does not meet the plane in front of the eye.
    public static func gaugePoint(_ point: Vec2, viewSize: Vec2,
                                  orbit: StarlightSurveyorsViewOrbit) -> SIMD2<Double>? {
        guard let view = camera(viewSize: viewSize, orbit: orbit) else { return nil }
        return cast(point, viewSize: viewSize, camera: view, planeY: G.gaugeFrontY)
    }

    /// The zoom dial segment under `point` (view points) of `snapshot`'s level through the camera of `orbit` in a view
    /// of `viewSize` points, by the dial rule alone (file header, step 3; nothing drawn over the dial is considered).
    /// Nil off the dial, for a level without zooms, or for unusable input.
    public static func dialSegment(_ point: Vec2, viewSize: Vec2, snapshot: StarlightSurveyorsSceneSnapshot,
                                   orbit: StarlightSurveyorsViewOrbit) -> Int? {
        guard point.x.isFinite, point.y.isFinite, let view = camera(viewSize: viewSize, orbit: orbit) else {
            return nil
        }
        return dial(point, viewSize: viewSize, snapshot: snapshot, camera: view)
    }
}
