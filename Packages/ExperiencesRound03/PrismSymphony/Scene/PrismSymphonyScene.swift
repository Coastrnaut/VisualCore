// PrismSymphonyScene — feature R03-G03-04 T-R03G0304-005 (agent C) (FR-R03G0304-001, 007, 010, 012; data-model.md;
// research D3, D4; second pass Q3; contract specs/r03-g03-04-procedural-geometry-scene-compiler/contracts/scene.md).
// The value types of a compiled Prism Symphony scene: the part kinds and colour roles, one world-space part, the tier
// detail table, the scene errors and the immutable scene snapshot with its bounding sphere.
//
// A snapshot is a pure value: the parts of one (level, prism setting, tier) in the order voices A, B, C, prisms by
// level index, rings by junction, then the one link part when the level lists neighbour pairs; each mesh already in
// world coordinates (identity model matrix); the detail row actually used (at least the requested tier); the batch
// plan's vertex and draw-call counts; the bounding sphere of every part position (centre the midpoint of their
// axis-aligned box, radius the largest distance from it); and the scene digest of research D4, computed when read.
// Nothing here reads time, randomness, GPU state or UIKit.
import PrismSymphonyCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the four cases in their scene order (voice, prism, ring, links). Cost: O(1). Deterministic.
public enum PrismPartKind: String, Sendable, CaseIterable {
    /// The capped spline light tube of one voice, through its start point, its prism centres and its end point.
    case voice
    /// The glass polygons of one prism (one turned n-gon extrusion per voice occurrence) and their bridge tubes.
    case prism
    /// The closed chord ring of one junction, radius 1.4 around the three lanes at the junction's column.
    case ring
    /// Every listed neighbour pair's capped link tube, merged into one part (absent when the level lists none).
    case links
}

/// The flat colour role a part is drawn with (spec clarification 4).
///
/// Range: the six cases: one per voice, then prism, ring and link. Cost: O(1). Deterministic.
public enum PrismColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of voice A's tube (lane y = +1).
    case voiceA
    /// The colour of voice B's tube (lane y = 0).
    case voiceB
    /// The colour of voice C's tube (lane y = −1).
    case voiceC
    /// The shared glass colour of every prism part.
    case prism
    /// The shared chord-ring colour.
    case ring
    /// The colour of the link part.
    case link
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is below the count of its kind in the level (0 … 2 for voices, 0 for the link part). The mesh
/// validates closed. Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal meshes.
public struct PrismScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: PrismPartKind
    /// The voice (0 … 2), prism (level order) or junction index within its kind; 0 for the link part.
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: PrismColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: PrismPartKind, index: Int, role: PrismColorRole, mesh: Mesh) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
    }
}

/// One row of the tier detail table (research D3): the tessellation used for a quality tier. Prism outlines are never
/// reduced (their side count is the prism's number of transfers).
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct PrismSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Curve samples per spline segment of a voice tube (12, 10, 8, 6).
    public let samples: Int
    /// Sides around each voice tube (12, 10, 8, 6).
    public let voiceSides: Int
    /// Points around each chord ring (64, 48, 40, 32).
    public let ringSegments: Int
    /// Sides around each chord ring's tube (8, 8, 6, 6).
    public let ringSides: Int
    /// Sides around each bridge and link tube (8, 8, 6, 6).
    public let thinSides: Int

    /// The four rows, tiers 0 … 3 in order (research D3). Cost: O(1). Deterministic.
    public static let table: [PrismSceneDetail] = [
        PrismSceneDetail(tier: 0, samples: 12, voiceSides: 12, ringSegments: 64, ringSides: 8, thinSides: 8),
        PrismSceneDetail(tier: 1, samples: 10, voiceSides: 10, ringSegments: 48, ringSides: 8, thinSides: 8),
        PrismSceneDetail(tier: 2, samples: 8, voiceSides: 8, ringSegments: 40, ringSides: 6, thinSides: 6),
        PrismSceneDetail(tier: 3, samples: 6, voiceSides: 6, ringSegments: 32, ringSides: 6, thinSides: 6),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g03.scene".
///
/// Range: the four cases below; the first bad input is reported (order tier, then settings). Cost: O(1).
/// Deterministic: equal inputs give equal errors.
public enum PrismSymphonySceneError: Error, Sendable, Equatable {
    /// The prism setting is refused; the text names the problem (a wrong count, or which prism's index is out of
    /// range).
    case settings(String)
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g03.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g03.scene"
    }
}

/// The compiled scene of one level at one prism setting and tier: an immutable value.
///
/// Range: `parts` ordered voices A, B, C, prisms by level index, rings by junction, then the link part when present;
/// `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Chromatic logic" budget;
/// `boundsRadius` ≥ 0. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs give equal snapshots on
/// every platform.
public struct PrismSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`PrismSymphonyLevel.fingerprint`), 64 lower-case hex digits.
    public let levelFingerprint: String
    /// The prism setting: one index per prism into its allowed transfers.
    public let settings: PrismSettings
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: voices, prisms, rings, then the link part, each by index.
    public let parts: [PrismScenePart]
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The scene digest (research D4): SHA-256 hex of "ps-scene 1\n<tier> <detailTier>\n" and one line
    /// "<kind> <index> <mesh digest>\n" per part.
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts give equal digests on every platform.
    public var digest: String {
        PrismSymphonySceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, settings: PrismSettings, tier: Int, detailTier: Int, parts: [PrismScenePart],
         vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.settings = settings
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
