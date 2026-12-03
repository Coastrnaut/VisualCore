// RippleClockworkScene — feature R03-G02-04 T-R03G0204-003 (agent A) (FR-R03G0204-001 … 010, 012; data-model.md;
// research D1, D2, D3, D5; contract specs/r03-g02-04-procedural-geometry-scene-compiler/contracts/scene.md). The value
// types of a compiled Ripple Clockwork scene: the part kinds and colour roles, one world-space part, the tier detail
// table, the scene errors and the immutable scene snapshot.
//
// A snapshot is a pure value: the parts of one (level, control setting, tick, tier) in the order path, gears, nodes,
// volumes, particle (by index within a kind), each mesh already in world coordinates (identity model matrix), the
// detail row actually used (at least the requested tier), the batch plan's vertex and draw-call counts and the scene
// digest of research D3. Nothing here reads time, randomness, GPU state or UIKit.
import RippleClockworkCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest.
///
/// Range: the five cases in their scene order (path, gear, node, volume, particle). Cost: O(1). Deterministic.
public enum ClockPartKind: String, Sendable, CaseIterable {
    /// The closed tube through the particle's 512 tick positions (or, when they merge to fewer than 3 points, a
    /// sphere of the particle radius flagged `degenerate`).
    case path
    /// The closed ring tube along one gear's orbit, centred on the chain position of the gears before it.
    case gear
    /// The closed sphere of a target node at its centre with its radius.
    case node
    /// The closed capsule (or sphere, for an axis shorter than 1 grid unit) of a forbidden volume.
    case volume
    /// The closed sphere (radius 2.5 % of the reach) on the particle's exact position at the tick.
    case particle
}

/// The flat colour role a part is drawn with (spec §Colour roles).
///
/// Range: the five cases, one per part kind. Cost: O(1). Deterministic.
public enum ClockColorRole: Sendable, Equatable {
    /// The colour of the particle's path.
    case path
    /// The shared gear-ring colour.
    case gear
    /// The shared target-node colour.
    case node
    /// The shared forbidden-volume colour.
    case volume
    /// The colour of the particle marker.
    case particle
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is below the count of its kind in the level (0 for the path and the particle). The mesh validates
/// closed. Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal meshes.
public struct ClockScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: ClockPartKind
    /// The index of the gear, node or volume within its kind; 0 for the path and the particle.
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: ClockColorRole
    /// The mesh in world coordinates (1 world unit = 1,024 grid units), drawn with the identity model matrix.
    public let mesh: Mesh
    /// True only for a path whose points merge to fewer than 3 distinct positions; its mesh is then a sphere of the
    /// particle radius at the first position.
    public let degenerate: Bool

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: ClockPartKind, index: Int, role: ClockColorRole, mesh: Mesh, degenerate: Bool) {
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
public struct ClockDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Sides around the path tube (12, 10, 8, 6).
    public let pathSides: Int
    /// Points along each gear ring's orbit (48, 40, 32, 24).
    public let ringSegments: Int
    /// Sides around each gear ring's tube (8, 8, 6, 6).
    public let ringSides: Int
    /// Arc steps of each hemisphere of a capsule or sphere, pole to equator (16, 12, 10, 8); a revolution uses twice
    /// as many steps around its axis.
    public let sphereSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D2). Cost: O(1). Deterministic.
    public static let table: [ClockDetail] = [
        ClockDetail(tier: 0, pathSides: 12, ringSegments: 48, ringSides: 8, sphereSegments: 16),
        ClockDetail(tier: 1, pathSides: 10, ringSegments: 40, ringSides: 8, sphereSegments: 12),
        ClockDetail(tier: 2, pathSides: 8, ringSegments: 32, ringSides: 6, sphereSegments: 10),
        ClockDetail(tier: 3, pathSides: 6, ringSegments: 24, ringSides: 6, sphereSegments: 8),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g02.scene".
///
/// Range: the five cases below; the first bad input is reported (order tier, tick, settings). Cost: O(1).
/// Deterministic: equal inputs give equal errors.
public enum RippleClockworkSceneError: Error, Sendable, Equatable {
    /// The control setting is refused; the text names the problem (a wrong count, or which dial step or ratio index
    /// is out of range).
    case settings(String)
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The tick is negative (the value found).
    case tick(Int)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g02.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g02.scene"
    }
}

/// The compiled scene of one level at one control setting, tick and tier: an immutable value.
///
/// Range: `tick` 0 … 511 (the requested tick mod 512); `parts` ordered path, gears, nodes, volumes, particle (by index
/// within a kind); `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Wave
/// mathematics" budget. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs give equal snapshots on
/// every platform.
public struct ClockSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`RippleClockworkLevel.fingerprint`), 64 lower-case hex digits.
    public let levelFingerprint: String
    /// The control setting: one step per dial and one ratio index per selector.
    public let settings: ClockSettings
    /// The tick the scene shows, 0 … 511 (the requested tick reduced mod 512).
    public let tick: Int
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: path, gears, nodes, volumes, particle, each by index.
    public let parts: [ClockScenePart]
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int

    /// The scene digest (research D3): SHA-256 hex of "rc-scene 1\n<tier> <detailTier>\n" and one line
    /// "<kind> <index> <mesh digest>\n" per part.
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts give equal digests on every platform.
    public var digest: String {
        RippleClockworkSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, settings: ClockSettings, tick: Int, tier: Int, detailTier: Int,
         parts: [ClockScenePart], vertexCount: Int, drawCalls: Int) {
        self.levelFingerprint = levelFingerprint
        self.settings = settings
        self.tick = tick
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
    }
}
