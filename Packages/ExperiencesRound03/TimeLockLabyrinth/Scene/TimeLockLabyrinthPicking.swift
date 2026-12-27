// TimeLockLabyrinthPicking — feature R03-G20-06 T-R03G2006-008 (agent A) (FR-R03G2006-002; SC-R03G2006-002; spec §Edge
// Cases; research D8; data-model.md §Pick ids; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthScene). The pickable pieces
// of a drawn labyrinth, the touch query over them through the shared `ScenePicker` and the meaning of a hit for the
// shared twist flow:
//   | piece                                | id              | names                 | a tap   | a drag |
//   | sector s and hub (s = L) of dial k   | 100 + 16 k + s  | slot (k, s), gate k   | selects | orbits |
//   | frame of door k                      | 200 + k         | gate k                | selects | orbits |
//   | pane of door k, where it is drawn    | 210 + k         | gate k                | selects | orbits |
//   | echoes of a body (0 the traveler)    | 220 + body      | the echo at the height| goes to | scrubs |
//   | traveler, where it is drawn          | 230             | the traveler          | reads   | orbits |
//   | rail of the cursor, where it is drawn| 231             | the rail              | reads   | scrubs |
//   | sentinel j with its tag, as drawn    | 240 + j         | sentinel j            | reads   | orbits |
//   | a part without a name                | 250             | a blocker             | nothing | orbits |
//   - board, route, corridors, verdict and the slot pointers give no pickable, so they never hide what lies behind;
//   - all echoes of a body are one pickable that shares the snapshot's mesh. The height of the hit gives the tick
//     (`LabyrinthPartCodes.echoTick(y:)`): an echo reaches at most 0.10 from its centre and two ticks lie 0.25 apart;
//   - dials, frames and echoes never move and are cut once per snapshot. Panes, traveler, sentinels and rail stand
//     where `LabyrinthShading.moved` draws them at the present, so a tap during a step meets them where they are seen.
//     As in the drawing, a pane comes from the upper snapshot when the lower one has none;
//   - a dial whose codes failed is its gate as a whole, a door whose codes failed is one frame, a sentinel whose codes
//     failed stands unmoved, and a cursor whose codes failed only blocks: its rail and its pointers are one piece;
//   - the scene of another level is one blocker.
// Pure, deterministic `Double` arithmetic; no clock, no random source, no UIKit, no GPU state.
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

/// A part of the picture a touch can name.
///
/// Range: gate k < g, slot s < L, body 0 … sentinels and tick 0 … H of the level. Cost: O(1). Deterministic.
public enum LabyrinthControl: Sendable, Hashable {
    /// A sector of a dial; a gate by its hub, door frame or drawn pane.
    case slot(gate: Int, slot: Int), gate(Int)
    /// The echo of body `body` (0 the traveler, 1 + j sentinel j) at `tick`, or the cursor rail.
    case echo(body: Int, tick: Int), rail
    /// The traveler; sentinel j with its tag.
    case traveler, sentinel(Int)
}

/// What a touch-down hit: a control, a part without a name (another level's scene), or nothing.
///
/// Range: controls of the level only. Cost: O(1). Deterministic.
public enum LabyrinthPick: Sendable, Equatable {
    /// A named part; a part without a name; nothing.
    case control(LabyrinthControl), blocker, none
}

/// The two snapshots a frame is drawn from; `upper` is nil at rest.
///
/// Range: snapshots of one level, `upper` one tick after `lower`; unchecked. Cost: two references. Deterministic.
public struct LabyrinthDrawnScene: Sendable {
    /// The snapshot at rest, or at the lower tick of the step. Range: any snapshot. Cost: O(1). Deterministic.
    public let lower: LabyrinthSceneSnapshot
    /// The snapshot at the end of the step, or nil. Range: any snapshot. Cost: O(1). Deterministic.
    public let upper: LabyrinthSceneSnapshot?

    /// A scene of these snapshots, unchecked. Range: any two. Cost: O(1). Deterministic.
    public init(lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?) {
        self.lower = lower
        self.upper = upper
    }
}

/// The pickables of a drawn snapshot and the meaning of a hit.
///
/// Range: see each member. Cost: at most one pass over a part's triangles per piece. Deterministic: equal inputs give
/// equal results; nothing here keeps state or reads a clock, a random source or the GPU.
public enum TimeLockLabyrinthPicking {
    /// The first ids of slots and hubs (16 k + code), door frames, panes, echo fields (one per body) and sentinels.
    ///
    /// Range: 100 … 188, 200 … 205, 210 … 215, 220 … 223 and 240 … 242 used. Cost: O(1). Deterministic.
    public static let dialBase: Int = 100, frameBase: Int = 200, paneBase: Int = 210, echoBase: Int = 220,
                      sentinelBase: Int = 240
    /// The ids of the traveler, the cursor rail and a part without a name. Range: 230, 231, 250. Cost: O(1).
    /// Deterministic.
    public static let travelerID: Int = 230, railID: Int = 231, blockerID: Int = 250
    /// The ids of one dial, 16: more than the 8 slots and the hub of the longest loop.
    static let dialStride: Int = 16

    // MARK: - Pickables

    /// The parts that never move, in id order: dials by code, door frames, echo fields. A snapshot of another level is
    /// one blocker.
    ///
    /// Range: at most 54 dial pieces, 6 frames and 4 echo fields; the blocker of a cursor whose codes failed. Cost:
    /// O(vertices), one pass over a coded part's triangles per piece and one level fingerprint. Deterministic.
    public static func restingPickables(_ snapshot: LabyrinthSceneSnapshot,
                                        level: TimeLockLabyrinthLevel) -> [Pickable] {
        guard snapshot.levelFingerprint == level.fingerprint else {
            let meshes: [Mesh] = snapshot.parts.map { (part: LabyrinthScenePart) -> Mesh in part.mesh }
            guard let whole = Mesh.mergedOrFirst(meshes) else { return [] }
            return [Pickable(id: blockerID, shape: .mesh(whole))]
        }
        var dials: [Pickable] = []
        var frames: [Pickable] = []
        var echoes: [Pickable] = []
        var blocked: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .dial:
                guard isGate(part.index, level: level) else { continue }
                let first: Int = dialBase + dialStride * part.index
                if let mesh = codedMesh(part, snapshot: snapshot, level: level) {
                    dials += Pickable.coded(mesh, count: level.loop + 1, scale: LabyrinthPartCodes.scale,
                                            firstID: first)
                } else {
                    dials.append(Pickable(id: first + level.loop, shape: .mesh(part.mesh)))
                }
            case .door:
                guard isGate(part.index, level: level) else { continue }
                var mesh: Mesh = part.mesh
                if let coded = codedMesh(part, snapshot: snapshot, level: level) {
                    mesh = LabyrinthPartCodes.doorPieces(coded).frame
                }
                frames.append(Pickable(id: frameBase + part.index, shape: .mesh(mesh)))
            case .path:
                echoes.append(Pickable(id: echoBase, shape: .mesh(part.mesh)))
            case .sweep:
                guard isSentinel(part.index, level: level) else { continue }
                echoes.append(Pickable(id: echoBase + 1 + part.index, shape: .mesh(part.mesh)))
            case .cursor:
                guard codedMesh(part, snapshot: snapshot, level: level) == nil else { continue }
                blocked.append(Pickable(id: blockerID, shape: .mesh(part.mesh)))
            case .ground, .route, .corridors, .traveler, .sentinel, .verdict:
                continue
            }
        }
        return dials + frames + echoes + blocked
    }

    /// All pickables in id order: the resting ones and, at `states`, panes, traveler, sentinels and rail. `resting` is
    /// ``restingPickables(_:level:)`` of `snapshot`; for a snapshot of another level it is the answer.
    ///
    /// `upper` is the snapshot at the end of a step and gives the panes that `snapshot` does not have. A pane at
    /// closure 0 is not drawn and not there.
    ///
    /// Range: at most 41 in the curriculum and 75 under the rules; ids unique. Cost: O(vertices of doors, bodies and
    /// cursor) and one level fingerprint. Deterministic.
    public static func pickables(resting: [Pickable], snapshot: LabyrinthSceneSnapshot,
                                 upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
                                 states: LabyrinthStateUniforms) -> [Pickable] {
        guard snapshot.levelFingerprint == level.fingerprint else { return resting }
        var placed: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .door:
                guard isGate(part.index, level: level),
                      let pane = drawnPane(part, snapshot: snapshot, upper: upper, level: level, states: states)
                else { continue }
                placed.append(Pickable(id: paneBase + part.index, shape: .mesh(pane)))
            case .traveler:
                let mesh: Mesh = moved(part.mesh, kind: .traveler, index: 0, code: 0, states: states) ?? part.mesh
                placed.append(Pickable(id: travelerID, shape: .mesh(mesh)))
            case .sentinel:
                guard isSentinel(part.index, level: level) else { continue }
                var mesh: Mesh = part.mesh
                // Body and tag move by one shift, so the code does not matter; without codes the drawing moves neither.
                if codedMesh(part, snapshot: snapshot, level: level) != nil,
                   let there = moved(part.mesh, kind: .sentinel, index: part.index, code: 0, states: states) {
                    mesh = there
                }
                placed.append(Pickable(id: sentinelBase + part.index, shape: .mesh(mesh)))
            case .cursor:
                guard let coded = codedMesh(part, snapshot: snapshot, level: level) else { continue }
                let triangles: [Int] = VertexCode.triangles(of: coded, codes: 0...0, scale: LabyrinthPartCodes.scale)
                guard !triangles.isEmpty,
                      let rail = moved(compact(coded, triangles: triangles), kind: .cursor, index: 0, code: 0,
                                       states: states) else { continue }
                placed.append(Pickable(id: railID, shape: .mesh(rail)))
            case .ground, .route, .corridors, .dial, .path, .sweep, .verdict:
                continue
            }
        }
        return (resting + placed).sorted { (a: Pickable, b: Pickable) -> Bool in a.id < b.id }
    }

    /// The accessibility frames: one pickable per gate (frame, drawn pane, dial) and Time (echo fields, rail). They
    /// carry the element ids: gate k is k, Time is 16. The shared view joins frame and control by them. For frames
    /// only, never for a pick.
    ///
    /// Each is the box of the vertices a triangle of its pieces uses, because a cut piece keeps every vertex of its part:
    /// a vertex of a piece that is not in `pickables` never counts.
    ///
    /// Range: `pickables` as ``pickables(resting:snapshot:upper:level:states:)`` gives them; at most 6 + 1 entries,
    /// none for another level's scene. Cost: O(triangles). Deterministic.
    public static func elementPickables(_ pickables: [Pickable], level: TimeLockLabyrinthLevel) -> [Pickable] {
        var pieces: [[Mesh]] = Array(repeating: [], count: level.gateCount + 1)
        for pickable in pickables {
            guard case .mesh(let mesh) = pickable.shape,
                  let control = control(id: pickable.id, point: Vec3(0, 0, 0), level: level) else { continue }
            switch control {
            case .slot(let gate, _), .gate(let gate): pieces[gate].append(mesh)
            case .echo, .rail: pieces[level.gateCount].append(mesh)
            case .traveler, .sentinel: continue
            }
        }
        var elements: [Pickable] = []
        for (index, meshes) in pieces.enumerated() {
            guard let shape = usedBox(meshes) else { continue }
            let id: Int = index < level.gateCount ? index : TimeLockLabyrinthInputMap.timeElementID
            elements.append(Pickable(id: id, shape: shape))
        }
        return elements
    }

    // MARK: - Pick and target

    /// The meaning of a hit: the id gives the part, and for an echo field the height of `point` gives the tick, clamped
    /// to 0 … H.
    ///
    /// Range: nil for the blocker, an id `level` has no part for and an echo at a height that is not finite. Cost:
    /// O(1). Deterministic.
    public static func control(id: Int, point: Vec3, level: TimeLockLabyrinthLevel) -> LabyrinthControl? {
        let gates: Int = TimeLockLabyrinthLevel.maxGates
        switch id {
        case dialBase..<(dialBase + dialStride * gates):
            let gate: Int = (id - dialBase) / dialStride
            let code: Int = (id - dialBase) % dialStride
            guard isGate(gate, level: level), code <= level.loop else { return nil }
            return code == level.loop ? .gate(gate) : .slot(gate: gate, slot: code)
        case frameBase..<(frameBase + gates):
            return isGate(id - frameBase, level: level) ? .gate(id - frameBase) : nil
        case paneBase..<(paneBase + gates):
            return isGate(id - paneBase, level: level) ? .gate(id - paneBase) : nil
        case echoBase...(echoBase + TimeLockLabyrinthLevel.maxSentinels):
            let body: Int = id - echoBase
            guard body <= level.sentinelCount, point.y.isFinite else { return nil }
            let tick: Int = LabyrinthPartCodes.echoTick(y: point.y)
            return .echo(body: body, tick: min(max(tick, 0), level.horizon))
        case travelerID:
            return .traveler
        case railID:
            return .rail
        case sentinelBase..<(sentinelBase + TimeLockLabyrinthLevel.maxSentinels):
            return isSentinel(id - sentinelBase, level: level) ? .sentinel(id - sentinelBase) : nil
        default:
            return nil
        }
    }

    /// The part under a touch: the nearest surface, else the nearest piece within `touchRadius` points on the screen,
    /// where the blocker never wins.
    ///
    /// Range: any input; a radius below 22 points or not finite counts as 22; a query the picker refuses is `.none`.
    /// Cost: one pick over at most 75 pickables; a miss adds one projection per vertex. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: TimeLockLabyrinthLevel, touchRadius: Double) -> LabyrinthPick {
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius,
                                             fallbackEligible: { (id: Int) -> Bool in id != blockerID }) else {
            return .none
        }
        if hit.id == blockerID { return .blocker }
        guard let control = control(id: hit.id, point: hit.point, level: level) else { return .none }
        return .control(control)
    }

    /// The shared flow's target of a pick: echoes and rail scrub (limit H), the rest is selectable; a blocker blocks
    /// and nothing is empty space.
    ///
    /// Range: any pick; the limit is at least 1. Cost: O(1). Deterministic.
    public static func target(_ pick: LabyrinthPick, level: TimeLockLabyrinthLevel) -> TwistTarget<LabyrinthControl> {
        switch pick {
        case .control(let control):
            return scrubs(control) ? .control(control, twist: nil, limit: max(level.horizon, 1)) : .selectable(control)
        case .blocker:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Meaning of a control

    /// Whether a drag from `control` scrubs: the echoes and the rail. Cost: O(1). Deterministic.
    static func scrubs(_ control: LabyrinthControl) -> Bool {
        switch control {
        case .echo, .rail: return true
        case .slot, .gate, .traveler, .sentinel: return false
        }
    }

    /// Whether `level` has gate `index`. Cost: O(1). Deterministic.
    static func isGate(_ index: Int, level: TimeLockLabyrinthLevel) -> Bool {
        index >= 0 && index < level.gateCount
    }

    /// Whether `level` has sentinel `index`. Cost: O(1). Deterministic.
    static func isSentinel(_ index: Int, level: TimeLockLabyrinthLevel) -> Bool {
        index >= 0 && index < level.sentinelCount
    }

    // MARK: - Drawn meshes

    /// The states the picture is drawn with. Only the hold of the doors comes from the look, so the standard look of
    /// the snapshot's tier is taken. Cost: O(records). Deterministic.
    static func drawnStates(_ scene: LabyrinthDrawnScene, level: TimeLockLabyrinthLevel,
                            present: LabyrinthPresent) -> LabyrinthStateUniforms {
        let looks: [LabyrinthLook] = LabyrinthLookTable.standard.looks
        let look: LabyrinthLook = looks[min(max(scene.lower.tier, 0), looks.count - 1)]
        return LabyrinthStateUniforms(lower: scene.lower, upper: scene.upper, level: level, present: present,
                                      look: look)
    }

    /// The coded copy of `part`, nil when its codes failed or its kind has none. Cost: O(part vertices). Deterministic.
    private static func codedMesh(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                                  level: TimeLockLabyrinthLevel) -> Mesh? {
        do {
            return try LabyrinthPartCodes.coded(part, snapshot: snapshot, level: level)
        } catch {
            return nil
        }
    }

    /// The pane of door `part` as it is drawn: that of `snapshot`, else that of `upper`; nil without one, at closure 0
    /// and when the codes of the door that should give it failed. Cost: O(door vertices). Deterministic.
    private static func drawnPane(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                                  upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
                                  states: LabyrinthStateUniforms) -> Mesh? {
        guard states.hasPane(part.index), states.closure[part.index] > 0,
              let coded = codedMesh(part, snapshot: snapshot, level: level) else { return nil }
        let source: Mesh
        if !LabyrinthPartCodes.doorIsOpen(part.records) {
            source = coded
        } else if let upper, let next = upper.parts.first(where: { (other: LabyrinthScenePart) -> Bool in
            other.kind == .door && other.index == part.index
        }), let after = codedMesh(next, snapshot: upper, level: level) {
            source = after
        } else {
            return nil
        }
        let code: Int = LabyrinthPartCodes.paneCode
        let triangles: [Int] = VertexCode.triangles(of: source, codes: code...code, scale: LabyrinthPartCodes.scale)
        guard !triangles.isEmpty else { return nil }
        return moved(compact(source, triangles: triangles), kind: .door, index: part.index, code: code, states: states)
    }

    /// `mesh`, whose vertices all have the code `code`, with every vertex where `LabyrinthShading.moved` draws it; nil
    /// when that draws none of them. At rest the mesh itself, sharing its vertices. Cost: O(vertices). Deterministic.
    private static func moved(_ mesh: Mesh, kind: LabyrinthPartKind, index: Int, code: Int,
                              states: LabyrinthStateUniforms) -> Mesh? {
        guard states.present.share != 0 else { return mesh }
        var result: Mesh = mesh
        for vertex in mesh.positions.indices {
            let p: Vec3 = mesh.positions[vertex]
            let n: Vec3 = mesh.normals[vertex]
            guard let place = LabyrinthShading.moved(kind: kind, index: index, code: code,
                                                     position: SIMD3<Double>(p.x, p.y, p.z),
                                                     normal: SIMD3<Double>(n.x, n.y, n.z), states: states)
            else { return nil }
            result.positions[vertex] = Vec3(place.position.x, place.position.y, place.position.z)
        }
        return result
    }

    /// Only `triangles` of `mesh` with only the vertices they use, in the order of their first use: a small copy that
    /// can be moved without copying its whole part. Cost: O(vertices + triangles). Deterministic.
    private static func compact(_ mesh: Mesh, triangles: [Int]) -> Mesh {
        var places: [UInt32?] = Array(repeating: nil, count: mesh.positions.count)
        var result: Mesh = mesh
        result.positions = []
        result.normals = []
        result.uvs = []
        result.indices = []
        result.indices.reserveCapacity(triangles.count * 3)
        for triangle in triangles {
            for corner in 0..<3 {
                let old: Int = Int(mesh.indices[triangle * 3 + corner])
                if let place = places[old] {
                    result.indices.append(place)
                    continue
                }
                let place: UInt32 = UInt32(result.positions.count)
                places[old] = place
                result.positions.append(mesh.positions[old])
                result.normals.append(mesh.normals[old])
                result.uvs.append(mesh.uvs[old])
                result.indices.append(place)
            }
        }
        return result
    }

    /// The box of the vertices that a triangle of `meshes` uses; nil without a triangle. Cost: O(triangles).
    /// Deterministic.
    private static func usedBox(_ meshes: [Mesh]) -> PickShape? {
        var low: Vec3?
        var high: Vec3 = Vec3(0, 0, 0)
        for mesh in meshes {
            for index in mesh.indices {
                let p: Vec3 = mesh.positions[Int(index)]
                guard let least = low else {
                    low = p
                    high = p
                    continue
                }
                low = Vec3(min(least.x, p.x), min(least.y, p.y), min(least.z, p.z))
                high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            }
        }
        guard let low else { return nil }
        return .box(min: low, max: high)
    }
}
