// BesselFountainScene — feature R03-G07-04 T-R03G0704-004 (agent B) (FR-R03G0704-001 … 008, 011, 012;
// data-model.md; research D1 … D9; contract specs/r03-g07-04-procedural-geometry-scene-compiler/contracts/scene.md).
// The value types of a compiled Bessel Fountain scene: the part kinds and colour roles, one world-space part, the
// crown and lid records, the tier detail table, the scene errors and the immutable scene snapshot with its bounding
// sphere.
//
// A snapshot is a pure value: the parts of one (level, setting, tier) in the order basin 0, fountain 0, crowns 0,
// lids 0 (only when the level has a lid), emitter 0 … N − 1 (slot order), pump 0; each mesh already in world
// coordinates (identity model matrix); the ring heights 0 … R (`BesselFountainBasin.heights`); per crown its ring,
// window, height and whether it is passed, per lid its span, ceiling and whether the fountain touches it
// (`BesselFountainBasin.judge`); the pump and its use; the detail row actually used (at least the requested tier);
// the batch plan's vertex and draw-call counts; the bounding sphere of every part position
// (`MeshBounds.sphere(enclosing:)`); and the scene digest of research D8, computed when read. Nothing here reads time,
// randomness, GPU state or UIKit.
import BesselFountainCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the six cases; parts are ordered basin, fountain, crowns, lids (only when the level has a lid), emitters in
/// slot order, then the pump. Cost: O(1). Deterministic.
public enum FountainPartKind: String, Sendable, CaseIterable {
    /// The basin: the closed rim hoop just outside the last ring.
    case basin
    /// The fountain: a thin closed sheet of revolution through the exact ring heights.
    case fountain
    /// Every crown: one sleeve per crown around its ring (a column on ring 0) spanning its window, merged.
    case crowns
    /// Every lid: one flat slab per distinct lid over its rings at its ceiling, merged.
    case lids
    /// One emitter: its plinth, lock or level column, mode beads and level beads, merged, beside the basin.
    case emitter
    /// The pump gauge: P tiles north of the basin, the used ones tall.
    case pump
}

/// The flat colour role a part is drawn with: one per part kind (research D11; the drawing owns the colours).
///
/// Range: the six cases below. Cost: O(1). Deterministic.
public enum FountainColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the basin's rim hoop.
    case rim
    /// The colour of the fountain sheet.
    case fountain
    /// The colour of the crowns part.
    case crowns
    /// The colour of the lids part.
    case lids
    /// The colour of every emitter part.
    case emitter
    /// The colour of the pump part.
    case pump
}

/// What the scene records of one crown: its ring and window, the height there and whether it is passed.
///
/// Range: `crown` the level index 0 ..< crowns; `ring` 0 … R; `low` ≤ `high` in −12,288 … 12,288; `height` equal to
/// `BesselFountainBasin.heights(level, setting:)[ring]`; `passed` equal to `judge(level, setting:).crowns[crown]
/// .passed`. Cost: O(1). Deterministic.
public struct FountainCrownRecord: Sendable, Equatable {
    /// The crown's level index.
    public let crown: Int
    /// The ring the crown stands on.
    public let ring: Int
    /// The lowest passing height, units.
    public let low: Int
    /// The highest passing height, units.
    public let high: Int
    /// The fountain's height at the crown's ring at the scene's setting, units.
    public let height: Int
    /// Whether the crown is passed at the scene's setting.
    public let passed: Bool

    /// A record; values are not checked (the compiler builds every record from the level and the judgement).
    /// Cost: O(1).
    init(crown: Int, ring: Int, low: Int, high: Int, height: Int, passed: Bool) {
        self.crown = crown
        self.ring = ring
        self.low = low
        self.high = high
        self.height = height
        self.passed = passed
    }
}

/// What the scene records of one lid: its span, its ceiling and whether the fountain touches it.
///
/// Range: `lid` the level index 0 ..< lids; `first` ≤ `last` in 0 … R; `ceiling` in −12,288 … 12,288; `touched` true
/// iff `BesselFountainBasin.judge(level, setting:).lidContacts` holds `.lidContact(lid: lid, ring: _)`. Every lid has
/// a record, also one that adds no slab of its own. Cost: O(1). Deterministic.
public struct FountainLidRecord: Sendable, Equatable {
    /// The lid's level index.
    public let lid: Int
    /// The first ring the lid covers.
    public let first: Int
    /// The last ring the lid covers.
    public let last: Int
    /// The lid's ceiling, units.
    public let ceiling: Int
    /// Whether the fountain touches the lid at the scene's setting.
    public let touched: Bool

    /// A record; values are not checked (the compiler builds every record from the level and the judgement).
    /// Cost: O(1).
    init(lid: Int, first: Int, last: Int, ceiling: Int, touched: Bool) {
        self.lid = lid
        self.first = first
        self.last = last
        self.ceiling = ceiling
        self.touched = touched
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is the slot for an emitter part and 0 for every other kind; the mesh validates closed. Cost:
/// holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal parts.
public struct FountainScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: FountainPartKind
    /// The slot (emitter) or 0 (every other kind).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: FountainColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: FountainPartKind, index: Int, role: FountainColorRole, mesh: Mesh) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
    }
}

/// One row of the tier detail table (research D7): the tessellation used for a quality tier. Heights, sleeves, slabs,
/// beads and tiles are never dropped; only their tessellation changes.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct FountainSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Steps around the axis of every solid of revolution: sheet, rim, sleeves, slabs, plinths, columns, discs
    /// (64, 48, 32, 24).
    public let revolutionSegments: Int
    /// Hemisphere arc steps of every bead sphere (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Bevel steps of the lock and of every pump tile (3, 2, 2, 1).
    public let bevelSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D7; the probe's rules-maximum scene has 20,402, 14,226,
    /// 10,322 and 6,610 vertices). Cost: O(1). Deterministic.
    public static let table: [FountainSceneDetail] = [
        FountainSceneDetail(tier: 0, revolutionSegments: 64, sphereSegments: 6, bevelSegments: 3),
        FountainSceneDetail(tier: 1, revolutionSegments: 48, sphereSegments: 5, bevelSegments: 2),
        FountainSceneDetail(tier: 2, revolutionSegments: 32, sphereSegments: 4, bevelSegments: 2),
        FountainSceneDetail(tier: 3, revolutionSegments: 24, sphereSegments: 3, bevelSegments: 1),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g07.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D9 (tier, the setting's
/// slot count, then the board test). Cost: O(1). Deterministic: equal inputs give equal errors. Its
/// `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum BesselFountainSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The setting is refused: "count" (its slot count differs from the level's) or "board" (it is not a board of the
    /// level: a fixed slot changed, a mode not allowed, a level outside −L … L or the pump exceeded).
    case setting(reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g07.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g07.scene"
    }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: `parts` ordered basin, fountain, crowns, lids (only when the level has a lid), emitters 0 … N − 1, pump;
/// `heights` rings 0 … R; `crowns` one record per level crown and `lids` one per level lid, in level order;
/// `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Wave mathematics" budget;
/// `boundsRadius` ≥ 0. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs give equal snapshots on
/// every platform.
public struct FountainSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`BesselFountainLevel.fingerprint`).
    public let levelFingerprint: String
    /// The setting the scene shows: one term per slot, a board of the level.
    public let setting: FountainSetting
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: basin, fountain, crowns, lids (when present), emitters, then the pump.
    public let parts: [FountainScenePart]
    /// The fountain's height at rings 0 … R, units, equal to `BesselFountainBasin.heights(level, setting:)`.
    public let heights: [Int]
    /// One record per crown in level order.
    public let crowns: [FountainCrownRecord]
    /// One record per lid in level order (empty when the level has no lid).
    public let lids: [FountainLidRecord]
    /// The level's pump P, 1 … 12 tiles.
    public let pump: Int
    /// The pump drawn at the setting, Σ |level| (`judge(level, setting:).pumpUsed`), 0 … P.
    public let pumpUsed: Int
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double
    /// The kind of every slot in slot order (the emitter lines of the digest name it).
    let slotKinds: [SlotKind]

    /// The scene digest (research D8): SHA-256 hex of "bf-scene 1\n<tier> <detailTier>\n" and one line per part,
    /// "<kind> <index> <mesh digest>" followed, for the fountain, by " heights h0,…,hR"; for the crowns part by
    /// " crowns ring:low:high:height:passed;…"; for the lids part by " lids first:last:ceiling:touched;…"; for an
    /// emitter by " term kind:mode:level"; for the pump by " pump P:used" (booleans 0/1, records joined by ";"), then
    /// "\n".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        BesselFountainSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts, heights: heights,
                                           crowns: crowns, lids: lids, setting: setting, slotKinds: slotKinds,
                                           pump: pump, pumpUsed: pumpUsed)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, setting: FountainSetting, tier: Int, detailTier: Int, parts: [FountainScenePart],
         heights: [Int], crowns: [FountainCrownRecord], lids: [FountainLidRecord], pump: Int, pumpUsed: Int,
         vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double, slotKinds: [SlotKind]) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.heights = heights
        self.crowns = crowns
        self.lids = lids
        self.pump = pump
        self.pumpUsed = pumpUsed
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
        self.slotKinds = slotKinds
    }
}
