// PhaseGardenPicking — feature R03-G21-06 T-R03G2106-008 (agent A) (FR-R03G2106-002; SC-R03G2106-002; spec §Edge Cases;
// research D9; data-model.md §Pick ids; contract
// specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md §PhaseGardenScene). The pickable pieces of a
// drawn Phase Garden, the touch query over them through the shared `ScenePicker` and the meaning of a hit for the
// shared twist flow:
//   | piece                                   | id               | names           | a tap   | a drag |
//   | sector s, badge s, mark s of the dial   | 100, 108, 116 + s| slot s          | selects | orbits |
//   | flower k, where it is drawn             | 200 + k          | flower k        | selects | orbits |
//   | the pointer, where it is drawn          | 300              | the nearest slot| selects | orbits |
//   | the cursor ring, where it is drawn      | 301              | time            | goes to | scrubs |
//   | the flat, undrawn field under the trails| 302              | time            | goes to | scrubs |
//   | a dial, trail or cursor without codes   | 303              | a blocker       | nothing | orbits |
//   | bead of flower k at tick t              | 1000 + 128 k + t | bead (k, t)     | selects | scrubs |
//   - bed, links with their nudge beads and the verdict give no pickable, so they never hide what lies behind them;
//   - the dial gets pick codes from its vertex runs (`BloomPartCodes.runs`): its look codes name a mark only as free or
//     locked, here the slot counts. A trail gets the tick of each vertex (`BloomPartCodes.beadTick(x:z:)`). The shared
//     `Pickable.coded` cuts both; a cut piece shares the vertices of its part;
//   - flowers, ring and pointer are moved with `BloomShading.moved` at the drawn present, so a tap during a step meets
//     them where they are seen. As in the drawing, the corolla comes from the upper snapshot when the lower one has
//     none, and a flower whose codes failed in either is whole and unmoved. A closed corolla is not there;
//   - the nearest surface hit in depth wins. Without one, the nearest piece within the touch radius does, but never the
//     field or the ring (a drag that starts beside them must orbit) and never the blocker.
// Pure, deterministic `Double` arithmetic; no clock, no random source, no UIKit, no GPU state.
import Foundation
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource

/// A part of the picture a touch can name.
///
/// Range: slot s < L, flower k < n and tick 0 … H of the level. Cost: O(1). Deterministic.
public enum BloomControl: Sendable, Hashable {
    /// A slot of the loop: its sector, badge or mark, or the pointer that stands for it.
    case slot(Int)
    /// A flower, and one bead of a flower's trail.
    case flower(Int), bead(flower: Int, tick: Int)
    /// The trail field with the cursor ring.
    case time
}

/// What a touch-down hit: a control with the world point, a part without a name, or nothing.
///
/// Range: controls of the level only. Cost: O(1). Deterministic.
public enum BloomPick: Sendable, Equatable {
    /// A named part and the world point met on it (the nearest point of the part for a near miss).
    case control(BloomControl, point: Vec3)
    /// A part without a name: a tap does nothing, a drag orbits.
    case blocker
    /// Nothing.
    case none
}

/// The pickables of a drawn picture and the meaning of a hit.
///
/// Range: see each member. Cost: at most one pass over a part's triangles per piece. Deterministic: equal inputs give
/// equal results; nothing here keeps state or reads a clock, a random source or the GPU.
public enum PhaseGardenPicking {
    /// Id of sector 0; sector s is 100 + s, badge s 108 + s and mark s 116 + s. Range: 100 … 123 used. Cost: O(1).
    /// Deterministic.
    public static let dialBase: Int = 100
    /// Id of flower 0; flower k is 200 + k. Range: 200 … 203 used. Cost: O(1). Deterministic.
    public static let flowerBase: Int = 200
    /// Id of the pointer. Range: 300. Cost: O(1). Deterministic.
    public static let pointerID: Int = 300
    /// Id of the cursor ring. Range: 301. Cost: O(1). Deterministic.
    public static let ringID: Int = 301
    /// Id of the trail field. Range: 302. Cost: O(1). Deterministic.
    public static let fieldID: Int = 302
    /// Id of the parts without names. Range: 303. Cost: O(1). Deterministic.
    public static let blockerID: Int = 303
    /// Id of the bead of flower 0 at tick 0; flower k at tick t is 1000 + 128 k + t. Range: 1000 … 1504 used. Cost:
    /// O(1). Deterministic.
    public static let beadBase: Int = 1000
    /// The ids of one block of the dial, 8: the longest loop of the rules.
    static let slotStride: Int = 8
    /// The blocks of the dial, 3: sectors, badges, marks.
    static let dialBlocks: Int = 3
    /// The bead ids of one flower and the code scale of a trail, 128: more than the 121 ticks of the longest horizon.
    static let beadStride: Int = 128
    /// The inner radius of the trail field, 2.20: 0.20 inside the bead of tick 0.
    static let fieldInner: Double = PhaseGardenSceneCompiler.trailStart - fieldMargin
    /// What the field reaches beyond the first and the last tick, 0.20.
    static let fieldMargin: Double = 0.20

    /// The pickables of `snapshot` in id order, flowers and cursor where they are drawn at the state's present (with
    /// its upper snapshot during a step). A snapshot of another level gives none: the controller blocks by itself.
    ///
    /// Range: at most 24 pieces of the dial, 4 flowers, pointer, ring, field, one blocker and 484 beads; ids unique. A
    /// dial, trail or cursor whose codes failed joins the blocker. A present of another tick, or a share without an
    /// upper snapshot of the same step, counts as rest. The play is not read. Cost: O(vertices), one pass over a coded
    /// part's triangles per piece and one level fingerprint. Deterministic.
    public static func pickables(_ snapshot: BloomSceneSnapshot, level: PhaseGardenLevel,
                                 state: BloomInputState) -> [Pickable] {
        guard snapshot.fingerprint == level.fingerprint else { return [] }
        let upper: BloomSceneSnapshot? = stepEnd(snapshot, state: state)
        let states: BloomStateUniforms = drawnStates(snapshot, upper: upper, level: level, present: state.present)
        var dial: [Pickable] = []
        var flowers: [Pickable] = []
        var cursor: [Pickable] = []
        var beads: [Pickable] = []
        var blocked: [Mesh] = []
        for part in snapshot.parts {
            switch part.kind {
            case .loop:
                if let mesh = codedDial(part, snapshot: snapshot, level: level) {
                    dial = Pickable.coded(mesh, count: slotStride * dialBlocks, scale: BloomPartCodes.scale,
                                          firstID: dialBase)
                } else {
                    blocked.append(part.mesh)
                }
            case .flower:
                guard isFlower(part.index, level: level) else { continue }
                let mesh: Mesh = drawnFlower(part, snapshot: snapshot, upper: upper, level: level, states: states)
                flowers.append(Pickable(id: flowerBase + part.index, shape: .mesh(mesh)))
            case .cursor:
                if let mesh = drawnCursor(part, snapshot: snapshot, level: level, states: states) {
                    let scale: Int = BloomPartCodes.scale
                    if let shape = PickShape.codedMesh(mesh, codes: 1...1, scale: scale) {
                        cursor.append(Pickable(id: pointerID, shape: shape))
                    }
                    if let shape = PickShape.codedMesh(mesh, codes: 0...0, scale: scale) {
                        cursor.append(Pickable(id: ringID, shape: shape))
                    }
                } else {
                    blocked.append(part.mesh)
                }
            case .trail:
                guard isFlower(part.index, level: level) else { continue }
                if let mesh = codedTrail(part.mesh, level: level) {
                    beads += Pickable.coded(mesh, count: level.horizon + 1, scale: beadStride,
                                            firstID: beadBase + beadStride * part.index)
                } else {
                    blocked.append(part.mesh)
                }
            case .ground, .pollen, .verdict:
                continue
            }
        }
        var under: [Pickable] = []
        if let field = trailField(level) { under.append(Pickable(id: fieldID, shape: .mesh(field))) }
        if let block = Mesh.mergedOrFirst(blocked) { under.append(Pickable(id: blockerID, shape: .mesh(block))) }
        return dial + flowers + cursor + under + beads
    }

    /// The accessibility frames: the box of each flower where it is drawn (id k), the dial
    /// (`PhaseGardenInputMap.loopElementID`) and the trail field (`PhaseGardenInputMap.timeElementID`): the ids of
    /// `PhaseGardenInputMap.controls`. For frames only, never for a pick.
    ///
    /// A flower's box holds only vertices that a drawn triangle uses, so a closed corolla does not widen it.
    ///
    /// Range: at most 6 entries; none for a snapshot of another level. Cost: O(flower vertices) and one level
    /// fingerprint. Deterministic.
    public static func elementPickables(_ snapshot: BloomSceneSnapshot, level: PhaseGardenLevel,
                                        state: BloomInputState) -> [Pickable] {
        guard snapshot.fingerprint == level.fingerprint else { return [] }
        let upper: BloomSceneSnapshot? = stepEnd(snapshot, state: state)
        let states: BloomStateUniforms = drawnStates(snapshot, upper: upper, level: level, present: state.present)
        var out: [Pickable] = []
        for part in snapshot.parts where part.kind == .flower && isFlower(part.index, level: level) {
            let mesh: Mesh = drawnFlower(part, snapshot: snapshot, upper: upper, level: level, states: states)
            guard let shape = usedBox(mesh) else { continue }
            out.append(Pickable(id: part.index, shape: shape))
        }
        for part in snapshot.parts where part.kind == .loop {
            out.append(Pickable(id: PhaseGardenInputMap.loopElementID, shape: .mesh(part.mesh)))
        }
        if let field = trailField(level) {
            out.append(Pickable(id: PhaseGardenInputMap.timeElementID, shape: .mesh(field)))
        }
        return out
    }

    /// The part under `touch`: the surface hit nearest in depth, else the nearest piece within `touchRadius` points on
    /// the screen, where field, ring and blocker never win. The pointer is the slot nearest to it as drawn.
    ///
    /// `pickables` is ``pickables(_:level:state:)`` of what is drawn, for the same `state`. A query the picker refuses
    /// and an id the level has no part for are `.none`.
    ///
    /// Range: any input; a radius below 22 points or not finite counts as 22. Cost: one pick over at most 516
    /// pickables; a miss adds one projection per vertex of every named piece. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PhaseGardenLevel, state: BloomInputState, touchRadius: Double) -> BloomPick {
        let isNearMiss: (Int) -> Bool = { (id: Int) -> Bool in id != fieldID && id != ringID && id != blockerID }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius, fallbackEligible: isNearMiss) else {
            return .none
        }
        if hit.id == blockerID { return .blocker }
        guard let control = control(of: hit.id, level: level, state: state) else { return .none }
        return .control(control, point: hit.point)
    }

    /// The shared flow's target of a pick: field, ring and beads scrub over at most H ticks each way along screen +x,
    /// slots and flowers are only selected, a blocker blocks and nothing is empty space.
    ///
    /// Range: any pick. Cost: O(1). Deterministic.
    public static func target(_ pick: BloomPick, level: PhaseGardenLevel) -> TwistTarget<BloomControl> {
        switch pick {
        case .control(let control, _):
            return scrubs(control) ? .control(control, twist: nil, limit: level.horizon) : .selectable(control)
        case .blocker:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Meaning of an id

    /// Whether a drag from `control` scrubs: the time and the beads. Cost: O(1). Deterministic.
    static func scrubs(_ control: BloomControl) -> Bool {
        switch control {
        case .bead, .time: return true
        case .slot, .flower: return false
        }
    }

    /// Whether `level` has flower `index` (and its id fits the blocks). Cost: O(1). Deterministic.
    static func isFlower(_ index: Int, level: PhaseGardenLevel) -> Bool {
        index >= 0 && index < min(level.flowerCount, PhaseGardenLevel.maxFlowers)
    }

    /// Whether `level` has slot `index` (and its id fits the blocks). Cost: O(1). Deterministic.
    static func isSlot(_ index: Int, level: PhaseGardenLevel) -> Bool {
        index >= 0 && index < min(level.loop, slotStride)
    }

    /// Whether `control` is a part of `level`. Cost: O(1). Deterministic.
    static func contains(_ control: BloomControl, level: PhaseGardenLevel) -> Bool {
        switch control {
        case .slot(let slot): return isSlot(slot, level: level)
        case .flower(let flower): return isFlower(flower, level: level)
        case .bead(let flower, let tick): return isFlower(flower, level: level) && tick >= 0 && tick <= level.horizon
        case .time: return true
        }
    }

    /// The control of pickable `id`; nil for the blocker and an id `level` has no part for. Cost: O(1). Deterministic.
    static func control(of id: Int, level: PhaseGardenLevel, state: BloomInputState) -> BloomControl? {
        let most: Int = PhaseGardenLevel.maxFlowers
        let found: BloomControl
        switch id {
        case dialBase..<(dialBase + slotStride * dialBlocks):
            found = .slot((id - dialBase) % slotStride)
        case flowerBase..<(flowerBase + most):
            found = .flower(id - flowerBase)
        case pointerID:
            found = .slot(pointerSlot(level: level, state: state))
        case ringID, fieldID:
            found = .time
        case beadBase..<(beadBase + beadStride * most):
            let offset: Int = id - beadBase
            found = .bead(flower: offset / beadStride, tick: offset % beadStride)
        default:
            return nil
        }
        return contains(found, level: level) ? found : nil
    }

    /// The slot nearest to the drawn pointer: it runs from the centre of slot a mod L to the next one with the share of
    /// the step, and rests without an upper snapshot of the tick after a. Cost: one sine and one cosine. Deterministic.
    static func pointerSlot(level: PhaseGardenLevel, state: BloomInputState) -> Int {
        let present: BloomPresent = state.present
        let steps: Bool = state.upper.map { (upper: BloomSceneSnapshot) -> Bool in
            upper.tick - 1 == present.tick
        } ?? false
        let place: Double = Double(present.tick % level.loop) + (steps ? present.share : 0)
        let angle: Double = 2 * Double.pi * place / Double(level.loop)
        let reach: Double = PhaseGardenSceneCompiler.pointerReach
        return BloomShading.markSlot(x: reach * sin(angle), z: -reach * cos(angle), loop: level.loop)
    }

    // MARK: - Drawn meshes

    /// The upper snapshot of the step that `state` shows over `snapshot`; nil at rest and for one that does not join
    /// it. Cost: O(loop). Deterministic.
    static func stepEnd(_ snapshot: BloomSceneSnapshot, state: BloomInputState) -> BloomSceneSnapshot? {
        guard let upper = state.upper, state.present.share != 0, state.present.tick == snapshot.tick,
              BloomPartCodes.joins(snapshot, upper) else { return nil }
        return upper
    }

    /// The states the picture is drawn with. Only the split of a step into growth and opening comes from the look, so
    /// the standard look of the snapshot's tier is taken. Cost: O(records). Deterministic.
    private static func drawnStates(_ snapshot: BloomSceneSnapshot, upper: BloomSceneSnapshot?,
                                    level: PhaseGardenLevel, present: BloomPresent) -> BloomStateUniforms {
        let looks: [BloomLook] = BloomLookTable.standard.looks
        let look: BloomLook = looks[min(max(snapshot.tier, 0), looks.count - 1)]
        return BloomStateUniforms(lower: snapshot, upper: upper, level: level, present: present, look: look)
    }

    /// The coded copy of `part`, nil when its codes failed. Cost: O(part vertices). Deterministic.
    private static func codedMesh(_ part: BloomScenePart, snapshot: BloomSceneSnapshot,
                                  level: PhaseGardenLevel) -> Mesh? {
        do {
            return try BloomPartCodes.coded(part, snapshot: snapshot, level: level)
        } catch {
            return nil
        }
    }

    /// The dial with the pick codes sector s, badge 8 + s, mark 16 + s: the look's runs, where only the marks, which
    /// follow in slot order, need a code of their own. Nil when the runs do not fit. Cost: O(part vertices).
    /// Deterministic.
    private static func codedDial(_ part: BloomScenePart, snapshot: BloomSceneSnapshot,
                                  level: PhaseGardenLevel) -> Mesh? {
        let firstMark: Int = 2 * slotStride
        do {
            guard let runs = try BloomPartCodes.runs(part, snapshot: snapshot, level: level) else { return nil }
            var own: [VertexCodeRun] = []
            var marks: Int = 0
            for run in runs {
                guard run.code >= firstMark else {
                    own.append(run)
                    continue
                }
                own.append(VertexCodeRun(count: run.count, code: firstMark + marks))
                marks += 1
            }
            return try VertexCode.coded(part.mesh, runs: own, scale: BloomPartCodes.scale)
        } catch {
            return nil
        }
    }

    /// The trail `mesh` with the tick of each vertex as its code, run by run; nil when a vertex lies at no tick of the
    /// level. A bead reaches at most 0.16 from its tick and two ticks lie 0.40 apart, so a bead has one tick. Cost:
    /// O(vertices). Deterministic.
    private static func codedTrail(_ mesh: Mesh, level: PhaseGardenLevel) -> Mesh? {
        let last: Int = min(level.horizon, beadStride - 1)
        var runs: [VertexCodeRun] = []
        var code: Int = 0
        var count: Int = 0
        for position in mesh.positions {
            let tick: Int = BloomPartCodes.beadTick(x: position.x, z: position.z)
            guard tick >= 0, tick <= last else { return nil }
            if tick != code, count > 0 {
                runs.append(VertexCodeRun(count: count, code: code))
                count = 0
            }
            code = tick
            count += 1
        }
        if count > 0 { runs.append(VertexCodeRun(count: count, code: code)) }
        do {
            return try VertexCode.coded(mesh, runs: runs, scale: beadStride)
        } catch {
            return nil
        }
    }

    /// The cursor part, coded and moved: ring code 0, pointer code 1; nil when its codes failed. Cost: O(part
    /// vertices). Deterministic.
    private static func drawnCursor(_ part: BloomScenePart, snapshot: BloomSceneSnapshot, level: PhaseGardenLevel,
                                    states: BloomStateUniforms) -> Mesh? {
        guard let coded = codedMesh(part, snapshot: snapshot, level: level) else { return nil }
        return moved(coded, index: 0, states: states, kind: { (_: Int) -> BloomDrawKind in .cursor })
    }

    /// Flower `part` as it is drawn: stem, tag, pips and petals moved to the present, and the corolla while it is open,
    /// taken from `upper` when `snapshot` has none. The compiled mesh, unmoved, when the codes of either failed. Cost:
    /// O(part vertices). Deterministic.
    private static func drawnFlower(_ part: BloomScenePart, snapshot: BloomSceneSnapshot, upper: BloomSceneSnapshot?,
                                    level: PhaseGardenLevel, states: BloomStateUniforms) -> Mesh {
        guard let coded = codedMesh(part, snapshot: snapshot, level: level) else { return part.mesh }
        var next: Mesh?
        if let upper, let after = upper.parts.first(where: { (other: BloomScenePart) -> Bool in
            other.kind == .flower && other.index == part.index
        }) {
            guard let mesh = codedMesh(after, snapshot: upper, level: level) else { return part.mesh }
            next = mesh
        }
        let crown: Int = BloomPartCodes.corollaCode
        let scale: Int = BloomPartCodes.scale
        let body: [Int] = VertexCode.triangles(of: coded, codes: 0...(crown - 1), scale: scale)
            + VertexCode.triangles(of: coded, codes: (crown + 1)...(scale - 1), scale: scale)
        var pieces: [Mesh] = [coded.subMesh(triangles: body)]
        if states.corollas[part.index] > 0 {
            for source in [coded, next].compactMap({ $0 }) where pieces.count == 1 {
                let ring: [Int] = VertexCode.triangles(of: source, codes: crown...crown, scale: scale)
                if !ring.isEmpty { pieces.append(source.subMesh(triangles: ring)) }
            }
        }
        let drawn: [Mesh] = pieces.map { (piece: Mesh) -> Mesh in
            moved(piece, index: part.index, states: states, kind: flowerKind)
        }
        return Mesh.mergedOrFirst(drawn) ?? part.mesh
    }

    /// The drawn kind of a flower's vertex by its code, as `BloomPartCodes.split` parts them. Cost: O(1).
    private static func flowerKind(_ code: Int) -> BloomDrawKind {
        if code == BloomPartCodes.corollaCode { return .corolla }
        return code >= BloomPartCodes.firstPetal && code < BloomPartCodes.firstPip ? .petals : .plant
    }

    /// `coded` with every vertex where `BloomShading.moved` draws it; `kind` names the drawn kind of a code. At rest
    /// the vertices stay as compiled. Cost: O(vertices). Deterministic.
    private static func moved(_ coded: Mesh, index: Int, states: BloomStateUniforms,
                              kind: (Int) -> BloomDrawKind) -> Mesh {
        guard states.present.share != 0 else { return coded }
        var mesh: Mesh = coded
        for vertex in coded.positions.indices {
            let p: Vec3 = coded.positions[vertex]
            let n: Vec3 = coded.normals[vertex]
            let code: Int = VertexCode.code(uvx: coded.uvs[vertex].x, scale: BloomPartCodes.scale)
            let place: (position: SIMD3<Double>, normal: SIMD3<Double>) = BloomShading.moved(
                kind: kind(code), index: index, code: code, position: SIMD3<Double>(p.x, p.y, p.z),
                normal: SIMD3<Double>(n.x, n.y, n.z), states: states)
            mesh.positions[vertex] = Vec3(place.position.x, place.position.y, place.position.z)
        }
        return mesh
    }

    /// The box of the vertices that a triangle of `mesh` uses; nil without a triangle. Cost: O(triangles).
    /// Deterministic.
    private static func usedBox(_ mesh: Mesh) -> PickShape? {
        guard let first = mesh.indices.first else { return nil }
        var low: Vec3 = mesh.positions[Int(first)]
        var high: Vec3 = low
        for index in mesh.indices {
            let p: Vec3 = mesh.positions[Int(index)]
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
        return .box(min: low, max: high)
    }

    /// The trail field: the flat top of a `Mesh.band` on the bed (y 0.10), from radius 2.20 to 0.20 beyond the last
    /// tick, with the bed's 48 segments. Nil only for a horizon the rules refuse. Cost: O(1). Deterministic.
    static func trailField(_ level: PhaseGardenLevel) -> Mesh? {
        let top: Double = PhaseGardenSceneCompiler.bedTop
        let outer: Double = PhaseGardenSceneCompiler.tickRadius(level.horizon) + fieldMargin
        do {
            let band: Mesh = try Mesh.band(inner: fieldInner, outer: outer, bottom: 0, top: top,
                                           segments: PhaseGardenSceneCompiler.bedSegments)
            var upward: [Int] = []
            for triangle in 0..<band.triangleCount {
                var isTop: Bool = true
                for corner in 0..<3 where band.positions[Int(band.indices[triangle * 3 + corner])].y != top {
                    isTop = false
                }
                if isTop { upward.append(triangle) }
            }
            var field: Mesh = band.subMesh(triangles: upward)
            for vertex in field.positions.indices { field.positions[vertex].y = top }
            return field
        } catch {
            return nil
        }
    }
}
