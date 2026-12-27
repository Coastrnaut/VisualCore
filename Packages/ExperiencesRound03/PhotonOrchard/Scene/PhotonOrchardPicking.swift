// PhotonOrchardPicking — feature R03-G17-06 T-R03G1706-023 (agent B) (FR-R03G1706-002, 003, 008; SC-R03G1706-002;
// spec §Edge Cases "Ground", "Leaves", "A part whose codes failed", "A leaf part that cannot be cut into equal
// leaves"; research D1, D2; plan §Fail-closed paths; data-model.md §Controls, picks and ids; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Picking). The pickable pieces of a Photon
// Orchard scene, the touch query over them through the shared `ScenePicker.touchHit`, the twist ring of a prism and
// the shared flow's target of a pick:
//   | piece                                     | id      | names                              | wins the reach |
//   | prism part k (body and pointer)           | 100 + k | prism k                            | yes            |
//   | fruit i: codes 2i … 2i + 1                | 200 + i | fruit i                            | yes            |
//   | lantern e: codes 2e … 2e + 1              | 300 + e | lantern e                          | yes            |
//   | leaf l: equal slice l of the foliage      | 400 + l | leaf l (read, never selected)      | no             |
//   | merged parts that could not be cut        | 900     | the blocker                        | no             |
//   | ground, only with the eye below its top   | 901     | nothing (it acts as empty space)   | no             |
//   - beams and crowns give no pickable: a touch on them reaches the object behind;
//   - the nearest surface hit in depth wins; without one the shared mesh screen fallback takes the nearest prism,
//     fruit or lantern within the touch radius;
//   - `touchHit` returns a surface hit before it looks at the reach, so a ground slab in the list would swallow every
//     near miss. It therefore joins the list only while the eye is below its top, where it hides what is above;
//   - a fruits or emitters part is cut by its R03-G17-05 part codes. The shared `Pickable.coded` takes one code per
//     piece and an object owns two, so the part is coded here with the same runs under the object's own index
//     (code ÷ 2), which keeps exactly the triangles of codes 2i … 2i + 1;
//   - fail closed: a prism part needs no code and is always prism k as a whole. A fruits or emitters part whose codes
//     failed is its object when the level has exactly one, otherwise it only blocks. A foliage part that does not
//     divide by the leaf count only blocks. All parts that only block are one mesh, so the id 900 stays unique.
// The twist ring of prism k is the shared `RingTwist` about world (1, 1, 1) round the prism's cell centre. Seen along
// that axis the directions +x, +y, +z, −x, −y, −z stand 60° apart and run counter-clockwise, so a counter-clockwise
// finger counts +1.
// Pure, deterministic `Double` arithmetic; no clock, no random source, no UIKit, no GPU state.
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreScenes

/// What a touch can name in an orchard.
///
/// Range: prism k in 0 ..< P, fruit i in 0 ..< F, lantern e in 0 ..< E, leaf l in 0 ..< L of the level. Cost: O(1).
/// Deterministic.
public enum OrchardControl: Sendable, Hashable {
    /// Prism `k` as a whole, body and pointer.
    case prism(Int)
    /// Fruit `i` with its badge and marks.
    case fruit(Int)
    /// Lantern `e` with its badge and marks.
    case lantern(Int)
    /// Leaf `l`: read, never selected.
    case leaf(Int)
}

/// The result of a pick: a control, a part that only blocks, or nothing (empty space and the ground).
///
/// Range: controls of the touch-down snapshot's level. Cost: O(1). Deterministic.
public enum OrchardPick: Sendable, Equatable {
    /// A named object.
    case control(OrchardControl)
    /// An uncoded or uncut part without a single owner.
    case blocker
    /// Nothing under the touch.
    case none
}

/// What names the cut pickables of one snapshot (a snapshot is a pure function of level, setting and tier): the key of
/// the controller's `ScenePickCache`.
///
/// Range: any snapshot. Cost: O(prisms) to compare. Deterministic.
struct OrchardPickKey: Sendable, Equatable {
    /// The fingerprint of the level the snapshot was compiled from.
    let levelFingerprint: String
    /// The setting the snapshot shows.
    let setting: PhotonSetting
    /// The requested quality tier, 0 … 3.
    let tier: Int
    /// The detail row used, `tier` … 3.
    let detailTier: Int

    /// The key of `snapshot`. Cost: O(1). Deterministic.
    init(_ snapshot: PhotonSceneSnapshot) {
        self.levelFingerprint = snapshot.levelFingerprint
        self.setting = snapshot.setting
        self.tier = snapshot.tier
        self.detailTier = snapshot.detailTier
    }
}

/// Pickables, ring and touch-down targets of Photon Orchard.
///
/// Range: see each member. Cost: at most one pass over a part's triangles per piece. Deterministic: equal inputs give
/// equal results on every platform; nothing here reads a clock, a random source or GPU state.
public enum PhotonOrchardPicking {
    /// Pickable and element id of prism 0; prism k is 100 + k. Range: fixed. Cost: O(1). Deterministic.
    public static let prismBase: Int = 100
    /// Pickable and element id of fruit 0; fruit i is 200 + i. Range: fixed. Cost: O(1). Deterministic.
    public static let fruitBase: Int = 200
    /// Pickable and element id of lantern 0; lantern e is 300 + e. Range: fixed. Cost: O(1). Deterministic.
    public static let lanternBase: Int = 300
    /// Pickable id of leaf 0; leaf l is 400 + l. Range: fixed. Cost: O(1). Deterministic.
    public static let leafBase: Int = 400
    /// Pickable id of the merged parts that only block. Range: 900. Cost: O(1). Deterministic.
    public static let blockerID: Int = 900
    /// Pickable id of the ground slab, present only when the eye is below its top. Range: 901. Cost: O(1).
    /// Deterministic.
    public static let groundID: Int = 901
    /// The ring's axis, world (1, 1, 1). The directions +x, +y, +z, −x, −y, −z run counter-clockwise about it.
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let twistAxis: Vec3 = Vec3(1, 1, 1)
    /// The ring's radius: `PhotonOrchardSceneCompiler.pointerReach` · √(2/3), about 0.327. Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let twistRadius: Double =
        PhotonOrchardSceneCompiler.pointerReach * (2.0 / 3.0).squareRoot()
    /// The ring's least extent and the reach of its dead centre, 8 points. Range: fixed. Cost: O(1). Deterministic.
    public static let centreReach: Double = 8
    /// The width of each id block (prisms, fruits, lanterns, leaves): 100. An index that does not fit has no id.
    static let block: Int = 100

    /// The pickable id of a control.
    ///
    /// Range: nil outside the level. Cost: O(1). Deterministic.
    public static func id(_ control: OrchardControl, level: PhotonOrchardLevel) -> Int? {
        guard contains(control, level: level) else { return nil }
        switch control {
        case .prism(let prism): return prismBase + prism
        case .fruit(let fruit): return fruitBase + fruit
        case .lantern(let lantern): return lanternBase + lantern
        case .leaf(let leaf): return leafBase + leaf
        }
    }

    /// The pickables of a snapshot without the ground, in its part order: prisms whole, fruits and lanterns cut by
    /// their part codes, leaves as equal slices, then the uncut parts merged under ``blockerID``. Beams and crowns
    /// give none.
    ///
    /// Range: a snapshot compiled from `level`; at most 34 (8 + 6 + 4 + 16; a blocker replaces at least two pieces),
    /// ids unique. Cost: O(vertices), and one pass over a merged part's triangles per piece. Deterministic.
    public static func pickables(_ snapshot: PhotonSceneSnapshot, level: PhotonOrchardLevel) -> [Pickable] {
        var out: [Pickable] = []
        var blockers: [Mesh] = []
        for part in snapshot.parts {
            switch part.kind {
            case .prism:
                guard let id = Self.id(.prism(part.index), level: level) else { continue }
                out.append(Pickable(id: id, shape: .mesh(part.mesh)))
            case .fruits, .emitters:
                let count: Int = objectCount(part.kind, level: level)
                let base: Int = part.kind == .fruits ? fruitBase : lanternBase
                if let mesh = objectCoded(part, snapshot: snapshot, level: level) {
                    out += Pickable.coded(mesh, count: count, scale: OrchardPartCodes.scale, firstID: base)
                } else if count == 1 {
                    out.append(Pickable(id: base, shape: .mesh(part.mesh)))
                } else {
                    blockers.append(part.mesh)
                }
            case .foliage:
                let count: Int = min(level.leafCells.count, block)
                let leaves: [Pickable] = Pickable.slices(of: part.mesh, count: count, firstID: leafBase)
                if leaves.isEmpty {
                    blockers.append(part.mesh)
                } else {
                    out += leaves
                }
            case .ground, .beam, .flares:
                continue
            }
        }
        if let blocker = Mesh.mergedOrFirst(blockers) {
            out.append(Pickable(id: blockerID, shape: .mesh(blocker)))
        }
        return out
    }

    /// The pickables that frame the accessibility elements: the prisms, fruits and lanterns of
    /// ``pickables(_:level:)`` with the same ids. A fruit or lantern is the box of its own vertices, because a cut
    /// piece keeps every vertex of its merged part and the shared frame is taken from all vertices of a mesh. An
    /// object of a part whose codes failed has none unless it is the only one. For frames only, never for a pick.
    ///
    /// Range: a snapshot compiled from `level`; at most 18. Cost: O(vertices), and one pass over a merged part's
    /// triangles per box. Deterministic.
    public static func elementPickables(_ snapshot: PhotonSceneSnapshot,
                                        level: PhotonOrchardLevel) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .prism:
                guard let id = Self.id(.prism(part.index), level: level) else { continue }
                out.append(Pickable(id: id, shape: .mesh(part.mesh)))
            case .fruits, .emitters:
                let count: Int = objectCount(part.kind, level: level)
                let base: Int = part.kind == .fruits ? fruitBase : lanternBase
                guard let mesh = objectCoded(part, snapshot: snapshot, level: level) else {
                    if count == 1 { out.append(Pickable(id: base, shape: .mesh(part.mesh))) }
                    continue
                }
                for index in 0..<count {
                    guard let box = PickShape.codedBox(mesh, codes: index...index,
                                                       scale: OrchardPartCodes.scale) else { continue }
                    out.append(Pickable(id: base + index, shape: box))
                }
            case .ground, .foliage, .beam, .flares:
                continue
            }
        }
        return out
    }

    /// The object under a touch: the nearest surface, else the nearest prism, fruit or lantern within `touchRadius`
    /// points. The ground joins the list only when the eye is below the slab's top, and then reads as nothing.
    ///
    /// `pickables` is ``pickables(_:level:)`` of `snapshot`. A query the picker refuses, a touch outside the viewport
    /// and an id the level does not have are `.none`.
    ///
    /// Range: any finite touch; another touch is `.none`; a radius below 22 points or not finite counts as 22. Cost:
    /// one pick over at most 35 pickables. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PhotonOrchardLevel, snapshot: PhotonSceneSnapshot,
                            touchRadius: Double) -> OrchardPick {
        var list: [Pickable] = pickables
        if camera.eye.y < PhotonOrchardSceneCompiler.groundThickness {
            for part in snapshot.parts where part.kind == .ground {
                list.append(Pickable(id: groundID, shape: .mesh(part.mesh)))
                break
            }
        }
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in id >= prismBase && id < leafBase }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: list,
                                             touchRadius: touchRadius, fallbackEligible: eligible) else {
            return .none
        }
        if hit.id == blockerID { return .blocker }
        guard let control = Self.control(id: hit.id, level: level) else { return .none }
        return .control(control)
    }

    /// The ring twist of a prism, nil when its extent is under ``centreReach`` points or the ring is edge on.
    ///
    /// The ring lies about ``twistAxis`` round the prism's cell centre with radius ``twistRadius``. The caller asks
    /// `usable(at:touchRadius:)` with ``centreReach`` once at the touch-down; without a ring the travel is screen +x.
    ///
    /// Range: nil outside the level, for a viewport that is not finite and positive and for a centre behind the
    /// camera. Cost: O(1). Deterministic.
    public static func twist(prism: Int, level: PhotonOrchardLevel, viewport: Vec2,
                             camera: OrbitCamera) -> RingTwist? {
        guard contains(.prism(prism), level: level) else { return nil }
        let cell: GridPoint = PhotonOrchardSceneCompiler.gridPoint(level.prismCells[prism])
        return RingTwist(centre: PhotonOrchardSceneCompiler.cellCentre(level, cell), axis: twistAxis,
                         radius: twistRadius, camera: camera, viewport: viewport, minimumExtent: centreReach)
    }

    /// The gesture target of a pick, without its ring: a turnable prism `.control` with limit 1, a pinned one with
    /// limit 0, every other object `.selectable`, the blocker `.blocker`, nothing `.empty`.
    ///
    /// Range: any pick; an object outside the level is `.empty`. Cost: O(pinned). Deterministic.
    public static func target(_ pick: OrchardPick, level: PhotonOrchardLevel) -> TwistTarget<OrchardControl> {
        switch pick {
        case .control(let control):
            guard contains(control, level: level) else { return .empty }
            guard case .prism(let prism) = control else { return .selectable(control) }
            return .control(control, twist: nil, limit: isTurnable(prism, level: level) ? 1 : 0)
        case .blocker:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Helpers

    /// True when the level has the object `control` names (and its index fits the id block). Cost: O(1). Deterministic.
    static func contains(_ control: OrchardControl, level: PhotonOrchardLevel) -> Bool {
        let index: Int
        let count: Int
        switch control {
        case .prism(let prism):
            index = prism
            count = level.prismCells.count
        case .fruit(let fruit):
            index = fruit
            count = level.fruitCells.count
        case .lantern(let lantern):
            index = lantern
            count = level.emitterCells.count
        case .leaf(let leaf):
            index = leaf
            count = level.leafCells.count
        }
        return index >= 0 && index < min(count, block)
    }

    /// True when prism `prism` is in the level and not pinned. Cost: O(pinned). Deterministic.
    static func isTurnable(_ prism: Int, level: PhotonOrchardLevel) -> Bool {
        contains(.prism(prism), level: level) && !level.pinned.contains(prism)
    }

    /// The control of pickable or element id `id`, the inverse of ``id(_:level:)``. Range: nil for the blocker, the
    /// ground and an id the level has no object for. Cost: O(1). Deterministic.
    static func control(id: Int, level: PhotonOrchardLevel) -> OrchardControl? {
        let control: OrchardControl
        switch id {
        case prismBase..<(prismBase + block): control = .prism(id - prismBase)
        case fruitBase..<(fruitBase + block): control = .fruit(id - fruitBase)
        case lanternBase..<(lanternBase + block): control = .lantern(id - lanternBase)
        case leafBase..<(leafBase + block): control = .leaf(id - leafBase)
        default: return nil
        }
        return contains(control, level: level) ? control : nil
    }

    /// The objects of the merged part `kind`: fruits or lanterns, at most 100; 0 for every other kind. Cost: O(1).
    /// Deterministic.
    static func objectCount(_ kind: PhotonPartKind, level: PhotonOrchardLevel) -> Int {
        switch kind {
        case .fruits: return min(level.fruitCells.count, block)
        case .emitters: return min(level.emitterCells.count, block)
        case .ground, .foliage, .prism, .beam, .flares: return 0
        }
    }

    /// The fruits or emitters part with one code per object: the runs of `OrchardPartCodes.runs`, whose codes 2i and
    /// 2i + 1 both become i, at the same scale 16.
    ///
    /// Range: nil exactly when `OrchardPartCodes.coded` refuses the part, and for a part without codes. Cost:
    /// O(vertices). Deterministic.
    static func objectCoded(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot,
                            level: PhotonOrchardLevel) -> Mesh? {
        do {
            guard let runs = try OrchardPartCodes.runs(part, snapshot: snapshot, level: level) else { return nil }
            var objects: [VertexCodeRun] = []
            objects.reserveCapacity(runs.count)
            for run in runs { objects.append(VertexCodeRun(count: run.count, code: run.code / 2)) }
            return try VertexCode.coded(part.mesh, runs: objects, scale: OrchardPartCodes.scale)
        } catch {
            return nil
        }
    }
}
