// ColorVaultsPicking — feature R03-G16-06 T-R03G1606-013 (agent B) (FR-R03G1606-002, 003, 008; SC-R03G1606-002; spec
// §Edge Cases "Which room", "Which gate", "A part whose codes failed"; research D1 … D3; data-model.md §VaultControl /
// VaultPick; contract specs/r03-g16-06-touch-and-spatial-interaction/contracts/interaction.md §ColorVaultsScene). The
// pickable pieces of a Color Vaults scene, the touch query over them through the shared `ScenePicker.touchHit`, the
// twist ring of a gate and the shared flow's target of a pick:
//   - the vault, lights and targets parts are split by their R03-G16-05 part codes (`VaultPartCodes.coded`, scale 16)
//     into one `.mesh` pickable per piece through the shared `PickShape.codedMesh(_:codes:scale:)`; a gate part is
//     whole, and the clashes part is cut into equal triangle slices (`Mesh.subMesh(triangles:)`), one per bar:
//     | piece                                   | id      | codes | names                          |
//     | floor of chamber c                      | 100 + c | c     | room c                         |
//     | gate part k (tiles and pointer)         | 200 + k | —     | gate k                         |
//     | tube j (`snapshot.lights[j]`)           | 300 + j | j     | room `lights[j]`               |
//     | beacon t (`snapshot.targets[t]`)        | 400 + t | t     | room `targets[t].chamber`      |
//     | clash bar b (`snapshot.clashes[b]`)     | 500 + b | —     | clash b (read, never selected) |
//     | uncoded lights or targets that only block | 900   | —     | the blocker                    |
//     at most 12 + 11 + 11 + 11 + 21 pieces for a valid level, within the shared picker's 4,096;
//   - every part is coded on its own (`codedParts.reason` names only the first failure). A part whose coding failed is
//     whole: the vault is chamber 0's floor; the lights (targets) name their room when the snapshot has exactly one lit
//     inner room (one target), otherwise they join the one blocker 900. Gates and clash bars need no codes;
//   - a clashes part whose triangle count is not a multiple of its bar count gives no bar (fail closed);
//   - the nearest surface hit in depth wins (nested floors overlap in the picture); with no surface hit and the touch
//     inside the viewport, the shared mesh screen fallback takes the nearest gate, room piece or bar within the touch
//     radius (≥ 22 points). The blocker stops a direct hit but never wins the fallback; a refused pick is a miss. No
//     tie is broken here;
//   - the accessibility frames use `elementPickables(_:level:)`: the box of every floor and gate through
//     `PickShape.codedBox(_:codes:scale:)` with the same ids, never handed to the picker (they overlap).
// The twist of gate k (research D3) is the shared `RingTwist` camera form about world −y, centred on the room at its
// floor's bottom, radius 1.08 r (the pointer's circle): a finger moving clockwise round the room seen from above
// counts positive, the direction in which a +1 turn moves the pointer.
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit, no GPU state.
import ColorVaultsCore
import VisualCoreMath
import VisualCoreScenes

/// A control of the shared twist flow (data-model.md §VaultControl): a gate, a room or a clash bar.
///
/// Range: `gate(k)` with k in 1 ..< chambers (the gate into chamber k); `room(c)` with c in 0 ..< chambers; `clash(b)`
/// with b in 0 ..< the touch-down snapshot's clashes. Cost: O(1). Deterministic.
public enum VaultControl: Sendable, Hashable {
    /// The gate into chamber `index`: a turnable gate twists, a pinned gate answers instead; a tap selects and reads
    /// it.
    case gate(Int)
    /// Chamber `index`, by its floor, light tube or beacon: a tap selects and reads it; a drag orbits.
    case room(Int)
    /// Clash bar `index` of the touch-down snapshot: a tap reads it and leaves the selection as it was; a drag orbits.
    case clash(Int)
}

/// What a touch picked in a Color Vaults scene (data-model.md §VaultPick).
///
/// Range: `control(_:)` a gate, room or clash bar of the level and snapshot; `blocker`; `none`. Cost: O(1).
/// Deterministic.
public enum VaultPick: Sendable, Equatable {
    /// A gate, a room (floor, tube or beacon) or a clash bar.
    case control(VaultControl)
    /// A part whose coding failed and that has no single owner: a tap does nothing, a drag orbits.
    case blocker
    /// Nothing within reach, a touch outside the viewport, an id the scene does not have, or a refused pick.
    case none
}

/// What names the cut pickables of one snapshot of one level (a snapshot is a pure function of level, setting and
/// tier): the key of the controller's `ScenePickCache`.
///
/// Range: the setting and tiers of any snapshot; the level is not part of the key (one cache serves one level). Cost:
/// O(chambers) to compare. Deterministic.
struct VaultPickKey: Sendable, Equatable {
    /// The setting the snapshot shows.
    let setting: VaultSetting
    /// The requested quality tier, 0 … 3.
    let tier: Int
    /// The detail row used, `tier` … 3.
    let detailTier: Int

    /// The key of `snapshot`. Cost: O(1). Deterministic.
    init(_ snapshot: VaultSceneSnapshot) {
        self.setting = snapshot.setting
        self.tier = snapshot.tier
        self.detailTier = snapshot.detailTier
    }
}

/// The pickables of a Color Vaults scene, the touch query, the twist ring and the flow targets (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum ColorVaultsPicking {
    /// The id of chamber 0's floor: 100 (chamber c is 100 + c). Range: fixed. Cost: O(1). Deterministic.
    public static let floorBase: Int = 100
    /// The id base of the gates: 200 (gate k is 200 + k, k ≥ 1). Range: fixed. Cost: O(1). Deterministic.
    public static let gateBase: Int = 200
    /// The id of light tube 0: 300 (tube j is 300 + j). Range: fixed. Cost: O(1). Deterministic.
    public static let tubeBase: Int = 300
    /// The id of beacon 0: 400 (beacon t is 400 + t). Range: fixed. Cost: O(1). Deterministic.
    public static let beaconBase: Int = 400
    /// The id of clash bar 0: 500 (bar b is 500 + b). Range: fixed. Cost: O(1). Deterministic.
    public static let clashBase: Int = 500
    /// The id of the uncoded parts that only block: 900 (never fallback-eligible). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let blockerID: Int = 900
    /// The radius of a gate's twist ring over its room's circumradius: 1.08, the pointer's circle. Range: fixed.
    /// Cost: O(1). Deterministic.
    public static let twistRadiusShare: Double = ColorVaultsSceneCompiler.pointerRing
    /// The world axis a gate turns about: (0, −1, 0), so a clockwise finger seen from above counts positive
    /// (research D3). Range: fixed. Cost: O(1). Deterministic.
    public static let twistAxis: Vec3 = Vec3(0, -1, 0)
    /// The width of each id block (floors, gates, tubes, beacons, bars): 100; an index that does not fit is left out.
    static let block: Int = 100

    /// The pickable id of `control` in `snapshot` (data-model.md §Pickable ids): gate k 200 + k, room c its floor's
    /// 100 + c, clash b 500 + b. Accessibility elements use the gate and floor ids. Nil for a gate, room or clash bar
    /// `snapshot` has no record of.
    ///
    /// Range: any control. Cost: O(1). Deterministic.
    public static func id(_ control: VaultControl, snapshot: VaultSceneSnapshot) -> Int? {
        switch control {
        case .gate(let gate):
            return gate >= 1 && gate <= snapshot.gates.count && gate < block ? gateBase + gate : nil
        case .room(let chamber):
            return chamber >= 0 && chamber < min(snapshot.chambers.count, block) ? floorBase + chamber : nil
        case .clash(let bar):
            return bar >= 0 && bar < min(snapshot.clashes.count, block) ? clashBase + bar : nil
        }
    }

    /// The pickables of `snapshot` (research D2; see the file header), in the snapshot's part order: per floor, tube
    /// and beacon its coded sub-mesh, per gate its whole part, per clash bar its triangle slice, then the blocker 900
    /// when a lights or targets part failed its coding and has no single owner. A code with no triangle and an index
    /// that does not fit its id block give no pickable.
    ///
    /// Range: a snapshot compiled from `level`; at most 66 pickables, ids unique. Cost: O(Σ coded part vertices) for
    /// the codes plus the reference pieces of `VaultPartCodes`, and one pass over a part's triangles per piece.
    /// Deterministic.
    public static func pickables(_ snapshot: VaultSceneSnapshot, level: ColorVaultsLevel) -> [Pickable] {
        var out: [Pickable] = []
        var blockers: [Mesh] = []
        for part in snapshot.parts {
            switch part.kind {
            case .vault:
                guard let coded = coded(part, snapshot: snapshot, level: level) else {
                    out.append(Pickable(id: floorBase, shape: .mesh(part.mesh)))
                    continue
                }
                out += pieces(coded, count: level.chamberCount, base: floorBase)
            case .gate:
                guard isGate(part.index, level: level) else { continue }
                out.append(Pickable(id: gateBase + part.index, shape: .mesh(part.mesh)))
            case .lights, .targets:
                let count: Int = part.kind == .lights ? snapshot.lights.count : snapshot.targets.count
                let base: Int = part.kind == .lights ? tubeBase : beaconBase
                if let coded = coded(part, snapshot: snapshot, level: level) {
                    out += pieces(coded, count: count, base: base)
                } else if count == 1 {
                    out.append(Pickable(id: base, shape: .mesh(part.mesh)))
                } else {
                    blockers.append(part.mesh)
                }
            case .clashes:
                out += bars(part.mesh, count: snapshot.clashes.count)
            }
        }
        if let blocker = blockerMesh(blockers) {
            out.append(Pickable(id: blockerID, shape: .mesh(blocker)))
        }
        return out
    }

    /// The pickables of the accessibility element frames (FR-R03G1606-008): per room c the `.box` of
    /// `PickShape.codedBox(vault, codes: c…c, scale: 16)` with id 100 + c and per gate k the box of its whole part
    /// (codes 0 … 12) with id 200 + k, in the snapshot's part order. A vault part whose coding failed gives chamber
    /// 0's box only (the other rooms' elements are then hidden; their controls stay). Never hand these to the picker
    /// (they overlap).
    ///
    /// Range: a snapshot compiled from `level`; at most 12 + 11 pickables. Cost: O(vault vertices) for the codes plus
    /// one pass over a part's triangles per box. Deterministic.
    public static func elementPickables(_ snapshot: VaultSceneSnapshot, level: ColorVaultsLevel) -> [Pickable] {
        var out: [Pickable] = []
        let scale: Int = VaultPartCodes.scale
        for part in snapshot.parts {
            switch part.kind {
            case .vault:
                let mesh: Mesh = coded(part, snapshot: snapshot, level: level) ?? VertexCode.uncoded(part.mesh)
                for chamber in 0..<min(max(level.chamberCount, 0), block) {
                    guard let box = PickShape.codedBox(mesh, codes: chamber...chamber, scale: scale) else { continue }
                    out.append(Pickable(id: floorBase + chamber, shape: box))
                }
            case .gate:
                // Codes 0 … 12 are every vertex of the part, so the uncoded copy gives the same box without coding.
                guard isGate(part.index, level: level),
                      let box = PickShape.codedBox(VertexCode.uncoded(part.mesh), codes: 0...VaultPartCodes.pointerCode,
                                                   scale: scale) else { continue }
                out.append(Pickable(id: gateBase + part.index, shape: box))
            case .lights, .targets, .clashes:
                continue
            }
        }
        return out
    }

    /// The piece under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera` (research D2).
    ///
    /// Uses the shared `ScenePicker.touchHit` over `pickables` (``pickables(_:level:)`` of `snapshot`): the radius
    /// raised to 22 (22 when not finite), the nearest surface hit in depth, a refused pick as a miss, then with the
    /// touch inside the viewport the mesh screen fallback over every id but the blocker's. The id is then named: a
    /// floor, tube or beacon its room, a gate, a clash bar, or the blocker. An index outside the level or the snapshot
    /// and a miss are `.none`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test (once per touch-down); the
    /// fallback adds one projection per eligible vertex and O(triangles) 2-D tests. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: ColorVaultsLevel, snapshot: VaultSceneSnapshot, touchRadius: Double) -> VaultPick {
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in id != blockerID }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius, fallbackEligible: eligible) else {
            return .none
        }
        return classify(hit.id, level: level, snapshot: snapshot)
    }

    /// Research D3: the twist ring of gate `gate` as seen through `camera` in a `viewport` (w × h points), or nil.
    ///
    /// The shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` about −y (``twistAxis``), centred on
    /// (x, floor bottom, z) of the gate's room (`ColorVaultsSceneCompiler.layout(_:)`), radius 1.08 r
    /// (``twistRadiusShare``). Nil (the caller then uses screen +x travel) for a gate outside 1 ..< chambers and in the
    /// shared initializer's cases: a viewport that is not finite and positive, a centre behind the camera, the ring
    /// seen edge-on or a circle smaller than `minimumExtent` on screen (deep rooms at the authored view). The ring's
    /// own dead zone round its centre is ``centreReach``, not `minimumExtent`: an oblique ring's pointer passes closer
    /// to the projected centre than the touch radius. The caller applies `usable(at:touchRadius:)` with it.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: one layout, O(chambers), and
    /// five projections. Deterministic.
    public static func twist(gate: Int, level: ColorVaultsLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist? {
        guard isGate(gate, level: level) else { return nil }
        let rooms: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
        guard gate < rooms.count else { return nil }
        let room: VaultRoom = rooms[gate]
        guard minimumExtent.isFinite, minimumExtent >= 0,
              let ring = RingTwist(centre: Vec3(room.x, room.bottom, room.z), axis: twistAxis,
                                   radius: twistRadiusShare * room.radius, camera: camera, viewport: viewport,
                                   minimumExtent: min(centreReach, minimumExtent)),
              ring.extent >= minimumExtent else { return nil }
        return ring
    }

    /// The finger distance from a ring's projected centre below which no turning direction is read, screen points
    /// (research D3, amended 2026-12-26). Range: 8. Cost: O(1). Deterministic.
    static let centreReach: Double = 8

    /// The shared flow's target of `pick` on `play` (research D1): a turnable gate (``isTurnable(_:level:setting:)`` at
    /// the play's setting) `.control(.gate(k), twist: nil, limit: 1)` (the interaction fills in the twist ring), a
    /// pinned gate `.control(.gate(k), twist: nil, limit: 0)` (a tap selects it, a drag is blocked once and orbits), a
    /// room or clash bar `.selectable` (the interaction reads a clash bar without selecting it), the blocker
    /// `.blocker`, `.none` `.empty`. A gate or room outside the level and a negative clash index are `.empty`.
    ///
    /// Range: any pick and a play of `level` (a clash index is checked against the snapshot by the pick, not here).
    /// Cost: O(1), plus one turn for a gate. Deterministic.
    public static func target(_ pick: VaultPick, level: ColorVaultsLevel,
                              play: ColorVaultsPlay) -> TwistTarget<VaultControl> {
        switch pick {
        case .control(.gate(let gate)):
            guard isGate(gate, level: level) else { return .empty }
            let limit: Int = isTurnable(gate, level: level, setting: play.setting) ? 1 : 0
            return .control(.gate(gate), twist: nil, limit: limit)
        case .control(.room(let chamber)):
            return isRoom(chamber, level: level) ? .selectable(.room(chamber)) : .empty
        case .control(.clash(let bar)):
            return bar >= 0 ? .selectable(.clash(bar)) : .empty
        case .blocker:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Helpers

    /// True when `gate` is a gate of `level`: 1 ..< chambers (and within the id block). Cost: O(1). Deterministic.
    static func isGate(_ gate: Int, level: ColorVaultsLevel) -> Bool {
        gate >= 1 && gate < min(level.chamberCount, block)
    }

    /// True when `chamber` is a room of `level`: 0 ..< chambers (and within the id block). Cost: O(1). Deterministic.
    static func isRoom(_ chamber: Int, level: ColorVaultsLevel) -> Bool {
        chamber >= 0 && chamber < min(level.chamberCount, block)
    }

    /// True when `gate` can turn at `setting`: `ColorVaultsField.turned` of its +1 turn is not nil (the gate exists, is
    /// not pinned and the setting holds one shift per chamber). Cost: O(chambers + pinned). Deterministic.
    static func isTurnable(_ gate: Int, level: ColorVaultsLevel, setting: VaultSetting) -> Bool {
        guard let turn = DialTurn(control: gate, direction: 1) else { return false }
        return ColorVaultsField.turned(level, setting, turn) != nil
    }

    /// The pick named by pickable id `id` within `level` and `snapshot` (the file header's table). Cost: O(1).
    /// Deterministic.
    static func classify(_ id: Int, level: ColorVaultsLevel, snapshot: VaultSceneSnapshot) -> VaultPick {
        let chamber: Int
        switch id {
        case blockerID:
            return .blocker
        case floorBase..<(floorBase + block):
            chamber = id - floorBase
        case gateBase..<(gateBase + block):
            let gate: Int = id - gateBase
            return isGate(gate, level: level) ? .control(.gate(gate)) : .none
        case tubeBase..<(tubeBase + block):
            let tube: Int = id - tubeBase
            guard tube < snapshot.lights.count else { return .none }
            chamber = snapshot.lights[tube]
        case beaconBase..<(beaconBase + block):
            let beacon: Int = id - beaconBase
            guard beacon < snapshot.targets.count else { return .none }
            chamber = snapshot.targets[beacon].chamber
        case clashBase..<(clashBase + block):
            let bar: Int = id - clashBase
            return bar < snapshot.clashes.count ? .control(.clash(bar)) : .none
        default:
            return .none
        }
        return isRoom(chamber, level: level) ? .control(.room(chamber)) : .none
    }

    /// The coded copy of `part` (`VaultPartCodes.coded`), or nil when its coding failed (or for the clashes part).
    /// Cost: O(part vertices) plus the reference pieces. Deterministic.
    static func coded(_ part: VaultScenePart, snapshot: VaultSceneSnapshot, level: ColorVaultsLevel) -> Mesh? {
        do {
            return try VaultPartCodes.coded(part, snapshot: snapshot, level: level)
        } catch {
            return nil
        }
    }

    /// The pieces of a coded part: piece i is the sub-mesh of code i (`PickShape.codedMesh`, scale 16) with id
    /// `base` + i, for i in 0 ..< `count` (at most 100); a code with no triangle gives none. Cost: O(count ·
    /// triangles). Deterministic.
    static func pieces(_ coded: Mesh, count: Int, base: Int) -> [Pickable] {
        var out: [Pickable] = []
        for code in 0..<min(max(count, 0), block) {
            guard let shape = PickShape.codedMesh(coded, codes: code...code, scale: VaultPartCodes.scale) else {
                continue
            }
            out.append(Pickable(id: base + code, shape: shape))
        }
        return out
    }

    /// The clash bars of the clashes part `mesh`: bar b of `count` is triangles b · T ÷ count ..< (b + 1) · T ÷ count
    /// of its T triangles (every bar is a capsule of the same detail row, so all have the same count), id 500 + b.
    /// Empty when there is no bar or triangle, more than 100 bars, or T is not a multiple of `count` (fail closed: a
    /// touch there reaches what lies behind). Cost: O(triangles). Deterministic.
    static func bars(_ mesh: Mesh, count: Int) -> [Pickable] {
        let triangles: Int = mesh.indices.count / 3
        guard count >= 1, count <= block, triangles >= 1, mesh.indices.count % 3 == 0,
              triangles % count == 0 else { return [] }
        let share: Int = triangles / count
        var out: [Pickable] = []
        out.reserveCapacity(count)
        for bar in 0..<count {
            let slice: [Int] = Array((bar * share)..<((bar + 1) * share))
            out.append(Pickable(id: clashBase + bar, shape: .mesh(mesh.subMesh(triangles: slice))))
        }
        return out
    }

    /// One mesh of the parts that only block, so the id 900 stays unique in a query (the shared picker refuses a
    /// repeated id): nil for none, the mesh itself for one, `Mesh.merged` for both the lights and the targets; the
    /// first alone when the merge is refused. Cost: O(vertices). Deterministic.
    static func blockerMesh(_ meshes: [Mesh]) -> Mesh? {
        guard meshes.count > 1 else { return meshes.first }
        do {
            return try Mesh.merged(meshes)
        } catch {
            return meshes.first
        }
    }
}
