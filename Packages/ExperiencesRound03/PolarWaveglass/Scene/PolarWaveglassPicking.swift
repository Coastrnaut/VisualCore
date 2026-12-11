// PolarWaveglassPicking — feature R03-G09-06 T-R03G0906-009 (agent B) (FR-R03G0906-002, 003, 008; SC-R03G0906-002;
// spec §Edge Cases "Which dial of a lens", "Which crest", "Which gate, which shard", "A part whose codes failed";
// research D1 … D3, D8 (lift L1); data-model.md §PolarControl / PolarPick; contract
// specs/r03-g09-06-touch-and-spatial-interaction/contracts/interaction.md §PolarWaveglassScene). The pickable pieces of
// a Polar Waveglass scene, the touch query over them through the shared `ScenePicker.touchHit`, the tube's spoke rule,
// the twist ring of a lens and the shared flow's target of a pick:
//   - the lens, rim, gates and shards parts are split by their R03-G09-05 part codes (`WaveglassPartCodes.coded`) into
//     one `.mesh` pickable per piece through the shared `PickShape.codedMesh(_:codes:scale:)` (lift L1b):
//     | piece                              | id             | codes  | scale |
//     | frame (whole)                      | 0              | —      | —     |
//     | disk (whole)                       | 1              | —      | —     |
//     | rim tube                           | 10             | 0      | 16    |
//     | crest c (bead)                     | 20 + c         | c + 1  | 16    |
//     | lens i twist (centre and pointer)  | 100 + 10 i     | 0 … 1  | 8     |
//     | lens i petals (petal marks)        | 101 + 10 i     | 2      | 8     |
//     | lens i amplitude (amplitude marks) | 102 + 10 i     | 3      | 8     |
//     | gate g (post)                      | 200 + g        | g + 1  | 16    |
//     | shard s (band)                     | 300 + s        | s + 1  | 32    |
//     at most 2 + 1 + 12 + 12 + 12 + 24 pieces for a valid level (33 measured, research D0), within the shared
//     picker's 4,096; a code with no triangle gives no pickable;
//   - a part whose coding failed is whole (`VertexCode.uncoded`, uv.x 0, code 0): a lens is its twist dial only,
//     the rim its tube only, the gates or shards part item 0 when the level has exactly one gate or shard, otherwise
//     nothing (spec §Edge Cases);
//   - the nearest surface hit in depth wins; with no surface hit and the touch inside the viewport, the shared mesh
//     screen fallback takes the nearest crest, lens dial, gate or shard within the touch radius (≥ 22 points); the
//     frame, the disk and the tube take no part in the fallback; a refused pick is a miss;
//   - a tube hit reads the spoke nearest its angle (``PolarWaveglassPicking/spoke(nearest:)``, ties to the lower
//     spoke through `SceneNearest.index(of:among:)`);
//   - the accessibility frames use `elementPickables(_:level:)`: the same pieces (without frame, disk and tube) as the
//     `.box` of `PickShape.codedBox(_:codes:scale:)` (lift L1a), never handed to the picker (they overlap).
// The twist of a lens (research D3) is the shared `RingTwist` camera form about world +z, centred on the hub
// `PolarWaveglassSceneCompiler.hubCentre`, radius 0.28 (the pointer's length): a finger moving counter-clockwise round
// the hub seen from the front counts positive, the direction in which the twist grows. Petals and amplitude never
// have a ring (screen +x travel).
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit, no GPU state.
import Foundation
import PolarWaveglassCore
import VisualCoreMath
import VisualCoreScenes

/// A control of the shared twist flow (data-model.md §PolarControl): a lens dial, a crest bead, a gate post, a shard
/// band, or a spoke of the rim tube (read, never selected).
///
/// Range: `dial(v)` with lens 0 ..< lenses; `crest(c)` 0 ..< `snapshot.rim.crests.count`; `gate(g)` 0 ..< gates;
/// `shard(s)` 0 ..< shards; `spoke(s)` 0 … 23. Cost: O(1). Deterministic.
public enum PolarControl: Sendable, Hashable {
    /// The petals, amplitude or twist dial of a lens: a steppable dial twists, a fixed dial answers instead; a tap
    /// selects and reads it.
    case dial(PolarVariable)
    /// Crest `index` (ascending spoke order, the snapshot's `rim.crests`): a tap selects and reads it; a drag orbits.
    case crest(Int)
    /// Gate `index` in level order: a tap selects and reads it; a drag orbits.
    case gate(Int)
    /// Shard `index` in level order: a tap selects and reads it; a drag orbits.
    case shard(Int)
    /// The rim tube at spoke `index` (0 … 23): a tap reads it and leaves the selection as it was; a drag orbits.
    case spoke(Int)
}

/// What a touch picked in a Polar Waveglass scene (data-model.md §PolarPick).
///
/// Range: `control(_:)` a dial, crest, gate or shard of the level; `spoke(s)` the rim tube at spoke 0 … 23; `disk`;
/// `frame`; `none`. Cost: O(1). Deterministic.
public enum PolarPick: Sendable, Equatable {
    /// A lens dial, a crest bead, a gate post or a shard band.
    case control(PolarControl)
    /// The rim tube, at the spoke nearest the hit's angle.
    case spoke(Int)
    /// The glass disk.
    case disk
    /// The frame (hubs and spoke marks).
    case frame
    /// Nothing within reach, a touch outside the viewport, an id the level does not have, or a refused pick.
    case none
}

/// The pickables of a Polar Waveglass scene, the touch query, the spoke rule, the twist ring and the flow targets
/// (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum PolarWaveglassPicking {
    /// The id of the frame pickable: 0 (never fallback-eligible). Range: fixed. Cost: O(1). Deterministic.
    public static let frameID: Int = 0
    /// The id of the disk pickable: 1 (never fallback-eligible). Range: fixed. Cost: O(1). Deterministic.
    public static let diskID: Int = 1
    /// The id of the rim tube pickable: 10 (never fallback-eligible). Range: fixed. Cost: O(1). Deterministic.
    public static let tubeID: Int = 10
    /// The id of crest 0's bead: 20 (crest c is 20 + c). Range: fixed. Cost: O(1). Deterministic.
    public static let crestBase: Int = 20
    /// The id of lens 0's twist dial: 100 (lens i dial d is 100 + 10 i + d; d 0 twist, 1 petals, 2 amplitude).
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let lensBase: Int = 100
    /// The id of gate 0's post: 200 (gate g is 200 + g). Range: fixed. Cost: O(1). Deterministic.
    public static let gateBase: Int = 200
    /// The id of shard 0's band: 300 (shard s is 300 + s). Range: fixed. Cost: O(1). Deterministic.
    public static let shardBase: Int = 300
    /// The radius of a lens's twist ring in world units: 0.28, the pointer's length. Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let twistRadius: Double = PolarWaveglassSceneCompiler.pointerLength
    /// The world axis a twist dial turns about: +z, so a counter-clockwise finger seen from the front counts
    /// positive (research D3). Range: fixed. Cost: O(1). Deterministic.
    public static let twistAxis: Vec3 = Vec3(0, 0, 1)
    /// The width of each id block (crests 20 … 99, lens dials 100 … 199, gates 200 … 299, shards 300 … 399): an index
    /// that does not fit is left out.
    static let crestBlock: Int = lensBase - crestBase
    /// The id stride of one lens: 10 (three dials used).
    static let lensStride: Int = 10
    /// The id block of gates and shards: 100.
    static let itemBlock: Int = 100

    /// One pickable piece: its id, the coded mesh it is cut from (`VertexCode.uncoded` of the part for a failed
    /// coding, so code 0 is the whole part), the code range and the scale.
    struct Piece {
        let id: Int
        let mesh: Mesh
        let codes: ClosedRange<Int>
        let scale: Int
    }

    /// The pickable id of `control` (data-model.md §Pickable ids): dial (lens i, d) 100 + 10 i + d with d 0 twist,
    /// 1 petals, 2 amplitude; crest c 20 + c; gate g 200 + g; shard s 300 + s; a spoke the tube's 10. Accessibility
    /// elements use the same ids.
    ///
    /// Range: any control (no range check). Cost: O(1). Deterministic.
    public static func id(_ control: PolarControl) -> Int {
        switch control {
        case .dial(let variable): return lensBase + lensStride * variable.lens + dialSlot(variable.dial)
        case .crest(let crest): return crestBase + crest
        case .gate(let gate): return gateBase + gate
        case .shard(let shard): return shardBase + shard
        case .spoke: return tubeID
        }
    }

    /// The code-split pickables of `snapshot` (research D2; see the file header): frame 0 and disk 1 whole, then per
    /// coded part its pieces through `PickShape.codedMesh(_:codes:scale:)`, in the snapshot's part order. A code
    /// with no triangle and an index that does not fit its id block give no pickable; a part whose coding failed
    /// follows the fallback of the file header.
    ///
    /// Range: a snapshot compiled from `level`; at most 33 pickables measured over the curriculum (research D0).
    /// Cost: O(Σ coded part vertices) for the codes plus the reference shapes of `WaveglassPartCodes`, and one pass
    /// over a part's triangles per piece. Deterministic.
    public static func pickables(_ snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .frame:
                out.append(Pickable(id: frameID, shape: .mesh(part.mesh)))
            case .disk:
                out.append(Pickable(id: diskID, shape: .mesh(part.mesh)))
            case .rim, .lens, .gates, .shards:
                for piece in pieces(part, snapshot: snapshot, level: level) {
                    guard let shape = shape(piece, box: false) else { continue }
                    out.append(Pickable(id: piece.id, shape: shape))
                }
            }
        }
        return out
    }

    /// The pickables of the accessibility element frames (FR-R03G0906-008): every dial, crest, gate and shard piece of
    /// ``pickables(_:level:)`` as the `.box` of `PickShape.codedBox(_:codes:scale:)` (lift L1a) with the same id; no
    /// frame, disk or tube. A code with no vertex gives no box (the element is then hidden). Never hand these to the
    /// picker (they overlap).
    ///
    /// Range: a snapshot compiled from `level`; at most 12 + 12 + 12 + 24 pickables. Cost: as ``pickables(_:level:)``.
    /// Deterministic.
    public static func elementPickables(_ snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .frame, .disk:
                continue
            case .rim, .lens, .gates, .shards:
                for piece in pieces(part, snapshot: snapshot, level: level) where piece.id != tubeID {
                    guard let shape = shape(piece, box: true) else { continue }
                    out.append(Pickable(id: piece.id, shape: shape))
                }
            }
        }
        return out
    }

    /// The piece under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera` (research D2).
    ///
    /// Uses the shared `ScenePicker.touchHit` over `pickables` (``pickables(_:level:)`` of `snapshot`): the radius
    /// raised to 22 (22 when not finite), the nearest surface hit in depth, a refused pick as a miss, then with the
    /// touch inside the viewport the mesh screen fallback over every id from 20 up (crests, dials, gates, shards; not
    /// the frame, the disk or the tube). The id is then named: 0 `.frame`, 1 `.disk`, 10 the spoke
    /// ``spoke(nearest:)`` of the hit point, a crest, dial, gate or shard of the level its control. Anything else, an
    /// index outside the level or the snapshot's crests, and a miss are `.none`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test (once per touch-down); the
    /// fallback adds one projection per eligible vertex and O(triangles) 2-D tests. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot,
                            touchRadius: Double) -> PolarPick {
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in id >= crestBase }
        guard let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                             touchRadius: touchRadius, fallbackEligible: eligible) else {
            return .none
        }
        return classify(hit.id, point: hit.point, level: level, snapshot: snapshot)
    }

    /// The spoke 0 … 23 nearest `point`'s angle about the z axis (spec §Edge Cases "Which crest"): the nearest of the
    /// 24 spoke points (r cos 2πs/24, r sin 2πs/24, z) at the point's own radius r and depth z, through the shared
    /// `SceneNearest.index(of:among:)` (ties to the lower spoke).
    ///
    /// Range: nil for a point that is not finite or that lies on the axis (x² + y² below
    /// `WaveglassPartCodes.axisGuard`); otherwise 0 … 23. Cost: O(24). Deterministic.
    public static func spoke(nearest point: Vec3) -> Int? {
        guard point.isFinite else { return nil }
        let squared: Double = point.x * point.x + point.y * point.y
        guard squared >= WaveglassPartCodes.axisGuard else { return nil }
        let radius: Double = squared.squareRoot()
        let spokes: Int = PolarWaveglassLevel.spokes
        var points: [Vec3] = []
        points.reserveCapacity(spokes)
        for spoke in 0..<spokes {
            let angle: Double = 2 * Double.pi * Double(spoke) / Double(spokes)
            points.append(Vec3(radius * cos(angle), radius * sin(angle), point.z))
        }
        return SceneNearest.index(of: point, among: points)
    }

    /// Research D3: the twist ring of lens `lens` as seen through `camera` in a `viewport` (w × h points), or nil.
    ///
    /// The shared `RingTwist(centre:axis:radius:camera:viewport:minimumExtent:)` about +z (``twistAxis``), centred on
    /// the hub `PolarWaveglassSceneCompiler.hubCentre(lens, lenses:, reach:)`, radius 0.28 (``twistRadius``). Nil
    /// (the caller then uses screen +x travel) for a lens outside the level and in the shared initializer's cases: a
    /// viewport that is not finite and positive, a centre behind the camera, the dial seen edge-on or a circle smaller
    /// than `minimumExtent` on screen (9.0 … 46.3 points at the authored view, research D0). The caller applies
    /// `usable(at:touchRadius:)` for the touch-down point.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points). Cost: five projections, O(lenses).
    /// Deterministic.
    public static func twist(lens: Int, level: PolarWaveglassLevel, viewport: Vec2, camera: OrbitCamera,
                             minimumExtent: Double) -> RingTwist? {
        guard lens >= 0, lens < level.lenses.count else { return nil }
        let centre: Vec3 = PolarWaveglassSceneCompiler.hubCentre(lens, lenses: level.lenses.count,
                                                                 reach: PolarWaveglassSceneCompiler.reach(level))
        return RingTwist(centre: centre, axis: twistAxis, radius: twistRadius, camera: camera, viewport: viewport,
                         minimumExtent: minimumExtent)
    }

    /// The shared flow's target of `pick` at `setting` (research D1): a steppable dial (`PolarWaveglassRim.stepped(
    /// level, setting, variable:, direction: 1)` not nil) `.control(.dial(v), twist: nil, limit: 1)` (the interaction
    /// fills in the twist ring), a fixed dial `.control(.dial(v), twist: nil, limit: 0)` (a tap selects it, a drag is
    /// blocked once and orbits), a crest, gate or shard `.selectable`, a tube spoke `.selectable(.spoke(s))` (the
    /// interaction reads it without selecting), the disk and the frame `.blocker`, `.none` `.empty`. A dial, crest,
    /// gate, shard or spoke outside the level or `snapshot` is `.empty`.
    ///
    /// Range: any pick and setting. Cost: O(1), plus one `stepped` for a dial. Deterministic.
    public static func target(_ pick: PolarPick, level: PolarWaveglassLevel, setting: PolarSetting,
                              snapshot: PolarSceneSnapshot) -> TwistTarget<PolarControl> {
        switch pick {
        case .control(let control):
            guard isControl(control, level: level, snapshot: snapshot) else { return .empty }
            if case .dial(let variable) = control {
                let limit: Int = isSteppable(variable, level: level, setting: setting) ? 1 : 0
                return .control(.dial(variable), twist: nil, limit: limit)
            }
            return .selectable(control)
        case .spoke(let spoke):
            guard isControl(.spoke(spoke), level: level, snapshot: snapshot) else { return .empty }
            return .selectable(.spoke(spoke))
        case .disk, .frame:
            return .blocker
        case .none:
            return .empty
        }
    }

    // MARK: - Helpers

    /// The id offset of `dial` within a lens: twist 0, petals 1, amplitude 2. Cost: O(1).
    static func dialSlot(_ dial: PolarDial) -> Int {
        switch dial {
        case .twist: return 0
        case .petals: return 1
        case .amplitude: return 2
        }
    }

    /// True when `control` names a piece of `level` and `snapshot`: a dial of a lens, a crest of the snapshot's rim,
    /// a gate, a shard or a spoke 0 … 23. Cost: O(1).
    static func isControl(_ control: PolarControl, level: PolarWaveglassLevel, snapshot: PolarSceneSnapshot) -> Bool {
        switch control {
        case .dial(let variable): return isDial(variable, level: level)
        case .crest(let crest): return crest >= 0 && crest < snapshot.rim.crests.count
        case .gate(let gate): return gate >= 0 && gate < level.gates.count
        case .shard(let shard): return shard >= 0 && shard < level.shards.count
        case .spoke(let spoke): return spoke >= 0 && spoke < PolarWaveglassLevel.spokes
        }
    }

    /// True when `variable` names a lens of `level`. Cost: O(1).
    static func isDial(_ variable: PolarVariable, level: PolarWaveglassLevel) -> Bool {
        variable.lens >= 0 && variable.lens < level.lenses.count
    }

    /// True when `variable` can step at `setting`: `PolarWaveglassRim.stepped(level, setting, variable:, direction:
    /// 1)` is not nil. Cost: O(|allowed| + lenses). Deterministic.
    static func isSteppable(_ variable: PolarVariable, level: PolarWaveglassLevel, setting: PolarSetting) -> Bool {
        PolarWaveglassRim.stepped(level, setting, variable: variable, direction: 1) != nil
    }

    /// True when `variable` is fixed by the level itself (a petal or amplitude list of one entry, a twist that is not
    /// adjustable); false for an adjustable dial and for a dial outside the level. Cost: O(1).
    static func isFixed(_ variable: PolarVariable, level: PolarWaveglassLevel) -> Bool {
        guard isDial(variable, level: level) else { return false }
        let lens: PolarWaveglassLevel.Lens = level.lenses[variable.lens]
        switch variable.dial {
        case .petals: return !lens.petalsAdjustable
        case .amplitude: return !lens.amplitudeAdjustable
        case .twist: return !lens.twistAdjustable
        }
    }

    /// The pick named by pickable id `id` with its world point within `level` and `snapshot` (the file header).
    /// Cost: O(1), plus the spoke rule for a tube hit. Deterministic.
    static func classify(_ id: Int, point: Vec3, level: PolarWaveglassLevel,
                         snapshot: PolarSceneSnapshot) -> PolarPick {
        let control: PolarControl
        switch id {
        case frameID:
            return .frame
        case diskID:
            return .disk
        case tubeID:
            guard let spoke = spoke(nearest: point) else { return .none }
            return .spoke(spoke)
        case crestBase..<lensBase:
            control = .crest(id - crestBase)
        case lensBase..<gateBase:
            let offset: Int = id - lensBase
            let dial: PolarDial
            switch offset % lensStride {
            case 0: dial = .twist
            case 1: dial = .petals
            case 2: dial = .amplitude
            default: return .none
            }
            control = .dial(PolarVariable(lens: offset / lensStride, dial: dial))
        case gateBase..<shardBase:
            control = .gate(id - gateBase)
        case shardBase..<(shardBase + itemBlock):
            control = .shard(id - shardBase)
        default:
            return .none
        }
        return isControl(control, level: level, snapshot: snapshot) ? .control(control) : .none
    }

    /// The pieces of a lens, rim, gates or shards part (the file header's table), cut from its coded copy
    /// (`WaveglassPartCodes.coded`); for a part whose coding failed, the fallback pieces of the whole part (code 0 of
    /// `VertexCode.uncoded`, as `WaveglassPartCodes.codedParts` keeps it).
    /// An index that does not fit its id block is left out. Cost: O(part vertices) plus the reference shapes.
    /// Deterministic.
    static func pieces(_ part: PolarScenePart, snapshot: PolarSceneSnapshot,
                       level: PolarWaveglassLevel) -> [Piece] {
        let coded: Mesh?
        do throws(WaveglassLookError) {
            coded = try WaveglassPartCodes.coded(part, snapshot: snapshot, level: level)
        } catch {
            coded = nil
        }
        switch part.kind {
        case .frame, .disk:
            return []
        case .lens:
            let lens: Int = part.index
            guard lens >= 0, lens < level.lenses.count, lensStride * lens < gateBase - lensBase else { return [] }
            let base: Int = lensBase + lensStride * lens
            let scale: Int = WaveglassPartCodes.lensScale
            guard let coded else {
                return [Piece(id: base, mesh: VertexCode.uncoded(part.mesh), codes: 0...0, scale: scale)]
            }
            return [Piece(id: base, mesh: coded, codes: 0...1, scale: scale),
                    Piece(id: base + 1, mesh: coded, codes: 2...2, scale: scale),
                    Piece(id: base + 2, mesh: coded, codes: 3...3, scale: scale)]
        case .rim:
            let scale: Int = WaveglassPartCodes.rimScale
            guard let coded else {
                return [Piece(id: tubeID, mesh: VertexCode.uncoded(part.mesh), codes: 0...0, scale: scale)]
            }
            var out: [Piece] = [Piece(id: tubeID, mesh: coded, codes: 0...0, scale: scale)]
            for crest in 0..<min(snapshot.rim.crests.count, crestBlock) {
                out.append(Piece(id: crestBase + crest, mesh: coded, codes: (crest + 1)...(crest + 1), scale: scale))
            }
            return out
        case .gates:
            return items(coded, whole: part.mesh, count: level.gates.count, base: gateBase,
                         scale: WaveglassPartCodes.gateScale)
        case .shards:
            return items(coded, whole: part.mesh, count: level.shards.count, base: shardBase,
                         scale: WaveglassPartCodes.shardScale)
        }
    }

    /// The pieces of a gates or shards part: item k is code k + 1 of `coded` (id `base` + k, k < 100); with the
    /// coding failed (`coded` nil), the whole part as item 0 when `count` is 1, else nothing. Cost: O(count).
    static func items(_ coded: Mesh?, whole: Mesh, count: Int, base: Int, scale: Int) -> [Piece] {
        guard let coded else {
            return count == 1 ? [Piece(id: base, mesh: VertexCode.uncoded(whole), codes: 0...0, scale: scale)] : []
        }
        var out: [Piece] = []
        for item in 0..<min(max(count, 0), itemBlock) {
            out.append(Piece(id: base + item, mesh: coded, codes: (item + 1)...(item + 1), scale: scale))
        }
        return out
    }

    /// The pick shape of `piece`: its coded sub-mesh (`PickShape.codedMesh`, lift L1b) or, with `box`, the box of
    /// its coded vertices (`PickShape.codedBox`, lift L1a). Nil when no triangle carries the code. Cost: O(triangles).
    /// Deterministic.
    static func shape(_ piece: Piece, box: Bool) -> PickShape? {
        if box { return PickShape.codedBox(piece.mesh, codes: piece.codes, scale: piece.scale) }
        return PickShape.codedMesh(piece.mesh, codes: piece.codes, scale: piece.scale)
    }
}
