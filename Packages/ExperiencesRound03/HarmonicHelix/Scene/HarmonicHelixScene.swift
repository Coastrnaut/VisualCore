// HarmonicHelixScene — feature R03-G01-04 T-R03G0104-003 (agent A) (FR-R03G0104-001 … 009, 012; data-model.md;
// research D1, D2, D3; contract specs/r03-g01-04-procedural-geometry-scene-compiler/contracts/scene.md). The value
// types of a compiled Harmonic Helix scene: the part kinds and colour roles, one world-space part, the tier detail
// table, the scene errors and the immutable scene snapshot.
//
// A snapshot is a pure value: the parts of one (level, dial setting, spin tick, tier) in the order spirals, rings,
// volumes, markers (by index within a kind), each mesh already in world coordinates (identity model matrix), the
// detail row actually used (at least the requested tier), the batch plan's vertex and draw-call counts and the scene
// digest of research D3. Nothing here reads time, randomness, GPU state or UIKit.
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest.
///
/// Range: the four cases in their scene order (spiral, ring, volume, marker). Cost: O(1). Deterministic.
public enum HelixPartKind: String, Sendable, CaseIterable {
    /// The capped tube along a spiral's samples (radius 0.12 world units).
    case spiral
    /// The closed torus of a ring in the plane z = centre.z.
    case ring
    /// The closed capsule (or sphere, for a zero-length axis) of a volume.
    case volume
    /// The closed sphere (radius 0.3 world units) on a spiral's first sample.
    case marker
}

/// The flat colour role a part is drawn with (spec §Colour roles).
///
/// Range: `spiral(i)` with i = 0 … 2 (the spiral index), `ring`, `volume`, `marker`. Cost: O(1). Deterministic.
public enum HelixColorRole: Sendable, Equatable {
    /// The colour of spiral `i` (0 … 2).
    case spiral(Int)
    /// The shared ring colour.
    case ring
    /// The shared volume colour.
    case volume
    /// The shared start-marker colour.
    case marker
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is below the count of its kind in the level (a marker's index is its spiral's). The mesh validates
/// closed. Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal meshes.
public struct HelixScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: HelixPartKind
    /// The index of the spiral, ring or volume within its kind (a marker uses its spiral's index).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: HelixColorRole
    /// The mesh in world coordinates (1 world unit = 1,024 grid units), drawn with the identity model matrix.
    public let mesh: Mesh
    /// True only for a spiral whose samples merge to one point; its mesh is then a sphere of radius 0.12.
    public let degenerate: Bool

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: HelixPartKind, index: Int, role: HelixColorRole, mesh: Mesh, degenerate: Bool) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.degenerate = degenerate
    }
}

/// One row of the tier detail table (research D2): the tessellation used for a quality tier.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct HelixDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Sides around each spiral tube (12, 10, 8, 6).
    public let tubeSides: Int
    /// Points along each ring's circle (48, 40, 32, 24).
    public let ringSegments: Int
    /// Sides around each ring's tube (8, 8, 6, 6).
    public let ringSides: Int
    /// Arc steps of each hemisphere of a capsule or sphere, pole to equator (16, 12, 10, 8); a revolution uses twice
    /// as many steps around its axis.
    public let capsuleSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D2). Cost: O(1). Deterministic.
    public static let table: [HelixDetail] = [
        HelixDetail(tier: 0, tubeSides: 12, ringSegments: 48, ringSides: 8, capsuleSegments: 16),
        HelixDetail(tier: 1, tubeSides: 10, ringSegments: 40, ringSides: 8, capsuleSegments: 12),
        HelixDetail(tier: 2, tubeSides: 8, ringSegments: 32, ringSides: 6, capsuleSegments: 10),
        HelixDetail(tier: 3, tubeSides: 6, ringSegments: 24, ringSides: 6, capsuleSegments: 8),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g01.scene".
///
/// Range: the five cases below; the first bad input is reported (order tier, tick, steps). Cost: O(1).
/// Deterministic: equal inputs give equal errors.
public enum HarmonicHelixSceneError: Error, Sendable, Equatable {
    /// The dial setting is refused; the text names the problem (wrong length, or which step is out of range).
    case steps(String)
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The spin tick is negative (the value found).
    case tick(Int)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g01.scene". Cost: O(1).
    public var reasonCode: String {
        "r3-g01.scene"
    }
}

/// The compiled scene of one level at one dial setting, spin tick and tier: an immutable value.
///
/// Range: `parts` ordered spirals, rings, volumes, markers (by index within a kind); `detailTier` in `tier` … 3;
/// `vertexCount` and `drawCalls` within the requested tier's "Wave mathematics" budget. Cost: holding a snapshot costs
/// its meshes (about 2 MB for the largest tier-0 scene). Deterministic: equal inputs give equal snapshots on every
/// platform.
public struct HelixSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`HarmonicHelixLevel.fingerprint`), 64 lower-case hex digits.
    public let levelFingerprint: String
    /// The dial setting, one step per dial.
    public let steps: [Int]
    /// The spin tick (≥ 0).
    public let spinTick: Int
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: spirals, rings, volumes, markers, each by index.
    public let parts: [HelixScenePart]
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The scene digest (research D3): SHA-256 hex of "hh-scene 1\n<tier> <detailTier>\n" and one line
    /// "<kind> <index> <mesh digest>\n" per part.
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts give equal digests on every platform.
    public var digest: String {
        HarmonicHelixSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, steps: [Int], spinTick: Int, tier: Int, detailTier: Int, parts: [HelixScenePart],
         vertexCount: Int, drawCalls: Int) {
        self.levelFingerprint = levelFingerprint
        self.steps = steps
        self.spinTick = spinTick
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
    }
}
