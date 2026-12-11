// BesselFountainPicking — feature R03-G07-06 T-R03G0706-011 (agent D) (FR-R03G0706-002, 003, 008; SC-R03G0706-002;
// clarifications 1, 3; research D1 … D3, D8 (lifts L1, L2, L9); plan §Numeric stability; analysis A1; data-model.md
// §FountainControl / FountainPick; contract specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md
// §BesselFountainScene). The pickable parts of a Bessel Fountain scene, the touch query over them through the shared
// `ScenePicker.touchHit`, the dial, crown, slab and ring splits, the twist ring of a mode dial and the shared flow's
// target of a pick:
//   - every scene part is a `.mesh(part.mesh)` pickable: emitter s → id s, crowns → 100, lids → 200, the fountain
//     (water) → 300, the pump → 400, the basin (rim) → 500 (at most 1 + 1 + 1 + 1 + 4 + 1 = 9 pickables, within the
//     shared picker's 4,096);
//   - the nearest surface hit in depth wins; with no surface hit and the touch inside the viewport, the shared mesh
//     screen fallback takes the nearest emitter, crowns or lids part within the touch radius (≥ 22 points); the
//     water, the pump and the rim take no part in the fallback; a refused pick is a miss;
//   - an emitter hit is split into its dials by the hit point's world height (lift L1, `SceneHitSplit`): below
//     b + 0.12 (b = `BesselFountainSceneCompiler.plinthHeight(kind)`: the plinth and the mode-bead ring) the mode
//     dial, at or above it (the lock, the column and the level beads) the level dial; a fallback hit the mode dial;
//   - a crowns hit is split into the crown whose ring radius 0.25 k is nearest the hit point's distance r = √(x² + z²)
//     from the basin's axis, a lids hit into the slab of `BesselFountainSceneCompiler.lidSlabs` whose radial span
//     [0.25 first − 0.125, 0.25 last + 0.125] holds r (else the nearest span), a water hit into the ring nearest r
//     (lift L2, `SceneNearest`; ties to the lower index);
//   - the accessibility frames use `elementPickables(_:level:)`: per emitter two boxes split at b + 0.12 (mode
//     1000 + 2s: the stand below the split and the mode beads; level 1001 + 2s: the stand from the split up and the
//     level beads; a fixed slot one box 1000 + 2s over its whole emitter), per crown the box of its sleeve (2000 + c),
//     per slab the box of its band (3000 + l), and the pump part (400). The snapshot's meshes are uncoded, so the
//     codes come from `FountainPartCodes.coded(_:level:setting:detail:)` (crowns at scale 32, emitters and lids at
//     16; analysis A1) and the triangles of a code range from `VertexCode.triangles(of:codes:scale:)` (lift L9). They
//     are never handed to the picker.
// The twist of a mode dial (research D3) is the shared `RingTwist` camera form about world −y, centred on the
// emitter's axis at the mode beads' height (`slotCentre(s)` + (0, b + 0.06, 0)), radius 0.24 (the mode-bead circle):
// a finger moving clockwise round the emitter as seen from above gives a positive count, the next mode (mode beads are
// laid clockwise from north). At the authored distance the ring is usually smaller on screen than the minimum extent
// and the camera form returns nil (screen +x travel). The level dial never has a ring. The caller drops a ring near its
// projected centre with `RingTwist.usable(at:touchRadius:)`.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M5): the crown and slab element boxes are the shared
// `VertexCode.bounds(of:codes:scale:)` (the same finite-only fold over the same corners in the same order as
// `codedPoints` + `box`); the dial boxes keep `codedPoints` and `box`, since they filter the stand's points by height
// and join several code ranges before the fold.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit, no GPU state.
import BesselFountainCore
import VisualCoreMath
import VisualCoreScenes

/// What a touch picked in a Bessel Fountain scene (data-model.md §FountainPick).
///
/// Range: `dial(slot:dial:)` with the slot of the level, `crown(c)` with c a crown of the level, `slab(l)` with l a
/// slab of `BesselFountainSceneCompiler.lidSlabs`, `water(ring:)` with ring 0 … R, `pump`, `rim` or `none`. Cost:
/// O(1). Deterministic.
public enum FountainPick: Sendable, Equatable {
    /// Dial `dial` of the emitter of slot `slot`, split by the hit height.
    case dial(slot: Int, dial: FountainDial)
    /// Crown `index` (level order): the crown nearest the hit on the merged crowns part.
    case crown(Int)
    /// Slab `index` of the merged lids part (`lidSlabs` order).
    case slab(Int)
    /// The fountain sheet at its ring `ring` (0 … R).
    case water(ring: Int)
    /// The pump gauge.
    case pump
    /// The basin's rim hoop.
    case rim
    /// Nothing within reach, a touch outside the viewport, an id the level does not have, or a refused pick.
    case none
}

/// The control of the shared twist flow (data-model.md §FountainControl): a dial, a crown, a slab, a water ring or the
/// pump.
///
/// Range: `dial(slot:dial:)` 0 ..< slots, `crown(c)` 0 ..< crowns, `slab(l)` 0 ..< slabs, `water(ring:)` 0 … R.
/// Cost: O(1). Deterministic.
public enum FountainControl: Sendable, Hashable {
    /// Dial `dial` of slot `slot`: a steppable dial twists, a locked dial answers instead; a tap selects it.
    case dial(slot: Int, dial: FountainDial)
    /// Crown `index`: a tap selects and reads it; a drag orbits.
    case crown(Int)
    /// Slab `index`: a tap selects and reads it; a drag orbits.
    case slab(Int)
    /// Ring `ring` of the water: a tap reads it without selecting; a drag orbits.
    case water(ring: Int)
    /// The pump: a tap reads it without selecting; a drag orbits.
    case pump
}

/// The pickables of a Bessel Fountain scene, the touch query, the dial, crown, slab and ring splits, the mode twist
/// and the flow targets (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum BesselFountainPicking {
    /// The id of the one crowns part: 100. Range: fixed. Cost: O(1). Deterministic.
    public static let crownsID: Int = 100
    /// The id of the one lids part: 200. Range: fixed. Cost: O(1). Deterministic.
    public static let lidsID: Int = 200
    /// The id of the fountain (water) part: 300. Range: fixed. Cost: O(1). Deterministic.
    public static let waterID: Int = 300
    /// The id of the pump part and of the pump's accessibility element: 400. Range: fixed. Cost: O(1). Deterministic.
    public static let pumpID: Int = 400
    /// The id of the basin (rim) part: 500. Range: fixed. Cost: O(1). Deterministic.
    public static let rimID: Int = 500
    /// The dial split above the plinth top: 0.12 world units (the mode beads span b … b + 0.12). Range: fixed.
    /// Cost: O(1). Deterministic.
    public static let dialSplit: Double = 0.12
    /// The first dial element id: 1000 (slot s's mode dial is 1000 + 2s, its level dial 1001 + 2s). Range: fixed.
    /// Cost: O(1). Deterministic.
    public static let dialElementBase: Int = 1000
    /// The first crown element id: 2000 (crown c is 2000 + c). Range: fixed. Cost: O(1). Deterministic.
    public static let crownElementBase: Int = 2000
    /// The first slab element id: 3000 (slab l is 3000 + l). Range: fixed. Cost: O(1). Deterministic.
    public static let slabElementBase: Int = 3000
    /// The world axis a mode dial twists about: −y, so a clockwise finger seen from above counts positive.
    static let twistAxis: Vec3 = Vec3(0, -1, 0)
    /// The half pitch a slab's radial span reaches beyond its first and last ring (research D2): 0.125.
    static let slabSpanMargin: Double = 0.125
    /// The emitter ids end below this: an emitter part whose index does not fit is left out.
    static let emitterIDLimit: Int = 100

    /// The part meshes of `snapshot` as `.mesh` pickables: emitter s → s, crowns → 100, lids → 200, fountain → 300,
    /// pump → 400, basin → 500, in the snapshot's part order. An emitter part whose index does not fit its id block
    /// (0 … 99) is left out.
    ///
    /// Range: any snapshot; at most 9 pickables for a valid level. Cost: O(parts); the meshes are shared, not copied.
    /// Deterministic.
    public static func pickables(_ snapshot: FountainSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let id: Int?
            switch part.kind {
            case .emitter: id = part.index >= 0 && part.index < emitterIDLimit ? part.index : nil
            case .crowns: id = crownsID
            case .lids: id = lidsID
            case .fountain: id = waterID
            case .pump: id = pumpID
            case .basin: id = rimID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }

    /// The pickables of the accessibility element frames (research D2, analysis A1; see the file header): per
    /// emitter of a non-fixed slot two boxes split at b + 0.12 (mode 1000 + 2s, level 1001 + 2s), per fixed slot one
    /// box 1000 + 2s over its emitter, per crown c the box of its coded sleeve (2000 + c), per slab l the box of its
    /// coded band (3000 + l), and the pump part's mesh (400). A part that cannot be coded gives its dial boxes from
    /// every vertex split by height, and no crown or slab boxes. Never hand these to the picker (they overlap).
    ///
    /// Range: any snapshot of `level`; at most 8 + 17 + 8 + 1 pickables. Cost: O(Σ part vertices) for the codes plus
    /// the reference pieces of `FountainPartCodes`. Deterministic.
    public static func elementPickables(_ snapshot: FountainSceneSnapshot, level: BesselFountainLevel) -> [Pickable] {
        let row: Int = min(max(snapshot.detailTier, 0), FountainSceneDetail.table.count - 1)
        let detail: FountainSceneDetail = FountainSceneDetail.table[row]
        let setting: FountainSetting = snapshot.setting
        var out: [Pickable] = []
        for part in snapshot.parts {
            let coded: Mesh? = codedMesh(part, level: level, setting: setting, detail: detail)
            switch part.kind {
            case .emitter:
                out += dialPickables(part, coded: coded, level: level, setting: setting)
            case .crowns:
                guard let coded else { continue }
                for crown in level.crowns.indices {
                    let bounds: MeshBounds = VertexCode.bounds(of: coded, codes: (crown + 1)...(crown + 1),
                                                               scale: FountainPartCodes.crownScale)
                    guard case .box(let low, let high) = bounds else { continue }
                    out.append(Pickable(id: crownElementBase + crown, shape: .box(min: low, max: high)))
                }
            case .lids:
                guard let coded else { continue }
                let slabs: Int = BesselFountainSceneCompiler.lidSlabs(level.lids).count
                for slab in 0..<slabs {
                    let bounds: MeshBounds = VertexCode.bounds(of: coded, codes: (slab + 1)...(slab + 1),
                                                               scale: FountainPartCodes.pieceScale)
                    guard case .box(let low, let high) = bounds else { continue }
                    out.append(Pickable(id: slabElementBase + slab, shape: .box(min: low, max: high)))
                }
            case .pump:
                out.append(Pickable(id: pumpID, shape: .mesh(part.mesh)))
            case .basin, .fountain:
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
    /// emitter, crowns and lids parts (ids 0 … 99, 100 and 200). An emitter id names the dial of
    /// ``dial(slot:point:meshFallback:level:)``; the crowns id the crown ``crown(nearest:level:)``; the lids id the
    /// slab ``slab(nearest:level:)``; the water id the ring ``ring(nearest:level:)``; the pump id `.pump`; the rim id
    /// `.rim`. Anything else, a split that finds nothing and a miss are `.none`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test; the fallback adds one
    /// projection per eligible vertex and O(triangles) 2-D tests (≤ 9 pickables, once per touch-down); a split adds
    /// O(crowns), O(lids³) or O(R). Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: BesselFountainLevel, touchRadius: Double) -> FountainPick {
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in
            (id >= 0 && id < emitterIDLimit) || id == crownsID || id == lidsID
        }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius, fallbackEligible: eligible) else {
            return .none
        }
        return classify(hit.id, point: hit.point, meshFallback: hit.meshFallback, level: level)
    }

    /// The dial of slot `slot` a hit at `point` names (clarification 1, lift L1): `.level` when `point.y` ≥
    /// b + 0.12 (b the slot kind's plinth height), else `.mode`; a mesh-fallback hit, a slot outside the level or a
    /// point that is not finite is `.mode`.
    ///
    /// Range: any input. Cost: O(1). Deterministic.
    public static func dial(slot: Int, point: Vec3, meshFallback: Bool, level: BesselFountainLevel) -> FountainDial {
        guard slot >= 0, slot < level.slots.count, point.isFinite else { return .mode }
        let upper: Bool = SceneHitSplit.upper(point: point, meshFallback: meshFallback,
                                              at: splitHeight(level.slots[slot].kind), fallbackUpper: false)
        return upper ? .level : .mode
    }

    /// The crown whose ring radius 0.25 k is nearest the distance of `point` from the basin's axis (lift L2; ties to
    /// the lower crown index).
    ///
    /// Range: nil for a level without crowns or a point that is not finite; otherwise 0 ..< crowns. Cost: O(crowns).
    /// Deterministic.
    public static func crown(nearest point: Vec3, level: BesselFountainLevel) -> Int? {
        guard point.isFinite else { return nil }
        var radii: [Double] = []
        radii.reserveCapacity(level.crowns.count)
        for crown in level.crowns { radii.append(BesselFountainSceneCompiler.ringRadius(crown.ring)) }
        return SceneNearest.index(of: SceneNearest.radial(point), among: radii)
    }

    /// The slab of `BesselFountainSceneCompiler.lidSlabs(level.lids)` whose radial span [0.25 first − 0.125,
    /// 0.25 last + 0.125] holds the distance of `point` from the basin's axis, else the slab whose span is nearest
    /// (lift L2; ties to the lower slab index).
    ///
    /// Range: nil for a level without lids or a point that is not finite; otherwise 0 ..< slabs. Cost: O(lids³) for
    /// the slabs plus O(slabs). Deterministic.
    public static func slab(nearest point: Vec3, level: BesselFountainLevel) -> Int? {
        guard point.isFinite else { return nil }
        var spans: [ClosedRange<Double>] = []
        for slab in BesselFountainSceneCompiler.lidSlabs(level.lids) {
            let low: Double = BesselFountainSceneCompiler.ringRadius(slab.first) - slabSpanMargin
            let high: Double = BesselFountainSceneCompiler.ringRadius(slab.last) + slabSpanMargin
            spans.append(low...high)
        }
        return SceneNearest.index(of: SceneNearest.radial(point), spans: spans)
    }

    /// The ring 0 … R whose radius 0.25 k is nearest the distance of `point` from the basin's axis (lift L2; ties to
    /// the lower ring).
    ///
    /// Range: 0 … R; 0 for a point that is not finite. Cost: O(R). Deterministic.
    public static func ring(nearest point: Vec3, level: BesselFountainLevel) -> Int {
        guard point.isFinite, level.rings >= 0 else { return 0 }
        var radii: [Double] = []
        radii.reserveCapacity(level.rings + 1)
        for ring in 0...level.rings { radii.append(BesselFountainSceneCompiler.ringRadius(ring)) }
        return SceneNearest.index(of: SceneNearest.radial(point), among: radii) ?? 0
    }

    /// Research D3: the twist of slot `slot`'s mode dial as seen through `camera` in a `viewport` (w × h points), or
    /// nil.
    ///
    /// The shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` about (0, −1, 0), centred at
    /// `slotCentre(slot)` + (0, b + 0.06, 0) (b the plinth height; the mode beads' centre height), radius 0.24 (the
    /// mode-bead circle). Nil (the caller then uses screen +x travel) for a slot outside the level and in the shared
    /// initializer's cases: a viewport that is not finite and positive, a centre behind the camera, the emitter seen
    /// edge-on or a ring smaller than `minimumExtent` on screen (the usual case at the authored distance). The caller
    /// applies `usable(at:touchRadius:)` for the touch-down point.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: five projections, O(1).
    /// Deterministic.
    public static func twist(slot: Int, level: BesselFountainLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist? {
        guard slot >= 0, slot < level.slots.count else { return nil }
        let base: Double = BesselFountainSceneCompiler.plinthHeight(level.slots[slot].kind)
        let centre: Vec3 = BesselFountainSceneCompiler.slotCentre(slot)
            + Vec3(0, base + BesselFountainSceneCompiler.beadRadius, 0)
        return RingTwist(centre: centre, axis: twistAxis, radius: BesselFountainSceneCompiler.modeCircle,
                         camera: camera, viewport: viewport, minimumExtent: minimumExtent)
    }

    /// The shared flow's target of `pick` (research D1): a steppable dial (either dial of a full slot, the level dial
    /// of an amplitude slot) `.control(.dial(s, d), twist: nil, limit: 1)` (the interaction fills in the mode ring of
    /// ``twist(slot:level:viewport:camera:minimumExtent:)``), a locked dial (both dials of a fixed slot, the mode
    /// dial of an amplitude slot) `.control(.dial(s, d), twist: nil, limit: 0)` (a tap selects it, a drag is blocked
    /// once and orbits), a crown, a slab, a water ring and the pump `.selectable` (the interaction reads the water and
    /// the pump without selecting), the rim `.blocker` and `.none` `.empty`. A slot, crown, slab or ring outside the
    /// level is `.empty`.
    ///
    /// Range: any pick. Cost: O(1), plus O(lids³) for a slab. Deterministic.
    public static func target(_ pick: FountainPick, level: BesselFountainLevel) -> TwistTarget<FountainControl> {
        switch pick {
        case .dial(let slot, let dial):
            guard slot >= 0, slot < level.slots.count else { return .empty }
            let limit: Int = isSteppable(slot: slot, dial: dial, level: level) ? 1 : 0
            return .control(.dial(slot: slot, dial: dial), twist: nil, limit: limit)
        case .crown(let crown):
            guard crown >= 0, crown < level.crowns.count else { return .empty }
            return .selectable(.crown(crown))
        case .slab(let slab):
            guard slab >= 0, slab < BesselFountainSceneCompiler.lidSlabs(level.lids).count else { return .empty }
            return .selectable(.slab(slab))
        case .water(let ring):
            guard ring >= 0, ring <= level.rings else { return .empty }
            return .selectable(.water(ring: ring))
        case .pump:
            return .selectable(.pump)
        case .rim:
            return .blocker
        case .none:
            return .empty
        }
    }

    /// The accessibility element id of dial `dial` of slot `slot`: 1000 + 2 · slot for the mode dial (and a fixed
    /// slot's one element), 1001 + 2 · slot for the level dial.
    ///
    /// Range: any slot (0 … 3 for a level). Cost: O(1). Deterministic.
    public static func elementID(slot: Int, dial: FountainDial) -> Int {
        dialElementBase + 2 * slot + (dial == .level ? 1 : 0)
    }

    // MARK: - Helpers

    /// True when dial `dial` of slot `slot` can step: both dials of a full slot, the level dial of an amplitude
    /// slot; false for a fixed slot, an amplitude slot's mode dial and a slot outside the level. Cost: O(1).
    static func isSteppable(slot: Int, dial: FountainDial, level: BesselFountainLevel) -> Bool {
        guard slot >= 0, slot < level.slots.count else { return false }
        switch level.slots[slot].kind {
        case .fixed: return false
        case .amplitude: return dial == .level
        case .full: return true
        }
    }

    /// The dial split height of a slot of `kind`: its plinth height + 0.12. Cost: O(1). Deterministic.
    static func splitHeight(_ kind: SlotKind) -> Double {
        BesselFountainSceneCompiler.plinthHeight(kind) + dialSplit
    }

    /// The pick named by pickable id `id` with its world point within `level` (the file header). Cost: O(1), plus
    /// the split of a crowns, lids or water hit. Deterministic.
    static func classify(_ id: Int, point: Vec3, meshFallback: Bool, level: BesselFountainLevel) -> FountainPick {
        switch id {
        case 0..<emitterIDLimit:
            guard id < level.slots.count else { return .none }
            return .dial(slot: id, dial: dial(slot: id, point: point, meshFallback: meshFallback, level: level))
        case crownsID:
            guard let crown = crown(nearest: point, level: level) else { return .none }
            return .crown(crown)
        case lidsID:
            guard let slab = slab(nearest: point, level: level) else { return .none }
            return .slab(slab)
        case waterID:
            guard point.isFinite else { return .none }
            return .water(ring: ring(nearest: point, level: level))
        case pumpID:
            return .pump
        case rimID:
            return .rim
        default:
            return .none
        }
    }

    /// The coded copy of `part` (`FountainPartCodes.coded`), or nil for the basin, the fountain, an uncodable part or
    /// a refused coding. Cost: O(part vertices). Deterministic.
    static func codedMesh(_ part: FountainScenePart, level: BesselFountainLevel, setting: FountainSetting,
                          detail: FountainSceneDetail) -> Mesh? {
        switch part.kind {
        case .emitter, .crowns, .lids:
            do throws(FountainLookError) {
                return try FountainPartCodes.coded(part, level: level, setting: setting, detail: detail)
            } catch {
                return nil
            }
        case .basin, .fountain, .pump:
            return nil
        }
    }

    /// The dial element boxes of emitter `part` (the file header): a fixed slot one box over every vertex; otherwise
    /// the mode box over the stand's vertices below the split and the mode beads (top clamped to the split) and the
    /// level box over the stand's vertices at or above the split and the level beads (bottom set to the split). With
    /// no `coded` copy, the stand reads as every vertex and the beads as none. Cost: O(part vertices).
    static func dialPickables(_ part: FountainScenePart, coded: Mesh?, level: BesselFountainLevel,
                              setting: FountainSetting) -> [Pickable] {
        let slot: Int = part.index
        guard slot >= 0, slot < level.slots.count, slot < setting.slots.count else { return [] }
        let kind: SlotKind = level.slots[slot].kind
        if kind == .fixed {
            guard let whole = box(part.mesh.positions) else { return [] }
            return [Pickable(id: elementID(slot: slot, dial: .mode), shape: .box(min: whole.min, max: whole.max))]
        }
        let split: Double = splitHeight(kind)
        let term: DrumTerm = setting.slots[slot]
        let modes: Int = max(term.mode, 0)
        let beads: Int = abs(term.level)
        let scale: Int = FountainPartCodes.pieceScale
        let stand: [Vec3] = coded.map { (mesh: Mesh) -> [Vec3] in codedPoints(mesh, codes: 0...0, scale: scale) }
            ?? part.mesh.positions
        var lower: [Vec3] = stand.filter { (point: Vec3) -> Bool in point.y < split }
        var upper: [Vec3] = stand.filter { (point: Vec3) -> Bool in point.y >= split }
        if let coded, modes > 0 { lower += codedPoints(coded, codes: 1...modes, scale: scale) }
        if let coded, beads > 0 { upper += codedPoints(coded, codes: (modes + 1)...(modes + beads), scale: scale) }
        var out: [Pickable] = []
        if let modeBox = box(lower) {
            let top: Vec3 = Vec3(modeBox.max.x, min(modeBox.max.y, split), modeBox.max.z)
            out.append(Pickable(id: elementID(slot: slot, dial: .mode), shape: .box(min: modeBox.min, max: top)))
        }
        if let levelBox = box(upper) {
            let bottom: Vec3 = Vec3(levelBox.min.x, min(split, levelBox.max.y), levelBox.min.z)
            out.append(Pickable(id: elementID(slot: slot, dial: .level), shape: .box(min: bottom, max: levelBox.max)))
        }
        return out
    }

    /// The positions of every vertex of the triangles of `mesh` whose vertices decode into `codes` at `scale`
    /// (`VertexCode.triangles(of:codes:scale:)`, lift L9), in triangle order (repeats kept). Only the dial boxes use
    /// it now (they split the stand's points at a height and join bead points); a single code range's box is the
    /// shared `VertexCode.bounds(of:codes:scale:)` (R03-G08-06 lift M5). Cost: O(triangles).
    static func codedPoints(_ mesh: Mesh, codes: ClosedRange<Int>, scale: Int) -> [Vec3] {
        var points: [Vec3] = []
        let count: Int = mesh.positions.count
        for triangle in VertexCode.triangles(of: mesh, codes: codes, scale: scale) {
            for corner in 0..<3 {
                let slot: Int = triangle * 3 + corner
                guard slot >= 0, slot < mesh.indices.count else { continue }
                let vertex: Int = Int(mesh.indices[slot])
                if vertex < count { points.append(mesh.positions[vertex]) }
            }
        }
        return points
    }

    /// The axis-aligned box of the finite `points`, or nil when there is none. Cost: O(points). Deterministic.
    static func box(_ points: [Vec3]) -> (min: Vec3, max: Vec3)? {
        var low: Vec3? = nil
        var high: Vec3? = nil
        for point in points where point.isFinite {
            guard let lo = low, let hi = high else {
                low = point
                high = point
                continue
            }
            low = Vec3(Swift.min(lo.x, point.x), Swift.min(lo.y, point.y), Swift.min(lo.z, point.z))
            high = Vec3(Swift.max(hi.x, point.x), Swift.max(hi.y, point.y), Swift.max(hi.z, point.z))
        }
        guard let low, let high else { return nil }
        return (low, high)
    }
}
