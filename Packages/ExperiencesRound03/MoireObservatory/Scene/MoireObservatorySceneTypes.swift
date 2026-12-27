// MoireObservatorySceneTypes — feature R03-G22-04 T-R03G2204-013, 017 (FR-R03G2204-001, 008, 011, 012; spec D6, D7,
// D10; contract specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/scene.md §2, §4). The value types of a
// compiled Moire Observatory scene: part kinds and colour roles, the bars of a grating and the places of the dials as
// values, one world-space part with its records text, the detail table, the scene errors, the immutable snapshot with
// its records and digests, and the part key of the drawing. No mesh code. The initializers of lines, places, parts,
// detail rows and snapshot are the implicit internal ones.
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kind of a scene part, in scene order; the raw value is the kind's word in the records text, the digests and a
/// mesh refusal.
///
/// Range: nine kinds. Cost: O(1). Deterministic.
public enum MoirePartKind: String, Sendable, CaseIterable {
    /// The sky board, the console board and the foot (level only).
    case board
    /// The four corner posts and four rails per layer (level only).
    case frame
    /// A round ring per target and a four-cornered frame per forbidden point (level only).
    case marks
    /// One post per sky point, its height set by the number of layers that light the point.
    case field
    /// One layer's bars, its balls on the lit points and its glyph tag.
    case grating
    /// One layer's console column: rotation dial with needle, offset dial with glyph, lock mark.
    case dial
    /// One mast with its cap per star (absent without a star).
    case stars
    /// One pip per allowed stray and the diamond of too many (absent without allowance and stray).
    case tally
    /// The physical judgement: four rods, a round hoop or a four-cornered hoop (absent for too many strays).
    case verdict
}

/// The colour role of a part, one per kind; the drawing maps each to a linear RGBA colour.
///
/// Range: nine roles. Cost: O(1). Deterministic.
public enum MoireColorRole: Sendable, Equatable, CaseIterable {
    /// The boards and the foot.
    case board
    /// The posts and rails.
    case frame
    /// The target and forbidden marks.
    case marks
    /// The field posts.
    case field
    /// The gratings.
    case grating
    /// The dials.
    case dial
    /// The masts and caps.
    case stars
    /// The stray tally.
    case tally
    /// The verdict.
    case verdict
}

/// One bar of a grating: a lattice line of the layer that has at least one lit sky point.
///
/// Range: `first` and `last` are lit points of one line in row-major order, equal when `count` is 1. Cost: O(1).
/// Deterministic.
public struct MoireGratingLine: Sendable, Equatable {
    /// The first lit point of the line, row-major.
    public let first: MoirePoint
    /// The last lit point of the line, row-major.
    public let last: MoirePoint
    /// The number of lit points on the line, at least 1.
    public let count: Int
}

/// Where one dial of the console stands: the values an input or an accessibility layer needs without reading a vertex.
///
/// Range: one place per layer and dial; locked layers are listed too. Cost: O(1). Deterministic.
public struct MoireDialPlace: Sendable, Equatable {
    /// The layer the dial belongs to, 0 ..< layer count.
    public let layer: Int
    /// Which of the layer's two dials it is.
    public let dial: MoireDial
    /// The centre of the dial's ring on the console's face, z = 0, in world units.
    public let centre: Vec3
    /// The outer radius of the dial's ring in world units: 0.40 of the console's column pitch.
    public let radius: Double
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, records text and colour role.
///
/// Range: `index` is the layer for grating and dial parts and 0 otherwise. Cost: its mesh. Deterministic.
public struct MoireScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: MoirePartKind
    /// The layer for grating and dial parts; 0 for every other kind.
    public let index: Int
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text (integers and fixed letters only; contract §4).
    public let records: String
    /// The colour role (one per kind).
    public let role: MoireColorRole
}

/// The geometric detail of one detail row (spec D10).
///
/// Range: rows 0 … 3, finest first. Boards, bars, posts, glyphs, star caps, pips and four-cornered bands are the same
/// on every row. Cost: O(1). Deterministic.
public struct MoireSceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// Bevel segments of a locked layer's cube (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sphere segments of the ball caps and of a free layer's lock mark (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Arc steps per hemisphere of the posts, rails, masts and rods (3, 3, 2, 2).
    public let capsuleSegments: Int
    /// Segments of the target rings and the round hoop (24, 24, 12, 12).
    public let ringSegments: Int
    /// Arc steps per sector of the dials (6, 4, 3, 2).
    public let arcSteps: Int
    /// Sphere segments of the balls on the lit points of a grating (3, 3, 2, 2).
    public let beadSegments: Int

    /// The four rows, tiers 0 … 3 in order: (bevel, sphere, capsule, ring, arc, bead) = (3, 6, 3, 24, 6, 3),
    /// (2, 5, 3, 24, 4, 3), (2, 4, 2, 12, 3, 2), (1, 3, 2, 12, 2, 2). Cost: O(1). Deterministic.
    public static let table: [MoireSceneDetail] = [
        MoireSceneDetail(tier: 0, bevelSegments: 3, sphereSegments: 6, capsuleSegments: 3, ringSegments: 24,
                         arcSteps: 6, beadSegments: 3),
        MoireSceneDetail(tier: 1, bevelSegments: 2, sphereSegments: 5, capsuleSegments: 3, ringSegments: 24,
                         arcSteps: 4, beadSegments: 3),
        MoireSceneDetail(tier: 2, bevelSegments: 2, sphereSegments: 4, capsuleSegments: 2, ringSegments: 12,
                         arcSteps: 3, beadSegments: 2),
        MoireSceneDetail(tier: 3, bevelSegments: 1, sphereSegments: 3, capsuleSegments: 2, ringSegments: 12,
                         arcSteps: 2, beadSegments: 2),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g22.scene".
///
/// Range: four cases; the first failing check wins (tier, then the board checks of `isBoard` split by reason, then
/// building and budget). Cost: O(1). Deterministic.
public enum MoireObservatorySceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the probe's seams).
    case tier(Int)
    /// The setting is not a board of the level: "layers", then per layer "dial <k>", then per locked layer
    /// "locked <k>".
    case setting(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" (or "scene" for the batch plan) and the
    /// reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g22.scene". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g22.scene" }
}

/// The compiled scene of one level at one setting and tier: an immutable value without play state, edit count or tick.
///
/// Range: 9 … 15 parts in the order of `MoirePartKind.allCases`, gratings and dials by layer. Cost: its meshes.
/// Deterministic: equal inputs give equal snapshots.
public struct MoireSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let fingerprint: String
    /// The setting compiled (a board of the level).
    public let setting: MoireSetting
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, `tier` … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [MoireScenePart]
    /// The bars of every layer in layer order, each list by ascending a·x + b·y; empty for a layer that lights
    /// nothing.
    public let gratings: [[MoireGratingLine]]
    /// The dial places in layer order, rotation before offset.
    public let dials: [MoireDialPlace]
    /// The canonical text of the physical judgement as the verdict part records it; nil for too many strays.
    public let verdict: String?
    /// `MoireObservatorySky.readoutHash(level, setting)`: 64 hex characters.
    public let readout: String
    /// `MoireObservatorySky.judge(level, setting).canonicalText` ("impossible" on a certified level).
    public let judgement: String
    /// The vertices of the batch plan of the row used.
    public let vertexCount: Int
    /// The draw calls of the batch plan of the row used (one per part).
    public let drawCalls: Int
    /// The centre of `MeshBounds.sphere(enclosing:)` of the part meshes; it depends on the level only.
    public let boundsCentre: Vec3
    /// The radius of `MeshBounds.sphere(enclosing:)` of the part meshes; it depends on the level only.
    public let boundsRadius: Double

    /// The records text: per part "<kind> <index> <records>\n", then "readout <hex>\n" and "judgement <text>\n" (no
    /// mesh and no fraction). Cost: O(records). Deterministic.
    public var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        return text + closingLines
    }

    /// SHA-256 hex of `recordsText`: equal on every tier, platform and build. Cost: O(records). Deterministic.
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// SHA-256 hex of the scene text: "mo-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then "readout <hex>\n" and "judgement <text>\n".
    ///
    /// Range: any snapshot. A release build may change the last bit of a mesh, so the value is compared between debug
    /// builds only. Cost: O(vertices). Deterministic within one kind of build.
    public var digest: String {
        var text: String = "mo-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        return StableHash.sha256Hex(Array((text + closingLines).utf8))
    }

    /// The two lines that close the records and the scene text. Cost: O(1). Deterministic.
    var closingLines: String {
        "readout \(readout)\njudgement \(judgement)\n"
    }
}

/// A part's identity across snapshots of one level: its kind and index (the key of the shared part drawing).
///
/// Range: unique within a snapshot. Cost: O(1). Deterministic.
public struct MoirePartKey: Hashable, Sendable {
    /// The part's kind.
    public let kind: MoirePartKind
    /// The part's index: the layer for grating and dial parts, 0 otherwise.
    public let index: Int

    /// The key of the part of `kind` at `index`; values are not checked. Cost: O(1). Deterministic.
    public init(kind: MoirePartKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}
