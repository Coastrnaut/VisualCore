// ColorAlchemySpiresScene — feature R03-G05-04 T-R03G0504-004 (agent B) (FR-R03G0504-001, 007, 010, 012;
// data-model.md; research D3, D5, D6, D7; plan §Analysis amendments A3; contract
// specs/r03-g05-04-procedural-geometry-scene-compiler/contracts/scene.md). The value types of a compiled Color Alchemy
// Spires scene: the part kinds and colour roles, one world-space part with its beam hues, the tier detail table, the
// scene errors and the immutable scene snapshot with its bounding sphere.
//
// A snapshot is a pure value: the parts of one (level, stacks, tier) in the order cells (row-major; a plinth, rock or
// fixed part by the cell's kind), beams (level order), then the one tray part; each mesh already in world coordinates
// (identity model matrix); per beam the hues of its n + 1 segments (the source, then the trace after each cell, as
// `HueStep.rawValue` 0 … 11); the detail row actually used (at least the requested tier); the batch plan's vertex and
// draw-call counts; the bounding sphere of every part position (`MeshBounds.sphere(enclosing:)`); and the scene digest
// of research D6, computed when read. Nothing here reads time, randomness, GPU state or UIKit.
import ColorAlchemySpiresCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the five cases; parts are ordered cells (plinth, rock or fixed by the cell), beams, then the tray. Cost:
/// O(1). Deterministic.
public enum SpirePartKind: String, Sendable, CaseIterable {
    /// One buildable cell: its cut-square base merged with its discs, bottom first.
    case plinth
    /// One rock cell: a revolved, faceted boulder.
    case rock
    /// One fixed spire: its base, its level discs and a pointed glass tip above the top disc.
    case fixed
    /// One beam: a straight capped tube from the emitter through every cell centre of its line to the receiver,
    /// merged with an emitter and a receiver sphere.
    case beam
    /// The tray: per kind a glyph pad holding the discs of that kind still left.
    case tray
}

/// The flat colour role a part is drawn with: one per part kind (spec clarification 5 gives the linear RGBA values;
/// the drawing owns them).
///
/// Range: the five cases below. Cost: O(1). Deterministic.
public enum SpireColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of every plinth part (base and discs).
    case plinth
    /// The colour of every rock part.
    case rock
    /// The colour of every fixed-spire part (base, discs and tip).
    case fixed
    /// The colour of every beam part.
    case beam
    /// The colour of the tray part.
    case tray
}

/// One part of a scene: a closed world-space mesh with its kind, index, colour role and, for a beam, its segment hues.
///
/// Range: `index` is the cell index (row-major, 0 ..< rows · columns) for plinth, rock and fixed parts, the beam's
/// level index for a beam part and 0 for the tray part. `hues` is empty except for a beam part, where it holds n + 1
/// values 0 … 11 for a line of n cells: the source hue, then the hue after each cell in travel order (analyze A3).
/// The mesh validates closed. Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal
/// parts.
public struct SpireScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: SpirePartKind
    /// The cell index (plinth, rock, fixed), the beam index (beam) or 0 (tray).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: SpireColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh
    /// The segment hues of a beam part (`HueStep.rawValue`, 0 … 11; n + 1 entries); empty for every other kind.
    public let hues: [Int]

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: SpirePartKind, index: Int, role: SpireColorRole, mesh: Mesh, hues: [Int] = []) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.hues = hues
    }
}

/// One row of the tier detail table (research D5, clarification 4): the tessellation used for a quality tier. Disc,
/// base and pad outlines are never reduced (the side count of a disc is its kind's glyph).
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct SpireSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Sides around each beam tube (12, 10, 8, 6).
    public let tubeSides: Int
    /// Steps around the axis of each rock and fixed-spire tip revolution (12, 10, 8, 6).
    public let revolutionSegments: Int
    /// Hemisphere arc steps of each emitter and receiver sphere (6, 5, 4, 3).
    public let sphereSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D5; the probe T-R03G0504-002 kept them: 13,932, 12,636,
    /// 11,532 and 10,620 vertices for the largest shape). Cost: O(1). Deterministic.
    public static let table: [SpireSceneDetail] = [
        SpireSceneDetail(tier: 0, tubeSides: 12, revolutionSegments: 12, sphereSegments: 6),
        SpireSceneDetail(tier: 1, tubeSides: 10, revolutionSegments: 10, sphereSegments: 5),
        SpireSceneDetail(tier: 2, tubeSides: 8, revolutionSegments: 8, sphereSegments: 4),
        SpireSceneDetail(tier: 3, tubeSides: 6, revolutionSegments: 6, sphereSegments: 3),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g05.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D7 (tier, the cell count,
/// then per cell in row-major order "rock", "fixed", "height", "kind"). Cost: O(1). Deterministic: equal inputs give
/// equal errors.
public enum ColorAlchemySpiresSceneError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The stacks are refused: the cell (−1 for a whole-board problem) and the reason: "count" (the cell count differs
    /// from rows · columns), "rock" (a rock holds a disc), "fixed" (a fixed spire's stack differs from the level's),
    /// "height" (more discs than the level's heights), "kind" (a disc kind outside the tray) or "tray" (more discs of
    /// a kind on the plinths than the tray holds).
    case stacks(cell: Int, reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g05.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g05.scene"
    }
}

/// The compiled scene of one level at one stacking and tier: an immutable value.
///
/// Range: `parts` ordered cells (rows · columns, row-major), beams (level order), then the tray part; `detailTier` in
/// `tier` … 3; `vertexCount` and `drawCalls` within the requested tier's "Chromatic logic" budget; `boundsRadius`
/// ≥ 0. Cost: holding a snapshot costs its meshes. Deterministic: equal inputs give equal snapshots on every platform.
public struct SpireSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`ColorAlchemySpiresLevel.fingerprint`), 64 lower-case hex digits.
    public let levelFingerprint: String
    /// The stacking the scene shows: one stack per cell, bottom to top.
    public let stacks: SpireStacks
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: cells, beams, then the tray, each by index.
    public let parts: [SpireScenePart]
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The scene digest (research D6): SHA-256 hex of "cas-scene 1\n<tier> <detailTier>\n" and one line per part,
    /// "<kind> <index> <mesh digest>" followed, for a beam, by " hues <h0>,<h1>,…", then "\n".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts give equal digests on every platform.
    public var digest: String {
        ColorAlchemySpiresSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, stacks: SpireStacks, tier: Int, detailTier: Int, parts: [SpireScenePart],
         vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.stacks = stacks
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
