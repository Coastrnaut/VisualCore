// SceneInputTestKit.swift — feature R03-G06-06 T-R03G0606-039 (agent S) (CLAUDE.md rule 13). The pure input-test
// support the six round-three input tests (Gradient Locksmith, Color Alchemy Spires, Prism Symphony, Harmonic
// Archipelago, Ripple Clockwork, Harmonic Helix) each kept privately, lifted with the same arithmetic in the same
// order so every synthetic event, sampled point and probe line stays bit-identical:
//   - `ScenePointerScript`: one-pointer scripts (pointer id 1, one move per 1/60 s from `t0`, `t0 + i / 60`): a drag
//     by a fixed step, a straight drag to an end point, a twist tangential about a `RingTwist` centre in the
//     direction of positive travel (its summed travel returned too), and a tap (down, up 0.05 s later);
//   - `PickableSampling.points(of:in:limit:)`: the world points of one pickable (tube or ribbon samples, mesh
//     vertices, none for any other shape), at most `limit`, evenly strided from the middle of the first stride;
//   - `SceneOutputLog`: the list of outputs an input view handed to its output handler, in order.
// R03-G06-06 T-R03G0606-051 (agent X): the pick-point search of Gradient Locksmith's and Color Alchemy Spires' input
// tests (`partPoint`, `pinPoint`), lifted with the same order and arithmetic:
//   - `PickableSampling.centroids(of:limit:)`: the centroids of a mesh's triangles, every max(1, count ÷ limit)-th
//     triangle from the first;
//   - `PickableSampling.firstPoint(among:viewport:margin:clearOf:clearance:project:hit:)` and
//     `point(among:viewport:margin:clearOf:clearance:project:accepts:)`: the first world point that projects on screen
//     (more than `margin` inside the viewport), lies more than `clearance` from a twist centre and is picked as wanted.
// R03-G06-06 T-R03G0606-055 (agent W): the empty-point grid search of the same two input tests (`emptyPoint`), lifted
// with the same scan order and arithmetic so every returned point is bit-identical:
//   - `PickableSampling.gridPoint(viewport:margin:steps:accepts:)`: the first point of a margin-inset
//     (steps + 1) × (steps + 1) grid, row by row, that `accepts` (for example "the pick names nothing").
// R03-G08-06 lift M6 (T-R03G0806-006, agent B; research D8): the independent geometry oracles that the seven
// round-three interaction tests (Bessel Fountain, Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago,
// Harmonic Helix, Prism Symphony, Ripple Clockwork) each kept as a byte-equal private copy, lifted with the same
// parameter lists, arithmetic and order:
//   - `SceneTestGeometry.viewProjection`, `screen`, `inside` (≥ on every edge, unlike `PickableSampling.isInside`'s
//     strict >): byte-equal in all seven;
//   - `SceneTestGeometry.rayHitsBox` (slab test) and `triangleEntry` (two-sided Möller–Trumbore with 1e-12 slack):
//     byte-equal in Fountain, Locksmith, Spires, Archipelago and Prism Symphony; `triangleEntry(_:_:mesh:)` is the
//     nearest entry over a whole mesh built on it. None of them calls `ScenePicker`.
// Test support (rule R5): compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`, never in a Release app. Pure and
// deterministic: no clock, no randomness, no UIKit.
#if DEBUG || VISUALCORE_AUTOMATION
import VisualCoreMath

/// Synthetic one-pointer event scripts of the input tests (see the file header).
///
/// Range: every event has pointer id ``pointerID``; move i (1 … moves) is stamped `t0 + i / 60`, the up (when
/// released) `t0 + (moves + 1) / 60`. Cost: O(moves). Deterministic.
public enum ScenePointerScript {
    /// The pointer id of every scripted event: 1.
    public static let pointerID: Int = 1
    /// The event rate of a script, events per second: 60.
    public static let rate: Double = 60
    /// The time from down to up of ``tap(at:t0:)``, seconds: 0.05.
    public static let tapHold: Double = 0.05

    /// A drag: down at `start` at `t0`, `moves` moves of `step` each (view points), then up at the last point (no up
    /// when `release` is false).
    ///
    /// Precondition: `moves` ≥ 1. Range: any finite points and times. Cost: O(moves). Deterministic.
    public static func drag(from start: Vec2, step: Vec2, moves: Int, t0: Double = 1,
                            release: Bool = true) -> [PointerEvent] {
        precondition(moves >= 1, "ScenePointerScript needs at least one move")
        var events: [PointerEvent] = [PointerEvent(id: pointerID, phase: .began, location: start, timestamp: t0)]
        var p: Vec2 = start
        for i in 1...moves {
            p = Vec2(p.x + step.x, p.y + step.y)
            events.append(PointerEvent(id: pointerID, phase: .moved, location: p, timestamp: t0 + Double(i) / rate))
        }
        if release {
            events.append(PointerEvent(id: pointerID, phase: .ended, location: p,
                                       timestamp: t0 + Double(moves + 1) / rate))
        }
        return events
    }

    /// A straight drag: down at `start` at `t0`, `moves` evenly spaced moves to `end` (move i at
    /// `start + (end − start) · i / moves`), then up at `end` (no up when `release` is false).
    ///
    /// Precondition: `moves` ≥ 1. Range: any finite points and times. Cost: O(moves). Deterministic.
    public static func drag(from start: Vec2, to end: Vec2, moves: Int, t0: Double,
                            release: Bool = true) -> [PointerEvent] {
        precondition(moves >= 1, "ScenePointerScript needs at least one move")
        var events: [PointerEvent] = [PointerEvent(id: pointerID, phase: .began, location: start, timestamp: t0)]
        for i in 1...moves {
            let f: Double = Double(i) / Double(moves)
            let p: Vec2 = Vec2(start.x + (end.x - start.x) * f, start.y + (end.y - start.y) * f)
            events.append(PointerEvent(id: pointerID, phase: .moved, location: p, timestamp: t0 + Double(i) / rate))
        }
        if release {
            events.append(PointerEvent(id: pointerID, phase: .ended, location: end,
                                       timestamp: t0 + Double(moves + 1) / rate))
        }
        return events
    }

    /// A twist: down at `start` at `t0`, `moves` moves of `arc` view points each, tangential about `twist.centre`
    /// and turned to the direction of positive `twist.travel`, then up at the last point (no up when `release` is
    /// false); with the summed travel of the moves. Without a twist (nil) it is the drag of step (`arc`, 0) and the
    /// travel is 0.
    ///
    /// A finger at the centre moves along the tangent of a 1e-9 radius. Precondition: `moves` ≥ 1. Range: any finite
    /// input. Cost: O(moves). Deterministic.
    public static func twist(from start: Vec2, twist: RingTwist?, arc: Double, moves: Int, t0: Double = 1,
                             release: Bool = true) -> (events: [PointerEvent], travel: Double) {
        self.twist(from: start, twist: twist, arc: arc, moves: moves, t0: t0, release: release, direction: 1)
    }

    /// The twist of ``twist(from:twist:arc:moves:t0:release:)`` with every move turned to the sign of `direction` in
    /// `twist.travel`: positive travel for +1 (that twist), negative travel for -1, so the summed travel is negative
    /// (feature R03-G06-09, a turn against the ring's sense). Without a twist (nil) it is the drag of step (`arc`, 0)
    /// and the travel is 0, whatever the direction.
    ///
    /// Precondition: `moves` ≥ 1. Range: any finite input; `direction` is read by its sign (0 counts as +1).
    /// Cost: O(moves). Deterministic.
    public static func twist(from start: Vec2, twist: RingTwist?, arc: Double, moves: Int, t0: Double,
                             release: Bool, direction: Int) -> (events: [PointerEvent], travel: Double) {
        guard let twist else {
            return (drag(from: start, step: Vec2(arc, 0), moves: moves, t0: t0, release: release), 0)
        }
        precondition(moves >= 1, "ScenePointerScript needs at least one move")
        var events: [PointerEvent] = [PointerEvent(id: pointerID, phase: .began, location: start, timestamp: t0)]
        var p: Vec2 = start
        var travel: Double = 0
        for i in 1...moves {
            let rx: Double = p.x - twist.centre.x
            let ry: Double = p.y - twist.centre.y
            let length: Double = max((rx * rx + ry * ry).squareRoot(), 1e-9)
            var delta: Vec2 = Vec2(-ry / length * arc, rx / length * arc)
            if twist.travel(at: p, delta: delta) * Double(direction) < 0 { delta = Vec2(-delta.x, -delta.y) }
            travel += twist.travel(at: p, delta: delta)
            p = Vec2(p.x + delta.x, p.y + delta.y)
            events.append(PointerEvent(id: pointerID, phase: .moved, location: p, timestamp: t0 + Double(i) / rate))
        }
        if release {
            events.append(PointerEvent(id: pointerID, phase: .ended, location: p,
                                       timestamp: t0 + Double(moves + 1) / rate))
        }
        return (events, travel)
    }

    /// A tap at `point`: down at `t0`, up ``tapHold`` seconds later at the same point.
    ///
    /// Range: any finite point and time. Cost: O(1). Deterministic.
    public static func tap(at point: Vec2, t0: Double) -> [PointerEvent] {
        [PointerEvent(id: pointerID, phase: .began, location: point, timestamp: t0),
         PointerEvent(id: pointerID, phase: .ended, location: point, timestamp: t0 + tapHold)]
    }
}

/// The world points of a pickable that the input tests project to find a view point picking it.
///
/// Cost: O(limit) after the lookup. Deterministic.
public enum PickableSampling {
    /// The world points of the first pickable named `id` in `pickables`: its tube or ribbon samples or its mesh
    /// vertices (none for any other shape or when no pickable has the id); when there are more than `limit`, every
    /// (count ÷ limit)-th point from index count ÷ (2 · limit), at most `limit` of them.
    ///
    /// Precondition: `limit` ≥ 1. Range: 0 … `limit` points. Cost: O(n + limit) for n pickables. Deterministic.
    public static func points(of id: Int, in pickables: [Pickable], limit: Int) -> [Vec3] {
        precondition(limit >= 1, "PickableSampling needs a positive limit")
        var all: [Vec3] = []
        for pickable in pickables where pickable.id == id {
            switch pickable.shape {
            case .tube(let samples, _): all = samples.positions
            case .ribbon(let samples, _): all = samples.positions
            case .mesh(let mesh): all = mesh.positions
            default: all = []
            }
            break
        }
        guard all.count > limit else { return all }
        var out: [Vec3] = []
        let stride: Int = all.count / limit
        var i: Int = all.count / (2 * limit)
        while i < all.count && out.count < limit {
            out.append(all[i])
            i += stride
        }
        return out
    }

    /// The centroids ((a + b + c) ÷ 3 per axis) of the triangles of `mesh`: every max(1, count ÷ `limit`)-th
    /// triangle from the first, in order (about `limit` of them, all when there are fewer; none without triangles).
    ///
    /// Precondition: `limit` ≥ 1. Range: 0 … count points. Cost: O(min(count, limit)). Deterministic.
    public static func centroids(of mesh: Mesh, limit: Int) -> [Vec3] {
        precondition(limit >= 1, "PickableSampling needs a positive limit")
        let count: Int = mesh.triangleCount
        var out: [Vec3] = []
        guard count > 0 else { return out }
        let stride: Int = max(1, count / limit)
        var t: Int = 0
        while t < count {
            let a: Vec3 = mesh.positions[Int(mesh.indices[t * 3])]
            let b: Vec3 = mesh.positions[Int(mesh.indices[t * 3 + 1])]
            let c: Vec3 = mesh.positions[Int(mesh.indices[t * 3 + 2])]
            out.append(Vec3((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3, (a.z + b.z + c.z) / 3))
            t += stride
        }
        return out
    }

    /// Whether view point `point` lies more than `margin` points inside a viewport of `viewport` points on every
    /// edge (strict comparisons, as the input tests' `inside`).
    ///
    /// Range: any finite point; a margin of half a side or more admits nothing. Cost: O(1). Deterministic.
    public static func isInside(_ point: Vec2, viewport: Vec2, margin: Double) -> Bool {
        point.x > margin && point.x < viewport.x - margin && point.y > margin && point.y < viewport.y - margin
    }

    /// The first of `worlds`, in order, whose view point (`project`, nil behind the camera) lies inside the viewport
    /// (``isInside(_:viewport:margin:)``), more than `clearance` points from `centre` when one is given, and that
    /// `hit` answers with a value; that view point and value, or nil when none does.
    ///
    /// Range: any points (empty: nil). Cost: O(n) calls of `project` and at most n of `hit`. Deterministic when the
    /// closures are.
    public static func firstPoint<Hit>(among worlds: [Vec3], viewport: Vec2, margin: Double,
                                       clearOf centre: Vec2? = nil, clearance: Double = 0, project: (Vec3) -> Vec2?,
                                       hit: (Vec2) -> Hit?) -> (point: Vec2, hit: Hit)? {
        for world in worlds {
            guard let point = project(world), isInside(point, viewport: viewport, margin: margin) else { continue }
            if let centre, (point - centre).length <= clearance { continue }
            if let value = hit(point) { return (point, value) }
        }
        return nil
    }

    /// The view point of ``firstPoint(among:viewport:margin:clearOf:clearance:project:hit:)`` for a yes-or-no pick:
    /// the first on-screen point clear of `centre` that `accepts` (for example "the pick names the wanted part").
    ///
    /// Range: any points (empty: nil). Cost: O(n) calls of `project` and at most n of `accepts`. Deterministic when
    /// the closures are.
    public static func point(among worlds: [Vec3], viewport: Vec2, margin: Double, clearOf centre: Vec2? = nil,
                             clearance: Double = 0, project: (Vec3) -> Vec2?,
                             accepts: (Vec2) -> Bool) -> Vec2? {
        let found: (point: Vec2, hit: Bool)? = firstPoint(
            among: worlds, viewport: viewport, margin: margin, clearOf: centre, clearance: clearance,
            project: project, hit: { (point: Vec2) -> Bool? in accepts(point) ? true : nil })
        return found?.point
    }

    /// The first point, row by row (top to bottom, each row left to right), of a grid of (`steps` + 1) ×
    /// (`steps` + 1) view points spanning the viewport inset by `margin` points on every edge (corners included)
    /// that `accepts`, or nil when none does. Grid point (column c, row r) is
    /// (margin + (viewport.x − 2 · margin) · c ÷ steps, margin + (viewport.y − 2 · margin) · r ÷ steps), evaluated
    /// in that order.
    ///
    /// Precondition: `steps` ≥ 1. Range: any finite viewport and margin (a margin past half a side mirrors the grid).
    /// Cost: at most (steps + 1)² calls of `accepts`. Deterministic when the closure is.
    public static func gridPoint(viewport: Vec2, margin: Double, steps: Int, accepts: (Vec2) -> Bool) -> Vec2? {
        precondition(steps >= 1, "PickableSampling needs at least one grid step")
        for row in 0...steps {
            for column in 0...steps {
                let point: Vec2 = Vec2(margin + (viewport.x - 2 * margin) * Double(column) / Double(steps),
                                       margin + (viewport.y - 2 * margin) * Double(row) / Double(steps))
                if accepts(point) { return point }
            }
        }
        return nil
    }
}

/// Independent geometry oracles of the interaction tests (R03-G08-06 M6): projection, the inclusive on-screen
/// test and brute-force ray tests that never call ``ScenePicker``, so a test can check the picker against them.
///
/// Every function is pure and keeps the arithmetic and order of the games' former private copies, so results are
/// bit-identical to them. Cost: O(1) each, O(t) for a mesh of t triangles. Deterministic.
public enum SceneTestGeometry {
    /// The view-projection of `camera` for `viewport` (aspect `viewport.x / viewport.y`).
    ///
    /// Range: any camera; a non-positive or non-finite aspect falls back to 1 (``OrbitCamera``'s rule).
    /// Cost: O(1). Deterministic.
    public static func viewProjection(_ camera: OrbitCamera, _ viewport: Vec2) -> Mat4 {
        camera.viewProjection(aspect: viewport.x / viewport.y)
    }

    /// The screen point (view points, origin top left, y down) of `world` seen by `camera` in `viewport`, or nil
    /// behind the camera (``ScreenProjection/project(_:viewProjection:viewport:)``).
    ///
    /// Range: any point, possibly outside the viewport; nil for a non-finite input or a viewport that is not finite
    /// and positive. Cost: O(1). Deterministic.
    public static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2? {
        ScreenProjection.project(world, viewProjection: viewProjection(camera, viewport), viewport: viewport)?.point
    }

    /// Whether `point` lies at least `margin` inside `viewport` on every edge (inclusive: a point exactly `margin`
    /// from an edge is inside, unlike ``PickableSampling/isInside(_:viewport:margin:)``).
    ///
    /// Range: any finite point; false for NaN; a margin above half a side admits nothing. Cost: O(1). Deterministic.
    public static func inside(_ point: Vec2, _ viewport: Vec2, margin: Double) -> Bool {
        point.x >= margin && point.x <= viewport.x - margin && point.y >= margin && point.y <= viewport.y - margin
    }

    /// Whether the ray `o + t · d` (t ≥ 0) meets the closed box [`low`, `high`] (slab test). An axis with
    /// |d| < 1e-300 counts as parallel: the ray misses unless `o` lies within that slab, edges included. A ray that
    /// starts inside the box or touches only a face, edge or corner meets it.
    ///
    /// Range: any finite input, `low` ≤ `high` per axis; `d` need not be unit. Cost: O(1). Deterministic.
    public static func rayHitsBox(_ o: Vec3, _ d: Vec3, _ low: Vec3, _ high: Vec3) -> Bool {
        var enter: Double = 0
        var exit: Double = Double.infinity
        let origin: [Double] = [o.x, o.y, o.z]
        let direction: [Double] = [d.x, d.y, d.z]
        let lows: [Double] = [low.x, low.y, low.z]
        let highs: [Double] = [high.x, high.y, high.z]
        for axis in 0..<3 {
            if abs(direction[axis]) < 1e-300 {
                if origin[axis] < lows[axis] || origin[axis] > highs[axis] { return false }
                continue
            }
            var t0: Double = (lows[axis] - origin[axis]) / direction[axis]
            var t1: Double = (highs[axis] - origin[axis]) / direction[axis]
            if t0 > t1 { swap(&t0, &t1) }
            enter = max(enter, t0)
            exit = min(exit, t1)
            if enter > exit { return false }
        }
        return true
    }

    /// The two-sided Möller–Trumbore parameter t ≥ 0 at which the ray `o + t · d` meets triangle `a`, `b`, `c`, or
    /// nil. Barycentric slack 1e-12 (edges and vertices hit); a degenerate triangle or a ray parallel to its plane
    /// (|det| ≤ 1e-12 · |b − a| · |c − a|) misses. t is a distance when `d` is unit.
    ///
    /// Range: t in [0, ∞); nil behind the origin. Cost: O(1). Deterministic.
    public static func triangleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ c: Vec3) -> Double? {
        let e1: Vec3 = b - a
        let e2: Vec3 = c - a
        let p: Vec3 = d.cross(e2)
        let det: Double = e1.dot(p)
        let scale: Double = e1.length * e2.length
        guard scale > 0, abs(det) > 1e-12 * scale else { return nil }
        let inv: Double = 1 / det
        let s: Vec3 = o - a
        let u: Double = s.dot(p) * inv
        guard u >= -1e-12, u <= 1 + 1e-12 else { return nil }
        let q: Vec3 = s.cross(e1)
        let v: Double = d.dot(q) * inv
        guard v >= -1e-12, u + v <= 1 + 1e-12 else { return nil }
        let t: Double = e2.dot(q) * inv
        return t >= 0 ? t : nil
    }

    /// The smallest ``triangleEntry(_:_:_:_:_:)`` of the ray over the triangles of `mesh`, in index order (a tie
    /// keeps the first), or nil when none is met. A triangle naming a vertex outside `mesh.positions` is skipped.
    ///
    /// Range: t in [0, ∞); a ray from inside a closed mesh returns its exit. Cost: O(t) for t triangles.
    /// Deterministic.
    public static func triangleEntry(_ o: Vec3, _ d: Vec3, mesh: Mesh) -> Double? {
        var best: Double? = nil
        let count: Int = mesh.positions.count
        var k: Int = 0
        while k + 2 < mesh.indices.count {
            let ia: Int = Int(mesh.indices[k])
            let ib: Int = Int(mesh.indices[k + 1])
            let ic: Int = Int(mesh.indices[k + 2])
            k += 3
            guard ia < count, ib < count, ic < count else { continue }
            let a: Vec3 = mesh.positions[ia]
            let b: Vec3 = mesh.positions[ib]
            let c: Vec3 = mesh.positions[ic]
            guard let t = triangleEntry(o, d, a, b, c) else { continue }
            if let current = best, current <= t { continue }
            best = t
        }
        return best
    }
}

/// Collects every output an input view hands to its output handler, in order (test only).
///
/// Cost: O(1) amortised per output. Deterministic.
@MainActor
public final class SceneOutputLog<Output> {
    /// The outputs received so far, oldest first.
    public var outputs: [Output] = []

    /// An empty log.
    public init() {}

    /// Appends `output`. Cost: O(1) amortised.
    public func record(_ output: Output) {
        outputs.append(output)
    }
}
#endif
