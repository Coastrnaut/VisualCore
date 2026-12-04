// HarmonicArchipelagoPicking — feature R03-G04-06 T-R03G0406-007, T-R03G0406-011, T-R03G0406-014 (agent C)
// (FR-R03G0406-002, 003; SC-R03G0406-002; clarification 2; research D2, D3; data-model.md §ArchipelagoPickTarget;
// contract specs/r03-g04-06-touch-and-spatial-interaction/contracts/interaction.md). The pickable parts of a Harmonic
// Archipelago scene, the touch query over them through the shared `ScenePicker`, the crown-or-rock split and the
// crown twist:
//   - every scene part is a `.mesh(part.mesh)` pickable: island i → id i (0 … 7; the part holds rock and crown in one
//     mesh), membrane b → 100 + b, the stone part of bridge b → 200 + b, the storm part → 300 (at most
//     8 + 8 + 8 + 1 = 25 pickables);
//   - the nearest surface hit in depth wins (`ScenePicker.pick(touch:…)`); stones and the storm only block what lies
//     behind them;
//   - an island hit is split by the world height of the hit point: at or above world(anchor).y + 0.04
//     (``HarmonicArchipelagoPicking/crownSplit``, the crown's lower face) is the crown, below it the rock;
//   - the crown is the phase control when the island has two or more steps, else (an island whose only control is
//     its mode) the mode control, because the crown's lobes show the mode; the rock is always the mode control, fixed
//     (`.fixedControl`) on an island with one mode and two or more steps; an island fixed in both is `.island(i)`;
//   - with no surface hit, the shared `ScenePicker.nearestProjectedMesh` over the island and membrane meshes within
//     the touch radius (≥ 22 points; equal distances: the lower id); a fallback island hit counts as the crown when
//     the island's phase is adjustable, else as the rock; stones and the storm take no part in the fallback;
//   - a pick refused by the picker (it throws) gives `.empty` and no point.
// The twist of island i (research D3) is the shared `RingTwist` about world +y at world(anchor) + (0, 0.08, 0) with
// the crown's outer radius 0.42: a phase step turns the crown anticlockwise about +y, and the ring's sense follows +y
// as seen from the eye, so the crown follows the finger from above and from below.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit.
import HarmonicArchipelagoCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of an island control: its mode (the rock, the crown's lobes) or its phase (the crown's key).
///
/// Range: two cases. Cost: O(1). Deterministic.
public enum ArchipelagoControlKind: Sendable, Hashable {
    /// The island's mode index (`tuneMode`, `setMode`).
    case mode
    /// The island's phase step (`tunePhase`, `setPhase`).
    case phase
}

/// One control of one island (data-model.md §ArchipelagoControl).
///
/// Range: `island` 0 … 7 for a level's island (not checked); `kind` mode or phase. Cost: O(1). Deterministic.
public struct ArchipelagoControl: Sendable, Hashable {
    /// The island index, in level order.
    public let island: Int
    /// Which of the island's two controls.
    public let kind: ArchipelagoControlKind

    /// The `kind` control of `island`; not checked. Cost: O(1). Deterministic.
    public init(island: Int, kind: ArchipelagoControlKind) {
        self.island = island
        self.kind = kind
    }

    /// The number of places of this control in `level`: the island's allowed mode count (mode) or step count
    /// (phase); 0 for an island outside the level.
    ///
    /// Range: 0 … 16. Cost: O(1). Deterministic.
    public func places(in level: HarmonicArchipelagoLevel) -> Int {
        guard island >= 0, island < level.islands.count else { return 0 }
        let spec: ArchipelagoIsland = level.islands[island]
        switch kind {
        case .mode: return spec.modes.count
        case .phase: return spec.steps
        }
    }

    /// True when this control has two or more places in `level` (a fixed or unknown control is false).
    ///
    /// Range: any control. Cost: O(1). Deterministic.
    public func isAdjustable(in level: HarmonicArchipelagoLevel) -> Bool {
        places(in: level) >= 2
    }
}

/// What a touch picked in a Harmonic Archipelago scene (data-model.md §ArchipelagoPickTarget).
///
/// Range: `control(c)` and `fixedControl(c)` with c a control of an island of the level (ids 0 … 99), `island(i)`
/// for an island fixed in both, `bridge(b)` with b a bridge of the level (ids 100 … 199), `blocker(.stones, b)`
/// (ids 200 … 299) or `blocker(.storm, 0)` (id 300), or `empty`. Cost: O(1). Deterministic.
public enum ArchipelagoPickTarget: Sendable, Equatable {
    /// An adjustable control (two or more places): a tap selects its island, a drag previews and applies it.
    case control(ArchipelagoControl)
    /// A fixed control (one place) of an island whose other control is adjustable: a tap selects the island, a drag
    /// is refused with the lock cue.
    case fixedControl(ArchipelagoControl)
    /// An island fixed in both controls: a tap selects and reads it, a drag orbits.
    case island(Int)
    /// The membrane of bridge `index`: a tap selects and reads it, a drag orbits.
    case bridge(Int)
    /// A stone part (with its bridge index) or the storm part (index 0): blocks what lies behind it; a drag orbits.
    case blocker(ArchipelagoPartKind, Int)
    /// Nothing within reach of the touch, a touch outside the viewport, an id the level does not have, or a refused
    /// pick.
    case empty
}

/// The pickables of a Harmonic Archipelago scene, the touch query, the crown split and the crown twist (research
/// D2, D3).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum HarmonicArchipelagoPicking {
    /// The world height above an island's anchor at or above which a hit is the crown: 0.04 (the crown's lower face;
    /// the crown is centred 0.08 above the anchor with depth 0.08).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let crownSplit: Double = 0.04
    /// The first membrane id: 100 (the membrane of bridge b has id 100 + b). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let bridgeBase: Int = 100
    /// The first stone-part id: 200 (the stone part of bridge b has id 200 + b). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let stoneBase: Int = 200
    /// The id of the storm part: 300. Range: fixed. Cost: O(1). Deterministic.
    public static let stormID: Int = 300
    /// The first accessibility id of a phase element: 400 (the phase element of island i has id 400 + i; its mode
    /// element, or its static element when fixed in both, has id i). Not a pick id: ``elementPickables(_:)`` adds the
    /// island meshes under these ids so the shared element frames reach the phase elements too.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let phaseElementBase: Int = 400
    /// The world axis a crown turns about: +y.
    static let crownAxis: Vec3 = Vec3(0, 1, 0)

    /// The part meshes of `snapshot` as `.mesh` pickables: island i → i, membrane b → 100 + b, the stone part of
    /// bridge b → 200 + b, the storm part → 300, in the snapshot's part order. A part whose index does not fit its id
    /// block (100 per kind) is left out.
    ///
    /// Range: any snapshot; at most 25 pickables for a valid level. Cost: O(parts); the meshes are shared, not
    /// copied. Deterministic.
    public static func pickables(_ snapshot: ArchipelagoSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let fits: Bool = part.index >= 0 && part.index < bridgeBase
            let id: Int?
            switch part.kind {
            case .island: id = fits ? part.index : nil
            case .membrane: id = fits ? bridgeBase + part.index : nil
            case .stones: id = fits ? stoneBase + part.index : nil
            case .storm: id = stormID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }

    /// The pickables of the accessibility element frames: ``pickables(_:)`` followed by every island mesh again under
    /// id 400 + i (``phaseElementBase``), so `SceneControls.elements` frames both elements of an island by its part.
    /// Never hand these to the picker (the aliases would pick as phase ids).
    ///
    /// Range: any snapshot; at most 33 pickables for a valid level. Cost: O(parts). Deterministic.
    public static func elementPickables(_ snapshot: ArchipelagoSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = pickables(snapshot)
        for part in snapshot.parts where part.kind == .island && part.index >= 0 && part.index < bridgeBase {
            out.append(Pickable(id: phaseElementBase + part.index, shape: .mesh(part.mesh)))
        }
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera`, and the picked world point (nil for `.empty`).
    ///
    /// Uses `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` with `camera.viewProjection(aspect:
    /// w / h)`: the nearest surface hit in depth wins. An island hit is split into crown and rock by the hit point's
    /// world y against world(anchor).y + ``crownSplit`` (the boundary counts as the crown) and named by the file
    /// header's rule. With no surface hit, the island or membrane part whose projected triangles come nearest the
    /// touch within `touchRadius` (its point is the world point of the nearest triangle point); a fallback island
    /// counts as its crown when its phase is adjustable, else as its rock. A radius below 22 (or not finite) is raised
    /// to 22.
    /// An island or bridge id outside `level` gives `.empty`. A viewport that is not finite and positive, a touch that
    /// is not finite or lies outside the viewport, a miss, or a pick the picker refuses (it throws) gives
    /// `(.empty, nil)`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test; the fallback adds one
    /// projection per island and membrane vertex and O(triangles) 2-D distance tests (≤ 25 pickables, once per
    /// touch-down). Deterministic.
    public static func target(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              level: HarmonicArchipelagoLevel,
                              touchRadius: Double) -> (target: ArchipelagoPickTarget, point: Vec3?) {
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
        let hit: (id: Int, point: Vec3, crown: Bool?)
        if let found = result {
            hit = (found.id, found.point, nil)
        } else if touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y,
                  let near = fallback(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                      pickables: pickables, radius: radius) {
            let crown: Bool = near.id >= 0 && near.id < level.islands.count
                && level.islands[near.id].hasPhaseControl
            hit = (near.id, near.point, crown)
        } else {
            return (.empty, nil)
        }
        let crown: Bool = hit.crown ?? isCrown(hit.point, island: hit.id, level: level)
        let target: ArchipelagoPickTarget = classify(hit.id, crown: crown, level: level)
        if case .empty = target { return (.empty, nil) }
        return (target, hit.point)
    }

    /// Research D3: the crown twist of island `island` as seen through `camera` in a `viewport` (w × h points), or
    /// nil.
    ///
    /// The shared `RingTwist` about (0, 1, 0) with centre ``crownCentre(island:level:)`` (world(anchor) +
    /// (0, 0.08, 0)), the crown's outer vertex radius 0.42 and `camera.eye`. Nil (the caller then uses screen +x
    /// travel) when the island is out of range, the viewport is not finite (or not positive), the centre is behind
    /// the camera, the crown is seen edge-on, or its projected extent is below `minimumExtent`.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: five projections.
    /// Deterministic.
    public static func twist(island: Int, level: HarmonicArchipelagoLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist? {
        guard let centre = crownCentre(island: island, level: level), viewport.isFinite, viewport.x > 0,
              viewport.y > 0 else { return nil }
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        return RingTwist(centre: centre, axis: crownAxis, radius: HarmonicArchipelagoSceneCompiler.crownOuter,
                         viewport: viewport, viewProjection: viewProjection, eye: camera.eye,
                         minimumExtent: minimumExtent)
    }

    /// The world centre of island `island`'s crown: world(anchor) + (0, 0.08, 0); nil for an island outside the
    /// level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func crownCentre(island: Int, level: HarmonicArchipelagoLevel) -> Vec3? {
        guard island >= 0, island < level.islands.count else { return nil }
        return HarmonicArchipelagoSceneCompiler.world(level.islands[island].anchor)
            + Vec3(0, HarmonicArchipelagoSceneCompiler.crownLift, 0)
    }

    // MARK: - Helpers

    /// True when world `point` on island `island` lies at or above world(anchor).y + ``crownSplit`` (the crown);
    /// false for the rock and for an island outside the level. Cost: O(1). Deterministic.
    static func isCrown(_ point: Vec3, island: Int, level: HarmonicArchipelagoLevel) -> Bool {
        guard island >= 0, island < level.islands.count else { return false }
        let anchor: Vec3 = HarmonicArchipelagoSceneCompiler.world(level.islands[island].anchor)
        return point.y >= anchor.y + crownSplit
    }

    /// The target named by a pickable id within `level` (`crown` only matters for an island): 0 … 99 an island
    /// control (the file header's rule) or a fixed island, 100 … 199 a bridge, 200 … 299 a stone part, 300 the storm;
    /// an island or bridge outside the level, or any other id, is empty. Cost: O(1). Deterministic.
    static func classify(_ id: Int, crown: Bool, level: HarmonicArchipelagoLevel) -> ArchipelagoPickTarget {
        switch id {
        case 0..<bridgeBase:
            guard id < level.islands.count else { return .empty }
            let spec: ArchipelagoIsland = level.islands[id]
            guard spec.isAdjustable else { return .island(id) }
            if crown {
                let kind: ArchipelagoControlKind = spec.hasPhaseControl ? .phase : .mode
                return .control(ArchipelagoControl(island: id, kind: kind))
            }
            let rock: ArchipelagoControl = ArchipelagoControl(island: id, kind: .mode)
            return spec.hasModeControl ? .control(rock) : .fixedControl(rock)
        case bridgeBase..<stoneBase:
            return id - bridgeBase < level.bridges.count ? .bridge(id - bridgeBase) : .empty
        case stoneBase..<stormID:
            return .blocker(.stones, id - stoneBase)
        case stormID:
            return .blocker(.storm, 0)
        default:
            return .empty
        }
    }

    /// The screen fallback for mesh pickables (the file header): the island or membrane mesh (ids below 200) whose
    /// projected triangles come nearest `touch` within `radius`, with the world point of the nearest triangle point,
    /// through the shared `ScenePicker.nearestProjectedMesh`; nil when none is within reach.
    ///
    /// Cost: one projection per vertex plus O(triangles) per mesh. Deterministic.
    static func fallback(touch: Vec2, viewport: Vec2, viewProjection: Mat4, pickables: [Pickable],
                         radius: Double) -> (id: Int, point: Vec3)? {
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in id >= 0 && id < stoneBase }
        guard let near = ScenePicker.nearestProjectedMesh(touch: touch, viewport: viewport,
                                                          viewProjection: viewProjection, among: pickables,
                                                          radius: radius, eligible: eligible) else { return nil }
        return (near.id, near.point)
    }
}
