// GradientLocksmithScene — feature R03-G06-04 T-R03G0604-004 (agent B) (FR-R03G0604-001 … 007, 010, 012;
// data-model.md; research D1 … D7; contract specs/r03-g06-04-procedural-geometry-scene-compiler/contracts/scene.md).
// The value types of a compiled Gradient Locksmith scene: the part kinds and colour roles, one world-space part with
// its spoke hues, one pin record, the tier detail table, the scene errors and the immutable scene snapshot with its
// bounding sphere.
//
// A snapshot is a pure value: the parts of one (level, offsets, tier) in the order wheels (0 … W − 1, core outward),
// belts (one per geared wheel in wheel order, indexed by that wheel), the one pins part, then the one hub part; each
// mesh already in world coordinates (identity model matrix); per wheel the hue it shows at every spoke
// (`GradientLocksmithLock.shown`, as `HueStep.rawValue` 0 … 11); per pin its seam, spoke, δ and whether it holds
// (`GradientLocksmithLock.judge`); the detail row actually used (at least the requested tier); the batch plan's vertex
// and draw-call counts; the bounding sphere of every part position (`MeshBounds.sphere(enclosing:)`); and the scene
// digest of research D7, computed when read. Nothing here reads time, randomness, GPU state or UIKit.
import GradientLocksmithCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the four cases; parts are ordered wheels, belts, pins, then the hub. Cost: O(1). Deterministic.
public enum LockPartKind: String, Sendable, CaseIterable {
    /// One wheel: its S sector blocks merged with its handle (free) or its teeth (geared).
    case wheel
    /// One belt of a geared wheel: two capped bars from its driver's ring to its own ring, parallel for sign +1 and
    /// crossed at two heights for sign −1.
    case belt
    /// Every pin: one revolved peg per pin in level order, merged.
    case pins
    /// The hub: one sphere at the centre of the lock.
    case hub
}

/// The flat colour role a part is drawn with: one per part kind (research D11 gives the linear RGBA values; the
/// drawing owns them).
///
/// Range: the four cases below. Cost: O(1). Deterministic.
public enum LockColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of every wheel part (blocks, handle and teeth).
    case wheel
    /// The colour of every belt part.
    case belt
    /// The colour of the pins part.
    case pins
    /// The colour of the hub part.
    case hub
}

/// What the scene records of one pin: where it sits, its transfer and whether it holds at the scene's offsets.
///
/// Range: `pin` the level index 0 ..< pins; `seam` 0 … W − 2; `spoke` 0 … S − 1; `delta` 1 … 11; `holds` equal to
/// `GradientLocksmithLock.judge(level, offsets:).pins[pin].holds`. Cost: O(1). Deterministic.
public struct LockPinRecord: Sendable, Equatable {
    /// The pin's level index.
    public let pin: Int
    /// The seam the pin sits on (between wheel `seam` and wheel `seam + 1`).
    public let seam: Int
    /// The spoke the pin sits at.
    public let spoke: Int
    /// The pin's transfer δ in hue steps.
    public let delta: Int
    /// Whether the pin holds at the scene's offsets.
    public let holds: Bool

    /// A record; values are not checked (the compiler builds every record from the level and the judgement).
    /// Cost: O(1).
    init(pin: Int, seam: Int, spoke: Int, delta: Int, holds: Bool) {
        self.pin = pin
        self.seam = seam
        self.spoke = spoke
        self.delta = delta
        self.holds = holds
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index, colour role and, for a wheel, its spoke hues.
///
/// Range: `index` is the wheel index for a wheel part, the geared wheel's index for a belt part and 0 for the pins and
/// hub parts. `hues` is empty except for a wheel part, where it holds S values 0 … 11: `hues[p]` is
/// `GradientLocksmithLock.shown(level, offsets:, wheel: index, spoke: p).rawValue`. The mesh validates closed.
/// Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal parts.
public struct LockScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: LockPartKind
    /// The wheel index (wheel), the geared wheel's index (belt) or 0 (pins, hub).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: LockColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh
    /// The hue a wheel part shows at each spoke (`HueStep.rawValue`, 0 … 11; S entries); empty for every other kind.
    public let hues: [Int]

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: LockPartKind, index: Int, role: LockColorRole, mesh: Mesh, hues: [Int] = []) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.hues = hues
    }

    /// This part with `hues` in place of its own (the cache shares a wheel mesh across offsets). Cost: O(1).
    func with(hues: [Int]) -> LockScenePart {
        LockScenePart(kind: kind, index: index, role: role, mesh: mesh, hues: hues)
    }
}

/// One row of the tier detail table (research D6): the tessellation used for a quality tier. Tooth outlines (one arc
/// step) are never reduced.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct LockSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Arc steps along each edge of a sector block (8, 6, 4, 2).
    public let arcSteps: Int
    /// Sides around each belt bar (12, 10, 8, 6).
    public let tubeSides: Int
    /// Steps around the axis of each peg revolution (12, 10, 8, 6).
    public let revolutionSegments: Int
    /// Hemisphere arc steps of the hub and of each handle sphere (8, 6, 5, 4).
    public let sphereSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D6; for the largest curriculum lock, gl-082, about 9,520,
    /// 7,280, 5,312 and 3,376 vertices). Cost: O(1). Deterministic.
    public static let table: [LockSceneDetail] = [
        LockSceneDetail(tier: 0, arcSteps: 8, tubeSides: 12, revolutionSegments: 12, sphereSegments: 8),
        LockSceneDetail(tier: 1, arcSteps: 6, tubeSides: 10, revolutionSegments: 10, sphereSegments: 6),
        LockSceneDetail(tier: 2, arcSteps: 4, tubeSides: 8, revolutionSegments: 8, sphereSegments: 5),
        LockSceneDetail(tier: 3, arcSteps: 2, tubeSides: 6, revolutionSegments: 6, sphereSegments: 4),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g06.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D8 (tier, the offsets
/// count, then per wheel "range" and "fixed", last "unreachable"). Cost: O(1). Deterministic: equal inputs give equal
/// errors. Its `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum GradientLocksmithSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The offsets are refused: the wheel (−1 for a whole-lock problem) and the reason: "count" (the offsets count
    /// differs from the wheel count), "range" (an offset outside 0 … S − 1), "fixed" (a fixed wheel turned) or
    /// "unreachable" (offsets the player cannot reach from the free wheels).
    case offsets(wheel: Int, reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g06.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g06.scene"
    }
}

/// The compiled scene of one level at one setting of offsets and tier: an immutable value.
///
/// Range: `parts` ordered wheels (W), belts (one per geared wheel, wheel order), the pins part, then the hub part;
/// `pins` one record per level pin in level order; `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within
/// the requested tier's "Chromatic logic" budget; `boundsRadius` ≥ 0. Cost: holding a snapshot costs its meshes.
/// Deterministic: equal inputs give equal snapshots on every platform.
public struct LockSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`GradientLocksmithLevel.fingerprint`), 64 lower-case hex digits.
    public let levelFingerprint: String
    /// The offsets the scene shows: one per wheel, each 0 … S − 1, reachable on the board.
    public let offsets: LockOffsets
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: wheels, belts, pins, then the hub, each by index.
    public let parts: [LockScenePart]
    /// One record per pin in level order.
    public let pins: [LockPinRecord]
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The scene digest (research D7): SHA-256 hex of "gl-scene 1\n<tier> <detailTier>\n" and one line per part,
    /// "<kind> <index> <mesh digest>" followed, for a wheel, by " hues <h0>,…,<h(S−1)>" and, for the pins part, by
    /// " pins <seam>:<spoke>:<delta>:<holds 0/1>;…", then "\n".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        GradientLocksmithSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts, pins: pins)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, offsets: LockOffsets, tier: Int, detailTier: Int, parts: [LockScenePart],
         pins: [LockPinRecord], vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.offsets = offsets
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.pins = pins
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
