// PendulumTimeglassPicking — feature R03-G19-06 T-R03G1906-017 (agent C) (FR-R03G1906-002; SC-R03G1906-002; spec §Edge
// Cases; research D10; data-model.md §Pick ids; contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md §PendulumTimeglassScene). The pickable pieces
// of a drawn Pendulum Timeglass scene, the touch query over them through the shared `ScenePicker` and the meaning of a
// hit for the shared twist flow:
//   | piece                                  | id               | names            | a tap   | a drag |
//   | sector s of dial k (code s)            | 100 + 8 k + s    | slot (k, s)      | selects | orbits |
//   | badge of dial k, or an uncoded dial    | 200 + k          | badge k          | selects | orbits |
//   | pendulum k, where it is drawn          | 300 + k          | pendulum k       | selects | orbits |
//   | mark k (code k)                        | 400 + k          | mark k           | selects | orbits |
//   | the flat, undrawn field over the bed   | 500              | time             | goes to | scrubs |
//   | another level, or marks without codes  | 501              | a blocker        | nothing | orbits |
//   | echo of pendulum k at tick t           | 1000 + 128 k + t | echo (k, t)      | selects | scrubs |
//   - bed, beam, window rails, cursor and verdict give no pickable, so they never hide a dial's touch radius;
//   - dials and marks are cut by their R03-G19-05 part codes (`Pickable.coded`), echoes by the tick of their first
//     vertex (`TimeglassPartCodes.echoTick(z:)`); a cut piece shares the vertices of its part;
//   - pendulums are moved with `TimeglassShading.deformed` at the drawn present, so a tap during a step meets the bob
//     where it is seen;
//   - the nearest surface hit in depth wins. Without one, the nearest piece within the touch radius does, but never the
//     field (a drag that starts beside the bed must orbit) and never a blocker.
// Pure, deterministic `Double` arithmetic; no clock, no random source, no UIKit, no GPU state.
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreScenes

/// A part of the picture a touch can name.
///
/// Range: pendulum k < n, slot s < L and tick 0 … H of the level. Cost: O(1). Deterministic.
public enum TimeglassControl: Sendable, Hashable {
    /// Sector `slot` of the dial of pendulum `pendulum`.
    case slot(pendulum: Int, slot: Int)
    /// The glyph badge in the middle of dial `k`; the whole dial when its part codes failed.
    case badge(Int)
    /// Pendulum `k` as a whole: shadow, rod, bob and tag.
    case pendulum(Int)
    /// The echo of pendulum `pendulum` at tick `tick`.
    case echo(pendulum: Int, tick: Int)
    /// The mark of pendulum `k`.
    case mark(Int)
    /// The bed of echoes, away from every echo.
    case time
}

/// What a touch-down hit: a control with the world point, a part without a name, or nothing.
///
/// Range: controls of the level only. Cost: O(1). Deterministic.
public enum TimeglassPick: Sendable, Equatable {
    /// A named part and the world point met on it (the nearest point of the part for a near miss).
    case control(TimeglassControl, point: Vec3)
    /// A part without a name: a tap does nothing, a drag orbits.
    case blocker
    /// Nothing.
    case none
}

/// The pickables of a drawn snapshot and the meaning of a hit.
///
/// Range: see each member. Cost: at most one pass over a part's triangles per piece. Deterministic: equal inputs give
/// equal results; nothing here keeps state or reads a clock, a random source or the GPU.
public enum PendulumTimeglassPicking {
    /// Id of slot 0 of dial 0; slot s of dial k is 100 + 8 k + s. Range: 100 … 131 used. Cost: O(1). Deterministic.
    public static let slotBase: Int = 100
    /// Id of badge 0; badge k is 200 + k. Range: 200 … 203 used. Cost: O(1). Deterministic.
    public static let badgeBase: Int = 200
    /// Id of pendulum 0; pendulum k is 300 + k, also as an accessibility element. Range: 300 … 303 used. Cost: O(1).
    /// Deterministic.
    public static let pendulumBase: Int = 300
    /// Id of mark 0; mark k is 400 + k. Range: 400 … 403 used. Cost: O(1). Deterministic.
    public static let markBase: Int = 400
    /// Id of the time field, also as an accessibility element. Range: 500. Cost: O(1). Deterministic.
    public static let timeID: Int = 500
    /// Id of a merged part without names. Range: 501. Cost: O(1). Deterministic.
    public static let blockerID: Int = 501
    /// Id of the echo of pendulum 0 at tick 0; pendulum k at tick t is 1000 + 128 k + t. Range: 1000 … 1504 used.
    /// Cost: O(1). Deterministic.
    public static let echoBase: Int = 1000
    /// The slot ids of one dial: 8, the longest loop of the rules.
    static let slotStride: Int = 8
    /// The echo ids of one pendulum: 128, more than the 121 ticks of the longest horizon.
    static let echoStride: Int = 128

    /// The pickables of `snapshot` in id order, with every pendulum where it is drawn at `present`. A snapshot of
    /// another level gives one blocker of all its parts.
    ///
    /// Range: at most 32 slots, 4 badges, 4 pendulums, 4 marks, the field and 484 echoes; ids unique. A dial whose
    /// codes failed gives its badge only, as the whole dial; marks whose codes failed give the blocker. A present whose
    /// tick is not the snapshot's counts as rest. Cost: O(vertices), one pass over a dial's or the marks' triangles per
    /// piece and one level fingerprint. Deterministic.
    public static func pickables(_ snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel,
                                 present: TimeglassPresent) -> [Pickable] {
        guard snapshot.levelFingerprint == level.fingerprint else {
            guard let whole = Mesh.mergedOrFirst(snapshot.parts.map(\.mesh)) else { return [] }
            return [Pickable(id: blockerID, shape: .mesh(whole))]
        }
        let scale: Int = TimeglassPartCodes.scale
        var slots: [Pickable] = []
        var badges: [Pickable] = []
        var marks: [Pickable] = []
        var blockers: [Pickable] = []
        var echoes: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .dial:
                guard isPendulum(part.index, level: level) else { continue }
                guard let mesh = codedMesh(part, snapshot: snapshot, level: level) else {
                    badges.append(Pickable(id: badgeBase + part.index, shape: .mesh(part.mesh)))
                    continue
                }
                slots += Pickable.coded(mesh, count: level.loop, scale: scale,
                                        firstID: slotBase + slotStride * part.index)
                if let shape = PickShape.codedMesh(mesh, codes: level.loop...level.loop, scale: scale) {
                    badges.append(Pickable(id: badgeBase + part.index, shape: shape))
                }
            case .marks:
                if let mesh = codedMesh(part, snapshot: snapshot, level: level) {
                    marks += Pickable.coded(mesh, count: level.pendulumCount, scale: scale, firstID: markBase)
                } else {
                    blockers.append(Pickable(id: blockerID, shape: .mesh(part.mesh)))
                }
            case .echoes:
                guard isPendulum(part.index, level: level) else { continue }
                echoes += echoPieces(part, level: level)
            case .ground, .frame, .window, .pendulum, .cursor, .verdict:
                continue
            }
        }
        var pendulums: [Pickable] = []
        for piece in drawnPendulums(snapshot, level: level, present: present) {
            pendulums.append(Pickable(id: pendulumBase + piece.index, shape: .mesh(piece.mesh)))
        }
        let field: Pickable = Pickable(id: timeID, shape: .mesh(timeField(level)))
        return slots + badges + pendulums + marks + [field] + blockers + echoes
    }

    /// The accessibility frames: the box of each pendulum where it is drawn at `present`, id 300 + k, then the time
    /// field, id 500; the same ids as `PendulumTimeglassInputMap.controls` gives (A3). For frames only, never a pick.
    ///
    /// Range: at most 4 pendulums and the field; none for a snapshot of another level. Cost: O(pendulum vertices) and
    /// one level fingerprint. Deterministic.
    public static func elementPickables(_ snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel,
                                        present: TimeglassPresent) -> [Pickable] {
        guard snapshot.levelFingerprint == level.fingerprint else { return [] }
        var out: [Pickable] = []
        for piece in drawnPendulums(snapshot, level: level, present: present) {
            guard case .box(let low, let high) = piece.mesh.bounds else { continue }
            out.append(Pickable(id: pendulumBase + piece.index, shape: .box(min: low, max: high)))
        }
        out.append(Pickable(id: timeID, shape: .mesh(timeField(level))))
        return out
    }

    /// The part under `touch`: the surface hit nearest in depth, else the nearest piece within `touchRadius` points on
    /// the screen, where the field and a blocker never win.
    ///
    /// `pickables` is ``pickables(_:level:present:)`` of what is drawn. A query the picker refuses and an id the level
    /// has no part for are `.none`.
    ///
    /// Range: any input; a radius below 22 points or not finite counts as 22. Cost: one pick over at most 529
    /// pickables; a miss adds one projection per vertex of every named piece. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PendulumTimeglassLevel, touchRadius: Double) -> TimeglassPick {
        let isNearMiss: (Int) -> Bool = { (id: Int) -> Bool in id != timeID && id != blockerID }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius, fallbackEligible: isNearMiss) else {
            return .none
        }
        if hit.id == blockerID { return .blocker }
        guard let control = control(of: hit.id, level: level) else { return .none }
        return .control(control, point: hit.point)
    }

    /// The shared flow's target of a pick: field and echoes scrub over at most H ticks each way along screen +x, every
    /// other control is only selected, a blocker blocks and nothing is empty space.
    ///
    /// Range: any pick. Cost: O(1). Deterministic.
    public static func target(_ pick: TimeglassPick, level: PendulumTimeglassLevel) -> TwistTarget<TimeglassControl> {
        switch pick {
        case .control(let control, _):
            return scrubs(control) ? .control(control, twist: nil, limit: level.horizon) : .selectable(control)
        case .blocker:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Helpers

    /// Whether a drag from `control` scrubs: the field and the echoes. Cost: O(1). Deterministic.
    static func scrubs(_ control: TimeglassControl) -> Bool {
        switch control {
        case .echo, .time: return true
        case .slot, .badge, .pendulum, .mark: return false
        }
    }

    /// Whether `level` has pendulum `index` (and its id fits the blocks). Cost: O(1). Deterministic.
    static func isPendulum(_ index: Int, level: PendulumTimeglassLevel) -> Bool {
        index >= 0 && index < min(level.pendulumCount, PendulumTimeglassLevel.maxPendulums)
    }

    /// Whether `control` is a part of `level`. Cost: O(1). Deterministic.
    static func contains(_ control: TimeglassControl, level: PendulumTimeglassLevel) -> Bool {
        switch control {
        case .slot(let pendulum, let slot):
            return isPendulum(pendulum, level: level) && slot >= 0 && slot < level.loop
        case .badge(let pendulum), .pendulum(let pendulum), .mark(let pendulum):
            return isPendulum(pendulum, level: level)
        case .echo(let pendulum, let tick):
            return isPendulum(pendulum, level: level) && tick >= 0 && tick <= level.horizon
        case .time:
            return true
        }
    }

    /// The control of pickable `id`; nil for the blocker and an id `level` has no part for. Cost: O(1). Deterministic.
    static func control(of id: Int, level: PendulumTimeglassLevel) -> TimeglassControl? {
        let most: Int = PendulumTimeglassLevel.maxPendulums
        let found: TimeglassControl
        switch id {
        case slotBase..<(slotBase + slotStride * most):
            let offset: Int = id - slotBase
            found = .slot(pendulum: offset / slotStride, slot: offset % slotStride)
        case badgeBase..<(badgeBase + most):
            found = .badge(id - badgeBase)
        case pendulumBase..<(pendulumBase + most):
            found = .pendulum(id - pendulumBase)
        case markBase..<(markBase + most):
            found = .mark(id - markBase)
        case timeID:
            found = .time
        case echoBase..<(echoBase + echoStride * most):
            let offset: Int = id - echoBase
            found = .echo(pendulum: offset / echoStride, tick: offset % echoStride)
        default:
            return nil
        }
        return contains(found, level: level) ? found : nil
    }

    /// The coded copy of `part`, nil when its codes failed or it has none. Cost: O(part vertices). Deterministic.
    static func codedMesh(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                          level: PendulumTimeglassLevel) -> Mesh? {
        do {
            return try TimeglassPartCodes.coded(part, snapshot: snapshot, level: level)
        } catch {
            return nil
        }
    }

    /// The echoes of one part cut by tick, in tick order: a triangle belongs to the tick of its first vertex, because
    /// an echo reaches at most 0.12 from its tick and two ticks lie 0.5 apart. Cost: O(triangles). Deterministic.
    static func echoPieces(_ part: TimeglassScenePart, level: PendulumTimeglassLevel) -> [Pickable] {
        let last: Int = min(level.horizon, echoStride - 1)
        guard last >= 0 else { return [] }
        var triangles: [[Int]] = Array(repeating: [], count: last + 1)
        for triangle in 0..<part.mesh.triangleCount {
            let first: Vec3 = part.mesh.positions[Int(part.mesh.indices[triangle * 3])]
            let tick: Int = TimeglassPartCodes.echoTick(z: first.z)
            guard tick >= 0, tick <= last else { continue }
            triangles[tick].append(triangle)
        }
        var out: [Pickable] = []
        for (tick, own) in triangles.enumerated() where !own.isEmpty {
            out.append(Pickable(id: echoBase + echoStride * part.index + tick,
                                shape: .mesh(part.mesh.subMesh(triangles: own))))
        }
        return out
    }

    /// The pendulum parts of `snapshot` with their meshes as drawn at `present`, in pendulum order. At rest, and for a
    /// part whose codes failed (it is drawn without its step), the compiled mesh itself. Cost: O(pendulum vertices)
    /// during a step, else O(1) per part. Deterministic.
    static func drawnPendulums(_ snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel,
                               present: TimeglassPresent) -> [(index: Int, mesh: Mesh)] {
        let states: TimeglassStateUniforms = TimeglassStateUniforms(snapshot: snapshot, level: level, present: present)
        var out: [(index: Int, mesh: Mesh)] = []
        for part in snapshot.parts where part.kind == .pendulum && isPendulum(part.index, level: level) {
            guard states.present.share != 0, let coded = codedMesh(part, snapshot: snapshot, level: level) else {
                out.append((index: part.index, mesh: part.mesh))
                continue
            }
            var mesh: Mesh = part.mesh
            for vertex in mesh.positions.indices {
                let p: Vec3 = part.mesh.positions[vertex]
                let n: Vec3 = part.mesh.normals[vertex]
                let code: Int = VertexCode.code(uvx: coded.uvs[vertex].x, scale: TimeglassPartCodes.scale)
                let moved: (position: SIMD3<Double>, normal: SIMD3<Double>) = TimeglassShading.deformed(
                    kind: .pendulum, index: part.index, code: code, position: SIMD3<Double>(p.x, p.y, p.z),
                    normal: SIMD3<Double>(n.x, n.y, n.z), states: states)
                mesh.positions[vertex] = Vec3(moved.position.x, moved.position.y, moved.position.z)
                mesh.normals[vertex] = Vec3(moved.normal.x, moved.normal.y, moved.normal.z)
            }
            out.append((index: part.index, mesh: mesh))
        }
        return out
    }

    /// The time field, the shared unit plane laid out flat: two triangles on the bed's top (y 0.10),
    /// across the line's width (x ± W ÷ 2), from half a tick before echo 0 to half a tick behind echo H. Cost: O(1).
    /// Deterministic.
    static func timeField(_ level: PendulumTimeglassLevel) -> Mesh {
        let half: Double = PendulumTimeglassSceneCompiler.tickPitch / 2
        let front: Double = PendulumTimeglassSceneCompiler.tickZ(0) + half
        let back: Double = PendulumTimeglassSceneCompiler.tickZ(level.horizon) - half
        let width: Double = Double(level.width)
        let top: Double = PendulumTimeglassSceneCompiler.bedThickness
        var field: Mesh = Mesh.plane()
        for vertex in field.positions.indices {
            let corner: Vec3 = field.positions[vertex]
            let z: Double = front + (corner.y + 0.5) * (back - front)
            field.positions[vertex] = Vec3(corner.x * width, top, z)
            field.normals[vertex] = Vec3(0, 1, 0)
        }
        return field
    }
}
