// SnowflakeFoundryScene — feature R03-G24-04 T-R03G2404-017, 021, 028 (FR-R03G2404-001, 006, 008, 012; spec C2, C6, C7,
// C9; contract specs/r03-g24-04-procedural-geometry-scene-compiler/contracts/scene.md §1, §4). The value types of a
// compiled Snowflake Foundry scene: part kinds and colour roles, one world-space part with its records text, one ice
// cell with its age, the tier detail table, the scene errors, the immutable snapshot with its records and digests, and
// the part key of the drawing. No mesh code.
import SnowflakeFoundryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kind of a scene part, in scene order (`allCases`); the raw value is the kind's word in the records text, the
/// digests and a mesh refusal.
///
/// Range: eleven kinds. Cost: O(1). Deterministic.
public enum SnowflakeFoundryScenePartKind: String, Sendable, CaseIterable {
    /// The six-sided slab under the lattice (level only).
    case mould
    /// The six walls of the mould (level and row only).
    case rim
    /// One low bead per cell that must stay empty (level only; absent when the target fills the mould).
    case studs
    /// One hexagonal plinth per wanted cell (level only).
    case target
    /// One flat six-pointed star per seed (level only).
    case seeds
    /// The panel of the dials (level only).
    case console
    /// One dial: its neighbour count in tiles, its value in the middle and its lock mark.
    case dial
    /// The pips of the ticks.
    case clock
    /// One arm per pair of neighbouring ice cells (absent when no two ice cells touch).
    case arms
    /// One spire per ice cell, taller with its age.
    case ice
    /// The physical judgement, at the last tick only: the floating frame, the cup or the fence.
    case verdict
}

/// The colour role of a part, one per kind; the drawing maps each to a linear RGBA colour.
///
/// Range: eleven roles. Cost: O(1). Deterministic.
public enum SnowflakeFoundrySceneColorRole: Sendable, Equatable, CaseIterable {
    /// The slab.
    case mould
    /// The walls.
    case rim
    /// The beads of the unwanted cells.
    case studs
    /// The plinths.
    case target
    /// The stars.
    case seeds
    /// The panel.
    case console
    /// The dials.
    case dial
    /// The pips.
    case clock
    /// The arms.
    case arms
    /// The spires.
    case ice
    /// The verdict.
    case verdict
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, records text and colour role.
///
/// Range: (`kind`, `index`) is unique in a snapshot. Cost: its mesh. Deterministic.
public struct SnowflakeFoundryScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: SnowflakeFoundryScenePartKind
    /// The dial, 0 … 5, for dial parts; 0 otherwise.
    public let index: Int
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text (contract §4; the kind and the index are not repeated in it).
    public let records: String
    /// The colour role (one per kind).
    public let role: SnowflakeFoundrySceneColorRole

    /// A part; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(kind: SnowflakeFoundryScenePartKind, index: Int, mesh: Mesh, records: String,
         role: SnowflakeFoundrySceneColorRole) {
        self.kind = kind
        self.index = index
        self.mesh = mesh
        self.records = records
        self.role = role
    }
}

/// One ice cell of the shown frame with the tick it last froze.
///
/// Range: a mould cell, `frozenAt` 0 … tick, `age` 0 … 8. Cost: O(1). Deterministic.
public struct SnowflakeFoundrySceneIce: Sendable, Equatable {
    /// The cell.
    public let cell: SnowflakeFoundryCell
    /// The tick since which the cell has been ice without a break, 0 … the snapshot's tick.
    public let frozenAt: Int
    /// The snapshot's tick less `frozenAt`, 0 … 8.
    public let age: Int

    /// An ice cell; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(cell: SnowflakeFoundryCell, frozenAt: Int, age: Int) {
        self.cell = cell
        self.frozenAt = frozenAt
        self.age = age
    }
}

/// The geometric detail of one detail row (spec C7). The slabs, plinths, studs, stars, tiles, cups and fences are never
/// reduced.
///
/// Range: rows 0 … 3, finest first. Cost: O(1). Deterministic.
public struct SnowflakeFoundrySceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// Bevel segments of the walls and the lock bars (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sphere segments of the free marks and the solved frame's corners (6, 5, 4, 3).
    public let ballSegments: Int
    /// Arc steps per hemisphere of the solved frame's rods (3, 3, 2, 2).
    public let rodSegments: Int
    /// Outline points of an arm: 12 with side tips or 4 for a lozenge (12, 12, 4, 4).
    public let armPoints: Int
    /// Whether a spire has the shoulder point, three bands of facets instead of two (yes, yes, no, no).
    public let shoulderedSpires: Bool

    /// The four rows, tiers 0 … 3 in order: (bevel, ball, rod, arm points, shoulder) = (3, 6, 3, 12, yes),
    /// (2, 5, 3, 12, yes), (2, 4, 2, 4, no), (1, 3, 2, 4, no). Range: 4 rows. Cost: O(1). Deterministic.
    public static let table: [SnowflakeFoundrySceneDetail] = [
        SnowflakeFoundrySceneDetail(tier: 0, bevelSegments: 3, ballSegments: 6, rodSegments: 3, armPoints: 12,
                                    shoulderedSpires: true),
        SnowflakeFoundrySceneDetail(tier: 1, bevelSegments: 2, ballSegments: 5, rodSegments: 3, armPoints: 12,
                                    shoulderedSpires: true),
        SnowflakeFoundrySceneDetail(tier: 2, bevelSegments: 2, ballSegments: 4, rodSegments: 2, armPoints: 4,
                                    shoulderedSpires: false),
        SnowflakeFoundrySceneDetail(tier: 3, bevelSegments: 1, ballSegments: 3, rodSegments: 2, armPoints: 4,
                                    shoulderedSpires: false),
    ]

    /// A row; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(tier: Int, bevelSegments: Int, ballSegments: Int, rodSegments: Int, armPoints: Int,
         shoulderedSpires: Bool) {
        self.tier = tier
        self.bevelSegments = bevelSegments
        self.ballSegments = ballSegments
        self.rodSegments = rodSegments
        self.armPoints = armPoints
        self.shoulderedSpires = shoulderedSpires
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g24.scene".
///
/// Range: five cases; the first bad input wins (contract §5). Cost: O(1). Deterministic.
public enum SnowflakeFoundrySceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the test seams).
    case tier(Int)
    /// The tick is outside 0 … the level's ticks.
    case tick(Int)
    /// The rule is not a board of the level: "dials", "dial <i>" or "locked <i>".
    case rule(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" or "scene", and the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g24.scene". Range: one text. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g24.scene" }
}

/// The compiled scene of one level at one rule, tick and tier: an immutable value.
///
/// Range: 14 … 16 parts at the last tick and 13 … 15 before, in the order of `SnowflakeFoundryScenePartKind.allCases`
/// with the six dials ascending. Cost: its meshes. Deterministic: equal inputs give equal snapshots in one build
/// configuration.
public struct SnowflakeFoundrySceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let fingerprint: String
    /// The rule compiled (a board of the level).
    public let rule: SnowflakeFoundryRule
    /// The tick shown, 0 … the level's ticks.
    public let tick: Int
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, tier … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [SnowflakeFoundryScenePart]
    /// The ice of the shown frame, row-major: exactly the cells of the readout's `frames[tick]`.
    public let ice: [SnowflakeFoundrySceneIce]
    /// `physicalJudge`'s canonical text ("solved", "missing:<q.r>" or "excess:<q.r>") at the last tick, else nil.
    public let verdict: String?
    /// `SnowflakeFoundryMould.readoutHash(level, rule)`: 64 hex characters.
    public let readout: String
    /// `SnowflakeFoundryMould.judge(level, rule).canonicalText` ("impossible" on a certified-impossible level).
    public let judgement: String
    /// The vertices of the batch plan of the row used.
    public let vertexCount: Int
    /// The draw calls of the batch plan of the row used (one per part).
    public let drawCalls: Int
    /// The centre of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsCentre: Vec3
    /// The radius of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsRadius: Double

    /// The records text: per part "<kind> <index> <records>\n", then "readout <hex>\n" and "judgement <text>\n" (no
    /// mesh and no float). Range: 15 … 18 lines. Cost: O(records). Deterministic in every build configuration.
    public var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        return text + closingLines
    }

    /// SHA-256 hex of `recordsText`: equal on every tier, platform and build configuration. Range: 64 characters.
    /// Cost: O(records). Deterministic.
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// SHA-256 hex of the scene text: "sf-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then "readout <hex>\n" and "judgement <text>\n". Range: 64 characters. Cost: O(vertices).
    /// Deterministic within one build configuration (the optimiser may change the last bit of a mesh position).
    public var digest: String {
        var text: String = "sf-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        return StableHash.sha256Hex(Array((text + closingLines).utf8))
    }

    /// The two lines that close the records and the scene text. Range: two lines. Cost: O(1). Deterministic.
    var closingLines: String {
        "readout \(readout)\njudgement \(judgement)\n"
    }

    /// A snapshot; values are not checked (the scene cache builds them). Range: any. Cost: O(1). Deterministic.
    init(fingerprint: String, rule: SnowflakeFoundryRule, tick: Int, tier: Int, detailTier: Int,
         parts: [SnowflakeFoundryScenePart], ice: [SnowflakeFoundrySceneIce], verdict: String?, readout: String,
         judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.fingerprint = fingerprint
        self.rule = rule
        self.tick = tick
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.ice = ice
        self.verdict = verdict
        self.readout = readout
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}

/// A part's identity across snapshots of one level: its kind and index (the key of the shared part drawing).
///
/// Range: unique within a snapshot. Cost: O(1). Deterministic.
public struct SnowflakeFoundryScenePartKey: Hashable, Sendable {
    /// The part's kind.
    public let kind: SnowflakeFoundryScenePartKind
    /// The part's index: the dial for dial parts, 0 otherwise.
    public let index: Int

    /// The key of the part of `kind` at `index`; values are not checked. Range: any. Cost: O(1). Deterministic.
    public init(kind: SnowflakeFoundryScenePartKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}
