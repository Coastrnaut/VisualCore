// GradientLocksmithPicking — feature R03-G06-06 T-R03G0606-014 (agent I) (FR-R03G0606-002, 003; SC-R03G0606-002;
// clarification 3; research D1 … D3; data-model.md §LockPick / LockControl; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md §GradientLocksmithScene). The pickable parts
// of a Gradient Locksmith scene, the touch query over them through the shared `ScenePicker.touchPick`, the pin split,
// the twist ring of a wheel and the shared flow's target of a pick:
//   - every scene part is a `.mesh(part.mesh)` pickable: wheel w → id w (blocks with handle or teeth: any hit
//     on it is the wheel), belt w → 100 + w, the one pins part → 200, the hub → 300 (at most 6 + 4 + 1 + 1 = 12
//     pickables, within the shared picker's 4,096; the lock has no backdrop part, and the drawing's backdrop never
//     reaches a snapshot);
//   - the nearest surface hit in depth wins; with no surface hit and the touch inside the viewport, the shared mesh
//     screen fallback takes the nearest wheel or pins part within the touch radius (≥ 22 points); belts and the hub
//     take no part in the fallback; a refused pick is a miss;
//   - a pins hit is split into the pin whose peg centre is nearest the hit point in world distance (ties: the lower
//     pin index); the peg centre of pin i is at its seam's centre radius `seamRadius(seam)`, its spoke's angle and the
//     peg's mid height 0.18 (half the peg profile's 0.36);
//   - the accessibility frames use `elementPickables(_:level:)`: the wheel meshes as above, then per pin a sphere of
//     radius 0.18 about its peg centre (id 1000 + i), which encloses the peg. They are never handed to the picker.
// The twist of wheel w (research D3) is the shared `RingTwist` camera form (lift L1) about world −y, centred on the
// lock axis at the wheel's top (0, height(kind), 0), radius a_w + 0.25 (the wheel's mid radius): a finger moving
// clockwise round the lock as seen from above gives a positive count, which turns sector j from spoke j + r to spoke
// j + r + 1 (spoke angles run clockwise from north). The caller drops it near the projected centre with
// `RingTwist.usable(at:touchRadius:)`.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit, no GPU state.
//
// R03-G07-06 T-R03G0706-009 (research D8, lift L2): the pin split scans through the shared
// `SceneNearest.index(of:among:)` (squared 3-D distance, ties to the lower index); results unchanged.
import GradientLocksmithCore
import VisualCoreMath
import VisualCoreScenes

/// What a touch picked in a Gradient Locksmith scene (data-model.md §LockPick).
///
/// Range: `wheel(w)` with w a wheel of the level, `belt(w)` with w a geared wheel of the level, `pin(p)` with p a pin
/// of the level, `hub`, or `none`. Cost: O(1). Deterministic.
public enum LockPick: Sendable, Equatable {
    /// Wheel `index` (any kind): its blocks, its handle or its teeth.
    case wheel(Int)
    /// The belt of geared wheel `index` (the belt part's index).
    case belt(Int)
    /// Pin `index`: the peg nearest the hit on the merged pins part.
    case pin(Int)
    /// The glass hub over the lock centre.
    case hub
    /// Nothing within reach, a touch outside the viewport, an id the level does not have, or a refused pick.
    case none
}

/// The control of the shared twist flow (data-model.md §LockControl): a wheel or a pin.
///
/// Range: `wheel(w)` 0 ..< W, `pin(p)` 0 ..< pins. Cost: O(1). Deterministic.
public enum LockControl: Sendable, Hashable {
    /// Wheel `index`: a free wheel twists, a fixed or geared wheel answers instead; a tap selects it.
    case wheel(Int)
    /// Pin `index`: a tap selects and reads it; a drag orbits.
    case pin(Int)
}

/// The pickables of a Gradient Locksmith scene, the touch query, the pin split, the wheel twist and the flow targets
/// (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum GradientLocksmithPicking {
    /// The first belt id: 100 (the belt of geared wheel w has id 100 + w). Range: fixed. Cost: O(1). Deterministic.
    public static let beltBase: Int = 100
    /// The id of the one pins part: 200. Range: fixed. Cost: O(1). Deterministic.
    public static let pinsID: Int = 200
    /// The id of the hub part: 300. Range: fixed. Cost: O(1). Deterministic.
    public static let hubID: Int = 300
    /// The first pin element id: 1000 (pin p has accessibility element id 1000 + p). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let pinElementBase: Int = 1000
    /// The height of a peg's centre and the radius of its element sphere: half the peg profile's height (0.36).
    static let pegMidHeight: Double = 0.18
    /// The world axis a wheel twists about: −y, so a clockwise finger seen from above counts positive.
    static let twistAxis: Vec3 = Vec3(0, -1, 0)
    /// The twist ring's radius above a wheel's inner radius: half the ring width, the wheel's mid radius.
    static let twistRadiusOffset: Double = 0.25

    /// The part meshes of `snapshot` as `.mesh` pickables: wheel w → w, belt w → 100 + w, pins → 200, hub → 300, in
    /// the snapshot's part order. A wheel or belt part whose index does not fit its id block (0 … 99) is left out.
    ///
    /// Range: any snapshot; at most 12 pickables for a valid level. Cost: O(parts); the meshes are shared, not copied.
    /// Deterministic.
    public static func pickables(_ snapshot: LockSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let fits: Bool = part.index >= 0 && part.index < beltBase
            let id: Int?
            switch part.kind {
            case .wheel: id = fits ? part.index : nil
            case .belt: id = fits ? beltBase + part.index : nil
            case .pins: id = pinsID
            case .hub: id = hubID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }

    /// The pickables of the accessibility element frames (research D2): the wheel pickables of
    /// ``pickables(_:)`` (ids 0 … W − 1), then per pin p of `level` a sphere of radius 0.18 about its peg centre
    /// (``pegCentre(_:level:)``) under id 1000 + p. Never hand these to the picker (the spheres overlap the wheels).
    ///
    /// Range: any snapshot of `level`; at most 6 + 60 pickables. Cost: O(parts + pins). Deterministic.
    public static func elementPickables(_ snapshot: LockSceneSnapshot, level: GradientLocksmithLevel) -> [Pickable] {
        var out: [Pickable] = pickables(snapshot).filter { (pickable: Pickable) -> Bool in
            pickable.id >= 0 && pickable.id < beltBase
        }
        out.reserveCapacity(out.count + level.pins.count)
        for pin in level.pins.indices {
            guard let centre = pegCentre(pin, level: level) else { continue }
            out.append(Pickable(id: pinElementBase + pin, shape: .sphere(center: centre, radius: pegMidHeight)))
        }
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera` (research D2).
    ///
    /// Uses the shared `ScenePicker.touchPick` (lift L6): the radius raised to 22 (22 when not finite), the nearest
    /// surface hit in depth, a refused pick as a miss, then with the touch inside the viewport the mesh screen
    /// fallback over the wheel and pins parts (ids 0 … 99 and 200). A wheel id names `.wheel` within the level; a
    /// belt id `.belt` when its wheel is a geared wheel of the level; the pins id the pin ``pin(nearest:level:)`` of
    /// the hit point; the hub id `.hub`. Anything else, and a miss, is `.none`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test; the fallback adds one
    /// projection per wheel and peg vertex and O(triangles) 2-D tests (≤ 12 pickables, once per touch-down); a pin
    /// split adds O(pins). Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: GradientLocksmithLevel, touchRadius: Double) -> LockPick {
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in (id >= 0 && id < beltBase) || id == pinsID }
        guard let hit = ScenePicker.touchPick(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                              touchRadius: touchRadius, fallbackEligible: eligible) else {
            return .none
        }
        return classify(hit.id, point: hit.point, level: level)
    }

    /// The pin whose peg centre (``pegCentre(_:level:)``) is nearest `point` in world distance; equal squared
    /// distances give the lower pin index (research D2), through the shared `SceneNearest.index(of:among:)` (R03-G07-06
    /// lift L2). A pin without a peg centre (never, for a pin of the level) stands as a non-finite point, which the
    /// shared scan skips, so the other pins keep their indices.
    ///
    /// Range: nil for a level without pins or a point that is not finite; otherwise 0 ..< pins. Cost: O(pins).
    /// Deterministic.
    public static func pin(nearest point: Vec3, level: GradientLocksmithLevel) -> Int? {
        let centres: [Vec3] = level.pins.indices.map { (pin: Int) -> Vec3 in
            pegCentre(pin, level: level) ?? missingCentre
        }
        return SceneNearest.index(of: point, among: centres)
    }

    /// The stand-in of a missing peg centre in ``pin(nearest:level:)``: not finite, so `SceneNearest` skips it.
    static let missingCentre: Vec3 = Vec3(.nan, .nan, .nan)

    /// Research D3: the twist of wheel `wheel` as seen through `camera` in a `viewport` (w × h points), or nil.
    ///
    /// The shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` (lift L1) about (0, −1, 0), centred
    /// at (0, height(kind), 0) (`GradientLocksmithSceneCompiler.height`; 0.18 for a free wheel), radius a_w + 0.25
    /// (`GradientLocksmithSceneCompiler.innerRadius(wheel:)` + 0.25). Nil (the caller then uses screen +x travel) for
    /// a wheel outside the level and in the shared initializer's cases: a viewport that is not finite and positive, a
    /// centre behind the camera, the lock seen edge-on or a ring smaller than `minimumExtent` on screen. The caller
    /// applies `usable(at:touchRadius:)` for the touch-down point.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: five projections, O(1).
    /// Deterministic.
    public static func twist(wheel: Int, level: GradientLocksmithLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist? {
        guard wheel >= 0, wheel < level.wheels.count else { return nil }
        let height: Double = GradientLocksmithSceneCompiler.height(level.wheels[wheel].kind)
        let radius: Double = GradientLocksmithSceneCompiler.innerRadius(wheel: wheel) + twistRadiusOffset
        return RingTwist(centre: Vec3(0, height, 0), axis: twistAxis, radius: radius, camera: camera,
                         viewport: viewport, minimumExtent: minimumExtent)
    }

    /// The shared flow's target of `pick` (research D1): a free wheel `.control(.wheel(w), twist: nil, limit: 1)` (the
    /// interaction fills in the ring of ``twist(wheel:level:viewport:camera:minimumExtent:)``), a fixed or geared wheel
    /// `.control(.wheel(w), twist: nil, limit: 0)` (a tap selects it, a drag is blocked once and orbits), a pin
    /// `.selectable(.pin(p))`, a belt `.selectable(.wheel(w))` (its geared wheel), the hub `.blocker` and `.none`
    /// `.empty`. A wheel, belt or pin outside the level is `.empty`.
    ///
    /// Range: any pick. Cost: O(1). Deterministic.
    public static func target(_ pick: LockPick, level: GradientLocksmithLevel) -> TwistTarget<LockControl> {
        switch pick {
        case .wheel(let wheel):
            guard wheel >= 0, wheel < level.wheels.count else { return .empty }
            let limit: Int = level.wheels[wheel].kind == .free ? 1 : 0
            return .control(.wheel(wheel), twist: nil, limit: limit)
        case .belt(let wheel):
            guard wheel >= 0, wheel < level.wheels.count else { return .empty }
            return .selectable(.wheel(wheel))
        case .pin(let pin):
            guard pin >= 0, pin < level.pins.count else { return .empty }
            return .selectable(.pin(pin))
        case .hub:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Helpers

    /// The peg centre of pin `pin`: its seam's centre radius at its spoke's angle, at the peg's mid height 0.18; nil
    /// for an index outside the level. Cost: O(1). Deterministic.
    static func pegCentre(_ pin: Int, level: GradientLocksmithLevel) -> Vec3? {
        guard pin >= 0, pin < level.pins.count else { return nil }
        let lockPin: LockPin = level.pins[pin]
        let theta: Double = GradientLocksmithSceneCompiler.spokeAngle(lockPin.spoke, sectors: level.sectors)
        return GradientLocksmithSceneCompiler.point(radius: GradientLocksmithSceneCompiler.seamRadius(lockPin.seam),
                                                    theta: theta, along: 0, y: pegMidHeight)
    }

    /// The pick named by pickable id `id` with its world point within `level` (the file header). Cost: O(1), plus
    /// O(pins) for the pins part. Deterministic.
    static func classify(_ id: Int, point: Vec3, level: GradientLocksmithLevel) -> LockPick {
        switch id {
        case 0..<beltBase:
            return id < level.wheels.count ? .wheel(id) : .none
        case beltBase..<pinsID:
            let wheel: Int = id - beltBase
            return wheel < level.wheels.count && level.wheels[wheel].kind == .geared ? .belt(wheel) : .none
        case pinsID:
            guard let pin = pin(nearest: point, level: level) else { return .none }
            return .pin(pin)
        case hubID:
            return .hub
        default:
            return .none
        }
    }
}
