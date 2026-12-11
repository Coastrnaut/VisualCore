// PolarWaveglassScene — feature R03-G09-04 T-R03G0904-007 (agent A) (FR-R03G0904-001 … 012; data-model.md; research
// D3 … D5; contract specs/r03-g09-04-procedural-geometry-scene-compiler/contracts/scene.md). The value types of a
// compiled Polar Waveglass scene: the part kinds and colour roles, one world-space part, the rim, lens, gate and shard
// records, the tier detail table, the scene errors and the immutable scene snapshot with its bounding sphere.
//
// A snapshot is a pure value: the parts of one (level, setting, tier) in the order frame 0, disk 0, rim 0,
// lens 0 … L − 1, gates 0, shards 0 (only when the level has a shard); each mesh already in world coordinates
// (identity model matrix); the rim's 24 radii and crest spokes (`PolarWaveglassRim.readout`); per lens its three
// dials and which of them may turn; per gate the rim radius on its spoke, whether the spoke is a crest and whether the
// gate holds; per shard its swept interval and whether it meets the band; the judgement text
// (`PolarWaveglassRim.judge(level, setting).canonicalText`); the detail row actually used (at least the requested
// tier); the batch plan's vertex and draw-call counts; the bounding sphere of every part position
// (`MeshBounds.sphere(enclosing:)`); and the scene digest of research D4, computed when read. Nothing here reads
// time, randomness, GPU state or UIKit.
import PolarWaveglassCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the six cases; parts are ordered frame, disk, rim, lenses, gates, shards (only when the level has a shard).
/// Cost: O(1). Deterministic.
public enum PolarPartKind: String, Sendable, CaseIterable {
    /// The frame: a hub at the disk's centre and one spoke mark per spoke outside the largest reachable rim, merged.
    case frame
    /// The disk: the rim's outline extruded to a thickness of 0.10.
    case disk
    /// The rim: a closed tube along the outline and one bead per crest spoke, merged.
    case rim
    /// One lens: its centre (sphere) or lock (cube), twist pointer, petal marks and amplitude marks, merged.
    case lens
    /// Every gate's post on its spoke, merged.
    case gates
    /// Every shard's band over its sector, merged.
    case shards
}

/// The flat colour role a part is drawn with: one per part kind (spec clarification 5; the drawing owns the colours).
///
/// Range: the six cases below. Cost: O(1). Deterministic.
public enum PolarColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the frame part.
    case frame
    /// The colour of the disk part.
    case disk
    /// The colour of the rim part.
    case rim
    /// The colour of every lens part.
    case lens
    /// The colour of the gates part.
    case gates
    /// The colour of the shards part.
    case shards
}

/// What the scene records of the rim: its 24 radii and its crest spokes.
///
/// Range: `radii` 24 entries, `radii == PolarWaveglassRim.radii(level, setting)`, each 1 … 511 for a board of a
/// valid level; `crests` the readout's crest spokes, ascending, each 0 … 23. Cost: O(1) to read. Deterministic.
public struct PolarRimRecord: Sendable, Equatable {
    /// The rim radius on spokes 0 … 23, in radius units (1/64 world unit).
    public let radii: [Int]
    /// The crest spokes (strictly above both cyclic neighbours), ascending.
    public let crests: [Int]

    /// A record; values are not checked (the compiler builds every record from the rim). Cost: O(1).
    init(radii: [Int], crests: [Int]) {
        self.radii = radii
        self.crests = crests
    }
}

/// What the scene records of one lens: its three dials at the setting and which of them may turn.
///
/// Range: `lens` 0 ..< lenses; `petals` 1 … 6 (`setting.petals[lens]`); `amplitude` 1 … 4
/// (`setting.amplitudes[lens]`); `twist` 0 … 23 (`setting.twists[lens]`); `petalsAdjustable` iff the lens has more
/// than one allowed petal count, `amplitudeAdjustable` iff more than one allowed amplitude, `twistAdjustable` the
/// level's flag. Cost: O(1). Deterministic.
public struct PolarLensRecord: Sendable, Equatable {
    /// The lens index.
    public let lens: Int
    /// The petal count at the scene's setting.
    public let petals: Int
    /// The amplitude at the scene's setting.
    public let amplitude: Int
    /// The twist at the scene's setting, 0 … 23.
    public let twist: Int
    /// Whether the petal dial turns (more than one allowed petal count).
    public let petalsAdjustable: Bool
    /// Whether the amplitude dial turns (more than one allowed amplitude).
    public let amplitudeAdjustable: Bool
    /// Whether the twist dial turns.
    public let twistAdjustable: Bool

    /// A record; values are not checked (the compiler builds every record from the level and setting). Cost: O(1).
    init(lens: Int, petals: Int, amplitude: Int, twist: Int, petalsAdjustable: Bool, amplitudeAdjustable: Bool,
         twistAdjustable: Bool) {
        self.lens = lens
        self.petals = petals
        self.amplitude = amplitude
        self.twist = twist
        self.petalsAdjustable = petalsAdjustable
        self.amplitudeAdjustable = amplitudeAdjustable
        self.twistAdjustable = twistAdjustable
    }
}

/// What the scene records of one gate: its window, the rim radius on its spoke, whether the spoke is a crest and
/// whether the gate holds.
///
/// Range: `gate` 0 ..< gates (level order); `spoke` 0 … 23; 1 ≤ `lo` ≤ `hi` ≤ 511; `radius` the rim radius on the
/// spoke; `crest` iff the spoke is a crest of the readout; `holds` iff `crest` and `lo` ≤ `radius` ≤ `hi`. Cost:
/// O(1). Deterministic.
public struct PolarGateRecord: Sendable, Equatable {
    /// The gate's level index.
    public let gate: Int
    /// The gate's spoke, 0 … 23.
    public let spoke: Int
    /// The window's lowest radius.
    public let lo: Int
    /// The window's highest radius.
    public let hi: Int
    /// The rim radius on the gate's spoke at the scene's setting.
    public let radius: Int
    /// Whether the gate's spoke is a crest of the rim.
    public let crest: Bool
    /// Whether the gate holds: a crest inside its window.
    public let holds: Bool

    /// A record; values are not checked (the compiler builds every record from the rim). Cost: O(1).
    init(gate: Int, spoke: Int, lo: Int, hi: Int, radius: Int, crest: Bool, holds: Bool) {
        self.gate = gate
        self.spoke = spoke
        self.lo = lo
        self.hi = hi
        self.radius = radius
        self.crest = crest
        self.holds = holds
    }
}

/// What the scene records of one shard: its band, the interval its sector sweeps and whether they meet.
///
/// Range: `shard` 0 ..< shards (level order); `sector` 0 … 23; 1 ≤ `lo` ≤ `hi` ≤ 511; `low` … `high` the readout's
/// sweep of the shard (`readout.sweeps[shard]`); `crossed` iff `low` ≤ `hi` and `lo` ≤ `high`. Cost: O(1).
/// Deterministic.
public struct PolarShardRecord: Sendable, Equatable {
    /// The shard's level index.
    public let shard: Int
    /// The shard's sector, 0 … 23 (between spokes sector and sector + 1 mod 24).
    public let sector: Int
    /// The band's lowest radius.
    public let lo: Int
    /// The band's highest radius.
    public let hi: Int
    /// The lowest radius the sector sweeps at the scene's setting.
    public let low: Int
    /// The highest radius the sector sweeps at the scene's setting.
    public let high: Int
    /// Whether the swept interval meets the band.
    public let crossed: Bool

    /// A record; values are not checked (the compiler builds every record from the rim). Cost: O(1).
    init(shard: Int, sector: Int, lo: Int, hi: Int, low: Int, high: Int, crossed: Bool) {
        self.shard = shard
        self.sector = sector
        self.lo = lo
        self.hi = hi
        self.low = low
        self.high = high
        self.crossed = crossed
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is the lens index for a lens part and 0 for every other kind; the mesh validates closed. Cost:
/// holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal parts.
public struct PolarScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: PolarPartKind
    /// The lens (lens) or 0 (frame, disk, rim, gates, shards).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: PolarColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: PolarPartKind, index: Int, role: PolarColorRole, mesh: Mesh) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
    }
}

/// One row of the tier detail table (research D5): the tessellation used for a quality tier. Spoke points, crest
/// beads, posts, bands, lens marks and parts are never dropped; only their tessellation changes.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct PolarSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Outline samples per sector of the disk and rim, and arc steps of every shard band (8, 6, 4, 2).
    public let samples: Int
    /// Sides around the rim tube (12, 10, 8, 6).
    public let tubeSides: Int
    /// Hemisphere arc steps of every sphere: hub, crest beads, lens centres and sphere marks (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Hemisphere arc steps of every capsule: spoke marks, twist pointers and gate posts (4, 3, 3, 2).
    public let capsuleSegments: Int
    /// Bevel steps of every bevelled box: lens locks and cube marks (3, 2, 2, 1).
    public let bevelSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D5; spec clarification 3). Cost: O(1). Deterministic.
    public static let table: [PolarSceneDetail] = [
        PolarSceneDetail(tier: 0, samples: 8, tubeSides: 12, sphereSegments: 6, capsuleSegments: 4, bevelSegments: 3),
        PolarSceneDetail(tier: 1, samples: 6, tubeSides: 10, sphereSegments: 5, capsuleSegments: 3, bevelSegments: 2),
        PolarSceneDetail(tier: 2, samples: 4, tubeSides: 8, sphereSegments: 4, capsuleSegments: 3, bevelSegments: 2),
        PolarSceneDetail(tier: 3, samples: 2, tubeSides: 6, sphereSegments: 3, capsuleSegments: 2, bevelSegments: 1),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g09.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D6 (tier, then the board
/// test with the first failing reason). Cost: O(1). Deterministic: equal inputs give equal errors. Its
/// `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum PolarWaveglassSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The setting is not a board of the level (`PolarWaveglassPuzzle.isBoard` false); the reason is the first
    /// failing check: "petals count", "amplitude count", "twist count", then per lens "petals <i>",
    /// "amplitude <i>" or "twist <i>".
    case setting(reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g09.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g09.scene"
    }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: `parts` ordered frame, disk, rim, lenses 0 … L − 1, gates, shards (only when the level has a shard);
/// `lenses` one record per lens, `gates` one per gate, `shards` one per shard, all in level order; `detailTier` in
/// `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Wave mathematics" budget; `boundsRadius`
/// ≥ 0. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs give equal snapshots on every platform.
public struct PolarSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`PolarWaveglassLevel.fingerprint`).
    public let levelFingerprint: String
    /// The setting the scene shows: a board of the level.
    public let setting: PolarSetting
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: frame, disk, rim, lenses, gates, then shards (when present).
    public let parts: [PolarScenePart]
    /// The rim's radii and crest spokes.
    public let rim: PolarRimRecord
    /// One record per lens in level order.
    public let lenses: [PolarLensRecord]
    /// One record per gate in level order.
    public let gates: [PolarGateRecord]
    /// One record per shard in level order (empty when the level has no shard).
    public let shards: [PolarShardRecord]
    /// The judgement text, `PolarWaveglassRim.judge(level, setting).canonicalText`.
    public let judgement: String
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The scene digest (research D4): SHA-256 hex of the UTF-8 text "pw-scene 1\n<tier> <detailTier>\n", one line
    /// per part "<kind> <index> <mesh digest> <records>\n" (records decimal integers joined by ","; booleans 0/1; the
    /// frame has none), then "judgement <text>\n". Records per part: disk the 24 radii; rim the 24 radii, ";", the
    /// crests; lens i "i,petals,amplitude,twist,p,a,t"; gates "gate,spoke,lo,hi,radius,crest,holds" per gate joined
    /// by ";"; shards "shard,sector,lo,hi,low,high,crossed" per shard joined by ";".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        PolarWaveglassSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts, rim: rim,
                                           lenses: lenses, gates: gates, shards: shards, judgement: judgement)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, setting: PolarSetting, tier: Int, detailTier: Int, parts: [PolarScenePart],
         rim: PolarRimRecord, lenses: [PolarLensRecord], gates: [PolarGateRecord], shards: [PolarShardRecord],
         judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.rim = rim
        self.lenses = lenses
        self.gates = gates
        self.shards = shards
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
