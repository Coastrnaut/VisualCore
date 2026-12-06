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
//     capsules, tubes and ribbons, never meshes, so the shared `ScenePicker.nearestProjectedMesh` measures the screen
//     distance from the touch to the projected triangles of every prism and ring part and takes the nearest within
//     the touch radius (≥ 22 points; equal distances within 1e-9 · max(1, d): the lower id); voices and links take no
//     part in the fallback;
//   - a pick refused by the picker (it throws) gives `.empty` and no point.
// R03-G06-06 T-R03G0606-011 (research D8, lifts L1 and L6): the touch pick (clamp, throw → miss, the mesh fallback
// over ids below 200) is the shared `ScenePicker.touchPick(…fallbackEligible:)` and the twist the shared
// `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)`, both equal to the bodies they replace.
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
        // R03-G06-06 T-011 (lift L6): the shared touch pick with the prism-and-ring fallback.
        guard let hit = ScenePicker.touchPick(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                              touchRadius: touchRadius,
                                              fallbackEligible: Self.fallbackEligible) else { return (.empty, nil) }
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
        // R03-G06-06 T-011 (lift L1): the shared camera form (view-projection at w ÷ h and the camera eye).
        return RingTwist(centre: centre, axis: prismAxis, radius: PrismSymphonySceneCompiler.prismRadius,
                         camera: camera, viewport: viewport, minimumExtent: minimumExtent)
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

    /// The ids the screen fallback for mesh pickables may return (the file header): the prism and ring meshes, ids
    /// 0 … 199 (`ScenePicker.touchPick`'s `fallbackEligible`; voices and links take no part).
    ///
    /// Range: any id. Cost: O(1). Deterministic.
    static func fallbackEligible(_ id: Int) -> Bool {
        id >= 0 && id < voiceBase
    }
}
