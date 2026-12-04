// PrismSymphonyPicking — feature R03-G03-06 T-R03G0306-007, T-R03G0306-014 (agent C) (FR-R03G0306-002, 003;
// SC-R03G0306-002; clarification 2; research D2, D3; data-model.md §PrismPickTarget; contract
// specs/r03-g03-06-touch-and-spatial-interaction/contracts/interaction.md). The pickable parts of a Prism Symphony
// scene, the touch query over them through the shared `ScenePicker`, and the twist of a prism press:
//   - every scene part is a `.mesh(part.mesh)` pickable: prism p → id p (0 … 99; the part holds every occurrence and
//     bridge of the prism, so a hit anywhere on it names the prism and shared prisms twist together), chord ring j →
//     100 + j, voice v → 200 + v, the link part → 300 (at most 24 + 6 + 3 + 1 = 34 pickables);
//   - the nearest surface hit in depth wins (`ScenePicker.pick(touch:…)`); voices and links only block what lies
//     behind them;
//   - with no surface hit, the screen fallback of FR-R03G0306-002: the shared picker's own fallback covers only
//     capsules, tubes and ribbons, never meshes, so this file measures the screen distance from the touch to the
//     projected triangles of every prism and ring part and takes the nearest within the touch radius (≥ 22 points;
//     equal distances within 1e-9 · max(1, d): the lower id); voices and links take no part in the fallback;
//   - a pick refused by the picker (it throws) gives `.empty` and no point.
// The twist of prism p (research D3) is the shared `RingTwist` about the world x axis (the extrusion axis of the
// prism's n-gon, about which a setting turns it) at the occurrence centre of `PrismSceneLayout.centres` nearest the
// picked point, with the n-gon's circumradius 0.28 and the camera eye: +1 sense when +x points towards the camera, so
// an anticlockwise finger turn as seen from +x raises the setting index, which turns the polygon anticlockwise too.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit.
import PrismSymphonyCore
import VisualCoreMath
import VisualCoreScenes

/// What a touch picked in a Prism Symphony scene (data-model.md §PrismPickTarget).
///
/// Range: `prism(p)` and `fixedPrism(p)` with p a prism of the level (ids 0 … 99), `ring(j)` with j a junction of the
/// level (ids 100 … 199), `blocker(.voice, v)` (ids 200 … 299) or `blocker(.links, 0)` (id 300), or `empty`.
/// Cost: O(1). Deterministic.
public enum PrismPickTarget: Sendable, Equatable {
    /// Adjustable prism `index` (two or more transfers): a tap selects it, a twist turns it.
    case prism(Int)
    /// Fixed prism `index` (one transfer): a tap explains it, a drag is refused with the lock cue.
    case fixedPrism(Int)
    /// Chord ring `index` (a junction of the level): a tap selects and reads it, a drag orbits.
    case ring(Int)
    /// A voice tube (with its voice index) or the link part (index 0): blocks what lies behind it; a drag orbits.
    case blocker(PrismPartKind, Int)
    /// Nothing within reach of the touch, a touch outside the viewport, an id the level does not have, or a refused
    /// pick.
    case empty
}

/// The pickables of a Prism Symphony scene, the touch query and the prism twist (research D2, D3).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum PrismSymphonyPicking {
    /// The first ring id: 100 (ring j has id 100 + j). Range: fixed. Cost: O(1). Deterministic.
    public static let ringBase: Int = 100
    /// The first voice id: 200 (voice v has id 200 + v).
    static let voiceBase: Int = 200
    /// The id of the link part: 300.
    static let linksID: Int = 300
    /// The world axis a prism turns about: +x, the extrusion axis of its n-gon.
    static let prismAxis: Vec3 = Vec3(1, 0, 0)
    /// Two screen distances within this factor times max(1, d) count as equal in the fallback (the shared picker's
    /// tie rule).
    static let tieTolerance: Double = 1e-9

    /// The part meshes of `snapshot` as `.mesh` pickables: prism p → p, ring j → 100 + j, voice v → 200 + v, the link
    /// part → 300, in the snapshot's part order. A part whose index does not fit its id block (100 per kind) is left
    /// out.
    ///
    /// Range: any snapshot; at most 34 pickables for a valid level. Cost: O(parts); the meshes are shared, not
    /// copied. Deterministic.
    public static func pickables(_ snapshot: PrismSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let id: Int?
            switch part.kind {
            case .prism: id = part.index >= 0 && part.index < ringBase ? part.index : nil
            case .ring: id = part.index >= 0 && part.index < voiceBase - ringBase ? ringBase + part.index : nil
            case .voice: id = part.index >= 0 && part.index < linksID - voiceBase ? voiceBase + part.index : nil
            case .links: id = linksID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera`, and the picked world point (nil for `.empty`).
    ///
    /// Uses `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` with `camera.viewProjection(aspect:
    /// w / h)`: the nearest surface hit in depth wins. With no surface hit, the prism or ring part whose projected
    /// triangles come nearest the touch within `touchRadius` (the file header's fallback; its point is the world point
    /// of the nearest triangle point, interpolated in screen space). A radius below 22 (or not finite) is raised to
    /// 22. A prism id names `.prism` when the level's prism is adjustable and `.fixedPrism` otherwise; a prism or ring
    /// id outside `level` gives `.empty`. A viewport that is not finite and positive, a touch that is not finite or
    /// lies outside the viewport, a miss, or a pick the picker refuses (it throws) gives `(.empty, nil)`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test; the fallback adds one
    /// projection per prism and ring vertex and O(triangles) 2-D distance tests (≤ 34 pickables, once per
    /// touch-down). Deterministic.
    public static func target(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              level: PrismSymphonyLevel,
                              touchRadius: Double) -> (target: PrismPickTarget, point: Vec3?) {
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return (.empty, nil) }
        let radius: Double = touchRadius.isFinite ? max(touchRadius, ScenePicker.minimumTouchRadius)
                                                  : ScenePicker.minimumTouchRadius
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let result: PickResult?
        do throws(ScenePickError) {
            result = try ScenePicker.pick(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                          among: pickables, touchRadius: radius)
        } catch {
            return (.empty, nil)
        }
        let hit: (id: Int, point: Vec3)
        if let found = result {
            hit = (found.id, found.point)
        } else if touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y,
                  let near = fallback(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                      pickables: pickables, radius: radius) {
            hit = near
        } else {
            return (.empty, nil)
        }
        let target: PrismPickTarget = classify(hit.id, level: level)
        if case .empty = target { return (.empty, nil) }
        return (target, hit.point)
    }

    /// Research D3: the twist of prism `prism` at its occurrence nearest `point`, as seen through `camera` in a
    /// `viewport` (w × h points), or nil.
    ///
    /// The occurrences are the entries of `PrismSceneLayout(level:).centres[v][k]` with `level.voices[v].path[k] ==
    /// prism` (one per voice whose path passes the prism); the nearest in world distance to `point` wins (equal
    /// distances: the lower voice). The shared `RingTwist` about (1, 0, 0) with that centre, the n-gon's circumradius
    /// 0.28 (`PrismSymphonySceneCompiler.prismRadius`) and `camera.eye`. Nil (the caller then uses screen +x travel)
    /// when the prism is out of range or on no path, `point` or the viewport is not finite (or not positive), the
    /// centre is behind the camera, the prism is seen end-on, or its projected extent is below `minimumExtent`.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: one layout, O(voices · path
    /// length), plus five projections. Deterministic.
    public static func twist(prism: Int, near point: Vec3, level: PrismSymphonyLevel, viewport: Vec2,
                             camera: OrbitCamera, minimumExtent: Double) -> RingTwist? {
        guard prism >= 0, prism < level.prisms.count, point.isFinite, viewport.isFinite, viewport.x > 0,
              viewport.y > 0 else { return nil }
        guard let centre = occurrence(prism: prism, near: point, level: level) else { return nil }
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        return RingTwist(centre: centre, axis: prismAxis, radius: PrismSymphonySceneCompiler.prismRadius,
                         viewport: viewport, viewProjection: viewProjection, eye: camera.eye,
                         minimumExtent: minimumExtent)
    }

    /// The occurrence centres of `prism`, by voice: `centres[v][k]` for every voice v whose path holds the prism at
    /// k. Range: a prism index (none found: empty). Cost: one layout, O(voices · path length). Deterministic.
    public static func occurrences(prism: Int, level: PrismSymphonyLevel) -> [Vec3] {
        let layout: PrismSceneLayout = PrismSceneLayout(level: level)
        var found: [Vec3] = []
        for voice in 0..<min(level.voices.count, layout.centres.count) {
            if let k = level.voices[voice].path.firstIndex(of: prism), k < layout.centres[voice].count {
                found.append(layout.centres[voice][k])
            }
        }
        return found
    }

    // MARK: - Helpers

    /// The occurrence centre of `prism` nearest `point` (equal distances: the lower voice), or nil when it has none.
    /// Cost: one layout. Deterministic.
    static func occurrence(prism: Int, near point: Vec3, level: PrismSymphonyLevel) -> Vec3? {
        var best: (centre: Vec3, distance: Double)?
        for centre in occurrences(prism: prism, level: level) {
            let distance: Double = (centre - point).length
            if let current = best, distance >= current.distance { continue }
            best = (centre, distance)
        }
        return best?.centre
    }

    /// The target named by a pickable id within `level`: 0 … 99 a prism (adjustable or fixed), 100 … 199 a ring,
    /// 200 … 299 a voice, 300 the links; a prism or ring outside the level, or any other id, is empty.
    /// Cost: O(1). Deterministic.
    static func classify(_ id: Int, level: PrismSymphonyLevel) -> PrismPickTarget {
        switch id {
        case 0..<ringBase:
            guard id < level.prisms.count else { return .empty }
            return level.prisms[id].isAdjustable ? .prism(id) : .fixedPrism(id)
        case ringBase..<voiceBase:
            return id - ringBase < level.junctions.count ? .ring(id - ringBase) : .empty
        case voiceBase..<linksID:
            return .blocker(.voice, id - voiceBase)
        case linksID:
            return .blocker(.links, 0)
        default:
            return .empty
        }
    }

    /// The screen fallback for mesh pickables (the file header): the prism or ring mesh (ids below 200) whose
    /// projected triangles come nearest `touch` within `radius`, with the world point of the nearest triangle point;
    /// nil when none is within reach. A triangle with a vertex behind the camera is skipped.
    ///
    /// Cost: one projection per vertex plus O(triangles) per mesh. Deterministic.
    static func fallback(touch: Vec2, viewport: Vec2, viewProjection: Mat4, pickables: [Pickable],
                         radius: Double) -> (id: Int, point: Vec3)? {
        var best: (id: Int, screen: Double, point: Vec3)?
        for pickable in pickables where pickable.id >= 0 && pickable.id < voiceBase {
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
                let near: (distance: Double, weights: Vec3) = closest(touch, a, b, c)
                guard near.distance.isFinite, near.distance <= radius else { continue }
                if let current = own, near.distance >= current.screen { continue }
                let point: Vec3 = mesh.positions[i0] * near.weights.x + mesh.positions[i1] * near.weights.y
                    + mesh.positions[i2] * near.weights.z
                own = (near.distance, point)
            }
            guard let found = own else { continue }
            if let current = best {
                let scale: Double = max(1, max(found.screen, current.screen))
                if abs(found.screen - current.screen) <= tieTolerance * scale {
                    if pickable.id >= current.id { continue }
                } else if found.screen > current.screen {
                    continue
                }
            }
            best = (pickable.id, found.screen, found.point)
        }
        guard let winner = best else { return nil }
        return (winner.id, winner.point)
    }

    /// The screen distance from `p` to the triangle `a`, `b`, `c` and the barycentric weights of its nearest point
    /// (0 and the point's own weights inside; else the nearest point of the nearest edge). A degenerate triangle is
    /// measured by its edges. Cost: O(1). Deterministic.
    static func closest(_ p: Vec2, _ a: Vec2, _ b: Vec2, _ c: Vec2) -> (distance: Double, weights: Vec3) {
        let area: Double = (b - a).cross(c - a)
        if area != 0, area.isFinite {
            let wa: Double = (b - p).cross(c - p) / area
            let wb: Double = (c - p).cross(a - p) / area
            let wc: Double = 1 - wa - wb
            if wa >= 0, wb >= 0, wc >= 0 { return (0, Vec3(wa, wb, wc)) }
        }
        let ab: (distance: Double, u: Double) = segment(p, a, b)
        let bc: (distance: Double, u: Double) = segment(p, b, c)
        let ca: (distance: Double, u: Double) = segment(p, c, a)
        var result: (distance: Double, weights: Vec3) = (ab.distance, Vec3(1 - ab.u, ab.u, 0))
        if bc.distance < result.distance { result = (bc.distance, Vec3(0, 1 - bc.u, bc.u)) }
        if ca.distance < result.distance { result = (ca.distance, Vec3(ca.u, 0, 1 - ca.u)) }
        return result
    }

    /// The screen distance from `p` to the segment `a`–`b` and the parameter u ∈ [0, 1] of its nearest point
    /// a + u (b − a). Cost: O(1). Deterministic.
    static func segment(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> (distance: Double, u: Double) {
        let span: Vec2 = b - a
        let length2: Double = span.dot(span)
        let u: Double = length2 > 0 ? min(1, max(0, (p - a).dot(span) / length2)) : 0
        return ((p - (a + span * u)).length, u)
    }
}
