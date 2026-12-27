// AuroraGeodeScene — feature R03-G23-04 T-R03G2304-008, 012, 019 (FR-R03G2304-001, 006, 008, 011, 012; spec C2, C6,
// C7, C8; contract specs/r03-g23-04-procedural-geometry-scene-compiler/contracts/scene.md §1, §3). The value types of
// a compiled Aurora Geode scene: part kinds and colour roles, one world-space part with its records text, the pose of
// a source, the tier detail table, the scene errors, the immutable snapshot with its records and digests, and the part
// key of the drawing. No mesh code.
import AuroraGeodeCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kind of a scene part, in scene order; the raw value is the kind's name in the records text, the digests and a
/// mesh refusal.
///
/// Range: nine kinds. Cost: O(1). Deterministic.
public enum AuroraGeodeScenePartKind: String, Sendable, CaseIterable {
    /// The round bed under everything (level only).
    case ground
    /// The bevelled crystal slab (level only).
    case crystal
    /// One low glass rim per present facet (level and row only).
    case panes
    /// One pin per interior lattice point (level only).
    case lattice
    /// One glyph badge per wanted band of every facet (level only).
    case target
    /// One light source: a ball when free, a block when locked, with its number in pips.
    case source
    /// The three bands of one source: rods with their glyphs, and a bead at every corner spill.
    case fan
    /// The curtains of one lit facet with their glyphs (absent when no band leaves there).
    case aurora
    /// The physical judgement: the ring, the hollow frame or the solid diamond.
    case verdict
}

/// The colour role of a part, one per kind; the drawing maps each to a linear RGBA colour.
///
/// Range: nine roles. Cost: O(1). Deterministic.
public enum AuroraGeodeSceneColorRole: Sendable, Equatable, CaseIterable {
    /// The bed.
    case ground
    /// The crystal slab.
    case crystal
    /// The glass rims.
    case panes
    /// The pins.
    case lattice
    /// The wanted badges.
    case target
    /// The light sources.
    case source
    /// The bands.
    case fan
    /// The curtains.
    case aurora
    /// The verdict.
    case verdict
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, records text and colour role.
///
/// Range: `index` is the source for source and fan parts, the facet for aurora parts and 0 otherwise. Cost: its mesh.
/// Deterministic.
public struct AuroraGeodeScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: AuroraGeodeScenePartKind
    /// The source index (source, fan), the facet's compass index (aurora) or 0.
    public let index: Int
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text (contract §3; the kind and the index are not repeated in it).
    public let records: String
    /// The colour role (one per kind).
    public let role: AuroraGeodeSceneColorRole

    /// A part; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(kind: AuroraGeodeScenePartKind, index: Int, mesh: Mesh, records: String, role: AuroraGeodeSceneColorRole) {
        self.kind = kind
        self.index = index
        self.mesh = mesh
        self.records = records
        self.role = role
    }
}

/// The pose of one source in a snapshot: its lattice point, aim and lock, equal to the compiled setting (spec C8).
///
/// Range: an interior point, aim 0 … 7. Cost: O(1). Deterministic.
public struct AuroraGeodeSceneSource: Sendable, Equatable {
    /// The source index, 0 ..< source count.
    public let index: Int
    /// The column of the source's lattice point.
    public let x: Int
    /// The row of the source's lattice point.
    public let y: Int
    /// The compass index of the middle band, 0 … 7.
    public let aim: Int
    /// Whether the level locks the source.
    public let locked: Bool

    /// A pose; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(index: Int, x: Int, y: Int, aim: Int, locked: Bool) {
        self.index = index
        self.x = x
        self.y = y
        self.aim = aim
        self.locked = locked
    }
}

/// The geometric detail of one detail row (spec C6). The bed, crystal, pins, badges, ring and frame are never reduced.
///
/// Range: rows 0 … 3, finest first. Cost: O(1). Deterministic.
public struct AuroraGeodeSceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// Bevel segments of the panes, curtains and locked blocks (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sphere segments of a free source's ball (6, 5, 4, 3).
    public let ballSegments: Int
    /// Arc steps per hemisphere of the rods (3, 3, 2, 2).
    public let rodSegments: Int
    /// Sphere segments of the pips and the corner beads (3, 3, 2, 2).
    public let smallSegments: Int

    /// The four rows, tiers 0 … 3 in order: (bevel, ball, rod, small) = (3, 6, 3, 3), (2, 5, 3, 3), (2, 4, 2, 2),
    /// (1, 3, 2, 2). Range: 4 rows. Cost: O(1). Deterministic.
    public static let table: [AuroraGeodeSceneDetail] = [
        AuroraGeodeSceneDetail(tier: 0, bevelSegments: 3, ballSegments: 6, rodSegments: 3, smallSegments: 3),
        AuroraGeodeSceneDetail(tier: 1, bevelSegments: 2, ballSegments: 5, rodSegments: 3, smallSegments: 3),
        AuroraGeodeSceneDetail(tier: 2, bevelSegments: 2, ballSegments: 4, rodSegments: 2, smallSegments: 2),
        AuroraGeodeSceneDetail(tier: 3, bevelSegments: 1, ballSegments: 3, rodSegments: 2, smallSegments: 2),
    ]

    /// A row; values are not checked. Range: any. Cost: O(1). Deterministic.
    init(tier: Int, bevelSegments: Int, ballSegments: Int, rodSegments: Int, smallSegments: Int) {
        self.tier = tier
        self.bevelSegments = bevelSegments
        self.ballSegments = ballSegments
        self.rodSegments = rodSegments
        self.smallSegments = smallSegments
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g23.scene".
///
/// Range: four cases; the first bad input wins (contract §4). Cost: O(1). Deterministic.
public enum AuroraGeodeSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the test seams).
    case tier(Int)
    /// The setting is not a board: "sources", "aim <i>", "point <i>", "shared <i>" or "locked <i>".
    case setting(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" or "scene", and the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g23.scene". Range: one text. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g23.scene" }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: 9 … 22 parts in the order ground, crystal, panes, lattice, target, sources, fans, lit facets in compass
/// order, verdict. Cost: its meshes. Deterministic: equal inputs give equal snapshots in one build configuration.
public struct AuroraGeodeSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let fingerprint: String
    /// The setting compiled (a board of the level).
    public let setting: AuroraGeodeSetting
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, tier … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [AuroraGeodeScenePart]
    /// One pose per source, in source order.
    public let sources: [AuroraGeodeSceneSource]
    /// The verdict part's records: `physicalJudge`'s canonical text ("solved", "dark:<k>.<b>" or "stray:<k>.<b>").
    public let verdict: String
    /// `AuroraGeodeCrystal.readoutHash(level, setting)`: 64 hex characters.
    public let readout: String
    /// `AuroraGeodeCrystal.judge(level, setting).canonicalText` ("impossible" on a certified-impossible level).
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
    /// mesh and no float). Range: 11 … 24 lines. Cost: O(records). Deterministic in every build configuration.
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

    /// SHA-256 hex of the scene text: "ag-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then "readout <hex>\n" and "judgement <text>\n". Range: 64 characters. Cost: O(vertices).
    /// Deterministic within one build configuration (the optimiser may change the last bit of a mesh position).
    public var digest: String {
        var text: String = "ag-scene 1\n\(tier) \(detailTier)\n"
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
    init(fingerprint: String, setting: AuroraGeodeSetting, tier: Int, detailTier: Int, parts: [AuroraGeodeScenePart],
         sources: [AuroraGeodeSceneSource], verdict: String, readout: String, judgement: String, vertexCount: Int,
         drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.fingerprint = fingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.sources = sources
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
public struct AuroraGeodeScenePartKey: Hashable, Sendable {
    /// The part's kind.
    public let kind: AuroraGeodeScenePartKind
    /// The part's index: the source for source and fan parts, the facet for aurora parts, 0 otherwise.
    public let index: Int

    /// The key of the part of `kind` at `index`; values are not checked. Range: any. Cost: O(1). Deterministic.
    public init(kind: AuroraGeodeScenePartKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}
