// HarmonicHelixPicking — feature R03-G01-06 T-R03G0106-005, T-R03G0106-009 (agent A) (FR-R03G0106-002;
// SC-R03G0106-002; clarification 1; research D3, D4; data-model.md §HelixPickTarget; contract
// specs/r03-g01-06-touch-and-spatial-interaction/contracts/interaction.md). The pickable parts of a Harmonic Helix
// scene and the touch query over them, through the shared `ScenePicker`:
//   - spiral s → `.tube(CurveSamples(worldSamples), radius: 0.12)` with id s, built from the same world samples as the
//     drawn tube (so the picker's screen fallback follows the drawn centre line); a degenerate spiral (samples that
//     merge to one point) → `.sphere` of radius 0.12 at that point;
//   - ring r → `.mesh` of the snapshot's ring part with id 100 + r; volume v → `.mesh` with id 200 + v; rings and
//     volumes only block what lies behind them; start markers are not pickable;
//   - a pick refused by the picker (it throws) gives `.empty` and no point.
// The drag direction of a spiral press is the screen image of world +z at the hit point (the braid's long axis),
// or screen +x when that image is shorter than 0.25 of the image of world +x, or when a point lies behind the camera.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit.
import HarmonicHelixCore
import VisualCoreMath
import VisualCoreScenes

/// What a touch picked in a Harmonic Helix scene (data-model.md §HelixPickTarget).
///
/// Range: `spiral(s)` with s = 0 … 2 (a spiral index, ids 0 … 99), `ring(r)` with r = 0 … 11 (ids 100 … 199),
/// `volume(v)` with v = 0 … 15 (ids 200 … 299), or `empty`. Cost: O(1). Deterministic.
public enum HelixPickTarget: Sendable, Equatable {
    /// The tube of spiral `index` (the dials of that spiral are the ones a drag turns).
    case spiral(Int)
    /// The torus of ring `index` (blocks what lies behind it; never turns a dial).
    case ring(Int)
    /// The capsule of forbidden volume `index` (blocks what lies behind it; never turns a dial).
    case volume(Int)
    /// Nothing within reach of the touch, a touch outside the viewport, or a refused pick.
    case empty

    /// The target named by a pickable id: 0 … 99 spiral, 100 … 199 ring, 200 … 299 volume, anything else empty.
    ///
    /// Range: any id. Cost: O(1). Deterministic.
    init(pickableID id: Int) {
        switch id {
        case 0..<HarmonicHelixPicking.ringBase: self = .spiral(id)
        case HarmonicHelixPicking.ringBase..<HarmonicHelixPicking.volumeBase:
            self = .ring(id - HarmonicHelixPicking.ringBase)
        case HarmonicHelixPicking.volumeBase..<HarmonicHelixPicking.volumeEnd:
            self = .volume(id - HarmonicHelixPicking.volumeBase)
        default: self = .empty
        }
    }
}

/// The pickables of a Harmonic Helix scene, the touch query and the drag direction (research D3, D4).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum HarmonicHelixPicking {
    /// The first ring id: 100 (ring r has id 100 + r).
    static let ringBase: Int = 100
    /// The first volume id: 200 (volume v has id 200 + v).
    static let volumeBase: Int = 200
    /// One past the last volume id: 300.
    static let volumeEnd: Int = 300
    /// The pick radius of a spiral tube, world units: the drawn tube radius 0.12.
    static let tubeRadius: Double = HarmonicHelixSceneCompiler.spiralRadius
    /// The foreshortening limit of research D3: below 0.25 × the image of world +x, screen +x is used.
    static let foreshortening: Double = 0.25

    /// Spiral tubes (ids 0 …), ring meshes (100 …) and volume meshes (200 …) of `snapshot`'s level and steps.
    ///
    /// Spiral s is the tube of radius 0.12 around `HarmonicHelixSceneCompiler.worldSamples(level, spiral: s,
    /// steps: snapshot.steps, spinTick: snapshot.spinTick)` (a sphere of radius 0.12 when the samples merge to one
    /// point). When `snapshot` does not belong to `level` (another fingerprint, another dial count, or a step out of
    /// range), the spiral parts' own meshes stand in for the tubes (still ids 0 …), so a foreign snapshot never traps
    /// and still blocks in depth. Rings and volumes are the snapshot's part meshes; markers are left out.
    ///
    /// Range: any level and snapshot; at most 3 + 12 + 16 pickables. Cost: O(Σ spiral samples · harmonics) for the
    /// tubes, O(parts) otherwise; no mesh is rebuilt. Deterministic.
    public static func pickables(level: HarmonicHelixLevel, snapshot: HelixSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        let matches: Bool = belongs(snapshot, to: level)
        if matches {
            for spiral in 0..<level.spirals.count {
                let points: [Vec3] = HarmonicHelixSceneCompiler.worldSamples(level, spiral: spiral,
                                                                             steps: snapshot.steps,
                                                                             spinTick: snapshot.spinTick)
                if let shape = tubeShape(points) { out.append(Pickable(id: spiral, shape: shape)) }
            }
        }
        for part in snapshot.parts {
            switch part.kind {
            case .spiral:
                if !matches, part.index >= 0, part.index < ringBase {
                    out.append(Pickable(id: part.index, shape: .mesh(part.mesh)))
                }
            case .ring:
                if part.index >= 0, part.index < volumeBase - ringBase {
                    out.append(Pickable(id: ringBase + part.index, shape: .mesh(part.mesh)))
                }
            case .volume:
                if part.index >= 0, part.index < volumeEnd - volumeBase {
                    out.append(Pickable(id: volumeBase + part.index, shape: .mesh(part.mesh)))
                }
            case .marker:
                break
            }
        }
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera`, and the picked world point (nil for `.empty`).
    ///
    /// Uses `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` with `camera.viewProjection(aspect:
    /// w / h)`: the nearest surface hit in depth wins; with no surface hit, a tube whose projected centre line passes
    /// within `touchRadius` of the touch (the point is then on the centre line). A radius below 22 is raised to 22. A
    /// viewport that is not finite and positive, a non-finite touch, a touch outside the viewport, a miss, or a pick
    /// the picker refuses (it throws) gives `(.empty, nil)`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ shape cost) (≤ 31 pickables, once per touch-down).
    /// Deterministic.
    public static func target(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                              touchRadius: Double) -> (target: HelixPickTarget, point: Vec3?) {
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
        let target: HelixPickTarget = HelixPickTarget(pickableID: hit.id)
        if case .empty = target { return (.empty, nil) }
        return (target, hit.point)
    }

    /// Research D3: the unit screen direction of +z at `point`, or (1, 0) when it is foreshortened below 0.25.
    ///
    /// Projects `point`, `point + (0, 0, 1)` and `point + (1, 0, 0)` to screen points through
    /// `camera.viewProjection(aspect: w / h)`. The result is the normalized image of the +z step; it is (1, 0) when
    /// that image is shorter than 0.25 × the image of the +x step, when it has zero length, when any of the three
    /// points lies behind the camera (clip w ≤ 0), or for non-finite input or viewport. Screen y grows downwards, so a
    /// braid standing upright gives a direction with negative y.
    ///
    /// Range: any input; the result has unit length. Cost: three projections, O(1). Deterministic.
    public static func dragDirection(at point: Vec3, viewport: Vec2, camera: OrbitCamera) -> Vec2 {
        let fallback: Vec2 = Vec2(1, 0)
        guard point.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return fallback }
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        guard let base = ScreenProjection.project(point, viewProjection: viewProjection, viewport: viewport),
              let up = ScreenProjection.project(point + Vec3(0, 0, 1), viewProjection: viewProjection,
                                                viewport: viewport),
              let across = ScreenProjection.project(point + Vec3(1, 0, 0), viewProjection: viewProjection,
                                                    viewport: viewport) else { return fallback }
        let axis: Vec2 = up.point - base.point
        let unit: Vec2 = across.point - base.point
        let axisLength: Double = axis.length
        guard axis.isFinite, unit.isFinite, axisLength > 0,
              axisLength >= foreshortening * unit.length else { return fallback }
        return axis / axisLength
    }

    // MARK: - Helpers

    /// True when `snapshot` was compiled from `level`: same fingerprint, one step per dial, each step in range.
    /// Cost: O(dials). Deterministic.
    static func belongs(_ snapshot: HelixSceneSnapshot, to level: HarmonicHelixLevel) -> Bool {
        guard snapshot.levelFingerprint == level.fingerprint, snapshot.steps.count == level.dials.count,
              snapshot.spinTick >= 0 else { return false }
        for (index, dial) in level.dials.enumerated() {
            let step: Int = snapshot.steps[index]
            if step < 0 || step >= dial.steps { return false }
        }
        return true
    }

    /// The pick shape of one spiral's world samples: a tube of radius 0.12, a sphere of radius 0.12 when the samples
    /// merge to one point (research D4), or nil for no or non-finite samples. Cost: O(samples). Deterministic.
    static func tubeShape(_ points: [Vec3]) -> PickShape? {
        guard let first = points.first, points.allSatisfy(\.isFinite) else { return nil }
        do throws(MeshError) {
            let samples: CurveSamples = try CurveSamples(positions: points, closed: false)
            return .tube(samples, radius: tubeRadius)
        } catch {
            return .sphere(center: first, radius: tubeRadius)
        }
    }

    /// The pickables of the accessibility elements: one per dial, id d, the spiral tube (or sphere) of
    /// `level.dials[d].spiral` re-keyed to d, so `SceneControls.elements(pickables:…)` frames dial d's control on
    /// the spiral it turns (several dials may share one spiral). A dial whose spiral has no pickable is left out
    /// (its element is hidden).
    ///
    /// Range: `pickables` from ``pickables(level:snapshot:)`` of the same level. Cost: O(dials · pickables).
    /// Deterministic.
    public static func dialPickables(level: HarmonicHelixLevel, pickables: [Pickable]) -> [Pickable] {
        var result: [Pickable] = []
        for (d, dial) in level.dials.enumerated() {
            if let tube = pickables.first(where: { $0.id == dial.spiral }) {
                result.append(Pickable(id: d, shape: tube.shape))
            }
        }
        return result
    }
}
