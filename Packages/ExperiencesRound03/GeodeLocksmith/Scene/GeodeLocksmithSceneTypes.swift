// GeodeLocksmithSceneTypes — feature R03-G25-04 T-R03G2504-004 (FR-R03G2504-001, 012; spec C2, C6, C8; contract
// specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §1, §3). The value types of a compiled Geode
// Locksmith scene: part kinds and colour roles, one world-space part with its records text, the pose of a ring, the
// tier detail table, the scene errors, the immutable snapshot with its records and digests, and the part key of the
// drawing. No mesh code.
import GeodeLocksmithCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kinds of scene parts, in scene order (`allCases`); the raw values are the words of the records and digests.
///
/// Range: eight kinds. Cost: O(1). Deterministic.
public enum GeodeLocksmithScenePartKind: String, CaseIterable, Sendable {
    /// The floor plate, the core plate, the rim and the crust (level only).
    case geode
    /// The small pointed crystals of the rind (level and row only).
    case druse
    /// One hollow hexagon per wanted cell (level only).
    case seats
    /// One ring's flat band with the stud that shows its turn.
    case shell
    /// One ring's crystals: tall where the key holds the cell, a stub elsewhere.
    case crystals
    /// The ridge of the cleavage with an end triangle at each end.
    case cut
    /// The physical judgement on the core: disc, triangle or star.
    case verdict
    /// The same sign on the cell the judgement names (absent when solved).
    case fault
}

/// The colour role of a part: one per kind (the still colours only; the look belongs to R03-G25-05).
///
/// Range: eight roles. Cost: O(1). Deterministic.
public enum GeodeLocksmithSceneColorRole: String, CaseIterable, Sendable {
    /// The plates, the rim and the crust.
    case geode
    /// The crystals of the rind.
    case druse
    /// The wanted cells.
    case seats
    /// The bands and studs.
    case shell
    /// The key's crystals and stubs.
    case crystals
    /// The ridge and its end triangles.
    case cut
    /// The sign on the core.
    case verdict
    /// The sign on the named cell.
    case fault
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, records text and colour role.
///
/// Range: (`kind`, `index`) is unique in a snapshot. Cost: its mesh. Deterministic.
public struct GeodeLocksmithScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: GeodeLocksmithScenePartKind
    /// The ring, 0 … R − 1, for shell and crystals parts; 0 otherwise.
    public let index: Int
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text: integers and fixed words (contract §3; kind and index are not repeated in it).
    public let records: String
    /// The colour role (one per kind).
    public let role: GeodeLocksmithSceneColorRole

    /// A part; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(kind: GeodeLocksmithScenePartKind, index: Int, mesh: Mesh, records: String,
         role: GeodeLocksmithSceneColorRole) {
        self.kind = kind
        self.index = index
        self.mesh = mesh
        self.records = records
        self.role = role
    }
}

/// The pose of one ring: its index, its turn and whether the level locks it.
///
/// Range: `index` 0 … R − 1, `turn` 0 … 5. Cost: O(1). Deterministic.
public struct GeodeLocksmithSceneRing: Sendable, Equatable {
    /// The ring, 0 … R − 1 from the inside.
    public let index: Int
    /// The ring's turn in sixth-turns counter-clockwise, 0 … 5.
    public let turn: Int
    /// Whether the level locks the ring.
    public let locked: Bool

    /// A pose; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(index: Int, turn: Int, locked: Bool) {
        self.index = index
        self.turn = turn
        self.locked = locked
    }
}

/// The geometric detail of one row (spec C6): druse crystals, crystal bevels and ball segments. Everything the rules
/// show stands on every row.
///
/// Range: rows 0 … 3, finest first. Cost: O(1). Deterministic.
public struct GeodeLocksmithSceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// The crystals of the druse, a multiple of 6 (96, 72, 48, 24).
    public let druseCrystals: Int
    /// The bevels of a crystal: 2 all, 1 uprights and ridges, 0 none (2, 1, 0, 0).
    public let bevelLevel: Int
    /// The sphere segments of a free ring's stud (4, 3, 3, 3).
    public let ballSegments: Int

    /// The four rows, tiers 0 … 3 in order: (druse, bevel, ball) = (96, 2, 4), (72, 1, 3), (48, 0, 3), (24, 0, 3).
    /// Range: 4 rows. Cost: O(1). Deterministic.
    public static let table: [GeodeLocksmithSceneDetail] = [
        GeodeLocksmithSceneDetail(tier: 0, druseCrystals: 96, bevelLevel: 2, ballSegments: 4),
        GeodeLocksmithSceneDetail(tier: 1, druseCrystals: 72, bevelLevel: 1, ballSegments: 3),
        GeodeLocksmithSceneDetail(tier: 2, druseCrystals: 48, bevelLevel: 0, ballSegments: 3),
        GeodeLocksmithSceneDetail(tier: 3, druseCrystals: 24, bevelLevel: 0, ballSegments: 3),
    ]

    /// A row; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(tier: Int, druseCrystals: Int, bevelLevel: Int, ballSegments: Int) {
        self.tier = tier
        self.druseCrystals = druseCrystals
        self.bevelLevel = bevelLevel
        self.ballSegments = ballSegments
    }
}

/// Why a scene could not be compiled; every case carries the reason code "r3-g25.scene".
///
/// Range: four cases; the first bad input wins (contract §4). Cost: O(1). Deterministic.
public enum GeodeLocksmithSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    /// The tier is outside 0 … 3.
    case tier(Int)
    /// The setting is not a board of the level: "rings", "turn <i>", "normal", "offset" or "locked <i>".
    case setting(reason: String)
    /// Even row 3 exceeds the requested tier's budget: that tier and the vertices of the attempt.
    case budget(tier: Int, vertices: Int)
    /// A part could not be built or is not closed: "<kind> <index>" (or "scene") and the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g25.scene". Range: one text. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g25.scene" }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: 9 or 10 parts for two rings, 11 or 12 for three, in the order of `GeodeLocksmithScenePartKind.allCases` with
/// rings ascending. Cost: its meshes. Deterministic: equal inputs give equal snapshots in one build configuration.
public struct GeodeLocksmithSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let fingerprint: String
    /// The setting compiled (a board of the level).
    public let setting: GeodeLocksmithState
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, tier … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [GeodeLocksmithScenePart]
    /// The pose of every ring, from the inside.
    public let rings: [GeodeLocksmithSceneRing]
    /// The cut's normal, 0 … 5.
    public let cutNormal: Int
    /// The cut's offset, −R … R.
    public let cutOffset: Int
    /// The physical judgement's canonical text ("solved", "missing:<q.r>" or "excess:<q.r>"), never "impossible".
    public let verdict: String
    /// `GeodeLocksmithGeode.readoutHash(level, setting)`: 64 hex characters.
    public let readout: String
    /// `GeodeLocksmithGeode.judge(level, setting).canonicalText` ("impossible" on a certified-impossible level).
    public let judgement: String
    /// The vertices of the batch plan of the row used.
    public let vertexCount: Int
    /// The draw calls of the batch plan of the row used (one per part).
    public let drawCalls: Int
    /// The centre of the geode part's bounding sphere; it depends on the number of rings only.
    public let boundsCentre: Vec3
    /// The radius of the geode part's bounding sphere; every vertex of every part lies within it.
    public let boundsRadius: Double

    /// The records text: one line "<kind> <index> <records>\n" per part, then "readout <hex>\n" and
    /// "judgement <text>\n" (no mesh and no float). Range: 11 … 14 lines. Cost: O(records). Deterministic in every
    /// build configuration.
    public var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        return text + closingLines
    }

    /// SHA-256 hex of `recordsText`: equal on every tier, platform and build configuration. Range: 64 characters.
    /// Cost: O(records). Deterministic.
    public var recordsDigest: String { StableHash.sha256Hex(Array(recordsText.utf8)) }

    /// SHA-256 hex of the scene text: "gl-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then the two closing lines. Range: 64 characters. Cost: O(vertices). Deterministic within one
    /// build configuration (the optimiser may change the last bit of a mesh position).
    public var digest: String {
        var text: String = "gl-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        return StableHash.sha256Hex(Array((text + closingLines).utf8))
    }

    /// The two lines that close the records and the scene text. Range: two lines. Cost: O(1). Deterministic.
    var closingLines: String { "readout \(readout)\njudgement \(judgement)\n" }

    /// A snapshot; values are not checked (the scene cache builds them). Range: any. Cost: O(1). Deterministic.
    init(fingerprint: String, setting: GeodeLocksmithState, tier: Int, detailTier: Int,
         parts: [GeodeLocksmithScenePart], rings: [GeodeLocksmithSceneRing], cutNormal: Int, cutOffset: Int,
         verdict: String, readout: String, judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3,
         boundsRadius: Double) {
        self.fingerprint = fingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.rings = rings
        self.cutNormal = cutNormal
        self.cutOffset = cutOffset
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
public struct GeodeLocksmithScenePartKey: Hashable, Sendable {
    /// The part's kind.
    public let kind: GeodeLocksmithScenePartKind
    /// The part's index: the ring for shell and crystals parts, 0 otherwise.
    public let index: Int

    /// The key of the part of `kind` at `index`; values are not checked. Range: any. Cost: O(1). Deterministic.
    public init(kind: GeodeLocksmithScenePartKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}
