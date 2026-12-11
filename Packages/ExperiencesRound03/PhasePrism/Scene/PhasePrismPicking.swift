// PhasePrismPicking — feature R03-G08-06 T-R03G0806-011 (agent D) (FR-R03G0806-002, 003, 008; SC-R03G0806-002;
// clarifications 1, 2; research D1 … D3, D8 (lift M5); plan §Numeric stability, §Fail-closed paths; data-model.md
// §PrismControl / PrismPick; contract specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md
// §PhasePrismScene). The pickable parts of a Phase Prism scene, the touch query over them through the shared
// `ScenePicker.touchHit`, the ring, cage and facet splits, the twist ring of a phase dial and the shared flow's
// target of a pick:
//   - every scene part is a `.mesh(part.mesh)` pickable: chamber i → id i, source p → 100 + p, light p → 200 + p, the
//     rings part → 300, the cages part → 400, the frame → 500 (at most 1 + 24 + 3 + 3 + 1 + 1 = 33 pickables, within
//     the shared picker's 4,096);
//   - the nearest surface hit in depth wins; with no surface hit and the touch inside the viewport, the shared mesh
//     screen fallback takes the nearest chamber, source, rings or cages part within the touch radius (≥ 22 points);
//     the lights and the frame take no part in the fallback; a refused pick is a miss;
//   - a chamber hit is the phase dial `.chamber(i)`, a source hit the harmonic dial `.harmonic(packet: p)`;
//   - a rings hit is split into the target bead (packet, then bead order: the order of the snapshot's ring records)
//     whose centre `PhasePrismSceneCompiler.facetCentre(level, layer:, lane:, packet:)` is nearest the hit point; a
//     cages hit into the trap whose centre (x_l, y_k, 0) is nearest the hit point with its z set to 0 (the bars stand
//     round every packet); a light p hit into the lit facet of packet p (numerator above 0 in the snapshot's light
//     record, row-major) whose centre is nearest; all through the shared `SceneNearest.index(of:among:)` (ties to
//     the lower index). A mesh-fallback hit carries the fallback part's nearest point and splits the same way;
//   - the accessibility frames use `elementPickables(_:level:)`: per chamber its part (id i), per source its part
//     (100 + p), per ring the box of its band's coded vertices (1000 + r, code r + 1 at scale 32), per cage the box of
//     its bars' coded vertices (2000 + t, code t + 1 at scale 16). The snapshot's meshes are uncoded, so the codes come
//     from `PrismPartCodes.coded(_:snapshot:level:)` and the box of a code from the shared `VertexCode.bounds(of:codes:
//     scale:)` (lift M5). They are never handed to the picker (they overlap).
// The twist of a phase dial (research D3) is the shared `RingTwist` camera form about world −z, centred on the
// chamber's hub (`chamberCentre` + (0, 0, 0.16), z −0.64), radius 0.16 (the pointer's length): a finger moving
// clockwise round the hub as seen from the front gives a positive count, the next dial (pointers 0 … 3 point up,
// right, down, left). At the authored distance the circle is usually smaller on screen than the minimum extent and
// the camera form returns nil (screen +x travel). A harmonic dial never has a ring. The caller drops a ring near its
// projected centre with `RingTwist.usable(at:touchRadius:)`.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit, no GPU state.
import PhasePrismCore
import VisualCoreMath
import VisualCoreScenes

/// A control of the shared twist flow (data-model.md §PrismControl): a dial, a target ring, a trap cage, or one lit
/// facet of one packet's light (read, never selected).
///
/// Range: `dial(v)` with `.chamber(i)` 0 ..< chambers or `.harmonic(packet: p)` 0 ..< packets; `ring(r)` 0 ..< target
/// beads (packet, then bead order); `cage(t)` 0 ..< traps; `bead(packet:layer:lane:)` a lit facet of the level.
/// Cost: O(1). Deterministic.
public enum PrismControl: Sendable, Hashable {
    /// The phase dial of a chamber or the harmonic dial of a packet: a steppable dial twists, a locked dial answers
    /// instead; a tap selects and reads it.
    case dial(PrismVariable)
    /// Target ring `index` (packet, then bead order): a tap selects and reads it; a drag orbits.
    case ring(Int)
    /// Trap cage `index` (level order): a tap selects and reads it; a drag orbits.
    case cage(Int)
    /// The bead of packet `packet` on the facet (`layer`, `lane`): a tap reads it without selecting; a drag orbits.
    case bead(packet: Int, layer: Int, lane: Int)
}

/// What a touch picked in a Phase Prism scene (data-model.md §PrismPick).
///
/// Range: `control(_:)` a dial, ring or cage of the level; `bead(packet:layer:lane:)` a lit facet of one packet's
/// light; `frame` the lane guides; `none`. Cost: O(1). Deterministic.
public enum PrismPick: Sendable, Equatable {
    /// A chamber's phase dial, a packet's harmonic dial, a target ring or a trap cage.
    case control(PrismControl)
    /// The bead of packet `packet` on facet (`layer`, `lane`): a lit facet of that packet's light part.
    case bead(packet: Int, layer: Int, lane: Int)
    /// The frame (a lane guide).
    case frame
    /// Nothing within reach, a touch outside the viewport, an id the level does not have, or a refused pick.
    case none
}

/// The pickables of a Phase Prism scene, the touch query, the ring, cage and facet splits, the phase twist and the
/// flow targets (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum PhasePrismPicking {
    /// The id of source 0's part and of its accessibility element: 100 (source p is 100 + p). Range: fixed.
    /// Cost: O(1). Deterministic.
    public static let sourceBase: Int = 100
    /// The id of light 0's part: 200 (light p is 200 + p). Range: fixed. Cost: O(1). Deterministic.
    public static let lightBase: Int = 200
    /// The id of the one rings part: 300. Range: fixed. Cost: O(1). Deterministic.
    public static let ringsID: Int = 300
    /// The id of the one cages part: 400. Range: fixed. Cost: O(1). Deterministic.
    public static let cagesID: Int = 400
    /// The id of the frame part: 500 (never fallback-eligible). Range: fixed. Cost: O(1). Deterministic.
    public static let frameID: Int = 500
    /// The first ring element id: 1000 (ring r is 1000 + r). Range: fixed. Cost: O(1). Deterministic.
    public static let ringElementBase: Int = 1000
    /// The first cage element id: 2000 (cage t is 2000 + t). Range: fixed. Cost: O(1). Deterministic.
    public static let cageElementBase: Int = 2000
    /// The world axis a phase dial twists about: −z, so a clockwise finger seen from the front counts positive.
    static let twistAxis: Vec3 = Vec3(0, 0, -1)
    /// The width of each id block (chambers 0 … 99, sources 100 … 199, lights 200 … 299): an index that does not fit
    /// is left out.
    static let idBlock: Int = 100

    /// The part meshes of `snapshot` as `.mesh` pickables: chamber i → i, source p → 100 + p, light p → 200 + p,
    /// rings → 300, cages → 400, frame → 500, in the snapshot's part order. A chamber, source or light part whose
    /// index does not fit its id block (0 … 99) is left out.
    ///
    /// Range: any snapshot; at most 33 pickables for a valid level. Cost: O(parts); the meshes are shared, not copied.
    /// Deterministic.
    public static func pickables(_ snapshot: PrismSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let fits: Bool = part.index >= 0 && part.index < idBlock
            let id: Int?
            switch part.kind {
            case .frame: id = frameID
            case .chamber: id = fits ? part.index : nil
            case .source: id = fits ? sourceBase + part.index : nil
            case .light: id = fits ? lightBase + part.index : nil
            case .rings: id = ringsID
            case .cages: id = cagesID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }

    /// The pickables of the accessibility element frames (research D2; see the file header): per chamber i its part
    /// mesh (id i), per source p its part mesh (100 + p), per ring r the box of the rings part's vertices coded r + 1
    /// at scale 32 (1000 + r), per trap t the box of the cages part's vertices coded t + 1 at scale 16 (2000 + t). A
    /// rings or cages part that cannot be coded, and a code with no vertex (`MeshBounds.empty`), give no box (the
    /// element is then hidden). Never hand these to the picker (they overlap).
    ///
    /// Range: any snapshot of `level`; at most 24 + 3 + 24 + 12 pickables. Cost: O(Σ rings and cages vertices) for
    /// the codes plus the reference shapes of `PrismPartCodes`, and O(rings + traps) passes over those vertices.
    /// Deterministic.
    public static func elementPickables(_ snapshot: PrismSceneSnapshot, level: PhasePrismLevel) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            let fits: Bool = part.index >= 0 && part.index < idBlock
            switch part.kind {
            case .chamber:
                guard fits, part.index < level.chambers.count else { continue }
                out.append(Pickable(id: part.index, shape: .mesh(part.mesh)))
            case .source:
                guard fits, part.index < level.packets.count else { continue }
                out.append(Pickable(id: sourceBase + part.index, shape: .mesh(part.mesh)))
            case .rings:
                guard let coded = codedMesh(part, snapshot: snapshot, level: level) else { continue }
                for ring in 0..<ringCount(level) {
                    guard let box = codedBox(coded, code: ring + 1, scale: PrismPartCodes.ringScale) else { continue }
                    out.append(Pickable(id: ringElementBase + ring, shape: box))
                }
            case .cages:
                guard let coded = codedMesh(part, snapshot: snapshot, level: level) else { continue }
                for trap in level.traps.indices {
                    guard let box = codedBox(coded, code: trap + 1, scale: PrismPartCodes.cageScale) else { continue }
                    out.append(Pickable(id: cageElementBase + trap, shape: box))
                }
            case .frame, .light:
                continue
            }
        }
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera` (research D2).
    ///
    /// Uses the shared `ScenePicker.touchHit`: the radius raised to 22 (22 when not finite), the nearest surface hit in
    /// depth, a refused pick as a miss, then with the touch inside the viewport the mesh screen fallback over the
    /// chamber, source, rings and cages parts (ids 0 … 99, 100 … 199, 300 and 400). A chamber id names its phase
    /// dial; a source id its harmonic dial; the rings id the ring ``ring(nearest:level:)``; the cages id the trap
    /// ``cage(nearest:level:)``; a light id the facet ``facet(nearest:packet:snapshot:level:)`` of `snapshot`; the
    /// frame id `.frame`. Anything else, an index outside the level, a split that finds nothing and a miss are
    /// `.none`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test (≤ 33 pickables, once per
    /// touch-down); the fallback adds one projection per eligible vertex and O(triangles) 2-D tests; a split adds
    /// O(beads), O(traps) or O(facets). Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PhasePrismLevel, snapshot: PrismSceneSnapshot, touchRadius: Double) -> PrismPick {
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in
            (id >= 0 && id < lightBase) || id == ringsID || id == cagesID
        }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius, fallbackEligible: eligible) else {
            return .none
        }
        return classify(hit.id, point: hit.point, level: level, snapshot: snapshot)
    }

    /// The target ring (packet, then bead order) whose bead centre `facetCentre(level, layer:, lane:, packet:)` is
    /// nearest `point` (clarification 2; ties to the lower ring).
    ///
    /// Range: nil for a point that is not finite; otherwise 0 ..< target beads. Cost: O(beads). Deterministic.
    public static func ring(nearest point: Vec3, level: PhasePrismLevel) -> Int? {
        guard point.isFinite else { return nil }
        var centres: [Vec3] = []
        centres.reserveCapacity(ringCount(level))
        for packet in level.packets.indices {
            for bead in level.packets[packet].beads {
                centres.append(PhasePrismSceneCompiler.facetCentre(level, layer: bead.layer, lane: bead.lane,
                                                                   packet: packet))
            }
        }
        return SceneNearest.index(of: point, among: centres)
    }

    /// The trap whose facet centre (x_l, y_k, 0) is nearest `point` with its z set to 0 (clarification 2; the bars
    /// surround every packet; ties to the lower trap).
    ///
    /// Range: nil for a level without traps or a point that is not finite; otherwise 0 ..< traps. Cost: O(traps).
    /// Deterministic.
    public static func cage(nearest point: Vec3, level: PhasePrismLevel) -> Int? {
        guard point.isFinite else { return nil }
        var centres: [Vec3] = []
        centres.reserveCapacity(level.traps.count)
        for trap in level.traps {
            centres.append(Vec3(PhasePrismSceneCompiler.laneX(trap.lane, lanes: level.lanes),
                                PhasePrismSceneCompiler.rowY(trap.layer, layers: level.layers), 0))
        }
        return SceneNearest.index(of: Vec3(point.x, point.y, 0), among: centres)
    }

    /// The lit facet of packet `packet` in `snapshot` (numerator above 0 in its light record, row-major over layers
    /// 1 … L and lanes 0 … lanes − 1) whose centre `facetCentre(level, layer:, lane:, packet:)` is nearest `point`
    /// (clarification 2; ties to the lower facet index).
    ///
    /// Range: nil for a packet outside the level or the snapshot, a light record whose size is not layers × lanes, a
    /// light without a lit facet or a point that is not finite; otherwise a facet with layer 1 … L and lane
    /// 0 ..< lanes. Cost: O(layers · lanes). Deterministic.
    public static func facet(nearest point: Vec3, packet: Int, snapshot: PrismSceneSnapshot,
                             level: PhasePrismLevel) -> (layer: Int, lane: Int)? {
        guard point.isFinite, packet >= 0, packet < level.packets.count, packet < snapshot.lights.count else {
            return nil
        }
        let record: PrismLightRecord = snapshot.lights[packet]
        guard record.packet == packet, record.numerators.count == level.layers * level.lanes else { return nil }
        var facets: [(layer: Int, lane: Int)] = []
        var centres: [Vec3] = []
        for layer in stride(from: 1, through: level.layers, by: 1) {
            for lane in 0..<level.lanes {
                let index: Int = PrismPartCodes.facetIndex(layer: layer, lane: lane, lanes: level.lanes)
                guard record.numerators[index] > 0 else { continue }
                facets.append((layer, lane))
                centres.append(PhasePrismSceneCompiler.facetCentre(level, layer: layer, lane: lane, packet: packet))
            }
        }
        guard let nearest = SceneNearest.index(of: point, among: centres) else { return nil }
        return facets[nearest]
    }

    /// Research D3: the twist of chamber `chamber`'s phase dial as seen through `camera` in a `viewport` (w × h
    /// points), or nil.
    ///
    /// The shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` about (0, 0, −1), centred on the hub
    /// (`PhasePrismSceneCompiler.chamberCentre` + (0, 0, 0.16), z −0.64), radius 0.16 (the pointer's length). Nil (the
    /// caller then uses screen +x travel) for a chamber outside the level and in the shared initializer's cases: a
    /// viewport that is not finite and positive, a centre behind the camera, the dial seen edge-on or a circle smaller
    /// than `minimumExtent` on screen (the usual case at the authored distance). The caller applies
    /// `usable(at:touchRadius:)` for the touch-down point.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: five projections, O(1).
    /// Deterministic.
    public static func twist(chamber: Int, level: PhasePrismLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist? {
        guard chamber >= 0, chamber < level.chambers.count else { return nil }
        let centre: Vec3 = PhasePrismSceneCompiler.chamberCentre(level, chamber: level.chambers[chamber])
            + Vec3(0, 0, PhasePrismSceneCompiler.hubDepth)
        return RingTwist(centre: centre, axis: twistAxis, radius: PhasePrismSceneCompiler.pointerLength,
                         camera: camera, viewport: viewport, minimumExtent: minimumExtent)
    }

    /// The shared flow's target of `pick` at `setting` (research D1): a steppable dial (`PhasePrismCrystal.stepped(
    /// level, setting, variable:, direction: 1)` not nil) `.control(.dial(v), twist: nil, limit: 1)` (the interaction
    /// fills in the hub ring of ``twist(chamber:level:viewport:camera:minimumExtent:)``), a locked dial
    /// `.control(.dial(v), twist: nil, limit: 0)` (a tap selects it, a drag is blocked once and orbits), a ring, a
    /// cage and a bead `.selectable` (the interaction reads a bead without selecting), the frame `.blocker` and
    /// `.none` `.empty`. A dial, ring, cage or bead outside the level is `.empty`.
    ///
    /// Range: any pick and setting. Cost: O(1), plus one `stepped` for a dial and O(packets) for a ring.
    /// Deterministic.
    public static func target(_ pick: PrismPick, level: PhasePrismLevel,
                              setting: PrismSetting) -> TwistTarget<PrismControl> {
        switch pick {
        case .control(let control):
            switch control {
            case .dial(let variable):
                guard isDial(variable, level: level) else { return .empty }
                let limit: Int = isSteppable(variable, level: level, setting: setting) ? 1 : 0
                return .control(.dial(variable), twist: nil, limit: limit)
            case .ring(let ring):
                guard ring >= 0, ring < ringCount(level) else { return .empty }
                return .selectable(.ring(ring))
            case .cage(let trap):
                guard trap >= 0, trap < level.traps.count else { return .empty }
                return .selectable(.cage(trap))
            case .bead(let packet, let layer, let lane):
                guard isFacet(packet: packet, layer: layer, lane: lane, level: level) else { return .empty }
                return .selectable(.bead(packet: packet, layer: layer, lane: lane))
            }
        case .bead(let packet, let layer, let lane):
            guard isFacet(packet: packet, layer: layer, lane: lane, level: level) else { return .empty }
            return .selectable(.bead(packet: packet, layer: layer, lane: lane))
        case .frame:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Helpers

    /// The number of target rings of `level`: the sum of every packet's beads (1 … 24). Cost: O(packets).
    static func ringCount(_ level: PhasePrismLevel) -> Int {
        var count: Int = 0
        for packet in level.packets { count += packet.beads.count }
        return count
    }

    /// The packet and bead of ring `ring` (packet, then bead order), or nil outside 0 ..< ``ringCount(_:)``.
    /// Cost: O(packets). Deterministic.
    static func ringBead(_ ring: Int, level: PhasePrismLevel) -> (packet: Int, bead: PrismFacet)? {
        guard ring >= 0 else { return nil }
        var rest: Int = ring
        for packet in level.packets.indices {
            let beads: [PrismFacet] = level.packets[packet].beads
            if rest < beads.count { return (packet, beads[rest]) }
            rest -= beads.count
        }
        return nil
    }

    /// True when `variable` names a chamber or a packet of `level`. Cost: O(1).
    static func isDial(_ variable: PrismVariable, level: PhasePrismLevel) -> Bool {
        switch variable {
        case .chamber(let chamber): return chamber >= 0 && chamber < level.chambers.count
        case .harmonic(let packet): return packet >= 0 && packet < level.packets.count
        }
    }

    /// True when `variable` can step at `setting`: `PhasePrismCrystal.stepped(level, setting, variable:, direction:
    /// 1)` is not nil (an adjustable chamber or a packet with two or more allowed harmonics, on a board of the level).
    /// Cost: O(|allowed| + chambers + packets). Deterministic.
    static func isSteppable(_ variable: PrismVariable, level: PhasePrismLevel, setting: PrismSetting) -> Bool {
        PhasePrismCrystal.stepped(level, setting, variable: variable, direction: 1) != nil
    }

    /// True when `variable` is locked by the level itself: a fixed chamber or a packet with one allowed harmonic;
    /// false for an adjustable dial and for a dial outside the level. Cost: O(1).
    static func isLocked(_ variable: PrismVariable, level: PhasePrismLevel) -> Bool {
        switch variable {
        case .chamber(let chamber):
            guard chamber >= 0, chamber < level.chambers.count else { return false }
            return !level.chambers[chamber].adjustable
        case .harmonic(let packet):
            guard packet >= 0, packet < level.packets.count else { return false }
            return !level.packets[packet].isAdjustable
        }
    }

    /// True when (`packet`, `layer`, `lane`) is a facet of a packet of `level`. Cost: O(1).
    static func isFacet(packet: Int, layer: Int, lane: Int, level: PhasePrismLevel) -> Bool {
        packet >= 0 && packet < level.packets.count && layer >= 1 && layer <= level.layers && lane >= 0
            && lane < level.lanes
    }

    /// The pick named by pickable id `id` with its world point within `level` and `snapshot` (the file header).
    /// Cost: O(1), plus the split of a rings, cages or light hit. Deterministic.
    static func classify(_ id: Int, point: Vec3, level: PhasePrismLevel, snapshot: PrismSceneSnapshot) -> PrismPick {
        switch id {
        case 0..<sourceBase:
            guard id < level.chambers.count else { return .none }
            return .control(.dial(.chamber(id)))
        case sourceBase..<lightBase:
            let packet: Int = id - sourceBase
            guard packet < level.packets.count else { return .none }
            return .control(.dial(.harmonic(packet: packet)))
        case lightBase..<ringsID:
            let packet: Int = id - lightBase
            guard let facet = facet(nearest: point, packet: packet, snapshot: snapshot, level: level) else {
                return .none
            }
            return .bead(packet: packet, layer: facet.layer, lane: facet.lane)
        case ringsID:
            guard let ring = ring(nearest: point, level: level) else { return .none }
            return .control(.ring(ring))
        case cagesID:
            guard let trap = cage(nearest: point, level: level) else { return .none }
            return .control(.cage(trap))
        case frameID:
            return .frame
        default:
            return .none
        }
    }

    /// The coded copy of `part` (`PrismPartCodes.coded`), or nil for the frame, an uncodable part or a refused
    /// coding. Cost: O(part vertices). Deterministic.
    static func codedMesh(_ part: PrismScenePart, snapshot: PrismSceneSnapshot, level: PhasePrismLevel) -> Mesh? {
        do throws(PrismLookError) {
            return try PrismPartCodes.coded(part, snapshot: snapshot, level: level)
        } catch {
            return nil
        }
    }

    /// The `.box` pick shape of the vertices of `mesh`'s triangles coded `code` at `scale` (the shared
    /// `VertexCode.bounds(of:codes:scale:)`, lift M5), or nil when no triangle carries the code. Cost: O(triangles).
    static func codedBox(_ mesh: Mesh, code: Int, scale: Int) -> PickShape? {
        switch VertexCode.bounds(of: mesh, codes: code...code, scale: scale) {
        case .empty:
            return nil
        case .box(let low, let high):
            return .box(min: low, max: high)
        }
    }
}
