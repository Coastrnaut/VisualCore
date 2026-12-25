// StandingWaveGardenScene — feature R03-G10-04 T-R03G1004-008 (agent A) (FR-R03G1004-001 … 012; data-model.md;
// research D3 … D5; contract specs/r03-g10-04-procedural-geometry-scene-compiler/contracts/scene.md). The value types
// of a compiled Standing Wave Garden scene: the part kinds and colour roles, one world-space part, the bed, wall,
// seed and thorn records, the tier detail table, the scene errors and the immutable scene snapshot with its bounding
// sphere.
//
// A snapshot is a pure value: the parts of one (level, setting, tier) in the order frame 0, membrane 0 … B − 1,
// wall 0 … W − 1, seeds 0, sockets 0, thorns 0 (only when the level has a thorn); each mesh already in world
// coordinates (identity model matrix); per bed its bounds, mode, amplitude and whether the mode may change
// (`StandingWaveGardenField.readout(level, setting).beds`); per wall its position and whether it may move; per seed
// its place, height and whether it lies in its socket; per thorn its seed's swept interval and whether it meets the
// band; the judgement text (`StandingWaveGardenField.judge(level, setting).canonicalText`); the detail row actually
// used (at least the requested tier); the batch plan's vertex and draw-call counts; the bounding sphere of every part
// position (`MeshBounds.sphere(enclosing:)`); and the scene digest of research D4, computed when read. Nothing here
// reads time, randomness, GPU state or UIKit.
import StandingWaveGardenCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the six cases; parts are ordered frame, membranes, walls, seeds, sockets, thorns (only when the level has a
/// thorn). Cost: O(1). Deterministic.
public enum GardenPartKind: String, Sendable, CaseIterable {
    /// The frame: the two end posts, the ground line and one mark per allowed position of every adjustable wall.
    case frame
    /// One bed's membrane: a strip through its cell heights and its column of mode marks, merged.
    case membrane
    /// One wall's post: a capsule when it may move, a bevelled box (a lock) when fixed.
    case wall
    /// Every seed's bead and, when its height is not 0, its rise, merged.
    case seeds
    /// Every seed's socket post, merged.
    case sockets
    /// Every thorn's band, merged.
    case thorns
}

/// The flat colour role a part is drawn with: one per part kind (spec clarification 5; the drawing owns the colours).
///
/// Range: the six cases below. Cost: O(1). Deterministic.
public enum GardenColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the frame part.
    case frame
    /// The colour of every membrane part.
    case membrane
    /// The colour of every wall part.
    case wall
    /// The colour of the seeds part.
    case seed
    /// The colour of the sockets part.
    case socket
    /// The colour of the thorns part.
    case thorn
}

/// What the scene records of one bed: its bounds, mode and amplitude at the setting and whether the mode may change.
///
/// Range: `bed` 0 ..< beds; 0 ≤ `left` < `right` ≤ width with `right − left` ≥ 2; `mode` 1 … 6; `amplitude` 1 … 4;
/// all equal to `readout.beds[bed]`; `modeAdjustable` iff the bed has more than one allowed mode. Cost: O(1).
/// Deterministic.
public struct GardenBedRecord: Sendable, Equatable {
    /// The bed index, left to right.
    public let bed: Int
    /// The left boundary: 0 or the position of the wall on the left.
    public let left: Int
    /// The right boundary: the position of the wall on the right or the width.
    public let right: Int
    /// The mode at the scene's setting.
    public let mode: Int
    /// The bed's amplitude (fixed by the level).
    public let amplitude: Int
    /// Whether the mode dial turns (more than one allowed mode).
    public let modeAdjustable: Bool

    /// A record; values are not checked (the compiler builds every record from the field). Cost: O(1).
    init(bed: Int, left: Int, right: Int, mode: Int, amplitude: Int, modeAdjustable: Bool) {
        self.bed = bed
        self.left = left
        self.right = right
        self.mode = mode
        self.amplitude = amplitude
        self.modeAdjustable = modeAdjustable
    }
}

/// What the scene records of one wall: its position at the setting and whether it may move.
///
/// Range: `wall` 0 ..< walls; `position` 2 … width − 2 (`setting.walls[wall]`); `adjustable` iff the wall has more
/// than one allowed position. Cost: O(1). Deterministic.
public struct GardenWallRecord: Sendable, Equatable {
    /// The wall index, left to right.
    public let wall: Int
    /// The wall's position at the scene's setting.
    public let position: Int
    /// Whether the wall dial moves (more than one allowed position).
    public let adjustable: Bool

    /// A record; values are not checked (the compiler builds every record from the setting). Cost: O(1).
    init(wall: Int, position: Int, adjustable: Bool) {
        self.wall = wall
        self.position = position
        self.adjustable = adjustable
    }
}

/// What the scene records of one seed: its place and height at the setting, its socket and whether it lies in it.
///
/// Range: `seed` 0 ..< seeds (level order); `position` 1 … width − 1; `place` the readout's text "bed<b>" or
/// "wall<i>"; `height` −64 … 64 (`readout.heights[seed]`); `lo` ≤ `hi` the socket; `inSocket` iff `lo` ≤ `height` ≤
/// `hi`. Cost: O(1). Deterministic.
public struct GardenSeedRecord: Sendable, Equatable {
    /// The seed's level index.
    public let seed: Int
    /// The seed's position along the garden, in cells.
    public let position: Int
    /// Where the seed stands: `GardenPlace.text` of the readout ("bed<b>" or "wall<i>").
    public let place: String
    /// The seed's height at the scene's setting, in height units (1/32 world unit).
    public let height: Int
    /// The socket's lowest height.
    public let lo: Int
    /// The socket's highest height.
    public let hi: Int
    /// Whether the height lies in the socket.
    public let inSocket: Bool

    /// A record; values are not checked (the compiler builds every record from the readout). Cost: O(1).
    init(seed: Int, position: Int, place: String, height: Int, lo: Int, hi: Int, inSocket: Bool) {
        self.seed = seed
        self.position = position
        self.place = place
        self.height = height
        self.lo = lo
        self.hi = hi
        self.inSocket = inSocket
    }
}

/// What the scene records of one thorn: its band, the interval its seed sweeps and whether they meet.
///
/// Range: `thorn` 0 ..< thorns (level order); `seed` 0 ..< seeds; `lo` ≤ `hi` the band; `low` … `high` the readout's
/// sweep (`readout.sweeps[thorn]`, min(0, h) … max(0, h)); `snagged` iff `low` ≤ `hi` and `lo` ≤ `high`. Cost: O(1).
/// Deterministic.
public struct GardenThornRecord: Sendable, Equatable {
    /// The thorn's level index.
    public let thorn: Int
    /// The seed whose rise the thorn guards.
    public let seed: Int
    /// The band's lowest height.
    public let lo: Int
    /// The band's highest height.
    public let hi: Int
    /// The lowest height the seed's rise sweeps at the scene's setting.
    public let low: Int
    /// The highest height the seed's rise sweeps at the scene's setting.
    public let high: Int
    /// Whether the swept interval meets the band.
    public let snagged: Bool

    /// A record; values are not checked (the compiler builds every record from the readout). Cost: O(1).
    init(thorn: Int, seed: Int, lo: Int, hi: Int, low: Int, high: Int, snagged: Bool) {
        self.thorn = thorn
        self.seed = seed
        self.lo = lo
        self.hi = hi
        self.low = low
        self.high = high
        self.snagged = snagged
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is the bed index for a membrane part, the wall index for a wall part and 0 for every other kind;
/// the mesh validates closed. Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give
/// bit-equal parts.
public struct GardenScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: GardenPartKind
    /// The bed (membrane), the wall (wall) or 0 (frame, seeds, sockets, thorns).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: GardenColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: GardenPartKind, index: Int, role: GardenColorRole, mesh: Mesh) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
    }
}

/// One row of the tier detail table (research D5): the tessellation used for a quality tier. Cell points, seeds,
/// sockets, thorns, wall marks, mode marks and parts are never dropped; only their tessellation changes.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared builders' ranges (strip sides 4 … 256, bevel
/// segments 1 … 16, sphere and capsule segments ≥ 2). Cost: O(1). Deterministic: the table is constant.
public struct GardenSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Sides around every membrane strip's elliptical section (12, 10, 8, 6).
    public let stripSides: Int
    /// Hemisphere arc steps of every sphere: wall marks, sphere mode marks and seed beads (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Hemisphere arc steps of every capsule: ground line, adjustable walls, seed rises and socket posts (4, 3, 3, 2).
    public let capsuleSegments: Int
    /// Bevel steps of every bevelled box: end posts, fixed walls, cube mode marks and thorn bands (3, 2, 2, 1).
    public let bevelSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D5; spec clarification 3). Cost: O(1). Deterministic.
    public static let table: [GardenSceneDetail] = [
        GardenSceneDetail(tier: 0, stripSides: 12, sphereSegments: 6, capsuleSegments: 4, bevelSegments: 3),
        GardenSceneDetail(tier: 1, stripSides: 10, sphereSegments: 5, capsuleSegments: 3, bevelSegments: 2),
        GardenSceneDetail(tier: 2, stripSides: 8, sphereSegments: 4, capsuleSegments: 3, bevelSegments: 2),
        GardenSceneDetail(tier: 3, stripSides: 6, sphereSegments: 3, capsuleSegments: 2, bevelSegments: 1),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g10.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D6 (tier, then the board
/// test with the first failing reason). Cost: O(1). Deterministic: equal inputs give equal errors. Its
/// `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum StandingWaveGardenSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The setting is not a board of the level (`StandingWaveGardenPuzzle.isBoard` false); the reason is the first
    /// failing check: "walls count", "modes count", then per wall in index order "wall <i>" (not in its allowed
    /// list), then per bed in index order "mode <b>" (not in its allowed list).
    case setting(reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g10.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g10.scene"
    }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: `parts` ordered frame, membranes 0 … B − 1, walls 0 … W − 1, seeds, sockets, thorns (only when the level
/// has a thorn); `beds` one record per bed, `walls` one per wall, `seeds` one per seed, `thorns` one per thorn, all in
/// level order; `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Wave
/// mathematics" budget; `boundsRadius` ≥ 0. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs
/// give equal snapshots on every platform.
public struct GardenSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`StandingWaveGardenLevel.fingerprint`).
    public let levelFingerprint: String
    /// The setting the scene shows: a board of the level.
    public let setting: GardenSetting
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: frame, membranes, walls, seeds, sockets, then thorns (when present).
    public let parts: [GardenScenePart]
    /// One record per bed, left to right.
    public let beds: [GardenBedRecord]
    /// One record per wall, left to right.
    public let walls: [GardenWallRecord]
    /// One record per seed in level order.
    public let seeds: [GardenSeedRecord]
    /// One record per thorn in level order (empty when the level has no thorn).
    public let thorns: [GardenThornRecord]
    /// The judgement text, `StandingWaveGardenField.judge(level, setting).canonicalText`.
    public let judgement: String
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double
    /// The level's width in cells: the frame's record in the digest.
    let width: Int

    /// The scene digest (research D4): SHA-256 hex of the UTF-8 text "swg-scene 1\n<tier> <detailTier>\n", one line
    /// per part "<kind> <index> <mesh digest> <records>\n" (records decimal integers joined by ","; booleans 0/1),
    /// then "judgement <text>\n". Records per part: frame "<width>"; membrane b
    /// "b,left,right,mode,amplitude,modeAdjustable"; wall i "i,position,adjustable"; seeds one group
    /// "seed,position,place,height,lo,hi,inSocket" per seed joined by ";" (place the text "bed<b>" or "wall<i>");
    /// sockets the empty text; thorns one group "thorn,seed,lo,hi,low,high,snagged" per thorn joined by ";".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        StandingWaveGardenSceneCompiler.digest(tier: tier, detailTier: detailTier, width: width, parts: parts,
                                               beds: beds, walls: walls, seeds: seeds, thorns: thorns,
                                               judgement: judgement)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, setting: GardenSetting, tier: Int, detailTier: Int, parts: [GardenScenePart],
         beds: [GardenBedRecord], walls: [GardenWallRecord], seeds: [GardenSeedRecord], thorns: [GardenThornRecord],
         judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double,
         width: Int) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.beds = beds
        self.walls = walls
        self.seeds = seeds
        self.thorns = thorns
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
        self.width = width
    }
}
