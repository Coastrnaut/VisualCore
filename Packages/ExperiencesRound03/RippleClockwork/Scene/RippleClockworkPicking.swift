// RippleClockworkPicking — feature R03-G02-06 T-R03G0206-008, T-R03G0206-015 (agent C) (FR-R03G0206-002, 003;
// SC-R03G0206-002; clarifications 1, 5; research D3, D4; data-model.md §ClockPickTarget; contract
// specs/r03-g02-06-touch-and-spatial-interaction/contracts/interaction.md). The pickable parts of a Ripple Clockwork
// scene, the touch query over them through the shared `ScenePicker`, and the ring twist of a gear press:
//   - gear ring g → `.tube(CurveSamples(ring samples), radius:)` with id g: the compiled ring's centre line
//     (A cos θ, A sin θ, V sin θ) ÷ 1,024 at θ = 2πk / ringSegments of the snapshot's detail row, moved to the
//     compiler's chain position of gears 0 … g − 1 at the snapshot's tick, with the compiled tube radius
//     min(0.004 R, 0.1 A ÷ 1,024), so the picker's screen fallback follows the drawn centre line;
//   - node n → `.sphere` (id 100 + n), volume v → `.capsule` (id 200 + v), the path → `.tube` over its world tick
//     positions (≤ 512, id 300; a sphere of the particle radius when they merge), the particle → `.sphere` (id 400);
//     these only block what lies behind them; the ripple sheet is not a pickable (at most 8 + 12 + 16 + 2 = 38);
//   - a snapshot of another level (or with settings out of range) uses its own part meshes as `.mesh` shapes under
//     the same ids, so it never traps and still blocks in depth (the controller turns nothing on it);
//   - a pick refused by the picker (it throws) gives `.empty` and no point.
// The ring twist of gear g (research D3) is the shared `RingTwist` around the gear centre with the ring axis
// normalize(0, −V, A) (the plane normal of the compiled ring), the ring radius A ÷ 1,024 and the camera eye.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit.
import Foundation
import RippleClockworkCore
import VisualCoreMath
import VisualCoreScenes

/// What a touch picked in a Ripple Clockwork scene (data-model.md §ClockPickTarget).
///
/// Range: `gear(g)` with g = 0 … 7 (ids 0 … 99), `blocker(kind, i)` with kind node (ids 100 … 199), volume
/// (200 … 299), path (300) or particle (400), or `empty`. Cost: O(1). Deterministic.
public enum ClockPickTarget: Sendable, Equatable {
    /// The ring of gear `index` (its dial or selector, if any, is what a tap selects and a twist turns).
    case gear(Int)
    /// A node, volume, the path or the particle with its index (0 for the path and the particle): blocks what lies
    /// behind it; never turns or shifts anything.
    case blocker(ClockPartKind, Int)
    /// Nothing within reach of the touch, a touch outside the viewport, or a refused pick.
    case empty

    /// The target named by a pickable id: 0 … 99 gear, 100 … 199 node, 200 … 299 volume, 300 path, 400 particle,
    /// anything else empty.
    ///
    /// Range: any id. Cost: O(1). Deterministic.
    init(pickableID id: Int) {
        switch id {
        case 0..<RippleClockworkPicking.nodeBase: self = .gear(id)
        case RippleClockworkPicking.nodeBase..<RippleClockworkPicking.volumeBase:
            self = .blocker(.node, id - RippleClockworkPicking.nodeBase)
        case RippleClockworkPicking.volumeBase..<RippleClockworkPicking.pathID:
            self = .blocker(.volume, id - RippleClockworkPicking.volumeBase)
        case RippleClockworkPicking.pathID: self = .blocker(.path, 0)
        case RippleClockworkPicking.particleID: self = .blocker(.particle, 0)
        default: self = .empty
        }
    }
}

/// The pickables of a Ripple Clockwork scene, the touch query and the ring twist (research D3, D4).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum RippleClockworkPicking {
    /// The first node id: 100 (node n has id 100 + n).
    static let nodeBase: Int = 100
    /// The first volume id: 200 (volume v has id 200 + v).
    static let volumeBase: Int = 200
    /// The id of the path: 300.
    static let pathID: Int = 300
    /// The id of the particle: 400.
    static let particleID: Int = 400

    /// Gear ring tubes (ids 0 …), node spheres (100 …), volume capsules (200 …), the path tube (300) and the
    /// particle sphere (400) of `snapshot`'s level, setting, tick and detail row (see the file header).
    ///
    /// When `snapshot` does not belong to `level` (another fingerprint, another control count, a control value out of
    /// range or a negative tick), the snapshot's own part meshes stand in under the same ids.
    ///
    /// Range: any level and snapshot; at most 38 pickables. Cost: O(gears · ring segments) for the rings, 512 kernel
    /// positions and O(path samples) for the path tube, O(nodes + volumes) otherwise; no mesh is built.
    /// Deterministic.
    public static func pickables(level: RippleClockworkLevel, snapshot: ClockSceneSnapshot) -> [Pickable] {
        pickables(level: level, fingerprint: level.fingerprint, snapshot: snapshot)
    }

    /// ``pickables(level:snapshot:)`` with the level's fingerprint supplied by the caller (the controller keeps it,
    /// so a touch-down pays no hash). Cost and determinism as the public overload.
    static func pickables(level: RippleClockworkLevel, fingerprint: String,
                          snapshot: ClockSceneSnapshot) -> [Pickable] {
        guard belongs(snapshot, to: level, fingerprint: fingerprint) else { return partPickables(snapshot) }
        let reach: Double = RippleClockworkSceneCompiler.reach(level)
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, snapshot.settings)
        let chain: [Vec3] = RippleClockworkSceneCompiler.chain(gears, tick: snapshot.tick)
        let detail: ClockDetail = ClockDetail.table[min(max(snapshot.detailTier, 0), ClockDetail.table.count - 1)]
        var out: [Pickable] = []
        for (index, gear) in level.gears.enumerated() {
            let samples: [Vec3] = RippleClockworkSceneCompiler.ringPath(gear, segments: detail.ringSegments)
                .map { (point: Vec3) -> Vec3 in point + chain[index] }
            let tube: Double = RippleClockworkSceneCompiler.ringTubeRadius(gear, reach: reach)
            if let shape = PickShape.curve(samples, closed: true, radius: tube) {
                out.append(Pickable(id: index, shape: shape))
            }
        }
        let grid: Double = RippleClockworkSceneCompiler.gridPerWorld
        for (index, node) in level.nodes.enumerated() {
            out.append(Pickable(id: nodeBase + index,
                                shape: .sphere(center: RippleClockworkSceneCompiler.world(node.centre),
                                               radius: Double(node.radius) / grid)))
        }
        for (index, volume) in level.volumes.enumerated() {
            out.append(Pickable(id: volumeBase + index,
                                shape: .capsule(a: RippleClockworkSceneCompiler.world(volume.a),
                                                b: RippleClockworkSceneCompiler.world(volume.b),
                                                radius: Double(volume.radius) / grid)))
        }
        let path: [Vec3] = RippleClockworkSceneCompiler.worldCycle(level, settings: snapshot.settings)
        let particleRadius: Double = RippleClockworkSceneCompiler.particleRadius(reach: reach)
        let pathTube: Double = RippleClockworkSceneCompiler.pathRadius(reach: reach)
        if let shape = PickShape.curve(path, closed: true, radius: pathTube) {
            out.append(Pickable(id: pathID, shape: shape))
        } else if let first = path.first, first.isFinite {
            out.append(Pickable(id: pathID, shape: .sphere(center: first, radius: particleRadius)))
        }
        out.append(Pickable(id: particleID, shape: .sphere(center: chain[chain.count - 1], radius: particleRadius)))
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera`, and the picked world point (nil for `.empty`).
    ///
    /// Uses `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` with `camera.viewProjection(aspect:
    /// w / h)`: the nearest surface hit in depth wins; with no surface hit, a ring or path tube whose projected centre
    /// line passes within `touchRadius` of the touch. A radius below 22 (or not finite) is raised to 22. A viewport
    /// that is not finite and positive, a non-finite touch, a miss, or a pick the picker refuses (it throws) gives
    /// `(.empty, nil)`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ shape cost) (≤ 38 pickables, once per touch-down).
    /// Deterministic.
    public static func target(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              touchRadius: Double) -> (target: ClockPickTarget, point: Vec3?) {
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
        guard let hit = result else { return (.empty, nil) }
        let target: ClockPickTarget = ClockPickTarget(pickableID: hit.id)
        if case .empty = target { return (.empty, nil) }
        return (target, hit.point)
    }

    /// Research D3: the twist of gear `gear`'s ring as seen through `camera` in a `viewport` (w × h points), or nil.
    ///
    /// The shared `RingTwist` with the centre `RippleClockworkSceneCompiler.chain(effective gears, tick:)[gear]` (the
    /// position of gears 0 … gear − 1 at the snapshot's tick and setting, ÷ 1,024; the point the compiler moves the
    /// ring to), the axis normalize(0, −V, A), the radius A ÷ 1,024 and `camera.eye`. Nil (the caller then uses screen
    /// +x travel) when the snapshot does not belong to the level, the gear is out of range, the viewport is not finite
    /// and positive, the centre is behind the camera, the ring is seen edge-on, or its projected extent is below
    /// `minimumExtent`.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: gears kernel positions plus a few
    /// projections. Deterministic.
    public static func twist(gear: Int, level: RippleClockworkLevel, snapshot: ClockSceneSnapshot, viewport: Vec2,
                             camera: OrbitCamera, minimumExtent: Double) -> RingTwist? {
        twist(gear: gear, level: level, fingerprint: level.fingerprint, snapshot: snapshot, viewport: viewport,
              camera: camera, minimumExtent: minimumExtent)
    }

    /// ``twist(gear:level:snapshot:viewport:camera:minimumExtent:)`` with the level's fingerprint supplied by the
    /// caller. Cost and determinism as the public overload.
    static func twist(gear: Int, level: RippleClockworkLevel, fingerprint: String, snapshot: ClockSceneSnapshot,
                      viewport: Vec2, camera: OrbitCamera, minimumExtent: Double) -> RingTwist? {
        guard gear >= 0, gear < level.gears.count, viewport.isFinite, viewport.x > 0, viewport.y > 0,
              belongs(snapshot, to: level, fingerprint: fingerprint) else { return nil }
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, snapshot.settings)
        let centre: Vec3 = RippleClockworkSceneCompiler.chain(gears, tick: snapshot.tick)[gear]
        let ring: ClockGear = level.gears[gear]
        let axis: Vec3 = Vec3(0, -Double(ring.lift), Double(ring.radius)).normalized
        let radius: Double = Double(ring.radius) / RippleClockworkSceneCompiler.gridPerWorld
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        return RingTwist(centre: centre, axis: axis, radius: radius, viewport: viewport,
                         viewProjection: viewProjection, eye: camera.eye, minimumExtent: minimumExtent)
    }

    // MARK: - Helpers

    /// True when `snapshot` was compiled from `level` (whose fingerprint is `fingerprint`): same fingerprint, one step
    /// per dial and one index per selector, each in range, and a tick ≥ 0. Cost: O(controls). Deterministic.
    static func belongs(_ snapshot: ClockSceneSnapshot, to level: RippleClockworkLevel, fingerprint: String) -> Bool {
        let settings: ClockSettings = snapshot.settings
        guard snapshot.levelFingerprint == fingerprint, snapshot.tick >= 0,
              settings.dialSteps.count == level.dials.count,
              settings.ratioIndices.count == level.ratios.count else { return false }
        for (index, dial) in level.dials.enumerated() {
            let step: Int = settings.dialSteps[index]
            if step < 0 || step >= dial.steps { return false }
        }
        for (index, selector) in level.ratios.enumerated() {
            let at: Int = settings.ratioIndices[index]
            if at < 0 || at >= selector.allowed.count { return false }
        }
        return true
    }

    /// The pickables of a snapshot that does not belong to the level: each part's own mesh under its kind's id.
    /// Cost: O(parts). Deterministic.
    static func partPickables(_ snapshot: ClockSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            let id: Int?
            switch part.kind {
            case .gear: id = part.index >= 0 && part.index < nodeBase ? part.index : nil
            case .node: id = part.index >= 0 && part.index < volumeBase - nodeBase ? nodeBase + part.index : nil
            case .volume: id = part.index >= 0 && part.index < pathID - volumeBase ? volumeBase + part.index : nil
            case .path: id = pathID
            case .particle: id = particleID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }
}
