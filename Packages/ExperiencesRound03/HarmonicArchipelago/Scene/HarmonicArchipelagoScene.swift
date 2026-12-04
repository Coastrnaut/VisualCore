// HarmonicArchipelagoScene — feature R03-G04-04 T-R03G0404-004 (agent B) (FR-R03G0404-001, 007, 010, 012;
// data-model.md; research D2, D3, D4; contract specs/r03-g04-04-procedural-geometry-scene-compiler/contracts/scene.md).
// The value types of a compiled Harmonic Archipelago scene: the part kinds and colour roles, one world-space part, the
// tier detail table, the scene errors and the immutable scene snapshot with its bounding sphere.
//
// A snapshot is a pure value: the parts of one (level, setting, tick, tier) in the order islands (level order),
// membranes (bridge order), stone parts (bridge order, only bridges with stones), then the one storm part when the
// level has volumes; each mesh already in world coordinates (identity model matrix); the detail row actually used (at
// least the requested tier); the batch plan's vertex and draw-call counts; the bounding sphere of every part position
// (centre the midpoint of their axis-aligned box, radius the largest distance from it); and the scene digest of
// research D4, computed when read. Nothing here reads time, randomness, GPU state or UIKit.
import HarmonicArchipelagoCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the four cases in their scene order (island, membrane, stones, storm). Cost: O(1). Deterministic.
public enum ArchipelagoPartKind: String, Sendable, CaseIterable {
    /// One island: its revolved rock under the anchor merged with its keyed star crown above it.
    case island
    /// The closed membrane strip of one bridge through its M + 1 walkway samples at the setting and tick.
    case membrane
    /// The spheres of one bridge's stepping stones, merged in stone order (absent for a bridge without stones).
    case stones
    /// Every storm volume's capsule, merged in volume order into one part (absent when the level has no volume).
    case storm
}

/// The flat colour role a part is drawn with: one per part kind (a part draws in one colour; the island part holds
/// rock and crown in one mesh).
///
/// Range: the four cases below. Cost: O(1). Deterministic.
public enum ArchipelagoColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of every island part (rock and crown).
    case island
    /// The colour of every membrane part.
    case membrane
    /// The colour of every stone part.
    case stone
    /// The colour of the storm part.
    case storm
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is below the count of its kind in the level: islands and membranes by level index, stone parts by
/// bridge index, 0 for the storm part. The mesh validates closed. Cost: holding a part costs its mesh's arrays.
/// Deterministic: equal inputs give bit-equal meshes.
public struct ArchipelagoScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: ArchipelagoPartKind
    /// The island, bridge (membranes and stone parts) index within the level; 0 for the storm part.
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: ArchipelagoColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: ArchipelagoPartKind, index: Int, role: ArchipelagoColorRole, mesh: Mesh) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
    }
}

/// One row of the tier detail table (research D3): the tessellation used for a quality tier. Crown outlines and
/// walkway samples are never reduced (the lobe count is the mode, and the samples are the truth).
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct ArchipelagoSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Steps around the axis of each island's revolved rock (32, 24, 20, 16).
    public let rockSegments: Int
    /// Points around the elliptic section of each membrane strip (12, 10, 8, 6).
    public let stripSides: Int
    /// Hemisphere arc steps of each stone sphere and storm capsule (6, 5, 4, 3).
    public let solidSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D3, clarification 4). Cost: O(1). Deterministic.
    public static let table: [ArchipelagoSceneDetail] = [
        ArchipelagoSceneDetail(tier: 0, rockSegments: 32, stripSides: 12, solidSegments: 6),
        ArchipelagoSceneDetail(tier: 1, rockSegments: 24, stripSides: 10, solidSegments: 5),
        ArchipelagoSceneDetail(tier: 2, rockSegments: 20, stripSides: 8, solidSegments: 4),
        ArchipelagoSceneDetail(tier: 3, rockSegments: 16, stripSides: 6, solidSegments: 3),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g04.scene".
///
/// Range: the five cases below; the first bad input is reported (order tier, tick, then settings). Cost: O(1).
/// Deterministic: equal inputs give equal errors.
public enum HarmonicArchipelagoSceneError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The membrane tick is outside 0 … 6 (`HarmonicArchipelagoLevel.hold` − 1; the value found).
    case tick(Int)
    /// The setting is refused; the text names the problem (a wrong count, or which island's index is out of range).
    case settings(String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g04.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g04.scene"
    }
}

/// The compiled scene of one level at one setting, membrane tick and tier: an immutable value.
///
/// Range: `parts` ordered islands, membranes, stone parts by bridge, then the storm part when present; `tick` 0 … 6;
/// `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Wave mathematics" budget;
/// `boundsRadius` ≥ 0. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs give equal snapshots on
/// every platform.
public struct ArchipelagoSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`HarmonicArchipelagoLevel.fingerprint`), 64 lower-case hex digits.
    public let levelFingerprint: String
    /// The setting: one mode index and one phase step per island.
    public let settings: ArchipelagoSettings
    /// The membrane tick, 0 … 6.
    public let tick: Int
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: islands, membranes, stone parts, then the storm part, each by index.
    public let parts: [ArchipelagoScenePart]
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The scene digest (research D4): SHA-256 hex of "ha-scene 1\n<tier> <detailTier> <tick>\n" and one line
    /// "<kind> <index> <mesh digest>\n" per part.
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts give equal digests on every platform.
    public var digest: String {
        HarmonicArchipelagoSceneCompiler.digest(tier: tier, detailTier: detailTier, tick: tick, parts: parts)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, settings: ArchipelagoSettings, tick: Int, tier: Int, detailTier: Int,
         parts: [ArchipelagoScenePart], vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.settings = settings
        self.tick = tick
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
